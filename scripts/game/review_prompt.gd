class_name ReviewPrompt
extends Node
## Uygulama içi değerlendirme istemi (owner kararı 2026-11-01 — rakip analizi; GAME_DESIGN §5.4.3). Google Play'in kendi
## değerlendirme penceresi (In-App Review API, `godot-inapp-review` v5.2 eklentisi). Main sahibi (autoload DEĞİL); eklenti
## singleton'ı yoksa (masaüstü / headless) her şey sessiz no-op.
##
## Kurallar (tek yer, `due()`):
##   - Yalnız KAZANILAN bir level'dan sonra, sonuç kapanıp kabuğa dönülünce (Main, bildirim izniyle aynı güvenli an:
##     oyun / tutorial / reklam / pencere yokken). Kayıp, sonsuz mod ve meydan okuma sonrası sorulmaz.
##   - İlk kez en az 3 level bitince (`highest_level_unlocked` ≥ 4; owner kararı 2026-12-01, önce 5/≥6); sonra en erken
##     60 gün sonra.
##   - Bildirim izni penceresi aynı anda açıldıysa bu sefer sorulmaz (bir sonraki galibiyette).
##   - Google pencerenin gösterilip gösterilmeyeceğine kendi kotasıyla karar verir; biz yalnız isteriz.
## Durum `user://review_prompt.cfg`'de (oyun kaydına DOKUNULMAZ — kayıt dosyaları faturalandırma kaydına sabitli).

const PLUGIN_SINGLETON: String = "InappReviewPlugin"  # i18n-ok: Android singleton adı
const STATE_PATH: String = "user://review_prompt.cfg"
const MIN_HIGHEST_LEVEL: int = 4
const MIN_GAP_SEC: int = 60 * 86400

## `InappReview` (Android) ya da test sahtesi (generate_review_info / launch_review_flow + iki sinyal); null = no-op.
var _review: Object = null
## Son round bir level galibiyetiyle bitti (Main `note_round` ile bildirir); istem tüketilince sıfırlanır.
var _won_pending: bool = false
var _flow_pending: bool = false
var requests: int = 0


func _ready() -> void:
	if _review != null or not Engine.has_singleton(PLUGIN_SINGLETON):
		return
	var review: InappReview = InappReview.new()
	review.name = "InappReview"
	add_child(review)
	use_backend(review)


## Testler: sahte arka uç.
func use_backend(review: Object) -> void:
	_review = review
	review.review_info_generated.connect(_on_info_generated)
	review.review_info_generation_failed.connect(_on_flow_done)
	review.review_flow_launched.connect(_on_flow_done)
	review.review_flow_launch_failed.connect(_on_flow_done)


## Main her round bitişinde çağırır: yalnız normal level galibiyeti istem hakkı doğurur.
func note_round(won: bool, is_level: bool) -> void:
	_won_pending = won and is_level


static func due(highest_level: int, now_unix: int, last_unix: int) -> bool:
	if highest_level < MIN_HIGHEST_LEVEL:
		return false
	return last_unix <= 0 or now_unix - last_unix >= MIN_GAP_SEC


static func last_asked() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(STATE_PATH) != OK:
		return 0
	return int(cfg.get_value("review", "last_asked_unix", 0))


## Şu an istenirse Google penceresi istenecek mi (yalnız okur; Main SONRAKİ BÖLÜM'de rotayı seçer).
func would_request() -> bool:
	return _review != null and not _flow_pending and _won_pending \
		and due(SaveManager.highest_level_unlocked(), int(Time.get_unix_time_from_system()), last_asked())


## Main'in güvenli anı. İstem başladıysa true. Arka uç yoksa hiçbir şey yazılmaz.
func maybe_request() -> bool:
	var won: bool = _won_pending
	_won_pending = false
	if _review == null or _flow_pending or not won:
		return false
	var now: int = int(Time.get_unix_time_from_system())
	if not due(SaveManager.highest_level_unlocked(), now, last_asked()):
		return false
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	cfg.set_value("review", "last_asked_unix", now)
	cfg.set_value("review", "count", int(cfg.get_value("review", "count", 0)) + 1)
	if cfg.save(STATE_PATH) != OK:
		return false   # kaydedilemezse sorma: her galibiyette yeniden sormaktansa hiç sorma
	_flow_pending = true
	requests += 1
	_review.generate_review_info()
	return true


func _on_info_generated() -> void:
	if _review != null:
		_review.launch_review_flow()


func _on_flow_done() -> void:
	_flow_pending = false
