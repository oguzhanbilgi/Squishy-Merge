extends Node
## TASK/062 Phase 1B — resmi eklentinin `BillingClient` (addons/GodotGooglePlayBilling/BillingClient.gd, 3.3.0)
## sarmalayıcısıyla AYNI yüzey: sinyal adları / imzaları, yöntem adları, ProductType / PurchaseState enum değerleri. Yalnız
## testler — çağrıları kaydeder; yanıtları test eklentinin sözlük biçimiyle (`response_code`, `purchases`, ...) yayar.
## Yüzey uyumu billing_plugin_test'te gerçek BillingClient.gd'ye karşı denetlenir.

signal connected
signal disconnected
signal connect_error(response_code: int, debug_message: String)
signal query_product_details_response(response: Dictionary)
signal query_purchases_response(response: Dictionary)
signal on_purchase_updated(response: Dictionary)
signal consume_purchase_response(response: Dictionary)
signal acknowledge_purchase_response(response: Dictionary)

enum ProductType { INAPP, SUBS }
enum PurchaseState { UNSPECIFIED_STATE, PURCHASED, PENDING }

var ready_flag: bool = false
## Bir sonraki purchase() dönüşü (eklenti: launchBillingFlow sonucu).
var purchase_result: Dictionary = {"response_code": 0, "debug_message": ""}
var calls: Array = []


func start_connection() -> void:
	calls.append(["start_connection"])


func end_connection() -> void:
	calls.append(["end_connection"])
	ready_flag = false


func is_ready() -> bool:
	return ready_flag


func get_connection_state() -> int:
	return 2 if ready_flag else 0


func query_product_details(product_list: PackedStringArray, product_type: ProductType) -> void:
	calls.append(["query_product_details", product_list, int(product_type)])


func query_purchases(product_type: ProductType, include_suspended_subs: bool = false) -> void:
	calls.append(["query_purchases", int(product_type), include_suspended_subs])


func purchase(product_id: String, purchase_option_id: String = "", offer_id: String = "",
		is_offer_personalized: bool = false) -> Dictionary:
	calls.append(["purchase", product_id, purchase_option_id, offer_id, is_offer_personalized])
	return purchase_result.duplicate()


func consume_purchase(purchase_token: String) -> void:
	calls.append(["consume_purchase", purchase_token])


func acknowledge_purchase(purchase_token: String) -> void:
	calls.append(["acknowledge_purchase", purchase_token])


func names() -> Array:
	var out: Array = []
	for c: Array in calls:
		out.append(c[0])
	return out


func last(method: String) -> Array:
	for i in range(calls.size() - 1, -1, -1):
		if (calls[i] as Array)[0] == method:
			return calls[i]
	return []


func count(method: String) -> int:
	return names().count(method)
