class_name BillingBackend
extends RefCounted
## TASK/062 Phase 1B — Google Play Billing arka ucunun SOYUT arayüzü (AdBackend deseni, M8.9-01).
##
## BillingService YALNIZ bu arayüzü bilir; eklentinin adları / sözlük biçimleri `PlayBillingBackend` içinde normalleşir.
## Testler ve önizleme `FakeBillingBackend` ile aynı arayüzü deterministik sürer — cihaz, ağ, Play ya da eklenti gerekmez.
##
## Sözleşme:
##   - Bütün sinyaller ana (oyun) iş parçacığında gelir.
##   - Satın alma sözlüğü NORMAL biçimdedir (`purchase(...)`): {product_ids: Array[String], token: String,
##     state: PurchaseState, acknowledged: bool, quantity: int} + (RC P1-3) Play'in imzalı verisi `original_json` ve
##     `signature` (PurchaseVerifier doğrular). Bunlar YALNIZ bellekte, doğrulama için taşınır — loglanmaz / kaydedilmez.
##     Sipariş kimliği / paket adı ayrı alan olarak taşınmaz (imzalı JSON'un içindedir).
##   - Ürün ayrıntısı NORMAL biçimdedir (`product_detail(...)`): {product_id, title, formatted_price, price_micros,
##     currency_code}. `formatted_price` Play'in yerelleştirilmiş fiyat metnidir — kodda fiyat YOK.
##   - Yanıt kodları Google Play Billing Library `BillingResponseCode` değerleridir (aşağıdaki enum).

## Google Play Billing Library `BillingClient.BillingResponseCode` (sayısal değerler AYNI).
enum Response {
	SERVICE_TIMEOUT = -3,
	FEATURE_NOT_SUPPORTED = -2,
	SERVICE_DISCONNECTED = -1,
	OK = 0,
	USER_CANCELED = 1,
	SERVICE_UNAVAILABLE = 2,
	BILLING_UNAVAILABLE = 3,
	ITEM_UNAVAILABLE = 4,
	DEVELOPER_ERROR = 5,
	ERROR = 6,
	ITEM_ALREADY_OWNED = 7,
	ITEM_NOT_OWNED = 8,
	NETWORK_ERROR = 12,
}

## Google Play Billing Library `Purchase.PurchaseState` (sayısal değerler AYNI): yalnız PURCHASED hak verir.
enum PurchaseState { UNSPECIFIED = 0, PURCHASED = 1, PENDING = 2 }

signal connected
signal disconnected
signal connect_failed(code: int, message: String)
## Ürün ayrıntıları geldi: Array[Dictionary] (normal biçim). Bilinmeyen / yayında olmayan ürün listede YOKTUR.
signal product_details_received(details: Array)
signal product_details_failed(code: int, message: String)
## Satın alma akışından gelen güncelleme (onPurchasesUpdated, OK): Array[Dictionary] satın alma (normal biçim).
signal purchases_updated(purchases: Array)
## Satın alma akışı başarısız / iptal (onPurchasesUpdated, OK değil — USER_CANCELED, ITEM_ALREADY_OWNED, ...).
signal purchase_failed(code: int, message: String)
## queryPurchasesAsync sonucu (OK): sahip olunan / bekleyen satın almalar (normal biçim).
signal purchases_queried(purchases: Array)
signal purchases_query_failed(code: int, message: String)
## acknowledgePurchase sonucu. `token` ham jeton (yalnız eşleştirme için; loglanmaz).
signal acknowledge_finished(token: String, ok: bool, code: int)
## consumePurchase sonucu (IAP dalgası 4 — yalnız TÜKETİLEBİLİR paketler). `token` ham jeton (eşleştirme; loglanmaz).
signal consume_finished(token: String, ok: bool, code: int)


func backend_name() -> String:
	return "abstract"


## Arka uç sahne ağacına bağlanır (`host` = BillingService). Eklentide sinyal bağlantıları burada; testte no-op.
func attach(_host: Node) -> void:
	pass


func start_connection() -> void:
	pass


func end_connection() -> void:
	pass


func is_ready() -> bool:
	return false


## Tek seferlik (INAPP) ürünlerin ayrıntısını ister → product_details_received / product_details_failed.
func query_product_details(_product_ids: PackedStringArray) -> void:
	pass


## Play satın alma sayfasını açar. false = istek gönderilemedi (bağlı değil / eklenti yok). Sonuç purchases_updated ya da
## purchase_failed ile gelir.
func launch_purchase(_product_id: String) -> bool:
	return false


## Sahip olunan / bekleyen tek seferlik satın almaları ister → purchases_queried / purchases_query_failed.
func query_purchases() -> void:
	pass


## Satın almayı onaylar (3 gün kuralı) → acknowledge_finished. Tüketilmeyen ürünler (Başlangıç Paketi, reklamsız) YALNIZ
## onaylanır; tüketilebilirler de ÖNCE onaylanır (onaylı = "bir kayıtta kalıcı verildi" işareti), sonra tüketilir.
func acknowledge(_token: String) -> void:
	pass


## TÜKETİLEBİLİR paketi tüketir (yeniden satın alınabilir olur) → consume_finished. Yalnız hak kalıcı + onaylı olunca.
func consume(_token: String) -> void:
	pass


# --- Normal biçim yardımcıları (arka uçlar ve testler) ------------------------------------------------------------------

## İmzasız normal biçim (imza / original_json yok — FakeBillingBackend yayarken TEST anahtarıyla imzalar).
static func purchase(product_id: String, token: String, state: int, acknowledged: bool = false,
		quantity: int = 1) -> Dictionary:
	var ids: Array[String] = [product_id]
	return {"product_ids": ids, "token": token, "state": state, "acknowledged": acknowledged, "quantity": quantity}


static func product_detail(product_id: String, formatted_price: String, title: String = "",
		price_micros: int = 0, currency_code: String = "") -> Dictionary:
	return {"product_id": product_id, "title": title, "formatted_price": formatted_price, "price_micros": price_micros,
		"currency_code": currency_code}


static func response_name(code: int) -> String:
	for key: String in Response.keys():
		if int(Response[key]) == code:
			return key
	return "CODE_%d" % code
