extends Node
## TASK/064 — Koleksiyon / Profil / Ayarlar V3 tutarlılık cilası: görsel inceleme çekimleri (taban ve aday AYNI araçla).
## Dev aracı — oyun çalışırken kullanılmaz. `--headless` İLE ÇALIŞTIRILAMAZ (ekran görüntüsü). Gerçek `main.tscn`, gerçek
## Koleksiyon / Profil / Ayarlar yolları. Kayıt yolu `user://qa_meta_v3_shots/`'a YÖNLENDİRİLİR; sahibin kayıt ailesi başta /
## sonda bayt bayt karşılaştırılır, çıkışta yol / bellek geri alınır. Banner kipinde yuva yalnız bu araçta yarı saydam
## plakayla işaretlenir (sahte reklam arka ucu yalnız yuva yüksekliğini verir; reklam / ödül YOK).
##
##   c01_top            Koleksiyon, orta oyuncu (6 parça, vitrin 1), en üstte
##   c02_end            Koleksiyon kaydırma sonu (son satır kabuğun / banner'ın üstünde mi)
##   c03_detail_locked  kilitli Yaygın parça detayı (MAĞAZAYA GİT)
##   c04_detail_owned   sahip parça detayı (VİTRİNE EKLE)
##   c05_detail_slot2   vitrinin 2. yuvası (AVATAR YAP + VİTRİNDEN ÇIKAR)
##   c06_detail_replace dolu vitrin → değiştirme adımı (VAZGEÇ)
##   c07_complete       20/20 koleksiyon, en üstte
##   p01_top            Profil, orta oyuncu, en üstte
##   p02_mid            Profil BAŞARIMLAR bölümü üstte
##   p03_end            Profil kaydırma sonu (KOLEKSİYONA GİT kabuğun üstünde mi)
##   p04_achievements   BAŞARIMLAR penceresi
##   p05_titles         UNVANLAR penceresi
##   p06_settings       Ayarlar (Profil dişlisinden)
##   p07_privacy        Ayarlar, Gizlilik metni açık
##   p08_fresh_top      Profil, yeni oyuncu (boş vitrin)
##
## Kipler: varsayılan (yuva yok) · `banner` (yuva 112 — A36 yoğunluğunda 64 dp) · `a36` (üst pay 61 + yuva) · `a36nb`
## (üst pay 61, yuva yok).
##   godot --resolution GxY --path . res://tools/meta_v3_shots.tscn -- <çıktı> [GxY] [banner|a36|a36nb] [only=c01,p03,...]
## Her kare için `SHOT-MEASURE <ad> ...` satırı (tuval px): dokunma hedefleri, son içerik ↔ kabuk / banner aralığı.
## Çıkış: 0 tamam · 3 boyut hatası · 4 --headless · 5 PNG yazılamadı · 6 hiç kare.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SHOT_SIZE := Vector2i(720, 1280)
const A36_SAFE_TOP: float = 61.0
const A36_BANNER_DP: int = 64
const A36_DENSITY: float = 2.625
const DIR: String = "user://qa_meta_v3_shots"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-10-13"
const COLLECTION_TAB: int = 2
const PROFILE_TAB: int = 4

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
	# Yerelleştirme: `lang=en|tr` argümanı (kaydetmez) — EN / TR çekimleri.
	preload("res://tools/shot_lang.gd").apply_from_args()
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://meta_v3_shots")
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
	print("SHOT-INFO size=%s canvas=%s mode=%s safe_top=%d banner_slot=%d nav_reserve=%d" % [str(_size),
		str(get_viewport().get_visible_rect().size), _mode, int(_safe_top), int(UiKit.banner_slot()),
		int(_main.global_nav().reserve())])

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
	DailyRewards.clock_override = ""
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _wants(key: String) -> bool:
	return _only.is_empty() or _only.has(key)


# --- Durumlar -----------------------------------------------------------------------------------

func _run_states() -> void:
	# --- Koleksiyon ---
	_put_mid()
	if _wants("c01"):
		await _open_tab(COLLECTION_TAB)
		_measure_collection("c01_top")
		await _capture("c01_top")
	if _wants("c02"):
		await _open_tab(COLLECTION_TAB)
		await _scroll_end(_collection().scroll())
		_measure_collection("c02_end")
		await _capture("c02_end")
	if _wants("c03"):
		await _open_detail(&"common_03")
		_measure_detail("c03_detail_locked")
		await _capture("c03_detail_locked")
	if _wants("c04"):
		await _open_detail(&"epic_01")
		_measure_detail("c04_detail_owned")
		await _capture("c04_detail_owned")
	if _wants("c05"):
		SaveManager.data["profile_showcase"] = ["rare_02", "common_01"]
		await _open_detail(&"common_01")
		_measure_detail("c05_detail_slot2")
		await _capture("c05_detail_slot2")
		_put_mid()
	if _wants("c06"):
		SaveManager.data["profile_showcase"] = ["rare_02", "common_01", "common_02"]
		await _open_detail(&"epic_01")
		_press(_collection().detail_primary())
		await _settle()
		_measure_detail("c06_detail_replace")
		await _capture("c06_detail_replace")
		_put_mid()
	_close_detail()
	if _wants("c07"):
		var all: Array = []
		for skin in SkinLibrary.all():
			all.append(String(skin.id))
		SaveManager.data["unlocked_skins"] = all
		SaveManager.data["profile_showcase"] = ["legendary_02", "epic_03", "rare_02"]
		await _open_tab(COLLECTION_TAB)
		await _capture("c07_complete")
		_put_mid()
	# --- Profil ---
	if _wants("p01"):
		await _open_tab(PROFILE_TAB)
		_measure_profile("p01_top")
		await _capture("p01_top")
	if _wants("p02"):
		await _open_tab(PROFILE_TAB)
		var header: Control = _profile().section(&"achievements")
		if header != null:
			var scroll: ScrollContainer = _profile().scroll()
			scroll.scroll_vertical = int(maxf(header.global_position.y + float(scroll.scroll_vertical)
				- (_profile().top_bar().height() + 24.0), 0.0))
			await _settle()
		await _capture("p02_mid")
	if _wants("p03"):
		await _open_tab(PROFILE_TAB)
		await _scroll_end(_profile().scroll())
		_measure_profile("p03_end")
		await _capture("p03_end")
	if _wants("p04"):
		await _open_tab(PROFILE_TAB)
		_profile().open_achievements()
		await _settle()
		await _capture("p04_achievements")
		_profile().handle_back()
		await _settle()
	if _wants("p05"):
		await _open_tab(PROFILE_TAB)
		_profile().open_title_selector()
		await _settle()
		_measure_titles("p05_titles")
		await _capture("p05_titles")
		_profile().handle_back()
		await _settle()
	if _wants("p06"):
		await _open_tab(PROFILE_TAB)
		_press(_profile().settings_button())
		await _settle()
		_measure_settings("p06_settings")
		await _capture("p06_settings")
		_main.close_settings()
		await _settle()
	if _wants("p07"):
		await _open_tab(PROFILE_TAB)
		_press(_profile().settings_button())
		await _settle()
		var privacy: Button = _settings_privacy_button()
		if privacy != null:
			privacy.pressed.emit()
			await _settle()
		_measure_settings("p07_privacy")
		await _capture("p07_privacy")
		_main.close_settings()
		await _settle()
	if _wants("p08"):
		_put_fresh()
		await _open_tab(PROFILE_TAB)
		await _capture("p08_fresh_top")
		_put_mid()


func _put_mid() -> void:
	SaveManager.data["dough"] = 335
	SaveManager.data["unlocked_skins"] = ["common_01", "common_02", "rare_02", "common_04", "rare_05", "epic_01"]
	SaveManager.data["profile_showcase"] = ["rare_02"]
	SaveManager.data["powerups"] = {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}
	SaveManager.data["highest_level_unlocked"] = 5
	SaveManager.data["level_stars"] = {"1": 3, "2": 3, "3": 2, "4": 2}
	SaveManager.data["total_merges"] = 1234
	SaveManager.data["total_rounds_played"] = 17
	SaveManager.data["highest_tier_created"] = 5
	SaveManager.data["player_xp"] = 400


func _put_fresh() -> void:
	SaveManager.data["dough"] = 0
	SaveManager.data["unlocked_skins"] = []
	SaveManager.data["profile_showcase"] = []
	SaveManager.data["powerups"] = {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1}
	SaveManager.data["highest_level_unlocked"] = 1
	SaveManager.data["level_stars"] = {}
	SaveManager.data["total_merges"] = 0
	SaveManager.data["total_rounds_played"] = 0
	SaveManager.data["highest_tier_created"] = 0
	SaveManager.data["player_xp"] = 0


func _write_fixture() -> void:
	var content: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2, "4": 2},
		"endless_high_score": 0, "dough": 335, "total_merges": 1234, "merges_since_bonus_chest": 10,
		"unlocked_skins": ["common_01", "common_02", "rare_02", "common_04", "rare_05", "epic_01"],
		"profile_showcase": ["rare_02"],
		"powerups": {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "daily_streak": 3,
		"last_login_date": Time.get_date_string_from_system(), "age_ad_band": "ADULT", "next_age_transition_date": "",
		"player_meta_version": 1, "player_xp": 400, "total_rounds_played": 17, "highest_tier_created": 5,
		"daily_rewards": {"day_key": DAY, "free_chest_claimed": false, "ad_chests_claimed": 1, "dough_ad_claimed": false,
			"popup_seen_day": DAY, "last_seen_day_key": DAY}}
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(content, "\t"))
	file.close()


# --- Ekran işlemleri ----------------------------------------------------------------------------

func _collection() -> CanvasLayer:
	return _main._screens[COLLECTION_TAB]


func _profile() -> CanvasLayer:
	return _main._screens[PROFILE_TAB]


func _open_tab(tab: int) -> void:
	_close_detail()
	_main._show_tab(0)
	await get_tree().process_frame
	_main._show_tab(tab)
	_apply_safe_top()
	await _settle()


func _open_detail(id: StringName) -> void:
	await _open_tab(COLLECTION_TAB)
	_collection().open_detail(id)
	await _settle()


func _close_detail() -> void:
	if _main != null and _collection().is_detail_open():
		_collection().close_detail(false)


func _scroll_end(scroll: ScrollContainer) -> void:
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _settle()


func _press(button: Button) -> void:
	if button != null and button.is_visible_in_tree():
		button.pressed.emit()


func _settings_panel() -> CanvasLayer:
	return _main._settings


func _settings_privacy_button() -> Button:
	var panel: CanvasLayer = _settings_panel()
	return panel._privacy_button if "_privacy_button" in panel else null


# --- Ölçüm (yalnız okur) ------------------------------------------------------------------------

func _r(c: Control) -> String:
	if c == null or not c.is_visible_in_tree():
		return "-"
	var rect: Rect2 = c.get_global_rect()
	return "%dx%d@%d,%d" % [int(rect.size.x), int(rect.size.y), int(rect.position.x), int(rect.position.y)]


func _limits() -> String:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var nav_top: float = _main.global_nav().footprint().position.y
	var banner_top: float = view.y - UiKit.safe_bottom(view) - UiKit.banner_slot()
	return "nav_top=%d banner_top=%d" % [int(nav_top), int(banner_top)]


func _measure_collection(name: String) -> void:
	var screen: CanvasLayer = _collection()
	var cards: Array = screen.cards()
	var last: Control = cards[cards.size() - 1]
	var nav_top: float = _main.global_nav().footprint().position.y
	print("SHOT-MEASURE %s %s add=%s card=%s last_card=%s gap_last_to_nav=%d header=%s" % [name, _limits(),
		_r(screen.top_bar().add_button()), _r(cards[0]), _r(last),
		int(nav_top - last.get_global_rect().end.y), _r(screen.header())])


func _measure_detail(name: String) -> void:
	var screen: CanvasLayer = _collection()
	print("SHOT-MEASURE %s %s frame=%s primary=%s secondary=%s close=%s note='%s'" % [name, _limits(),
		_r(screen.detail_frame()), _r(screen.detail_primary()), _r(screen.detail_secondary()),
		_r(screen.detail_frame().get_meta(&"close_button")), screen.detail_note_text()])


func _measure_profile(name: String) -> void:
	var screen: CanvasLayer = _profile()
	var cta: Control = screen.collection_cta()
	var nav_top: float = _main.global_nav().footprint().position.y
	print("SHOT-MEASURE %s %s gear=%s title_btn=%s ach_cta=%s col_cta=%s gap_cta_to_nav=%d slot=%s" % [name, _limits(),
		_r(screen.settings_button()), _r(screen.title_button()), _r(screen.achievements_cta()), _r(cta),
		int(nav_top - cta.get_global_rect().end.y), _r(screen.showcase_slots()[0])])


func _measure_titles(name: String) -> void:
	var rows: Array = _profile().title_selector().rows()
	print("SHOT-MEASURE %s frame=%s row=%s" % [name, _r(_profile().title_selector().frame()),
		_r(rows[0] if rows.size() > 0 else null)])


func _measure_settings(name: String) -> void:
	var panel: CanvasLayer = _settings_panel()
	var frame: Control = panel.frame()
	var close: Button = frame.get_meta(&"close_button")
	var line: String = "SHOT-MEASURE %s frame=%s x=%s" % [name, _r(frame), _r(close)]
	for field in ["_sfx_toggle", "_haptics_toggle", "_privacy_button", "_close"]:
		if field in panel:
			line += " %s=%s" % [field.trim_prefix("_"), _r(panel.get(field))]
	print(line)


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
