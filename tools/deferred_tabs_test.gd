extends Node
## Soğuk açılış: Koleksiyon + Profil ilk açılışlarına ertelenir (dışa aktarılmış oyunun yolu; masaüstünde bu test açar).
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_deferred_tabs/` altına yönlendirilir.
##   godot --headless --audio-driver Dummy --path . res://tools/deferred_tabs_test.tscn

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DIR: String = "user://qa_deferred_tabs"
const PATH: String = DIR + "/save.json"
const TODAY: String = "2026-11-05"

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
	get_tree().create_timer(100.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 100 s'de bitmedi")
			_teardown()
			get_tree().quit(2))
	get_window().size = Vector2i(720, 1280)
	AgeGate.clock_override = TODAY
	MonetizationManager.time_scale = 0.05
	_main_script.set("quit_suppressed", true)
	_main_script.set("defer_hub_screens", true)
	await get_tree().process_frame
	await _cold()
	await _open_collection()
	await _open_profile()
	await _profile_to_detail()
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
	AgeGate.clock_override = ""
	MonetizationManager.time_scale = 1.0
	_main_script.set("quit_suppressed", false)
	_main_script.set("ads_backend_override", null)
	_main_script.set("defer_hub_screens", false)
	UiKit.set_banner_slot(0.0)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _boot() -> void:
	await _free_main()
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	d["onboarding_completed"] = true
	d["powerup_starter_granted"] = true
	d["last_login_date"] = Time.get_date_string_from_system()
	d["highest_level_unlocked"] = 6
	d["age_ad_band"] = "ADULT"
	SaveManager.data = d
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


func _screen(tab: int) -> CanvasLayer:
	return (_main.get("_screens") as Array)[tab]


func _cold() -> void:
	print("-- açılış: ertelenen ekranlar kurulmadı")
	await _boot()
	_c("Koleksiyon boş katman", _screen(2).get_script() == null)
	_c("Profil boş katman", _screen(4).get_script() == null)
	_c("Mağaza açılışta kurulu (faturalama)", _screen(3).get_script() != null)
	_c("Ana Sayfa önde, kabuk görünür", _screen(0).visible and _main.global_nav().visible)
	_c("beş ekran dizisi aynı", (_main.get("_screens") as Array).size() == 5)
	_c("pencere kapıları ertelenmiş ekranda takılmıyor", not _main.call("_profile_overlay_open") and not _main.call("_collection_detail_open"))
	_main.call("_maybe_auto_open_daily_rewards")
	_main.call("_hide_shell")
	_main.call("_show_tab", 0)
	_c("gizle / göster boş katmanı kurmaz", _screen(2).get_script() == null and _screen(4).get_script() == null)
	_c("Ana Sayfa'ya dönüş sağlam", _screen(0).visible)


func _open_collection() -> void:
	print("-- Koleksiyon ilk açılış")
	SaveManager.skin_granted.emit(&"qa_pending_skin")
	_c("kurulmadan kazanılan parça Main'de bekliyor", StringName(_main.get("_granted_before_album")) == &"qa_pending_skin")
	_main.call("_on_nav_destination", 2)
	var album: CanvasLayer = _screen(2)
	_c("kuruldu ve önde", album.get_script() != null and album.visible and album.has_method("is_detail_open"))
	_c("kabuk görünür, seçili sekme doğru", _main.global_nav().visible and int(_main.get("_active_tab")) == 2)
	_c("ağaçta tek Koleksiyon", _count_scripted("res://scripts/ui/collection_screen.gd") == 1)
	_c("bekleyen parça albüme aktarıldı", StringName(_main.get("_granted_before_album")) == &"")
	_c("erteleme bağlantısı koptu", not SaveManager.skin_granted.is_connected(Callable(_main, "_on_skin_granted_before_album")))
	await get_tree().process_frame
	await get_tree().process_frame
	_c("yerleşim oturdu", (album.get("_root") as Control).size.x > 100.0 if album.get("_root") != null else true)
	_main.call("_on_nav_destination", 0)
	await get_tree().process_frame
	_c("Ana Sayfa'ya döndü, albüm gizli", _screen(0).visible and not album.visible)
	_main.call("_show_tab", 2)
	_c("ikinci açılış aynı ekran (yeniden kurulmaz)", _screen(2) == album and album.visible)
	_main.call("_show_tab", 0)


func _open_profile() -> void:
	print("-- Profil ilk açılış")
	_c("Profil hâlâ boş katman", _screen(4).get_script() == null)
	_main.call("_on_nav_destination", 4)
	var profile: CanvasLayer = _screen(4)
	_c("kuruldu ve önde", profile.get_script() != null and profile.visible)
	_c("kabuk görünür", _main.global_nav().visible)
	_c("sıra korunuyor (Mağaza sonrası)", profile.get_index() > _screen(3).get_index())
	await get_tree().process_frame
	_c("pencere kapısı gerçek ekranı okur", not _main.call("_profile_overlay_open"))
	_main.call("_show_tab", 0)
	await get_tree().process_frame


func _profile_to_detail() -> void:
	print("-- Profil vitrini → henüz kurulmamış Koleksiyon")
	await _boot()
	_main.call("_on_nav_destination", 4)
	_c("Koleksiyon kurulmamış", _screen(2).get_script() == null)
	_main.call("_on_collectible_requested", &"yok")
	_c("vitrin yolu Koleksiyon'u kurdu, betik hatası yok", _screen(2).get_script() != null and _screen(2).visible)
	_c("yeniden kurulum yok", _count_scripted("res://scripts/ui/profile_screen.gd") == 1)


func _count_scripted(path: String) -> int:
	var count: int = 0
	for child in _main.get_children():
		var script: Script = child.get_script() as Script
		if script != null and script.resource_path == path:
			count += 1
	return count
