extends Node
## Store V4 (release sprint) — visual review shots of the real-money store inside Shop V3. Dev tool, never in the game.
## Cannot run `--headless` (screenshots). Real `main.tscn` + real Shop; the save path is REDIRECTED to
## `user://qa_store_v4_shots/` (owner save family compared byte-for-byte at start / end); billing = the contract TEST
## double (`tools/store_billing_double.gd` over the TEST FakeBillingBackend) with clearly fake "TEST …" prices, and every
## frame carries a "TEST PRICES · FAKE BILLING" badge. No real Play, no money.
##
##   01_flag_off        no billing service (flag OFF) — must look exactly like Shop V3
##   02_top             store ON, top of the Shop: FREE + SPECIAL OFFER (6 category chips, scrollable bar)
##   03_offer           SPECIAL OFFER section (Starter Pack, 72 h countdown, ONE-TIME)
##   04_powers          POWER-UPS: the existing Dough-priced powers
##   05_packs           POWER-UPS: Mini / Super / Mega packs
##   06_dough           DOUGH: Small / Large / Giant
##   07_collection      COLLECTION (unchanged, Dough only)
##   08_remove_ads      REMOVE ADS (lifetime card, what is removed / what stays)
##   09_confirm_pack    purchase window — Mini Pack
##   10_confirm_ads     purchase window — Remove Ads (LIFETIME + sentence)
##   11_in_flight       BUY pressed: card OPENING…, others busy
##   12_pending         PAYMENT PENDING window
##   13_failed          PURCHASE FAILED window
##   14_owned           Remove Ads owned (✓ OWNED, lifetime)
##   15_offer_pending   Starter Pack payment pending (card state)
##   16_not_saved       NOT SAVED YET window        17_already_owned  ALREADY OWNED window
##   18_unavailable     STORE UNAVAILABLE window    19_toast_starter  longest grant toast (Starter Pack)
##
##   owner 2026-10-28 (TEST micros = the owner's USD tiers, so the honest labels show):
##   20_owner_offer_starter   SPECIAL OFFER: Starter Pack (ADULT countdown)
##   21_owner_value_pack      SPECIAL OFFER: Value Pack follow-up (starter window over)
##   22_owner_packs_labels    POWER-UPS packs: Mega BEST VALUE + "+32%"
##   23_owner_dough_jar       DOUGH: Dough Jar 820 (breakable) + Large "+49%" / Giant BEST VALUE "+86%"
##   24_owner_jar_filling     DOUGH: Dough Jar 320 (FILLING)
##   25_owner_remove_ads      REMOVE ADS: Remove Ads + NO ADS + DOUGH bundle
##   26_owner_nudge           gentle Remove Ads suggestion card (shown over Home)
##   27_owner_teen_offer      SPECIAL OFFER for a TEEN (13–17): no countdown text
##
##   godot --resolution GxY --path . res://tools/store_v4_shots.tscn -- <out> [GxY] [banner|a36] [lang=en|tr] [only=01,…]
## Exit: 0 ok · 3 size error · 4 headless · 5 PNG error · 6 no frame.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DOUBLE: GDScript = preload("res://tools/store_billing_double.gd")
const LOCALE: GDScript = preload("res://tools/store_locale.gd")
const SHOT_SIZE := Vector2i(720, 1280)
const A36_SAFE_TOP: float = 61.0
const A36_BANNER_DP: int = 64
const A36_DENSITY: float = 2.625
const DIR: String = "user://qa_store_v4_shots"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-10-20"
const SHOP_TAB: int = 3
const TEST_PRICES: Dictionary = {
	"starter_pack_v1": "TEST 4,99", "power_mini_v1": "TEST 0,99", "power_super_v1": "TEST 1,99",
	"power_mega_v1": "TEST 3,99", "dough_small_v1": "TEST 0,49", "dough_large_v1": "TEST 1,49",
	"dough_giant_v1": "TEST 2,99", "remove_ads_lifetime_v1": "TEST 5,99",
	"no_ads_bundle_v1": "TEST 4,99", "value_pack_v1": "TEST 2,99", "dough_jar_v1": "TEST 1,99",
}
## Owner 2026-10-28 USD base tiers as micros (honest value labels in the 20–27 shots).
const TEST_MICROS: Dictionary = {
	"power_mini_v1": 990000, "power_super_v1": 1990000, "power_mega_v1": 2990000,
	"dough_small_v1": 990000, "dough_large_v1": 1990000, "dough_giant_v1": 3990000,
}

var _out_dir: String = ""
var _size: Vector2i = SHOT_SIZE
var _safe_top: float = -1.0
var _banner: bool = false
var _mode: String = ""
var _lang: String = "en"
var _only: PackedStringArray = PackedStringArray()
var _main: Node2D
var _main_script: GDScript = load("res://scripts/main.gd")
var _double = null
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _shots: int = 0
var _size_errors: int = 0
var _png_errors: int = 0
var _finished: bool = false
var _redirected: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("ERROR: cannot run --headless (screenshots). Save untouched.")
		_finished = true
		get_tree().quit(4)
		return
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://store_v4_shots")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_size = _shot_size(args)
	for arg in args:
		var a: String = String(arg)
		match a:
			"a36":
				_safe_top = A36_SAFE_TOP
				_banner = true
				_mode = "_a36"
			"banner":
				_banner = true
				_mode = "_banner"
		if a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",", false)
		if a.begins_with("lang="):
			_lang = a.trim_prefix("lang=")
	print("SHOT-LOCALE registered=%d lang=%s" % [LOCALE.register(), _lang])
	LOCALE.use(_lang)
	DisplayServer.window_set_size(_size)
	await get_tree().process_frame
	await get_tree().process_frame
	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _family_snapshot()
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	_redirected = true
	DailyRewards.clock_override = DAY
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		if not _finished:
			print("ERROR: watchdog — shots did not finish in 600 s, SaveManager restored")
			_finish(2))
	_write_fixture()
	SaveManager.load_game()
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	fake.adaptive_height_dp = A36_BANNER_DP if _banner else 0
	fake.density_value = A36_DENSITY * float(_size.x) / 1080.0
	_main_script.ads_backend_override = fake
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_main_script.ads_backend_override = null
	if _banner:
		fake.complete_consent_update(true)
		fake.complete_init()
		await _settle()
	_apply_safe_top()
	_build_overlays()
	print("SHOT-INFO size=%s mode=%s lang=%s safe_top=%d banner_slot=%d" % [str(_size), _mode, _lang, int(_safe_top),
		int(UiKit.banner_slot())])
	await _run_states()
	print("SHOT-OWNER-SAVE %s" % ("byte-identical" if _family_snapshot() == _owner_family else "DIFFERS"))
	print("done -> %s (%d frames, %d size errors, %d PNG errors)" % [_out_dir, _shots, _size_errors, _png_errors])
	_finish(3 if _size_errors > 0 else (5 if _png_errors > 0 else (6 if _shots == 0 else 0)))


## Owner 2026-10-28 states (20–27): bundle, value pack, honest labels, Dough Jar, nudge, TEEN offer.
func _owner_1028_states() -> void:
	var wanted: bool = false
	for id in ["20", "21", "22", "23", "24", "25", "26", "27"]:
		wanted = wanted or _wants(id)
	if not wanted:
		return
	_double.set_owned(IapCatalog.REMOVE_ADS, false)
	_double.set_owned(IapCatalog.STARTER_PACK, false)
	for id: String in TEST_PRICES:
		_double.force(id, StoreBillingPort.PurchaseStatus.IDLE)
	_close_dialog()
	_double.micros = TEST_MICROS
	_double.offer_open = true
	_double.products_changed.emit()
	await _settle()
	if _wants("20"):
		await _scroll_to(&"offer")
		await _capture("20_owner_offer_starter")
	if _wants("21"):
		_double.offer_open = false
		_double.value_offer_open = true
		_double.products_changed.emit()
		await _settle()
		await _scroll_to(&"offer")
		await _capture("21_owner_value_pack")
		_double.value_offer_open = false
		_double.offer_open = true
		_double.products_changed.emit()
		await _settle()
	if _wants("22"):
		await _scroll_to_node(_shop().store().packs_header())
		await _capture("22_owner_packs_labels")
	if _wants("23"):
		_double.jar_value = 820
		_double.products_changed.emit()
		await _settle()
		await _scroll_to(&"dough")
		await _capture("23_owner_dough_jar")
	if _wants("24"):
		_double.jar_value = 320
		_double.products_changed.emit()
		await _settle()
		await _scroll_to(&"dough")
		await _capture("24_owner_jar_filling")
	if _wants("25"):
		await _scroll_to(&"remove_ads")
		await _capture("25_owner_remove_ads")
	if _wants("26"):
		_main._show_tab(0, false)
		await _settle()
		var nudge := RemoveAdsNudge.new()
		add_child(nudge)
		await _settle()
		nudge.open_nudge({IapCatalog.REMOVE_ADS: String(TEST_PRICES[IapCatalog.REMOVE_ADS]),
			IapCatalog.NO_ADS_BUNDLE: String(TEST_PRICES[IapCatalog.NO_ADS_BUNDLE])})
		await _settle()
		await _capture("26_owner_nudge")
		nudge.queue_free()
		await _open_shop()
	if _wants("27"):
		SaveManager.data["age_ad_band"] = "TEEN"
		SaveManager.data["next_age_transition_date"] = "2030-01-01"
		_shop().store().refresh()
		await _settle()
		await _scroll_to(&"offer")
		await _capture("27_owner_teen_offer")
		SaveManager.data["age_ad_band"] = "ADULT"
		SaveManager.data["next_age_transition_date"] = ""
		_shop().store().refresh()
		await _settle()


func _finish(code: int) -> void:
	if _finished:
		return
	_finished = true
	if _main != null and is_instance_valid(_main):
		_main.free()
	_restore()
	get_tree().quit(code)


func _exit_tree() -> void:
	if _finished:
		return
	_finished = true
	_restore()


func _restore() -> void:
	LOCALE.use("en")
	if not _redirected:
		return
	DailyRewards.clock_override = ""
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _wants(key: String) -> bool:
	return _only.is_empty() or _only.has(key)


# --- States -----------------------------------------------------------------------------------------------------------

func _run_states() -> void:
	if _wants("01"):
		await _open_shop()
		await _capture("01_flag_off")
	_double = DOUBLE.new()
	add_child(_double)
	_double.connect_store(TEST_PRICES)
	_shop().set_billing(_double)
	await _open_shop()
	_print_measures()
	if _wants("02"):
		await _capture("02_top")
	if _wants("03"):
		await _scroll_to(&"offer")
		await _capture("03_offer")
	if _wants("04"):
		await _scroll_to(&"powers")
		await _capture("04_powers")
	if _wants("05"):
		await _scroll_to_node(_shop().store().packs_header())
		await _capture("05_packs")
	if _wants("06"):
		await _scroll_to(&"dough")
		await _capture("06_dough")
	if _wants("07"):
		await _scroll_to(&"collection")
		await _capture("07_collection")
	if _wants("08"):
		await _scroll_to(&"remove_ads")
		await _capture("08_remove_ads")
	if _wants("09"):
		await _scroll_to_node(_shop().store().packs_header())
		_press(_card(IapCatalog.POWER_MINI).price_button())
		await _settle()
		await _capture("09_confirm_pack")
		_close_dialog()
	if _wants("10"):
		await _scroll_to(&"remove_ads")
		_press(_card(IapCatalog.REMOVE_ADS).price_button())
		await _settle()
		await _capture("10_confirm_ads")
		_close_dialog()
	if _wants("11") or _wants("12"):
		await _scroll_to(&"dough")
		_press(_card(IapCatalog.DOUGH_SMALL).price_button())
		await _settle()
		_press(_shop().store().dialog().yes_button())
		await _settle()
		if _wants("11"):
			await _capture("11_in_flight")
		_double.backend.complete_purchase(IapCatalog.DOUGH_SMALL, BillingBackend.PurchaseState.PENDING)
		await _settle()
		if _wants("12"):
			await _capture("12_pending")
		_close_dialog()
	if _wants("13"):
		await _scroll_to(&"dough")
		_press(_card(IapCatalog.DOUGH_LARGE).price_button())
		await _settle()
		_press(_shop().store().dialog().yes_button())
		await _settle()
		_double.backend.fail_purchase(BillingBackend.Response.ERROR)
		await _settle()
		await _capture("13_failed")
		_close_dialog()
	if _wants("14"):
		_double.set_owned(IapCatalog.REMOVE_ADS, true)
		await _scroll_to(&"remove_ads")
		await _capture("14_owned")
	if _wants("15"):
		await _scroll_to(&"offer")
		_press(_shop().store().offer_card().price_button())
		await _settle()
		_press(_shop().store().dialog().yes_button())
		await _settle()
		_double.backend.complete_purchase(IapCatalog.STARTER_PACK, BillingBackend.PurchaseState.PENDING)
		await _settle()
		_close_dialog()
		await _settle()
		await _capture("15_offer_pending")
	# RC-LOC: the remaining purchase-state windows (text fit review; opened directly — same window the screen shows).
	for spec: Array in [["16", "16_not_saved", StorePurchaseDialog.Status.SAVE_FAILED],
			["17", "17_already_owned", StorePurchaseDialog.Status.OWNED],
			["18", "18_unavailable", StorePurchaseDialog.Status.UNAVAILABLE]]:
		if _wants(String(spec[0])):
			_shop().store().dialog().open_status(int(spec[2]))
			await _settle()
			await _capture(String(spec[1]))
			_close_dialog()
			await _settle()
	await _owner_1028_states()
	if _wants("19"):
		# Longest grant toast (STARTER PACK ADDED / BAŞLANGIÇ PAKETİ EKLENDİ) over the offer card, as the store shows it.
		await _scroll_to(&"offer")
		_shop().show_feedback(StoreText.t("IAP_TOAST_STARTER"), UiTokens.MINT, UiTokens.TEXT_ON_ACCENT,
			_shop().store().offer_card())
		await _settle()
		await _capture("19_toast_starter")
		_shop().hide_feedback()


func _write_fixture() -> void:
	var content: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2, "4": 2},
		"endless_high_score": 0, "dough": 335, "total_merges": 140, "merges_since_bonus_chest": 10,
		"unlocked_skins": ["common_01", "common_02", "rare_02", "epic_01"], "profile_showcase": ["rare_02"],
		"powerups": {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "daily_streak": 3,
		"last_login_date": Time.get_date_string_from_system(), "age_ad_band": "ADULT", "next_age_transition_date": "",
		"player_meta_version": 1, "player_xp": 400, "total_rounds_played": 12, "highest_tier_created": 5,
		"daily_rewards": {"day_key": DAY, "free_chest_claimed": false, "ad_chests_claimed": 1, "dough_ad_claimed": false,
			"popup_seen_day": DAY, "last_seen_day_key": DAY}}
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(content, "\t"))
	file.close()


func _print_measures() -> void:
	var shop: CanvasLayer = _shop()
	var cats: ShopCategoryBar = shop.category_bar()
	var widths: PackedStringArray = []
	for key in cats.visible_keys():
		widths.append("%s=%d" % [key, int(cats.chip(key).size.x)])
	var tile: Control = _card(IapCatalog.POWER_MINI)
	var ads: Control = _card(IapCatalog.REMOVE_ADS)
	print("SHOT-MEASURE canvas=%s cats_overflow=%s chips=[%s] tile=%s tile_cta=%s ads=%s ads_cta=%s offer=%s content_h=%d" % [
		str(get_viewport().get_visible_rect().size), str(cats.is_overflowing()), ", ".join(widths), str(tile.size),
		str(_card(IapCatalog.POWER_MINI).price_button().size), str(ads.size),
		str(_card(IapCatalog.REMOVE_ADS).price_button().size), str(shop.store().offer_card().size),
		int(shop.scroll().get_v_scroll_bar().max_value)])


# --- Shop operations -------------------------------------------------------------------------------------------------

func _shop() -> CanvasLayer:
	return _main._screens[SHOP_TAB]


func _card(id: String) -> StoreProductCard:
	return _shop().store().card(id)


func _open_shop() -> void:
	_main._show_tab(0)
	await get_tree().process_frame
	_main._show_tab(SHOP_TAB)
	_apply_safe_top()
	await _settle()


func _scroll_to(section: StringName) -> void:
	_shop().scroll_to_section(section, false)
	await _settle()


## Puts `node` right under the fixed zone.
func _scroll_to_node(node: Control) -> void:
	var shop: CanvasLayer = _shop()
	var scroll: ScrollContainer = shop.scroll()
	var target: float = node.global_position.y + float(scroll.scroll_vertical) - shop.content_top()
	scroll.scroll_vertical = int(maxf(target, 0.0))
	await _settle()


func _close_dialog() -> void:
	var dialog: StorePurchaseDialog = _shop().store().dialog()
	if dialog != null and dialog.is_open():
		dialog.close()


func _press(button: BaseButton) -> void:
	if button != null and button.is_visible_in_tree():
		button.pressed.emit()


# --- Capture ---------------------------------------------------------------------------------------------------------

func _apply_safe_top() -> void:
	if _safe_top < 0.0:
		return
	for screen in _main._screens:
		if screen.has_method("_layout_with_safe_top"):
			screen._layout_with_safe_top(_safe_top)
	if _main.has_method("global_nav"):
		_main.global_nav().relayout()


## Banner slot marker (shots only) + TEST badge on every frame.
func _build_overlays() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var slot: float = UiKit.banner_slot()
	if slot > 0.0:
		var rect := ColorRect.new()
		rect.color = Color(1.0, 1.0, 1.0, 0.16)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.position = Vector2(0.0, view.y - UiKit.safe_bottom(view) - slot)
		rect.size = Vector2(view.x, slot)
		layer.add_child(rect)
		var label := Label.new()
		label.text = "BANNER SLOT %d px (shot marker only)" % int(slot)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		label.add_theme_font_size_override("font_size", 20)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = rect.position
		label.size = rect.size
		layer.add_child(label)
	var badge := Label.new()
	badge.text = " TEST PRICES · FAKE BILLING (preview) "
	badge.add_theme_font_size_override("font_size", 16)
	badge.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.85, 0.1, 0.2, 0.85)
	box.set_corner_radius_all(6)
	badge.add_theme_stylebox_override("normal", box)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(view.x - 330.0, maxf(_safe_top, 0.0) + 2.0)
	layer.add_child(badge)


func _settle() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame


func _tag() -> String:
	return "%dx%d%s_%s" % [_size.x, _size.y, _mode, _lang]


func _capture(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var file: String = "%s_%s.png" % [shot_name, _tag()]
	var err: int = img.save_png(_out_dir.path_join(file))
	_shots += 1
	if err != OK:
		_png_errors += 1
	if img.get_size() != _size:
		_size_errors += 1
		print("SIZE ERROR: %s = %s, expected %s" % [file, str(img.get_size()), str(_size)])
	print(("saved : " if err == OK else "ERROR : "), file, " ", img.get_size())


func _shot_size(args: PackedStringArray) -> Vector2i:
	if args.size() < 2:
		return SHOT_SIZE
	var parts: PackedStringArray = args[1].split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return SHOT_SIZE
	return Vector2i(int(parts[0]), int(parts[1]))


func _family_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _clean() -> void:
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
