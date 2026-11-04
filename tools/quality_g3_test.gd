extends Node
## Kalite sprinti Grup 3 — A36'da bulunan iki hatanın koruması (Main + FakeAdBackend; headless).
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_quality_g3/` altına yönlendirilir.
##
##   godot --headless --audio-driver Dummy --path . res://tools/quality_g3_test.tscn
##
##   rekor   sonsuz modda geçilen rekor terk / yeniden başlat / arka planda kayda iner; rekor geçilmediyse yazılmaz;
##           sabit level'da hiçbir şey yazılmaz; round sonu sonucu yine "yeni rekor" der; XP round sonuna kalır
##           (terk edilen round sayılmaz)
##   yaş     zorunlu ilk yaş cevabı, panelin örttüğü harita kilit açma anını oynatır

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENDLESS: String = "res://resources/levels/endless.tres"
const LEVEL: String = "res://resources/levels/level_05.tres"
const DIR: String = "user://qa_quality_g3"
const PATH: String = DIR + "/save.json"
const TODAY: String = "2026-11-04"
const SECTIONS: int = 2

var _main: Node2D
var _popup_flag_before: bool = true
var _saved_data: Dictionary = {}
var _owner_state: Dictionary = {}
var _fails: int = 0
var _checks: int = 0
var _sections_done: int = 0
var _finished: bool = false
var _main_script: GDScript = load("res://scripts/main.gd")


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	Localization.apply("en", false)
	_popup_flag_before = DailyRewards.auto_popup_enabled
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 120 s'de bitmedi")
			_teardown()
			get_tree().quit(2))
	get_window().size = Vector2i(720, 1280)
	AgeGate.clock_override = TODAY
	MonetizationManager.time_scale = 0.05
	_main_script.set("quit_suppressed", true)
	await get_tree().process_frame

	await _record_safety()
	await _age_replay()
	_c("%d/%d bölüm sonuna kadar koştu (betik hatası yok)" % [_sections_done, SECTIONS], _sections_done == SECTIONS)

	await _free_main()
	_teardown()
	_c("sahibin gerçek kaydı DEĞİŞMEDİ", _owner_snapshot() == _owner_state)
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		_teardown()


func _teardown() -> void:
	DailyRewards.auto_popup_enabled = _popup_flag_before
	AgeGate.clock_override = ""
	MonetizationManager.time_scale = 1.0
	_main_script.set("quit_suppressed", false)
	_main_script.set("ads_backend_override", null)
	UiKit.set_banner_slot(0.0)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _boot(age_known: bool, highest: int, record: int) -> void:
	await _free_main()
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	d["onboarding_completed"] = true
	d["powerup_starter_granted"] = true
	d["last_login_date"] = Time.get_date_string_from_system()
	d["highest_level_unlocked"] = highest
	d["endless_high_score"] = record
	if age_known:
		d["age_ad_band"] = "ADULT"
	else:
		d.erase("age_ad_band")
		d.erase("next_age_transition_date")
	SaveManager.data = d
	SaveManager.save_game()
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	_main_script.set("ads_backend_override", fake)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_main_script.set("ads_backend_override", null)
	await _frames(3)
	await _wait(0.45)


func _free_main() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
		_main = null
		await _frames(3)
	UiKit.set_banner_slot(0.0)


func _disk() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


func _disk_record() -> int:
	return int(_disk().get("endless_high_score", -1))


func _start(path: String) -> void:
	_main._start_level(load(path))
	await _frames(3)


func _record_safety() -> void:
	print("-- rekor: terk / yeniden başlat / arka plan")
	await _boot(true, 11, 300)
	var xp_before: int = int(_disk().get("player_xp", 0))
	await _start(ENDLESS)
	GameState.add_score(500)
	_main.abandon_run()
	await _frames(3)
	_c("terk: 500 kayıtta (önce 300), harita açık, board yok", _disk_record() == 500 and _main._active_tab == 1
		and (_main._board == null or not is_instance_valid(_main._board)))
	_c("terk: XP round sonuna kalır (terk edilen round sayılmaz)", int(_disk().get("player_xp", 0)) == xp_before)

	await _start(ENDLESS)
	_c("yeni round bayrağı temiz", not _main._endless_record_kept)
	GameState.add_score(400)
	_main.abandon_run()
	await _frames(3)
	_c("rekor geçilmedi (400 < 500): kayıt aynen", _disk_record() == 500 and not _main._endless_record_kept)

	await _start(ENDLESS)
	GameState.add_score(800)
	_main._notification(NOTIFICATION_APPLICATION_PAUSED)
	_c("arka plan: 800 HEMEN diskte (süreç ölse de kalır); round sürüyor", _disk_record() == 800
		and _main._board != null and is_instance_valid(_main._board) and _main._endless_record_kept)
	_main._on_round_finished(false)
	await _wait(1.2)
	_c("round sonu: sonuç açık, kayıt 800, yeni rekor bayrağı korunur", _main._endless_record_kept
		and _disk_record() == 800 and _main._result.visible)
	GameState.score = 900
	_main._notification(NOTIFICATION_APPLICATION_PAUSED)
	_c("round kesinleştikten sonra arka plan rekor yazmaz", _disk_record() == 800)

	_main._result.hide_result()
	_main._clear_board()
	await _start(ENDLESS)
	GameState.add_score(1000)
	_main._on_pause_restart()
	await _frames(3)
	_c("yeniden başlat: 1000 kayıtta, yeni round bayrağı temiz", _disk_record() == 1000 and not _main._endless_record_kept)

	_main.abandon_run()
	await _frames(3)
	await _start(LEVEL)
	GameState.add_score(5000)
	_main._notification(NOTIFICATION_APPLICATION_PAUSED)
	_main.abandon_run()
	await _frames(3)
	_c("sabit level skoru sonsuz rekoruna yazılmaz", _disk_record() == 1000)
	_sections_done += 1


func _age_replay() -> void:
	print("-- yaş: zorunlu ilk cevap kilit açma anını oynatır")
	await _boot(false, 4, 0)
	var panel: CanvasLayer = _main.age_panel()
	panel.close_panel()
	await _frames(2)
	var map: CanvasLayer = _main._screens[1]
	SaveManager.data["highest_level_unlocked"] = 5
	_main._show_tab(1)
	await _frames(2)
	_c("kurulum: harita + yaş paneli açık (kilit açma panelin arkasında)", panel.visible and map.visible)
	await _wait(1.0)
	_c("  … panel arkasındaki animasyon bitti", not map.is_unlock_playing())
	_main._on_age_resolved(AgeGate.Band.ADULT, "")
	await _frames(2)
	_c("zorunlu cevap: panel kapandı, level 5 açılışı OYNUYOR", not panel.visible and map.is_unlock_playing())
	await _wait(1.0)
	_c("  … bitti; tek sefer (bayrak temiz)", not map.is_unlock_playing() and not _main._replay_unlock_after_age)
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	_c("kaynak: sistem izni kilit açma anını bekler", src.contains("if _screens[1].is_unlock_playing():")
		and src.contains("UNLOCK_THEN_PROMPT_SEC"))
	_sections_done += 1


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for path in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
