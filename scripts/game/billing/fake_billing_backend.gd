class_name FakeBillingBackend
extends BillingBackend
## TASK/062 Phase 1B — deterministik TEST arka ucu (testler + kart önizlemesi). Gerçek Play / ağ / para YOK.
##
## Arka uç istekleri YALNIZ kaydeder; sonucu testin açık çağrısı yayar (`emit_*` / `complete_*`) — zamanlama, sıra ve
## yinelenen callback'ler tam testin elindedir. `auto_connect` / `auto_details` / `auto_query` açıkken ilgili istek AYNI
## çağrıda yanıtlanır (önizleme ve basit akışlar için).
##
## `owned`: Play'in "hesapta sahip olunan / bekleyen" listesi (queryPurchases yanıtı). Satın alma tamamlanınca buraya eklenir;
## onay `acknowledged` bayrağını günceller (Play gibi).
##
## Ürün ayrıntısındaki fiyat metni çağıranın verdiği TEST metnidir — üretimde hiçbir yerde kullanılmaz.
##
## İMZA (RC P1-3): yayılan her satın alma (complete_purchase / replay_update / emit_query / emit_updated) Play biçiminde
## bir `original_json` ve SHA1withRSA `signature` ile imzalanır — anahtar çifti süreç içinde ÇALIŞMA ANINDA üretilir
## (`test_key`, hiçbir yere yazılmaz / commit edilmez). Test, `test_public_key_base64()`'ü proje ayarına (yalnız bellekte)
## koyar; üretim doğrulayıcısı yalnız proje ayarındaki anahtara güvenir. Zaten `signature` taşıyan sözlük (test bilerek
## bozduysa) AYNEN yayılır; `sign_purchases = false` imzasız yayar.

var available: bool = true
## Yayılan satın almaları TEST anahtarıyla imzala.
var sign_purchases: bool = true
## İmzalı JSON'daki packageName ("" = project.godot squishy/release/android_package_id).
var package_name: String = ""
static var _test_key: CryptoKey = null
var auto_connect: bool = false
var auto_details: bool = false
var auto_query: bool = false
## auto_details yanıtı: normal biçim ayrıntılar (çağıran doldurur; boş = ürün yayında değil).
var details: Array = []
## Play tarafı durum: normal biçim satın almalar.
var owned: Array = []
## Bir sonraki acknowledge çağrısının sonucu (sıra; boşsa OK).
var ack_results: Array = []

var _ready_flag: bool = false
var connect_calls: int = 0
var end_calls: int = 0
var details_calls: int = 0
var launch_calls: Array[String] = []
var query_calls: int = 0
var ack_calls: Array[String] = []
var consume_calls: Array[String] = []
## Bir sonraki consume çağrısının sonucu (sıra; boşsa OK).
var consume_results: Array = []
var _token_seq: int = 0


func backend_name() -> String:
	return "fake"


func start_connection() -> void:
	connect_calls += 1
	if auto_connect:
		complete_connection(true)


func end_connection() -> void:
	end_calls += 1
	_ready_flag = false


func is_ready() -> bool:
	return _ready_flag


func query_product_details(product_ids: PackedStringArray) -> void:
	details_calls += 1
	if auto_details:
		var out: Array = []
		for detail: Dictionary in details:
			if product_ids.has(String(detail.get("product_id", ""))):
				out.append(detail.duplicate())
		product_details_received.emit(out)


func launch_purchase(product_id: String) -> bool:
	if not _ready_flag:
		return false
	launch_calls.append(product_id)
	return true


func query_purchases() -> void:
	query_calls += 1
	if auto_query:
		emit_query()


func acknowledge(token: String) -> void:
	ack_calls.append(token)


func consume(token: String) -> void:
	consume_calls.append(token)


# --- Test kontrolü -------------------------------------------------------------------------------------------------------

func complete_connection(ok: bool, code: int = Response.BILLING_UNAVAILABLE) -> void:
	if ok:
		_ready_flag = true
		connected.emit()
	else:
		_ready_flag = false
		connect_failed.emit(code, "fake connect failed")


func drop_connection() -> void:
	_ready_flag = false
	disconnected.emit()


func emit_details(list: Array) -> void:
	product_details_received.emit(list)


func emit_details_failed(code: int = Response.SERVICE_UNAVAILABLE) -> void:
	product_details_failed.emit(code, "fake details failed")


## Yeni benzersiz TEST jetonu.
func new_token() -> String:
	_token_seq += 1
	return "fake-token-%04d-%s" % [_token_seq, str(randi())]


## Satın alma akışı sonucu: ödeme alındı (PURCHASED) ya da bekliyor (PENDING). Play listesine de işlenir.
## Döner: kullanılan jeton.
func complete_purchase(product_id: String, state: int, token: String = "") -> String:
	var t: String = token if not token.is_empty() else new_token()
	_upsert(BillingBackend.purchase(product_id, t, state, false))
	purchases_updated.emit([_out(BillingBackend.purchase(product_id, t, state, false))])
	return t


## Verilen satın alma listesini satın alma akışı güncellemesi olarak yayar (imzasızları imzalayarak).
func emit_updated(list: Array) -> void:
	var out: Array = []
	for p: Dictionary in list:
		out.append(_out(p))
	purchases_updated.emit(out)


## Bekleyen ödemenin Play tarafında PURCHASED'a geçmesi (uygulama kapalıyken olur gibi: callback YOK).
func settle_pending(token: String) -> void:
	for i in owned.size():
		var p: Dictionary = owned[i]
		if String(p["token"]) == token:
			p["state"] = PurchaseState.PURCHASED
			owned[i] = p


func fail_purchase(code: int) -> void:
	purchase_failed.emit(code, "fake purchase result %s" % BillingBackend.response_name(code))


## Aynı satın alma güncellemesini AYNEN yeniden yayar (yinelenen callback).
func replay_update(token: String) -> void:
	for p: Dictionary in owned:
		if String(p["token"]) == token:
			purchases_updated.emit([_out(p)])
			return


func emit_query() -> void:
	var out: Array = []
	for p: Dictionary in owned:
		out.append(_out(p))
	purchases_queried.emit(out)


func emit_query_failed(code: int = Response.SERVICE_UNAVAILABLE) -> void:
	purchases_query_failed.emit(code, "fake query failed")


## Bekleyen onay isteklerini sırayla sonuçlandırır (ack_results ya da OK). Başarılı onay Play listesinde işaretlenir.
## Bekleyen tüketim isteklerini sonuçlandırır (consume_results ya da OK). Başarılı tüketim satın almayı Play listesinden
## kaldırır (Play: tüketilen satın alma queryPurchases'ta artık dönmez).
func finish_consumes() -> void:
	var calls: Array[String] = consume_calls.duplicate()
	consume_calls.clear()
	for token in calls:
		var code: int = int(consume_results.pop_front()) if not consume_results.is_empty() else Response.OK
		if code == Response.OK:
			refund(token)
		consume_finished.emit(token, code == Response.OK, code)


func finish_acks() -> void:
	var calls: Array[String] = ack_calls.duplicate()
	ack_calls.clear()
	for token in calls:
		var code: int = int(ack_results.pop_front()) if not ack_results.is_empty() else Response.OK
		if code == Response.OK:
			for i in owned.size():
				var p: Dictionary = owned[i]
				if String(p["token"]) == token:
					p["acknowledged"] = true
					owned[i] = p
		acknowledge_finished.emit(token, code == Response.OK, code)


## İade benzetimi: satın alma Play listesinden kalkar (voided).
func refund(token: String) -> void:
	for i in range(owned.size() - 1, -1, -1):
		if String((owned[i] as Dictionary)["token"]) == token:
			owned.remove_at(i)


# --- TEST imzası ---------------------------------------------------------------------------------------------------------

## Süreç başına bir kez üretilen TEST RSA-2048 anahtar çifti (yalnız bellekte).
static func test_key() -> CryptoKey:
	if _test_key == null:
		_test_key = Crypto.new().generate_rsa(2048)
	return _test_key


## TEST açık anahtarı, Play Console biçiminde (Base64 SubjectPublicKeyInfo).
static func test_public_key_base64() -> String:
	return PurchaseVerifier.base64_of_pem(test_key().save_to_string(true))


## `text` için TEST anahtarıyla SHA1withRSA imzası (Base64).
static func sign_text(text: String) -> String:
	return Marshalls.raw_to_base64(Crypto.new().sign(PurchaseVerifier.HASH, PurchaseVerifier.digest(text), test_key()))


## Normal biçim satın almanın Play biçiminde imzalı kopyası (original_json + signature).
static func signed(p: Dictionary, package: String = "") -> Dictionary:
	var out: Dictionary = p.duplicate(true)
	var ids: Array = p.get("product_ids", [])
	var pkg: String = package if not package.is_empty() \
		else String(ProjectSettings.get_setting(PurchaseVerifier.SETTING_PACKAGE_ID, ""))
	var json: Dictionary = {"orderId": "TEST.ORDER", "packageName": pkg,
		"productId": String(ids[0]) if not ids.is_empty() else "", "purchaseTime": 0,
		"purchaseState": PurchaseVerifier.JSON_STATE_PENDING if int(p.get("state", 0)) == PurchaseState.PENDING else 0,
		"purchaseToken": String(p.get("token", "")), "quantity": int(p.get("quantity", 1)),
		"acknowledged": p.get("acknowledged", false) == true}
	out["original_json"] = JSON.stringify(json)
	out["signature"] = sign_text(String(out["original_json"]))
	return out


func _out(p: Dictionary) -> Dictionary:
	if not sign_purchases or p.has("signature"):
		return p.duplicate(true)
	return signed(p, package_name)


func _upsert(p: Dictionary) -> void:
	for i in owned.size():
		if String((owned[i] as Dictionary)["token"]) == String(p["token"]):
			owned[i] = p
			return
	owned.append(p)
