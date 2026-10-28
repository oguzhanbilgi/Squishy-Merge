class_name BillingService
extends Node
## Real-money purchase service — every IapCatalog product (8 + owner 2026-10-28 additions; docs/monetization/IAP_CONTRACT.md §2) incl. the TASK/062 Starter
## Pack. Connection state machine + Play product details (prices) + one purchase flow at a time + restore + acknowledge /
## consume. Backend-agnostic (BillingBackend: PlayBillingBackend in production, FakeBillingBackend in tests). NOT an
## autoload: a node under Main (MonetizationManager.create pattern) — integration by the lead (bill/INTEGRATION_STEPS.md).
##
## FLAGS: `create` returns null unless `IapCatalog.store_enabled` (paid store, default OFF) or the legacy Starter Pack flag
## `StarterPack.billing_enabled` (default OFF) is on — no node, no plugin, no connection. No plugin / no Play → null too.
##
## GRANT RULES (UI never grants; only this service calls SaveManager.grant_iap_checked):
##   0. AUTHENTICITY (RC P1-3 / P1-4): a PURCHASED purchase is used ONLY if quantity == 1 and PurchaseVerifier accepts it
##      (Play SHA1withRSA signature over originalJson with the project's Play licensing public key + package / token /
##      product / quantity bound in the signed JSON). Otherwise: no grant, no acknowledge, no consume, status FAILED
##      (Play refunds an unacknowledged payment after 3 days). No key configured → nothing is offered or granted.
##   1. Accept only Play state PURCHASED of a catalog product. PENDING → no grant, no ack / consume, status PAYMENT_PENDING.
##   2. One transaction: items (IapCatalog.grant_of) + token-hash ledger (+ starter offer status) in ONE checked save;
##      SAVE_FAILED rolls back. Same token never granted twice (ledger → DUPLICATE).
##   3. Play side ONLY after the grant is durable (the canonical save file holds the ledger entry): acknowledge every
##      product first ("acknowledged" = durably granted in some save), then CONSUME consumables. Ack / consume failure →
##      retried on the next reconcile (connect + every app resume) inside Play's 3-day window.
##   4. Missed callback / reinstall / other device: queryPurchases on connect + resume → the same single path.
##        unacknowledged + not in ledger → paid but never granted anywhere → GRANT (any product)
##        acknowledged + not in ledger → granted in another save: remove-ads entitlement is re-derived, starter items follow
##        StarterPack.restore_policy, consumables are NOT granted again (only consumed / cleaned up)
##   5. Refund / revoke (client-side signal only): an owned remove-ads purchase missing from consecutive successful queries
##      → `no_ads` revoked (SaveManager.note_iap_query). Consumed items cannot be clawed back (policy R1).
## Raw purchase tokens are never written or logged (only SHA-256 in the save; raw tokens live in memory for ack / consume).

enum State { DISCONNECTED, CONNECTING, READY }
## Contract §2 per-product status.
enum PurchaseStatus { IDLE, LAUNCHING, PAYMENT_PENDING, GRANTED, SAVE_PENDING, SAVE_FAILED, CANCELLED, FAILED,
	ALREADY_OWNED, UNAVAILABLE }
## Legacy Starter Pack outcome (TASK/062 Phase 1B; `purchase_outcome`, starter product only).
enum Outcome { GRANTED, SAVE_PENDING, SAVE_FAILED, PAYMENT_PENDING, CANCELLED, FAILED, ALREADY_OWNED }
## Legacy Starter Pack card state.
enum CardState { HIDDEN, OFFER, BUSY, PAYMENT_PENDING }

signal state_changed(state: int)
## Prices / availability / ownership changed (re-read `price_text`, `can_purchase`, `owns`).
signal products_changed
## A product's PurchaseStatus changed (feedback: GRANTED celebrate; SAVE_PENDING "saving"; SAVE_FAILED "could not save";
## PAYMENT_PENDING "pending"; CANCELLED silent; FAILED / UNAVAILABLE short error; ALREADY_OWNED silent).
signal purchase_updated(product_id: String, status: int)
## `no_ads` (or any entitlement) changed: granted, restored or revoked.
signal entitlements_changed
## Legacy (TASK/062 Phase 1B Starter Pack card): any change affecting the starter card.
signal offer_changed
## Legacy: starter product outcome; `restored` = came from queryPurchases.
signal purchase_outcome(outcome: int, restored: bool)

const RECONNECT_DELAYS_SEC: Array[float] = [2.0, 8.0, 30.0]
## A purchase sheet open longer than this when the app resumes is treated as stale (CTA usable again).
const STALE_FLOW_MSEC: int = 120000

var auto_reconnect: bool = true

var _backend: BillingBackend
var _state: State = State.DISCONNECTED
## product_id → normalised detail (only entries with a Play-formatted price).
var _details: Dictionary = {}
## The ONE in-flight purchase flow, app-wide ("" = none).
var _flow_product: String = ""
var _flow_started_msec: int = 0
var _status: Dictionary = {}
## token hash → product_id for Play PENDING purchases.
var _pending: Dictionary = {}
## product_id → true: owned on Play but this save will not get it (MARK_OWNED_ONLY / already owned / corrupt ledger).
var _play_owned: Dictionary = {}
## Session memory only: token hash → raw token / product (ack → consume chaining). Never persisted, never logged.
var _tokens: Dictionary = {}
var _token_product: Dictionary = {}
var _ack_in_flight: Dictionary = {}
var _acked: Dictionary = {}
var _consume_in_flight: Dictionary = {}
var _consumed: Dictionary = {}
var _reconnect_attempt: int = 0
## RC P1-3: signature / binding check (key from the project settings, read once at `create`).
var _verifier: PurchaseVerifier = null
## Session memory: token hash → true for purchases refused as unauthentic (FAILED reported once, not on every query).
var _refused: Dictionary = {}


## May the billing service exist (paid-store flag or the legacy Starter Pack flag)?
static func service_enabled() -> bool:
	return IapCatalog.store_enabled or StarterPack.billing_enabled


static func create(backend: BillingBackend = null) -> BillingService:
	if not service_enabled():
		return null
	if backend == null:
		backend = PlayBillingBackend.create()
	if backend == null:
		return null
	var service := BillingService.new()
	service.name = "BillingService"
	service._backend = backend
	service._verifier = PurchaseVerifier.from_project()
	return service


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backend.connected.connect(_on_connected)
	_backend.disconnected.connect(_on_disconnected)
	_backend.connect_failed.connect(_on_connect_failed)
	_backend.product_details_received.connect(_on_details)
	_backend.product_details_failed.connect(_on_details_failed)
	_backend.purchases_updated.connect(_on_purchases_updated)
	_backend.purchase_failed.connect(_on_purchase_failed)
	_backend.purchases_queried.connect(_on_purchases_queried)
	_backend.purchases_query_failed.connect(_on_query_failed)
	_backend.acknowledge_finished.connect(_on_acknowledge_finished)
	_backend.consume_finished.connect(_on_consume_finished)
	SaveManager.iap_entitlements_changed.connect(_on_entitlements_changed)
	_backend.attach(self)
	connect_billing()


func _exit_tree() -> void:
	if SaveManager.iap_entitlements_changed.is_connected(_on_entitlements_changed):
		SaveManager.iap_entitlements_changed.disconnect(_on_entitlements_changed)
	if _backend != null:
		_backend.end_connection()


# --- Contract §2 reads ---------------------------------------------------------------------------------------------------

func backend() -> BillingBackend:
	return _backend


func state() -> State:
	return _state


## Can purchases be verified at all (Play licensing public key configured + parsable)? False → nothing is offered.
func purchases_verifiable() -> bool:
	return _verifier != null and _verifier.has_key()


## Flag on + connected + Play details (price) loaded for at least one offered product + purchase verification possible.
func is_store_available() -> bool:
	if _state != State.READY or not purchases_verifiable():
		return false
	for id: String in IapCatalog.ids():
		if _flag_for(id) and not price_text(id).is_empty():
			return true
	return false


## Play's formatted localized price, or "" (not loaded → the product is NOT offered). No price in code.
func price_text(product_id: String) -> String:
	return String((_details.get(product_id, {}) as Dictionary).get("formatted_price", ""))


## Play's price in micros (0 = unknown) and currency — ONLY for the Shop's honest value labels (IapCatalog.value_labels);
## never shown as a price.
func price_micros(product_id: String) -> int:
	return int((_details.get(product_id, {}) as Dictionary).get("price_micros", 0))


func price_currency(product_id: String) -> String:
	return String((_details.get(product_id, {}) as Dictionary).get("currency_code", ""))


func can_purchase(product_id: String) -> bool:
	if not IapCatalog.is_known(product_id) or not _flag_for(product_id):
		return false
	if _state != State.READY or price_text(product_id).is_empty() or not _flow_product.is_empty():
		return false
	if not purchases_verifiable():
		return false
	if _pending.values().has(product_id) or not SaveManager.starter_ledger_ok():
		return false
	if not IapCatalog.is_consumable(product_id) and owns(product_id):
		return false
	# Owner 2026-10-28: `no_ads` is never sold twice (Remove Ads ↔ the no-ads bundle).
	if IapCatalog.removes_ads(product_id) and ads_removed():
		return false
	if product_id == IapCatalog.VALUE_PACK:
		return is_value_offer_visible()
	# Owner 2026-10-28: the Dough Jar breaks only when it holds at least DoughJar.MIN_BREAK.
	if product_id == IapCatalog.DOUGH_JAR:
		return DoughJar.can_break(SaveManager.jar_amount())
	if product_id == StarterPack.PRODUCT_ID:
		return StarterPack.is_offer_visible(SaveManager.starter_offer_block(), StarterPack.now_unix(), true,
			_play_owned.has(product_id), SaveManager.starter_ledger_ok())
	return true


## Opens the Play purchase sheet (at most ONE flow app-wide — a double tap launches once). No grant here.
func purchase(product_id: String) -> bool:
	if not can_purchase(product_id):
		return false
	if not _backend.launch_purchase(product_id):
		_set_status(product_id, PurchaseStatus.UNAVAILABLE)
		return false
	_flow_product = product_id
	_flow_started_msec = Time.get_ticks_msec()
	_set_status(product_id, PurchaseStatus.LAUNCHING)
	return true


func status(product_id: String) -> int:
	return int(_status.get(product_id, PurchaseStatus.IDLE))


## Owned by this save (starter once ever, active remove-ads) or owned on Play but not granted to this save.
func owns(product_id: String) -> bool:
	return SaveManager.iap_owns(product_id) or _play_owned.has(product_id)


func ads_removed() -> bool:
	return SaveManager.iap_ads_removed()


## Restore purchases: re-query Play (reconnect first if needed) → same grant path; entitlements re-derived.
func restore() -> void:
	if _state == State.DISCONNECTED:
		_reconnect_attempt = 0
		connect_billing()
		return
	reconcile()


func is_purchase_in_flight() -> bool:
	return not _flow_product.is_empty()


func flow_product() -> String:
	return _flow_product


# --- Legacy Starter Pack API (TASK/062 Phase 1B — kept for the card + tests) --------------------------------------------

func has_price() -> bool:
	return not starter_price_text().is_empty()


func starter_price_text() -> String:
	return price_text(StarterPack.PRODUCT_ID)


func is_payment_pending() -> bool:
	return _pending.values().has(StarterPack.PRODUCT_ID)


func is_owned_on_play() -> bool:
	return _play_owned.has(StarterPack.PRODUCT_ID)


func card_state(now: int = -1) -> CardState:
	if not StarterPack.flags_on() or not purchases_verifiable():
		return CardState.HIDDEN
	if SaveManager.starter_pack_owned() or is_owned_on_play():
		return CardState.HIDDEN
	if is_payment_pending():
		return CardState.PAYMENT_PENDING
	var at: int = now if now >= 0 else StarterPack.now_unix()
	if not StarterPack.is_offer_visible(SaveManager.starter_offer_block(), at, has_price(), is_owned_on_play(),
			SaveManager.starter_ledger_ok()):
		return CardState.HIDDEN
	return CardState.BUSY if is_purchase_in_flight() else CardState.OFFER


func is_offer_visible(now: int = -1) -> bool:
	return card_state(now) == CardState.OFFER


func remaining_sec(now: int = -1) -> int:
	return SaveManager.starter_offer_remaining(now if now >= 0 else StarterPack.now_unix())


## Owner 2026-10-28 — the one-time Value Pack follow-up offer (StarterPack follow-up window: after the starter offer expired
## unbought, the same 72 h rule once more). Visible = flag + verifiable + Play price + window ACTIVE + not owned.
func is_value_offer_visible(now: int = -1) -> bool:
	if not IapCatalog.store_enabled or not purchases_verifiable():
		return false
	if price_text(IapCatalog.VALUE_PACK).is_empty() or owns(IapCatalog.VALUE_PACK):
		return false
	var at: int = now if now >= 0 else StarterPack.now_unix()
	return SaveManager.value_offer_state(at) == StarterPack.State.ACTIVE


## Owner 2026-10-28: Dough Jar amount (the store card's fill bar; the save is the single truth).
func jar_amount() -> int:
	return SaveManager.jar_amount()


func value_remaining_sec(now: int = -1) -> int:
	return SaveManager.value_offer_remaining(now if now >= 0 else StarterPack.now_unix())


func buy_starter_pack() -> bool:
	if card_state() != CardState.OFFER:
		return false
	return purchase(StarterPack.PRODUCT_ID)


# --- Actions --------------------------------------------------------------------------------------------------------------

func connect_billing() -> void:
	if _state != State.DISCONNECTED:
		return
	_set_state(State.CONNECTING)
	_backend.start_connection()


## Main: NOTIFICATION_APPLICATION_RESUMED. Re-query purchases (missed callbacks, pending payments completed while away,
## acknowledge / consume retries).
func on_app_resumed() -> void:
	if not _flow_product.is_empty() and Time.get_ticks_msec() - _flow_started_msec > STALE_FLOW_MSEC:
		var stale: String = _flow_product
		_flow_product = ""
		_set_status(stale, PurchaseStatus.IDLE)
	if _state == State.DISCONNECTED:
		_reconnect_attempt = 0
		connect_billing()
		return
	if _state != State.READY:
		return
	if _details.is_empty():
		_request_details()
	reconcile()


func reconcile() -> void:
	if _state == State.READY:
		_backend.query_purchases()


# --- Backend signals ------------------------------------------------------------------------------------------------------

func _on_connected() -> void:
	_reconnect_attempt = 0
	_set_state(State.READY)
	_request_details()
	reconcile()


func _on_disconnected() -> void:
	_lost_connection()


func _on_connect_failed(_code: int, _message: String) -> void:
	_lost_connection()


func _lost_connection() -> void:
	var open: String = _flow_product
	_flow_product = ""
	_set_state(State.DISCONNECTED)
	if not open.is_empty():
		_set_status(open, PurchaseStatus.UNAVAILABLE)
	_changed()
	_schedule_reconnect()


func _on_details(list: Array) -> void:
	var found: Dictionary = {}
	for item: Variant in list:
		if not item is Dictionary:
			continue
		var id: String = String((item as Dictionary).get("product_id", ""))
		if IapCatalog.is_known(id) and not String((item as Dictionary).get("formatted_price", "")).is_empty():
			found[id] = (item as Dictionary).duplicate()
	_details = found
	_changed()


func _on_details_failed(_code: int, _message: String) -> void:
	_details = {}
	_changed()


func _on_purchases_updated(list: Array) -> void:
	var flow: String = _flow_product
	_flow_product = ""
	_handle(list, false)
	# RC P2-7: OK with an empty / foreign list (AAR: null purchases) — the flow is over, the CTA must not stay BUSY.
	if not flow.is_empty() and status(flow) == PurchaseStatus.LAUNCHING:
		_set_status(flow, PurchaseStatus.IDLE)
	_changed()


func _on_purchase_failed(code: int, _message: String) -> void:
	var product: String = _flow_product
	_flow_product = ""
	match code:
		BillingBackend.Response.USER_CANCELED:
			_report(product, PurchaseStatus.CANCELLED, Outcome.CANCELLED, false)
		BillingBackend.Response.ITEM_ALREADY_OWNED:
			# Already owned on this account (other device / reinstall / missed callback): the single path is a query.
			_report(product, PurchaseStatus.ALREADY_OWNED, Outcome.ALREADY_OWNED, false)
			reconcile()
		_:
			_report(product, PurchaseStatus.FAILED, Outcome.FAILED, false)
			# RC P2-6: after NETWORK_ERROR / ERROR / SERVICE_* the payment may still have gone through → re-query now.
			reconcile()
	_changed()


func _on_purchases_queried(list: Array) -> void:
	_pending.clear()
	var present: Array = _handle(list, true)
	# Without a verification key nothing on Play can be trusted (or granted): do not count refund "misses" either.
	if purchases_verifiable():
		SaveManager.note_iap_query(present)
	_changed()


func _on_query_failed(_code: int, _message: String) -> void:
	pass


func _on_acknowledge_finished(token: String, ok: bool, _code: int) -> void:
	var token_hash: String = StarterPack.hash_token(token)
	_ack_in_flight.erase(token_hash)
	if not ok:
		return
	_acked[token_hash] = true
	if IapCatalog.is_consumable(String(_token_product.get(token_hash, ""))):
		_consume(token_hash)


func _on_consume_finished(token: String, ok: bool, _code: int) -> void:
	var token_hash: String = StarterPack.hash_token(token)
	_consume_in_flight.erase(token_hash)
	if not ok:
		return
	_consumed[token_hash] = true
	SaveManager.mark_iap_consumed(token_hash)


func _on_entitlements_changed() -> void:
	entitlements_changed.emit()
	_changed()


# --- Grant ---------------------------------------------------------------------------------------------------------------

## Returns the token hashes of AUTHENTIC PURCHASED catalog purchases in `list` (revocation input for queries).
func _handle(list: Array, restored: bool) -> Array:
	var present: Array = []
	for raw: Variant in list:
		var p: Dictionary = _normalize(raw)
		if p.is_empty():
			continue
		var product: String = ""
		for id: String in p["product_ids"]:
			if IapCatalog.is_known(id):
				product = id
				break
		if product.is_empty():
			continue
		var token_hash: String = StarterPack.hash_token(String(p["token"]))
		match int(p["state"]):
			BillingBackend.PurchaseState.PENDING:
				var fresh: bool = not _pending.has(token_hash)
				_pending[token_hash] = product
				if fresh:
					_set_status(product, PurchaseStatus.PAYMENT_PENDING)
					if not restored and product == StarterPack.PRODUCT_ID:
						purchase_outcome.emit(Outcome.PAYMENT_PENDING, false)
			BillingBackend.PurchaseState.PURCHASED:
				_pending.erase(token_hash)
				if authenticity(p, product) != PurchaseVerifier.Verdict.OK:
					_refuse(product, token_hash, restored)
				else:
					_tokens[token_hash] = String(p["token"])
					_token_product[token_hash] = product
					present.append(token_hash)
					_grant(p, product, token_hash, restored)
	return present


## RC P1-3 / P1-4: quantity must be 1 (multi-quantity is OFF in Play Console), then the signature + JSON binding.
func authenticity(p: Dictionary, product: String) -> int:
	if int(p.get("quantity", 0)) != 1:
		return PurchaseVerifier.Verdict.QUANTITY
	if _verifier == null:
		return PurchaseVerifier.Verdict.NO_KEY
	return _verifier.check(p, product)


## Unauthentic / multi-quantity PURCHASED purchase: no grant, no acknowledge, no consume (the raw token is not even kept)
## → FAILED, reported once per token per session (queries repeat it on every resume).
func _refuse(product: String, token_hash: String, restored: bool) -> void:
	if _refused.has(token_hash):
		return
	_refused[token_hash] = true
	_report(product, PurchaseStatus.FAILED, Outcome.FAILED, restored)


func _grant(p: Dictionary, product: String, token_hash: String, restored: bool) -> void:
	var g: Dictionary = SaveManager.StarterGrantResult
	var acked: bool = bool(p["acknowledged"]) or _acked.has(token_hash)
	var result: int = SaveManager.grant_iap_checked(product, token_hash, int(p["state"]), acked, StarterPack.now_unix())
	match result:
		g.GRANTED:
			_report(product, PurchaseStatus.GRANTED, Outcome.GRANTED, restored)
		g.SAVE_PENDING:
			_report(product, PurchaseStatus.SAVE_PENDING, Outcome.SAVE_PENDING, restored)
		g.SAVE_FAILED:
			_report(product, PurchaseStatus.SAVE_FAILED, Outcome.SAVE_FAILED, restored)
		g.ALREADY_OWNED, g.LEDGER_CORRUPT, g.LEDGER_FULL:
			if not IapCatalog.is_consumable(product):
				_play_owned[product] = true
			if not restored:
				_report(product, PurchaseStatus.ALREADY_OWNED, Outcome.ALREADY_OWNED, false)
		g.RESTORE_SKIPPED:
			if not IapCatalog.is_consumable(product):
				_play_owned[product] = true
		_:
			pass  # DUPLICATE (duplicate callback / same token: no second grant) · NOT_PURCHASED · INVALID
	_settle_play(p, product, token_hash, acked, result == g.RESTORE_SKIPPED)


## Play-side settlement ONLY after a durable grant: acknowledge (all products) → consume (consumables).
func _settle_play(p: Dictionary, product: String, token_hash: String, acked: bool, granted_elsewhere: bool) -> void:
	if not acked:
		if SaveManager.iap_grant_is_durable(token_hash):
			_acknowledge(token_hash, String(p["token"]))
		return
	if not IapCatalog.is_consumable(product):
		return
	if granted_elsewhere:
		_consume(token_hash)
		return
	var entry: Dictionary = StarterPack.ledger_entry(SaveManager.iap_ledger(), token_hash)
	if not entry.is_empty() and not bool(entry.get("consumed", false)):
		_consume(token_hash)


func _acknowledge(token_hash: String, token: String) -> void:
	if _acked.has(token_hash) or _ack_in_flight.has(token_hash):
		return
	_ack_in_flight[token_hash] = true
	_backend.acknowledge(token)


func _consume(token_hash: String) -> void:
	if _consumed.has(token_hash) or _consume_in_flight.has(token_hash) or not _tokens.has(token_hash):
		return
	_consume_in_flight[token_hash] = true
	_backend.consume(String(_tokens[token_hash]))


static func _normalize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var src: Dictionary = raw
	var token: Variant = src.get("token")
	if typeof(token) != TYPE_STRING or String(token).is_empty():
		return {}
	var ids: Array[String] = []
	var raw_ids: Variant = src.get("product_ids")
	if raw_ids is Array or raw_ids is PackedStringArray:
		for id: Variant in raw_ids:
			if typeof(id) == TYPE_STRING or typeof(id) == TYPE_STRING_NAME:
				ids.append(String(id))
	var state_raw: Variant = src.get("state")
	var state_value: int = int(state_raw) if (typeof(state_raw) == TYPE_INT or typeof(state_raw) == TYPE_FLOAT) else -1
	# Missing quantity = Play's default 1 (the signed JSON is checked as well); non-numeric → 0 (refused).
	var quantity_raw: Variant = src.get("quantity", 1)
	var quantity: int = int(quantity_raw) if (typeof(quantity_raw) == TYPE_INT or typeof(quantity_raw) == TYPE_FLOAT) else 0
	var signed_data: Variant = src.get("original_json", "")
	var signature: Variant = src.get("signature", "")
	return {"product_ids": ids, "token": String(token), "state": state_value,
		"acknowledged": src.get("acknowledged") == true, "quantity": quantity,
		"original_json": String(signed_data) if typeof(signed_data) == TYPE_STRING else "",
		"signature": String(signature) if typeof(signature) == TYPE_STRING else ""}


# --- Internal ------------------------------------------------------------------------------------------------------------

## Offer flag per product: the starter pack follows StarterPack.flags_on(); the 7 store products need IapCatalog.store_enabled.
func _flag_for(product_id: String) -> bool:
	if product_id == StarterPack.PRODUCT_ID:
		return StarterPack.flags_on()
	return IapCatalog.store_enabled


func _report(product: String, status_value: int, legacy: int, restored: bool) -> void:
	if product.is_empty():
		return
	_set_status(product, status_value)
	if product == StarterPack.PRODUCT_ID:
		purchase_outcome.emit(legacy, restored)


func _set_status(product: String, value: int) -> void:
	if product.is_empty():
		return
	_status[product] = value
	purchase_updated.emit(product, value)
	offer_changed.emit()


func _changed() -> void:
	products_changed.emit()
	offer_changed.emit()


func _request_details() -> void:
	_backend.query_product_details(PackedStringArray(IapCatalog.ids()))


func _schedule_reconnect() -> void:
	if not auto_reconnect or _reconnect_attempt >= RECONNECT_DELAYS_SEC.size() or not is_inside_tree():
		return
	var delay: float = RECONNECT_DELAYS_SEC[_reconnect_attempt]
	_reconnect_attempt += 1
	get_tree().create_timer(delay, true).timeout.connect(func() -> void:
		if is_inside_tree():
			connect_billing())


func _set_state(value: State) -> void:
	if _state == value:
		return
	_state = value
	state_changed.emit(value)
