extends Node
## Store V4 (release sprint, 2026-10-20) — headless regression test of the real-money store inside Shop V3.
##
##   godot --headless --audio-driver Dummy --path . res://tools/store_v4_test.tscn
##
## Uses the real Shop scene + the contract test double (`tools/store_billing_double.gd`, drives the TEST
## FakeBillingBackend). NO real Play / money. Prices are fake "TEST …" strings. The save is snapshotted and the save file
## must stay byte-identical (the store UI never writes; the double never grants).
##
## Sections:
##   A  flag OFF / unavailable: no service · flag OFF · not connected · no details → NO paid node, chip, text; the Shop is
##      the approved Shop V3 (same visible node tree, rects and texts as without a service; category bar rect = V3)
##   B  flag ON + all 8 TEST prices: 6 categories (scrollable bar), every card (name, contents, TEST price, tags, Remove Ads
##      EN + TR sentence), section order, no discount / old price / savings text, layout at 720×1280 and 720×1560
##   C  purchase flow: confirm window (dismiss by CANCEL / X / dim / BACK), BACK closes the window first, double tap on
##      BUY = one launch, double tap on a card = one window, in flight / busy states, GRANTED / PENDING / FAILED /
##      CANCELLED / ALREADY_OWNED / SAVE_PENDING / SAVE_FAILED / UNAVAILABLE feedback
##   D  starter offer: active (timer + ONE-TIME) / in flight / pending / expired / bought
##   E  missing details: a product without a price has no card and no button; empty section + chip hidden
##   F  runtime locale switch EN ↔ TR re-labels everything
##   G  store lost after being shown → back to the Shop V3 layout

const SHOP_SCENE: PackedScene = preload("res://scenes/ui/shop_screen.tscn")
const DOUBLE: GDScript = preload("res://tools/store_billing_double.gd")
const LOCALE: GDScript = preload("res://tools/store_locale.gd")
const TEST_PRICES: Dictionary = {
	"starter_pack_v1": "TEST 4,99", "power_mini_v1": "TEST 0,99", "power_super_v1": "TEST 1,99",
	"power_mega_v1": "TEST 3,99", "dough_small_v1": "TEST 0,49", "dough_large_v1": "TEST 1,49",
	"dough_giant_v1": "TEST 2,99", "remove_ads_lifetime_v1": "TEST 5,99",
	"no_ads_bundle_v1": "TEST 7,99", "value_pack_v1": "TEST 3,49", "dough_jar_v1": "TEST 1,99",
}
## Words a fake discount / old price / savings would need (EN + TR) — none may appear anywhere in the store.
const DISCOUNT_WORDS: Array[String] = ["%", "% OFF", "SAVINGS", "SAVE UP", "BEST", "VALUE", "WAS ", "OLD PRICE",
	"İNDİRİM", "INDIRIM", "KAZANÇ", "FIRSAT", "POPULAR", "POPÜLER", "₺", "$", "€", "USD", "TRY", "FREE GIFT", "BONUS"]

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved: Dictionary = {}
var _save_bytes: PackedByteArray = PackedByteArray()
var _overlay_events: int = 0
var _shop: CanvasLayer


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved = SaveManager.data.duplicate(true)
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		_save_bytes = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] watchdog: test did not finish in 240 s")
			SaveManager.data = _saved
			get_tree().quit(2))
	SaveManager.data["onboarding_completed"] = true
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()
	SaveManager.data["dough"] = 335
	# Owner 2026-10-28: the starter countdown text is shown only for the ADULT age band (TEEN: none).
	SaveManager.data["age_ad_band"] = "ADULT"
	SaveManager.data["next_age_transition_date"] = ""
	get_window().size = Vector2i(720, 1280)
	await _frames(2)
	_c("store.csv translations registered for the test (en + tr)", LOCALE.register() == 2)
	LOCALE.use("en")
	await _section_a()
	await _section_b()
	await _section_c()
	await _section_d()
	await _section_e()
	await _section_f()
	await _section_g()
	await _section_h()
	LOCALE.use("en")
	SaveManager.data = _saved
	var after: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) \
		if FileAccess.file_exists(SaveManager.SAVE_PATH) else PackedByteArray()
	_c("save file byte-identical (store UI never writes, double never grants)", after == _save_bytes)
	_finished = true
	print("=== SONUC: %d/%d kontrol, %d kaldi ===" % [_checks - _fails, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Owner 2026-10-28: no-ads bundle, Value Pack follow-up card, honest value labels, TEEN countdown.
func _section_h() -> void:
	print("-- H: owner 2026-10-28 — bundle / value pack / honest labels / TEEN countdown")
	LOCALE.use("en")
	var shop: CanvasLayer = await _new_shop()
	var d = _double()
	shop.set_billing(d)
	await _frames(3)
	var bundle: StoreProductCard = _card(IapCatalog.NO_ADS_BUNDLE)
	_c("H bundle: REMOVE ADS section shows NO ADS + DOUGH (TEST price, LIFETIME tag, 1.000 Dough art) next to Remove Ads",
		bundle != null and bundle.visible and bundle.name_text() == "NO ADS + DOUGH" and bundle.button_text() == "TEST 7,99"
		and bundle.tag_text() == "LIFETIME" and Array(bundle.art().count_texts()) == [StoreText.amount(1000)] and _card(IapCatalog.REMOVE_ADS).visible)
	var value_card: StoreProductCard = _card(IapCatalog.VALUE_PACK)
	_c("H value pack: hidden while its follow-up window is closed", value_card != null and not value_card.visible)
	d.value_offer_open = true
	d.products_changed.emit()
	await _frames(2)
	_c("H value pack: visible in SPECIAL OFFER (VALUE PACK, ONE-TIME, ×6 + 1,200, TEST price, buyable)",
		value_card.visible and value_card.name_text() == "VALUE PACK" and value_card.tag_text() == "ONE-TIME"
		and Array(value_card.art().count_texts()) == ["×6", "×6", "×6", "×6", StoreText.amount(1200)] and value_card.can_buy()
		and _store().section_header(ShopStore.KEY_OFFER).visible)
	_c("H labels: no Play micros → no value label anywhere", _card(IapCatalog.DOUGH_GIANT).value_texts().is_empty()
		and _card(IapCatalog.POWER_MEGA).value_texts().is_empty())
	d.micros = {IapCatalog.DOUGH_SMALL: 990000, IapCatalog.DOUGH_LARGE: 1990000, IapCatalog.DOUGH_GIANT: 3990000,
		IapCatalog.POWER_MINI: 990000, IapCatalog.POWER_SUPER: 1990000, IapCatalog.POWER_MEGA: 2990000}
	d.products_changed.emit()
	await _frames(2)
	_c("H labels at USD tiers: Giant BEST VALUE + '+86%', Large '+49%', Mega BEST VALUE + '+32%', Small / Mini / Super none",
		Array(_card(IapCatalog.DOUGH_GIANT).value_texts()) == ["BEST VALUE", "+86%"]
		and Array(_card(IapCatalog.DOUGH_LARGE).value_texts()) == ["+49%"]
		and Array(_card(IapCatalog.POWER_MEGA).value_texts()) == ["BEST VALUE", "+32%"]
		and _card(IapCatalog.DOUGH_SMALL).value_texts().is_empty() and _card(IapCatalog.POWER_SUPER).value_texts().is_empty()
		and _card(IapCatalog.POWER_MINI).value_texts().is_empty())
	_c("H the starter countdown shows for ADULT", not _store().offer_card().timer_text().is_empty())
	SaveManager.data["age_ad_band"] = "TEEN"
	SaveManager.data["next_age_transition_date"] = "2030-01-01"
	_store().refresh()
	await _frames(2)
	_c("H TEEN (13–17): no countdown text (window still applies — card still offered)", _store().offer_card().visible
		and _store().offer_card().timer_text().is_empty())
	SaveManager.data["age_ad_band"] = "ADULT"
	SaveManager.data["next_age_transition_date"] = ""
	d.set_owned(IapCatalog.REMOVE_ADS, true)
	await _frames(2)
	_c("H Remove Ads owner: bundle hidden, Remove Ads ✓ OWNED", not bundle.visible
		and _card(IapCatalog.REMOVE_ADS).card_state() == StoreProductCard.CardState.OWNED)
	d.set_owned(IapCatalog.REMOVE_ADS, false)
	d.set_owned(IapCatalog.NO_ADS_BUNDLE, true)
	await _frames(2)
	_c("H bundle owner: Remove Ads card hidden, bundle ✓ OWNED", not _card(IapCatalog.REMOVE_ADS).visible
		and bundle.visible and bundle.card_state() == StoreProductCard.CardState.OWNED)
	# Owner 2026-10-28 Dough Jar card.
	var jar: StoreProductCard = _card(IapCatalog.DOUGH_JAR)
	d.jar_value = 320
	d.products_changed.emit()
	await _frames(2)
	_c("H jar 320: DOUGH JAR wide card at the top of DOUGH, bar '320 / 1 500', CTA disabled 'FILLING' (price shown), no "
		+ "countdown / overflow text", jar != null and jar.visible and jar.is_wide() and jar.name_text() == "DOUGH JAR"
		and jar.jar_text() == "%s / %s" % [StoreText.amount(320), StoreText.amount(1500)]
		and jar.card_state() == StoreProductCard.CardState.FILLING and not jar.can_buy()
		and jar.get_index() < shop.get_node("Root/Scroll/Margin/Content/DoughGrid").get_index()
		and absf(jar.art().fill() - 320.0 / 1500.0) < 0.001)
	d.jar_value = 820
	d.products_changed.emit()
	await _frames(2)
	_c("H jar 820: CTA = Play TEST price, buyable", jar.can_buy() and jar.button_text() == "TEST 1,99"
		and jar.jar_text() == "%s / %s" % [StoreText.amount(820), StoreText.amount(1500)])
	shop.set_billing(null)
	d.queue_free()
	await _frames(1)


func _exit_tree() -> void:
	if not _finished:
		SaveManager.data = _saved


# --- Helpers -------------------------------------------------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _new_shop() -> CanvasLayer:
	if _shop != null and is_instance_valid(_shop):
		_shop.free()
	_shop = SHOP_SCENE.instantiate()
	add_child(_shop)
	_shop.overlay_changed.connect(func() -> void: _overlay_events += 1)
	await _frames(2)
	_shop.refresh()
	await _frames(2)
	return _shop


func _double(prices: Dictionary = TEST_PRICES, enabled: bool = true, do_connect: bool = true):
	var d = DOUBLE.new()
	d.store_enabled = enabled
	add_child(d)
	if do_connect:
		d.connect_store(prices)
	return d


func _store() -> ShopStore:
	return _shop.store()


func _card(id: String) -> StoreProductCard:
	return _store().card(id)


func _dialog() -> StorePurchaseDialog:
	return _store().dialog()


## Every Label / Button text under `node`, hidden ones included.
func _all_text(node: Node) -> String:
	var parts: PackedStringArray = []
	for child in node.find_children("*", "Control", true, false):
		if child is Label:
			parts.append((child as Label).text)
		elif child is Button:
			parts.append((child as Button).text)
	return "\n".join(parts)


## Visible Controls of the shop: path → [global rect, text] (Shop V3 identity snapshot).
func _snapshot(shop: CanvasLayer) -> Dictionary:
	var out: Dictionary = {}
	for child in shop.find_children("*", "Control", true, false):
		var control := child as Control
		if not control.is_visible_in_tree():
			continue
		var path: String = String(shop.get_path_to(control))
		# Legendary sparkles float on a timer (ShopSkinCard.tick_sparkles) — not layout.
		if path.contains("SkinCard_legendary") and path.contains("@TextureRect@"):
			continue
		var text: String = (control as Label).text if control is Label else ""
		var rect: Rect2 = control.get_global_rect()
		out[path] = "%d,%d,%d,%d|%s" % [roundi(rect.position.x), roundi(rect.position.y),
			roundi(rect.size.x), roundi(rect.size.y), text]
	return out


func _diff(before: Dictionary, now: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in before:
		if String(now.get(key, "<missing>")) != String(before[key]):
			out.append("%s: %s → %s" % [key, before[key], now.get(key, "<missing>")])
	for key: String in now:
		if not before.has(key):
			out.append("+%s: %s" % [key, now[key]])
	return out


func _press(button: BaseButton) -> void:
	if button != null and button.is_visible_in_tree():
		button.pressed.emit()


func _paid_class_count(shop: CanvasLayer) -> int:
	return (shop.find_children("*", "StoreProductCard", true, false).size()
		+ shop.find_children("*", "StarterPackCard", true, false).size()
		+ shop.find_children("*", "StorePurchaseDialog", true, false).size())


func _dim_release(dialog: StorePurchaseDialog) -> void:
	var dim: Control = dialog.get_node("Dim")
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	dim.gui_input.emit(down)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	dim.gui_input.emit(up)


# --- A: flag OFF / unavailable ---------------------------------------------------------------------------------------------

func _section_a() -> void:
	print("-- A flag OFF / unavailable = Shop V3")
	_c("contract default: IapCatalog.STORE_ENABLED_DEFAULT is true (store live in the closed test, owner 2026-10-31)",
		IapCatalog.STORE_ENABLED_DEFAULT)
	var shop: CanvasLayer = await _new_shop()
	var v3: Dictionary = _snapshot(shop)
	var cats: ShopCategoryBar = shop.category_bar()
	var bar_h: float = shop.top_bar().height()
	print("    bar pos %s size %s chips %s / %s / %s overflow %s clip %s" % [str(cats.position), str(cats.size),
		str(cats.chip(&"free").size), str(cats.chip(&"powers").size), str(cats.chip(&"collection").size),
		str(cats.is_overflowing()), str(cats.clip_contents)])
	_c("no service: categories FREE · POWER-UPS · COLLECTION only, nothing paid built",
		cats.keys() == [&"free", &"powers", &"collection"] and not _store().is_built()
		and _store().paid_nodes().is_empty() and _paid_class_count(shop) == 0)
	_c("no service: category bar = Shop V3 rect (24, bar+8, 672×64), 3 equal chips, not scrollable",
		cats.position.is_equal_approx(Vector2(24.0, bar_h + 8.0)) and cats.size.is_equal_approx(Vector2(672.0, 64.0))
		and not cats.is_overflowing() and absf(cats.chip(&"free").size.x - cats.chip(&"collection").size.x) <= 1.0
		and cats.chip(&"powers").size.y >= 64.0 and not cats.clip_contents)
	var text: String = _all_text(shop)
	_c("no service: no paid text anywhere (TEST / STARTER / PACK / REMOVE ADS / DOUGH packs / ONE-TIME / LIFETIME)",
		not text.contains("TEST") and not text.contains("STARTER") and not text.contains("PACK")
		and not text.contains("REMOVE ADS") and not text.contains("SMALL DOUGH") and not text.contains("ONE-TIME")
		and not text.contains("LIFETIME") and not text.contains("SPECIAL OFFER"))
	_c("EN texts (English-first): SHOP · FREE · POWER-UPS · COLLECTION · DAILY · OPEN",
		shop.top_bar().title_text() == "SHOP" and cats.chip(&"free").title_text() == "FREE"
		and cats.chip(&"powers").title_text() == "POWER-UPS" and cats.chip(&"collection").title_text() == "COLLECTION"
		and shop.daily_card().title_text() == "DAILY" and shop.daily_card().cta().title() == "OPEN")
	var cases: Array = [["flag OFF (connected, all prices)", _double(TEST_PRICES, false, true)],
		["flag ON, not connected", _double(TEST_PRICES, true, false)],
		["flag ON, connected, no product details", _double({}, true, true)]]
	for spec: Array in cases:
		var d = spec[1]
		shop.set_billing(d)
		shop.refresh()
		await _frames(3)
		var diff: Array[String] = _diff(v3, _snapshot(shop))
		var same: bool = diff.is_empty()
		if not same:
			print("    diff: ", diff.slice(0, 6))
		_c("%s: nothing paid built, same visible tree / rects / texts as Shop V3 (%d controls)" % [spec[0], v3.size()],
			not _store().is_built() and _paid_class_count(shop) == 0 and cats.keys().size() == 3 and same)
		_c("%s: a card CTA never opens anything, no purchase call" % spec[0], _store().purchase_calls() == 0
			and d.backend.launch_calls.is_empty())
		shop.set_billing(null)
		d.queue_free()
	_c("a non-conforming node is not accepted as a billing service", (func() -> bool:
		var plain := Node.new()
		shop.set_billing(plain)
		var ok: bool = _store().billing() == null
		plain.free()
		return ok).call())
	# TR (approved Shop V3 wording unchanged).
	LOCALE.use("tr")
	await _frames(2)
	_c("TR texts = approved Shop V3 wording: MAĞAZA · ÜCRETSİZ · GÜÇLER · KOLEKSİYON · GÜNLÜK · AÇ",
		shop.top_bar().title_text() == "MAĞAZA" and cats.chip(&"free").title_text() == "ÜCRETSİZ"
		and cats.chip(&"powers").title_text() == "GÜÇLER" and cats.chip(&"collection").title_text() == "KOLEKSİYON"
		and shop.daily_card().title_text() == "GÜNLÜK" and shop.daily_card().cta().title() == "AÇ"
		and (shop.section_headers()[0].get_meta(&"title_label") as Label).text == "ÜCRETSİZ")
	LOCALE.use("en")
	await _frames(2)


# --- B: flag ON + all TEST prices ------------------------------------------------------------------------------------------

func _section_b() -> void:
	print("-- B flag ON + 8 TEST prices")
	var shop: CanvasLayer = await _new_shop()
	var d = _double()
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	var cats: ShopCategoryBar = shop.category_bar()
	_c("6 categories in order FREE · SPECIAL OFFER · POWER-UPS · DOUGH · COLLECTION · REMOVE ADS",
		cats.visible_keys() == [&"free", &"offer", &"powers", &"dough", &"collection", &"remove_ads"])
	_c("category titles EN: SPECIAL OFFER · DOUGH · REMOVE ADS (readable 21 px, not shortened)",
		cats.chip(&"offer").title_text() == "SPECIAL OFFER" and cats.chip(&"dough").title_text() == "DOUGH"
		and cats.chip(&"remove_ads").title_text() == "REMOVE ADS")
	_c("6 chips do not fit 672 px → horizontally scrollable strip (screen wide, clipped, chips ≥ 64 tall, content width)",
		cats.is_overflowing() and cats.clip_contents and is_equal_approx(cats.size.x, 720.0)
		and cats.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER
		and cats.chip(&"remove_ads").size.y >= 64.0
		and cats.chip(&"offer").size.x >= cats.chip(&"offer").get_combined_minimum_size().x - 0.5)
	shop.scroll_to_section(&"remove_ads", false)
	await _frames(3)
	var chip_rect: Rect2 = cats.chip(&"remove_ads").get_global_rect()
	_c("selecting a far category scrolls its chip fully into view (%s)" % str(chip_rect),
		cats.selected() == &"remove_ads" and chip_rect.position.x >= 0.0 and chip_rect.end.x <= 720.0)
	shop.scroll_to_section(&"free", false)
	await _frames(3)
	var order: Array[String] = []
	for child in shop.get_node("Root/Scroll/Margin/Content").get_children():
		if (child as Control).visible and String(child.name) in ["FreeHeader", "OfferHeader", "PowersHeader", "PowerGrid",
				"PacksHeader", "PackGrid", "DoughHeader", "DoughGrid", "SkinsHeader", "AdsHeader"]:
			order.append(String(child.name))
	_c("content order: FREE · OFFER · POWER-UPS (Dough powers, then PACKS) · DOUGH · COLLECTION · REMOVE ADS — %s"
		% str(order), order == ["FreeHeader", "OfferHeader", "PowersHeader", "PowerGrid", "PacksHeader", "PackGrid",
		"DoughHeader", "DoughGrid", "SkinsHeader", "AdsHeader"])
	_c("existing Dough-priced power cards stay (4) and keep their Dough CTA", shop.power_cards().size() == 4
		and shop.power_cards()[0].buy_button().kind() == SquishyButton.Kind.CURRENCY)
	var offer: StarterPackCard = _store().offer_card()
	_c("SPECIAL OFFER: Starter Pack card, TEST price, 72 h countdown, ONE-TIME tag, contents 4 × 3 + 500",
		offer.visible and offer.price_text() == "TEST 4,99" and offer.can_buy() and not offer.timer_text().is_empty()
		and offer.offer_card().value_tag_text() == "ONE-TIME" and offer.offer_card().title_text() == "STARTER PACK"
		and Array(offer.reward_amounts()) == ["3", "3", "3", "3", "500"])
	_c("countdown formats EN '2d 23h' (> 24 h) and '05:12:09'", StoreText.remaining(2 * 86400 + 23 * 3600 + 5) == "2d 23h"
		and StoreText.remaining(5 * 3600 + 12 * 60 + 9) == "05:12:09")
	var expect: Dictionary = {
		"power_mini_v1": ["MINI PACK", ["×3", "×3", "×3", "×3"]],
		"power_super_v1": ["SUPER PACK", ["×6", "×6", "×6", "×6"]],
		"power_mega_v1": ["MEGA PACK", ["×12", "×12", "×12", "×12"]],
		"dough_small_v1": ["SMALL DOUGH", [StoreText.amount(400)]],
		"dough_large_v1": ["LARGE DOUGH", [StoreText.amount(1200)]],
		"dough_giant_v1": ["GIANT DOUGH", [StoreText.amount(3000)]],
	}
	for id: String in expect:
		var card: StoreProductCard = _card(id)
		var spec: Array = expect[id]
		_c("%s: name %s, contents %s, CTA = Play TEST price '%s', no tag, buyable" % [id, spec[0], str(spec[1]),
			TEST_PRICES[id]], card != null and card.visible and card.name_text() == spec[0]
			and Array(card.art().count_texts()) == spec[1] and card.button_text() == TEST_PRICES[id]
			and card.tag_text().is_empty() and card.can_buy()
			and card.card_state() == StoreProductCard.CardState.AVAILABLE)
	var ads: StoreProductCard = _card(IapCatalog.REMOVE_ADS)
	_c("REMOVE ADS: wide card, LIFETIME tag, TEST price, EN sentence: banner + automatic ads removed, rewarded stay",
		ads.visible and ads.is_wide() and ads.tag_text() == "LIFETIME" and ads.button_text() == "TEST 5,99"
		and ads.desc_text().contains("banner") and ads.desc_text().contains("automatic")
		and ads.desc_text().contains("Rewarded ads you choose") and ads.desc_text().contains("stay available"))
	LOCALE.use("tr")
	await _frames(2)
	_c("REMOVE ADS TR: 'Banner … otomatik tam ekran reklamları kaldırır. Kendi seçtiğin ödüllü reklamlar açık kalır.'",
		ads.name_text() == "REKLAMLARI KALDIR" and ads.tag_text() == "ÖMÜR BOYU" and ads.desc_text().contains("Banner")
		and ads.desc_text().contains("otomatik") and ads.desc_text().contains("ödüllü reklamlar açık kalır"))
	LOCALE.use("en")
	await _frames(2)
	var text: String = _all_text(shop)
	# Product NAMES are not claims (owner 2026-10-28 "VALUE PACK"); honest value labels are checked in section H.
	for id: String in IapCatalog.ids():
		text = text.replace(StoreText.product_name(id), "")
	var bad: Array[String] = []
	for word in DISCOUNT_WORDS:
		if text.contains(word):
			bad.append(word)
	_c("no fake discount / old price / savings / currency invented by the UI (found: %s)" % str(bad), bad.is_empty())
	var prices_ok: bool = true
	for card: StoreProductCard in _store().cards().values():
		if card.visible and card.price_text() != String(TEST_PRICES[card.product_id()]):
			prices_ok = false
	_c("every price on screen is the service's string verbatim", prices_ok)
	for view: Vector2i in [Vector2i(720, 1280), Vector2i(720, 1560)]:
		get_window().size = view
		await _frames(3)
		_check_layout(shop, "%dx%d" % [view.x, view.y])
	get_window().size = Vector2i(720, 1280)
	await _frames(2)
	for key: StringName in [&"offer", &"dough", &"remove_ads"]:
		shop.scroll_to_section(key, false)
		await _frames(2)
		var header: Control = shop.section_header(key)
		var max_scroll: float = shop.scroll().get_v_scroll_bar().max_value - shop.scroll().size.y
		var at_header: bool = header != null and absf(header.global_position.y - shop.content_top()) <= 2.0
		var at_end: bool = float(shop.scroll().scroll_vertical) >= max_scroll - 2.0
		_c("category %s → its section scrolls under the fixed zone (or content end), chip selected" % key,
			cats.selected() == key and header != null and header.visible and (at_header or at_end))
	shop.set_billing(null)
	d.queue_free()


func _check_layout(shop: CanvasLayer, tag: String) -> void:
	var content_rect: Rect2 = Rect2(24.0, 0.0, 672.0, 100000.0)
	var tiles: Array[Rect2] = []
	var inside: bool = true
	var touch: bool = true
	for card: StoreProductCard in _store().cards().values():
		if not card.visible:
			continue
		var rect: Rect2 = card.get_global_rect()
		rect.position.y = 0.0
		if rect.position.x < content_rect.position.x - 0.5 or rect.end.x > content_rect.end.x + 0.5:
			inside = false
		var cta: Rect2 = card.price_button().get_global_rect()
		if not card.get_global_rect().grow(1.0).encloses(cta):
			inside = false
		if cta.size.y < float(UiTokens.TOUCH_COMPACT) or (card.is_wide() and cta.size.y < float(UiTokens.TOUCH_TARGET)):
			touch = false
		if not card.is_wide():
			tiles.append(card.get_global_rect())
	var overlap: bool = false
	for i in tiles.size():
		for j in range(i + 1, tiles.size()):
			if tiles[i].grow(-1.0).intersects(tiles[j].grow(-1.0)):
				overlap = true
	_c("%s: paid cards inside the 24 px margins, CTAs inside their cards" % tag, inside)
	_c("%s: CTAs ≥ 64 px (Remove Ads ≥ 84 px)" % tag, touch)
	_c("%s: pack / Dough tiles 216 wide, 3 per row, no overlap" % tag, not overlap and tiles.size() == 6
		and is_equal_approx(tiles[0].size.x, 216.0))
	var offer: StarterPackCard = _store().offer_card()
	_c("%s: Starter offer card fits the content width" % tag, offer.get_global_rect().position.x >= 23.5
		and offer.get_global_rect().end.x <= 696.5)


# --- C: purchase flow ----------------------------------------------------------------------------------------------------

func _section_c() -> void:
	print("-- C purchase flow")
	var shop: CanvasLayer = await _new_shop()
	var d = _double()
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	var mini: StoreProductCard = _card(IapCatalog.POWER_MINI)
	var events: int = _overlay_events
	_press(mini.price_button())
	await _frames(2)
	var dialog: StorePurchaseDialog = _dialog()
	_c("card CTA → purchase window: product name, contents, Play TEST price, Google Play note, CANCEL / BUY",
		dialog.is_open() and dialog.mode() == StorePurchaseDialog.Mode.CONFIRM and dialog.title_text() == "MINI PACK"
		and dialog.price_text() == "TEST 0,99" and dialog.note_text() == "Payment through Google Play."
		and dialog.body_text() == "3 of each power-up." and dialog.yes_button().title() == "BUY"
		and dialog.no_button().title() == "CANCEL" and dialog.tag_text().is_empty())
	_c("window open = overlay (nav shell hides, 300 ms settle) and no purchase yet", shop.has_open_overlay()
		and _overlay_events > events and d.backend.launch_calls.is_empty())
	_press(dialog.no_button())
	await _frames(1)
	_c("CANCEL dismisses, no purchase", not dialog.is_open() and d.backend.launch_calls.is_empty()
		and not shop.has_open_overlay())
	_press(mini.price_button())
	await _frames(1)
	_press(dialog.confirm_frame().get_meta(&"close_button") as Button)
	await _frames(1)
	_c("X dismisses, no purchase", not dialog.is_open() and d.backend.launch_calls.is_empty())
	_press(mini.price_button())
	await _frames(1)
	_dim_release(dialog)
	await _frames(1)
	_c("dim release dismisses, no purchase", not dialog.is_open() and d.backend.launch_calls.is_empty())
	_press(mini.price_button())
	await _frames(1)
	_c("BACK closes the purchase window first (Shop stays), second BACK is not consumed by the Shop",
		shop.handle_back() and not dialog.is_open() and not shop.handle_back() and d.backend.launch_calls.is_empty())
	# Double tap on the card: one window.
	var opens: Array[int] = [0]
	var counter := func() -> void:
		if dialog.visible:
			opens[0] += 1
	dialog.visibility_changed.connect(counter)
	_press(mini.price_button())
	_press(mini.price_button())
	await _frames(1)
	_c("double tap on a card CTA → ONE window", opens[0] == 1 and dialog.is_open())
	dialog.visibility_changed.disconnect(counter)
	# Double tap on BUY: one launch.
	_press(dialog.yes_button())
	_press(dialog.yes_button())
	await _frames(2)
	_c("double tap on BUY → window closed first, exactly ONE purchase() / launch",
		not dialog.is_open() and d.backend.launch_calls == ["power_mini_v1"] and _store().purchase_calls() == 1)
	_c("in flight: this card OPENING… (disabled), every other card BUSY with its price (disabled)",
		mini.card_state() == StoreProductCard.CardState.IN_FLIGHT and mini.button_text() == "OPENING…"
		and not mini.can_buy() and _card(IapCatalog.DOUGH_SMALL).card_state() == StoreProductCard.CardState.BUSY
		and _card(IapCatalog.DOUGH_SMALL).button_text() == "TEST 0,49" and not _card(IapCatalog.DOUGH_SMALL).can_buy()
		and _store().offer_card().mode() == StarterPackCard.Mode.BUSY)
	_press(_card(IapCatalog.DOUGH_SMALL).price_button())
	await _frames(1)
	_c("while a flow is in flight no other window opens", not dialog.is_open())
	d.backend.complete_purchase(IapCatalog.POWER_MINI, BillingBackend.PurchaseState.PURCHASED)
	await _frames(2)
	_c("GRANTED → mint plate 'POWER-UPS ADDED', no window, card buyable again (consumable)", shop.is_toast_visible()
		and shop.toast_text() == "POWER-UPS ADDED" and not dialog.is_open() and mini.can_buy())
	# PENDING.
	await _buy(d, IapCatalog.DOUGH_SMALL)
	d.backend.complete_purchase(IapCatalog.DOUGH_SMALL, BillingBackend.PurchaseState.PENDING)
	await _frames(2)
	var small: StoreProductCard = _card(IapCatalog.DOUGH_SMALL)
	_c("PAYMENT_PENDING → window 'PAYMENT PENDING' + short sentence; card PENDING (disabled, no grant celebration)",
		dialog.is_open() and dialog.mode() == StorePurchaseDialog.Mode.STATUS and dialog.title_text() == "PAYMENT PENDING"
		and dialog.body_text().contains("Google Play confirms") and small.card_state() == StoreProductCard.CardState.PENDING
		and small.button_text() == "PENDING" and not small.can_buy())
	_press(dialog.ok_button())
	await _frames(1)
	_c("OK closes the status window", not dialog.is_open())
	# FAILED / CANCELLED.
	await _buy(d, IapCatalog.DOUGH_LARGE)
	d.backend.fail_purchase(BillingBackend.Response.ERROR)
	await _frames(2)
	_c("FAILED → window 'PURCHASE FAILED' / 'try again', card buyable again", dialog.is_open()
		and dialog.title_text() == "PURCHASE FAILED" and dialog.body_text().contains("try again")
		and _card(IapCatalog.DOUGH_LARGE).can_buy())
	_c("BACK closes the status window", shop.handle_back() and not dialog.is_open())
	await _buy(d, IapCatalog.DOUGH_LARGE)
	d.backend.fail_purchase(BillingBackend.Response.USER_CANCELED)
	await _frames(2)
	_c("CANCELLED → silent (no window, no plate change), card buyable", not dialog.is_open()
		and _card(IapCatalog.DOUGH_LARGE).can_buy())
	# ALREADY_OWNED (Remove Ads).
	var ads: StoreProductCard = _card(IapCatalog.REMOVE_ADS)
	_press(ads.price_button())
	await _frames(1)
	_c("Remove Ads window: LIFETIME tag + sentence", dialog.is_open() and dialog.tag_text() == "LIFETIME"
		and dialog.body_text().contains("Rewarded ads you choose"))
	_press(dialog.yes_button())
	await _frames(1)
	d.backend.fail_purchase(BillingBackend.Response.ITEM_ALREADY_OWNED)
	await _frames(2)
	_c("ALREADY_OWNED → window 'ALREADY OWNED'; card → ✓ OWNED (no CTA), LIFETIME tag kept", dialog.is_open()
		and dialog.title_text() == "ALREADY OWNED" and ads.card_state() == StoreProductCard.CardState.OWNED
		and ads.plate_text() == "OWNED" and ads.button_text().is_empty() and not ads.can_buy()
		and ads.tag_text() == "LIFETIME")
	_press(dialog.ok_button())
	_press(ads.price_button())
	await _frames(1)
	_c("owned lifetime product: no window can open", not dialog.is_open())
	# SAVE_PENDING / SAVE_FAILED (injected — the real service decides them after its checked save).
	await _buy(d, IapCatalog.POWER_SUPER)
	d.force(IapCatalog.POWER_SUPER, StoreBillingPort.PurchaseStatus.SAVE_PENDING)
	await _frames(2)
	_c("SAVE_PENDING → gold plate 'SAVE PENDING', card SAVING… (disabled), no window", shop.toast_text() == "SAVE PENDING"
		and _card(IapCatalog.POWER_SUPER).button_text() == "SAVING…" and not dialog.is_open())
	d.force(IapCatalog.POWER_SUPER, StoreBillingPort.PurchaseStatus.IDLE)
	await _buy(d, IapCatalog.POWER_MEGA)
	d.force(IapCatalog.POWER_MEGA, StoreBillingPort.PurchaseStatus.SAVE_FAILED)
	await _frames(2)
	_c("SAVE_FAILED → window 'NOT SAVED YET' (purchase safe, added automatically)", dialog.is_open()
		and dialog.title_text() == "NOT SAVED YET" and dialog.body_text().contains("safe"))
	_press(dialog.ok_button())
	d.force(IapCatalog.POWER_MEGA, StoreBillingPort.PurchaseStatus.IDLE)
	# UNAVAILABLE: store lost between window and BUY.
	_press(_card(IapCatalog.DOUGH_GIANT).price_button())
	await _frames(1)
	d.store_enabled = false
	_press(dialog.yes_button())
	await _frames(2)
	_c("store lost before BUY → window 'STORE UNAVAILABLE', no launch, paid sections hidden",
		dialog.is_open() and dialog.title_text() == "STORE UNAVAILABLE" and not d.backend.launch_calls.has("dough_giant_v1")
		and not _card(IapCatalog.DOUGH_GIANT).visible)
	_press(dialog.ok_button())
	d.store_enabled = true
	d.products_changed.emit()
	await _frames(2)
	# UNAVAILABLE reported by the service for the started purchase.
	await _buy(d, IapCatalog.DOUGH_GIANT)
	d.force(IapCatalog.DOUGH_GIANT, StoreBillingPort.PurchaseStatus.UNAVAILABLE)
	await _frames(2)
	_c("UNAVAILABLE status for the started purchase → window 'STORE UNAVAILABLE'", dialog.is_open()
		and dialog.title_text() == "STORE UNAVAILABLE")
	_press(dialog.ok_button())
	_c("a status for a product the player did not start (restore) opens no window", (func() -> bool:
		d.force(IapCatalog.DOUGH_LARGE, StoreBillingPort.PurchaseStatus.FAILED)
		return not dialog.is_open()).call())
	shop.set_billing(null)
	d.queue_free()


## Opens the window for `id` and presses BUY once.
func _buy(_d, id: String) -> void:
	var dialog: StorePurchaseDialog = _dialog()
	if dialog.is_open():
		dialog.close()
	_press(_card(id).price_button())
	await _frames(1)
	_press(dialog.yes_button())
	await _frames(1)


# --- D: starter offer ------------------------------------------------------------------------------------------------------

func _section_d() -> void:
	print("-- D starter offer states")
	var shop: CanvasLayer = await _new_shop()
	var d = _double()
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	var offer: StarterPackCard = _store().offer_card()
	var cats: ShopCategoryBar = shop.category_bar()
	_c("active: visible, buyable, countdown '2d 23h' from the service", offer.visible and offer.can_buy()
		and offer.timer_text() == "2d 23h")
	_press(offer.price_button())
	await _frames(1)
	_c("offer CTA → window 'STARTER PACK' with ONE-TIME tag + contents description", _dialog().is_open()
		and _dialog().title_text() == "STARTER PACK" and _dialog().tag_text() == "ONE-TIME"
		and _dialog().body_text().contains("500 Dough") and _dialog().price_text() == "TEST 4,99")
	_press(_dialog().yes_button())
	await _frames(2)
	_c("in flight: offer card BUSY (CTA disabled), still visible", offer.visible
		and offer.mode() == StarterPackCard.Mode.BUSY and not offer.can_buy())
	d.backend.complete_purchase(IapCatalog.STARTER_PACK, BillingBackend.PurchaseState.PENDING)
	await _frames(2)
	_c("pending: card stays with disabled 'PENDING', no countdown; status window shown", offer.visible
		and offer.mode() == StarterPackCard.Mode.PAYMENT_PENDING and offer.price_button().title() == "PENDING"
		and offer.timer_text().is_empty() and _dialog().title_text() == "PAYMENT PENDING")
	_press(_dialog().ok_button())
	d.force(IapCatalog.STARTER_PACK, StoreBillingPort.PurchaseStatus.GRANTED)
	d.set_owned(IapCatalog.STARTER_PACK, true)
	await _frames(2)
	_c("bought (once ever): SPECIAL OFFER section + chip gone", not offer.visible
		and not cats.visible_keys().has(&"offer") and not shop.section_header(&"offer").visible)
	d.set_owned(IapCatalog.STARTER_PACK, false)
	d.force(IapCatalog.STARTER_PACK, StoreBillingPort.PurchaseStatus.IDLE)
	await _frames(2)
	_c("(reset) offer visible again", offer.visible)
	d.offer_remaining = 0
	d.offer_open = false
	offer.refresh_timer()
	await _frames(2)
	_c("expired: countdown hit 0 → section + chip hidden, no buy button", not offer.visible
		and not cats.visible_keys().has(&"offer"))
	shop.set_billing(null)
	d.queue_free()


# --- E: missing details ----------------------------------------------------------------------------------------------------

func _section_e() -> void:
	print("-- E missing product details")
	var shop: CanvasLayer = await _new_shop()
	var partial: Dictionary = {"power_mini_v1": "TEST 0,99", "power_mega_v1": "TEST 3,99"}
	var d = _double(partial)
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	var cats: ShopCategoryBar = shop.category_bar()
	_c("only Mini + Mega have Play details → only those 2 cards, each with its price",
		_card(IapCatalog.POWER_MINI).visible and _card(IapCatalog.POWER_MEGA).visible
		and not _card(IapCatalog.POWER_SUPER).visible and _card(IapCatalog.POWER_MINI).button_text() == "TEST 0,99")
	_c("no details → no card, no button: Starter / Dough / Remove Ads sections + chips hidden",
		not _store().offer_card().visible and not _card(IapCatalog.DOUGH_SMALL).visible
		and not _card(IapCatalog.REMOVE_ADS).visible
		and cats.visible_keys() == [&"free", &"powers", &"collection"])
	_c("4 visible chips or fewer fit → back to equal-width Shop V3 bar", not cats.is_overflowing()
		and cats.size.is_equal_approx(Vector2(672.0, 64.0)))
	_press(_card(IapCatalog.POWER_SUPER).price_button())
	await _frames(1)
	_c("hidden priceless card cannot open a window", not _dialog().is_open())
	_c("window refuses an empty price", not _dialog().open_confirm(IapCatalog.POWER_SUPER, ""))
	shop.set_billing(null)
	d.queue_free()


# --- F: runtime locale switch ----------------------------------------------------------------------------------------------

func _section_f() -> void:
	print("-- F runtime locale switch")
	var shop: CanvasLayer = await _new_shop()
	var d = _double()
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	var cats: ShopCategoryBar = shop.category_bar()
	LOCALE.use("tr")
	await _frames(3)
	_c("TR at runtime: MAĞAZA · ÖZEL TEKLİF · GÜÇLER · HAMUR · REKLAMLARI KALDIR · PAKETLER",
		shop.top_bar().title_text() == "MAĞAZA" and cats.chip(&"offer").title_text() == "ÖZEL TEKLİF"
		and cats.chip(&"powers").title_text() == "GÜÇLER" and cats.chip(&"dough").title_text() == "HAMUR"
		and cats.chip(&"remove_ads").title_text() == "REKLAMLARI KALDIR"
		and (_store().packs_header().get_meta(&"title_label") as Label).text == "PAKETLER")
	_c("TR cards: MİNİ PAKET · KÜÇÜK HAMUR · BAŞLANGIÇ PAKETİ + TEK SEFERLİK + '2G 23S'",
		_card(IapCatalog.POWER_MINI).name_text() == "MİNİ PAKET"
		and _card(IapCatalog.DOUGH_SMALL).name_text() == "KÜÇÜK HAMUR"
		and _store().offer_card().offer_card().title_text() == "BAŞLANGIÇ PAKETİ"
		and _store().offer_card().offer_card().value_tag_text() == "TEK SEFERLİK"
		and _store().offer_card().timer_text() == "2G 23S")
	_press(_card(IapCatalog.POWER_MINI).price_button())
	await _frames(1)
	_c("TR window: SATIN AL / VAZGEÇ + 'Ödeme Google Play üzerinden.'", _dialog().yes_button().title() == "SATIN AL"
		and _dialog().no_button().title() == "VAZGEÇ" and _dialog().note_text() == "Ödeme Google Play üzerinden.")
	_dialog().close()
	_c("TR Dough cards: AL / SAHİPSİN words + power purpose sentence", ShopPowerCard.buy_word_label() == "AL"
		and ShopPowerCard.purpose(PowerUp.Type.CLEAR_SMALL).contains("1–%d. boy" % PowerUp.CLEAR_SMALL_MAX_TIER))
	LOCALE.use("en")
	await _frames(3)
	_c("back to EN at runtime: SHOP · SPECIAL OFFER · MINI PACK · BUY", shop.top_bar().title_text() == "SHOP"
		and cats.chip(&"offer").title_text() == "SPECIAL OFFER" and _card(IapCatalog.POWER_MINI).name_text() == "MINI PACK"
		and ShopPowerCard.buy_word_label() == "BUY")
	shop.set_billing(null)
	d.queue_free()


# --- G: store lost after being shown -------------------------------------------------------------------------------------

func _section_g() -> void:
	print("-- G store lost → Shop V3 again")
	var shop: CanvasLayer = await _new_shop()
	var v3: Dictionary = _snapshot(shop)
	var d = _double()
	shop.set_billing(d)
	shop.refresh()
	await _frames(3)
	_c("store shown (built)", _store().is_built() and _card(IapCatalog.POWER_MINI).visible)
	d.disconnect_store()
	await _frames(3)
	var cats: ShopCategoryBar = shop.category_bar()
	var hidden: bool = true
	for node: Control in _store().paid_nodes():
		if node.visible:
			hidden = false
	_c("disconnect → every paid node hidden, chips back to FREE · POWER-UPS · COLLECTION, bar = Shop V3 rect",
		hidden and cats.visible_keys() == [&"free", &"powers", &"collection"] and not cats.is_overflowing()
		and cats.size.is_equal_approx(Vector2(672.0, 64.0)))
	shop.scroll().scroll_vertical = 0
	await _frames(2)
	var diff: Array[String] = _diff(v3, _snapshot(shop))
	_c("…and the visible Shop equals Shop V3 again (diff: %s)" % str(diff.slice(0, 4)), diff.is_empty())
	shop.set_billing(null)
	d.queue_free()
	_shop.free()
	_shop = null
