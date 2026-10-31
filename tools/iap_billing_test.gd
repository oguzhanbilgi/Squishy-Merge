extends Node
## IAP wave 4 — 8-product billing (IapCatalog + BillingService + SaveManager.grant_iap_checked + no_ads ad gating).
## Headless, desktop, deterministic FakeBillingBackend only — NO real Play, NO money: this is NOT a BILLING PASS.
## Save path redirected to `user://qa_iap_billing/`; path / flags / clock / fault injection restored at the end; the owner's
## save family is compared byte-for-byte.
##
##   godot --headless --audio-driver Dummy --path . res://tools/iap_billing_test.tscn
##
## The 15 owner scenarios run for a CONSUMABLE (power_super_v1) AND a NON-CONSUMABLE (remove_ads_lifetime_v1):
##   S1 success · S2 cancel · S3 pending · S4 network loss · S5 app killed after payment · S6 duplicate callback ·
##   S7 same token again · S8 save failure before grant · S9 ack / consume failure + retry · S10 restart mid-settlement ·
##   S11 reinstall · S12 restore · S13 refund · S14 other device · S15 re-buying (one-time blocked / consumable repeatable)
## Plus: flags OFF, price only from Play details, one flow app-wide, all 8 grant amounts, ledger pruning / cap, and the
## MonetizationManager no_ads gate (banner + automatic interstitial off, rewarded stays).
## RC P1-3 / P1-4: every fake purchase is signed (SHA1withRSA) with a TEST RSA key pair generated at runtime (never
## stored); its public half is put in the project setting IN MEMORY for this process only. Authenticity section: valid /
## tampered / missing signature, binding (product / token / package / pending), quantity ≠ 1, and NO key → nothing offered
## or granted. Plus RC P2-6 (re-query after a flow error) and P2-7 (OK + empty list → IDLE).

const DIR: String = "user://qa_iap_billing"
const PATH: String = DIR + "/save.json"
const T0: int = 1792000000
const BASE: Array = [1, 1, 1, 1, 500]
const C: String = IapCatalog.POWER_SUPER
const N: String = IapCatalog.REMOVE_ADS

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _s: BillingService = null
var _f: FakeBillingBackend = null
var _updates: Array = []
var _entitlement_signals: int = 0
var _key_before: Variant = null


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _owner_snapshot()
	_c("pre: owner save path, no fault, paid store ON by default (owner 2026-10-31), starter flags OFF",
		SaveManager.save_path == SaveManager.SAVE_PATH and SaveFile.fault == SaveFile.Fault.NONE and IapCatalog.store_enabled
		and IapCatalog.STORE_ENABLED_DEFAULT and not StarterPack.billing_enabled and not StarterPack.offer_enabled)
	IapCatalog.store_enabled = false   # varsayılan artık AÇIK (owner 2026-10-31, A36 kanıtı): kapalı-mağaza yolu burada açıkça denenir
	_key_before = ProjectSettings.get_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) \
		if ProjectSettings.has_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) else null
	_c("pre: the owner's Play licensing key is in the project (2026-10-28, public) → production verifier has a key",
		not PurchaseVerifier.configured_key().is_empty() and PurchaseVerifier.from_project().has_key())
	_install_test_key()
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	StarterPack.clock_override_unix = T0 + 60
	get_tree().create_timer(280.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] watchdog: not finished in 280 s")
			_teardown()
			get_tree().quit(2))

	_flags_and_prices()
	for product: String in [C, N]:
		_scenarios(product)
	_all_grants()
	_ledger_bounds()
	_authenticity()
	_flow_errors()
	await _no_ads_gate()

	_teardown()
	_c("end: save path / flags / clock / fault / key setting restored, test folder removed, owner save family byte-identical",
		SaveManager.save_path == SaveManager.SAVE_PATH and SaveFile.fault == SaveFile.Fault.NONE and IapCatalog.store_enabled == IapCatalog.STORE_ENABLED_DEFAULT
		and StarterPack.clock_override_unix == -1 and not DirAccess.dir_exists_absolute(DIR)
		and PurchaseVerifier.configured_key() == String(_key_before if _key_before != null else "") and _owner_snapshot() == _owner_family)
	_finished = true
	print("SONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		print("  [FAIL] left the tree before SONUC")
		_teardown()


func _teardown() -> void:
	_drop()
	SaveFile.fault = SaveFile.Fault.NONE
	IapCatalog.store_enabled = IapCatalog.STORE_ENABLED_DEFAULT
	StarterPack.billing_enabled = StarterPack.BILLING_ENABLED_DEFAULT
	StarterPack.offer_enabled = StarterPack.OFFER_ENABLED_DEFAULT
	StarterPack.restore_policy = StarterPack.RESTORE_POLICY_DEFAULT
	StarterPack.clock_override_unix = -1
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, _key_before)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


## Runtime TEST key (FakeBillingBackend.test_key — generated in this process, never stored) as the project key, in memory.
func _install_test_key() -> void:
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, FakeBillingBackend.test_public_key_base64())


# --- Flags / prices / one flow ------------------------------------------------------------------------------------------

func _flags_and_prices() -> void:
	print("-- flags, Play prices, one flow app-wide")
	_reset({})
	var fake := FakeBillingBackend.new()
	_c("store flag OFF (+ starter flags OFF) → BillingService.create(fake) null, no connection request",
		BillingService.create(fake) == null and fake.connect_calls == 0 and not BillingService.service_enabled())
	IapCatalog.store_enabled = true
	_f = FakeBillingBackend.new()
	_f.auto_connect = true
	_f.auto_query = true
	_start()
	_c("connected, details NOT yet loaded → no price, not available, can_purchase false for all 8",
		_s.state() == BillingService.State.READY and not _s.is_store_available() and _s.price_text(C).is_empty()
		and _none_purchasable())
	_c("details requested once for all 8 catalog ids", _f.details_calls == 1)
	_f.emit_details([BillingBackend.product_detail(C, "TEST 4,99"), BillingBackend.product_detail("unknown_sku", "TEST 1")])
	_c("details for one product → store available, only that product offered (price = Play text verbatim)",
		_s.is_store_available() and _s.price_text(C) == "TEST 4,99" and _s.can_purchase(C) and not _s.can_purchase(N)
		and _s.price_text("unknown_sku").is_empty())
	_f.emit_details(_all_details())
	_c("all 8 priced; starter offered only inside its 72 h window (active), remove-ads + packs offered",
		_s.can_purchase(IapCatalog.STARTER_PACK) and _s.can_purchase(N) and _s.can_purchase(IapCatalog.DOUGH_GIANT))
	_c("one flow app-wide: purchase(C) then purchase(N) / purchase(C) → false, single launch (double tap = one)",
		_s.purchase(C) and not _s.purchase(N) and not _s.purchase(C) and _f.launch_calls == [C]
		and _s.status(C) == BillingService.PurchaseStatus.LAUNCHING and _s.flow_product() == C)
	_f.fail_purchase(BillingBackend.Response.USER_CANCELED)
	_f.emit_details_failed()
	_c("details failure → prices cleared, nothing purchasable (no invented price)", not _s.is_store_available()
		and _none_purchasable())
	IapCatalog.store_enabled = false
	StarterPack.billing_enabled = true
	_f.emit_details(_all_details())
	_c("store flag OFF but legacy starter billing flag ON: the 7 store products are NOT purchasable",
		not _s.can_purchase(C) and not _s.can_purchase(N) and not _s.can_purchase(IapCatalog.DOUGH_SMALL))
	StarterPack.billing_enabled = false
	IapCatalog.store_enabled = true
	_drop()


# --- 15 scenarios ---------------------------------------------------------------------------------------------------------

func _scenarios(product: String) -> void:
	var consumable: bool = IapCatalog.is_consumable(product)
	var tag: String = "%s (%s)" % [product, "consumable" if consumable else "non-consumable"]
	var st: Dictionary = BillingService.PurchaseStatus
	print("-- 15 scenarios: " + tag)

	# S1 success
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s1")
	var granted: bool = _granted_once(product)
	var ack_first: bool = _f.ack_calls == ["s1"] and _f.consume_calls.is_empty()
	_f.finish_acks()
	var consume_after_ack: bool = _f.consume_calls == (["s1"] if consumable else [])
	_f.finish_consumes()
	_c("S1 %s success: GRANTED once, durable, acknowledge first; consume only after ack (consumable) / never" % tag
		+ " (non-consumable); ledger consumed", granted and _s.status(product) == st.GRANTED and ack_first
		and consume_after_ack and SaveManager.iap_grant_is_durable(StarterPack.hash_token("s1"))
		and _entry("s1").get("consumed", false) == consumable and _s.owns(product) == (not consumable)
		and _s.can_purchase(product) == consumable and _ads_removed_expected(product))

	# S2 cancel
	_boot_fresh({})
	_s.purchase(product)
	_f.fail_purchase(BillingBackend.Response.USER_CANCELED)
	_c("S2 %s cancel: CANCELLED, nothing granted / acknowledged, purchasable again" % tag,
		_s.status(product) == st.CANCELLED and _state() == BASE and _ledger_size() == 0 and _f.ack_calls.is_empty()
		and _s.can_purchase(product))

	# S3 pending
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PENDING, "s3")
	var pending_ok: bool = _s.status(product) == st.PAYMENT_PENDING and _state() == BASE and _f.ack_calls.is_empty() \
		and not _s.can_purchase(product)
	_f.settle_pending("s3")
	_s.on_app_resumed()
	_c("S3 %s pending: no grant / ack while PENDING, not re-purchasable; later PURCHASED → GRANTED once + ack" % tag,
		pending_ok and _granted_once(product) and _f.ack_calls == ["s3"])

	# S4 network loss
	_boot_fresh({})
	_s.purchase(product)
	_f.drop_connection()
	var lost: bool = _s.state() == BillingService.State.DISCONNECTED and _s.status(product) == st.UNAVAILABLE \
		and not _s.purchase(product) and not _s.is_purchase_in_flight()
	_f.owned = [BillingBackend.purchase(product, "s4", BillingBackend.PurchaseState.PURCHASED, false)]
	_s.on_app_resumed()
	_c("S4 %s network loss mid-flow: UNAVAILABLE, no buy while offline; payment done meanwhile → reconnect query grants once" % tag,
		lost and _s.state() == BillingService.State.READY and _granted_once(product) and _f.ack_calls == ["s4"])

	# S5 app killed after payment (callback never delivered)
	_boot_fresh({})
	_s.purchase(product)
	_f.owned = [BillingBackend.purchase(product, "s5", BillingBackend.PurchaseState.PURCHASED, false)]
	_reboot_with_load()
	_c("S5 %s app killed after payment: next launch query → GRANTED (restored) once + ack" % tag,
		_granted_once(product) and _last_update(product) == st.GRANTED and _f.ack_calls == ["s5"])

	# S6 duplicate callback
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s6")
	_f.replay_update("s6")
	_f.replay_update("s6")
	_c("S6 %s duplicate callback ×2: one grant, one acknowledge request" % tag, _granted_once(product)
		and _f.ack_calls == ["s6"] and _count_updates(product, st.GRANTED) == 1)

	# S7 same token again (after full settlement, incl. after a restart)
	_f.finish_acks()
	_f.finish_consumes()
	var bytes: PackedByteArray = _bytes()
	_f.emit_updated([BillingBackend.purchase(product, "s6", BillingBackend.PurchaseState.PURCHASED, true)])
	_reboot_with_load()
	_f.emit_updated([BillingBackend.purchase(product, "s6", BillingBackend.PurchaseState.PURCHASED, true)])
	_c("S7 %s same token again (session + after restart): DUPLICATE — no grant, no write, no extra ack / consume" % tag,
		_granted_once(product) and _bytes() == bytes and _f.ack_calls.is_empty() and _f.consume_calls.is_empty())

	# S8 save failure before grant
	_boot_fresh({})
	var before: PackedByteArray = _bytes()
	_s.purchase(product)
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s8")
	var failed: bool = _s.status(product) == st.SAVE_FAILED and _state() == BASE and _ledger_size() == 0 \
		and _bytes() == before and _f.ack_calls.is_empty() and not SaveManager.iap_owns(product)
	_s.on_app_resumed()
	_c("S8 %s save failure: SAVE_FAILED rolled back (no ack / consume); retry on resume → GRANTED exactly once" % tag,
		failed and _granted_once(product) and _f.ack_calls == ["s8"])

	# S9 ack failure, then consume failure
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s9")
	_f.ack_results = [BillingBackend.Response.ERROR]
	_f.finish_acks()
	var no_consume_on_ack_fail: bool = _f.consume_calls.is_empty()
	_s.on_app_resumed()
	var ack_retry: bool = _f.ack_calls == ["s9"]
	_f.finish_acks()
	var consume_ok: bool = true
	if consumable:
		_f.consume_results = [BillingBackend.Response.ERROR]
		_f.finish_consumes()
		var still: bool = not bool(_entry("s9").get("consumed", false)) and _on_play("s9")
		_s.on_app_resumed()
		var retried: bool = _f.consume_calls == ["s9"]
		_f.finish_consumes()
		consume_ok = still and retried and bool(_entry("s9").get("consumed", false)) and not _on_play("s9")
	_c("S9 %s ack failure → no consume, ack retried on resume; consume failure → retried on resume; granted once" % tag,
		no_consume_on_ack_fail and ack_retry and consume_ok and _granted_once(product))

	# S10 restart mid-settlement (ack in flight)
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s10")
	_reboot_with_load()
	_c("S10 %s restart before ack result: no second grant, acknowledge re-requested once" % tag,
		_granted_once(product) and _f.ack_calls == ["s10"])

	# S11 reinstall (empty save) — fully settled purchase, and consumable with consume still pending
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s11")
	_f.finish_acks()
	_f.finish_consumes()
	_reinstall()
	var fresh: Array = _state()
	var reinstall_ok: bool
	if consumable:
		reinstall_ok = fresh == [1, 1, 1, 1, 0] and _ledger_size() == 0
	else:
		reinstall_ok = fresh == [1, 1, 1, 1, 0] and SaveManager.iap_owns(N) and SaveManager.iap_ads_removed()
	var pending_consume_ok: bool = true
	if consumable:
		_f.owned = [BillingBackend.purchase(product, "s11b", BillingBackend.PurchaseState.PURCHASED, true)]
		_reinstall()
		pending_consume_ok = _state() == [1, 1, 1, 1, 0] and _f.consume_calls == ["s11b"]
	_c("S11 %s reinstall: %s" % [tag, "consumed pack does not come back; acknowledged-but-unconsumed pack is NOT granted"
		+ " again, only consumed" if consumable else "remove-ads entitlement re-derived (no items)"],
		reinstall_ok and pending_consume_ok)

	# S12 restore()
	_boot_fresh({})
	_f.owned = [BillingBackend.purchase(product, "s12", BillingBackend.PurchaseState.PURCHASED, not consumable)]
	_s.restore()
	var restored: bool = _granted_once(product) if consumable else (SaveManager.iap_ads_removed() and _state() == BASE)
	_f.drop_connection()
	var calls: int = _f.connect_calls
	_s.restore()
	_c("S12 %s restore(): query → %s; restore while disconnected reconnects" % [tag,
		"unacknowledged pack granted once" if consumable else "entitlement restored, no items"],
		restored and _f.connect_calls == calls + 1)

	# S13 refund
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s13")
	_f.finish_acks()
	_f.finish_consumes()
	var signals: int = _entitlement_signals
	_f.refund("s13")
	_s.reconcile()
	var after_one: bool = SaveManager.iap_owns(product) == (not consumable)
	_s.reconcile()
	var refund_ok: bool
	if consumable:
		refund_ok = after_one and _granted_once(product)
	else:
		refund_ok = after_one and not SaveManager.iap_ads_removed() and _entitlement_signals == signals + 1 \
			and _s.can_purchase(N) and bool(_entry("s13").get("revoked", false))
	_c("S13 %s refund: %s" % [tag, "consumed items cannot be clawed back (state unchanged)" if consumable
		else "1 missing query keeps no_ads, 2nd consecutive → revoked (+signal), purchasable again"], refund_ok)

	# S14 other device (existing progress save)
	_boot_fresh({})
	var device_ok: bool
	if consumable:
		_f.owned = [BillingBackend.purchase(product, "s14a", BillingBackend.PurchaseState.PURCHASED, true),
			BillingBackend.purchase(product, "s14b", BillingBackend.PurchaseState.PURCHASED, false)]
		_s.reconcile()
		device_ok = _granted_once(product) and _f.consume_calls == ["s14a"] and _f.ack_calls == ["s14b"]
	else:
		_f.owned = [BillingBackend.purchase(product, "s14", BillingBackend.PurchaseState.PURCHASED, true)]
		_s.reconcile()
		device_ok = SaveManager.iap_ads_removed() and _state() == BASE and _f.ack_calls.is_empty()
	_c("S14 %s other device: %s" % [tag, "pack granted on the other device (acknowledged) NOT granted here, only consumed;"
		+ " paid-but-never-granted pack granted once" if consumable else "entitlement re-derived from Play, no items"],
		device_ok)

	# S15 re-buying
	_boot_fresh({})
	_s.purchase(product)
	_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s15")
	_f.finish_acks()
	_f.finish_consumes()
	var launches: int = _f.launch_calls.size()
	var rebuy_ok: bool
	if consumable:
		var second: bool = _s.purchase(product)
		_f.complete_purchase(product, BillingBackend.PurchaseState.PURCHASED, "s15b")
		rebuy_ok = second and _state() == _after(product, 2) and _ledger_size() == 2
	else:
		rebuy_ok = not _s.can_purchase(product) and not _s.purchase(product) and _f.launch_calls.size() == launches
		# This save does not know the purchase yet (its start-up query has not answered), Play does.
		_f.auto_query = false
		_reinstall()
		var ok_launch: bool = _s.purchase(product)
		_f.fail_purchase(BillingBackend.Response.ITEM_ALREADY_OWNED)
		var already: bool = _last_update(product) == st.ALREADY_OWNED and _f.query_calls >= 1
		_f.emit_query()
		_f.auto_query = true
		rebuy_ok = rebuy_ok and ok_launch and already and SaveManager.iap_ads_removed() and _state() == [1, 1, 1, 1, 0]
	_c("S15 %s re-buy: %s" % [tag, "consumable repeatable (2nd token granted again)" if consumable
		else "owned → no buy button / no launch; Play ITEM_ALREADY_OWNED → query restores entitlement"], rebuy_ok)
	_drop()


# --- All 8 grants ---------------------------------------------------------------------------------------------------------

func _all_grants() -> void:
	print("-- all catalog products grant exactly IapCatalog.grant_of")
	var wrong: Array[String] = []
	for id: String in IapCatalog.ids():
		# Owner 2026-10-28: the Value Pack is sold only in its follow-up window (starter offer expired unbought).
		# Owner 2026-10-28: the Dough Jar breaks only at ≥ 500 (its Dough comes from the jar, not the catalog).
		var extra: Dictionary = _value_window() if id == IapCatalog.VALUE_PACK else {}
		if id == IapCatalog.DOUGH_JAR:
			extra = {"dough_jar": {"version": 1, "amount": 600}}
		_boot_fresh(extra)
		if not _s.purchase(id):
			wrong.append(id + ":no-launch")
			continue
		_f.complete_purchase(id, BillingBackend.PurchaseState.PURCHASED, "g-" + id)
		var expected: Array = _after(id, 1)
		if id == IapCatalog.DOUGH_JAR:
			expected[4] = int(expected[4]) + 600
		if _state() != expected:
			wrong.append(id)
	_c("%d/%d products: stocks + Dough exactly as the catalog (%s)" % [IapCatalog.ids().size() - wrong.size(),
		IapCatalog.ids().size(), str(wrong)], wrong.is_empty())
	_owner_1028()
	_boot_fresh({})
	_s.purchase(IapCatalog.STARTER_PACK)
	_f.complete_purchase(IapCatalog.STARTER_PACK, BillingBackend.PurchaseState.PURCHASED, "st1")
	_c("starter pack once ever: owned, offer 'purchased', not purchasable again", SaveManager.starter_pack_owned()
		and not _s.can_purchase(IapCatalog.STARTER_PACK) and not _s.purchase(IapCatalog.STARTER_PACK))
	_reset({"starter_offer": {"version": 1, "status": "active", "start_unix": T0 - StarterPack.WINDOW_SEC - 10,
		"seen_max_unix": T0 - StarterPack.WINDOW_SEC - 10}})
	_reboot()
	_c("starter pack outside its 72 h window: not purchasable (other 7 still are)",
		not _s.can_purchase(IapCatalog.STARTER_PACK) and _s.can_purchase(C) and _s.can_purchase(N))
	_drop()


# --- Ledger bounds --------------------------------------------------------------------------------------------------------

func _ledger_bounds() -> void:
	print("-- ledger: pruning keeps unconsumed tokens, cap fail-closed")
	_reset({})
	var g: Dictionary = SaveManager.StarterGrantResult
	var keep: Array[String] = []
	for i in 3:
		var h: String = StarterPack.hash_token("keep-%d" % i)
		keep.append(h)
		SaveManager.grant_iap_checked(IapCatalog.DOUGH_SMALL, h, BillingBackend.PurchaseState.PURCHASED, false, T0)
	SaveManager.grant_iap_checked(N, StarterPack.hash_token("ads"), BillingBackend.PurchaseState.PURCHASED, false, T0)
	var total: int = StarterPack.LEDGER_KEEP_CONSUMED + 12
	for i in total:
		var h: String = StarterPack.hash_token("c-%d" % i)
		SaveManager.grant_iap_checked(IapCatalog.DOUGH_SMALL, h, BillingBackend.PurchaseState.PURCHASED, false, T0)
		SaveManager.mark_iap_consumed(h)
	var ledger: Dictionary = SaveManager.iap_ledger()
	var kept_all: bool = true
	for h in keep:
		kept_all = kept_all and StarterPack.ledger_has_token(ledger, h)
	_c("after %d consumed packs: ledger ≤ 3 unconsumed + 1 non-consumable + %d newest consumed; unconsumed + remove-ads kept;"
		% [total, StarterPack.LEDGER_KEEP_CONSUMED] + " oldest consumed dropped, newest kept",
		(ledger["granted"] as Array).size() == 4 + StarterPack.LEDGER_KEEP_CONSUMED and kept_all
		and SaveManager.iap_ads_removed() and not StarterPack.ledger_has_token(ledger, StarterPack.hash_token("c-0"))
		and StarterPack.ledger_has_token(ledger, StarterPack.hash_token("c-%d" % (total - 1))))
	var full: Array = []
	for i in StarterPack.LEDGER_CAP:
		full.append({"product": IapCatalog.DOUGH_SMALL, "token_sha256": StarterPack.hash_token("f-%d" % i), "unix": T0})
	SaveManager.data["iap"] = {"version": 1, "granted": full}
	var before: Array = _state()
	_c("ledger at cap (%d unconsumed): new grant → LEDGER_FULL, nothing granted (fail-closed; Play refunds the unacked)"
		% StarterPack.LEDGER_CAP, SaveManager.grant_iap_checked(IapCatalog.DOUGH_SMALL, StarterPack.hash_token("over"),
		BillingBackend.PurchaseState.PURCHASED, false, T0) == g.LEDGER_FULL and _state() == before)
	SaveManager.data["iap"] = {"version": 1, "granted": [{"product": N, "token_sha256": StarterPack.hash_token("x"),
		"unix": T0, "consumed": "yes"}]}
	_c("malformed optional field (consumed not bool) → ledger corrupt → no entitlement, grant refused",
		not SaveManager.starter_ledger_ok() and not SaveManager.iap_ads_removed()
		and SaveManager.grant_iap_checked(C, StarterPack.hash_token("y"), BillingBackend.PurchaseState.PURCHASED, false,
			T0) == g.LEDGER_CORRUPT)


# --- RC P1-3 / P1-4: authenticity --------------------------------------------------------------------------------------------

func _authenticity() -> void:
	print("-- RC P1-3 / P1-4: authenticity (SHA1withRSA signature + binding + quantity) — fail closed")
	var P: int = BillingBackend.PurchaseState.PURCHASED
	var D: String = IapCatalog.DOUGH_SMALL
	var G: String = IapCatalog.DOUGH_GIANT
	var vd: Dictionary = PurchaseVerifier.Verdict
	var pub: String = FakeBillingBackend.test_public_key_base64()
	var pkg: String = String(ProjectSettings.get_setting(PurchaseVerifier.SETTING_PACKAGE_ID, ""))
	var v := PurchaseVerifier.new(pub, pkg)
	_c("verifier: runtime TEST key parses from Play's Base64 SPKI form; empty / non-Base64 / truncated key → no key; no "
		+ "package → no key", v.has_key() and not pkg.is_empty() and PurchaseVerifier.parse_public_key("") == null
		and PurchaseVerifier.parse_public_key("not a key!") == null and PurchaseVerifier.parse_public_key(pub.substr(0, 40)) == null
		and not PurchaseVerifier.new(pub, "").has_key() and not PurchaseVerifier.new("", pkg).has_key())
	var other_key: CryptoKey = Crypto.new().generate_rsa(1024)
	var cases: Array = []   # [label, claimed product, purchase dict, expected verdict]
	var good: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-ok", P))
	cases.append(["valid signature", D, good, vd.OK])
	var upgraded: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-up", P))
	upgraded["original_json"] = String(upgraded["original_json"]).replace(D, G)
	upgraded["product_ids"] = [G]
	cases.append(["tampered JSON (cheap pack edited into the giant one, original signature)", G, upgraded, vd.BAD_SIGNATURE])
	var forged: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(G, "a-forge", P))
	forged["signature"] = Marshalls.raw_to_base64(Crypto.new().sign(PurchaseVerifier.HASH,
		PurchaseVerifier.digest(String(forged["original_json"])), other_key))
	cases.append(["signed with another (attacker) key", G, forged, vd.BAD_SIGNATURE])
	var no_sig: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-nosig", P))
	no_sig["signature"] = ""
	cases.append(["missing signature", D, no_sig, vd.NO_SIGNATURE])
	var no_json: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-nojson", P))
	no_json["original_json"] = ""
	cases.append(["missing original_json", D, no_json, vd.NO_SIGNATURE])
	var garbage: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-garb", P))
	garbage["signature"] = "%%%not-base64%%%"
	cases.append(["garbage signature", D, garbage, vd.BAD_SIGNATURE])
	var other_product: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-prod", P))
	other_product["product_ids"] = [G]
	cases.append(["genuine signature, but for another product", G, other_product, vd.MISMATCH])
	var other_token: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-tok", P))
	other_token["token"] = "a-tok-replayed"
	cases.append(["genuine signed JSON replayed with another token", D, other_token, vd.MISMATCH])
	var other_pkg: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-pkg", P), "com.example.other")
	cases.append(["genuine signature, but for another package", D, other_pkg, vd.MISMATCH])
	var pending_json: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-pend", BillingBackend.PurchaseState.PENDING))
	pending_json["state"] = P
	cases.append(["signed JSON is PENDING (4), dictionary claims PURCHASED", D, pending_json, vd.MISMATCH])
	var signed_q2: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-q2", P, false, 2))
	cases.append(["quantity 2 (signed)", D, signed_q2, vd.QUANTITY])
	var json_q2: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-q2j", P, false, 2))
	json_q2["quantity"] = 1
	cases.append(["signed JSON quantity 2, dictionary claims 1", D, json_q2, vd.QUANTITY])
	var dict_q2: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(D, "a-q2d", P))
	dict_q2["quantity"] = 2
	cases.append(["dictionary quantity 2 (plugin), signed JSON 1", D, dict_q2, vd.QUANTITY])

	var wrong: Array[String] = []
	for item: Array in cases:
		var label: String = item[0]
		var product: String = item[1]
		var p: Dictionary = item[2]
		var expected: int = item[3]
		_boot_fresh({})
		var verdict: int = _s.authenticity(BillingService._normalize(p), product)
		_f.owned = [p]
		var launched: bool = _s.purchase(product)
		_f.emit_updated([p])
		_s.on_app_resumed()
		_s.on_app_resumed()
		var ok: bool
		if expected == vd.OK:
			ok = verdict == vd.OK and _granted_once(product) and _s.status(product) == BillingService.PurchaseStatus.GRANTED \
				and _f.ack_calls == [String(p["token"])]
		else:
			ok = verdict == expected and _state() == BASE and _ledger_size() == 0 and _f.ack_calls.is_empty() \
				and _f.consume_calls.is_empty() and _s.status(product) == BillingService.PurchaseStatus.FAILED \
				and _count_updates(product, BillingService.PurchaseStatus.FAILED) == 1 and not _s.is_purchase_in_flight() \
				and _s.can_purchase(product)
		if not launched or not ok:
			wrong.append("%s → %s" % [label, PurchaseVerifier.verdict_name(verdict)])
	_c("service, flow callback + 2 resume queries: valid signature GRANTED + ack; tampered / foreign-key / missing / garbage "
		+ "signature, product / token / package / PENDING binding, quantity ≠ 1 → FAILED once, NO grant / write / ack / "
		+ "consume, buyable again (%d cases; wrong: %s)" % [cases.size(), str(wrong)], wrong.is_empty() and cases.size() == 13)

	# Unsigned plugin data (sign_purchases off) on the normal flow → FAILED, nothing granted.
	_boot_fresh({})
	_f.sign_purchases = false
	_s.purchase(C)
	_f.complete_purchase(C, P, "a-unsigned")
	_c("fake emits unsigned purchase (no original_json / signature) → FAILED, nothing granted / acknowledged",
		_s.status(C) == BillingService.PurchaseStatus.FAILED and _state() == BASE and _f.ack_calls.is_empty())

	# Missing / invalid key: nothing offered, nothing granted, refund misses not counted.
	_boot_fresh({})
	var with_key: bool = _s.purchases_verifiable() and _s.is_store_available() \
		and _s.card_state() == BillingService.CardState.OFFER
	for bad_key: String in ["", "@@ not base64 @@"]:
		ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, bad_key)
		var ads_hash: String = StarterPack.hash_token("nk-ads")
		_boot_fresh({"iap": {"version": 1, "granted": [{"product": N, "token_sha256": ads_hash, "unix": T0}]}})
		var hidden: bool = not _s.purchases_verifiable() and not _s.is_store_available() and _none_purchasable() \
			and _s.card_state() == BillingService.CardState.HIDDEN and not _s.purchase(C) and _f.launch_calls.is_empty()
		_f.owned = [BillingBackend.purchase(D, "nk-1", P)]
		_s.reconcile()
		_s.reconcile()
		_s.reconcile()
		var nothing: bool = _state() == BASE and _ledger_size() == 1 and _f.ack_calls.is_empty() \
			and _f.consume_calls.is_empty() and _s.status(D) == BillingService.PurchaseStatus.FAILED
		var kept: bool = SaveManager.iap_ads_removed() and int(_entry_hash(ads_hash).get("missing", 0)) == 0
		_c("Play licensing key '%s': not verifiable → store unavailable, 0/8 purchasable, starter card HIDDEN, no launch; "
			% ("(none)" if bad_key.is_empty() else "invalid") + "a genuinely signed Play purchase → FAILED, no grant / "
			+ "ack / consume; no_ads NOT revoked by unverifiable queries", with_key and hidden and nothing and kept)
	_install_test_key()
	_drop()


# --- RC P2-6 / P2-7: flow errors -----------------------------------------------------------------------------------------------

func _flow_errors() -> void:
	print("-- RC P2-6 / P2-7: flow error re-query, OK with empty list")
	_boot_fresh({})
	var queries: int = _f.query_calls
	_s.purchase(C)
	_f.fail_purchase(BillingBackend.Response.NETWORK_ERROR)
	var requery: bool = _s.status(C) == BillingService.PurchaseStatus.FAILED and _f.query_calls == queries + 1
	_s.purchase(C)
	_f.fail_purchase(BillingBackend.Response.USER_CANCELED)
	var cancel_no_query: bool = _f.query_calls == queries + 1
	_c("P2-6 flow NETWORK_ERROR → FAILED + immediate purchases re-query (payment may have gone through); USER_CANCELED → no "
		+ "re-query", requery and cancel_no_query)
	_s.purchase(C)
	_f.emit_updated([])
	_c("P2-7 OK with an empty purchase list → flow closed, status IDLE (no stuck BUSY), purchasable again",
		_s.status(C) == BillingService.PurchaseStatus.IDLE and not _s.is_purchase_in_flight() and _s.can_purchase(C))
	_drop()


# --- no_ads ad gate (MonetizationManager) ---------------------------------------------------------------------------------

func _no_ads_gate() -> void:
	print("-- no_ads: banner + automatic interstitial off, rewarded stays, consent untouched")
	MonetizationManager.time_scale = 0.01
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	var m: MonetizationManager = MonetizationManager.create(fake, AdConfig.test_defaults())
	m.set_age_band(AgeGate.Band.ADULT)
	add_child(m)
	m.set_process(false)
	fake.complete_consent_update(true)
	fake.complete_init()
	m.set_surface(MonetizationManager.Surface.HOME)
	await get_tree().process_frame
	var banner_id: String = fake.complete_banner_load(true)
	var inter_id: String = fake.complete_interstitial_load(true)
	fake.complete_rewarded_load(true)
	var slot_before: float = m.banner_slot_px()
	_c("baseline (ads allowed): banner shown, interstitial READY, rewarded ready, slot > 0",
		m.banner_state() == MonetizationManager.BannerState.SHOWN and fake.banner_shows.has(banner_id)
		and m.interstitial_state() == MonetizationManager.InterstitialState.READY and m.is_rewarded_ready() and slot_before > 0.0)
	var consent_calls: int = fake.consent_update_calls
	var inter_loads: int = fake.interstitial_loads
	var banner_loads: int = fake.banner_loads
	m.set_ads_removed(true)
	m.note_normal_round_finalized()
	m.note_normal_round_finalized()
	m._tick_active(AdPolicy.FORCED_INTERSTITIAL_MIN_INTERVAL_SEC)
	var shown: bool = m.try_show_interstitial("round_finish", func() -> void: pass)
	m.set_surface(MonetizationManager.Surface.MAP)
	m.set_surface(MonetizationManager.Surface.HOME)
	_c("no_ads ON: banner removed (slot 0, no reload on surface change), ready interstitial discarded, automatic interstitial"
		+ " NOT shown (reason no_ads), no new interstitial load", fake.banner_removed.has(banner_id)
		and m.banner_state() == MonetizationManager.BannerState.IDLE and m.banner_slot_px() == 0.0
		and fake.banner_loads == banner_loads and fake.interstitial_removed.has(inter_id) and not shown
		and fake.interstitial_shows.is_empty() and fake.interstitial_loads == inter_loads and m.ads_removed())
	_c("no_ads ON: rewarded (player-started) still ready; consent / UMP calls unchanged", m.is_rewarded_ready()
		and fake.consent_update_calls == consent_calls and m.ads_allowed())
	m.set_ads_removed(false)
	await get_tree().process_frame
	_c("no_ads OFF again (refund revoke): banner + interstitial loading resume, slot back", fake.banner_loads == banner_loads + 1
		and fake.interstitial_loads == inter_loads + 1 and m.banner_slot_px() == slot_before)
	m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	MonetizationManager.time_scale = 1.0
	var mm_src: String = FileAccess.get_file_as_string("res://scripts/ads/monetization_manager.gd")
	_c("MonetizationManager does not read / write the save (entitlement only via set_ads_removed)",
		not mm_src.contains("SaveManager") and mm_src.contains("func set_ads_removed(value: bool) -> void:"))


# --- Helpers --------------------------------------------------------------------------------------------------------------

func _all_details() -> Array:
	var out: Array = []
	var n: int = 0
	for id: String in IapCatalog.ids():
		n += 1
		out.append(BillingBackend.product_detail(id, "TEST %d,99" % n, "TEST"))
	return out


func _none_purchasable() -> bool:
	for id: String in IapCatalog.ids():
		if _s.can_purchase(id):
			return false
	return true


func _after(product: String, times: int) -> Array:
	var grant: Dictionary = IapCatalog.grant_of(product)
	var out: Array = BASE.duplicate()
	var powers: Dictionary = grant.get("powers", {})
	var keys: Array = ["bomb", "upgrade", "shake", "clear_small"]
	for i in 4:
		out[i] = int(out[i]) + int(powers.get(keys[i], 0)) * times
	out[4] = int(out[4]) + int(grant.get("dough", 0)) * times
	return out


func _granted_once(product: String) -> bool:
	var count: int = 0
	for entry: Dictionary in SaveManager.iap_ledger().get("granted", []):
		if String(entry["product"]) == product:
			count += 1
	return _state() == _after(product, 1) and count == 1


func _ads_removed_expected(product: String) -> bool:
	return SaveManager.iap_ads_removed() == (product == N)


func _value_window() -> Dictionary:
	var start: int = T0 - StarterPack.WINDOW_SEC - 10
	return {"starter_offer": {"version": 1, "status": "active", "start_unix": start, "seen_max_unix": start}}


## Owner 2026-10-28: no-ads bundle (no_ads + 1.000, never sold twice), Value Pack follow-up window, honest value labels.
func _owner_1028() -> void:
	print("-- owner 2026-10-28: no-ads bundle / value pack / honest labels")
	_boot_fresh({})
	var b0: Array = _state()
	var bundle_ok: bool = _s.can_purchase(IapCatalog.NO_ADS_BUNDLE) and _s.purchase(IapCatalog.NO_ADS_BUNDLE)
	_f.complete_purchase(IapCatalog.NO_ADS_BUNDLE, BillingBackend.PurchaseState.PURCHASED, "nb1")
	_c("bundle: no_ads ON + exactly +1.000 Dough, owned; Remove Ads and the bundle not purchasable again", bundle_ok
		and SaveManager.iap_ads_removed() and _state() == [b0[0], b0[1], b0[2], b0[3], int(b0[4]) + 1000]
		and _s.owns(IapCatalog.NO_ADS_BUNDLE) and not _s.can_purchase(IapCatalog.REMOVE_ADS)
		and not _s.can_purchase(IapCatalog.NO_ADS_BUNDLE))
	_boot_fresh({})
	_s.purchase(IapCatalog.REMOVE_ADS)
	_f.complete_purchase(IapCatalog.REMOVE_ADS, BillingBackend.PurchaseState.PURCHASED, "ra1")
	_c("Remove Ads owner: the bundle is NOT purchasable (no_ads sold once)", SaveManager.iap_ads_removed()
		and not _s.can_purchase(IapCatalog.NO_ADS_BUNDLE) and not _s.purchase(IapCatalog.NO_ADS_BUNDLE))
	_boot_fresh({})
	_c("value pack: hidden / not purchasable while the starter window is open", not _s.is_value_offer_visible()
		and not _s.can_purchase(IapCatalog.VALUE_PACK))
	_boot_fresh(_value_window())
	var v0: Array = _state()
	var visible_ok: bool = _s.is_value_offer_visible() and _s.value_remaining_sec() > 0 and _s.purchase(IapCatalog.VALUE_PACK)
	_f.complete_purchase(IapCatalog.VALUE_PACK, BillingBackend.PurchaseState.PURCHASED, "vp1")
	_c("value pack: in its follow-up window → 6 of each power + 1.200 Dough once; then gone", visible_ok
		and _state() == [int(v0[0]) + 6, int(v0[1]) + 6, int(v0[2]) + 6, int(v0[3]) + 6, int(v0[4]) + 1200]
		and not _s.is_value_offer_visible() and not _s.can_purchase(IapCatalog.VALUE_PACK))
	var late: int = T0 - 2 * StarterPack.WINDOW_SEC - 10
	_boot_fresh({"starter_offer": {"version": 1, "status": "active", "start_unix": late, "seen_max_unix": late}})
	_c("value pack: after its window → not offered", not _s.is_value_offer_visible() and not _s.can_purchase(IapCatalog.VALUE_PACK))
	_boot_fresh(_value_window())
	_s.purchase(IapCatalog.VALUE_PACK)
	_f.complete_purchase(IapCatalog.VALUE_PACK, BillingBackend.PurchaseState.PURCHASED, "vp2")
	var granted_once: bool = _state()[4] == 500 + 1200
	_f.complete_purchase(IapCatalog.VALUE_PACK, BillingBackend.PurchaseState.PURCHASED, "vp2")
	_c("value pack: duplicate callback grants nothing twice", granted_once and _state()[4] == 500 + 1200)
	var usd: Dictionary = {IapCatalog.DOUGH_SMALL: 990000, IapCatalog.DOUGH_LARGE: 1990000, IapCatalog.DOUGH_GIANT: 3990000,
		IapCatalog.POWER_MINI: 990000, IapCatalog.POWER_SUPER: 1990000, IapCatalog.POWER_MEGA: 2990000}
	var cur: Dictionary = {}
	for id: String in usd:
		cur[id] = "USD"
	var labels: Dictionary = IapCatalog.value_labels(usd, cur)
	_c("honest labels at the USD tiers: Large +49 % (not +50), Giant +86 % + BEST VALUE, Mega +32 % + BEST VALUE, "
		+ "Super / Small / Mini none (%s)" % str(labels),
		labels[IapCatalog.DOUGH_LARGE] == {"best": false, "bonus_pct": 49}
		and labels[IapCatalog.DOUGH_GIANT] == {"best": true, "bonus_pct": 86}
		and labels[IapCatalog.POWER_MEGA] == {"best": true, "bonus_pct": 32}
		and labels[IapCatalog.POWER_SUPER] == {"best": false, "bonus_pct": 0}
		and labels[IapCatalog.DOUGH_SMALL] == {"best": false, "bonus_pct": 0}
		and labels[IapCatalog.POWER_MINI] == {"best": false, "bonus_pct": 0})
	var partial: Dictionary = IapCatalog.value_labels({IapCatalog.DOUGH_LARGE: 1990000}, {})
	cur[IapCatalog.DOUGH_GIANT] = "EUR"
	var mixed: Dictionary = IapCatalog.value_labels(usd, cur)
	_c("honest labels: unknown baseline price → none; another currency → that pack gets none",
		partial.is_empty() and not mixed.has(IapCatalog.DOUGH_GIANT) and mixed[IapCatalog.DOUGH_LARGE]["best"] == true)
	_jar()
	_drop()


## Owner 2026-10-28: Dough Jar — breaks at ≥ 500, grants the jar's amount once, resets it in the SAME transaction.
func _jar() -> void:
	print("-- owner 2026-10-28: Dough Jar")
	_c("jar rules: +1 / merge, +20 / won fixed level, cap 1500, break at 500", DoughJar.PER_MERGE == 1
		and DoughJar.PER_WIN == 20 and DoughJar.CAP == 1500 and DoughJar.MIN_BREAK == 500
		and DoughJar.fill_for_round(12, true) == 32 and DoughJar.fill_for_round(12, false) == 12)
	_boot_fresh({"dough_jar": {"version": 1, "amount": 320}})
	_c("jar 320 (< 500): not purchasable, no launch", not _s.can_purchase(IapCatalog.DOUGH_JAR)
		and not _s.purchase(IapCatalog.DOUGH_JAR) and _f.launch_calls.is_empty())
	SaveManager.add_to_jar(5000)
	_c("jar fill caps at 1500 (rest is dropped, no overflow)", SaveManager.jar_amount() == 1500
		and int((_disk()["dough_jar"] as Dictionary)["amount"]) == 1500)
	SaveManager.data["dough_jar"] = {"version": 1, "amount": 320}
	_boot_fresh({"dough_jar": {"version": 1, "amount": 750}})
	var d0: int = SaveManager.dough()
	var launched: bool = _s.purchase(IapCatalog.DOUGH_JAR)
	_f.complete_purchase(IapCatalog.DOUGH_JAR, BillingBackend.PurchaseState.PURCHASED, "jar1")
	_c("jar 750: break → +750 Dough exactly once, jar 0 in the SAME save, ledger entry", launched
		and SaveManager.dough() == d0 + 750 and SaveManager.jar_amount() == 0
		and int((_disk()["dough_jar"] as Dictionary)["amount"]) == 0 and int(_disk()["dough"]) == d0 + 750
		and _ledger_count(IapCatalog.DOUGH_JAR) == 1 and SaveManager.last_jar_break() == 750)
	SaveManager.add_to_jar(40)
	_f.complete_purchase(IapCatalog.DOUGH_JAR, BillingBackend.PurchaseState.PURCHASED, "jar1")
	_c("jar: duplicate callback / same token → nothing (jar keeps its new 40, Dough same)",
		SaveManager.dough() == d0 + 750 and SaveManager.jar_amount() == 40)
	_boot_fresh({"dough_jar": {"version": 1, "amount": 900}})
	var d1: int = SaveManager.dough()
	_s.purchase(IapCatalog.DOUGH_JAR)
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	_f.complete_purchase(IapCatalog.DOUGH_JAR, BillingBackend.PurchaseState.PURCHASED, "jar2")
	SaveFile.fault = SaveFile.Fault.NONE
	_c("jar: SAVE_FAILED rolls back (Dough same, jar 900 again, not acknowledged / consumed)",
		_s.status(IapCatalog.DOUGH_JAR) == BillingService.PurchaseStatus.SAVE_FAILED and SaveManager.dough() == d1
		and SaveManager.jar_amount() == 900 and _f.ack_calls.is_empty() and _f.consume_calls.is_empty())
	_c("jar: unreadable block → 0 (fail-closed: nothing to break)", DoughJar.sanitize_amount("x") == 0
		and DoughJar.sanitize_amount({"version": 2, "amount": 900}) == 0
		and DoughJar.sanitize_amount({"version": 1, "amount": 99999}) == 1500)


func _ledger_count(product: String) -> int:
	var count: int = 0
	for entry: Dictionary in SaveManager.iap_ledger().get("granted", []):
		if String(entry["product"]) == product:
			count += 1
	return count


func _disk() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.save_path))
	return parsed if parsed is Dictionary else {}


func _state() -> Array:
	return [SaveManager.powerup_count(PowerUp.Type.BOMB), SaveManager.powerup_count(PowerUp.Type.UPGRADE),
		SaveManager.powerup_count(PowerUp.Type.SHAKE), SaveManager.powerup_count(PowerUp.Type.CLEAR_SMALL),
		SaveManager.dough()]


func _ledger_size() -> int:
	return (SaveManager.iap_ledger().get("granted", []) as Array).size()


func _entry(token: String) -> Dictionary:
	return StarterPack.ledger_entry(SaveManager.iap_ledger(), StarterPack.hash_token(token))


func _entry_hash(token_hash: String) -> Dictionary:
	return StarterPack.ledger_entry(SaveManager.iap_ledger(), token_hash)


func _on_play(token: String) -> bool:
	for p: Dictionary in _f.owned:
		if String(p["token"]) == token:
			return true
	return false


func _on_update(product: String, value: int) -> void:
	_updates.append([product, value])


func _last_update(product: String) -> int:
	for i in range(_updates.size() - 1, -1, -1):
		if String(_updates[i][0]) == product:
			return int(_updates[i][1])
	return -1


func _count_updates(product: String, value: int) -> int:
	var n: int = 0
	for item: Array in _updates:
		if String(item[0]) == product and int(item[1]) == value:
			n += 1
	return n


## Fresh fixture save + fresh Play (fake) + connected service with all 8 prices.
func _boot_fresh(extra: Dictionary) -> void:
	SaveFile.fault = SaveFile.Fault.NONE
	_reset(extra)
	_drop()
	_updates.clear()
	_f = FakeBillingBackend.new()
	_f.auto_connect = true
	_f.auto_details = true
	_f.auto_query = true
	_f.details = _all_details()
	_start()


## Same Play state, new service (process restart without reload).
func _reboot() -> void:
	_drop()
	if _f == null:
		_f = FakeBillingBackend.new()
		_f.auto_connect = true
		_f.auto_details = true
		_f.auto_query = true
		_f.details = _all_details()
	_f.ack_calls.clear()
	_f.consume_calls.clear()
	_start()


func _reboot_with_load() -> void:
	_drop()
	SaveManager.load_game()
	_f.ack_calls.clear()
	_f.consume_calls.clear()
	_start()


## Uninstall + reinstall: the save is gone (new player), Play state stays.
func _reinstall() -> void:
	_drop()
	_clean()
	SaveManager.load_game()
	_f.ack_calls.clear()
	_f.consume_calls.clear()
	_start()


func _start() -> void:
	_s = BillingService.create(_f)
	_s.auto_reconnect = false
	_s.purchase_updated.connect(_on_update)
	_s.entitlements_changed.connect(func() -> void: _entitlement_signals += 1)
	add_child(_s)


func _drop() -> void:
	if _s != null and is_instance_valid(_s):
		remove_child(_s)
		_s.free()
	_s = null


func _reset(extra: Dictionary) -> void:
	SaveFile.fault = SaveFile.Fault.NONE
	_clean()
	var content: Dictionary = {"highest_level_unlocked": 5, "dough": 500, "total_merges": 40,
		"powerups": {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "age_ad_band": "ADULT",
		"next_age_transition_date": "", "player_meta_version": 1, "player_xp": 0, "total_rounds_played": 0,
		"starter_offer": {"version": 1, "status": "active", "start_unix": T0, "seen_max_unix": T0}}
	for key in extra:
		content[key] = extra[key]
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(content, "\t"))
	file.close()
	SaveManager.load_game()


func _bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(PATH) if FileAccess.file_exists(PATH) else PackedByteArray()


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _clean() -> void:
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
