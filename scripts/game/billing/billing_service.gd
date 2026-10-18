class_name BillingService
extends Node
## TASK/062 Phase 1B — Başlangıç Paketi satın alma servisi: bağlantı durum makinesi + Play ürün ayrıntısı + satın alma
## akışı + geri yükleme + onay (acknowledge). Arka uçtan BAĞIMSIZ (BillingBackend arayüzü; üretimde PlayBillingBackend,
## testte FakeBillingBackend). Autoload DEĞİL: Main altında düğüm (MonetizationManager.create deseni) — INTEGRATION_PLAN.
##
## ÖZELLİK BAYRAĞI KAPALIYSA (`StarterPack.billing_enabled` false, varsayılan) `create` null döner: düğüm yok, eklentiye
## dokunulmaz, bağlantı yok. Eklenti / Play yoksa da null (teklif hiç görünmez).
##
## HAK KURALI (06_BILLING_ARCHITECTURE §5 — UI ASLA hak vermez, yalnız bu servis SaveManager'ın tek işlemini çağırır):
##   1. Kabul: ürün kimliği == StarterPack.PRODUCT_ID ve durum PURCHASED. PENDING → hak YOK, onay YOK, kart "BEKLEMEDE".
##   2. Tek işlem: SaveManager.grant_starter_pack_checked (jeton SHA-256 defteri ile idempotent; 12 güç + 500 Hamur + defter
##      + teklif durumu TEK kontrollü kayıtta; SAVE_FAILED'de geri alınır).
##   3. Onay YALNIZ hak KALICI olunca: kanonik kayıt dosyasının defteri bu jetonu taşıyorsa
##      (SaveManager.starter_grant_is_durable). Onay hatası / kayıt bekliyor → sonraki uzlaştırmada (açılış / öne dönüş)
##      yeniden — Play'in 3 günlük onay penceresi içinde.
##   4. Kaçırılan callback / yeniden kurulum / başka cihaz: bağlantıda ve her öne dönüşte queryPurchases → aynı tek yol.
##      Onaysız satın alma (ödendi, hiçbir kayda verilmedi) her zaman verilir; onaylı ama defterde olmayan satın alma
##      StarterPack.restore_policy'ye göre (öneri: bu kayda bir kez).
##   5. Yinelenen callback / aynı jeton iki kez → DUPLICATE: ikinci hak YOK.
## Ham jeton hiçbir yere yazılmaz / loglanmaz (yalnız özet kayıtta).

## Bağlantı durumu.
enum State { DISCONNECTED, CONNECTING, READY }
## Satın alma / geri yükleme sonucu — UI geri bildirimi (yalnız GRANTED kutlanır; SAVE_PENDING "KAYIT BEKLİYOR";
## SAVE_FAILED "KAYDEDİLEMEDİ"; PAYMENT_PENDING "BEKLEMEDE"; CANCELLED sessiz; FAILED kısa hata; ALREADY_OWNED kart kalkar).
enum Outcome { GRANTED, SAVE_PENDING, SAVE_FAILED, PAYMENT_PENDING, CANCELLED, FAILED, ALREADY_OWNED }
## Kartın gösterim durumu.
##   HIDDEN           kart YOK (bayrak kapalı / fiyat yok / uygun değil / süre bitti / sahip / saat bozuk)
##   OFFER            fiyat CTA'lı teklif (fiyat = Play'in biçimlendirilmiş fiyatı)
##   BUSY             satın alma sayfası açık — CTA pasif
##   PAYMENT_PENDING  Play'de bekleyen ödeme — CTA YOK, "BEKLEMEDE"
enum CardState { HIDDEN, OFFER, BUSY, PAYMENT_PENDING }

signal state_changed(state: int)
## Kartı etkileyen herhangi bir değişiklik (fiyat yüklendi, bekleyen ödeme, sahiplik, akış açıldı / kapandı, hak verildi).
signal offer_changed
## Satın alma / geri yükleme sonucu. `restored` = sonuç queryPurchases'tan (kaçan callback / yeniden kurulum) geldi.
signal purchase_outcome(outcome: int, restored: bool)

## Kendiliğinden yeniden bağlanma gecikmeleri (s); bitince yalnız öne dönüş yeniden dener.
const RECONNECT_DELAYS_SEC: Array[float] = [2.0, 8.0, 30.0]
## Satın alma sayfası bu süreden uzun açık görünür ve uygulama öne dönerse akış bayat sayılır (CTA yeniden açılır).
const STALE_FLOW_MSEC: int = 120000

## Testler kapatır (deterministik); üretimde açık.
var auto_reconnect: bool = true

var _backend: BillingBackend
var _state: State = State.DISCONNECTED
var _detail: Dictionary = {}
var _flow_open: bool = false
var _flow_started_msec: int = 0
## Play'de PENDING duran satın almaların jeton özetleri.
var _pending_hashes: Dictionary = {}
## Play sahipliği var ama bu kayıtta paket yok ve verilmeyecek (MARK_OWNED_ONLY / başka jetonla zaten verilmiş / bozuk
## defter) → teklif gizlenir.
var _play_owned: bool = false
var _ack_in_flight: Dictionary = {}
var _acked: Dictionary = {}
var _reconnect_attempt: int = 0


## Bayrak kapalıysa ya da arka uç (eklenti) yoksa null — çağıran teklifi hiç göstermez.
static func create(backend: BillingBackend = null) -> BillingService:
	if not StarterPack.billing_enabled:
		return null
	if backend == null:
		backend = PlayBillingBackend.create()
	if backend == null:
		return null
	var service := BillingService.new()
	service.name = "BillingService"
	service._backend = backend
	return service


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backend.connected.connect(_on_connected)
	_backend.disconnected.connect(_on_disconnected)
	_backend.connect_failed.connect(_on_connect_failed)
	_backend.product_details_received.connect(_on_details)
	_backend.product_details_failed.connect(_on_details_failed)
	_backend.purchases_updated.connect(_on_purchases_updated)
	_backend.purchase_failed.connect(_on_purchase_failed)
	_backend.purchases_queried.connect(_on_purchases_queried)
	_backend.purchases_query_failed.connect(_on_query_failed)
	_backend.acknowledge_finished.connect(_on_acknowledge_finished)
	_backend.attach(self)
	connect_billing()


func _exit_tree() -> void:
	if _backend != null:
		_backend.end_connection()


# --- Okuma (UI) ----------------------------------------------------------------------------------------------------------

func backend() -> BillingBackend:
	return _backend


func state() -> State:
	return _state


func has_price() -> bool:
	return not starter_price_text().is_empty()


## Play'in biçimlendirilmiş yerel fiyatı (ör. ürün ayrıntısının one-time offer fiyatı) ya da boş. Kodda fiyat YOK.
func starter_price_text() -> String:
	return String(_detail.get("formatted_price", ""))


func is_payment_pending() -> bool:
	return not _pending_hashes.is_empty()


func is_purchase_in_flight() -> bool:
	return _flow_open


func is_owned_on_play() -> bool:
	return _play_owned


## Kartın durumu. `now` < 0 → StarterPack.now_unix().
func card_state(now: int = -1) -> CardState:
	if not (StarterPack.billing_enabled and StarterPack.offer_enabled):
		return CardState.HIDDEN
	if SaveManager.starter_pack_owned() or _play_owned:
		return CardState.HIDDEN
	if is_payment_pending():
		return CardState.PAYMENT_PENDING
	var at: int = now if now >= 0 else StarterPack.now_unix()
	if not StarterPack.is_offer_visible(SaveManager.starter_offer_block(), at, has_price(), _play_owned,
			SaveManager.starter_ledger_ok()):
		return CardState.HIDDEN
	return CardState.BUSY if _flow_open else CardState.OFFER


## Fiyat CTA'lı teklif şu an gösterilebilir mi (StarterPack.is_offer_visible + bu servisin Play durumu).
func is_offer_visible(now: int = -1) -> bool:
	return card_state(now) == CardState.OFFER


## Kalan süre (s) — SaveManager'ın yüksek su işaretli hesabı (saat geri alınca artmaz).
func remaining_sec(now: int = -1) -> int:
	return SaveManager.starter_offer_remaining(now if now >= 0 else StarterPack.now_unix())


# --- Eylemler ------------------------------------------------------------------------------------------------------------

func connect_billing() -> void:
	if _state != State.DISCONNECTED:
		return
	_set_state(State.CONNECTING)
	_backend.start_connection()


## Kartın fiyat CTA'sı. YALNIZ teklif görünürken ve açık akış yokken Play satın alma sayfasını açar; hak burada VERİLMEZ.
func buy_starter_pack() -> bool:
	if _state != State.READY or card_state() != CardState.OFFER:
		return false
	if not _backend.launch_purchase(StarterPack.PRODUCT_ID):
		return false
	_flow_open = true
	_flow_started_msec = Time.get_ticks_msec()
	offer_changed.emit()
	return true


## Main: uygulama öne döndü (NOTIFICATION_APPLICATION_RESUMED). Google'ın önerdiği gibi satın almalar yeniden sorgulanır
## (kaçan callback, uygulama kapalıyken tamamlanan bekleyen ödeme, yarım kalan onay).
func on_app_resumed() -> void:
	if _flow_open and Time.get_ticks_msec() - _flow_started_msec > STALE_FLOW_MSEC:
		_flow_open = false
		offer_changed.emit()
	if _state == State.DISCONNECTED:
		_reconnect_attempt = 0
		connect_billing()
		return
	if _state != State.READY:
		return
	if _detail.is_empty():
		_request_details()
	reconcile()


## queryPurchases → geri yükleme / bekleyen ödeme / onay yeniden denemesi (tek yol: `_handle`).
func reconcile() -> void:
	if _state == State.READY:
		_backend.query_purchases()


# --- Arka uç sinyalleri --------------------------------------------------------------------------------------------------

func _on_connected() -> void:
	_reconnect_attempt = 0
	_set_state(State.READY)
	_request_details()
	reconcile()


func _on_disconnected() -> void:
	_lost_connection()


func _on_connect_failed(_code: int, _message: String) -> void:
	_lost_connection()


func _lost_connection() -> void:
	var was_open: bool = _flow_open
	_flow_open = false
	_set_state(State.DISCONNECTED)
	if was_open:
		offer_changed.emit()
	_schedule_reconnect()


func _on_details(list: Array) -> void:
	var found: Dictionary = {}
	for item: Variant in list:
		if item is Dictionary and String((item as Dictionary).get("product_id", "")) == StarterPack.PRODUCT_ID \
				and not String((item as Dictionary).get("formatted_price", "")).is_empty():
			found = (item as Dictionary).duplicate()
	_detail = found
	offer_changed.emit()


func _on_details_failed(_code: int, _message: String) -> void:
	_detail = {}
	offer_changed.emit()


func _on_purchases_updated(list: Array) -> void:
	_flow_open = false
	_handle(list, false)
	offer_changed.emit()


func _on_purchase_failed(code: int, _message: String) -> void:
	_flow_open = false
	match code:
		BillingBackend.Response.USER_CANCELED:
			purchase_outcome.emit(Outcome.CANCELLED, false)
		BillingBackend.Response.ITEM_ALREADY_OWNED:
			# Hesapta zaten var (başka cihaz / yeniden kurulum / kaçan callback): tek yol queryPurchases.
			purchase_outcome.emit(Outcome.ALREADY_OWNED, false)
			reconcile()
		_:
			purchase_outcome.emit(Outcome.FAILED, false)
	offer_changed.emit()


func _on_purchases_queried(list: Array) -> void:
	# Sorgu Play'in güncel listesidir: bekleyen ödeme kümesi yeniden kurulur.
	_pending_hashes.clear()
	_handle(list, true)
	offer_changed.emit()


func _on_query_failed(_code: int, _message: String) -> void:
	pass


func _on_acknowledge_finished(token: String, ok: bool, _code: int) -> void:
	var token_hash: String = StarterPack.hash_token(token)
	_ack_in_flight.erase(token_hash)
	if ok:
		_acked[token_hash] = true


# --- Hak ----------------------------------------------------------------------------------------------------------------

func _handle(list: Array, restored: bool) -> void:
	for raw: Variant in list:
		var p: Dictionary = _normalize(raw)
		if p.is_empty() or not (p["product_ids"] as Array).has(StarterPack.PRODUCT_ID):
			continue
		var token_hash: String = StarterPack.hash_token(String(p["token"]))
		match int(p["state"]):
			BillingBackend.PurchaseState.PENDING:
				var fresh: bool = not _pending_hashes.has(token_hash)
				_pending_hashes[token_hash] = true
				if fresh and not restored:
					purchase_outcome.emit(Outcome.PAYMENT_PENDING, false)
			BillingBackend.PurchaseState.PURCHASED:
				_pending_hashes.erase(token_hash)
				_grant(p, token_hash, restored)


func _grant(p: Dictionary, token_hash: String, restored: bool) -> void:
	var g: Dictionary = SaveManager.StarterGrantResult
	var result: int = SaveManager.grant_starter_pack_checked(token_hash, int(p["state"]), bool(p["acknowledged"]),
		StarterPack.now_unix())
	match result:
		g.GRANTED:
			purchase_outcome.emit(Outcome.GRANTED, restored)
		g.SAVE_PENDING:
			purchase_outcome.emit(Outcome.SAVE_PENDING, restored)
		g.SAVE_FAILED:
			purchase_outcome.emit(Outcome.SAVE_FAILED, restored)
		g.ALREADY_OWNED, g.RESTORE_SKIPPED, g.LEDGER_CORRUPT:
			_play_owned = true
			if not restored:
				purchase_outcome.emit(Outcome.ALREADY_OWNED, false)
		_:
			pass  # DUPLICATE (yinelenen callback / aynı jeton: ikinci hak YOK) · NOT_PURCHASED · INVALID
	_maybe_acknowledge(p, token_hash)


## Onay yalnız: Play onaysız diyor, bu oturumda onaylanmadı / onay yolda değil, VE hak kanonik kayıt dosyasında kalıcı.
func _maybe_acknowledge(p: Dictionary, token_hash: String) -> void:
	if bool(p["acknowledged"]) or _acked.has(token_hash) or _ack_in_flight.has(token_hash):
		return
	if not SaveManager.starter_grant_is_durable(token_hash):
		return
	_ack_in_flight[token_hash] = true
	_backend.acknowledge(String(p["token"]))


## Arka uçtan gelen satın alma sözlüğünün güvenli biçimi; biçimsizse {} (yok sayılır).
static func _normalize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var src: Dictionary = raw
	var token: Variant = src.get("token")
	if typeof(token) != TYPE_STRING or String(token).is_empty():
		return {}
	var ids: Array[String] = []
	var raw_ids: Variant = src.get("product_ids")
	if raw_ids is Array or raw_ids is PackedStringArray:
		for id: Variant in raw_ids:
			if typeof(id) == TYPE_STRING or typeof(id) == TYPE_STRING_NAME:
				ids.append(String(id))
	var state_raw: Variant = src.get("state")
	var state_value: int = int(state_raw) if (typeof(state_raw) == TYPE_INT or typeof(state_raw) == TYPE_FLOAT) else -1
	return {"product_ids": ids, "token": String(token), "state": state_value,
		"acknowledged": src.get("acknowledged") == true}


# --- İç ------------------------------------------------------------------------------------------------------------------

func _request_details() -> void:
	_backend.query_product_details(PackedStringArray([StarterPack.PRODUCT_ID]))


func _schedule_reconnect() -> void:
	if not auto_reconnect or _reconnect_attempt >= RECONNECT_DELAYS_SEC.size() or not is_inside_tree():
		return
	var delay: float = RECONNECT_DELAYS_SEC[_reconnect_attempt]
	_reconnect_attempt += 1
	get_tree().create_timer(delay, true).timeout.connect(func() -> void:
		if is_inside_tree():
			connect_billing())


func _set_state(value: State) -> void:
	if _state == value:
		return
	_state = value
	state_changed.emit(value)
