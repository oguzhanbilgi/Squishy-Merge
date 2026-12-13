class_name DailyReminder
extends Node
## Günlük ödül hatırlatıcısı (owner kararı 2026-10-28 — GAME_DESIGN §5.4.2): "günlük ödülün hazır" yerel bildirimi.
## vc10 (owner kararı 2026-12-13): İKİNCİ bildirim "bugünün meydan okuması hazır" — ayrı kimlik + ayrı kanal, yerel 13:00;
## aynı desen: her tür için en fazla BİR bekleyen, tekrar eden bildirim YOK (oyuncu hiç dönmezse en çok 1 + 1).
## Main sahibi (autoload DEĞİL); Android eklentisi (`NotificationScheduler`, godot-notification-scheduler v5.2) yalnız
## singleton varken kurulur — masaüstü / headless'ta her şey sessiz no-op (kayda da dokunulmaz).
##
## Kurallar (tek yer, `plan()` / `delay_seconds()`):
##   - En fazla BİR bekleyen hatırlatıcı: her kurulum önce aynı id'yi iptal eder (`refresh`).
##   - Main uygulama arka plana giderken ve öne dönerken `refresh` çağırır (iptal + yeniden kurulum).
##   - Saat: bir sonraki yerel 19:00. Bugünün ücretsiz sandığı alındıysa (ya da günlük sistem bugün kilitliyse —
##     tutorial günü) YARIN 19:00; değilse bugün 19:00 en az 2 saat uzaktaysa bugün, yoksa yarın 19:00.
##   - Onboarding bitmediyse, Ayarlar → Bildirimler kapalıysa ya da izin yoksa hiçbir şey kurulmaz.
##   - Metin oyuncunun o anki oyun dilinde (`Localization.t`); başlık uygulama adı.
##   - Kesin alarm / pil optimizasyonu API'leri HİÇ çağrılmaz; iki izin manifest'ten silinir (squishy_release).
## İzin (Android 13+): bir kez, ilk kazanılan level'dan sonra sonuç ekranı kapanınca (`maybe_request_permission`;
## Main pencere / reklam / oyun yokken çağırır). "Soruldu" kayıtta (`notification_permission_asked`).

const PLUGIN_SINGLETON: String = "NotificationSchedulerPlugin"  # i18n-ok: Android singleton adı
const NOTIFICATION_ID: int = 1907
const CHANNEL_ID: String = "daily_rewards"  # i18n-ok: kanal kimliği
const REMIND_HOUR: int = 19
## vc10: Günlük Meydan Okuma hatırlatıcısı.
const CHALLENGE_NOTIFICATION_ID: int = 1908
const CHALLENGE_CHANNEL_ID: String = "daily_challenge"  # i18n-ok: kanal kimliği
const CHALLENGE_HOUR: int = 13
## Bugünün 19:00'ı bundan yakınsa yarına kayar (2 saat).
const MIN_LEAD_SEC: int = 2 * 3600
const DAY_SEC: int = 86400

## Test kancası: boş değilse yerel "şimdi" bu tarih-saat sözlüğü (year, month, day, hour, minute, second).
static var clock_override: Dictionary = {}

## `NotificationScheduler` (Android) ya da test sahtesi; null = no-op.
var _scheduler: Object = null
## Kanal kuruldu, kurulum yapılabilir (eklenti başlatması tamamlandı).
var _ready_to_schedule: bool = false
var _pending: bool = false
var _challenge_pending: bool = false


func _ready() -> void:
	if _scheduler != null or not Engine.has_singleton(PLUGIN_SINGLETON):
		return
	var scheduler: NotificationScheduler = NotificationScheduler.new()
	scheduler.name = "NotificationScheduler"
	add_child(scheduler)
	scheduler.initialization_completed.connect(_on_initialized)
	scheduler.post_notifications_permission_granted.connect(_on_permission_granted.unbind(1))
	_scheduler = scheduler
	scheduler.initialize()


## Testler: sahte zamanlayıcı (create_notification_channel / schedule / cancel / has_post_notifications_permission /
## request_post_notifications_permission). Kanal hemen kurulur.
func use_scheduler(scheduler: Object) -> void:
	_scheduler = scheduler
	_on_initialized()


func _on_initialized() -> void:
	if _scheduler == null:
		return
	# Eklentinin Java tarafı açıklamasız kanalı "invalid channel data object" diye reddeder (A36, 2026-10-30).
	var channel := NotificationChannel.new().set_id(CHANNEL_ID).set_name(Localization.t("NOTIF_CHANNEL_DAILY")) \
		.set_description(Localization.t("NOTIF_CHANNEL_DAILY")).set_importance(NotificationChannel.Importance.DEFAULT)
	_scheduler.create_notification_channel(channel)
	var challenge_channel := NotificationChannel.new().set_id(CHALLENGE_CHANNEL_ID) \
		.set_name(Localization.t("NOTIF_CHANNEL_CHALLENGE")).set_description(Localization.t("NOTIF_CHANNEL_CHALLENGE")) \
		.set_importance(NotificationChannel.Importance.DEFAULT)
	_scheduler.create_notification_channel(challenge_channel)
	_ready_to_schedule = true
	# Soğuk açılış = öne dönüş: bekleyen eski hatırlatıcı yenisiyle değişir.
	refresh()


func _on_permission_granted() -> void:
	refresh()


func has_pending() -> bool:
	return _pending


## vc10: Meydan Okuma hatırlatıcısı bekliyor mu.
func has_challenge_pending() -> bool:
	return _challenge_pending


# --- Kurallar (yalnız okur) -----------------------------------------------------------

static func local_now() -> Dictionary:
	if not clock_override.is_empty():
		return clock_override
	return Time.get_datetime_dict_from_system()


## Yerel `now`'dan hatırlatıcıya kalan saniye. Hesap yerel takvimde (gün sınırı / ay / yıl dahil); yaz saati
## geçişindeki bir saatlik kayma bilinçli kabul.
static func delay_seconds(now: Dictionary, claimed_today: bool, hour: int = REMIND_HOUR) -> int:
	var now_s: int = Time.get_unix_time_from_datetime_dict(now)
	var today_at: int = Time.get_unix_time_from_datetime_dict({"year": now["year"], "month": now["month"],
		"day": now["day"], "hour": hour, "minute": 0, "second": 0})
	var target: int = today_at + DAY_SEC
	if not claimed_today and today_at - now_s >= MIN_LEAD_SEC:
		target = today_at
	return target - now_s


## Kurulacak hatırlatıcı: {"schedule": bool, "delay": int (sn), "reason": String}.
static func plan() -> Dictionary:
	if not SaveManager.notifications_enabled():
		return {"schedule": false, "delay": 0, "reason": "disabled"}
	if not Onboarding.is_completed():
		return {"schedule": false, "delay": 0, "reason": "onboarding"}
	var claimed: bool = not Onboarding.daily_rewards_unlocked() or not DailyRewards.free_chest_available()
	return {"schedule": true, "delay": delay_seconds(local_now(), claimed), "reason": "claimed" if claimed else "open"}


## vc10: Meydan Okuma hatırlatıcısı — aynı kapılar (Ayarlar anahtarı, onboarding). Bugünün meydan okuması bitmişse yarın 13:00;
## değilse bugün 13:00 en az 2 saat uzaktaysa bugün, yoksa yarın. YALNIZ OKUR: gün `DailyRewards.day_key()` (efektif gün,
## saat geri alma korumalı); `DailyChallenge.current_day()` kayda gün gözlemi yazdığı için burada çağrılmaz.
static func challenge_plan() -> Dictionary:
	if not SaveManager.notifications_enabled():
		return {"schedule": false, "delay": 0, "reason": "disabled"}
	if not Onboarding.is_completed():
		return {"schedule": false, "delay": 0, "reason": "onboarding"}
	var completed: String = SaveManager.daily_challenge_completed_day()
	var done: bool = not completed.is_empty() and completed >= DailyRewards.day_key()
	return {"schedule": true, "delay": delay_seconds(local_now(), done, CHALLENGE_HOUR), "reason": "done" if done else "open"}


## İzin sorulabilir mi: henüz sorulmadı, en az bir level kazanıldı, hatırlatıcı açık.
static func permission_due() -> bool:
	return not SaveManager.notification_permission_asked() and SaveManager.highest_level_unlocked() > 1 \
		and SaveManager.notifications_enabled()


# --- İşlemler ---------------------------------------------------------------------------

## Bekleyen hatırlatıcıyı iptal eder ve kurallar izin veriyorsa tek bir yenisini kurar.
func refresh() -> void:
	if _scheduler == null or not _ready_to_schedule:
		return
	_scheduler.cancel(NOTIFICATION_ID)
	_scheduler.cancel(CHALLENGE_NOTIFICATION_ID)
	_pending = false
	_challenge_pending = false
	if not _scheduler.has_post_notifications_permission():
		return
	var title: String = String(ProjectSettings.get_setting("application/config/name", ""))
	var p: Dictionary = plan()
	if bool(p["schedule"]):
		var data := NotificationData.new().set_id(NOTIFICATION_ID).set_channel_id(CHANNEL_ID).set_title(title) \
			.set_content(Localization.t("NOTIF_DAILY_READY")).set_small_icon_name(NotificationScheduler.DEFAULT_ICON_NAME) \
			.set_delay(int(p["delay"]))
		_pending = _scheduler.schedule(data) == OK
	var c: Dictionary = challenge_plan()
	if bool(c["schedule"]):
		var challenge := NotificationData.new().set_id(CHALLENGE_NOTIFICATION_ID).set_channel_id(CHALLENGE_CHANNEL_ID) \
			.set_title(title).set_content(Localization.t("NOTIF_CHALLENGE_READY")) \
			.set_small_icon_name(NotificationScheduler.DEFAULT_ICON_NAME).set_delay(int(c["delay"]))
		_challenge_pending = _scheduler.schedule(challenge) == OK


## Bildirim izni (tek sefer). Main yalnız sonuç ekranı kapanıp kabuğa dönüldüğünde ve üstte pencere / reklam yokken
## çağırır. Sistem penceresi açıldıysa true. Zamanlayıcı yoksa (masaüstü) hiçbir şey yazılmaz.
func maybe_request_permission() -> bool:
	if _scheduler == null or not _ready_to_schedule or not permission_due():
		return false
	SaveManager.mark_notification_permission_asked()
	if _scheduler.has_post_notifications_permission():
		return false
	_scheduler.request_post_notifications_permission()
	return true
