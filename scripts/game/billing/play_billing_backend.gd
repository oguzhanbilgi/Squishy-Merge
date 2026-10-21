class_name PlayBillingBackend
extends BillingBackend
## TASK/062 Phase 1B — resmi Godot Google Play Billing eklentisine (godot-sdk-integrations/godot-google-play-billing
## 3.3.0, Android eklenti v2 — Play Billing Library 9.1.0) bakan arka uç. Eklenti `addons/GodotGooglePlayBilling/`
## altında SABİTLİ (değiştirilmemiş upstream, SHA'lar release kapısında) ama project.godot'ta henüz ETKİN DEĞİL (owner
## dosyası — PROJECT_GODOT_CHANGE_REQUEST). Singleton yalnız Android'de, eklenti etkin bir export'ta vardır: yoksa
## `create` null döner ve hiçbir şey yapılmaz (masaüstü / testler / etkin olmayan eklenti).
##
## Eklentinin GDScript sarmalayıcısını (`class_name BillingClient extends Node`, addons/GodotGooglePlayBilling/
## BillingClient.gd) DİNAMİK yükler — sınıfa derleme zamanında referans YOK (klasör kaldırılsa da bu betik ayrışsın).
## Testler aynı yüzeyli sahte bir istemciyi `use_client` ile verir (tools/fake_billing_client.gd). Kullanılan API
## (BillingClient.gd 3.3.0 — kaynakla birebir doğrulandı):
##   yöntemler  start_connection() · end_connection() · is_ready() · query_product_details(ids, ProductType.INAPP) ·
##              query_purchases(ProductType.INAPP) · purchase(product_id) -> Dictionary · acknowledge_purchase(token) ·
##              consume_purchase(token) (yalnız tüketilebilir paketler, IAP dalgası 4)
##   sinyaller  connected · disconnected · connect_error(code, msg) · query_product_details_response(r) ·
##              query_purchases_response(r) · on_purchase_updated(r) · acknowledge_purchase_response(r) ·
##              consume_purchase_response(r)
##   yanıt      r = {response_code, debug_message, product_details | purchases | token}
##   satın alma {purchase_token, purchase_state (0 belirsiz / 1 PURCHASED / 2 PENDING), is_acknowledged, product_ids, ...}
##   ürün       {product_id, title, one_time_purchase_offer_details_list: [{formatted_price, price_amount_micros,
##              price_currency_code, offer_id, ...}]}
## Eklenti sürümü değişirse bu dosya ve PLUGIN_DOWNLOAD_REQUEST yeniden doğrulanmalı (A36 test kanalı kapısı).
## Jeton / sipariş kimliği / imza / original_json LOGLANMAZ ve kaydedilmez. RC P1-3/P1-4: `original_json` + `signature` +
## `quantity` normal biçimle BillingService'e (yalnız bellekte) gider — PurchaseVerifier imzayı ve adedi doğrular.

const SINGLETON_NAME: String = "GodotGooglePlayBilling"
const CLIENT_CLASS: String = "BillingClient"
## Sarmalayıcının beklenen yolu (sınıf adı global listede bulunamazsa).
const CLIENT_SCRIPT_FALLBACK: String = "res://addons/GodotGooglePlayBilling/BillingClient.gd"
## ProductType.INAPP (eklenti enum'u; okunamazsa 0).
const INAPP_FALLBACK: int = 0

var _client: Node = null
## YALNIZ testler: eklenti sarmalayıcısının yerine aynı yüzeyli istemci (`use_client`).
var _injected: Node = null
var _inapp: int = INAPP_FALLBACK


## Eklenti çalışıyor mu (Android'de singleton + sarmalayıcı betiği). Masaüstünde / eklentisiz derlemede false.
static func is_available() -> bool:
	return Engine.has_singleton(SINGLETON_NAME) and not client_script_path().is_empty()


static func client_script_path() -> String:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == CLIENT_CLASS:
			return String(entry.get("path", ""))
	return CLIENT_SCRIPT_FALLBACK if ResourceLoader.exists(CLIENT_SCRIPT_FALLBACK) else ""


## Eklenti yoksa null (BillingService.create da null döner → teklif hiç görünmez).
static func create() -> PlayBillingBackend:
	if not is_available():
		return null
	return PlayBillingBackend.new()


## YALNIZ testler: eklentisiz masaüstünde sarmalayıcıyla AYNI yüzeyli (yöntem / sinyal / ProductType) bir istemciyle arka
## uç kurar — eşleme (sinyal → normal biçim, yanıt kodu → sonuç) cihazsız sınanır. Üretim yolu `create()`.
static func with_client(client: Node) -> PlayBillingBackend:
	var backend := PlayBillingBackend.new()
	backend._injected = client
	return backend


func backend_name() -> String:
	return "godot-google-play-billing"


func attach(host: Node) -> void:
	if _client != null:
		return
	if _injected != null:
		_client = _injected
	else:
		var loaded: Script = load(client_script_path()) as Script
		if loaded == null:
			push_warning("PlayBillingBackend: BillingClient betiği yüklenemedi — billing kapalı.")
			return
		_client = loaded.new() as Node
	if _client == null:
		return
	_client.name = "BillingClient"
	var script: Script = _client.get_script() as Script
	var types: Variant = script.get_script_constant_map().get("ProductType") if script != null else null
	if types is Dictionary and (types as Dictionary).has("INAPP"):
		_inapp = int((types as Dictionary)["INAPP"])
	host.add_child(_client)
	_wire("connected", _on_connected)
	_wire("disconnected", _on_disconnected)
	_wire("connect_error", _on_connect_error)
	_wire("query_product_details_response", _on_details_response)
	_wire("query_purchases_response", _on_purchases_response)
	_wire("on_purchase_updated", _on_purchase_updated)
	_wire("acknowledge_purchase_response", _on_acknowledge_response)
	_wire("consume_purchase_response", _on_consume_response)


func start_connection() -> void:
	_invoke("start_connection", [])


func end_connection() -> void:
	_invoke("end_connection", [])


func is_ready() -> bool:
	return _client != null and _client.has_method("is_ready") and bool(_client.call("is_ready"))


func query_product_details(product_ids: PackedStringArray) -> void:
	_invoke("query_product_details", [product_ids, _inapp])


func launch_purchase(product_id: String) -> bool:
	if not is_ready() or not _client.has_method("purchase"):
		return false
	var result: Variant = _client.call("purchase", product_id)
	if result is Dictionary:
		var code: int = int((result as Dictionary).get("response_code", Response.OK))
		if code != Response.OK:
			# Sayfa açılamadı (ör. ITEM_ALREADY_OWNED, ürün ayrıntısı sorgusu yok): sonuç akış hatası olarak bildirilir.
			purchase_failed.emit.call_deferred(code, String((result as Dictionary).get("debug_message", "")))
	return true


func query_purchases() -> void:
	_invoke("query_purchases", [_inapp])


func acknowledge(token: String) -> void:
	_invoke("acknowledge_purchase", [token])


func consume(token: String) -> void:
	_invoke("consume_purchase", [token])


# --- Eklenti → normal biçim ----------------------------------------------------------------------------------------------

func _on_connected() -> void:
	connected.emit()


func _on_disconnected() -> void:
	disconnected.emit()


func _on_connect_error(code: int, message: String) -> void:
	connect_failed.emit(code, message)


func _on_details_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", Response.ERROR))
	if code != Response.OK:
		product_details_failed.emit(code, String(response.get("debug_message", "")))
		return
	var out: Array = []
	var list: Variant = response.get("product_details", [])
	if list is Array:
		for item: Variant in list:
			if item is Dictionary:
				out.append(normalize_detail(item))
	product_details_received.emit(out)


func _on_purchases_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", Response.ERROR))
	if code != Response.OK:
		purchases_query_failed.emit(code, String(response.get("debug_message", "")))
		return
	purchases_queried.emit(normalize_purchases(response.get("purchases", [])))


func _on_purchase_updated(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", Response.ERROR))
	if code != Response.OK:
		purchase_failed.emit(code, String(response.get("debug_message", "")))
		return
	purchases_updated.emit(normalize_purchases(response.get("purchases", [])))


func _on_acknowledge_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", Response.ERROR))
	acknowledge_finished.emit(String(response.get("token", "")), code == Response.OK, code)


func _on_consume_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", Response.ERROR))
	consume_finished.emit(String(response.get("token", "")), code == Response.OK, code)


## Eklentinin ürün ayrıntısı → normal biçim. Tek seferlik ürünün fiyatı `one_time_purchase_offer_details_list`'ten: önce
## teklifsiz (offer_id boş) temel satın alma seçeneği, yoksa ilk kayıt. Fiyat metni Play'in `formatted_price`'ı (AYNEN).
static func normalize_detail(raw: Dictionary) -> Dictionary:
	var chosen: Dictionary = {}
	var offers: Variant = raw.get("one_time_purchase_offer_details_list", [])
	if offers is Array:
		for offer: Variant in offers:
			if not offer is Dictionary:
				continue
			if chosen.is_empty() or (String((offer as Dictionary).get("offer_id", "")).is_empty()
					and not String(chosen.get("offer_id", "")).is_empty()):
				chosen = offer
	return BillingBackend.product_detail(String(raw.get("product_id", "")), String(chosen.get("formatted_price", "")),
		String(raw.get("title", "")), int(chosen.get("price_amount_micros", 0)), String(chosen.get("price_currency_code", "")))


## Eklentinin satın alma listesi → normal biçim (yalnız gerekli alanlar). Sipariş kimliği / paket adı ayrı alınmaz;
## imzalı veri (`original_json`) + `signature` + `quantity` doğrulama için taşınır (eksik adet = 1 — Play'in varsayılanı;
## sayı olmayan adet = 0 → hak reddedilir). İmza / imzalı veri metin değilse "" (doğrulama başarısız, fail-closed).
static func normalize_purchases(list: Variant) -> Array:
	var out: Array = []
	if not (list is Array):
		return out
	for item: Variant in list:
		if not item is Dictionary:
			continue
		var raw: Dictionary = item
		var ids: Array[String] = []
		var raw_ids: Variant = raw.get("product_ids", [])
		if raw_ids is Array or raw_ids is PackedStringArray:
			for id: Variant in raw_ids:
				ids.append(String(id))
		var quantity_raw: Variant = raw.get("quantity", 1)
		var quantity: int = int(quantity_raw) if (typeof(quantity_raw) == TYPE_INT or typeof(quantity_raw) == TYPE_FLOAT) else 0
		var signed_data: Variant = raw.get("original_json", "")
		var signature: Variant = raw.get("signature", "")
		out.append({"product_ids": ids, "token": String(raw.get("purchase_token", "")),
			"state": int(raw.get("purchase_state", PurchaseState.UNSPECIFIED)),
			"acknowledged": raw.get("is_acknowledged", false) == true, "quantity": quantity,
			"original_json": String(signed_data) if typeof(signed_data) == TYPE_STRING else "",
			"signature": String(signature) if typeof(signature) == TYPE_STRING else ""})
	return out


func _wire(signal_name: String, handler: Callable) -> void:
	if _client != null and _client.has_signal(signal_name):
		_client.connect(signal_name, handler)
	else:
		push_warning("PlayBillingBackend: eklentide '%s' sinyali yok — eklenti sürümünü doğrulayın." % signal_name)


func _invoke(method: String, args: Array) -> void:
	if _client == null or not _client.has_method(method):
		return
	_client.callv(method, args)
