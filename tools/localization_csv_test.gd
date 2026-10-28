extends Node
## Yerelleştirme CSV bütünlüğü — TÜM `res://localization/*.csv` birlikte (entegrasyon dalga 4: core / meta / store / ads).
## Headless, Main kurulmaz, kayda dokunmaz (dil yalnız bellekte değişir, sonda başlangıçtaki dile döner).
##
##   godot --headless --audio-driver Dummy --path . res://tools/localization_csv_test.tscn
##
## Bölümler:
##   A pozitif kontrol  denetleyici sahte satırlarda yinelenen anahtarı, boş en / tr'yi ve yanlış dosyadaki öneki YAKALAR
##   B bütünlük         her CSV başlığı `keys,en,tr`; bir anahtar TÜM CSV'lerde yalnız BİR kez; boş en / tr yok;
##                      en / tr yer tutucuları aynı sırada
##   C sahiplik         alan önekleri sahibinin dosyasında (NAV_ / HOME_ → core.csv, SHOP_ / IAP_ → store.csv,
##                      AD_ → ads.csv, grup B önekleri → meta.csv) — paylaşılan kelime ikinci kez tanımlanmaz
##   D yükleme          her CSV'nin en + tr çevirisi kayıtlı; her anahtar CSV'deki metne çözülür (yeniden içe aktarma
##                      gerekmiyor)
##   E reklam notları   MonetizationManager.NOTE_* anahtar; en / tr farklı, Türkçe metin onaylı kopya
##   F ham anahtar yok  `scripts/` içindeki her anahtar biçimli literal ("SHOP_BUY", "TUT_..."; bilinen önek) bir CSV'de
##                      var; dinamik aileler (8 ücretli ürün ad / açıklama, her parça adı, nadirlik, tier, başarım,
##                      unvan) iki dilde de anahtarın kendisine düşmüyor — ekranda ham anahtar görünmez

const CSV_DIR: String = "res://localization/"
const HEADER: PackedStringArray = ["keys", "en", "tr"]
## Owner 2026-10-28: further language columns after `keys,en,tr` (all or none, in this order).
const EXTRA_LANGUAGES: PackedStringArray = ["es", "de", "fr", "it", "id"]
## Önek → sahibin dosyası (IAP_CONTRACT §5 / §6; nav + Ana Sayfa ekranın sahibi LOC → core.csv).
const OWNERS: Dictionary = {
	"NAV_": "core.csv", "HOME_": "core.csv",
	"SHOP_": "store.csv", "IAP_": "store.csv",
	"AD_": "ads.csv",
	"COLL_": "meta.csv", "PROF_": "meta.csv", "ACH_": "meta.csv", "TITLE_": "meta.csv", "MIS_": "meta.csv",
	"CHEST_": "meta.csv", "CHAL_": "meta.csv", "BADGE_": "meta.csv",
}
## Reklam notlarının onaylı Türkçe kopyası (ads.csv'ye taşınmadan önceki sabitler — metin değişmedi).
const AD_NOTES_TR: Dictionary = {
	"AD_NOTE_PREPARING": "Reklam hazırlanıyor…",
	"AD_NOTE_UNAVAILABLE": "Reklam şu anda kullanılamıyor.",
	"AD_NOTE_SHOWING": "Reklam gösteriliyor…",
	"AD_NOTE_NOT_EARNED": "Ödül için reklamın tamamını izlemen gerekiyor.",
	"AD_NOTE_SHOW_FAILED": "Reklam gösterilemedi, tekrar dene.",
	"AD_NOTE_NO_BACKEND": "Ödüllü reklam bu cihazda kullanılamıyor.",
}

var _fails: int = 0
var _checks: int = 0


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	var locale_before: String = Localization.current()
	Localization.ensure_loaded()
	_a_positive_control()
	var files: Dictionary = _read_all()
	_b_integrity(files)
	_c_ownership(files)
	_d_loaded(files)
	_e_ad_notes()
	_f_no_raw_keys(files)
	Localization.apply(locale_before, false)
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# --- A) Pozitif kontrol --------------------------------------------------------------------------

func _a_positive_control() -> void:
	print("-- A: denetleyici hatayı yakalıyor (sahte satırlar)")
	var fake: Dictionary = {
		"core.csv": {"header": HEADER, "rows": [["NAV_HOME", "HOME", "ANA SAYFA"], ["UI_X", "X", ""]]},
		"store.csv": {"header": HEADER, "rows": [["NAV_HOME", "HOME", "ANA SAYFA"], ["HOME_DAILY", "DAILY", "GÜNLÜK"],
			["SHOP_Y", "", "Y"]]},
	}
	var report: Dictionary = _audit(fake)
	_c("A: yinelenen anahtar yakalandı (NAV_HOME iki dosyada)", (report["duplicates"] as Array).has("NAV_HOME"))
	_c("A: boş tr yakalandı (UI_X)", (report["empty_tr"] as Array).has("UI_X"))
	_c("A: boş en yakalandı (SHOP_Y)", (report["empty_en"] as Array).has("SHOP_Y"))
	_c("A: yanlış dosyadaki önek yakalandı (store.csv:HOME_DAILY)",
		(report["misplaced"] as Array).has("store.csv:HOME_DAILY"))
	var clean: Dictionary = _audit({"core.csv": {"header": HEADER, "rows": [["NAV_HOME", "HOME", "ANA SAYFA"]]}})
	_c("A: temiz örnekte hata yok", _issues(clean) == 0)


# --- B) Bütünlük ---------------------------------------------------------------------------------

func _b_integrity(files: Dictionary) -> void:
	print("-- B: tüm CSV'ler birlikte")
	var names: Array = files.keys()
	names.sort()
	var total: int = 0
	for name: String in names:
		total += (files[name]["rows"] as Array).size()
	print("   CSV: %s · %d anahtar" % [", ".join(PackedStringArray(names)), total])
	_c("B: core / meta / store / ads CSV'leri var (%s)" % str(names),
		names.has("core.csv") and names.has("meta.csv") and names.has("store.csv") and names.has("ads.csv"))
	var report: Dictionary = _audit(files)
	_c("B: her başlık keys,en,tr %s" % str(report["bad_header"]), (report["bad_header"] as Array).is_empty())
	_c("B: anahtar tüm CSV'lerde tek tanım %s" % str(report["duplicates"]), (report["duplicates"] as Array).is_empty())
	_c("B: boş en yok %s" % str(report["empty_en"]), (report["empty_en"] as Array).is_empty())
	_c("B: boş tr yok %s" % str(report["empty_tr"]), (report["empty_tr"] as Array).is_empty())
	_c("B: es / de / fr / it / id sütunlarında boş metin yok %s" % str(report["empty_other"]),
		(report["empty_other"] as Array).is_empty())
	_c("B: en / tr yer tutucuları aynı sırada %s" % str(report["placeholders"]),
		(report["placeholders"] as Array).is_empty())


# --- C) Sahiplik ---------------------------------------------------------------------------------

func _c_ownership(files: Dictionary) -> void:
	print("-- C: önek sahibin dosyasında")
	var report: Dictionary = _audit(files)
	_c("C: NAV_ / HOME_ yalnız core.csv, SHOP_ / IAP_ yalnız store.csv, AD_ yalnız ads.csv, grup B meta.csv %s"
		% str(report["misplaced"]), (report["misplaced"] as Array).is_empty())


# --- D) Yükleme ----------------------------------------------------------------------------------

func _d_loaded(files: Dictionary) -> void:
	print("-- D: çeviriler kayıtlı ve CSV ile aynı")
	var paths: PackedStringArray = Localization.loaded_paths()
	var missing: Array[String] = []
	var stale: Array[String] = []
	for name: String in files:
		var base: String = name.trim_suffix(".csv")
		for locale: String in ["en", "tr"]:
			if not paths.has(CSV_DIR + "%s.%s.translation" % [base, locale]):
				missing.append("%s.%s" % [base, locale])
		for row: Array in files[name]["rows"]:
			var key: String = row[0]
			if Localization.text_in("en", key) != String(row[1]).c_unescape() \
					or Localization.text_in("tr", key) != String(row[2]).c_unescape():
				stale.append("%s:%s" % [name, key])
	_c("D: her CSV'nin en + tr çevirisi kayıtlı %s" % str(missing), missing.is_empty())
	_c("D: her anahtar CSV metnine çözülüyor %s" % str(stale.slice(0, 8)), stale.is_empty())


# --- E) Reklam notları ---------------------------------------------------------------------------

func _e_ad_notes() -> void:
	print("-- E: reklam notları ads.csv'de")
	var keys: Array[String] = [MonetizationManager.NOTE_PREPARING, MonetizationManager.NOTE_UNAVAILABLE,
		MonetizationManager.NOTE_SHOWING, MonetizationManager.NOTE_NOT_EARNED, MonetizationManager.NOTE_SHOW_FAILED,
		MonetizationManager.NOTE_NO_BACKEND]
	var bad: Array[String] = []
	for key: String in keys:
		if not AD_NOTES_TR.has(key):
			bad.append(key + ":anahtar değil")
			continue
		Localization.apply("tr", false)
		var tr_text: String = Localization.t(key)
		Localization.apply("en", false)
		var en_text: String = Localization.t(key)
		if tr_text != String(AD_NOTES_TR[key]) or en_text == key or en_text == tr_text:
			bad.append("%s en=%s tr=%s" % [key, en_text, tr_text])
	_c("E: 6 not anahtarı (AD_NOTE_*), en İngilizce, tr onaylı kopya %s" % str(bad), bad.is_empty())
	var m: MonetizationManager = MonetizationManager.new()
	Localization.apply("en", false)
	var en_note: String = m.rewarded_note()
	Localization.apply("tr", false)
	var tr_note: String = m.rewarded_note()
	m.free()
	_c("E: arka uçsuz yönetici notu uygulanan dilde (en '%s' / tr '%s')" % [en_note, tr_note],
		en_note == Localization.text_in("en", MonetizationManager.NOTE_NO_BACKEND)
		and tr_note == String(AD_NOTES_TR["AD_NOTE_NO_BACKEND"]))


# --- F) Ham anahtar yok --------------------------------------------------------------------------

func _f_no_raw_keys(files: Dictionary) -> void:
	print("-- F: koddaki her anahtar CSV'de, dinamik aileler çözülüyor")
	var known: Dictionary = {}
	var prefixes: Dictionary = {}
	for name: String in files:
		for row: Array in files[name]["rows"]:
			known[String(row[0])] = true
			prefixes[String(row[0]).get_slice("_", 0) + "_"] = true
	var re_key: RegEx = RegEx.create_from_string("\"([A-Z][A-Z0-9]*_[A-Z0-9_]*[A-Z0-9])\"")
	var paths: PackedStringArray = []
	_gd_files("res://scripts/", paths)
	var missing: Array[String] = []
	var seen: int = 0
	for path: String in paths:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			if lines[i].strip_edges().begins_with("#"):
				continue
			for m: RegExMatch in re_key.search_all(lines[i]):
				var key: String = m.get_string(1)
				if not prefixes.has(key.get_slice("_", 0) + "_"):
					continue
				seen += 1
				if not known.has(key):
					missing.append("%s:%d %s" % [path.get_file(), i + 1, key])
	_c("F: pozitif kontrol: desen anahtarı bulur, bilinmeyeni yakalar", re_key.search("t(\"SHOP_BUY\")") != null
		and not known.has("SHOP_NOT_A_KEY_X") and known.has("SHOP_BUY"))
	_c("F: koddaki %d anahtar literalinin hepsi bir CSV'de %s" % [seen, str(missing.slice(0, 8))],
		seen > 200 and missing.is_empty())
	var raw: Array[String] = []
	for locale: String in ["en", "tr"]:
		Localization.apply(locale, false)
		var texts: Dictionary = {}
		for id: String in IapCatalog.ids():
			texts["%s name" % id] = StoreText.product_name(id)
			texts["%s desc" % id] = StoreText.product_desc(id)
		for skin: SkinData in SkinLibrary.all():
			texts[String(skin.id)] = skin.title() if Localization.has_key(skin.name_key()) else skin.name_key()
		for rarity: int in [SkinData.Rarity.COMMON, SkinData.Rarity.RARE, SkinData.Rarity.EPIC, SkinData.Rarity.LEGENDARY]:
			texts["rarity %d" % rarity] = SkinData.rarity_display_name(rarity as SkinData.Rarity)
		for tier in range(1, TierConfig.TIERS.size() + 1):
			texts["tier %d" % tier] = TierConfig.tier_name(tier)
		for id: StringName in AchievementCatalog.ids():
			texts["ach %s" % id] = AchievementCatalog.achievement_name(id)
			texts["ach %s desc" % id] = AchievementCatalog.achievement_description(id)
		for entry: Dictionary in AchievementCatalog.TITLES:
			texts["title %s" % entry["id"]] = AchievementCatalog.title_name(entry["id"])
		for label: String in texts:
			var text: String = String(texts[label])
			if text.is_empty() or known.has(text) or RegEx.create_from_string("^[A-Z][A-Z0-9]*_[A-Z0-9_]+$").search(text) != null:
				raw.append("%s:%s=%s" % [locale, label, text])
	_c("F: %d ürün (ad + açıklama; 8 + owner 2026-10-28 eklemeleri), %d parça, 4 nadirlik, %d tier, başarım + unvan adları iki dilde çevrili (ham anahtar yok) %s"
		% [IapCatalog.ids().size(), SkinLibrary.all().size(), TierConfig.TIERS.size(), str(raw.slice(0, 8))],
		IapCatalog.ids().size() >= 8 and raw.is_empty())


func _gd_files(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			out.append(dir_path.path_join(file))
	for sub: String in dir.get_directories():
		_gd_files(dir_path.path_join(sub), out)


# --- Denetleyici ---------------------------------------------------------------------------------

## files: { "x.csv": {"header": PackedStringArray, "rows": [[key, en, tr], ...]} } → sorun listeleri.
func _audit(files: Dictionary) -> Dictionary:
	var report: Dictionary = {"bad_header": [], "duplicates": [], "empty_en": [], "empty_tr": [], "empty_other": [], "placeholders": [],
		"misplaced": []}
	var re_fmt: RegEx = RegEx.create_from_string("%[-0-9.]*[dsfx%]")
	var seen: Dictionary = {}
	var names: Array = files.keys()
	names.sort()
	for name: String in names:
		var header: PackedStringArray = files[name]["header"]
		if header != HEADER and header != HEADER + EXTRA_LANGUAGES:
			report["bad_header"].append("%s:%s" % [name, ",".join(header)])
		for row: Array in files[name]["rows"]:
			var key: String = row[0]
			if seen.has(key):
				if not (report["duplicates"] as Array).has(key):
					report["duplicates"].append(key)
			seen[key] = name
			if String(row[1]).strip_edges().is_empty():
				report["empty_en"].append(key)
			if String(row[2]).strip_edges().is_empty():
				report["empty_tr"].append(key)
			var fmt_en: Array = re_fmt.search_all(row[1]).map(func(x: RegExMatch) -> String: return x.get_string())
			var fmt_tr: Array = re_fmt.search_all(row[2]).map(func(x: RegExMatch) -> String: return x.get_string())
			if fmt_en != fmt_tr:
				report["placeholders"].append(key)
			for column: int in range(3, row.size()):   # extra languages: never empty, same %d / %s as en
				var text: String = String(row[column])
				var fmt: Array = re_fmt.search_all(text).map(func(x: RegExMatch) -> String: return x.get_string())
				if text.strip_edges().is_empty():
					report["empty_other"].append("%s:%s" % [EXTRA_LANGUAGES[column - 3], key])
				elif fmt != fmt_en and not (report["placeholders"] as Array).has(key):
					report["placeholders"].append(key)
			for prefix: String in OWNERS:
				if key.begins_with(prefix) and String(OWNERS[prefix]) != name:
					report["misplaced"].append("%s:%s" % [name, key])
	return report


func _issues(report: Dictionary) -> int:
	var n: int = 0
	for list: Variant in report.values():
		n += (list as Array).size()
	return n


func _read_all() -> Dictionary:
	var out: Dictionary = {}
	var dir: DirAccess = DirAccess.open(CSV_DIR)
	if dir == null:
		return out
	for name: String in dir.get_files():
		if not name.ends_with(".csv"):
			continue
		var file: FileAccess = FileAccess.open(CSV_DIR + name, FileAccess.READ)
		if file == null:
			continue
		var header: PackedStringArray = file.get_csv_line()
		var en: int = header.find("en")
		var tr_col: int = header.find("tr")
		var rows: Array = []
		while not file.eof_reached():
			var line: PackedStringArray = file.get_csv_line()
			if line.size() < 2 or line[0].strip_edges().is_empty():
				continue
			var row: Array = [line[0], line[en] if en >= 0 and en < line.size() else "",
				line[tr_col] if tr_col >= 0 and tr_col < line.size() else ""]
			for code: String in EXTRA_LANGUAGES:
				var column: int = header.find(code)
				if column >= 0:
					row.append(line[column] if column < line.size() else "")
			rows.append(row)
		out[name] = {"header": header, "rows": rows}
	return out
