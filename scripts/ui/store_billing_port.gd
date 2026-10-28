class_name StoreBillingPort
extends Node
## Store V4 (release sprint, 2026-10-20) — the BillingService surface the store UI talks to, exactly as written in
## `docs/monetization/IAP_CONTRACT.md` §2. The BILLING work implements the real, generalised `BillingService`; the store
## never depends on its class: `ShopScreen.set_billing(service)` accepts ANY node that `conforms()` (duck typed), so the
## real service is a drop-in and tests / previews use a double built on this class (`tools/store_billing_double.gd`, which
## drives the TEST `FakeBillingBackend`).
##
## This base class is also the "no store" implementation: nothing is available, no price, no purchase. The UI rule
## (contract §3): while `is_store_available()` is false, or a product's `price_text()` is empty, the paid sections /
## cards / buttons are HIDDEN — never a dead buy button, never an invented price.
##
## The UI NEVER grants anything: it only calls `purchase(product_id)` and renders `status()` / `owns()` /
## `purchase_updated`. Prices are Google Play's formatted strings, shown verbatim.

signal products_changed
signal purchase_updated(product_id: String, status: int)
signal entitlements_changed

## Same names, order and values as the contract's `BillingService.PurchaseStatus`.
enum PurchaseStatus { IDLE, LAUNCHING, PAYMENT_PENDING, GRANTED, SAVE_PENDING, SAVE_FAILED, CANCELLED, FAILED,
	ALREADY_OWNED, UNAVAILABLE }

## Contract methods / signals the store needs (checked by `conforms`).
const METHODS: Array[String] = ["is_store_available", "price_text", "can_purchase", "purchase", "status", "owns",
	"ads_removed", "restore", "is_offer_visible", "remaining_sec"]
const SIGNALS: Array[String] = ["products_changed", "purchase_updated", "entitlements_changed"]


## True when `service` exposes the whole contract surface (the real BillingService or a double).
static func conforms(service: Object) -> bool:
	if service == null or not is_instance_valid(service):
		return false
	for method in METHODS:
		if not service.has_method(method):
			return false
	for sig in SIGNALS:
		if not service.has_signal(sig):
			return false
	return true


## Flag ON + connected + product details loaded for at least one product.
func is_store_available() -> bool:
	return false


## Google Play's formatted, localized price — "" when details are not loaded (the product is then NOT offered).
func price_text(_product_id: String) -> String:
	return ""


func can_purchase(_product_id: String) -> bool:
	return false


## Opens Google Play's purchase sheet. false = not allowed (unavailable, in flight, owned, offer closed). At most ONE flow
## app-wide.
func purchase(_product_id: String) -> bool:
	return false


func status(_product_id: String) -> int:
	return PurchaseStatus.IDLE


func owns(_product_id: String) -> bool:
	return false


func ads_removed() -> bool:
	return false


func restore() -> void:
	pass


## Starter offer: visible (72 h window open, not owned, price loaded).
func is_offer_visible(_now: int = -1) -> bool:
	return false


## Starter offer: seconds left in the 72 h window.
func remaining_sec(_now: int = -1) -> int:
	return 0


# --- OPTIONAL surface (owner 2026-10-28; not in METHODS — the store checks `has_method`) ----------------------------------
## Value Pack follow-up offer visible (after the starter offer expired unbought, same window rules once more).
func is_value_offer_visible(_now: int = -1) -> bool:
	return false


## Play price in micros / currency (honest value labels only; 0 / "" = unknown → no label).
func price_micros(_product_id: String) -> int:
	return 0


func price_currency(_product_id: String) -> String:
	return ""


## Dough Jar amount (owner 2026-10-28; the card's fill bar).
func jar_amount() -> int:
	return 0
