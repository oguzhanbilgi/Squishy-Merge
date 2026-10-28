class_name IapCatalog
extends RefCounted
## Release sprint (owner, 2026-10-20) — the ONE source of truth for the real-money products (8; owner 2026-10-28: +3 =
## 11 — `no_ads_bundle_v1`, `value_pack_v1`, `dough_jar_v1`). Pure data: no billing
## calls, no save writes, NO PRICES (the price shown is always Google Play's localized product price; if product details
## are not loaded the product is not offered). SKU strings are proposals until the owner creates them in Play Console.
##
## Kinds:
##   NON_CONSUMABLE  bought once, acknowledged, NEVER consumed; ownership comes back from Play on reinstall / another
##                   device (queryPurchases) — starter_pack_v1, remove_ads_lifetime_v1, no_ads_bundle_v1, value_pack_v1.
##   CONSUMABLE      repeatable; the purchase token is consumed only AFTER the grant is durably saved — power / dough packs.
## Contract with BillingService / Store UI / Localization: `build/release_sprint/iap/IAP_CONTRACT.md`.

enum Kind { CONSUMABLE, NON_CONSUMABLE }
enum Category { SPECIAL_OFFER, POWER_UPS, DOUGH, REMOVE_ADS }

## Feature flag for the paid store. OFF: no paid card, no buy button, no billing connection (see contract §3).
const STORE_ENABLED_DEFAULT: bool = false
## Runtime flag (BILLING, wave 4): in production ALWAYS STORE_ENABLED_DEFAULT; only tests / TEST previews turn it on.
## On: BillingService is created (`create`) and the 8 products can be offered. Off: only the legacy Starter Pack flags
## (StarterPack.billing_enabled / offer_enabled) can start the service — both default OFF as well.
## RC P1-1: the release gate reads this LOADED value too, requires this exact declaration and treats any assignment in
## scripts/ as a CODE blocker — flip STORE_ENABLED_DEFAULT (+ owner billing record) instead.
static var store_enabled: bool = STORE_ENABLED_DEFAULT

const STARTER_PACK: String = "starter_pack_v1"
const POWER_MINI: String = "power_mini_v1"
const POWER_SUPER: String = "power_super_v1"
const POWER_MEGA: String = "power_mega_v1"
const DOUGH_SMALL: String = "dough_small_v1"
const DOUGH_LARGE: String = "dough_large_v1"
const DOUGH_GIANT: String = "dough_giant_v1"
const REMOVE_ADS: String = "remove_ads_lifetime_v1"
## Owner kararı 2026-10-28: Reklamları Kaldır + 1.000 Hamur (tek seferlik; `no_ads` hakkı + Hamur). Reklamsız sahibine
## gösterilmez (aynı hak iki kez satılmaz).
const NO_ADS_BUNDLE: String = "no_ads_bundle_v1"
## Owner kararı 2026-10-28: Başlangıç Paketi teklifi alınmadan bitince AYNI pencere kuralıyla (72 saat) tek seferlik
## takip teklifi — her güçten ×6 + 1.200 Hamur (StarterPack follow-up penceresi).
const VALUE_PACK: String = "value_pack_v1"
## Owner kararı 2026-10-28: Hamur Kavanozu — oynadıkça dolan kavanozu kırar (tüketilebilir). İçerik katalogda DEĞİL,
## kavanozda: `dough` 0; verilen miktar DoughJar.break_amount(SaveManager.jar_amount()). Yalnız ≥ DoughJar.MIN_BREAK.
const DOUGH_JAR: String = "dough_jar_v1"

## Entitlement granted by a non-consumable (besides any items). "no_ads": banner + automatic interstitial OFF; rewarded
## ads the player starts on purpose stay available; consent / age rules unchanged.
const ENTITLEMENT_NO_ADS: String = "no_ads"

## Display order inside the store. `powers` = count of EACH of the 4 power-ups (PowerUp.SAVE_KEYS order); `dough` =
## Hamur; `entitlement` = "" or ENTITLEMENT_*; `offer_window` = true only for the 72 h starter offer (StarterPack).
## `name_key` / `desc_key` are translation keys (localization/store.csv, owned by the Store UI work).
const PRODUCTS: Array[Dictionary] = [
	{"id": STARTER_PACK, "kind": Kind.NON_CONSUMABLE, "category": Category.SPECIAL_OFFER, "powers": 3, "dough": 500,
		"entitlement": "", "offer_window": true, "name_key": "IAP_STARTER_PACK_NAME", "desc_key": "IAP_STARTER_PACK_DESC"},
	{"id": POWER_MINI, "kind": Kind.CONSUMABLE, "category": Category.POWER_UPS, "powers": 3, "dough": 0,
		"entitlement": "", "offer_window": false, "name_key": "IAP_POWER_MINI_NAME", "desc_key": "IAP_POWER_MINI_DESC"},
	{"id": POWER_SUPER, "kind": Kind.CONSUMABLE, "category": Category.POWER_UPS, "powers": 6, "dough": 0,
		"entitlement": "", "offer_window": false, "name_key": "IAP_POWER_SUPER_NAME", "desc_key": "IAP_POWER_SUPER_DESC"},
	{"id": POWER_MEGA, "kind": Kind.CONSUMABLE, "category": Category.POWER_UPS, "powers": 12, "dough": 0,
		"entitlement": "", "offer_window": false, "name_key": "IAP_POWER_MEGA_NAME", "desc_key": "IAP_POWER_MEGA_DESC"},
	{"id": DOUGH_SMALL, "kind": Kind.CONSUMABLE, "category": Category.DOUGH, "powers": 0, "dough": 400,
		"entitlement": "", "offer_window": false, "name_key": "IAP_DOUGH_SMALL_NAME", "desc_key": "IAP_DOUGH_SMALL_DESC"},
	{"id": DOUGH_LARGE, "kind": Kind.CONSUMABLE, "category": Category.DOUGH, "powers": 0, "dough": 1200,
		"entitlement": "", "offer_window": false, "name_key": "IAP_DOUGH_LARGE_NAME", "desc_key": "IAP_DOUGH_LARGE_DESC"},
	{"id": DOUGH_GIANT, "kind": Kind.CONSUMABLE, "category": Category.DOUGH, "powers": 0, "dough": 3000,
		"entitlement": "", "offer_window": false, "name_key": "IAP_DOUGH_GIANT_NAME", "desc_key": "IAP_DOUGH_GIANT_DESC"},
	{"id": REMOVE_ADS, "kind": Kind.NON_CONSUMABLE, "category": Category.REMOVE_ADS, "powers": 0, "dough": 0,
		"entitlement": ENTITLEMENT_NO_ADS, "offer_window": false, "name_key": "IAP_REMOVE_ADS_NAME",
		"desc_key": "IAP_REMOVE_ADS_DESC"},
	{"id": NO_ADS_BUNDLE, "kind": Kind.NON_CONSUMABLE, "category": Category.REMOVE_ADS, "powers": 0, "dough": 1000,
		"entitlement": ENTITLEMENT_NO_ADS, "offer_window": false, "name_key": "IAP_NO_ADS_BUNDLE_NAME",
		"desc_key": "IAP_NO_ADS_BUNDLE_DESC"},
	{"id": VALUE_PACK, "kind": Kind.NON_CONSUMABLE, "category": Category.SPECIAL_OFFER, "powers": 6, "dough": 1200,
		"entitlement": "", "offer_window": true, "name_key": "IAP_VALUE_PACK_NAME", "desc_key": "IAP_VALUE_PACK_DESC"},
	{"id": DOUGH_JAR, "kind": Kind.CONSUMABLE, "category": Category.DOUGH, "powers": 0, "dough": 0,
		"entitlement": "", "offer_window": false, "name_key": "IAP_DOUGH_JAR_NAME", "desc_key": "IAP_DOUGH_JAR_DESC"},
]

## Packs compared for the Shop's honest value labels (owner 2026-10-28, `value_labels`): the smallest pack of each
## category is the baseline; BEST VALUE = strictly the most units per price in its category.
const VALUE_LADDERS: Dictionary = {
	Category.POWER_UPS: [POWER_MINI, POWER_SUPER, POWER_MEGA],
	Category.DOUGH: [DOUGH_SMALL, DOUGH_LARGE, DOUGH_GIANT],
}
## A bonus % below this is not shown (rounding noise, e.g. Super vs Mini −0,5 %).
const VALUE_BONUS_MIN_PCT: int = 5


static func ids() -> Array[String]:
	var out: Array[String] = []
	for product in PRODUCTS:
		out.append(String(product["id"]))
	return out


static func find(product_id: String) -> Dictionary:
	for product in PRODUCTS:
		if String(product["id"]) == product_id:
			return product
	return {}


static func is_known(product_id: String) -> bool:
	return not find(product_id).is_empty()


static func is_consumable(product_id: String) -> bool:
	var product: Dictionary = find(product_id)
	return not product.is_empty() and int(product["kind"]) == Kind.CONSUMABLE


static func in_category(category: Category) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for product in PRODUCTS:
		if int(product["category"]) == category:
			out.append(product)
	return out


## Items granted by one purchase: {"powers": {save_key: n, ...}, "dough": n, "entitlement": ""}.
static func grant_of(product_id: String) -> Dictionary:
	var product: Dictionary = find(product_id)
	if product.is_empty():
		return {}
	var powers: Dictionary = {}
	if int(product["powers"]) > 0:
		for type in PowerUp.all():
			powers[PowerUp.SAVE_KEYS[type]] = int(product["powers"])
	return {"powers": powers, "dough": int(product["dough"]), "entitlement": String(product["entitlement"])}


## Does this product carry the `no_ads` entitlement (Remove Ads / bundle)?
static func removes_ads(product_id: String) -> bool:
	return String(find(product_id).get("entitlement", "")) == ENTITLEMENT_NO_ADS


## Every product that grants `no_ads`.
static func ad_free_ids() -> Array[String]:
	var out: Array[String] = []
	for product in PRODUCTS:
		if String(product["entitlement"]) == ENTITLEMENT_NO_ADS:
			out.append(String(product["id"]))
	return out


## Units a pack gives (for value comparison): powers × 4 power-ups, or Dough.
static func units_of(product_id: String) -> int:
	var product: Dictionary = find(product_id)
	if product.is_empty():
		return 0
	return int(product["powers"]) * PowerUp.all().size() + int(product["dough"])


## HONEST value labels (owner 2026-10-28) computed from the REAL Play prices (`price_micros`: {id: micros}; every pack must
## share the baseline's currency — `currency`: {id: code}); nothing is shown for a pack whose price is unknown. Returns
## {id: {"best": bool, "bonus_pct": int}} for ladder packs: bonus_pct = floor(((units / price) / (baseline units / price)
## − 1) × 100) against the category's smallest pack (0 when below VALUE_BONUS_MIN_PCT), best = strictly the highest units
## per price in the category (never the baseline). At the owner's USD tiers: Dough Large 1.200/$1.99 → +49 % (NOT +50 %:
## 603,0 vs 404,0 Dough per $), Giant 3.000/$3.99 → +86 % + BEST VALUE; Power Mega 48/$2.99 → +32 % + BEST VALUE, Super
## 24/$1.99 → −0,5 % (no label). Play converts prices per region: computing from the shown price keeps the label true.
static func value_labels(price_micros: Dictionary, currency: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for category: int in VALUE_LADDERS:
		var ladder: Array = VALUE_LADDERS[category]
		var base: String = String(ladder[0])
		var base_micros: int = int(price_micros.get(base, 0))
		if base_micros <= 0:
			continue
		var base_rate: float = float(units_of(base)) / float(base_micros)
		var rates: Dictionary = {}
		for id: Variant in ladder:
			var micros: int = int(price_micros.get(String(id), 0))
			if micros <= 0 or String(currency.get(String(id), "")) != String(currency.get(base, "")):
				continue
			rates[String(id)] = float(units_of(String(id))) / float(micros)
		var best_id: String = ""
		var best_rate: float = 0.0
		var tie: bool = false
		for id: String in rates:
			var rate: float = float(rates[id])
			if rate > best_rate * (1.0 + 1e-9):
				best_rate = rate
				best_id = id
				tie = false
			elif absf(rate - best_rate) <= best_rate * 1e-9:
				tie = true
		for id: String in rates:
			var pct: int = int(floor((float(rates[id]) / base_rate - 1.0) * 100.0 + 1e-6))
			out[id] = {"best": id == best_id and not tie and id != base,
				"bonus_pct": pct if pct >= VALUE_BONUS_MIN_PCT else 0}
	return out
