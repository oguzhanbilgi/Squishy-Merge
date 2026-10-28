extends StoreBillingPort
## Store V4 — TEST double of the generalised BillingService (IAP_CONTRACT §2) for store tests, previews and shots. NO real
## Play / network / money. Purchases run through the existing TEST `FakeBillingBackend` (launch → `launch_calls`,
## `complete_purchase` / `fail_purchase` → the same backend signals the real service consumes), so the double follows
## the contract's observable behaviour:
##   - available = flag ON (`store_enabled`) + connected + ≥ 1 product detail; price "" → not offered
##   - at most ONE flow in flight app-wide (`purchase` returns false while one is LAUNCHING) → double tap = one launch
##   - non-consumables owned → not purchasable; starter only while `offer_open`
##   - PURCHASED → GRANTED (no save here — grant / save / ledger are the real service's job), PENDING → PAYMENT_PENDING,
##     USER_CANCELED → CANCELLED, ITEM_ALREADY_OWNED → ALREADY_OWNED, other errors → FAILED
## States the double cannot produce from Play (SAVE_PENDING / SAVE_FAILED / UNAVAILABLE) are injected with `force()`.
## Prices are whatever the test passes (`connect_store`) — tests / shots use clearly fake "TEST …" strings.

var backend: FakeBillingBackend = FakeBillingBackend.new()
## Feature flag as the service would see it (IapCatalog.STORE_ENABLED_DEFAULT is false in production).
var store_enabled: bool = true
var offer_open: bool = true
var offer_remaining: int = 71 * 3600 + 58 * 60
## Owner 2026-10-28: Value Pack follow-up offer open (tests / shots set it).
var value_offer_open: bool = false
## Owner 2026-10-28: Dough Jar amount the double reports (tests / shots set it; the real service reads SaveManager).
var jar_value: int = 0
## {product_id: micros} / currency for honest value labels (empty = unknown → no label).
var micros: Dictionary = {}
var currency_code: String = "USD"
var _connected: bool = false
var _prices: Dictionary = {}
var _status: Dictionary = {}
var _owned: Dictionary = {}
var _in_flight: String = ""


func _init() -> void:
	name = "StoreBillingDouble"
	backend.connected.connect(func() -> void:
		_connected = true
		products_changed.emit())
	backend.disconnected.connect(func() -> void:
		_connected = false
		_in_flight = ""
		products_changed.emit())
	backend.product_details_received.connect(_on_details)
	backend.purchases_updated.connect(_on_purchases)
	backend.purchase_failed.connect(_on_failed)


## Connect + load details: `prices` = {product_id: formatted TEST price}; missing ids = not offered.
func connect_store(prices: Dictionary) -> void:
	backend.complete_connection(true)
	var list: Array = []
	for id: String in prices:
		list.append(BillingBackend.product_detail(id, String(prices[id])))
	backend.emit_details(list)


func disconnect_store() -> void:
	backend.drop_connection()


func set_owned(product_id: String, value: bool) -> void:
	if value:
		_owned[product_id] = true
	else:
		_owned.erase(product_id)
	entitlements_changed.emit()


## Injects a status the double cannot derive from Play (SAVE_PENDING / SAVE_FAILED / UNAVAILABLE / …) and emits it.
func force(product_id: String, value: int) -> void:
	_status[product_id] = value
	if product_id == _in_flight and value != PurchaseStatus.LAUNCHING:
		_in_flight = ""
	purchase_updated.emit(product_id, value)


func in_flight() -> String:
	return _in_flight


# --- Contract surface ----------------------------------------------------------------------------------------------------

func is_store_available() -> bool:
	return store_enabled and _connected and not _prices.is_empty()


func price_text(product_id: String) -> String:
	return String(_prices.get(product_id, "")) if is_store_available() else ""


func can_purchase(product_id: String) -> bool:
	if not is_store_available() or price_text(product_id).is_empty() or not _in_flight.is_empty():
		return false
	if not IapCatalog.is_consumable(product_id) and owns(product_id):
		return false
	if int(_status.get(product_id, PurchaseStatus.IDLE)) == PurchaseStatus.PAYMENT_PENDING:
		return false
	if product_id == IapCatalog.STARTER_PACK and not offer_open:
		return false
	if IapCatalog.removes_ads(product_id) and ads_removed():
		return false
	if product_id == IapCatalog.VALUE_PACK and not value_offer_open:
		return false
	if product_id == IapCatalog.DOUGH_JAR and not DoughJar.can_break(jar_value):
		return false
	return true


func purchase(product_id: String) -> bool:
	if not can_purchase(product_id):
		return false
	if not backend.launch_purchase(product_id):
		return false
	_in_flight = product_id
	_status[product_id] = PurchaseStatus.LAUNCHING
	purchase_updated.emit(product_id, PurchaseStatus.LAUNCHING)
	return true


func status(product_id: String) -> int:
	return int(_status.get(product_id, PurchaseStatus.IDLE))


func owns(product_id: String) -> bool:
	return _owned.has(product_id)


func ads_removed() -> bool:
	for id: String in IapCatalog.ad_free_ids():
		if owns(id):
			return true
	return false


func restore() -> void:
	backend.query_purchases()


func is_offer_visible(_now: int = -1) -> bool:
	return (is_store_available() and offer_open and offer_remaining > 0
		and not price_text(IapCatalog.STARTER_PACK).is_empty() and not owns(IapCatalog.STARTER_PACK))


func remaining_sec(_now: int = -1) -> int:
	return offer_remaining if offer_open else 0


func is_value_offer_visible(_now: int = -1) -> bool:
	return (is_store_available() and value_offer_open and not price_text(IapCatalog.VALUE_PACK).is_empty()
		and not owns(IapCatalog.VALUE_PACK))


func jar_amount() -> int:
	return jar_value


func price_micros(product_id: String) -> int:
	return int(micros.get(product_id, 0)) if is_store_available() else 0


func price_currency(product_id: String) -> String:
	return currency_code if micros.has(product_id) else ""


# --- Backend → status ----------------------------------------------------------------------------------------------------

func _on_details(list: Array) -> void:
	_prices.clear()
	for item: Variant in list:
		if item is Dictionary and not String((item as Dictionary).get("formatted_price", "")).is_empty():
			_prices[String((item as Dictionary)["product_id"])] = String((item as Dictionary)["formatted_price"])
	products_changed.emit()


func _on_purchases(list: Array) -> void:
	_in_flight = ""
	for raw: Variant in list:
		var p: Dictionary = raw
		for id: String in p["product_ids"]:
			match int(p["state"]):
				BillingBackend.PurchaseState.PURCHASED:
					if not IapCatalog.is_consumable(id):
						_owned[id] = true
					_status[id] = PurchaseStatus.GRANTED
					purchase_updated.emit(id, PurchaseStatus.GRANTED)
					if not IapCatalog.is_consumable(id):
						entitlements_changed.emit()
				BillingBackend.PurchaseState.PENDING:
					_status[id] = PurchaseStatus.PAYMENT_PENDING
					purchase_updated.emit(id, PurchaseStatus.PAYMENT_PENDING)


func _on_failed(code: int, _message: String) -> void:
	var id: String = _in_flight
	_in_flight = ""
	if id.is_empty():
		return
	var value: int = PurchaseStatus.FAILED
	match code:
		BillingBackend.Response.USER_CANCELED:
			value = PurchaseStatus.CANCELLED
		BillingBackend.Response.ITEM_ALREADY_OWNED:
			value = PurchaseStatus.ALREADY_OWNED
			if not IapCatalog.is_consumable(id):
				_owned[id] = true
	_status[id] = value
	purchase_updated.emit(id, value)
