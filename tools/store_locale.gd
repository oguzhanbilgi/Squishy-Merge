extends RefCounted
## Store V4 tests / shots only — thin wrapper over the LOC infrastructure (`Localization`, scripts/i18n): makes sure the
## translations are registered (the loader registers every `res://localization/*.translation`, store.csv included) and
## applies a locale WITHOUT saving it. Runtime code never calls this.

const FILES: Array[String] = ["res://localization/store.en.translation", "res://localization/store.tr.translation"]


## Returns how many of store.csv's translation files are registered (2 expected; 0 = project not imported).
static func register() -> int:
	Localization.ensure_loaded()
	var count: int = 0
	for path in FILES:
		if Localization.loaded_paths().has(path):
			count += 1
	return count


## Applies `locale` (not saved): TranslationServer locale + `Localization` state (upper-casing) + `locale_changed`.
static func use(locale: String) -> void:
	Localization.apply(locale)
