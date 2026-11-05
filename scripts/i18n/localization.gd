class_name Localization
extends RefCounted
## Oyun içi dil (EN varsayılan + TR; owner 2026-10-28: + ES DE FR IT ID) — Godot'un yerleşik çeviri sistemi
## (TranslationServer + CSV), üçüncü parti yok.
## Sözleşme: docs/monetization/IAP_CONTRACT.md §5.
##
##   Kaynak     `res://localization/*.csv` (`keys,en,tr,es,de,fr,it,id`; UPPER_SNAKE anahtar + alan öneki: UI_ NAV_ HOME_ MAP_ GAME_ ...).
##              Dosyalar sahibine göre bölünür (LOC `core.csv`, STORE `store.csv` ...). Godot içe aktarırken her CSV'den
##              `<ad>.<dil>.translation` üretir; `ensure_loaded()` klasördeki HER `.translation`'ı açılışta kaydeder —
##              yeni bir CSV için project.godot'a dokunulmaz.
##   Dil        Oyuncu bir dil seçtiyse (kayıttaki `language`, SaveManager) o dil. Seçmediyse (boş / eksik / geçersiz)
##              telefonun dili, desteklenen yedi dilden biriyse; değilse `en` (owner kararı 2026-10-28 — önce her zaman
##              `en`). Açılış diske yazmaz. Eksik anahtar → İngilizce (Godot fallback `en`), o da yoksa anahtarın kendisi
##              (testler tarar).
##   Değişim    `change_language()` önce kaydı denetimli yazar (SaveFile.Outcome); FAILED'de dil DEĞİŞMEZ (oyuncuya
##              söylenir, kalıcıymış gibi davranılmaz). Uygulanınca: `bind()` ile bağlı statik metinler yeniden yazılır,
##              sonra `locale_changed` yayılır — açık ekran / pencere dinamik metinlerini (sayı, durum) yeniden kurar.
##              Yeniden başlatma yok; ilerleme / ekonomi / sayı biçimi değişmez.
##
## Özel adlar (çevrilmez): oyun adı "Squishy Merge", geliştirici "Obappstudio", dil adları (her dil kendi adıyla:
## "English", "Türkçe", "Español", ...).
##
## Kullanım:
##   label.text = Localization.t("HOME_PLAY")                 # dinamik yer: ekran `locale_changed`'de yeniden kurar
##   Localization.bind(label, "SET_TITLE")                      # statik yer: dil değişince kendiliğinden yeniden yazılır
##   Localization.bind(label, "HOME_LEVEL", [5])                # biçim argümanları saklanır
##   Localization.locale_changed.connect(_apply_texts)          # düğüm silinince bağlantı kendiliğinden düşer
##   Localization.upper(text)                                   # dile duyarlı büyük harf (TR i → İ)
##
## Testler: `tools/localization_test` (açılış / değişim / kalıcılık / fallback / glif / tarayıcı). Tarayıcı satır
## sonundaki `# i18n-ok` işaretini bilinçli istisna sayar (özel ad, sembol, iç kimlik). Türkçe kopyayı doğrulayan eski
## suite'ler başta `Localization.apply("tr", false)` der (kaydetmez).

## Varsayılan (ilk açılış, geçersiz kayıt, eksik anahtar fallback'i).
const DEFAULT_LOCALE: String = "en"
## Desteklenen diller (sıra = Ayarlar'daki sıra).
const SUPPORTED: PackedStringArray = ["en", "tr", "es", "de", "fr", "it", "id"]
## Her dil kendi adıyla (endonym) — çevrilmez.
const LANGUAGE_NAMES: Dictionary = {"en": "English", "tr": "Türkçe", "es": "Español", "de": "Deutsch", "fr": "Français",
	"it": "Italiano", "id": "Bahasa Indonesia"}
## Çeviri dosyalarının klasörü (özyinelemesiz).
const DIR: String = "res://localization/"
## Kayıttaki anahtar (SaveManager.DEFAULT_DATA, ayarların yanında).
const SAVE_KEY: String = "language"
## Bağlı düğüm meta anahtarları.
const META_KEY: StringName = &"loc_key"
const META_ARGS: StringName = &"loc_args"
const META_TEXT: StringName = &"loc_text"


## `locale_changed` sinyalinin sahibi (statik sınıfın sinyali olamaz; tek örnek).
class LocaleHub extends RefCounted:
	signal changed(locale: String)


## Dil uygulandı (değiştiyse). Argüman: yeni dil kodu (SUPPORTED'dan biri).
static var locale_changed: Signal
static var _hub: LocaleHub
## Kaydedilmiş `.translation` yolları (iki kez eklenmez).
static var _loaded_paths: PackedStringArray = []
static var _translations: Array[Translation] = []
## `bind()` edilmiş düğümler (WeakRef) — silinen düğüm sessizce düşer.
static var _bound: Array[WeakRef] = []
## Son uygulanan dil ("" = henüz yok).
static var _current: String = ""


static func _static_init() -> void:
	_hub = LocaleHub.new()
	locale_changed = _hub.changed


# --- Yükleme ---------------------------------------------------------------------------------

## `res://localization/` altındaki her `.translation`'ı TranslationServer'a ekler (bir kez). Dönüş: kayıtlı dosya
## sayısı. Dışa aktarılmış pakette de çalışır (içe aktarma çıktıları pakette gerçek dosyadır). `locale` verilirse yalnız
## o dil + yedek dil (`en`): soğuk açılış A36'da 7 dilin tamamı için ~200 ms harcıyordu; diğer diller seçilince yüklenir.
static func ensure_loaded(locale: String = "") -> int:
	var dir: DirAccess = DirAccess.open(DIR)
	if dir == null:
		push_warning("Localization: %s açılamadı" % DIR)
		return _loaded_paths.size()
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file: String in files:
		var name: String = file.trim_suffix(".remap")
		if not name.ends_with(".translation"):
			continue
		if not locale.is_empty() and not name.ends_with(".%s.translation" % locale) \
				and not name.ends_with(".%s.translation" % DEFAULT_LOCALE):
			continue
		var path: String = DIR + name
		if _loaded_paths.has(path):
			continue
		var translation: Translation = load(path) as Translation
		if translation == null:
			push_warning("Localization: çeviri yüklenemedi %s" % path)
			continue
		TranslationServer.add_translation(translation)
		_translations.append(translation)
		_loaded_paths.append(path)
	return _loaded_paths.size()


## Kayıtlı çeviri dosyaları (testler / teşhis).
static func loaded_paths() -> PackedStringArray:
	return _loaded_paths.duplicate()


# --- Dil seçimi -----------------------------------------------------------------------------

## Kayıttaki / dışarıdan gelen değeri desteklenen bir dile çevirir: "tr", "TR", "tr_TR" → "tr"; geçersiz / eksik /
## desteklenmeyen → `en`.
static func normalize(code: Variant) -> String:
	if typeof(code) != TYPE_STRING and typeof(code) != TYPE_STRING_NAME:
		return DEFAULT_LOCALE
	var text: String = _legacy_alias(String(code).strip_edges().to_lower().replace("-", "_"))
	if SUPPORTED.has(text):
		return text
	var base: String = text.get_slice("_", 0)
	if text.contains("_") and SUPPORTED.has(base):
		return base
	return DEFAULT_LOCALE


## Android / Java eski Endonezce kodu "in" (in_ID) verebilir; oyun "id" kullanır.
static func _legacy_alias(text: String) -> String:
	if text == "in" or text.begins_with("in_"):
		return "id" + text.substr(2)
	return text


## Uygulanan dil (SUPPORTED'dan biri).
static func current() -> String:
	return _current if not _current.is_empty() else normalize(TranslationServer.get_locale())


static func is_turkish() -> bool:
	return current() == "tr"


## Dili KAYDETMEDEN uygular (açılış, testler). `notify`: bağlı metinleri yenile + `locale_changed` yay (dil
## değiştiyse). Dönüş: uygulanan dil.
static func apply(code: Variant, notify: bool = true) -> String:
	var locale: String = normalize(code)
	ensure_loaded(locale)
	var changed: bool = locale != _current
	_current = locale
	if TranslationServer.get_locale() != locale:
		TranslationServer.set_locale(locale)
	if notify and changed:
		refresh_bound()
		_hub.changed.emit(locale)
	return locale


## Açılış: oyuncunun seçtiği dil (kayıtta geçerli bir kod) kazanır; seçim yoksa telefonun dili (açılıştaki
## `TranslationServer` yereli = işletim sistemi dili), desteklenmiyorsa `en` (owner kararı 2026-10-28). Sinyal yaymaz
## (henüz ekran yok), diske yazmaz. SaveManager._ready çağırır.
static func bootstrap(saved: Variant) -> String:
	return apply(saved if is_supported(saved) else TranslationServer.get_locale(), false)


## Değer desteklenen bir dili açıkça adlandırıyor mu ("tr", "TR", "tr_TR", "es-ES" evet; "", "xx", 42 hayır)?
static func is_supported(code: Variant) -> bool:
	if typeof(code) != TYPE_STRING and typeof(code) != TYPE_STRING_NAME:
		return false
	var text: String = _legacy_alias(String(code).strip_edges().to_lower().replace("-", "_"))
	return SUPPORTED.has(text) or (text.contains("_") and SUPPORTED.has(text.get_slice("_", 0)))


## Oyuncunun seçimi (Ayarlar): kaydı denetimli yazar, kalıcıysa uygular. Dönüş SaveFile.Outcome:
##   SAVED    kanonik kayıt doğrulandı → dil uygulandı
##   PENDING  doğrulanmış kayıt kurtarma kopyasında (sonraki açılış taşır) → dil uygulandı
##   FAILED   kayıt yazılamadı → bellek eski dile döndü, dil DEĞİŞMEDİ (çağıran oyuncuya söyler)
## Desteklenmeyen kod `en`'e çevrilir; zaten seçili dil için yazma yapılmaz (SAVED).
static func change_language(code: Variant) -> int:
	var locale: String = normalize(code)
	if locale == current() and SaveManager.language() == locale:
		return SaveFile.Outcome.SAVED
	var outcome: int = SaveManager.set_language_checked(locale)
	if outcome == SaveFile.Outcome.FAILED:
		return outcome
	apply(locale)
	return outcome


static func language_name(code: Variant) -> String:
	return String(LANGUAGE_NAMES.get(normalize(code), LANGUAGE_NAMES[DEFAULT_LOCALE]))


# --- Metin ------------------------------------------------------------------------------------

## Anahtarın uygulanan dildeki metni (yoksa İngilizce, o da yoksa anahtarın kendisi). `args`: biçim argümanları
## (tek değer ya da Array) — metinde `%` yoksa yok sayılır.
static func t(key: String, args: Variant = null) -> String:
	var text: String = String(TranslationServer.translate(StringName(key)))
	if args == null or not text.contains("%"):
		return text
	if typeof(args) == TYPE_ARRAY:
		return text % args
	return text % [args]


## Anahtar herhangi bir yüklü dilde var mı? (Fallback'e düşmeden; testler / tarayıcı.)
static func has_key(key: String) -> bool:
	for translation: Translation in _translations:
		if not String(translation.get_message(StringName(key))).is_empty():
			return true
	return false


## Anahtarın belirli bir dildeki metni ("" = o dilde yok). Fallback YAPMAZ.
static func text_in(locale: String, key: String) -> String:
	for translation: Translation in _translations:
		if translation.locale == locale:
			var text: String = String(translation.get_message(StringName(key)))
			if not text.is_empty():
				return text
	return ""


## Dile duyarlı BÜYÜK HARF: Türkçede i → İ, ı → I (Godot `to_upper` Türkçe değil); İngilizcede düz `to_upper`.
static func upper(text: String) -> String:
	if is_turkish():
		return text.replace("i", "İ").replace("ı", "I").to_upper()
	return text.to_upper()


## Statik metni bağlar: hemen yazar ve dil değişince yeniden yazar. `target`: Label / Button / RichTextLabel (`text`)
## ya da `set_title(String)` + `title()` sunan bileşen (SquishyButton). Biri metni sonradan elle değiştirirse bağ
## kendiliğinden düşer (yanlış eski metni geri yazmaz). Dönüş: `target`.
static func bind(target: Object, key: String, args: Variant = null) -> Object:
	if target == null:
		return target
	var first: bool = not target.has_meta(META_KEY)
	target.set_meta(META_KEY, key)
	target.set_meta(META_ARGS, args)
	_write(target, t(key, args))
	if first:
		_bound.append(weakref(target))
	return target


## Anahtar ya da düz metin alan bileşenler için (ör. ScreenTopBar başlığı): `key_or_text` bir çeviri anahtarıysa
## `bind`, değilse bağı kaldırıp metni olduğu gibi yazar. Dönüş: `target`.
static func assign(target: Object, key_or_text: String, args: Variant = null) -> Object:
	if target == null:
		return target
	if has_key(key_or_text):
		return bind(target, key_or_text, args)
	unbind(target)
	_write(target, key_or_text)
	return target


## Bağı kaldırır (metin olduğu gibi kalır).
static func unbind(target: Object) -> void:
	if target == null:
		return
	for meta: StringName in [META_KEY, META_ARGS, META_TEXT]:
		if target.has_meta(meta):
			target.remove_meta(meta)


## Bağlı mı? (Testler.)
static func bound_key(target: Object) -> String:
	return String(target.get_meta(META_KEY, "")) if target != null else ""


## Bağlı her metni uygulanan dilde yeniden yazar (`apply` çağırır). Silinen / bağı düşen düğümler listeden çıkar.
static func refresh_bound() -> void:
	var alive: Array[WeakRef] = []
	for ref: WeakRef in _bound:
		var target: Object = ref.get_ref()
		if target == null or not target.has_meta(META_KEY):
			continue
		if _read(target) != String(target.get_meta(META_TEXT, "")):
			unbind(target)
			continue
		var args: Variant = target.get_meta(META_ARGS) if target.has_meta(META_ARGS) else null
		_write(target, t(String(target.get_meta(META_KEY)), args))
		alive.append(ref)
	_bound = alive


static func _write(target: Object, text: String) -> void:
	if target.has_method("set_title") and target.has_method("title"):
		target.call("set_title", text)
	else:
		target.set("text", text)
	target.set_meta(META_TEXT, _read(target))


static func _read(target: Object) -> String:
	if target.has_method("set_title") and target.has_method("title_text"):
		return String(target.call("title_text"))
	if target.has_method("set_title") and target.has_method("title"):
		return String(target.call("title"))
	return String(target.get("text"))
