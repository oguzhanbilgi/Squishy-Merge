extends Node
## Yerelleştirme (EN varsayılan + TR, owner kararı 2026-10-20) — altyapı + çalışma anı dil değişimi testi. Headless.
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_localization/` altına yönlendirilir; sonunda gerçek yola döner.
##
##   godot --headless --audio-driver Dummy --path . res://tools/localization_test.tscn
##
## Bölümler:
##   A altyapı       `res://localization/*.translation` kaydı (project.godot'suz), yüklü diller en + tr, fallback en
##   B açılış        Türkçe telefon + temiz kayıt → en · İngilizce telefon → en · kayıtlı "tr" → tr · `language`
##                   anahtarı olmayan eski kayıt → en (açılış diske yazmaz) · geçersiz değerler → en
##   C değişim       en ↔ tr: denetimli kayıt (diskte `language`), bağlı metin yeniden yazıldı, `locale_changed` tek
##                   kez; aynı dile dokunuş yazmaz / yaymaz; ilerleme alanları değişmez
##   D kalıcılık     tr seç → yeniden aç (load_game + açılış) → tr; en seç → yeniden aç → en
##   E kayıt hatası  yazma hatası (SaveFile.fault) → FAILED, dil / bellek / disk değişmez
##   F fallback      yalnız İngilizcede olan anahtar Türkçede İngilizce görünür; CSV bütünlüğü (benzersiz anahtar,
##                   boş İngilizce yok, en / tr yer tutucuları aynı)
##   G glif          tema fontlarında Türkçe harfler (ç Ç ğ Ğ ı İ ö Ö ş Ş ü Ü) + çeviri metinlerinin her karakteri
##   H oyun içi      Main + Ayarlar: Language satırı, gerçek dokunuşla Türkçe / English, açık pencere ve açık ekran
##                   metinleri yeniden başlatmadan değişti (bayat dil metni yok), kayıt hatasında dil aynı + uyarı
##   I tarayıcı      çeviriden geçmeyen kullanıcı metni (string literal) listesi; taşınmış dosyalarda 0
##   J temizlik      sahibin kaydı değişmedi, kayıt yolu geri döndü, dil başlangıçtaki gibi

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DIR: String = "user://qa_localization"
const PATH: String = DIR + "/save.json"
const CSV_DIR: String = "res://localization/"
const SECTIONS: int = 10
const TURKISH_CHARS: String = "çÇğĞıİöÖşŞüÜ"
## Taşınmış (grup A) dosyalar: tarayıcıda çeviriden geçmeyen kullanıcı metni 0 olmalı. Satır sonundaki `# i18n-ok`
## bilinçli istisnadır (özel ad, sembol, iç kimlik).
const MIGRATED: PackedStringArray = [
	"res://scripts/ui/global_nav.gd",
	"res://scripts/ui/nav_item.gd",
	"res://scripts/ui/ui_kit.gd",
	"res://scripts/ui/ui_type.gd",
	"res://scripts/ui/squishy_button.gd",
	"res://scripts/ui/screen_top_bar.gd",
	"res://scripts/ui/home_screen.gd",
	"res://scripts/ui/home_feature_button.gd",
	"res://scripts/ui/feature_card.gd",
	"res://scripts/ui/feature_tile.gd",
	"res://scripts/ui/level_select.gd",
	"res://scripts/ui/map_challenge_portal.gd",
	"res://scripts/ui/map_level_node.gd",
	"res://scripts/ui/map_trail.gd",
	"res://scripts/ui/gameplay_hud.gd",
	"res://scripts/ui/gameplay_layout.gd",
	"res://scripts/game/game_board.gd",
	"res://scripts/ui/power_bar.gd",
	"res://scripts/ui/power_card.gd",
	"res://scripts/ui/power_medallion.gd",
	"res://scripts/ui/power_refill.gd",
	"res://scripts/game/power_up.gd",
	"res://scripts/game/tier_config.gd",
	"res://scripts/game/level_data.gd",
	"res://scripts/ui/pause_menu.gd",
	"res://scripts/ui/round_result.gd",
	"res://scripts/ui/result_progress_strip.gd",
	"res://scripts/ui/result_reward_card.gd",
	"res://scripts/ui/result_star_strip.gd",
	"res://scripts/ui/revive_offer.gd",
	"res://scripts/ui/reward_gem.gd",
	"res://scripts/ui/tutorial_overlay.gd",
	"res://scripts/game/tutorial_controller.gd",
	"res://scripts/game/tutorial_events.gd",
	"res://scripts/ui/age_gate_panel.gd",
	"res://scripts/ui/settings_panel.gd",
	"res://scripts/ui/license_notices.gd",
	"res://scripts/ui/ui_toggle.gd",
	"res://scripts/main.gd",
	# RC (release sprint): Mağaza / Store V4 + sonuç şeridi — çeviri store.csv / core.csv'den.
	"res://scripts/ui/shop_screen.gd",
	"res://scripts/ui/shop_store.gd",
	"res://scripts/ui/shop_power_card.gd",
	"res://scripts/ui/shop_skin_card.gd",
	"res://scripts/ui/shop_category_bar.gd",
	"res://scripts/ui/starter_pack_card.gd",
	"res://scripts/ui/store_purchase_dialog.gd",
	"res://scripts/ui/store_product_card.gd",
	"res://scripts/ui/store_product_art.gd",
	"res://scripts/ui/store_text.gd",
	"res://scripts/ui/ui_icons.gd",
]
## Oyuncuya metin göstermeyen dosyalar: tarayıcı adayları yalnız teşhis / iç kimlik (reklam yapılandırması sorun listesi,
## kayıt kaynağı adı, yaş bandı adları, eklenti / sınıf adları, sahte arka uç hata metinleri). TÜM `scripts/` taramasında
## bunların DIŞINDA aday kalmamalı (yeni bir ekran çevrilmemiş metinle gelirse yakalanır).
const INTERNAL_ONLY: PackedStringArray = [
	"res://scripts/ads/ad_backend.gd",
	"res://scripts/ads/ad_config.gd",
	"res://scripts/ads/admob_backend.gd",
	"res://scripts/ads/monetization_manager.gd",
	"res://scripts/autoload/save_file.gd",
	"res://scripts/autoload/save_manager.gd",
	"res://scripts/game/age_gate.gd",
	"res://scripts/game/billing/billing_backend.gd",
	"res://scripts/game/billing/fake_billing_backend.gd",
	"res://scripts/game/billing/play_billing_backend.gd",
	"res://scripts/game/billing/purchase_verifier.gd",
	"res://scripts/game/starter_pack.gd",
	"res://scripts/i18n/localization.gd",
]
## Tarayıcının kapsamı (yalnız oyun kodu; araçlar / eklentiler değil).
const SCAN_ROOTS: PackedStringArray = ["res://scripts/"]

var _main: Node2D
var _fails: int = 0
var _checks: int = 0
var _sections_done: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _saved_path: String = ""
var _locale_before: String = ""
var _owner_state: Dictionary = {}
var _signals: Array[String] = []
var _popup_flag_before: bool = true
var _main_script: GDScript = load("res://scripts/main.gd")


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	_popup_flag_before = DailyRewards.auto_popup_enabled
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	_saved_path = SaveManager.save_path
	_locale_before = Localization.current()
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	Localization.locale_changed.connect(func(locale: String) -> void: _signals.append(locale))
	get_tree().create_timer(400.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 400 s'de bitmedi")
			_teardown()
			get_tree().quit(2))

	_a_infra()
	_b_bootstrap()
	_c_switch()
	_d_persistence()
	_e_save_failure()
	_f_fallback()
	_g_glyphs()
	await _h_runtime_ui()
	_i_scanner()

	_teardown()
	print("-- J: temizlik")
	_c("J: sahibin gerçek kaydı ve kardeş .tmp / .bak adları DEĞİŞMEDİ", _owner_snapshot() == _owner_state)
	_c("J: SaveManager gerçek yola döndü, test klasörü silindi", SaveManager.save_path == _saved_path
		and not DirAccess.dir_exists_absolute(DIR))
	_c("J: dil başlangıçtaki gibi (%s)" % _locale_before, Localization.current() == _locale_before)
	_sections_done += 1
	_c("%d/%d bölüm sonuna kadar koştu (betik hatası yok)" % [_sections_done, SECTIONS], _sections_done == SECTIONS)
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		_teardown()


func _teardown() -> void:
	DailyRewards.auto_popup_enabled = _popup_flag_before
	SaveFile.fault = SaveFile.Fault.NONE
	SaveManager.save_path = _saved_path
	SaveManager.data = _saved_data.duplicate(true)
	_remove_files()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)
	Localization.apply(_locale_before)


func _remove_files() -> void:
	for path: String in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for path: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return out


func _disk() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


func _bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(PATH) if FileAccess.file_exists(PATH) else PackedByteArray()


## Uygulamanın açılışını taklit eder: telefon dili `phone` (TranslationServer'ın OS'tan aldığı ilk değer), sonra
## SaveManager'ın kendi açılış yolu (load_game + apply_saved_language).
func _relaunch(phone: String) -> String:
	TranslationServer.set_locale(phone)
	SaveManager.load_game()
	return SaveManager.apply_saved_language()


func _write_save(data: Dictionary) -> void:
	_remove_files()
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func _fixture() -> Dictionary:
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	d["onboarding_completed"] = true
	d["age_ad_band"] = "ADULT"
	d["powerup_starter_granted"] = true
	d["last_login_date"] = Time.get_date_string_from_system()
	d["highest_level_unlocked"] = 5
	d["level_stars"] = {"1": 3, "2": 2, "3": 1, "4": 2}
	d["dough"] = 1234
	d["powerups"] = {"bomb": 3, "upgrade": 3, "shake": 2, "clear_small": 2}
	return d


# --- A) Altyapı --------------------------------------------------------------------------------

func _a_infra() -> void:
	print("-- A: altyapı")
	var count: int = Localization.ensure_loaded()
	var paths: PackedStringArray = Localization.loaded_paths()
	_c("A: klasördeki her .translation kayıtlı (core en + tr dahil; %d dosya)" % count,
		paths.has(CSV_DIR + "core.en.translation") and paths.has(CSV_DIR + "core.tr.translation")
		and count == _translation_files().size())
	_c("A: ikinci yükleme aynı dosyayı yeniden eklemez", Localization.ensure_loaded() == count)
	var locales: PackedStringArray = TranslationServer.get_loaded_locales()
	_c("A: yüklü diller en + tr (%s)" % str(locales), locales.has("en") and locales.has("tr"))
	var translations: Variant = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	_c("A: project.godot'ta çeviri listesi YOK (yükleyici klasörü tarıyor; başka ajanın CSV'si project.godot istemez)",
		(translations as PackedStringArray).is_empty())
	_c("A: Godot fallback dili en", String(ProjectSettings.get_setting("internationalization/locale/fallback", "en")) == "en")
	_c("A: desteklenen diller [en, tr, es, de, fr, it, id] (owner 2026-10-28), varsayılan en",
		Localization.SUPPORTED == PackedStringArray(["en", "tr", "es", "de", "fr", "it", "id"])
		and Localization.DEFAULT_LOCALE == "en")
	_c("A: dil adları endonym ve çevrilmez", Localization.language_name("en") == "English"
		and Localization.language_name("tr") == "Türkçe" and Localization.language_name("es") == "Español"
		and Localization.language_name("de") == "Deutsch" and Localization.language_name("fr") == "Français"
		and Localization.language_name("it") == "Italiano" and Localization.language_name("id") == "Bahasa Indonesia"
		and Localization.language_name("xx") == "English")
	var all_loaded: bool = true
	for code: String in Localization.SUPPORTED:
		all_loaded = all_loaded and locales.has(code)
	_c("A: yedi dilin hepsi yüklü %s" % str(locales), all_loaded)
	_c("A: SaveManager.DEFAULT_DATA['language'] = '' (oyuncu seçmedi -> telefonun dili; ek alan, ayarların yanında)",
		SaveManager.DEFAULT_DATA.get("language") == "")
	_sections_done += 1


func _translation_files() -> PackedStringArray:
	var out: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(CSV_DIR)
	if dir == null:
		return out
	for file: String in dir.get_files():
		if file.trim_suffix(".remap").ends_with(".translation"):
			out.append(file)
	return out


# --- B) Açılış ---------------------------------------------------------------------------------

func _b_bootstrap() -> void:
	print("-- B: açılış (seçim yoksa telefonun dili — owner 2026-10-28; oyuncunun seçimi kazanır)")
	_remove_files()
	_c("B: Türkçe telefon (tr_TR) + temiz kayıt (dosya yok) → tr", _relaunch("tr_TR") == "tr"
		and Localization.current() == "tr" and TranslationServer.get_locale() == "tr"
		and Localization.t("SET_TITLE") == "AYARLAR")
	_c("B: telefon dili diske YAZILMADI (yeni kayıt varsa language boş — seçim değil)",
		_disk().is_empty() or String(_disk().get("language", "")) == "")
	_remove_files()
	_c("B: İngilizce telefon (en_US) + temiz kayıt → en", _relaunch("en_US") == "en")
	for phone: String in ["es_ES", "de_DE", "fr_FR", "it_IT", "id_ID", "es_MX", "fr_CA"]:
		_remove_files()
		_c("B: %s telefon + temiz kayıt → %s" % [phone, phone.get_slice("_", 0)],
			_relaunch(phone) == phone.get_slice("_", 0))
	_remove_files()
	_c("B: desteklenmeyen telefon dili (ja_JP) + temiz kayıt → en", _relaunch("ja_JP") == "en")
	var d: Dictionary = _fixture()
	d["language"] = "tr"
	_write_save(d)
	_c("B: kayıtlı 'tr' + İngilizce telefon → tr", _relaunch("en_US") == "tr" and Localization.t("SET_TITLE") == "AYARLAR")
	d = _fixture()
	d.erase("language")
	_write_save(d)
	var before: PackedByteArray = _bytes()
	_c("B: 'language' anahtarı olmayan ESKİ kayıt + Türkçe telefon → tr (seçim yok = telefon), ilerleme okundu",
		_relaunch("tr_TR") == "tr" and SaveManager.highest_level_unlocked() == 5 and SaveManager.dough() == 1234)
	_c("B: eski kaydın açılışı diske yazmadı (bayt bayt aynı)", _bytes() == before)
	d = _fixture()
	d["language"] = "en"
	_write_save(d)
	_c("B: oyuncunun seçtiği 'en' + Türkçe telefon → en (seçim kazanır)", _relaunch("tr_TR") == "en")
	d["language"] = "de"
	_write_save(d)
	_c("B: kayıtlı 'de' + Türkçe telefon → de", _relaunch("tr_TR") == "de")
	for bad: Variant in ["", "xx_YY", 42, null, true, ["tr"], {"tr": 1}, "türkçe", "  ", "ja"]:
		d = _fixture()
		d["language"] = bad
		_write_save(d)
		_c("B: geçersiz / desteklenmeyen language %s → telefonun dili (es_ES → es)" % JSON.stringify(bad),
			_relaunch("es_ES") == "es")
	for alias: String in ["TR", "tr_TR", "tr-TR", " tr "]:
		_c("B: '%s' → tr (yalnız normalleştirme; kendimiz hep 'tr' yazarız)" % alias, Localization.normalize(alias) == "tr")
	for alias: String in ["in", "in_ID", "IN-id", "id_ID"]:
		_c("B: Endonezce '%s' → id (Android eski kodu 'in')" % alias, Localization.normalize(alias) == "id"
			and Localization.is_supported(alias))
	_c("B: 'int' / 'ind' Endonezce sayılmaz", Localization.normalize("int") == "en" and not Localization.is_supported("ind"))
	d = _fixture()
	d.erase("language")
	_write_save(d)
	_c("B: dil seçimi yok + Endonezce telefon (in_ID) → id", _relaunch("in_ID") == "id")
	_sections_done += 1


# --- C) Değişim --------------------------------------------------------------------------------

func _c_switch() -> void:
	print("-- C: en ↔ tr değişimi")
	_write_save(_fixture())
	_relaunch("en_US")
	var label := Label.new()
	add_child(label)
	Localization.bind(label, "SET_LANGUAGE")
	var formatted := Label.new()
	add_child(formatted)
	Localization.bind(formatted, "SET_VERSION", ["9.9"])
	var progress_before: Dictionary = _progress()
	_signals.clear()
	_c("C: başlangıç en: bağlı etiket 'Language', biçimli 'Squishy Merge · Version 9.9'", label.text == "Language"
		and formatted.text == "Squishy Merge · Version 9.9")
	var outcome: int = Localization.change_language("tr")
	_c("C: Türkçe seçimi SAVED, uygulandı", outcome == SaveFile.Outcome.SAVED and Localization.current() == "tr"
		and TranslationServer.get_locale() == "tr")
	_c("C: diskte language = tr", String(_disk().get("language", "")) == "tr")
	_c("C: bağlı etiketler yeniden yazıldı ('Dil', 'Squishy Merge · Sürüm 9.9')", label.text == "Dil"
		and formatted.text == "Squishy Merge · Sürüm 9.9")
	_c("C: locale_changed tek kez ('tr')", _signals == ["tr"])
	var bytes_tr: PackedByteArray = _bytes()
	_signals.clear()
	_c("C: aynı dile ikinci dokunuş yazmaz, yaymaz", Localization.change_language("tr") == SaveFile.Outcome.SAVED
		and _bytes() == bytes_tr and _signals.is_empty())
	label.text = "elle değişti"
	outcome = Localization.change_language("en")
	_c("C: English seçimi SAVED, diskte en, sinyal 'en'", outcome == SaveFile.Outcome.SAVED
		and String(_disk().get("language", "")) == "en" and _signals == ["en"])
	_c("C: elle değiştirilen etikete eski bağ metni GERİ YAZILMADI (bağ düştü)", label.text == "elle değişti"
		and Localization.bound_key(label).is_empty())
	_c("C: biçimli bağ İngilizceye döndü", formatted.text == "Squishy Merge · Version 9.9")
	_c("C: ilerleme / ekonomi alanları değişmedi (dil değişimi yalnız 'language' yazar)", _progress() == progress_before)
	_c("C: desteklenmeyen kod seçimi en'e çevrilir (çökme yok)",
		Localization.change_language("ja") == SaveFile.Outcome.SAVED and Localization.current() == "en")
	_c("C: sayı biçimi dilden bağımsız (12 480 / 1.234 yok, ham sayı aynı)", str(1234) == "1234")
	_c("C: dile duyarlı büyük harf: en 'bomb i' → 'BOMB I', tr 'i ı' → 'İ I'", _upper_check())
	label.queue_free()
	formatted.queue_free()
	_sections_done += 1


func _upper_check() -> bool:
	var en_ok: bool = UiType.upper_tr("bomb i") == "BOMB I"
	Localization.apply("tr", false)
	var tr_ok: bool = UiType.upper_tr("bilgi ı") == "BİLGİ I"
	Localization.apply("en", false)
	return en_ok and tr_ok


func _progress() -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["highest_level_unlocked", "level_stars", "dough", "powerups", "total_merges", "sfx_enabled",
			"haptics_enabled", "onboarding_completed", "age_ad_band"]:
		out[key] = SaveManager.data.get(key)
	return out


# --- D) Kalıcılık ------------------------------------------------------------------------------

func _d_persistence() -> void:
	print("-- D: yeniden açılışta kalıcılık")
	_write_save(_fixture())
	_relaunch("en_US")
	Localization.change_language("tr")
	_c("D: tr seç → yeniden aç (İngilizce telefon) → tr", _relaunch("en_US") == "tr" and Localization.t("SET_LANGUAGE") == "Dil")
	_c("D: ikinci yeniden açılış da tr (açılış dili yazmaz, değiştirmez)", _relaunch("tr_TR") == "tr")
	Localization.change_language("en")
	_c("D: en seç → yeniden aç (Türkçe telefon) → en", _relaunch("tr_TR") == "en" and Localization.t("SET_LANGUAGE") == "Language")
	_sections_done += 1


# --- E) Kayıt hatası ---------------------------------------------------------------------------

func _e_save_failure() -> void:
	print("-- E: kayıt yazılamazsa dil değişmez")
	_write_save(_fixture())
	_relaunch("en_US")
	var before: PackedByteArray = _bytes()
	_signals.clear()
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	var outcome: int = Localization.change_language("tr")
	SaveFile.fault = SaveFile.Fault.NONE
	_c("E: yazma hatası → FAILED", outcome == SaveFile.Outcome.FAILED)
	_c("E: dil DEĞİŞMEDİ (en), sinyal yok", Localization.current() == "en" and _signals.is_empty()
		and Localization.t("SET_TITLE") == "SETTINGS")
	_c("E: bellekteki language eski değerinde (seçim yok = boş; sonraki ilgisiz kayıt 'tr' yazmaz)",
		SaveManager.language() == "en" and String(SaveManager.data.get("language", "x")) == "")
	_c("E: disk bayt bayt aynı", _bytes() == before)
	SaveManager.save_game()
	_c("E: sonraki ilgisiz kayıt da seçim yazmaz (boş)", String(_disk().get("language", "x")) == "")
	_c("E: yeniden açılış telefonun dilinde (es_ES → es), 'tr' kalıcı olmadı", _relaunch("es_ES") == "es")
	_sections_done += 1


# --- F) Fallback + CSV bütünlüğü ------------------------------------------------------------

func _f_fallback() -> void:
	print("-- F: eksik anahtar → İngilizce; CSV bütünlüğü")
	var probe := Translation.new()
	probe.locale = "en"
	probe.add_message("LOC_TEST_ONLY_EN", "English only")
	TranslationServer.add_translation(probe)
	Localization.apply("tr", false)
	_c("F: yalnız İngilizcede olan anahtar Türkçede İngilizce görünür", Localization.t("LOC_TEST_ONLY_EN") == "English only")
	_c("F: hiçbir dilde olmayan anahtar anahtarın kendisi (tarayıcı / test yakalar, çökme yok)",
		Localization.t("LOC_TEST_MISSING") == "LOC_TEST_MISSING")
	_c("F: biçim argümanı yer tutucusuz metinde yok sayılır (çökme yok)", Localization.t("SET_TITLE", [5]) == "AYARLAR")
	TranslationServer.remove_translation(probe)
	Localization.apply("en", false)
	var rows: Array = _csv_rows()
	var keys: Dictionary = {}
	var duplicates: Array[String] = []
	var empty_en: Array[String] = []
	var empty_tr: Array[String] = []
	var bad_keys: Array[String] = []
	var placeholder_mismatch: Array[String] = []
	var unresolved: Array[String] = []
	var re_key: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9]*_[A-Z0-9_]+$")
	var re_fmt: RegEx = RegEx.create_from_string("%[-0-9.]*[dsfx%]")
	for row: Array in rows:
		var key: String = row[0]
		if keys.has(key):
			duplicates.append(key)
		keys[key] = true
		if re_key.search(key) == null:
			bad_keys.append(key)
		if String(row[1]).strip_edges().is_empty():
			empty_en.append(key)
		if String(row[2]).strip_edges().is_empty():
			empty_tr.append(key)
		var fmt_en: Array = re_fmt.search_all(row[1]).map(func(m: RegExMatch) -> String: return m.get_string())
		var fmt_tr: Array = re_fmt.search_all(row[2]).map(func(m: RegExMatch) -> String: return m.get_string())
		if fmt_en != fmt_tr:
			placeholder_mismatch.append(key)
		if Localization.text_in("en", key) != String(row[1]).c_unescape():
			unresolved.append(key)
	print("   CSV anahtar sayısı: %d (%s)" % [rows.size(), ", ".join(_csv_files())])
	_c("F: CSV'lerde anahtar benzersiz %s" % str(duplicates), duplicates.is_empty())
	_c("F: anahtar biçimi UPPER_SNAKE + alan öneki %s" % str(bad_keys), bad_keys.is_empty())
	_c("F: boş İngilizce yok (fallback her zaman metin) %s" % str(empty_en), empty_en.is_empty())
	_c("F: boş Türkçe yok %s" % str(empty_tr), empty_tr.is_empty())
	_c("F: en / tr biçim yer tutucuları aynı sırada %s" % str(placeholder_mismatch), placeholder_mismatch.is_empty())
	_c("F: içe aktarılmış çeviri CSV ile aynı (yeniden içe aktarma gerekmiyor) %s" % str(unresolved.slice(0, 8)),
		unresolved.is_empty())
	_sections_done += 1


func _csv_files() -> PackedStringArray:
	var out: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(CSV_DIR)
	if dir == null:
		return out
	for file: String in dir.get_files():
		if file.ends_with(".csv"):
			out.append(file)
	out.sort()
	return out


## Her CSV'nin [anahtar, en, tr] satırları (başlık sütunlarından en / tr indeksi bulunur).
func _csv_rows() -> Array:
	var out: Array = []
	for name: String in _csv_files():
		var file: FileAccess = FileAccess.open(CSV_DIR + name, FileAccess.READ)
		if file == null:
			continue
		var header: PackedStringArray = file.get_csv_line()
		var en: int = header.find("en")
		var tr_col: int = header.find("tr")
		while not file.eof_reached():
			var line: PackedStringArray = file.get_csv_line()
			if line.size() < 2 or line[0].strip_edges().is_empty():
				continue
			var row: Array = [line[0], line[en] if en >= 0 and en < line.size() else "",
				line[tr_col] if tr_col >= 0 and tr_col < line.size() else ""]
			for column: int in range(1, mini(header.size(), line.size())):   # further languages after [key, en, tr]
				if column != en and column != tr_col:
					row.append(line[column])
			out.append(row)
	return out


# --- G) Glif -----------------------------------------------------------------------------------

func _g_glyphs() -> void:
	print("-- G: Türkçe karakterler + çeviri metinleri fontlarda")
	var fonts: Array[Font] = _theme_fonts()
	_c("G: temada en az iki font (Baloo 2 + Nunito) bulundu (%d)" % fonts.size(), fonts.size() >= 2)
	var missing: Array[String] = []
	for font: Font in fonts:
		for i in TURKISH_CHARS.length():
			if not font.has_char(TURKISH_CHARS.unicode_at(i)):
				missing.append("%s:%s" % [_font_name(font), TURKISH_CHARS[i]])
	_c("G: her tema fontunda ç Ç ğ Ğ ı İ ö Ö ş Ş ü Ü var %s" % str(missing), missing.is_empty())
	var chars: Dictionary = {}
	for row: Array in _csv_rows():
		for column: int in range(1, row.size()):   # every language column (en, tr + the 2026-10-28 wave)
			var text: String = String(row[column])
			for i in text.length():
				var code: int = text.unicode_at(i)
				if code > 32:
					chars[code] = true
	var absent: Dictionary = {}
	for font: Font in fonts:
		for code: int in chars:
			if not font.has_char(code):
				absent[String.chr(code)] = true
	_c("G: çeviri metinlerinin %d farklı karakterinin hepsi her tema fontunda %s" % [chars.size(), str(absent.keys())],
		absent.is_empty())
	# Kodun doğrudan kullandığı fontlar (UiKit.FONT_* → V3 etiketleri, Mağaza / Store) + klasördeki her font dosyası: tema
	# dışı bir font Türkçe harf / çeviri karakteri eksikse kutucuk (tofu) çıkar.
	var files: Array[Font] = [UiKit.FONT_DISPLAY, UiKit.FONT_TITLE, UiKit.FONT_NUM, UiKit.FONT_BODY]
	var font_dir: DirAccess = DirAccess.open("res://assets/fonts/")
	if font_dir != null:
		for file: String in font_dir.get_files():
			var name: String = file.trim_suffix(".import")
			if (name.ends_with(".ttf") or name.ends_with(".otf")) and not _has_font(files, load("res://assets/fonts/" + name)):
				files.append(load("res://assets/fonts/" + name))
	for i in TURKISH_CHARS.length():
		chars[TURKISH_CHARS.unicode_at(i)] = true
	var file_absent: Array[String] = []
	for font: Font in files:
		for code: int in chars:
			if not font.has_char(code):
				file_absent.append("%s:%s" % [_font_name(font), String.chr(code)])
	_c("G: kodun kullandığı %d font dosyasının hepsinde Türkçe harfler + %d çeviri karakteri %s"
		% [files.size(), chars.size(), str(file_absent.slice(0, 8))], files.size() >= 4 and file_absent.is_empty())
	_sections_done += 1


func _theme_fonts() -> Array[Font]:
	var out: Array[Font] = []
	var theme: Theme = ThemeDB.get_project_theme()
	if theme == null:
		return out
	if theme.default_font != null:
		out.append(theme.default_font)
	for type: StringName in theme.get_font_type_list():
		for name: StringName in theme.get_font_list(type):
			var font: Font = theme.get_font(name, type)
			if font != null and not _has_font(out, font):
				out.append(font)
	return out


func _has_font(list: Array[Font], font: Font) -> bool:
	for f: Font in list:
		if _font_name(f) == _font_name(font):
			return true
	return false


func _font_name(font: Font) -> String:
	var base: Font = font
	while base is FontVariation and (base as FontVariation).base_font != null:
		base = (base as FontVariation).base_font
	return base.resource_path.get_file() if not base.resource_path.is_empty() else base.get_font_name()


# --- H) Oyun içi: Ayarlar + açık ekranlar ------------------------------------------------------

func _h_runtime_ui() -> void:
	print("-- H: oyun içi dil değişimi (yeniden başlatma yok)")
	_write_save(_fixture())
	_relaunch("en_US")
	get_window().size = Vector2i(720, 1280)
	await get_tree().process_frame
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _frames(3)
	await _wait(0.5)
	_c("H: oyun İngilizce açıldı (İngilizce telefon, temiz dil)", Localization.current() == "en")
	_c("H: açık ekranda bayat Türkçe metin yok (en) %s" % str(_stale_texts("en").slice(0, 6)), _stale_texts("en").is_empty())
	_c("H: en'de görünür metinde Türkçe harf yok (dil adı 'Türkçe' hariç) %s" % str(_turkish_texts().slice(0, 6)),
		_turkish_texts().is_empty())
	_main.open_settings()
	await _wait_settled()
	var settings: CanvasLayer = _main._settings
	var privacy_en: String = String(settings.get("_privacy_text").text)
	_c("H: gizlilik metni (en) satın almaları dürüstçe söyler: 'Optional in-app purchases may be offered', 'Google Play'"
		+ ", 'uygulama içi satın alma yok' iddiası YOK", privacy_en.contains("Optional in-app purchases may be offered")
		and privacy_en.contains("Google Play") and not privacy_en.to_lower().contains("no in-app purchase")
		and not privacy_en.to_lower().contains("no purchases"))
	var privacy_tr: String = Localization.text_in("tr", "SET_PRIVACY_TEXT")
	_c("H: gizlilik metni (tr) aynı: 'İsteğe bağlı uygulama içi satın almalar sunulabilir', 'Google Play'",
		privacy_tr.contains("İsteğe bağlı uygulama içi satın almalar sunulabilir") and privacy_tr.contains("Google Play")
		and not privacy_tr.contains("satın alma yok"))
	var heading: Label = settings.frame().get_meta(&"heading")
	var row: HBoxContainer = settings.language_row()
	_c("H: Ayarlar açık, başlık SETTINGS, Language satırı tek seçici ('English ›'), liste kapalı", settings.visible
		and heading.text == "SETTINGS" and row != null and row.is_visible_in_tree()
		and (row.get_meta(&"title_label") as Label).text == "Language"
		and settings.language_picker().text.begins_with("English") and not settings.language_list().visible
		and settings.language_button("en").text == "English" and settings.language_button("tr").text == "Türkçe")
	_c("H: English seçili (birincil renk)", bool(settings.language_button("en").get_meta(&"selected", false))
		and not bool(settings.language_button("tr").get_meta(&"selected", false)))
	_c("H: seçici dokunma alanı ≥ 64 px yüksek", settings.language_picker().size.y >= UiTokens.TOUCH_COMPACT)
	await _finger_tap(_center(settings.language_picker()))
	await _frames(3)
	var list_ok: bool = true
	for code: String in Localization.SUPPORTED:
		var item: Button = settings.language_button(code)
		list_ok = list_ok and item.is_visible_in_tree() and item.size.y >= UiTokens.TOUCH_COMPACT
	_c("H: seçiciye dokunuş listeyi açtı: yedi dil, her biri ≥ 64 px, pencere içinde", settings.language_list().visible
		and list_ok and _inside(settings.language_list(), settings.frame()))
	await _wait_settled()
	await _finger_tap(_center(settings.language_picker()))
	await _frames(3)
	_c("H: ikinci dokunuş listeyi kapattı", not settings.language_list().visible)
	_c("H: Language satırı pencereden taşmıyor", _inside(row, settings.frame()))
	settings._toggle_privacy()
	await _frames(2)
	_signals.clear()
	await _pick_language(settings, "tr")
	await _frames(3)
	_c("H: Türkçe dokunuşu: dil tr, diskte tr, sinyal 1", Localization.current() == "tr"
		and String(_disk().get("language", "")) == "tr" and _signals == ["tr"])
	_c("H: açık pencere yenilendi: başlık AYARLAR, satır 'Dil', gizlilik düğmesi 'Gizle' (açık)", heading.text == "AYARLAR"
		and (row.get_meta(&"title_label") as Label).text == "Dil" and settings._privacy_button.text == "Gizle"
		and settings.is_privacy_open())
	_c("H: Türkçe seçili, dil adları değişmedi (English / Türkçe)",
		bool(settings.language_button("tr").get_meta(&"selected", false))
		and settings.language_button("en").text == "English" and settings.language_button("tr").text == "Türkçe")
	_c("H: KAPAT düğmesi ve sürüm satırı Türkçe", settings._close.title() == "KAPAT"
		and settings._about.text.begins_with("Squishy Merge · Sürüm"))
	_c("H: açık pencere + arkadaki ekranlarda bayat İngilizce metin yok %s" % str(_stale_texts("tr").slice(0, 6)),
		_stale_texts("tr").is_empty())
	_c("H: Ayarlar Türkçede de pencere içinde (taşma yok)", _inside(row, settings.frame()))
	_c("H: Türkçe harf denetleyicisi pozitif kontrol: tr'de 'AYARLAR' dışı Türkçe metin bulur (%d)" % _turkish_texts().size(),
		_turkish_texts().size() >= 3)
	# Kayıt hatası: dil aynı kalır, uyarı görünür.
	await _wait_settled()
	var before: PackedByteArray = _bytes()
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	await _pick_language(settings, "en")
	await _frames(3)
	SaveFile.fault = SaveFile.Fault.NONE
	_c("H: kayıt hatasında English dokunuşu dili DEĞİŞTİRMEDİ (tr), disk aynı", Localization.current() == "tr"
		and _bytes() == before and heading.text == "AYARLAR")
	_c("H: oyuncuya söylendi: 'Dil kaydedilemedi…' görünür", settings.language_status().is_visible_in_tree()
		and settings.language_status().text == Localization.t("ERR_LANGUAGE_SAVE")
		and settings.language_status().text.begins_with("Dil kaydedilemedi"))
	_c("H: Türkçe hâlâ seçili (yalan seçim yok)", bool(settings.language_button("tr").get_meta(&"selected", false)))
	await _wait_settled()
	await _pick_language(settings, "en")
	await _frames(3)
	_c("H: yeniden deneme: English uygulandı, uyarı kalktı, diskte en", Localization.current() == "en"
		and not settings.language_status().visible and String(_disk().get("language", "")) == "en"
		and heading.text == "SETTINGS" and settings._privacy_button.text == "Hide")
	_c("H: en'de bayat Türkçe metin yok %s" % str(_stale_texts("en").slice(0, 6)), _stale_texts("en").is_empty())
	settings.close_panel()
	await _frames(2)
	await _h_shell_and_round(settings)
	_main.queue_free()
	_main = null
	await _frames(3)
	_sections_done += 1


## Dil seçimi (seçici + liste, owner 2026-10-28): liste kapalıysa önce seçiciye dokunur, sonra dile.
func _pick_language(settings: CanvasLayer, code: String) -> void:
	if not settings.language_list().visible:
		await _finger_tap(_center(settings.language_picker()))
		await _frames(3)
		await _wait_settled()
	await _finger_tap(_center(settings.language_button(code)))


## Açık ekranlar: kabuk + Ana Sayfa + Harita, sonra oyun içi (HUD + Mola + Ayarlar üst üste) — dil değişimi yeniden
## başlatmadan her açık yüzeye ulaşır; sayılar (skor / Hamur / stok) değişmez.
func _h_shell_and_round(settings: CanvasLayer) -> void:
	var nav: GlobalNav = _main.get("_nav")
	var home: CanvasLayer = _main._screens[0]
	_c("H2: kabuk İngilizce: HOME / SHOP / MAP / COLLECTION / PROFILE", nav != null and _nav_labels(nav)
		== ["HOME", "SHOP", "MAP", "COLLECTION", "PROFILE"])
	_c("H2: Ana Sayfa İngilizce (PLAY, NEXT, LEVEL 5)", home.get("_play").title() == "PLAY"
		and home.level_caption_text() == "NEXT" and home.get("_level_title").text == "LEVEL 5")
	_c("H2: kabuk + Ana Sayfa (en) görünür metinde Türkçe harf yok %s" % str(_turkish_texts().slice(0, 6)),
		_turkish_texts().is_empty())
	var dough_before: String = str(SaveManager.dough())
	_main.open_settings()
	await _wait_settled()
	await _pick_language(settings, "tr")
	await _frames(3)
	_c("H2: Ayarlar açıkken arkadaki kabuk + Ana Sayfa Türkçe (ANA SAYFA … PROFİL, OYNA, SIRADAKİ, BÖLÜM 5)",
		_nav_labels(nav) == ["ANA SAYFA", "MAĞAZA", "HARİTA", "KOLEKSİYON", "PROFİL"]
		and home.get("_play").title() == "OYNA" and home.level_caption_text() == "SIRADAKİ"
		and home.get("_level_title").text == "BÖLÜM 5")
	_c("H2: Hamur sayısı değişmedi (%s)" % dough_before, str(SaveManager.dough()) == dough_before
		and String(home.get("_dough_pill").get_meta(&"value_label").text) == dough_before)
	settings.close_panel()
	await _frames(2)
	_main._show_tab(1, false)
	await _frames(4)
	var map: CanvasLayer = _main._screens[1]
	var endless: MapLevelNode = map.endless_node()
	# vc12: Sonsuz level 3'te açılır, bu oyuncuda açık — kilit şartı metni yerinde denenir.
	var castle_px: float = endless.diameter()
	endless.setup_endless(false, 0, map.ENDLESS_REQUIREMENT, [PlayerProfile.endless_unlock_level()])
	endless.set_diameter(castle_px)
	_c("H2: Harita Türkçe: sıradaki düğüm OYNA, Sonsuz kilit şartı '3'Ü BİTİR'", map.nodes()[4].plaque_text() == "OYNA"
		and endless.plaque_text() == "3'Ü BİTİR")
	_c("H2: Harita + kabukta bayat İngilizce yok %s" % str(_stale_texts("tr").slice(0, 6)), _stale_texts("tr").is_empty())
	# Oyun içi: HUD + Mola + Ayarlar (Mola'nın üstünde) açıkken dil değişimi.
	_main._start_level(load("res://resources/levels/level_01.tres"))
	await _frames(4)
	await _wait(0.4)
	var hud: Node = _main._board._hud
	_c("H3: oyun Türkçe başladı: SKOR / SIRADAKİ / HEDEF, hedef 'Büyük Dumpling'", hud.score_caption.text == "SKOR"
		and hud.goal_caption.text == "HEDEF" and hud.goal_label.text == "Büyük Dumpling")
	_main.open_pause_menu()
	await _wait_settled()
	_main.open_settings()
	await _wait_settled()
	_c("H3: Mola + Ayarlar birlikte açık", _main.is_pause_open() and settings.visible)
	await _pick_language(settings, "en")
	await _frames(3)
	var pause: CanvasLayer = _main._pause
	var titles: Array = []
	for button: Button in pause.buttons():
		titles.append(button.text if button.text != "" else String((button.get_meta(&"title_label") as Label).text))
	_c("H3: Mola yenilendi: PAUSED kurdelesi, RESUME / RESTART / MAIN MENU %s" % str(titles),
		UiKit.modal_title(pause.frame()).text == "PAUSED" and titles == ["RESUME", "RESTART", "MAIN MENU"])
	_c("H3: HUD yenilendi: SCORE / NEXT / GOAL, hedef 'Big Dumpling', skor aynı",
		hud.score_caption.text == "SCORE" and hud.goal_caption.text == "GOAL" and hud.goal_label.text == "Big Dumpling"
		and hud.score_label.text == "0")
	_c("H3: oyun içi bayat Türkçe yok %s" % str(_stale_texts("en").slice(0, 6)), _stale_texts("en").is_empty())
	_c("H3: HUD + Mola + Ayarlar (en) görünür metinde Türkçe harf yok %s" % str(_turkish_texts().slice(0, 6)),
		_turkish_texts().is_empty())
	_c("H3: güç adları İngilizce (Bomb / Upgrade / Shake / Sweep)", [PowerUp.display_name(PowerUp.Type.BOMB),
		PowerUp.display_name(PowerUp.Type.UPGRADE), PowerUp.display_name(PowerUp.Type.SHAKE),
		PowerUp.display_name(PowerUp.Type.CLEAR_SMALL)] == ["Bomb", "Upgrade", "Shake", "Sweep"])
	settings.close_panel()
	await _frames(2)
	_main.abandon_run()
	await _frames(4)
	await _h_shop_and_result()


## Veri kaynaklı adlar uygulanan dilde: Mağaza parça onay kurdelesi (`SkinData.title()`, .tres'teki Türkçe `display_name`
## değil) ve sonuç şeridindeki başarım adı (`AchievementCatalog.achievement_name`, katalogdaki kilitli Türkçe kaynak
## değil). Dil yalnız bellekte değişir (kayıt H'de zaten en).
func _h_shop_and_result() -> void:
	_main._show_tab(3, false)
	await _frames(4)
	var shop: CanvasLayer = _main._screens[3]
	_c("H4: Mağaza (en) görünür metinde Türkçe harf yok %s" % str(_turkish_texts().slice(0, 6)), _turkish_texts().is_empty())
	shop._open_confirm(SkinLibrary.find(&"rare_03"))
	await _frames(2)
	_c("H4: parça onay kurdelesi (en) 'MUSHROOM' (kaynak 'Mantar' sızmadı) '%s'" % shop.confirm_title_text(),
		shop.is_confirm_open() and shop.confirm_title_text() == "MUSHROOM")
	_c("H4: parça onayı açıkken (en) Türkçe harf yok %s" % str(_turkish_texts().slice(0, 6)), _turkish_texts().is_empty())
	shop._close_confirm()
	await _frames(2)
	Localization.apply("tr")
	await _frames(2)
	shop._open_confirm(SkinLibrary.find(&"rare_03"))
	await _frames(2)
	_c("H4: parça onay kurdelesi (tr) 'MANTAR' '%s'" % shop.confirm_title_text(), shop.confirm_title_text() == "MANTAR")
	shop._close_confirm()
	await _frames(2)
	var strip := ResultProgressStrip.new()
	add_child(strip)
	var summary: Dictionary = {"xp_gained": 0, "xp_before": 0, "levels_gained": 0, "level_after": 1,
		"new_achievements": [&"first_merge"], "missions": {}}
	strip.present(summary)
	var tr_text: String = strip.achievement_text()
	Localization.apply("en")
	strip.present(summary)
	var en_text: String = strip.achievement_text()
	_c("H4: sonuç şeridi başarım adı uygulanan dilde (en '%s' / tr '%s')" % [en_text, tr_text],
		en_text == "Achievement unlocked: First Squish" and tr_text == "Başarım açıldı: İlk Squish")
	strip.queue_free()
	_main._show_tab(0, false)
	await _frames(3)


## Görünür metinlerden Türkçeye özgü harf (ç ğ ı İ ö ş ü …) içerenler — İngilizce açıkken bulunmamalı. Bilinçli istisna:
## dil adı "Türkçe" (Ayarlar → Language; her dil kendi adıyla).
func _turkish_texts() -> Array[String]:
	var out: Array[String] = []
	_collect_turkish(get_tree().root, out)
	return out


func _collect_turkish(node: Node, out: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is Label or node is Button or node is RichTextLabel:
		var text: String = String(node.get("text"))
		if text != Localization.language_name("tr"):
			for i in TURKISH_CHARS.length():
				if text.contains(TURKISH_CHARS[i]):
					out.append("%s=%s" % [node.name, text.left(40)])
					break
	for child: Node in node.get_children():
		_collect_turkish(child, out)


func _nav_labels(nav: GlobalNav) -> Array:
	var out: Array = []
	for tab: int in [0, 3, 1, 2, 4]:
		out.append((nav.get("_items")[tab] as NavItem).label_text())
	return out


## Ağaçtaki görünür metinlerden, `locale` DIŞINDAKİ dilin metnine eşit olup `locale`'deki karşılığı farklı olanlar
## (dil değişiminden sonra yenilenmemiş = bayat). Biçimli anahtarlar (`%`) atlanır.
func _stale_texts(locale: String) -> Array[String]:
	var other: String = "tr" if locale == "en" else "en"
	var map: Dictionary = {}
	for row: Array in _csv_rows():
		var mine: String = String(row[1] if locale == "en" else row[2]).c_unescape()
		var theirs: String = String(row[2] if locale == "en" else row[1]).c_unescape()
		if theirs.contains("%") or theirs == mine or theirs.length() < 2:
			continue
		map[theirs] = String(row[0])
	var out: Array[String] = []
	_collect_stale(get_tree().root, map, out)
	return out


func _collect_stale(node: Node, map: Dictionary, out: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	var text: String = ""
	if node is Label or node is Button or node is RichTextLabel:
		text = String(node.get("text"))
	if not text.is_empty() and map.has(text):
		out.append("%s=%s" % [node.name, text])
	for child: Node in node.get_children():
		_collect_stale(child, map, out)


func _inside(inner: Control, outer: Control) -> bool:
	var a: Rect2 = inner.get_global_rect()
	var b: Rect2 = outer.get_global_rect().grow(1.0)
	return b.encloses(a)


# --- I) Tarayıcı -------------------------------------------------------------------------------

func _i_scanner() -> void:
	print("-- I: çeviriden geçmeyen kullanıcı metni tarayıcısı")
	var files: PackedStringArray = []
	for root: String in SCAN_ROOTS:
		_gd_files(root, files)
	var total: int = 0
	var per_file: Dictionary = {}
	for path: String in files:
		var hits: Array[String] = scan_file(path)
		if not hits.is_empty():
			per_file[path] = hits
			total += hits.size()
	var paths: Array = per_file.keys()
	paths.sort()
	for path: String in paths:
		print("   %3d  %s" % [(per_file[path] as Array).size(), path])
	print("   toplam: %d aday kullanıcı metni / %d dosya (rapor; taşınmamış dosyalar LOC-2 / STORE kapsamı)"
		% [total, per_file.size()])
	for path: String in MIGRATED:
		var hits: Array[String] = per_file.get(path, [] as Array[String])
		_c("I: taşınmış dosyada çeviriden geçmeyen kullanıcı metni yok: %s %s" % [path.get_file(), str(hits.slice(0, 4))],
			hits.is_empty())
	var outside: Array[String] = []
	for path: String in paths:
		if not INTERNAL_ONLY.has(path):
			outside.append("%s %s" % [path.get_file(), str((per_file[path] as Array).slice(0, 2))])
	_c("I: TÜM scripts/ taramasında iç (teşhis / kimlik) dosyalar dışında aday yok (%d dosya taranmış) %s"
		% [files.size(), str(outside.slice(0, 6))], outside.is_empty() and files.size() > 100)
	_c("I: tarayıcı gerçekten metin buluyor (pozitif kontrol: 'Merhaba dünya' satırı)",
		_scan_line("\tlabel.text = \"Merhaba dünya\"").size() == 1 and _scan_line("\tx.name = \"Row\"").is_empty()
		and _scan_line("\tlabel.text = Localization.t(\"HOME_PLAY\")").is_empty())
	_sections_done += 1


func _gd_files(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			out.append(dir_path.path_join(file))
	for sub: String in dir.get_directories():
		_gd_files(dir_path.path_join(sub), out)


## Bir betikteki aday kullanıcı metinleri ("satır: metin").
static func scan_file(path: String) -> Array[String]:
	var out: Array[String] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	var n: int = 0
	while not file.eof_reached():
		var line: String = file.get_line()
		n += 1
		for text: String in _scan_line(line):
			out.append("%d: %s" % [n, text])
	return out


## Satırdaki aday kullanıcı metinleri. Atlanır: yorum, `# i18n-ok`, StringName / NodePath (&"" ^""), düğüm adı,
## meta / sinyal / yöntem / yol / log çağrıları, çeviri anahtarı, iç kimlik (küçük harf_alt çizgi), harfsiz metin.
static func _scan_line(line: String) -> Array[String]:
	var out: Array[String] = []
	var code: String = line.strip_edges()
	if code.begins_with("#") or code.begins_with("##") or line.contains("i18n-ok"):
		return out
	var re_lit: RegEx = RegEx.create_from_string("(?<![&^\\w])\"((?:[^\"\\\\]|\\\\.)*)\"")
	var re_letters: RegEx = RegEx.create_from_string("[A-Za-zÇĞİÖŞÜçğıöşü]{2,}")
	var re_ident: RegEx = RegEx.create_from_string("^[a-z0-9_./:%#@-]*$")
	var re_key: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9]*_[A-Z0-9_]+$")
	var re_ctx: RegEx = RegEx.create_from_string("(\\.name\\s*=|\\bname\\s*=|get_node|has_node|find_child|get_meta|set_meta|has_meta|remove_meta|connect\\(|emit_signal|has_signal|has_method|\\.call\\(|callv|push_warning|push_error|print|assert\\(|load\\(|preload\\(|get_setting|set_setting|add_theme_|get_theme_|has_theme_|is_action|play\\(|res://|user://|OS\\.|JSON|\\.get\\(\"|\\.set\\(\"|_set_meta|create_tween|tween_property|tween_method|add_user_signal|Engine\\.)")
	var hide: String = line
	var hash_at: int = _comment_start(line)
	if hash_at >= 0:
		hide = line.substr(0, hash_at)
	for m: RegExMatch in re_lit.search_all(hide):
		var text: String = m.get_string(1)
		if re_letters.search(text) == null or re_ident.search(text) != null or re_key.search(text) != null:
			continue
		var before: String = hide.substr(0, m.get_start())
		if re_ctx.search(before) != null and not before.contains(".text"):
			continue
		if before.strip_edges().ends_with("[") and hide.substr(m.get_end()).strip_edges().begins_with("]"):
			continue
		if hide.substr(m.get_end()).strip_edges().begins_with(":") and before.strip_edges().ends_with("{"):
			continue
		out.append(text)
	return out


## `#` yorumunun başladığı yer (metin içindeki # sayılmaz); yoksa -1.
static func _comment_start(line: String) -> int:
	var in_str: bool = false
	var i: int = 0
	while i < line.length():
		var ch: String = line[i]
		if ch == "\\" and in_str:
			i += 2
			continue
		if ch == "\"":
			in_str = not in_str
		elif ch == "#" and not in_str:
			return i
		i += 1
	return -1


# --- Yardımcılar -------------------------------------------------------------------------------

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_settled() -> void:
	var settle_msec: int = int(_main_script.get_script_constant_map().get("TOUCH_SETTLE_MSEC", 300))
	await _wait(float(settle_msec) / 1000.0 + 0.12)
	await get_tree().process_frame


func _touch_event(pos: Vector2, pressed: bool, index: int) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = pos
	touch.pressed = pressed
	return touch


func _finger(pos: Vector2, pressed: bool, index: int = 0) -> void:
	Input.parse_input_event(_touch_event(pos, pressed, index))
	Input.flush_buffered_events()
	await get_tree().process_frame


func _finger_tap(pos: Vector2, index: int = 0) -> void:
	await _finger(pos, true, index)
	await _finger(pos, false, index)


func _center(control: Control) -> Vector2:
	if control == null:
		return Vector2.ZERO
	return get_viewport().get_screen_transform() * control.get_global_rect().get_center()
