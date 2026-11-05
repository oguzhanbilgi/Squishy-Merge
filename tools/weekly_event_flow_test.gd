extends Node
## Haftalık Etkinlik gerçek Main içinde: Ana Sayfa girişi, pencere kapıları, rozet, Profil, hafta değişimi, saat geri, bozuk dosya,
## ekonomiye dokunmama. SAHİBİN KAYDINA DOKUNMAZ: kayıt ve etkinlik dosyası `user://qa_weekly_flow/` altına yönlendirilir.
##   godot --headless --audio-driver Dummy --path . res://tools/weekly_event_flow_test.tscn

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DIR: String = "user://qa_weekly_flow"
const PATH: String = DIR + "/save.json"
const EVENT_PATH: String = DIR + "/weekly_event.cfg"
const THURSDAY: String = "2026-11-05"
const NEXT_MONDAY: String = "2026-11-09"
## Etkinliğin dokunmaması gereken ekonomi / ilerleme alanları.
const GUARDED: Array[String] = ["dough", "powerups", "level_stars", "owned_skins", "purchases", "dough_jar",
	"player_xp", "merges_since_bonus_chest", "highest_level_unlocked"]

var _main: Node2D
var _popup_flag_before: bool = true
var _saved_data: Dictionary = {}
var _fails: int = 0
var _checks: int = 0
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
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	WeeklyEvent.state_path = EVENT_PATH
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 120 s'de bitmedi")
			_teardown()
			get_tree().quit(2))
	get_window().size = Vector2i(720, 1280)
	AgeGate.clock_override = THURSDAY
	DailyRewards.clock_override = THURSDAY
	MonetizationManager.time_scale = 0.05
	_main_script.set("quit_suppressed", true)
	await get_tree().process_frame
	await _entry()
	await _gates()
	await _badges()
	await _week_change()
	await _clock_back()
	await _corrupt_file()
	await _not_onboarded()
	await _free_main()
	_teardown()
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		_teardown()


func _teardown() -> void:
	DailyRewards.auto_popup_enabled = _popup_flag_before
	DailyRewards.clock_override = ""
	AgeGate.clock_override = ""
	MonetizationManager.time_scale = 1.0
	WeeklyEvent.state_path = WeeklyEvent.STATE_PATH
	_main_script.set("quit_suppressed", false)
	_main_script.set("ads_backend_override", null)
	UiKit.set_banner_slot(0.0)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX, EVENT_PATH,
			EVENT_PATH + WeeklyEvent.BACKUP_SUFFIX, EVENT_PATH + WeeklyEvent.TEMP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _fresh_data(onboarded: bool = true) -> Dictionary:
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	d["onboarding_completed"] = onboarded
	d["powerup_starter_granted"] = true
	d["last_login_date"] = THURSDAY
	d["highest_level_unlocked"] = 6
	d["age_ad_band"] = "ADULT"
	d["dough"] = 500
	return d


func _boot(data: Variant = null) -> void:
	await _free_main()
	if data != null:
		SaveManager.data = data
		SaveManager.save_game()
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	_main_script.set("ads_backend_override", fake)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	for i in 6:
		await get_tree().process_frame


func _free_main() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	_main = null


func _home() -> CanvasLayer:
	return (_main.get("_screens") as Array)[0]


func _overlay() -> WeeklyEventOverlay:
	return _main.get("_weekly")


func _guarded() -> Dictionary:
	var out: Dictionary = {}
	for key: String in GUARDED:
		out[key] = SaveManager.data.get(key)
	return out


func _settle() -> void:
	_main.call("_settle_weekly_event")


func _entry() -> void:
	print("-- Ana Sayfa girişi")
	await _boot(_fresh_data())
	var button: HomeFeatureButton = _home().weekly_event_button()
	_c("madalyon görünür, 0/400", button.is_visible_in_tree() and button.badge_text() == "0/400")
	_c("etiket EVENT", button.label_text() == "EVENT")
	_c("dokunma hedefi SANDIK'la aynı boy: %s %s" % [button.size, _home().chest_button().size], button.size.is_equal_approx(_home().chest_button().size))
	_c("hafta dosyaya yazıldı", WeeklyEvent.load_block()[WeeklyEvent.KEY_WEEK] == "2026-11-02")
	var chest_rect := Rect2(_home().get("_chest_home"), HomeFeatureButton.SIZE)
	_c("SANDIK madalyonuna binmiyor", not chest_rect.intersects(Rect2(button.position, HomeFeatureButton.SIZE)))
	_c("PLAY üstünde kalıyor", button.position.y + HomeFeatureButton.SIZE.y < (_home().get("_level") as Control).position.y)
	var before: Dictionary = SaveManager.data.duplicate(true)
	_main.open_weekly_event()
	await get_tree().process_frame
	_c("pencere açıldı, kabuk gizli", _overlay() != null and _overlay().visible and not _main.global_nav().visible)
	var again: WeeklyEventOverlay = _overlay()
	_main.open_weekly_event()
	_c("çift açılış aynı pencere", _overlay() == again)
	_c("açmak oyun kaydını değiştirmedi", SaveManager.data == before)
	_c("Geri kapatır", _overlay().handle_back() and not again.visible)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("kapanınca serbest", _overlay() == null and not is_instance_valid(again))
	_c("kabuk geri geldi", _main.global_nav().visible)


func _gates() -> void:
	print("-- kapılar")
	_main.open_missions()
	await get_tree().process_frame
	_main.open_weekly_event()
	_c("GÖREVLER açıkken açılmaz", _overlay() == null)
	(_main.get("_missions") as MissionsOverlay).close_missions(false)
	_main.call("_show_tab", 1)
	_main.open_weekly_event()
	_c("Ana Sayfa önde değilken açılmaz", _overlay() == null)
	_main.call("_show_tab", 0)
	await get_tree().process_frame
	_main.open_weekly_event()
	await get_tree().process_frame
	_c("Ana Sayfa'da açılır", _overlay() != null and _overlay().visible)
	_main.open_missions()
	_c("etkinlik açıkken GÖREVLER açılmaz", not (_main.get("_missions") as MissionsOverlay).visible)
	_main.call("_show_tab", 1)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("sekme değişince kapanır", _overlay() == null)
	_main.call("_show_tab", 0)
	await get_tree().process_frame


func _badges() -> void:
	print("-- rozet, çift ödül, ekonomi")
	var economy: Dictionary = _guarded()
	SaveManager.record_mission_round(120, true, false)
	var after_round: Dictionary = SaveManager.data.duplicate(true)
	_settle()
	_c("uzlaştırma oyun kaydına yazmaz", SaveManager.data == after_round)
	_c("uzlaştırma ekonomiye dokunmaz", _guarded() == economy)
	_c("150 puan: Bronz + görülmemiş", _home().weekly_event_button().badge_text() == "150/400"
		and _home().weekly_event_button().attention().visible)
	for i in 5:
		_settle()
	_c("tekrar uzlaştırma: toplam 1", int(WeeklyEvent.load_block()[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var dough: int = SaveManager.dough()
	_c("meydan okuma: ilk başarı (mevcut +20)", SaveManager.complete_daily_challenge(THURSDAY) and SaveManager.dough() == dough + DailyChallenge.REWARD_DOUGH)
	_settle()
	_c("meydan okuma +20 puan", _home().weekly_event_button().badge_text() == "170/400")
	_c("ikinci başarı ödül vermez", not SaveManager.complete_daily_challenge(THURSDAY))
	_settle()
	_c("aynı gün puan iki kez işlenmez", _home().weekly_event_button().badge_text() == "170/400")
	_main.open_weekly_event()
	await get_tree().process_frame
	_c("pencerede Bronz kazanıldı", (_overlay().view()["milestones"] as Array)[0]["earned"])
	_c("açınca görüldü", (WeeklyEvent.load_block()[WeeklyEvent.KEY_UNSEEN] as Array).is_empty())
	_c("dikkat rozeti söndü", not _home().weekly_event_button().attention().visible)
	_overlay().close_event(false)
	await get_tree().process_frame
	var dough_now: int = SaveManager.dough()
	_main.call("_show_tab", 4)
	await get_tree().process_frame
	var row: HBoxContainer = (_main.get("_screens") as Array)[4].weekly_badges_row()
	_c("Profil: 3 rozet", row.get_child_count() == 3)
	_c("Profil: Bronz x1, diğerleri kilitli", bool(row.get_child(0).get_meta(&"earned")) and (row.get_child(0).get_node("Caption") as Label).text == "x1"
		and not bool(row.get_child(1).get_meta(&"earned")) and not bool(row.get_child(2).get_meta(&"earned")))
	_c("Profil Hamur'a dokunmaz", SaveManager.dough() == dough_now)
	_main.call("_show_tab", 0)
	await get_tree().process_frame


func _week_change() -> void:
	print("-- hafta değişimi (uygulama kapalıyken)")
	var saved: Dictionary = SaveManager.data.duplicate(true)
	await _free_main()
	DailyRewards.clock_override = NEXT_MONDAY
	await _boot()
	_c("kayıt korundu", SaveManager.data.get("highest_level_unlocked") == saved.get("highest_level_unlocked"))
	var block: Dictionary = WeeklyEvent.load_block()
	_c("yeni hafta", block[WeeklyEvent.KEY_WEEK] == NEXT_MONDAY and (block[WeeklyEvent.KEY_EARNED] as Array).is_empty())
	_c("rozet kalıcı", int(block[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	_c("sayaç sıfır", _home().weekly_event_button().badge_text() == "0/400")
	_c("görev dönemi de yeni hafta (aynı takvim)", String(Missions.current()[Missions.KEY_WEEK]) == NEXT_MONDAY)
	SaveManager.record_mission_round(120, true, false)
	_settle()
	_c("bu hafta yeniden kazanılabilir (toplam 2)", int(WeeklyEvent.load_block()[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 2)
	_main.call("_show_tab", 4)
	await get_tree().process_frame
	_c("Profil x2", ((_main.get("_screens") as Array)[4].weekly_badges_row().get_child(0).get_node("Caption") as Label).text == "x2")
	_main.call("_show_tab", 0)
	await get_tree().process_frame


func _clock_back() -> void:
	print("-- saat geri")
	await _free_main()
	var before: Dictionary = WeeklyEvent.load_block()
	DailyRewards.clock_override = THURSDAY
	await _boot()
	_c("geçen haftaya dönmez", WeeklyEvent.load_block()[WeeklyEvent.KEY_WEEK] == NEXT_MONDAY)
	_c("toplam değişmez", WeeklyEvent.load_block()[WeeklyEvent.KEY_TOTALS] == before[WeeklyEvent.KEY_TOTALS])
	_c("puan korunur", _home().weekly_event_button().badge_text() == "150/400")
	DailyRewards.clock_override = NEXT_MONDAY


func _corrupt_file() -> void:
	print("-- bozuk dosya")
	await _free_main()
	WeeklyEvent.save_block(WeeklyEvent.load_block())
	var totals: Dictionary = WeeklyEvent.load_block()[WeeklyEvent.KEY_TOTALS]
	var file := FileAccess.open(EVENT_PATH, FileAccess.WRITE)
	file.store_string("[weekly\nbozuk===")
	file.close()
	var game_before: int = SaveManager.dough()
	await _boot()
	_c("oyun açıldı, rozetler yedekten", WeeklyEvent.load_block()[WeeklyEvent.KEY_TOTALS] == totals)
	_c("oyun kaydı etkilenmedi", SaveManager.dough() == game_before)


func _not_onboarded() -> void:
	print("-- onboarding bitmeden")
	await _boot(_fresh_data(false))
	_c("madalyon gizli", not _home().weekly_event_button().visible)
	_main.open_weekly_event()
	_c("açılmaz", _overlay() == null)
