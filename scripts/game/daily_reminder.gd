class_name DailyReminder
extends Node
## Günlük ödül hatırlatıcısı (owner kararı 2026-10-28 — GAME_DESIGN §5.4.2): "günlük ödülün hazır" yerel bildirimi.
## vc10 (owner kararı 2026-12-13): İKİNCİ bildirim "bugünün meydan okuması hazır" — ayrı kimlik + ayrı kanal, yerel 13:00;
## aynı desen: her tür için en fazla BİR bekleyen, tekrar eden bildirim YOK (oyuncu hiç dönmezse en çok 1 + 1).
## vc11 (2026-12-20): GERİ GETİRME — son oturumdan 3 ve 7 gün sonra, yerel 19:00, birer kez (`COMEBACKS`); oyun her
## açıldığında / arka plana geçtiğinde ileri kayar, yani yalnız gerçekten dönmeyen oyuncuya gider (toplam en çok 4).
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
## İzin (Android 13+): bir kez, ilk kesintisiz level'lar bittikten sonra (`Onboarding.first_levels_done`, vc12) — sonuç
## kapanıp kabuğa dönülünce ya da kazanılan sonuçta SONRAKİ BÖLÜM'e basılınca (`maybe_request_permission`; Main pencere /
## reklam / oyun yokken çağırır). Cevap gelince `permission_resolved`. "Soruldu" kayıtta (`notification_permission_asked`).

## Sistem izin penceresi cevaplandı (izin ya da ret).
signal permission_resolved

const PLUGIN_SINGLETON: String = "NotificationSchedulerPlugin"  # i18n-ok: Android singleton adı
const NOTIFICATION_ID: int = 1907
const CHANNEL_ID: String = "daily_rewards"  # i18n-ok: kanal kimliği
const REMIND_HOUR: int = 19
## vc10: Günlük Meydan Okuma hatırlatıcısı.
const CHALLENGE_NOTIFICATION_ID: int = 1908
const CHALLENGE_CHANNEL_ID: String = "daily_challenge"  # i18n-ok: kanal kimliği
const CHALLENGE_HOUR: int = 13
## vc11: geri getirme bildirimleri (günlük ödül kanalı). Metinler doğru kalmalı: 3 gün sonra ücretsiz sandık kesin açık;
## 7 gün sonra kesin yeni bir etkinlik haftası başlamıştır.
const COMEBACKS: Array[Dictionary] = [
	{"id": 1909, "days": 3, "text": "NOTIF_COMEBACK_CHEST"},
	{"id": 1910, "days": 7, "text": "NOTIF_COMEBACK_EVENT"},
]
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
var _comeback_pending: int = 0


func _ready() -> void:
	if _scheduler != null or not Engine.has_singleton(PLUGIN_SINGLETON):
		return
	var scheduler: NotificationScheduler = NotificationScheduler.new()
	scheduler.name = "NotificationScheduler"
	add_child(scheduler)
	scheduler.initialization_completed.connect(_on_initialized)
	scheduler.post_notifications_permission_granted.connect(_on_permission_granted.unbind(1))
	scheduler.post_notifications_permission_denied.connect(_on_permission_denied.unbind(1))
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
	permission_resolved.emit()


func _on_permission_denied() -> void:
	permission_resolved.emit()


func has_pending() -> bool:
	return _pending


## vc10: Meydan Okuma hatırlatıcısı bekliyor mu.
func has_challenge_pending() -> bool:
	return _challenge_pending


## vc11: bekleyen geri getirme bildirimi sayısı.
func comeback_pending() -> int:
	return _comeback_pending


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


## vc12: günlük bildirimin metni — bildirimin düşeceği günde dönüş hediyesi varsa onu söyler, yoksa genel metin.
static func daily_text(delay: int) -> String:
	var fires: int = Time.get_unix_time_from_datetime_dict(local_now()) + delay
	return "NOTIF_GIFT_READY" if DailyRewards.gift_due_on(Time.get_date_string_from_unix_time(fires)) else "NOTIF_DAILY_READY"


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


## vc11: geri getirme planı — aynı kapılar (Ayarlar anahtarı, onboarding): [{id, text, delay (sn)}] ya da boş.
static func comeback_plan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not SaveManager.notifications_enabled() or not Onboarding.is_completed():
		return out
	var tomorrow: int = delay_seconds(local_now(), true)   # yarın 19:00
	for entry: Dictionary in COMEBACKS:
		out.append({"id": entry["id"], "text": entry["text"], "delay": tomorrow + (int(entry["days"]) - 1) * DAY_SEC})
	return out


## İzin sorulabilir mi: henüz sorulmadı, ilk kesintisiz level'lar bitti (vc12), hatırlatıcı açık.
static func permission_due() -> bool:
	return not SaveManager.notification_permission_asked() and Onboarding.first_levels_done() \
		and SaveManager.notifications_enabled()


# --- İşlemler ---------------------------------------------------------------------------

## Bekleyen hatırlatıcıyı iptal eder ve kurallar izin veriyorsa tek bir yenisini kurar.
func refresh() -> void:
	if _scheduler == null or not _ready_to_schedule:
		return
	_scheduler.cancel(NOTIFICATION_ID)
	_scheduler.cancel(CHALLENGE_NOTIFICATION_ID)
	for entry: Dictionary in COMEBACKS:
		_scheduler.cancel(int(entry["id"]))
	_pending = false
	_challenge_pending = false
	_comeback_pending = 0
	if not _scheduler.has_post_notifications_permission():
		return
	var title: String = String(ProjectSettings.get_setting("application/config/name", ""))
	var p: Dictionary = plan()
	if bool(p["schedule"]):
		var data := NotificationData.new().set_id(NOTIFICATION_ID).set_channel_id(CHANNEL_ID).set_title(title) \
			.set_content(Localization.t(daily_text(int(p["delay"])))).set_small_icon_name(NotificationScheduler.DEFAULT_ICON_NAME) \
			.set_delay(int(p["delay"]))
		_pending = _scheduler.schedule(data) == OK
	var c: Dictionary = challenge_plan()
	if bool(c["schedule"]):
		var challenge := NotificationData.new().set_id(CHALLENGE_NOTIFICATION_ID).set_channel_id(CHALLENGE_CHANNEL_ID) \
			.set_title(title).set_content(Localization.t("NOTIF_CHALLENGE_READY")) \
			.set_small_icon_name(NotificationScheduler.DEFAULT_ICON_NAME).set_delay(int(c["delay"]))
		_challenge_pending = _scheduler.schedule(challenge) == OK
	for entry: Dictionary in comeback_plan():
		var comeback := NotificationData.new().set_id(int(entry["id"])).set_channel_id(CHANNEL_ID).set_title(title) \
			.set_content(Localization.t(String(entry["text"]))).set_small_icon_name(NotificationScheduler.DEFAULT_ICON_NAME) \
			.set_delay(int(entry["delay"]))
		if _scheduler.schedule(comeback) == OK:
			_comeback_pending += 1


## Bildirim izni (tek sefer). Main yalnız kabukta ya da SONRAKİ BÖLÜM'e basılan sonuçta, üstte pencere / reklam yokken
## çağırır. Sistem penceresi açıldıysa true. Zamanlayıcı yoksa (masaüstü) hiçbir şey yazılmaz.
func maybe_request_permission() -> bool:
	if _scheduler == null or not _ready_to_schedule or not permission_due():
		return false
	SaveManager.mark_notification_permission_asked()
	if _scheduler.has_post_notifications_permission():
		return false
	_scheduler.request_post_notifications_permission()
	return true
