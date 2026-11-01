extends RefCounted
## Ayarlar → Lisanslar penceresinin metin kaynağı (owner 2026-11-01, lansman öncesi denetim açığı: oyunda açık kaynak
## lisansı / emeği geçenler görünümü yoktu).
##
## Motorun kendi bildirimleri ÇALIŞMA ANINDA motordan okunur (gömülü kopya yok, sürümle birlikte kendiliğinden doğru):
##   `Engine.get_license_text()`    Godot Engine telif + MIT (Expat) metni
##   `Engine.get_copyright_info()`  üçüncü taraf bileşenler (FreeType, Mbed TLS, HarfBuzz, ...) — ad, telif, lisans kimliği
##   `Engine.get_license_info()`    lisans kimliği → tam metin (Expat, OFL-1.1, CC0-1.0, Apache-2.0, ...)
## Bu dosyadaki sabitler yalnız OYUNA ait olanlar: fontlar, Android eklentileri, görsel / ses paketleri. Kaynakları:
## `assets/fonts/CREDITS.md` + `OFL-*.txt` (ilk satırlar birebir), `addons/AdmobPlugin/LICENSE`,
## `addons/GodotGooglePlayBilling/LICENSE`, `assets/visual/CREDITS.md`, `assets/audio/CREDITS.md`. `*.md` / `*.txt`
## dosyaları dışa aktarılmadığı için (preset exclude_filter / yalnız kaynaklar) metin burada kodda duruyor.
## Lisans kimlikleri motorun `get_license_info()` anahtarlarıyla aynı yazılır (Expat = MIT, OFL-1.1, CC0-1.0) — tam metin
## pencerenin "Lisans metinleri" bölümünde motordan gelir; ticari EULA'ların (LayerLab / Sonniss) metni yok, adı yazılır.
##
## Metinler bilerek çevrilmez (özel ad / yasal kimlik); bölüm başlıkları ve "Lisans: %s" etiketi core.csv'de (SET_LIC_*).

## Godot Engine'in kendisi bölüm 1'de (`get_license_text`) gösterilir; bileşen listesinde tekrarlanmaz.
const ENGINE_COMPONENT: String = "Godot Engine"  # i18n-ok: özel ad

const FONTS: Array[Dictionary] = [
	{"name": "Baloo 2", "copyright": ["2019 The Baloo 2 Project Authors (https://github.com/EkType/Baloo2)"], "license": "OFL-1.1"},  # i18n-ok: özel ad / telif
	{"name": "Nunito", "copyright": ["2014 The Nunito Project Authors (https://github.com/googlefonts/nunito)"], "license": "OFL-1.1"},  # i18n-ok: özel ad / telif
]

const PLUGINS: Array[Dictionary] = [
	{"name": "Godot AdMob Plugin", "copyright": ["2025 Cengiz (https://github.com/cengiz-pz) and Godot Engine Community SDK Integrations"], "license": "Expat"},  # i18n-ok: özel ad / telif
	{"name": "Godot Google Play Billing", "copyright": ["2020 Godot Engine contributors"], "license": "Expat"},  # i18n-ok: özel ad / telif
	{"name": "Godot In-app Review Plugin", "copyright": ["2024-present Cengiz (https://github.com/cengiz-pz)"], "license": "Expat"},  # i18n-ok: özel ad / telif
]

const ASSETS: Array[Dictionary] = [
	{"name": "Kenney: Particle Pack, Impact Sounds, Interface Sounds, Music Jingles", "copyright": ["Kenney (www.kenney.nl)"], "license": "CC0-1.0"},  # i18n-ok: özel ad / telif
	{"name": "LayerLab: GUI Pro - Casual Game", "copyright": ["LayerLab"], "license": "Unity Asset Store EULA"},  # i18n-ok: özel ad / telif
	{"name": "Sonniss: #GameAudioGDC 2026 Bundle", "copyright": ["Cinematic Sound Design", "Sonic Bat", "Epic Stock Media"], "license": "Sonniss Royalty-Free EULA"},  # i18n-ok: özel ad / telif
]

const COPYRIGHT_MARK: String = "© "  # i18n-ok: sembol


## Bir girdinin metni: ad, "© ..." satırları, "Lisans: X". `license_fmt` çevrilmiş "Lisans: %s" kalıbı.
static func entry_text(entry: Dictionary, license_fmt: String) -> String:
	var lines: PackedStringArray = [String(entry.get("name", ""))]
	for holder: Variant in entry.get("copyright", []):
		lines.append(COPYRIGHT_MARK + String(holder))
	var license: String = String(entry.get("license", ""))
	if not license.is_empty():
		lines.append(license_fmt % license)
	return "\n".join(lines)


## Motorun üçüncü taraf bileşenleri (Godot Engine hariç), `entry_text` biçimine çevrilmiş. Birden çok parçalı
## bileşende her parçanın telifi + lisansı sırayla; aynı satır art arda tekrarlanmaz.
static func engine_components() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for component: Dictionary in Engine.get_copyright_info():
		var name: String = String(component.get("name", ""))
		if name == ENGINE_COMPONENT:
			continue
		var holders: PackedStringArray = []
		var licenses: PackedStringArray = []
		for part: Dictionary in component.get("parts", []):
			for holder: Variant in part.get("copyright", []):
				if not holders.has(String(holder)):
					holders.append(String(holder))
			var license: String = String(part.get("license", ""))
			if not license.is_empty() and not licenses.has(license):
				licenses.append(license)
		out.append({"name": name, "copyright": holders, "license": ", ".join(licenses)})
	return out


## Lisans kimliği → tam metin, kimliğe göre sıralı (motorun dahil ettiği bütün lisanslar).
static func license_texts() -> Array[Dictionary]:
	var info: Dictionary = Engine.get_license_info()
	var keys: Array = info.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for key: Variant in keys:
		out.append({"id": String(key), "text": reflow(String(info[key]))})
	return out


## Motor metinleri ~80 sütunda elle kırılmış: dar pencerede her satırın sonu tek kelimelik yetim satır bırakıyordu.
## Paragraf içindeki tek satır sonları boşluğa çevrilir (YALNIZ boşluk değişir, kelime değişmez); boş satır (paragraf),
## girintili / madde ("-", "*", "1.", "(a)") ya da "====" ile başlayan satırlar korunur.
static func reflow(text: String) -> String:
	var lines: PackedStringArray = text.strip_edges().replace("\r\n", "\n").split("\n")
	var out: String = ""
	# Girinti, madde işareti, numara, "(a)" ya da başlık altı çizgisi ("====") ile başlayan satır birleştirilmez.
	var list_start: RegEx = RegEx.create_from_string("^(\\s|[-*•=]|\\d+[.)]|\\([a-z0-9]+\\))")
	for i: int in lines.size():
		var line: String = lines[i]
		if i == 0:
			out = line
			continue
		var previous: String = lines[i - 1]
		if line.strip_edges().is_empty() or previous.strip_edges().is_empty() or list_start.search(line) != null:
			out += "\n" + line
		else:
			out += " " + line.strip_edges()
	return out


## Oyunun kendi girdilerinin başvurduğu lisans kimliklerinden motorun metnini taşımadıkları (ticari EULA'lar beklenir).
static func ids_without_text() -> PackedStringArray:
	var info: Dictionary = Engine.get_license_info()
	var out: PackedStringArray = []
	for entry: Dictionary in FONTS + PLUGINS + ASSETS:
		var id: String = String(entry["license"])
		if not info.has(id) and not out.has(id):
			out.append(id)
	return out
