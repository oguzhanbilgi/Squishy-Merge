extends Node
## Oyuncu tutma değişiklikleri (vc12, owner 2026-12-24; Main + FakeAdBackend; headless).
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_retention/` altına yönlendirilir.
##
##   godot --headless --audio-driver Dummy --path . res://tools/retention_test.tscn [-- shots <klasör> [lang=de]]
##
##   yardım     aynı level'da iki kayıp üst üste → kap genişler, kazanınca biter; hedef / skor aynen; kayıp ekranı söyler
##   hediye     tutorial gününden sonraki ilk ücretsiz sandıkta yeni Squishy kesin, bir kez; pencere ve sonuç satırı
##   bildirim   günlük bildirimin metni yalnız düşeceği gün hediye varsa hediyeyi söyler
##   reklam     ilk gün geçiş reklamı denenmez, ertesi gün denenir
##   level      8–10'un yeni kurulumu

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const ENDLESS: String = "res://resources/levels/endless.tres"
const LEVEL: String = "res://resources/levels/level_05.tres"
const DIR: String = "user://qa_retention"
const PATH: String = DIR + "/save.json"
const TODAY: String = "2027-03-10"
const DAY_1: String = "2027-03-10"
const DAY_2: String = "2027-03-11"
const DAY_3: String = "2027-03-12"
const SECTIONS: int = 5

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
	preload("res://tools/shot_lang.gd").apply_from_args() if OS.get_cmdline_user_args().size() > 2 else Localization.apply("en", false)
	_popup_flag_before = DailyRewards.auto_popup_enabled
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	get_tree().create_timer(180.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 180 s'de bitmedi")
			_teardown()
			get_tree().quit(2))
	get_window().size = Vector2i(720, 1280)
	AgeGate.clock_override = TODAY
	MonetizationManager.time_scale = 0.05
	_main_script.set("quit_suppressed", true)
	await get_tree().process_frame

	_levels()
	await _loss_help()
	await _gift()
	_notification_text()
	await _first_day_ads()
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
	DailyRewards.clock_override = ""
	DailyReminder.clock_override = {}
	for path in [LossHelp.STATE_PATH, DailyRewards.GIFT_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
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


func _start(path: String) -> void:
	_main._start_level(load(path))
	await _frames(3)


func _levels() -> void:
	print("-- level 8–10")
	for row: Array in [[8, 440.0, 7, 6500], [9, 600.0, 8, 0], [10, 520.0, 8, 5000]]:
		var level: LevelData = load("res://resources/levels/level_%02d.tres" % int(row[0]))
		_c("L%d: %d px, tier %d, skor %d" % [row[0], int(row[1]), row[2], row[3]], is_equal_approx(level.container_width, row[1])
			and level.target_tier == int(row[2]) and level.target_score == int(row[3]))
	_sections_done += 1


func _finish(won: bool) -> void:
	_main._on_round_finished(won)
	await _wait(1.3)


func _loss_help() -> void:
	print("-- üst üste kaybedene yardım")
	await _boot(true, 11, 0)
	var base: LevelData = load(LEVEL)
	await _start(LEVEL)
	_c("kayıpsız: level aynen", _main._current_level == base)
	await _finish(false)
	_c("1. kayıp: yardım yok, not yok", LossHelp.losses(5) == 1 and _main._result.encourage_text() != Localization.t("RES_WIDER_JAR"))
	_main._on_retry_pressed()
	await _frames(3)
	_c("2. deneme hâlâ %d px" % int(base.container_width), is_equal_approx(_main._board.level.container_width, base.container_width))
	await _finish(false)
	_c("2. kayıp: ekran daha geniş kabı söylüyor", _main._result.encourage_text() == Localization.t("RES_WIDER_JAR"))
	await _shot("kayip")
	_main._on_retry_pressed()
	await _frames(3)
	var level: LevelData = _main._board.level
	_c("3. deneme: kap +%d px; hedef, skor, yükseklik ve numara aynen" % int(LossHelp.EXTRA_WIDTH),
		is_equal_approx(level.container_width, base.container_width + LossHelp.EXTRA_WIDTH) and level.target_tier == base.target_tier
		and level.target_score == base.target_score and level.level_number == 5
		and is_equal_approx(level.playable_height, base.playable_height))
	_c("asıl level kaynağı değişmedi", is_equal_approx(base.container_width, 480.0))
	await _shot("genis_kap")
	_main._on_pause_restart()
	await _frames(3)
	_c("yeniden başlat: genişlik üst üste eklenmez, yarım round sayılmaz", LossHelp.losses(5) == 2
		and is_equal_approx(_main._board.level.container_width, base.container_width + LossHelp.EXTRA_WIDTH))
	await _finish(false)
	_c("3. kayıp (geniş kapta): söz yinelenmez, yardım sürer", _main._result.encourage_text() != Localization.t("RES_WIDER_JAR")
		and LossHelp.is_due(5))
	await _start("res://resources/levels/level_07.tres")
	_c("başka level etkilenmez", is_equal_approx(_main._board.level.container_width, 420.0))
	await _start("res://resources/levels/level_03.tres")
	LossHelp.note_round(_main._current_level, false)
	LossHelp.note_round(_main._current_level, false)
	_c("tavan %d px" % int(LossHelp.MAX_WIDTH), is_equal_approx(LossHelp.apply(_main._current_level).container_width, LossHelp.MAX_WIDTH))
	await _start(LEVEL)
	await _finish(true)
	_c("kazandı: sayaç sıfır, sonraki oyun asıl kapla", LossHelp.losses(5) == 0 and LossHelp.apply(_main._current_level) == base)
	var endless: LevelData = load(ENDLESS)
	LossHelp.note_round(endless, false)
	LossHelp.note_round(endless, false)
	_c("sonsuz mod dışarıda", LossHelp.apply(endless) == endless)
	_sections_done += 1


func _set_day(first: String, today: String) -> void:
	SaveManager.data["onboarding_completed_day"] = first
	DailyRewards.clock_override = today
	DailyRewards.observe_day()


func _gift() -> void:
	print("-- dönüş hediyesi")
	await _boot(true, 4, 0)
	_c("tutorial günü bilinmeyen eski kayıt: hediye yok", not DailyRewards.gift_due() and not DailyRewards.gift_is_tomorrow())
	_set_day(DAY_1, DAY_1)
	_c("ilk gün: hediye bugün değil, yarın", not DailyRewards.gift_due() and DailyRewards.gift_is_tomorrow())
	await _start("res://resources/levels/level_03.tres")
	await _finish(true)
	_c("ilk gün kazanma sonucu yarını söylüyor", _main._result.encourage_text() == Localization.t("GIFT_TOMORROW"))
	await _shot("sonuc_yarin")
	_main._result.hide_result()
	_main._clear_board()
	_main._show_tab(0)
	_main._open_daily_rewards_window(false)
	await _wait(0.6)
	var popup: Node = _main._daily_rewards
	_c("pencere: ilk gün notu", popup._free_note.visible and popup._free_note.text == Localization.t("GIFT_TOMORROW"))
	await _shot("pencere_yarin")
	popup.close_popup()
	DailyRewards.claim_free_chest()
	_c("ilk gün sandığı hediyeyi tüketmez", not DailyRewards.gift_claimed() and DailyRewards.gift_is_tomorrow())
	_set_day(DAY_1, DAY_2)
	_main._open_daily_rewards_window(false)
	await _wait(0.6)
	_c("pencere: ertesi gün notu", DailyRewards.gift_due() and popup._free_note.text == Localization.t("GIFT_TODAY"))
	await _shot("pencere_bugun")
	popup.close_popup()
	var owned: int = SaveManager.owned_skins().size()
	var reward: DailyChestReward = DailyRewards.claim_free_chest()
	_c("ertesi gün sandığı: yeni Squishy, Hamur aynen", reward != null and reward.has_skin() and reward.dough() == DailyChestLoot.GUARANTEED_DOUGH
		and SaveManager.owned_skins().size() == owned + 1 and DailyRewards.gift_claimed())
	_set_day(DAY_1, DAY_3)
	_c("bir kez: üçüncü gün hediye yok", DailyRewards.free_chest_available() and not DailyRewards.gift_due())
	_set_day(DAY_2, DAY_3)
	_c("ilerleme sıfırlandıysa (yeni ilk gün) hediye yeniden var", DailyRewards.gift_due())
	var rng := RandomNumberGenerator.new()
	var all_ok: bool = true
	var ids: Array = []
	for skin: SkinData in SkinLibrary.all():
		ids.append(String(skin.id))
	for i: int in 400:
		rng.seed = i
		var mine: Array = ids.slice(0, i % ids.size())
		var r: DailyChestReward = DailyChestLoot.roll(rng, mine, true)
		all_ok = all_ok and r.has_skin() and not mine.has(String(r.skin.id)) and r.rarity == int(r.skin.rarity) and r.dough() == 15
	_c("400 tohum, farklı koleksiyonlar: hep yeni parça, rarity doğru", all_ok)
	_c("koleksiyon doluysa bonus Hamur", DailyChestLoot.roll(rng, ids, true).skin_exhausted)
	SaveManager.data["unlocked_skins"] = ids
	_c("koleksiyon doluysa söz verilmez", SaveManager.owned_skins().size() != ids.size() or not DailyRewards.gift_due())
	_sections_done += 1


func _notification_text() -> void:
	print("-- bildirim metni")
	SaveManager.data["unlocked_skins"] = []
	DirAccess.remove_absolute(DailyRewards.GIFT_PATH)
	_set_day(DAY_1, DAY_1)
	DailyReminder.clock_override = {"year": 2027, "month": 3, "day": 10, "hour": 10, "minute": 0, "second": 0}
	_c("ilk gün, bugün düşecek → genel metin", DailyReminder.daily_text(9 * 3600) == "NOTIF_DAILY_READY")
	_c("ilk gün, yarın düşecek → hediye", DailyReminder.daily_text(33 * 3600) == "NOTIF_GIFT_READY")
	_set_day("", DAY_1)
	_c("eski kayıt → genel metin", DailyReminder.daily_text(33 * 3600) == "NOTIF_DAILY_READY")
	DailyReminder.clock_override = {}
	_sections_done += 1


func _first_day_ads() -> void:
	print("-- ilk gün geçiş reklamı yok")
	for row: Array in [[DAY_1, 0], [DAY_2, 1]]:
		await _boot(true, 11, 0)
		_set_day(DAY_1, row[0])
		var tries: Array[int] = [0]
		var watch: Callable = func(event: StringName, _ctx: Dictionary) -> void:
			if String(event).begins_with("interstitial_skipped"):
				tries[0] += 1
		AdEvents.subscribe(watch)
		await _start(LEVEL)
		await _finish(true)
		AdEvents.unsubscribe(watch)
		_c("%s: geçiş reklamı denemesi %d, sonuç açık" % [row[0], row[1]], tries[0] == int(row[1]) and _main._result.visible)
	_sections_done += 1


func _shot(shot_name: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] != "shots":
		return
	await _wait(2.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[1].path_join(shot_name + ".png"))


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
