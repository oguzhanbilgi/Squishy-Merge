extends Node
## TASK/062 Phase 1A — Mağaza (Shop V3) görsel inceleme çekimleri. Dev aracı — oyun çalışırken kullanılmaz. `--headless`
## İLE ÇALIŞTIRILAMAZ (ekran görüntüsü). Aynı araç ESKİ Mağaza'da da (Phase 0, `main`) çalışır: önce / sonra karşılaştırması
## aynı durumlar ve ölçeklerle çekilir — V3'e özgü kancalar (`scroll_to_section`, `confirm_yes_button`) yoksa genel yol.
##
## Gerçek `main.tscn` + gerçek Mağaza sahnesi. Kayıt yolu `user://qa_shop_v3_shots/`'a YÖNLENDİRİLİR (satın almalar ve
## hata enjeksiyonları sahibin kaydına gitmez); sahibin kayıt ailesi başta / sonda bayt bayt karşılaştırılır, çıkışta yol /
## bellek / saat geri alınır. Banner kipinde yuva yalnız bu araçta yarı saydam plakayla işaretlenir.
##
##   01_overview            orta oyuncu (335 Hamur, 4 parça, stok 3/1/0/2), kaydırma en üstte
##   02_powers              GÜÇLER bölümü üstte
##   03_power_states        150 Hamur (Bomba / Sarsıntı yeter, Büyütücü / Temizleyici yetmez), stok 0/1/3/12
##   04_collection          KOLEKSİYON bölümü başı (Yaygın)
##   05_collection_rare     Nadir bölümü
##   06_collection_end      Epik + Efsanevi (kaydırma sonu)
##   07_confirm_power       Bomba onay penceresi
##   08_confirm_skin        Nadir parça onay penceresi
##   09_after_power         Bomba SATIN AL → kalıcı satın alma anı (geri bildirim + stok)
##   10_after_skin          parça satın alındı (SAHİPSİN)
##   11_insufficient        80 Hamur ile Bomba dokunuşu (yetersiz geri bildirimi)
##   12_save_failed         kayıt yazılamadı (SaveFile.Fault.TEMP_OPEN) — sonuç gösterimi
##   13_save_pending        kayıt kurtarma kopyasında (SaveFile.Fault.COMMIT_AND_ROLLBACK) — sonuç gösterimi
##   14_all_owned           tüm koleksiyon sahip (Efsanevi bölümü)
##   15_stock_matrix        170 Hamur: Bomba stok 0 (yeter) · Büyütücü 0 (yetmez) · Sarsıntı 1 (yeter) · Temizleyici 12
##                          (yeter) — Phase 1A.1 stok 0 görünümü
##
## Kipler: varsayılan masaüstü (yuva yok) · `banner` (yuva 112) · `a36` (üst pay 61 + yuva 112) · `a36nb` (üst pay 61).
##   godot --resolution GxY --path . res://tools/shop_v3_shots.tscn -- <çıktı> [GxY] [banner|a36|a36nb] [only=01,07,...]
##     [cta=a]   Phase 1A.1 A/B: fiyat CTA'larında "AL" kelimesi KAPALI (Varyant A — yalnız ikon + fiyat); geri kalan her şey
##               aynı kod. Varsayılan = üretim (Varyant B, "AL ● 120").
## Her karenin piksel boyutu doğrulanır: tutmazsa "BOYUT HATASI" ve çıkış 3 (5 PNG yazılamadı, 6 hiç kare, 4 --headless).

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SHOT_SIZE := Vector2i(720, 1280)
const A36_SAFE_TOP: float = 61.0
const A36_BANNER_DP: int = 64
const A36_DENSITY: float = 2.625
const DIR: String = "user://qa_shop_v3_shots"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-10-13"
const SHOP_TAB: int = 3

var _out_dir: String = ""
var _size: Vector2i = SHOT_SIZE
var _safe_top: float = -1.0
var _banner: bool = false
var _mode: String = ""
var _only: PackedStringArray = PackedStringArray()
var _main: Node2D
var _main_script: GDScript = load("res://scripts/main.gd")
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _shots: int = 0
var _size_errors: int = 0
var _png_errors: int = 0
var _finished: bool = false
var _redirected: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("HATA: --headless ile çalışmaz (ekran görüntüsü). Kayda dokunulmadı.")
		_finished = true
		get_tree().quit(4)
		return
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://shop_v3_shots")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_size = _shot_size(args)
	for arg in args:
		var a: String = String(arg)
		match a:
			"a36":
				_safe_top = A36_SAFE_TOP
				_banner = true
				_mode = "_a36"
			"a36nb":
				_safe_top = A36_SAFE_TOP
				_mode = "_a36nb"
			"banner":
				_banner = true
				_mode = "_banner"
		if a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",", false)
		if a == "cta=a":
			ShopPowerCard.buy_word = ""
		# Store V4: Mağaza metni store.csv anahtarlarından; `lang=tr` onaylı Türkçe Shop V3 ile önce / sonra karşılaştırması.
		if a.begins_with("lang="):
			var store_locale: GDScript = load("res://tools/store_locale.gd")
			store_locale.register()
			store_locale.use(a.trim_prefix("lang="))
	DisplayServer.window_set_size(_size)
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.window_get_size() != _size:
		push_warning("pencere %s istendi, %s çalışıyor — `--resolution %dx%d` ile başlatın" % [
			str(_size), str(DisplayServer.window_get_size()), _size.x, _size.y])

	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _family_snapshot()
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	_redirected = true
	DailyRewards.clock_override = DAY
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		if not _finished:
			print("HATA: bekçi — çekim 600 s'de bitmedi, SaveManager geri alındı")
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
	_build_banner_overlay()
	print("SHOT-INFO size=%s mode=%s safe_top=%d banner_slot=%d v3=%s buy_word='%s'" % [str(_size), _mode,
		int(_safe_top), int(UiKit.banner_slot()), str(_shop().has_method("scroll_to_section")), ShopPowerCard.buy_word])

	await _run_states()

	print("SHOT-OWNER-SAVE %s" % ("byte-identical" if _family_snapshot() == _owner_family else "DIFFERS"))
	print("bitti -> %s (%d kare, %d boyut hatası, %d PNG hatası)" % [_out_dir, _shots, _size_errors, _png_errors])
	_finish(3 if _size_errors > 0 else (5 if _png_errors > 0 else (6 if _shots == 0 else 0)))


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
	print("HATA: çekim bitmeden ağaçtan çıkıldı — SaveManager geri alındı")
	_restore()


func _restore() -> void:
	if not _redirected:
		return
	SaveFile.fault = SaveFile.Fault.NONE
	DailyRewards.clock_override = ""
	ShopPowerCard.buy_word = ShopPowerCard.BUY_WORD
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _wants(key: String) -> bool:
	return _only.is_empty() or _only.has(key)


# --- Durumlar -----------------------------------------------------------------------------------

func _run_states() -> void:
	_put_mid()
	await _open_shop()
	_print_measures()
	if _wants("01"):
		await _capture("01_overview")
	if _wants("02"):
		await _scroll_to(&"powers")
		await _capture("02_powers")
	if _wants("03"):
		SaveManager.data["dough"] = 150
		SaveManager.data["powerups"] = {"bomb": 0, "upgrade": 1, "shake": 3, "clear_small": 12}
		await _open_shop()
		await _scroll_to(&"powers")
		await _capture("03_power_states")
		_put_mid()
		await _open_shop()
	if _wants("04"):
		await _scroll_to(&"collection")
		await _capture("04_collection")
	if _wants("05"):
		await _scroll_to_card(&"rare_01")
		await _capture("05_collection_rare")
	if _wants("06"):
		await _scroll_to_end()
		await _capture("06_collection_end")
	if _wants("07"):
		await _open_shop()
		await _scroll_to(&"powers")
		_press(_shop().power_card(PowerUp.Type.BOMB).buy_button())
		await _settle()
		await _capture("07_confirm_power")
		await _close_confirm()
	if _wants("08"):
		await _scroll_to_card(&"rare_03")
		_press(_shop().skin_card(&"rare_03").buy_button())
		await _settle()
		await _capture("08_confirm_skin")
		await _close_confirm()
	if _wants("09"):
		await _open_shop()
		await _scroll_to(&"powers")
		_press(_shop().power_card(PowerUp.Type.BOMB).buy_button())
		await _settle()
		_press(_confirm_yes())
		await _after_feedback()
		await _capture("09_after_power")
	if _wants("10"):
		_put_mid()
		await _open_shop()
		await _scroll_to_card(&"rare_03")
		_press(_shop().skin_card(&"rare_03").buy_button())
		await _settle()
		_press(_confirm_yes())
		await _after_feedback()
		await _capture("10_after_skin")
	if _wants("11"):
		_put_mid()
		SaveManager.data["dough"] = 80
		await _open_shop()
		await _scroll_to(&"powers")
		_press(_shop().power_card(PowerUp.Type.BOMB).buy_button())
		await _after_feedback()
		await _capture("11_insufficient")
	if _wants("12"):
		_put_mid()
		await _open_shop()
		await _scroll_to(&"powers")
		_press(_shop().power_card(PowerUp.Type.BOMB).buy_button())
		await _settle()
		SaveFile.fault = SaveFile.Fault.TEMP_OPEN
		_press(_confirm_yes())
		SaveFile.fault = SaveFile.Fault.NONE
		await _after_feedback()
		print("SHOT-STATE 12 dough=%d bomb=%d" % [SaveManager.dough(), SaveManager.powerup_count(PowerUp.Type.BOMB)])
		await _capture("12_save_failed")
	if _wants("13"):
		_put_mid()
		await _open_shop()
		await _scroll_to(&"powers")
		_press(_shop().power_card(PowerUp.Type.BOMB).buy_button())
		await _settle()
		SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
		_press(_confirm_yes())
		SaveFile.fault = SaveFile.Fault.NONE
		await _after_feedback()
		print("SHOT-STATE 13 dough=%d bomb=%d" % [SaveManager.dough(), SaveManager.powerup_count(PowerUp.Type.BOMB)])
		await _capture("13_save_pending")
	if _wants("14"):
		_put_mid()
		var all: Array = []
		for skin in SkinLibrary.all():
			all.append(String(skin.id))
		SaveManager.data["unlocked_skins"] = all
		await _open_shop()
		await _scroll_to_end()
		await _capture("14_all_owned")
	if _wants("15"):
		# Stok × Hamur matrisi (Phase 1A.1): stok 0 hiçbir zaman "satın alınamaz" demek değil.
		_put_mid()
		SaveManager.data["dough"] = 170
		SaveManager.data["powerups"] = {"bomb": 0, "upgrade": 0, "shake": 1, "clear_small": 12}
		await _open_shop()
		await _scroll_to(&"powers")
		await _capture("15_stock_matrix")


func _put_mid() -> void:
	SaveManager.data["dough"] = 335
	SaveManager.data["unlocked_skins"] = ["common_01", "common_02", "rare_02", "epic_01"]
	SaveManager.data["profile_showcase"] = ["rare_02"]
	SaveManager.data["powerups"] = {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}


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


## Yerleşim ölçüleri (tuval px) — inceleme raporu için; yalnız okur.
func _print_measures() -> void:
	var shop: CanvasLayer = _shop()
	var power: Control = shop.power_cards()[0]
	var skin: Control = shop.skin_cards()[0]
	var line: String = "SHOT-MEASURE canvas=%s bar_h=%d power_card=%s power_buy=%s skin_card=%s skin_buy=%s content_h=%d" % [
		str(get_viewport().get_visible_rect().size), int(shop.top_bar().height()), str(power.size),
		str(power.buy_button().size), str(skin.size), str(skin.buy_button().size),
		int(shop.scroll().get_v_scroll_bar().max_value)]
	if shop.has_method("category_bar"):
		line += " chips=%s content_top=%d nav_reserve=%d banner=%d" % [str(shop.category_bar().size),
			int(shop.content_top()), int(_main.global_nav().reserve()), int(UiKit.banner_slot())]
		var headers: Array = shop.section_headers()
		if headers.size() >= 2:
			line += " section_header_h=%d" % int((headers[1] as Control).size.y)
	print(line)


# --- Mağaza işlemleri ---------------------------------------------------------------------------

func _shop() -> CanvasLayer:
	return _main._screens[SHOP_TAB]


func _open_shop() -> void:
	_main._show_tab(0)
	await get_tree().process_frame
	_main._show_tab(SHOP_TAB)
	_apply_safe_top()
	await _settle()


func _scroll_to(section: StringName) -> void:
	var shop: CanvasLayer = _shop()
	if shop.has_method("scroll_to_section"):
		shop.scroll_to_section(section, false)
	else:
		var titles: Dictionary = {&"powers": "GÜÇLER", &"collection": "KOLEKSİYON", &"free": "GÜNLÜK ÖDÜLLER"}
		for header in shop.section_headers():
			if (header.get_meta(&"title_label") as Label).text == String(titles.get(section, "")):
				var scroll: ScrollContainer = shop.scroll()
				var target: float = header.global_position.y + float(scroll.scroll_vertical) \
					- (shop.top_bar().height() + 36.0)
				scroll.scroll_vertical = int(maxf(target, 0.0))
	await _settle()


func _scroll_to_card(id: StringName) -> void:
	_shop().focus_skin(id)
	await _settle()
	await _settle()


func _scroll_to_end() -> void:
	var scroll: ScrollContainer = _shop().scroll()
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _settle()


func _confirm_yes() -> Button:
	var shop: CanvasLayer = _shop()
	if shop.has_method("confirm_yes_button"):
		return shop.confirm_yes_button()
	return shop._confirm_yes


func _close_confirm() -> void:
	var shop: CanvasLayer = _shop()
	if shop.is_confirm_open():
		shop.handle_back()
	await _settle()


## Kodla etkinleştirme (GestureGuard: görünür düğmede kod basışı geçerli — test yoluyla aynı).
func _press(button: Button) -> void:
	if button != null and button.is_visible_in_tree():
		button.pressed.emit()


## Geri bildirim plakası / kart pop'u görünür olsun (yükselme yarısında).
func _after_feedback() -> void:
	await get_tree().create_timer(0.35).timeout
	await get_tree().process_frame


# --- Çekim --------------------------------------------------------------------------------------

func _apply_safe_top() -> void:
	if _safe_top < 0.0:
		return
	for screen in _main._screens:
		if screen.has_method("_layout_with_safe_top"):
			screen._layout_with_safe_top(_safe_top)
	if _main.has_method("global_nav"):
		_main.global_nav().relayout()


func _build_banner_overlay() -> void:
	var slot: float = UiKit.banner_slot()
	if slot <= 0.0:
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var rect := ColorRect.new()
	rect.color = Color(1.0, 1.0, 1.0, 0.16)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(0.0, view.y - UiKit.safe_bottom(view) - slot)
	rect.size = Vector2(view.x, slot)
	layer.add_child(rect)
	var label := Label.new()
	label.text = "BANNER YUVASI %d px (yalnız çekim işareti)" % int(slot)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	layer.add_child(label)


func _settle() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame


func _tag() -> String:
	return "%dx%d%s" % [_size.x, _size.y, _mode]


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var file: String = "%s_%s.png" % [name, _tag()]
	var err: int = img.save_png(_out_dir.path_join(file))
	_shots += 1
	if err != OK:
		_png_errors += 1
	if img.get_size() != _size:
		_size_errors += 1
		print("BOYUT HATASI: %s = %s, beklenen %s" % [file, str(img.get_size()), str(_size)])
	print(("kaydedildi : " if err == OK else "HATA       : "), file, " ", img.get_size())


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
