class_name Analytics
extends Node
## Firebase Analytics — oyun tarafı (owner kararı 2026-10-28 — GAME_DESIGN §5.12). Main sahibi (autoload DEĞİL);
## Android eklentisi `SquishyAnalytics` (addons/SquishyAnalytics) yalnız singleton varken kullanılır — masaüstü /
## headless'ta ya da Firebase yapılandırması olmayan build'de her şey sessiz no-op (kayda dokunulmaz).
##
## Toplama kuralı (tek yer, `decision()`):
##   - Yaş bandı TEEN ya da ADULT (MonetizationManager'ın bandı; oturum kapatılmamış). UNKNOWN / UNDER_13 -> KAPALI.
##   - UMP akışı bu oturumda reklama izinle bitti (`ads_allowed()`: ADS_ALLOWED / ERROR_WITH_PREVIOUS_STATE).
##   - EEA (UMP rızası gerekti / alındı / bilinmiyor ya da TCF gdprApplies=1): analytics_storage YALNIZ TCF
##     Purpose 1 (cihazda saklama / erişim) rızası verildiyse; yoksa toplama KAPALI. EEA dışı (NOT_REQUIRED): izinli.
##   - ad_storage / ad_user_data / ad_personalization HER ZAMAN reddedilmiş (eklenti); AAID / SSAID toplanmaz (manifest).
## Karar verilene kadar (yaş henüz sorulmadı / UMP sürüyor) olaylar YALNIZ bellekte tutulur (en çok PENDING_LIMIT,
## yalnız bu oturum) — SDK'ya hiçbir şey gitmez; izin gelince gönderilir, ret / 13 altı / kapalı oturumda silinir.
##
## Olaylar (izinli adlar + parametreler `EVENTS`'te; başka anahtar gönderilmez):
##   tutorial_complete · level_start {level_name, level} · level_end {level_name, level, success, score_bucket}
##   endless_end {score_bucket} · daily_challenge_end {success} · daily_reward_claim {reward_type}
##   ad_impression_rewarded {placement} · ad_impression_interstitial {placement}
## Doğum tarihi, yaş bandı, gün anahtarı, reklam kimliği, skor değeri ya da kişisel veri ASLA gönderilmez.

enum Decision { OFF, PENDING, GRANTED, DENIED }

const PLUGIN_SINGLETON: String = "SquishyAnalytics"  # i18n-ok: Android singleton adı
const PENDING_LIMIT: int = 16
## Olay adı -> izinli parametre anahtarları.
const EVENTS: Dictionary = {
	"tutorial_complete": [],
	"level_start": ["level_name", "level"],
	"level_end": ["level_name", "level", "success", "score_bucket"],
	"endless_end": ["score_bucket"],
	"daily_challenge_end": ["success"],
	"daily_reward_claim": ["reward_type"],
	"ad_impression_rewarded": ["placement"],
	"ad_impression_interstitial": ["placement"],
}
## Skor kovası alt sınırları (artan). Skorun kendisi gönderilmez.
const SCORE_BUCKETS: Array[int] = [0, 100, 250, 500, 1000, 2500, 5000, 10000]
## AdEvents günlük ödül olayı -> reward_type.
const DAILY_REWARD_TYPES: Dictionary = {
	&"daily_free_chest_claimed": "free_chest",
	&"daily_ad_chest_earned": "ad_chest",
	&"daily_dough_earned": "ad_dough",
}
const PLACEMENTS: Array[String] = ["revive", "refill", "daily_chest", "daily_dough", "result_double", "round_finish"]

## Eklenti singleton'ı ya da test sahtesi (initialize / set_collection_enabled / set_consent / log_event /
## get_tcf_consent); null = no-op.
var _backend: Object = null
## Rıza / yaş kaynağı (MonetizationManager); null = karar hep KAPALI.
var _ads: Node = null
var _available: bool = false
var _applied: Decision = Decision.OFF
var _pending: Array[Dictionary] = []
var _logged_unavailable: bool = false
var _subscribed: bool = false


## Main: reklam yöneticisi (rıza + yaş bandı kaynağı). Ağaca girmeden önce çağrılır.
func setup(ads: Node) -> void:
	_ads = ads


## Testler: sahte arka uç (ağaca girmeden önce).
func use_backend(backend: Object) -> void:
	_backend = backend


func _ready() -> void:
	if _backend == null and Engine.has_singleton(PLUGIN_SINGLETON):
		_backend = Engine.get_singleton(PLUGIN_SINGLETON)
	if _backend == null:
		return
	_available = bool(_backend.call("initialize", {}))
	if not _available:
		_log_unavailable()
		return
	AdEvents.subscribe(_on_ad_event)
	TutorialEvents.subscribe(_on_tutorial_event)
	_subscribed = true
	if _ads is MonetizationManager:
		var ads: MonetizationManager = _ads
		ads.ads_state_changed.connect(refresh.unbind(1))
		ads.privacy_options_changed.connect(refresh.unbind(1))
		# Yaş bandı değişimi / oturum kapanışı bu sinyali yayar.
		ads.rewarded_availability_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if _subscribed:
		AdEvents.unsubscribe(_on_ad_event)
		TutorialEvents.unsubscribe(_on_tutorial_event)
		_subscribed = false


func _notification(what: int) -> void:
	# Gizlilik seçenekleri formu / sistem ayarları sonrası rıza değişmiş olabilir.
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		refresh()


func _log_unavailable() -> void:
	if not _logged_unavailable:
		_logged_unavailable = true
		print("Analytics: Firebase yapılandırılmamış — analitik kapalı")


func is_available() -> bool:
	return _available


func applied_decision() -> Decision:
	return _applied


func pending_count() -> int:
	return _pending.size()


# --- Karar ------------------------------------------------------------------------------

## Şu anki toplama kararı (yalnız okur; arka uca bir şey yazmaz).
func decision() -> Decision:
	if not _available or _ads == null:
		return Decision.OFF
	var ads: MonetizationManager = _ads as MonetizationManager
	if ads == null:
		return Decision.OFF
	var band: int = ads.age_band()
	if band == AgeGate.Band.UNDER_13:
		return Decision.DENIED
	if band != AgeGate.Band.TEEN and band != AgeGate.Band.ADULT:
		return Decision.PENDING   # yaş henüz sorulmadı / geçersiz kayıt -> yeniden sorulacak
	if not ads.age_ads_allowed():
		return Decision.DENIED    # bant bu oturumda değişti — reklam ve analitik oturum boyunca kapalı
	if ads.ads_state() == MonetizationManager.AdsState.ADS_NOT_ALLOWED:
		return Decision.DENIED
	if not ads.ads_allowed():
		return Decision.PENDING   # UMP sürüyor / form açık
	var tcf: Dictionary = _tcf_consent()
	var status: int = AdBackend.ConsentStatus.UNKNOWN
	if ads.backend() != null:
		status = ads.backend().consent_status()
	var eea: bool = status != AdBackend.ConsentStatus.NOT_REQUIRED or int(tcf.get("gdpr_applies", -1)) == 1
	if not eea:
		return Decision.GRANTED
	return Decision.GRANTED if int(tcf.get("purpose1", -1)) == 1 else Decision.DENIED


func _tcf_consent() -> Dictionary:
	if _backend == null or not _backend.has_method("get_tcf_consent"):
		return {}
	var value: Variant = _backend.call("get_tcf_consent")
	return value if value is Dictionary else {}


## Kararı yeniden değerlendirir ve değiştiyse arka uca uygular; izin gelince bekleyenler gönderilir,
## ret / 13 altı / kapalıda silinir. Tekrar çağrılması zararsız.
func refresh() -> void:
	if not _available:
		return
	var d: Decision = decision()
	var granted: bool = d == Decision.GRANTED
	if granted != (_applied == Decision.GRANTED):
		_backend.call("set_consent", granted)
		_backend.call("set_collection_enabled", granted)
	_applied = d
	if granted:
		var queued: Array[Dictionary] = _pending.duplicate()
		_pending.clear()
		for event: Dictionary in queued:
			_backend.call("log_event", event["name"], event["params"])
	elif d != Decision.PENDING:
		_pending.clear()


# --- Olaylar ----------------------------------------------------------------------------

## İzinli ad + yalnız izinli anahtarlar (int / bool / kısa String). Diğer her şey düşer.
func log_event(name: String, params: Dictionary = {}) -> void:
	if not _available or not EVENTS.has(name):
		return
	var clean: Dictionary = {}
	for key: String in EVENTS[name]:
		if not params.has(key):
			continue
		var value: Variant = params[key]
		if value is bool or value is int or (value is String and String(value).length() <= 40):
			clean[key] = value
	refresh()
	match _applied:
		Decision.GRANTED:
			_backend.call("log_event", name, clean)
		Decision.PENDING:
			if _pending.size() < PENDING_LIMIT:
				_pending.append({"name": name, "params": clean})


static func score_bucket(score: int) -> String:
	var lower: int = 0
	for bound: int in SCORE_BUCKETS:
		if score >= bound:
			lower = bound
	var index: int = SCORE_BUCKETS.find(lower)
	if index == SCORE_BUCKETS.size() - 1:
		return "%d+" % lower
	return "%d-%d" % [lower, SCORE_BUCKETS[index + 1] - 1]


## Main: round kuruldu (normal level; sonsuz modda olay yok).
func level_start(level: LevelData) -> void:
	if level == null or level.is_endless:
		return
	log_event("level_start", {"level_name": "level_%d" % level.level_number, "level": level.level_number})


## Main: normal round kesinleşti (meydan okuma hariç).
func round_end(level: LevelData, won: bool, score: int) -> void:
	if level == null:
		return
	if level.is_endless:
		log_event("endless_end", {"score_bucket": score_bucket(score)})
		return
	log_event("level_end", {"level_name": "level_%d" % level.level_number, "level": level.level_number,
		"success": won, "score_bucket": score_bucket(score)})


## Main: günlük meydan okuma round'u kesinleşti.
func daily_challenge_end(won: bool) -> void:
	log_event("daily_challenge_end", {"success": won})


func _on_tutorial_event(name: StringName, _event: Dictionary) -> void:
	if name == &"tutorial_completed":
		log_event("tutorial_complete")


func _on_ad_event(name: StringName, event: Dictionary) -> void:
	if DAILY_REWARD_TYPES.has(name):
		log_event("daily_reward_claim", {"reward_type": DAILY_REWARD_TYPES[name]})
	elif name == &"rewarded_impression" and not bool(event.get("stale", false)):
		log_event("ad_impression_rewarded", {"placement": _placement(event.get("placement", ""))})
	elif name == &"interstitial_impression" and not bool(event.get("stale", false)):
		log_event("ad_impression_interstitial", {"placement": _placement(event.get("natural_break", ""))})


static func _placement(value: Variant) -> String:
	var text: String = str(value)
	return text if PLACEMENTS.has(text) else "other"
