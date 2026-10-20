class_name StoreText
extends RefCounted
## Store V4 — every user-facing store / shop string goes through a translation key in `localization/store.csv`
## (`SHOP_*` / `IAP_*`, columns keys,en,tr). `Localization` (LOC, scripts/i18n) registers every CSV translation at
## startup and owns the locale; `t()` is `Localization.t` (English fallback, then the key). Pure helpers, no state.
## Screens re-label on NOTIFICATION_TRANSLATION_CHANGED (sent by `TranslationServer.set_locale`, which
## `Localization.apply` calls).


static func t(key: String) -> String:
	return Localization.t(key)


## Format pattern from `key` that must contain `placeholder` ("%d", "%s"); a translation without it (or a missing one,
## i.e. the bare key) degrades to the bare placeholder — the value still shows and `%` never raises a format error.
static func pattern(key: String, placeholder: String) -> String:
	var text: String = t(key)
	return text if text.contains(placeholder) else placeholder


## Product name / description from `IapCatalog` (name_key / desc_key).
static func product_name(product_id: String) -> String:
	var product: Dictionary = IapCatalog.find(product_id)
	return t(String(product.get("name_key", ""))) if not product.is_empty() else ""


static func product_desc(product_id: String) -> String:
	var product: Dictionary = IapCatalog.find(product_id)
	return t(String(product.get("desc_key", ""))) if not product.is_empty() else ""


## Starter offer countdown: > 24 h "2d 5h" / "2G 5S" (IAP_TIMER_DAYS), otherwise "05:12:09" (same rule as
## `StarterPack.format_remaining`, localized day / hour letters).
static func remaining(sec: int) -> String:
	var s: int = maxi(sec, 0)
	if s > 86400:
		var fmt: String = t("IAP_TIMER_DAYS")
		if fmt.count("%d") != 2:
			fmt = "%d %d"
		return fmt % [s / 86400, (s % 86400) / 3600]
	return "%02d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]


## Dough amount with the game's thousands separator (GameplayHud).
static func amount(value: int) -> String:
	return GameplayHud._thousands(value)


## Tag shown on a product card: one-time (starter) / lifetime (entitlement) / none (consumables).
static func tag_key(product_id: String) -> String:
	var product: Dictionary = IapCatalog.find(product_id)
	if product.is_empty() or IapCatalog.is_consumable(product_id):
		return ""
	return "IAP_TAG_LIFETIME" if not String(product.get("entitlement", "")).is_empty() else "IAP_TAG_ONE_TIME"
