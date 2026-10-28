extends Node
## Yerelleştirme grup B (LOC-2) — meta ekranları: Koleksiyon, Profil, başarımlar, unvanlar, görevler, günlük ödüller,
## sandıklar, Meydan Okuma. `localization/meta.csv` (`keys,en,tr`) + `tools/localization_test` (LOC-1, altyapı) üstüne.
## Headless. SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_localization_meta/` altına yönlendirilir; sonunda geri döner.
##
##   godot --headless --audio-driver Dummy --path . res://tools/localization_meta_test.tscn
##
## Bölümler:
##   A CSV          meta.csv: anahtar biçimi / benzersiz (tüm CSV'lerle), boş yok, en / tr yer tutucuları aynı sırada,
##                  içe aktarılmış çeviri CSV ile aynı, Türkçe harfler korunmuş
##   B dinamik      her parça (COLL_PIECE_<ID>), başarım (ACH_<ID>_NAME / _DESC), unvan (TITLE_<ID>), rarity, görev başlığı
##                  (_ONE dahil) anahtarı var; TR metni kilitli Türkçe kaynakla AYNI (katalog / .tres); EN ≠ anahtar
##   C eksik anahtar  grup B dosyalarındaki her UPPER_SNAKE anahtar literali yüklü bir çeviride var
##   D tarayıcı     grup B dosyalarında çeviriden geçmeyen kullanıcı metni 0 (LOC-1 tarayıcısı, `# i18n-ok` istisna)
##   E oyun içi     EN varsayılan (Türkçe telefon, temiz dil); açık pencereyle EN ↔ TR: Koleksiyon detayı, Profil +
##                  başarımlar + unvan seçici, GÖREVLER, Günlük Ödüller, Bonus Sandık, Meydan Okuma merkezi — metin
##                  yenilendi (bayat dil metni yok), pencere açık kaldı, taşma yok (720×1280, 1080×2340, 320×568)
##   F kalıcılık    tr seç → yeniden aç → tr; en seç → yeniden aç → en
##   G temizlik     sahibin kaydı değişmedi, kayıt yolu geri döndü, dil başlangıçtaki gibi

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const LOC_TEST: GDScript = preload("res://tools/localization_test.gd")
const DIR: String = "user://qa_localization_meta"
const PATH: String = DIR + "/save.json"
const CSV_DIR: String = "res://localization/"
const META_CSV: String = "meta.csv"
const SECTIONS: int = 7
## Grup B dosyaları (LOC-2 kapsamı).
const GROUP_B: PackedStringArray = [
	"res://scripts/ui/collection_screen.gd", "res://scripts/ui/collection_skin_card.gd",
	"res://scripts/ui/collectible_stage.gd", "res://scripts/ui/skin_swatch.gd", "res://scripts/game/skin_library.gd",
	"res://scripts/game/skin_data.gd", "res://scripts/game/skin_entry.gd",
	"res://scripts/ui/profile_screen.gd", "res://scripts/ui/profile_showcase_slot.gd", "res://scripts/ui/profile_stat_tile.gd",
	"res://scripts/ui/player_level_badge.gd", "res://scripts/ui/player_level_bar.gd", "res://scripts/ui/avatar_button.gd",
	"res://scripts/game/player_profile.gd",
	"res://scripts/ui/achievements_overlay.gd", "res://scripts/ui/achievement_card.gd", "res://scripts/ui/achievement_badge.gd",
	"res://scripts/game/achievement_catalog.gd", "res://scripts/ui/title_selector.gd", "res://scripts/ui/title_row.gd",
	"res://scripts/ui/missions_overlay.gd", "res://scripts/ui/mission_card.gd", "res://scripts/game/missions.gd",
	"res://scripts/ui/daily_rewards_popup.gd", "res://scripts/game/daily_reward.gd", "res://scripts/game/daily_rewards.gd",
	"res://scripts/ui/streak_strip.gd", "res://scripts/game/daily_chest_reward.gd", "res://scripts/game/daily_chest_loot.gd",
	"res://scripts/ui/bonus_chest_info.gd", "res://scripts/game/chest_reward.gd", "res://scripts/game/chest_system.gd",
	"res://scripts/ui/daily_challenge_overlay.gd", "res://scripts/game/daily_challenge.gd",
	"res://scripts/ui/evolution_strip.gd", "res://scripts/ui/attention_badge.gd", "res://scripts/ui/offer_card.gd",
	"res://scripts/ui/reward_gem.gd", "res://scripts/i18n/meta_text.gd",
]
const SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(1080, 2340), Vector2i(320, 568)]

var _main: Node2D
var _fails: int = 0
var _checks: int = 0
var _sections_done: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _saved_path: String = ""
var _locale_before: String = ""
var _window_before: Vector2i = Vector2i.ZERO
var _owner_state: Dictionary = {}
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
	_window_before = get_window().size
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	get_tree().create_timer(480.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 480 s'de bitmedi")
			_teardown()
			get_tree().quit(2))

	Localization.ensure_loaded()
	_a_csv()
	_b_dynamic()
	_c_missing_keys()
	_d_scanner()
	await _e_runtime()
	_f_persistence()

	_teardown()
	print("-- G: temizlik")
	_c("G: sahibin gerçek kaydı ve kardeş .tmp / .bak adları DEĞİŞMEDİ", _owner_snapshot() == _owner_state)
	_c("G: SaveManager gerçek yola döndü, test klasörü silindi", SaveManager.save_path == _saved_path
		and not DirAccess.dir_exists_absolute(DIR))
	_c("G: dil başlangıçtaki gibi (%s)" % _locale_before, Localization.current() == _locale_before)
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
	if _window_before != Vector2i.ZERO:
		get_window().size = _window_before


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


## Uygulamanın açılışını taklit eder (LOC-1 testiyle aynı yol): telefon dili `phone`, sonra SaveManager açılışı.
func _relaunch(phone: String) -> String:
	TranslationServer.set_locale(phone)
	SaveManager.load_game()
	return SaveManager.apply_saved_language()


func _write_save(data: Dictionary) -> void:
	_remove_files()
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


## Oyunu bitmiş, birkaç parçası / başarımı olan bir oyuncu (vitrin dolu; detayda üç durum da var).
func _fixture() -> Dictionary:
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	d.erase("language")
	d["onboarding_completed"] = true
	d["age_ad_band"] = "ADULT"
	d["powerup_starter_granted"] = true
	d["last_login_date"] = Time.get_date_string_from_system()
	d["highest_level_unlocked"] = 5
	d["level_stars"] = {"1": 3, "2": 2, "3": 1, "4": 2}
	d["dough"] = 1234
	d["unlocked_skins"] = ["common_02", "common_05", "rare_02", "epic_01"]
	d["profile_showcase"] = ["common_02", "rare_02", "epic_01"]
	d["powerups"] = {"bomb": 3, "upgrade": 3, "shake": 2, "clear_small": 2}
	return d


# --- A) CSV ------------------------------------------------------------------------------------

## [anahtar, en, tr] satırları; `only` boş değilse yalnız o dosya.
func _csv_rows(only: String = "") -> Array:
	var out: Array = []
	var dir: DirAccess = DirAccess.open(CSV_DIR)
	if dir == null:
		return out
	var names: PackedStringArray = []
	for file: String in dir.get_files():
		if file.ends_with(".csv") and (only.is_empty() or file == only):
			names.append(file)
	names.sort()
	for name: String in names:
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
			out.append([line[0], line[en] if en >= 0 and en < line.size() else "",
				line[tr_col] if tr_col >= 0 and tr_col < line.size() else ""])
	return out


func _a_csv() -> void:
	print("-- A: meta.csv bütünlüğü")
	var rows: Array = _csv_rows(META_CSV)
	var all_rows: Array = _csv_rows()
	_c("A: meta.csv var ve yüklendi (%d anahtar; meta.en / meta.tr kayıtlı)" % rows.size(), rows.size() > 100
		and Localization.loaded_paths().has(CSV_DIR + "meta.en.translation")
		and Localization.loaded_paths().has(CSV_DIR + "meta.tr.translation"))
	var seen: Dictionary = {}
	var duplicates: Array[String] = []
	for row: Array in all_rows:
		if seen.has(row[0]):
			duplicates.append(String(row[0]))
		seen[row[0]] = true
	var re_key: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9]*_[A-Z0-9_]+$")
	var re_fmt: RegEx = RegEx.create_from_string("%[-0-9.]*[dsfx%]")
	var bad_keys: Array[String] = []
	var empty: Array[String] = []
	var placeholder: Array[String] = []
	var unresolved: Array[String] = []
	var same_as_key: Array[String] = []
	for row: Array in rows:
		var key: String = row[0]
		if re_key.search(key) == null:
			bad_keys.append(key)
		if String(row[1]).strip_edges().is_empty() or String(row[2]).strip_edges().is_empty():
			empty.append(key)
		var fmt_en: Array = re_fmt.search_all(row[1]).map(func(m: RegExMatch) -> String: return m.get_string())
		var fmt_tr: Array = re_fmt.search_all(row[2]).map(func(m: RegExMatch) -> String: return m.get_string())
		if fmt_en != fmt_tr:
			placeholder.append(key)
		if Localization.text_in("en", key) != String(row[1]).c_unescape() \
				or Localization.text_in("tr", key) != String(row[2]).c_unescape():
			unresolved.append(key)
		if String(row[1]) == key:
			same_as_key.append(key)
	_c("A: anahtarlar tüm CSV'lerde benzersiz (core + meta + …) %s" % str(duplicates), duplicates.is_empty())
	_c("A: anahtar biçimi UPPER_SNAKE + alan öneki %s" % str(bad_keys), bad_keys.is_empty())
	_c("A: boş en / tr yok %s" % str(empty), empty.is_empty())
	_c("A: en / tr biçim yer tutucuları aynı sırada %s" % str(placeholder), placeholder.is_empty())
	_c("A: içe aktarılmış çeviri CSV ile aynı (en + tr; yeniden içe aktarma gerekmiyor) %s" % str(unresolved.slice(0, 8)),
		unresolved.is_empty())
	_c("A: hiçbir İngilizce metin anahtarın kendisi değil %s" % str(same_as_key), same_as_key.is_empty())
	var turkish: String = "çÇğĞıİöÖşŞüÜ"
	var tr_glyphs: int = 0
	for row: Array in rows:
		for i in turkish.length():
			if String(row[2]).contains(turkish[i]):
				tr_glyphs += 1
				break
	_c("A: Türkçe metinler Türkçe harfleri koruyor (%d satırda ç/ğ/ı/İ/ö/ş/ü)" % tr_glyphs, tr_glyphs >= 60
		and Localization.text_in("tr", "COLL_TITLE") == "KOLEKSİYON" and Localization.text_in("tr", "PROF_TITLE") == "PROFİL")
	_c("A: terimler (owner): Collection/Koleksiyon, Profile/Profil, Challenges/Meydan Okuma, Dough/Hamur, Power-ups/Güçler",
		Localization.text_in("en", "COLL_TITLE") == "COLLECTION" and Localization.text_in("en", "PROF_TITLE") == "PROFILE"
		and Localization.text_in("tr", "CHAL_TITLE") == "MEYDAN OKUMA" and Localization.text_in("en", "CHAL_TITLE") == "CHALLENGE"
		and Localization.text_in("en", "DAILY_DOUGH_AMOUNT").contains("DOUGH")
		and Localization.text_in("tr", "DAILY_DOUGH_AMOUNT").contains("HAMUR")
		and Localization.text_in("en", "PROF_POWERS") == "POWER-UPS" and Localization.text_in("tr", "PROF_POWERS") == "GÜÇLER"
		and Localization.text_in("en", "DAILY_TITLE") == "DAILY REWARDS"
		and Localization.text_in("tr", "DAILY_TITLE") == "GÜNLÜK ÖDÜLLER")
	_c("A: Türkçe 'level' / 'merge' yok (Bölüm / Birleşme terimleri)", _tr_rows_without(rows, ["level", "merge"]).is_empty())
	_sections_done += 1


func _tr_rows_without(rows: Array, words: Array) -> Array[String]:
	var out: Array[String] = []
	for row: Array in rows:
		var lower: String = String(row[2]).to_lower()
		for word: String in words:
			if lower.contains(word):
				out.append(String(row[0]))
	return out


# --- B) Dinamik anahtarlar -------------------------------------------------------------------------

func _b_dynamic() -> void:
	print("-- B: dinamik anahtarlar (parça / başarım / unvan / rarity / görev)")
	var piece_bad: Array[String] = []
	var pieces_en: Array[String] = []
	for skin: SkinData in SkinLibrary.all():
		var key: String = skin.name_key()
		if not Localization.has_key(key) or Localization.text_in("tr", key) != skin.display_name \
				or Localization.text_in("en", key).is_empty():
			piece_bad.append(String(skin.id))
		pieces_en.append(Localization.text_in("en", key))
	_c("B: 20 parçanın hepsinde COLL_PIECE_<ID>; TR metni .tres adıyla aynı %s" % str(piece_bad),
		SkinLibrary.total_count() == 20 and piece_bad.is_empty())
	print("   parça adları (en): %s" % ", ".join(pieces_en))
	var ach_bad: Array[String] = []
	for entry: Dictionary in AchievementCatalog.ACHIEVEMENTS:
		var id: String = String(entry["id"]).to_upper()
		if Localization.text_in("tr", "ACH_%s_NAME" % id) != String(entry["name"]) \
				or Localization.text_in("tr", "ACH_%s_DESC" % id) != String(entry["description"]) \
				or Localization.text_in("en", "ACH_%s_NAME" % id).is_empty() \
				or Localization.text_in("en", "ACH_%s_DESC" % id).is_empty():
			ach_bad.append(id)
	_c("B: 12 başarımın ad + açıklama anahtarı; TR = kilitli katalog (§5.9) %s" % str(ach_bad), ach_bad.is_empty())
	var title_bad: Array[String] = []
	for entry: Dictionary in AchievementCatalog.TITLES:
		var key: String = "TITLE_" + String(entry["id"]).to_upper()
		if Localization.text_in("tr", key) != String(entry["name"]) or Localization.text_in("en", key).is_empty():
			title_bad.append(key)
	_c("B: 9 unvanın anahtarı; TR = katalog %s" % str(title_bad), title_bad.is_empty())
	var rarity_ok: bool = true
	for rarity: int in [SkinData.Rarity.COMMON, SkinData.Rarity.RARE, SkinData.Rarity.EPIC, SkinData.Rarity.LEGENDARY]:
		rarity_ok = rarity_ok and Localization.has_key("COLL_RARITY_" + SkinData.rarity_name(rarity as SkinData.Rarity).to_upper())
	_c("B: dört rarity anahtarı var", rarity_ok)
	var mission_bad: Array[String] = []
	for entry: Dictionary in Missions.CATALOG:
		var key: String = String(Missions.TITLE_FORMATS[entry["metric"]])
		for k: String in [key, key + "_ONE"]:
			if not Localization.has_key(k):
				mission_bad.append(k)
	_c("B: görev başlık anahtarları (çoğul + _ONE) var %s" % str(mission_bad), mission_bad.is_empty())
	Localization.apply("en", false)
	var en_ok: bool = (SkinData.rarity_display_upper(SkinData.Rarity.RARE) == "RARE"
		and SkinEntry.find(&"common_02").display_name == "Sesame"
		and AchievementCatalog.achievement_name(&"first_merge") == "First Squish"
		and AchievementCatalog.title_name(&"bilinmeyen") == "Merger"
		and Missions.title(&"daily_clear") == "Clear 1 level" and Missions.title(&"weekly_clears") == "Clear 5 levels"
		and PlayerProfile.display_name() == "Player" and SkinEntry.default_entry().display_name == "Default")
	_c("B: EN: RARE · Sesame · First Squish · bilinmeyen unvan → Merger · 'Clear 1 level' (tekil) · Player · Default", en_ok)
	var chest := ChestReward.new()
	chest.dough = 25
	chest.rarity = SkinData.Rarity.EPIC
	chest.is_duplicate = true
	var en_chest: bool = chest.description() == "+25 Dough" and chest.note() == "You own every Epic Squishy"
	Localization.apply("tr", false)
	var tr_ok: bool = (SkinData.rarity_display_upper(SkinData.Rarity.RARE) == "NADİR"
		and SkinData.rarity_display_upper(SkinData.Rarity.LEGENDARY) == "EFSANEVİ"
		and SkinEntry.find(&"common_02").display_name == "Susamlı"
		and Missions.title(&"daily_clear") == "1 bölüm tamamla" and Missions.title(&"daily_merges") == "15 birleşme yap"
		and PlayerProfile.display_name() == "Oyuncu" and chest.description() == "+25 Hamur"
		and chest.note() == "Epik Squishy'lerin tamamı sende")
	_c("B: TR: NADİR / EFSANEVİ (Türkçe İ) · Susamlı · '1 bölüm tamamla' · Oyuncu · sandık '+25 Hamur' / 'Epik …'",
		tr_ok)
	_c("B: EN sandık: '+25 Dough' / 'You own every Epic Squishy'", en_chest)
	Localization.apply("en", false)
	_sections_done += 1


# --- C) Eksik anahtar -------------------------------------------------------------------------------

func _c_missing_keys() -> void:
	print("-- C: grup B dosyalarındaki anahtar literalleri")
	# Önek literalleri ("COLL_PIECE_" …) anahtar değil: alt çizgiyle bitmeyenler sayılır.
	var re_lit: RegEx = RegEx.create_from_string("(?<![&^\\w])\"([A-Z][A-Z0-9]*_[A-Z0-9_]*[A-Z0-9])\"")
	var missing: Array[String] = []
	var found: int = 0
	for path: String in GROUP_B:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			missing.append("dosya yok: " + path)
			continue
		var n: int = 0
		while not file.eof_reached():
			var line: String = file.get_line()
			n += 1
			if line.strip_edges().begins_with("#"):
				continue
			for m: RegExMatch in re_lit.search_all(line):
				found += 1
				var key: String = m.get_string(1)
				if not Localization.has_key(key):
					missing.append("%s:%d %s" % [path.get_file(), n, key])
	_c("C: %d anahtar literalinin hepsi yüklü bir çeviride var %s" % [found, str(missing.slice(0, 8))],
		found > 100 and missing.is_empty())
	_sections_done += 1


# --- D) Tarayıcı -------------------------------------------------------------------------------------

func _d_scanner() -> void:
	print("-- D: çeviriden geçmeyen kullanıcı metni (LOC-1 tarayıcısı)")
	var total: int = 0
	var bad: Array[String] = []
	for path: String in GROUP_B:
		var hits: Array[String] = LOC_TEST.scan_file(path)
		total += hits.size()
		if not hits.is_empty():
			bad.append("%s %s" % [path.get_file(), str(hits.slice(0, 3))])
	_c("D: %d grup B dosyasında çeviriden geçmeyen kullanıcı metni 0 (bulunan %d) %s" % [GROUP_B.size(), total, str(bad)],
		total == 0)
	_sections_done += 1


# --- E) Oyun içi --------------------------------------------------------------------------------------

func _e_runtime() -> void:
	print("-- E: oyun içi EN varsayılan + açık pencereyle EN ↔ TR")
	_write_save(_fixture())
	_c("E: İngilizce telefon + temiz dil → en (seçim yoksa telefonun dili, owner 2026-10-28)", _relaunch("en_US") == "en")
	get_window().size = SIZES[0]
	await get_tree().process_frame
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _frames(3)
	await _wait(0.5)
	await _collection_case()
	await _profile_case()
	await _missions_case()
	await _daily_case()
	await _chest_info_case()
	await _challenge_case()
	_main.queue_free()
	_main = null
	await _frames(3)
	_sections_done += 1


func _switch(code: String) -> void:
	var outcome: int = Localization.change_language(code)
	await _frames(3)
	if outcome == SaveFile.Outcome.FAILED:
		_c("E: dil kaydı yazılamadı (%s)" % code, false)


## Koleksiyon: EN albüm + açık detay (sahip / vitrinde / kilitli) → TR (detay açık kalır) → EN.
func _collection_case() -> void:
	_main._show_tab(2, false)
	await _wait_settled()
	var screen = _main._screens[2]
	_c("E Koleksiyon EN: kurdele COLLECTION, kart 'Sesame', VİTRİN çipi 'SHOWCASE 3/3'", screen.visible
		and screen.top_bar().title_text() == "COLLECTION" and _texts(screen.card(&"common_02")).has("Sesame")
		and _texts(screen.get_node("Root")).has("SHOWCASE 3/3"))
	screen.open_detail(&"common_05")
	await _frames(3)
	_c("E Koleksiyon EN detay (sahip, vitrin dolu): Scallion · OWNED · 'Showcase full (3/3) · swap one out.' · ADD TO SHOWCASE",
		screen.is_detail_open() and screen.detail_name_text() == "Scallion" and screen.detail_state_text() == "OWNED"
		and screen.detail_note_text() == "Showcase full (3/3) · swap one out."
		and screen.detail_primary_text() == "ADD TO SHOWCASE" and screen.detail_rarity_text() == "COMMON")
	_c("E Koleksiyon EN: bayat Türkçe yok %s" % str(_stale(screen, "en").slice(0, 6)), _stale(screen, "en").is_empty())
	await _overflow_sizes("Koleksiyon detayı", screen.detail_frame())
	await _switch("tr")
	_c("E Koleksiyon → TR (detay AÇIK kaldı): Yeşil Soğan · SAHİPSİN · VİTRİNE EKLE · YAYGIN · kurdele KOLEKSİYON",
		screen.is_detail_open() and screen.detail_name_text() == "Yeşil Soğan" and screen.detail_state_text() == "SAHİPSİN"
		and screen.detail_primary_text() == "VİTRİNE EKLE" and screen.detail_rarity_text() == "YAYGIN"
		and screen.top_bar().title_text() == "KOLEKSİYON" and _texts(screen.card(&"common_02")).has("Susamlı"))
	_c("E Koleksiyon TR: bayat İngilizce yok %s" % str(_stale(screen, "tr").slice(0, 6)), _stale(screen, "tr").is_empty())
	await _overflow_sizes("Koleksiyon detayı (TR)", screen.detail_frame())
	screen.open_detail(&"rare_02")
	await _frames(2)
	_c("E Koleksiyon TR vitrindeki parça: Kırmızı Biber · VİTRİNDE · 'Profil vitrininde · 2. yuva.' · AVATAR YAP + VİTRİNDEN ÇIKAR",
		screen.detail_name_text() == "Kırmızı Biber" and screen.detail_state_text() == "VİTRİNDE"
		and screen.detail_note_text() == "Profil vitrininde · 2. yuva." and screen.detail_primary_text() == "AVATAR YAP"
		and screen.detail_secondary_text() == "VİTRİNDEN ÇIKAR")
	await _overflow_sizes("Koleksiyon vitrin detayı (TR)", screen.detail_frame())
	await _switch("en")
	_c("E Koleksiyon → EN: Red Pepper · SHOWCASED · 'On your profile showcase · slot 2.' · SET AS AVATAR + REMOVE FROM SHOWCASE",
		screen.is_detail_open() and screen.detail_name_text() == "Red Pepper" and screen.detail_state_text() == "SHOWCASED"
		and screen.detail_note_text() == "On your profile showcase · slot 2." and screen.detail_primary_text() == "SET AS AVATAR"
		and screen.detail_secondary_text() == "REMOVE FROM SHOWCASE")
	await _overflow_sizes("Koleksiyon vitrin detayı (EN)", screen.detail_frame())
	screen.open_detail(&"legendary_01")
	await _frames(2)
	_c("E Koleksiyon EN kilitli: Golden Dough · LOCKED · GO TO SHOP · Dough fiyatı notta", screen.detail_name_text() == "Golden Dough"
		and screen.detail_state_text() == "LOCKED" and screen.detail_primary_text() == "GO TO SHOP"
		and screen.detail_note_text().begins_with("Found in chests") and screen.detail_note_text().ends_with("Dough in the Shop."))
	await _overflow_sizes("Koleksiyon kilitli detay (EN)", screen.detail_frame())
	screen.close_detail(false)
	await _frames(2)


## Profil: EN ekran → başarımlar AÇIK → TR → unvan seçici AÇIK → EN.
func _profile_case() -> void:
	_main._show_tab(4, false)
	await _wait_settled()
	var profile = _main._screens[4]
	_c("E Profil EN: kurdele PROFILE, ad Player, bölüm başlıkları SHOWCASE / ACHIEVEMENTS, istatistik MERGES",
		profile.visible and profile.top_bar().title_text() == "PROFILE" and profile.player_name_text() == "Player"
		and _texts(profile.section(&"showcase")).has("SHOWCASE") and _texts(profile.section(&"achievements")).has("ACHIEVEMENTS")
		and profile.stat_tile(&"merges").caption_text() == "MERGES"
		and profile.achievements_caption_text() == "YOUR NEXT GOALS")
	_c("E Profil EN: bayat Türkçe yok %s" % str(_stale(profile, "en").slice(0, 6)), _stale(profile, "en").is_empty())
	profile.open_achievements()
	await _frames(3)
	var overlay: AchievementsOverlay = profile.achievements_overlay()
	_c("E Başarımlar EN (AÇIK): kurdele ACHIEVEMENTS, 'First Squish' / 'Make your first merge.'", overlay.visible
		and MetaText.modal_title(overlay.frame()).text == "ACHIEVEMENTS"
		and overlay.card(&"first_merge").name_text() == "First Squish"
		and overlay.card(&"first_merge").description_text() == "Make your first merge.")
	await _overflow_sizes("Başarımlar (EN)", overlay.frame())
	await _switch("tr")
	_c("E Başarımlar → TR (pencere AÇIK kaldı): BAŞARIMLAR, 'İlk Squish', 'Unvan: Hamur Ustası'", overlay.visible
		and MetaText.modal_title(overlay.frame()).text == "BAŞARIMLAR"
		and overlay.card(&"first_merge").name_text() == "İlk Squish"
		and overlay.card(&"merge_100").title_text() == "Unvan: Hamur Ustası")
	_c("E Başarımlar + Profil TR: bayat İngilizce yok %s" % str(_stale(profile, "tr").slice(0, 6)),
		_stale(profile, "tr").is_empty())
	await _overflow_sizes("Başarımlar (TR)", overlay.frame())
	overlay.close(false)
	profile.open_title_selector()
	await _frames(3)
	var titles: TitleSelector = profile.title_selector()
	_c("E Unvanlar TR (AÇIK): UNVANLAR, varsayılan 'Birleştirici' SEÇİLİ UNVAN", titles.visible
		and MetaText.modal_title(titles.frame()).text == "UNVANLAR"
		and titles.row(&"birlestirici").name_text() == "Birleştirici"
		and titles.row(&"birlestirici").status_text() == "SEÇİLİ UNVAN")
	await _overflow_sizes("Unvanlar (TR)", titles.frame())
	await _switch("en")
	_c("E Unvanlar → EN (AÇIK kaldı): TITLES, Merger · SELECTED TITLE, kilitli 'Locked · Make 1000 merges in total.'",
		titles.visible and MetaText.modal_title(titles.frame()).text == "TITLES"
		and titles.row(&"birlestirici").name_text() == "Merger"
		and titles.row(&"birlestirici").status_text() == "SELECTED TITLE"
		and titles.row(&"efsane_birlestirici").status_text() == "Locked · Make 1000 merges in total.")
	_c("E Profil + unvanlar EN: bayat Türkçe yok %s" % str(_stale(profile, "en").slice(0, 6)), _stale(profile, "en").is_empty())
	await _overflow_sizes("Unvanlar (EN)", titles.frame())
	titles.close(false)
	await _frames(2)


func _missions_case() -> void:
	_main._show_tab(0, false)
	await _wait_settled()
	_main.open_missions()
	await _frames(3)
	var overlay: MissionsOverlay = _main._missions
	_c("E GÖREVLER EN (AÇIK): MISSIONS, 'Clear 1 level', CLAIM / DAILY", overlay.visible
		and MetaText.modal_title(overlay.frame()).text == "MISSIONS" and overlay.card(&"daily_clear").title_text() == "Clear 1 level"
		and _texts(overlay.section_header(Missions.PERIOD_DAILY)).has("DAILY"))
	await _overflow_sizes("Görevler (EN)", overlay.frame())
	await _switch("tr")
	_c("E GÖREVLER → TR (AÇIK kaldı): GÖREVLER, '1 bölüm tamamla', GÜNLÜK / Yarın yenilenir", overlay.visible
		and MetaText.modal_title(overlay.frame()).text == "GÖREVLER"
		and overlay.card(&"daily_clear").title_text() == "1 bölüm tamamla"
		and _texts(overlay.section_header(Missions.PERIOD_DAILY)).has("GÜNLÜK")
		and _texts(overlay.section_header(Missions.PERIOD_DAILY)).has("Yarın yenilenir"))
	_c("E GÖREVLER TR: bayat İngilizce yok %s" % str(_stale(overlay, "tr").slice(0, 6)), _stale(overlay, "tr").is_empty())
	await _overflow_sizes("Görevler (TR)", overlay.frame())
	await _switch("en")
	overlay.close_missions(false)
	await _frames(2)


func _daily_case() -> void:
	_main._show_tab(0, false)
	await _wait_settled()
	_main.open_daily_rewards()
	await _frames(3)
	var popup = _main._daily_rewards
	_c("E Günlük Ödüller EN (AÇIK): DAILY REWARDS, FREE CHEST, OPEN, WATCH AD, CLOSE", popup.visible
		and MetaText.modal_title(popup.frame()).text == "DAILY REWARDS" and _texts(popup.frame()).has("FREE CHEST")
		and popup.free_button().text == "OPEN" and popup.dough_button().text == "WATCH AD"
		and (popup.close_button() as SquishyButton).title() == "CLOSE" and popup.login_reward_text() == "+15 DOUGH")
	_c("E Günlük Ödüller EN: bayat Türkçe yok %s" % str(_stale(popup, "en").slice(0, 6)), _stale(popup, "en").is_empty())
	await _overflow_sizes("Günlük Ödüller (EN)", popup.frame())
	await _switch("tr")
	_c("E Günlük Ödüller → TR (AÇIK kaldı): GÜNLÜK ÖDÜLLER, ÜCRETSİZ SANDIK, AÇ, REKLAM İZLE, KAPAT, '+15 HAMUR'",
		popup.visible and MetaText.modal_title(popup.frame()).text == "GÜNLÜK ÖDÜLLER"
		and _texts(popup.frame()).has("ÜCRETSİZ SANDIK") and popup.free_button().text == "AÇ"
		and popup.dough_button().text == "REKLAM İZLE" and (popup.close_button() as SquishyButton).title() == "KAPAT"
		and popup.login_reward_text() == "+15 HAMUR")
	_c("E Günlük Ödüller TR: bayat İngilizce yok %s" % str(_stale(popup, "tr").slice(0, 6)), _stale(popup, "tr").is_empty())
	await _overflow_sizes("Günlük Ödüller (TR)", popup.frame())
	await _switch("en")
	popup.close_popup()
	await _frames(2)


func _chest_info_case() -> void:
	var info = _main._chest_info
	info.open_info()
	await _frames(3)
	_c("E Bonus Sandık EN (AÇIK): BONUS CHEST, kural 'every 75 merges', PLAY", info.visible
		and MetaText.modal_title(info.frame()).text == "BONUS CHEST"
		and _texts(info.frame()).has("Earn a bonus chest every 75 merges — on any level.")
		and _texts(info.play_button()).has("PLAY"))
	await _switch("tr")
	_c("E Bonus Sandık → TR: BONUS SANDIK, 'Her 75 birleşmede …', OYNA, '… birleşme kaldı'", info.visible
		and MetaText.modal_title(info.frame()).text == "BONUS SANDIK" and _texts(info.play_button()).has("OYNA")
		and _texts(info.frame()).has("Her 75 birleşmede bir bonus sandık kazanırsın — hangi bölümde olduğun fark etmez.")
		and info._remaining.text.ends_with("birleşme kaldı"))
	await _overflow_sizes("Bonus Sandık (TR)", info.frame())
	await _switch("en")
	info.close_info()
	await _frames(2)


func _challenge_case() -> void:
	_main._show_tab(0, false)
	await _wait_settled()
	_main.open_daily_challenge()
	await _frames(3)
	var hub: DailyChallengeOverlay = _main._challenge_sheet
	_c("E Meydan Okuma EN (AÇIK): TODAY'S CHALLENGE, 'Make a …', '… MOVES', START, isolation notu", hub.visible
		and hub.title_text() == "TODAY'S CHALLENGE" and hub.goal_text().begins_with("Make a ")
		and hub.moves_text().ends_with(" MOVES") and (hub.start_button() as SquishyButton).title() == "START"
		and hub.isolation_text() == "Doesn't count toward missions, XP or chests.")
	await _overflow_sizes("Meydan Okuma (EN)", hub.frame())
	await _switch("tr")
	_c("E Meydan Okuma → TR (AÇIK kaldı): BUGÜNÜN MEYDAN OKUMASI, '… Yap', '… HAMLE', BAŞLA, '+20 HAMUR'", hub.visible
		and hub.title_text() == "BUGÜNÜN MEYDAN OKUMASI" and hub.goal_text().ends_with(" Yap")
		and hub.moves_text().ends_with(" HAMLE") and (hub.start_button() as SquishyButton).title() == "BAŞLA"
		and hub.reward_text() == "+20 HAMUR")
	_c("E Meydan Okuma TR: bayat İngilizce yok %s" % str(_stale(hub, "tr").slice(0, 6)), _stale(hub, "tr").is_empty())
	await _overflow_sizes("Meydan Okuma (TR)", hub.frame())
	var ribbon_px: int = hub.ribbon_label().get_theme_font_size("font_size")
	_c("E Meydan Okuma TR: uzun kurdele sığdırıldı (%d px, 22–30)" % ribbon_px, ribbon_px >= 22 and ribbon_px <= 30)
	await _switch("en")
	_c("E Meydan Okuma → EN: kurdele / START geri", hub.title_text() == "TODAY'S CHALLENGE"
		and (hub.start_button() as SquishyButton).title() == "START")
	hub.close_sheet(false)
	await _frames(2)


# --- F) Kalıcılık ---------------------------------------------------------------------------------------

func _f_persistence() -> void:
	print("-- F: kalıcılık")
	_write_save(_fixture())
	_relaunch("en_US")
	_c("F: Türkçe seçimi diske yazıldı", Localization.change_language("tr") != SaveFile.Outcome.FAILED
		and String(_disk().get("language", "")) == "tr")
	_c("F: yeniden açılış (İngilizce telefon) → tr; meta metni Türkçe", _relaunch("en_US") == "tr"
		and Localization.t("COLL_TITLE") == "KOLEKSİYON" and SkinEntry.find(&"common_02").display_name == "Susamlı")
	_c("F: English seçimi → yeniden açılış (Türkçe telefon) → en", Localization.change_language("en") != SaveFile.Outcome.FAILED
		and _relaunch("tr_TR") == "en" and Localization.t("COLL_TITLE") == "COLLECTION")
	_sections_done += 1


# --- Yardımcılar -------------------------------------------------------------------------------------------

## Alt ağaçtaki görünür Label / Button / SquishyButton metinleri.
func _texts(root: Node) -> Array[String]:
	var out: Array[String] = []
	_collect_texts(root, out)
	return out


func _collect_texts(node: Node, out: Array[String]) -> void:
	if node == null:
		return
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is Label or node is Button or node is RichTextLabel:
		var text: String = String(node.get("text"))
		if not text.is_empty():
			out.append(text)
	for child: Node in node.get_children():
		_collect_texts(child, out)


## Alt ağaçta, `locale` DIŞINDAKİ dilin metnine eşit olup `locale`'de farklı olan görünür metinler (bayat).
func _stale(root: Node, locale: String) -> Array[String]:
	var map: Dictionary = {}
	for row: Array in _csv_rows():
		var mine: String = String(row[1] if locale == "en" else row[2]).c_unescape()
		var theirs: String = String(row[2] if locale == "en" else row[1]).c_unescape()
		if theirs.contains("%") or theirs == mine or theirs.length() < 2:
			continue
		# Entegrasyon (dalga 4): Profil / sonuç rozetindeki "LV." iki dilde de onaylı sabit (PlayerLevelBadge.LV_TEXT,
		# `# i18n-ok`); yalnız Ana Sayfa durum satırı Türkçede "SV." (HOME_STATUS_LEVEL) — rozet bayat sayılmaz.
		if theirs == PlayerLevelBadge.LV_TEXT:
			continue
		map[theirs] = String(row[0])
	var out: Array[String] = []
	for text: String in _texts(root):
		if map.has(text):
			out.append("%s(%s)" % [text, map[text]])
	return out


## Pencere üç boyutta: her görünür metin düğümü pencerenin içinde ve kırpılmayan etiket kendi kutusuna sığıyor.
func _overflow_sizes(label: String, frame: Control) -> void:
	var problems: Array[String] = []
	for size: Vector2i in SIZES:
		get_window().size = size
		await _frames(4)
		for item: String in _overflow(frame):
			problems.append("%dx%d %s" % [size.x, size.y, item])
	get_window().size = SIZES[0]
	await _frames(3)
	_c("E %s: 3 boyutta taşma yok %s" % [label, str(problems.slice(0, 4))], problems.is_empty())


## Kurdele pencerenin üstünden bilerek taşar (MODAL_RIBBON_OVERHANG): kurdele yazısı kurdelenin içinde ölçülür. Kaydırılan
## gövdedeki metin yalnız yatayda ölçülür (dikeyde görünür alanın dışı = kaydırma, taşma değil).
func _overflow(frame: Control) -> Array[String]:
	var out: Array[String] = []
	if frame == null or not frame.is_visible_in_tree():
		return ["pencere görünmüyor"]
	var outer: Rect2 = frame.get_global_rect().grow(2.0)
	var ribbon: Variant = frame.get_meta(&"ribbon", null) if frame.has_meta(&"ribbon") else null
	_collect_overflow(frame, outer, ribbon as Control if ribbon is Control else null, false, out)
	return out


func _collect_overflow(node: Node, outer: Rect2, ribbon: Control, scrolled: bool, out: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	var box: Rect2 = outer
	if node == ribbon:
		box = ribbon.get_global_rect().grow(2.0)
	if node is ScrollContainer:
		scrolled = true
	if node is Label:
		var label: Label = node
		if not label.text.is_empty():
			var rect: Rect2 = label.get_global_rect()
			var free_fit: bool = (label.clip_text or label.autowrap_mode != TextServer.AUTOWRAP_OFF
				or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING)
			var inside: bool = rect.position.x >= box.position.x and rect.end.x <= box.end.x
			if not scrolled:
				inside = inside and rect.position.y >= box.position.y and rect.end.y <= box.end.y
			if not inside:
				out.append("dışarıda '%s'" % label.text)
			elif not free_fit and label.get_minimum_size().x > label.size.x + 1.0:
				out.append("sığmıyor '%s'" % label.text)
	for child: Node in node.get_children():
		_collect_overflow(child, box, ribbon, scrolled, out)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_settled() -> void:
	var settle_msec: int = int(_main_script.get_script_constant_map().get("TOUCH_SETTLE_MSEC", 300))
	await _wait(float(settle_msec) / 1000.0 + 0.12)
	await get_tree().process_frame
