extends Node
## TASK/063 — Meydan Okuma merkezi V3 (Challenge Hub) görsel inceleme çekimleri. Dev aracı — oyun çalışırken kullanılmaz.
## `--headless` İLE ÇALIŞTIRILAMAZ (ekran görüntüsü).
##
## Gerçek `main.tscn`; kayıt durumları BELLEKTE sabit vitrin oyuncusu (SENTETİK) ve sabit gün (`DailyRewards.clock_override`:
## 2026-10-01 Perşembe → T5 · 420 · 15; 2026-10-02 Cuma → T6 · 540 · 36). Kayıt yolu `user://qa_challenge_hub_shots/`'a
## YÖNLENDİRİLİR (Main'in yazmaları sahibin kaydına gitmez); sahibin kayıt ailesi başta / sonda bayt bayt karşılaştırılır.
## Banner kipinde yuva yalnız bu araçta yarı saydam plakayla işaretlenir (masaüstünde gerçek banner çizilmez).
##
##   01_home_available · 02_hub_from_home · 03_map_available · 04_hub_from_map · 05_hub_t6 ·
##   06_home_completed · 07_map_completed · 08_hub_completed · 09_home_locked · 10_map_locked
## (kilitli = kuralın tanımladığı tek ulaşılabilir kilit: gün gerçeği yok → girişler gizli, merkez açılmaz)
##
##   godot --resolution GxY --path . res://tools/challenge_hub_shots.tscn -- <çıktı_klasörü> [GxY] [banner|a36|a36nb] [only=…]

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SHOT_SIZE := Vector2i(720, 1280)
const A36_SAFE_TOP: float = 61.0
const A36_BANNER_DP: int = 64
const A36_DENSITY: float = 2.625
const REDIRECT_DIR: String = "user://qa_challenge_hub_shots"
const MON: String = "2026-09-28"
const THU: String = "2026-10-01"
const FRI: String = "2026-10-02"

var _out_dir: String = ""
var _size: Vector2i = SHOT_SIZE
var _safe_top: float = 0.0
var _banner: bool = false
var _mode: String = ""
var _owner_family: Dictionary = {}
var _only: PackedStringArray = PackedStringArray()
var _main: Node2D
var _main_script: GDScript = load("res://scripts/main.gd")
var _saved_data: Dictionary = {}
var _shots: int = 0
var _errors: int = 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("HATA: --headless ile çalışmaz (ekran görüntüsü). Kayda dokunulmadı.")
		get_tree().quit(4)
		return
	# Yerelleştirme: `lang=en|tr` argümanı (kaydetmez) — EN / TR çekimleri.
	preload("res://tools/shot_lang.gd").apply_from_args()
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://challenge_hub_shots")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_size = _shot_size(args)
	for arg in args:
		var a: String = String(arg)
		if a == "a36":
			_safe_top = A36_SAFE_TOP
			_banner = true
			_mode += "_a36"
		elif a == "a36nb":
			_safe_top = A36_SAFE_TOP
			_mode += "_a36nb"
		elif a == "banner":
			_banner = true
			_mode += "_banner"
		elif a.begins_with("only="):
			_only = a.trim_prefix("only=").split(",", false)
	DisplayServer.window_set_size(_size)
	await get_tree().process_frame
	await get_tree().process_frame

	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _family_snapshot()
	DirAccess.make_dir_recursive_absolute(REDIRECT_DIR)
	SaveManager.save_path = REDIRECT_DIR + "/save.json"
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		print("HATA: bekçi — çekim 600 s'de bitmedi")
		_restore()
		get_tree().quit(2))
	_apply_player(THU, false)

	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	fake.adaptive_height_dp = A36_BANNER_DP if _banner else 0
	# Yuva tuval px'te A36 ile aynı (112): 720 pencerede A36 yoğunluğu gerçek dışı 168 px üretirdi.
	fake.density_value = A36_DENSITY * float(_size.x) / 1080.0
	await _make_main(fake)
	if _banner:
		fake.complete_consent_update(true)
		fake.complete_init()
		await _settle()
		_apply_safe_top()
	_build_banner_overlay()
	print("SHOT-INFO size=%s mode=%s safe_top=%d banner_slot=%d" % [str(_size), _mode, int(_safe_top),
		int(UiKit.banner_slot())])

	# Açık (Perşembe T5).
	_apply_player(THU, false)
	await _show_tab(0)
	await _capture("01_home_available")
	await _open_hub()
	await _capture("02_hub_from_home")
	_print_hub("hub_from_home")
	await _close_hub()
	await _show_tab(1)
	await _capture("03_map_available")
	await _press_portal()
	await _capture("04_hub_from_map")
	await _close_hub()
	# Açık (Cuma T6).
	_apply_player(FRI, false)
	await _show_tab(0)
	await _open_hub()
	await _capture("05_hub_t6")
	await _close_hub()
	# Bugün tamamlandı (= ödül alındı).
	_apply_player(THU, true)
	await _show_tab(0)
	await _capture("06_home_completed")
	await _show_tab(1)
	await _capture("07_map_completed")
	await _press_portal()
	await _capture("08_hub_completed")
	_print_hub("hub_completed")
	await _close_hub()
	# Kilitli (kural): gün gerçeği yok → girişler gizli, merkez açılmaz.
	_apply_player(THU, false)
	DailyRewards.clock_override = "bozuk-saat"
	SaveManager.data["daily_rewards"]["last_seen_day_key"] = ""
	await _show_tab(0)
	_main.open_daily_challenge()
	await _settle()
	print("SHOT-LOCKED hub_open=%s home_entry=%s" % [str(_main._challenge_sheet.visible),
		str(_main._screens[0].challenge_button().visible)])
	await _capture("09_home_locked")
	await _show_tab(1)
	await _capture("10_map_locked")

	await _free_main()
	_restore()
	print("SHOT-OWNER-SAVE %s" % ("byte-identical" if _family_snapshot() == _owner_family else "DIFFERS"))
	print("SHOT-DONE %d -> %s (%d hata)" % [_shots, _out_dir, _errors])
	get_tree().quit(0 if _errors == 0 and _shots > 0 else 3)


func _restore() -> void:
	DailyRewards.clock_override = ""
	_main_script.ads_backend_override = null
	UiKit.set_banner_slot(0.0)
	SaveManager.save_path = SaveManager.SAVE_PATH
	for p: String in [REDIRECT_DIR + "/save.json", REDIRECT_DIR + "/save.json" + SaveFile.TEMP_SUFFIX,
			REDIRECT_DIR + "/save.json" + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if DirAccess.dir_exists_absolute(REDIRECT_DIR):
		DirAccess.remove_absolute(REDIRECT_DIR)
	SaveManager.data = _saved_data


func _make_main(fake: FakeAdBackend) -> void:
	_main_script.ads_backend_override = fake
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_main_script.ads_backend_override = null
	_apply_safe_top()


func _apply_safe_top() -> void:
	if _safe_top <= 0.0:
		return
	for screen in _main._screens:
		if screen.has_method("_layout_with_safe_top"):
			screen._layout_with_safe_top(_safe_top)
	_main._challenge_sheet.layout_with_safe_top(_safe_top)
	if _main.has_method("global_nav"):
		_main.global_nav().relayout()


func _free_main() -> void:
	_main.queue_free()
	_main = null
	await get_tree().process_frame
	await get_tree().process_frame


## Vitrin oyuncusu (yalnız bellekte; SENTETİK): orta ilerleme (1–4 tamam, 5 sıradaki), 13+ yetişkin bandı, günlük giriş
## bugün alınmış, günlük pencere bugün görülmüş; `done` = bugünün meydan okuması tamamlandı (ödül alındı).
func _apply_player(day: String, done: bool) -> void:
	DailyRewards.clock_override = day
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()
	SaveManager.data["onboarding_completed"] = true
	SaveManager.data["onboarding_completed_day"] = ""
	SaveManager.data["highest_level_unlocked"] = 5
	SaveManager.data["level_stars"] = {"1": 3, "2": 3, "3": 2, "4": 3}
	SaveManager.data["endless_high_score"] = 0
	SaveManager.data["dough"] = 1240
	SaveManager.data["daily_streak"] = 3
	SaveManager.data["age_ad_band"] = "ADULT"
	SaveManager.data["next_age_transition_date"] = ""
	SaveManager.data["daily_rewards"] = {"day_key": day, "free_chest_claimed": true, "ad_chests_claimed": 0,
		"dough_ad_claimed": false, "popup_seen_day": day, "last_seen_day_key": day}
	SaveManager.data["missions"] = {"version": 1, "day_key": day, "week_start_day_key": MON,
		"daily_progress": {"daily_merges": 5, "daily_rounds": 0, "daily_clear": 0}, "daily_rewarded": [],
		"weekly_progress": {"weekly_merges": 30, "weekly_rounds": 4, "weekly_clears": 2}, "weekly_rewarded": []}
	SaveManager.data["daily_challenge"] = {"version": 1, "completed_day_key": day if done else ""}


func _show_tab(tab: int) -> void:
	_main._show_tab(1 - tab if tab <= 1 else 0)
	await get_tree().process_frame
	_main._show_tab(tab)
	_apply_safe_top()
	await _settle()


func _open_hub() -> void:
	_main.open_daily_challenge()
	await _settle()
	await _settle()


func _press_portal() -> void:
	var portal: MapChallengePortal = _main._screens[1].challenge_portal()
	if portal == null or not portal.visible:
		print("HATA: portal görünmüyor")
		_errors += 1
		return
	portal.pressed.emit()
	await _settle()
	await _settle()


func _close_hub() -> void:
	_main._challenge_sheet.close_sheet(false)
	await _settle()


func _print_hub(tag: String) -> void:
	var hub: DailyChallengeOverlay = _main._challenge_sheet
	if not hub.visible:
		print("HATA: merkez açık değil (%s)" % tag)
		_errors += 1
		return
	var frame: Rect2 = hub.frame().get_global_rect()
	print("SHOT-HUB %s state=%s title='%s' goal='%s' moves='%s' reward='%s' claimed='%s' frame=%s ribbon_px=%d scrolls=%s" % [
		tag, hub.hub_state(), hub.title_text(), hub.goal_text(), hub.moves_text(), hub.reward_text(), hub.claimed_text(),
		str(frame), hub.ribbon_label().get_theme_font_size("font_size"), str(hub.frame().get_meta(&"body_scrolls", false))])


## Banner yuvası (yalnız bu araçta): yarı saydam plaka + etiket — içeriğin yuvaya göre konumu görünsün.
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


func _family_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _settle() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame


func _shot_size(args: PackedStringArray) -> Vector2i:
	if args.size() < 2:
		return SHOT_SIZE
	var parts: PackedStringArray = args[1].split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return SHOT_SIZE
	return Vector2i(int(parts[0]), int(parts[1]))


func _tag() -> String:
	return "%dx%d%s" % [_size.x, _size.y, _mode]


func _capture(name: String) -> void:
	if not _only.is_empty() and not _only.has(name):
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	# Görüntü RGB: karartmanın yarı saydam alfası PNG'ye geçmesin (görüntüleyici beyaz üstünde açık gösterirdi).
	img.convert(Image.FORMAT_RGB8)
	var file: String = "%s_%s.png" % [name, _tag()]
	var err: int = img.save_png(_out_dir.path_join(file))
	var size_ok: bool = img.get_width() == _size.x and img.get_height() == _size.y
	if err != OK or not size_ok:
		_errors += 1
	_shots += 1
	print("SHOT %s %s %dx%d" % ["OK" if err == OK and size_ok else "ERR", file, img.get_width(), img.get_height()])
