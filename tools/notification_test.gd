extends Node
## Günlük ödül hatırlatıcısı testi (owner kararı 2026-10-28 — GAME_DESIGN §5.4.2, DailyReminder). Headless, kısa.
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_notification/` altına yönlendirilir; sonunda bellek + yol geri.
##
##   godot --headless --audio-driver Dummy --path . res://tools/notification_test.tscn
##
## Kontroller:
##   saat        19:00 kuralı: bugün (≥ 2 sa) / yarın (< 2 sa, 19:00 sonrası, sandık alındı); gün / ay / yıl sınırı
##   plan        kapalı anahtar / bitmemiş onboarding → kurulum yok; açık / alınmış sandık → doğru gecikme
##   tek bekleyen  sahte zamanlayıcıyla her refresh önce iptal eder → en fazla bir hatırlatıcı; izin yoksa kurulmaz;
##               metin oyun dilinde, başlık uygulama adı
##   Ayarlar     Bildirimler anahtarı kapalı → bekleyen iptal, yenisi yok; açık → yeniden kurulur; kayda yazılır
##   izin        ilk kazanılan level'dan ÖNCE sorulmaz; sonra tek sefer (kayıtta), ikinci çağrı sormaz;
##               anahtar kapalıyken sorulmaz
##   masaüstü    eklenti singleton'ı yok → zamanlayıcı kurulmaz, refresh / izin no-op, kayda yazmaz

const DIR: String = "user://qa_notification"
const PATH: String = DIR + "/save.json"
const SETTINGS_SCENE: PackedScene = preload("res://scenes/ui/settings_panel.tscn")


## Eklenti API'sinin sahtesi: bekleyen bildirimler id → NotificationData.
class FakeScheduler:
	extends RefCounted
	var pending: Dictionary = {}
	var channels: Array = []
	var cancels: int = 0
	var schedules: int = 0
	var requests: int = 0
	var permission: bool = true

	func create_notification_channel(channel: NotificationChannel) -> Error:
		channels.append(channel.get_raw_data().duplicate())
		return OK

	func schedule(data: NotificationData) -> Error:
		schedules += 1
		pending[data.get_id()] = data
		return OK

	func cancel(id: int) -> Error:
		cancels += 1
		pending.erase(id)
		return OK

	func has_post_notifications_permission() -> bool:
		return permission

	func request_post_notifications_permission() -> Error:
		requests += 1
		return OK


var _fails: int = 0
var _checks: int = 0
var _saved_data: Dictionary = {}
var _saved_path: String = ""
var _locale_before: String = ""


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved_data = SaveManager.data.duplicate(true)
	_saved_path = SaveManager.save_path
	_locale_before = Localization.current()
	DirAccess.make_dir_recursive_absolute(DIR)
	for f: String in [PATH, PATH + ".tmp", PATH + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	SaveManager.save_path = PATH
	SaveManager.load_game()

	_time_rules()
	_plan_rules()
	_one_pending()
	await _settings_toggle()
	_permission()
	_desktop_noop()

	DailyReminder.clock_override = {}
	DailyRewards.clock_override = ""
	SaveManager.data = _saved_data
	SaveManager.save_path = _saved_path
	Localization.apply(_locale_before, false)
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _at(y: int, mo: int, d: int, h: int, mi: int = 0, s: int = 0) -> Dictionary:
	return {"year": y, "month": mo, "day": d, "hour": h, "minute": mi, "second": s}


func _time_rules() -> void:
	print("-- saat: bir sonraki yerel 19:00")
	var cases: Array = [
		[_at(2027, 3, 10, 10), false, 9 * 3600, "10:00, sandık açık → bugün 19:00 (9 sa)"],
		[_at(2027, 3, 10, 0), false, 19 * 3600, "00:00, sandık açık → bugün 19:00 (19 sa)"],
		[_at(2027, 3, 10, 17), false, 2 * 3600, "17:00:00, tam 2 sa → bugün 19:00"],
		[_at(2027, 3, 10, 17, 0, 1), false, 26 * 3600 - 1, "17:00:01, 2 sa'ten az → yarın 19:00"],
		[_at(2027, 3, 10, 20), false, 23 * 3600, "20:00, sandık açık → yarın 19:00 (23 sa)"],
		[_at(2027, 3, 10, 10), true, 33 * 3600, "10:00, sandık alındı → yarın 19:00 (33 sa)"],
		[_at(2027, 3, 10, 18, 59), true, 24 * 3600 + 60, "18:59, sandık alındı → yarın 19:00 (bugün değil)"],
		[_at(2027, 2, 28, 21), false, 22 * 3600, "28 Şubat 21:00 → 1 Mart 19:00 (ay sınırı)"],
		[_at(2026, 12, 31, 23, 59, 59), true, 19 * 3600 + 1, "31 Aralık 23:59:59 → 1 Ocak 19:00 (yıl sınırı)"],
		[_at(2028, 2, 28, 20), true, 23 * 3600, "28 Şubat 2028 20:00, alındı → 29 Şubat 19:00 (artık yıl, 23 sa)"],
	]
	for case: Array in cases:
		var got: int = DailyReminder.delay_seconds(case[0], case[1])
		_c("%s — %d sn" % [case[3], got], got == int(case[2]))


func _setup_ready_player(claimed: bool) -> void:
	DailyRewards.clock_override = "2027-03-10"
	DailyReminder.clock_override = _at(2027, 3, 10, 10)
	SaveManager.data["onboarding_completed"] = true
	SaveManager.data["onboarding_completed_day"] = ""
	SaveManager.data["notifications_enabled"] = true
	SaveManager.data["daily_rewards"] = {"day_key": "2027-03-10", "free_chest_claimed": claimed,
		"ad_chests_claimed": 0, "dough_ad_claimed": false, "popup_seen_day": "", "last_seen_day_key": "2027-03-10"}
	SaveManager.data["daily_challenge"] = DailyChallenge.default_block()


## vc10: bugünün meydan okuması tamamlandı mı (kayıt bloğu).
func _set_challenge_done(day: String) -> void:
	var block: Dictionary = DailyChallenge.default_block()
	block[DailyChallenge.KEY_COMPLETED] = day
	SaveManager.data["daily_challenge"] = block


func _plan_rules() -> void:
	print("-- plan")
	_setup_ready_player(false)
	var p: Dictionary = DailyReminder.plan()
	_c("sandık açık, 10:00 → kur, 9 sa (%s)" % str(p), bool(p["schedule"]) and int(p["delay"]) == 9 * 3600)
	_setup_ready_player(true)
	p = DailyReminder.plan()
	_c("sandık alındı → kur, yarın 19:00 (33 sa) (%s)" % str(p), bool(p["schedule"]) and int(p["delay"]) == 33 * 3600)
	SaveManager.data["onboarding_completed_day"] = "2027-03-10"
	p = DailyReminder.plan()
	_c("tutorial günü, sandık alındı → yarın 19:00 (%s)" % str(p),
		bool(p["schedule"]) and int(p["delay"]) == 33 * 3600)
	_setup_ready_player(false)
	SaveManager.data["onboarding_completed_day"] = "2027-03-10"
	p = DailyReminder.plan()
	_c("vc10: tutorial günü sandık AÇIK → bugün 19:00 (ilk gün kuralı yok) (%s)" % str(p),
		bool(p["schedule"]) and int(p["delay"]) == 9 * 3600)
	# vc10: Meydan Okuma hatırlatıcısı (13:00).
	_setup_ready_player(false)
	var c: Dictionary = DailyReminder.challenge_plan()
	_c("meydan okuma açık, 10:00 → bugün 13:00 (3 sa) (%s)" % str(c), bool(c["schedule"]) and int(c["delay"]) == 3 * 3600)
	_set_challenge_done("2027-03-10")
	c = DailyReminder.challenge_plan()
	_c("meydan okuma bugün bitti → yarın 13:00 (27 sa) (%s)" % str(c), bool(c["schedule"]) and int(c["delay"]) == 27 * 3600)
	_set_challenge_done("2027-03-09")
	c = DailyReminder.challenge_plan()
	_c("dün bitti, bugün açık → bugün 13:00 (%s)" % str(c), bool(c["schedule"]) and int(c["delay"]) == 3 * 3600)
	DailyReminder.clock_override = _at(2027, 3, 10, 11, 30)
	c = DailyReminder.challenge_plan()
	_c("11:30, 13:00'a 2 sa'ten az → yarın 13:00 (25,5 sa) (%s)" % str(c), int(c["delay"]) == 25 * 3600 + 1800)
	DailyReminder.clock_override = _at(2027, 3, 10, 10)
	SaveManager.data["notifications_enabled"] = false
	_c("meydan okuma: Bildirimler kapalı → kurulmaz", not bool(DailyReminder.challenge_plan()["schedule"]))
	SaveManager.data["notifications_enabled"] = true
	SaveManager.data["onboarding_completed"] = false
	_c("meydan okuma: onboarding bitmedi → kurulmaz", not bool(DailyReminder.challenge_plan()["schedule"]))
	_c("geri getirme: onboarding bitmedi → boş", DailyReminder.comeback_plan().is_empty())
	SaveManager.data["onboarding_completed"] = true
	SaveManager.data["onboarding_completed_day"] = ""
	SaveManager.data["notifications_enabled"] = false
	_c("Bildirimler kapalı → kurulmaz", not bool(DailyReminder.plan()["schedule"]))
	SaveManager.data["notifications_enabled"] = true
	SaveManager.data["onboarding_completed"] = false
	_c("onboarding bitmedi → kurulmaz", not bool(DailyReminder.plan()["schedule"]))
	SaveManager.data["onboarding_completed"] = true


func _one_pending() -> void:
	print("-- tek bekleyen (sahte zamanlayıcı)")
	_setup_ready_player(false)
	Localization.apply("tr", false)
	var reminder := DailyReminder.new()
	add_child(reminder)
	var fake := FakeScheduler.new()
	reminder.use_scheduler(fake)
	_c("iki kanal bir kez kuruldu, adları oyun dilinde (%s)" % str(fake.channels), fake.channels.size() == 2
		and String(fake.channels[0].get("channel_id", "")) == DailyReminder.CHANNEL_ID
		and String(fake.channels[0].get("channel_name", "")) == Localization.t("NOTIF_CHANNEL_DAILY")
		and String(fake.channels[1].get("channel_id", "")) == DailyReminder.CHALLENGE_CHANNEL_ID
		and String(fake.channels[1].get("channel_name", "")) == Localization.t("NOTIF_CHANNEL_CHALLENGE"))
	_c("başlatmada ödül + meydan okuma + 2 geri getirme", fake.pending.size() == 4 and reminder.has_pending()
		and reminder.has_challenge_pending() and reminder.comeback_pending() == 2)
	for i in 3:
		reminder.refresh()
	_c("3 refresh sonra yine tür başına TEK bekleyen; her kurulumdan önce iptal (kurulum %d, iptal %d)" % [fake.schedules,
		fake.cancels], fake.pending.size() == 4 and fake.schedules == 16 and fake.cancels == 16)
	var c3: NotificationData = fake.pending.get(1909)
	var c7: NotificationData = fake.pending.get(1910)
	_c("geri getirme: 3. gün 19:00 (81 sa) ve 7. gün 19:00 (177 sa), Türkçe metin, günlük ödül kanalı", c3 != null and c7 != null
		and c3.get_delay() == 81 * 3600 and c7.get_delay() == 177 * 3600
		and c3.get_content() == "Dumpling'lerin seni özledi! Ücretsiz sandığın bekliyor."
		and c7.get_content() == "Yeni haftalık etkinlik başladı. Gel bir rozet kazan!"
		and c3.get_channel_id() == DailyReminder.CHANNEL_ID and c7.get_channel_id() == DailyReminder.CHANNEL_ID)
	var ch: NotificationData = fake.pending.get(DailyReminder.CHALLENGE_NOTIFICATION_ID)
	_c("meydan okuma içeriği: id / kanal / Türkçe metin / başlık / 3 sa gecikme", ch != null
		and ch.get_channel_id() == DailyReminder.CHALLENGE_CHANNEL_ID
		and ch.get_content() == "Bugünün meydan okuması hazır: herkes aynı parçalarla!"
		and ch.get_title() == "Squishy Merge" and ch.get_delay() == 3 * 3600)
	var data: NotificationData = fake.pending.get(DailyReminder.NOTIFICATION_ID)
	_c("içerik: id / kanal / Türkçe metin / başlık uygulama adı / 9 sa gecikme / varsayılan ikon", data != null
		and data.get_channel_id() == DailyReminder.CHANNEL_ID and data.get_content() == "Günlük ödülün hazır!"
		and data.get_title() == "Squishy Merge" and data.get_delay() == 9 * 3600
		and data.get_small_icon_name() == NotificationScheduler.DEFAULT_ICON_NAME)
	Localization.apply("de", false)
	reminder.refresh()
	data = fake.pending.get(DailyReminder.NOTIFICATION_ID)
	_c("dil değişince metin yeni dilde (de)", data != null and data.get_content() == Localization.t("NOTIF_DAILY_READY")
		and data.get_content() != "Günlük ödülün hazır!")
	Localization.apply("en", false)
	_setup_ready_player(true)
	reminder.refresh()
	data = fake.pending.get(DailyReminder.NOTIFICATION_ID)
	_c("sandık alındı → ödül hatırlatıcısı yarın 19:00'a kaydı (33 sa)", fake.pending.size() == 4 and data.get_delay() == 33 * 3600)
	_set_challenge_done("2027-03-10")
	reminder.refresh()
	ch = fake.pending.get(DailyReminder.CHALLENGE_NOTIFICATION_ID)
	_c("meydan okuma bitti → meydan okuma hatırlatıcısı yarın 13:00'e kaydı (27 sa)", ch != null and ch.get_delay() == 27 * 3600)
	fake.permission = false
	reminder.refresh()
	_c("izin yok → bütün bekleyenler iptal, yenisi kurulmadı", fake.pending.is_empty() and not reminder.has_pending()
		and not reminder.has_challenge_pending() and reminder.comeback_pending() == 0)
	reminder.queue_free()


func _settings_toggle() -> void:
	print("-- Ayarlar → Bildirimler anahtarı")
	_setup_ready_player(false)
	var reminder := DailyReminder.new()
	add_child(reminder)
	var fake := FakeScheduler.new()
	reminder.use_scheduler(fake)
	var panel: CanvasLayer = SETTINGS_SCENE.instantiate()
	add_child(panel)
	panel.notifications_toggled.connect(reminder.refresh.unbind(1))   # Main ile aynı bağ
	await get_tree().process_frame
	panel.open_panel()
	await get_tree().process_frame
	var toggle: UiToggle = panel.notifications_toggle()
	var row: Control = toggle.get_parent()
	while row != null and not (row is HBoxContainer):
		row = row.get_parent()
	_c("satır var: başlık oyun dilinde, anahtar kayıttaki değerle açık", row != null and toggle.button_pressed
		and String((row.get_meta(&"title_label") as Label).text) == Localization.t("SET_NOTIFICATIONS"))
	_c("açılışta 4 bekleyen (ödül, meydan okuma, 2 geri getirme)", fake.pending.size() == 4)
	toggle.button_pressed = false
	_c("anahtar KAPALI → kayda yazıldı (dosyada da), bekleyen iptal, yenisi yok", not SaveManager.notifications_enabled()
		and _file_value("notifications_enabled") == false and fake.pending.is_empty())
	reminder.refresh()
	_c("kapalıyken refresh de kurmaz", fake.pending.is_empty())
	toggle.button_pressed = true
	_c("anahtar AÇIK → yeniden 4 bekleyen", SaveManager.notifications_enabled() and fake.pending.size() == 4)
	panel.close_panel()
	panel.queue_free()
	reminder.queue_free()
	await get_tree().process_frame


func _file_value(key: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return (parsed as Dictionary).get(key) if parsed is Dictionary else null


func _permission() -> void:
	print("-- izin: ilk kazanılan level'dan sonra, tek sefer")
	_setup_ready_player(false)
	SaveManager.data["notification_permission_asked"] = false
	SaveManager.data["highest_level_unlocked"] = 1
	var reminder := DailyReminder.new()
	add_child(reminder)
	var fake := FakeScheduler.new()
	fake.permission = false
	reminder.use_scheduler(fake)
	_c("hiç level kazanılmadı → sorulmaz", not DailyReminder.permission_due() and not reminder.maybe_request_permission()
		and fake.requests == 0 and not SaveManager.notification_permission_asked())
	SaveManager.data["notifications_enabled"] = false
	SaveManager.complete_level(1)
	_c("level kazanıldı ama Bildirimler kapalı → sorulmaz", not reminder.maybe_request_permission() and fake.requests == 0
		and not SaveManager.notification_permission_asked())
	SaveManager.data["notifications_enabled"] = true
	_c("ilk kazanılan level'dan sonra → sistem penceresi istendi, 'soruldu' kayıtta (dosyada da)",
		reminder.maybe_request_permission() and fake.requests == 1 and SaveManager.notification_permission_asked()
		and _file_value("notification_permission_asked") == true)
	_c("ikinci fırsat → bir daha sorulmaz", not reminder.maybe_request_permission() and fake.requests == 1)
	SaveManager.load_game()
	_c("yeniden yüklemede de 'soruldu' kalıcı", SaveManager.notification_permission_asked()
		and not DailyReminder.permission_due())
	reminder.queue_free()


func _desktop_noop() -> void:
	print("-- masaüstü: eklenti yok → no-op")
	_setup_ready_player(false)
	SaveManager.data["notification_permission_asked"] = false
	SaveManager.data["highest_level_unlocked"] = 3
	SaveManager.save_game()
	var before: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	var reminder := DailyReminder.new()
	add_child(reminder)
	reminder.refresh()
	_c("singleton yok → NotificationScheduler düğümü kurulmadı", not Engine.has_singleton(DailyReminder.PLUGIN_SINGLETON)
		and reminder.get_child_count() == 0)
	_c("izin isteği no-op, kayda yazılmadı", not reminder.maybe_request_permission()
		and not SaveManager.notification_permission_asked() and FileAccess.get_file_as_bytes(PATH) == before)
	_c("bekleyen yok", not reminder.has_pending())
	reminder.queue_free()
