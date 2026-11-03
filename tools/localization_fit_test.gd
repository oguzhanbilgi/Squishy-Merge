extends Node
## Yerelleştirme dalga 2 (owner 2026-10-28: es / de / fr / it / id) — metin sığma denetimi. Her dilde ana sekmeler
## (Ana Sayfa, Mağaza, Harita, Koleksiyon, Profil), Ayarlar (dil listesi açık), GÖREVLER, Günlük Ödüller, oyun içi HUD
## ve Mola üç ekran boyutunda açılır; görünür her etiket / düğme yazısı kendi alanına sığmalı ve ekranın / pencerenin
## içinde kalmalı (localization_meta_test'in ölçütü + düğme yazısı). İngilizce aynı turda kontrol olarak koşar: yalnız
## İngilizcede de olan bir bulgu yeni dilin hatası sayılmaz (raporlanır).
## Headless. SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_localization_fit/` altına yönlendirilir; sonunda geri döner.
##
##   godot --headless --audio-driver Dummy --path . res://tools/localization_fit_test.tscn

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DIR: String = "user://qa_localization_fit"
const PATH: String = DIR + "/save.json"
const LANGUAGES: Array[String] = ["en", "es", "de", "fr", "it", "id"]
const SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(1080, 2340), Vector2i(320, 568)]
const TABS: Array[String] = ["Ana Sayfa", "Mağaza", "Harita", "Koleksiyon", "Profil"]

var _main: Node2D
var _fails: int = 0
var _checks: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _saved_path: String = ""
var _locale_before: String = ""
var _window_before: Vector2i = Vector2i.ZERO
var _owner_state: Dictionary = {}
var _popup_flag_before: bool = true
## dil -> yüzey -> bulgular (boyut + metin)
var _found: Dictionary = {}
var _measured: int = 0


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
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 900 s'de bitmedi")
			_teardown()
			get_tree().quit(2))
	Localization.ensure_loaded()
	await _positive_control()
	for lang: String in LANGUAGES:
		await _run_language(lang)
	_report()
	_teardown()
	_c("temizlik: sahibin gerçek kaydı ve kardeş .tmp / .bak adları DEĞİŞMEDİ", _owner_snapshot() == _owner_state)
	_c("temizlik: SaveManager gerçek yola döndü", SaveManager.save_path == _saved_path)
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		_teardown()


func _run_language(lang: String) -> void:
	print("-- %s" % lang)
	_found[lang] = {}
	_write_save(_fixture())
	SaveManager.load_game()
	Localization.apply(lang, false)
	get_window().size = SIZES[0]
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _frames(4)
	await _wait(0.5)
	_c("%s: oyun bu dilde açık" % lang, Localization.current() == lang)
	_measured = 0
	for tab: int in TABS.size():
		_main._show_tab(tab, false)
		await _frames(4)
		await _measure(lang, TABS[tab], _main._screens[tab], null)
	_main._show_tab(0, false)
	await _frames(3)
	_main.open_missions()
	await _wait_settled()
	await _measure(lang, "GÖREVLER", _main._missions, _main._missions.frame())
	_main._missions.close_missions(false)
	await _frames(3)
	_main.open_daily_rewards()
	await _wait_settled()
	if _main._daily_rewards.visible:
		await _measure(lang, "Günlük Ödüller", _main._daily_rewards, _main._daily_rewards.frame())
		_main._daily_rewards.close_popup()
		await _frames(3)
	_main.open_settings()
	await _wait_settled()
	var settings: CanvasLayer = _main._settings
	settings._set_language_list_open(true)
	await _frames(3)
	await _measure(lang, "Ayarlar + dil listesi", settings, settings.frame())
	settings.close_panel()
	await _frames(3)
	_c("%s: kabuk ve pencerelerde yeterli metin ölçüldü (%d)" % [lang, _measured], _measured >= 200)
	_main._start_level(load("res://resources/levels/level_03.tres"))
	await _frames(4)
	await _wait(0.5)
	await _measure(lang, "Oyun HUD", _main._board._hud, null)
	_main.open_pause_menu()
	await _wait_settled()
	await _measure(lang, "Mola", _main._pause, _main._pause.frame())
	_main.resume_game()
	# quality/feel (2026-11-03): sonsuz HUD'un iki yeni hâli — rekorsuz ilk tur ("rekor bekliyor") ve YENİ REKOR.
	SaveManager.data["endless_high_score"] = 0
	_main._start_level(load("res://resources/levels/endless.tres"))
	await _frames(4)
	await _wait(0.5)
	_c("%s: sonsuz ilk tur 'rekor bekliyor' görünür" % lang,
		_main._board._hud.goal_label.text == Localization.t("GAME_RECORD_NONE"))
	await _measure(lang, "Sonsuz HUD (rekor yok)", _main._board._hud, null)
	SaveManager.data["endless_high_score"] = 1000
	_main._start_level(load("res://resources/levels/endless.tres"))
	await _frames(4)
	GameState.add_score(1234)
	await _wait(0.9)
	_c("%s: sonsuz YENİ REKOR hâli görünür" % lang, _main._board._hud.is_new_best()
		and _main._board._hud.goal_caption.text == Localization.t("GAME_NEW_BEST"))
	await _measure(lang, "Sonsuz HUD (yeni rekor)", _main._board._hud, null)
	_main.queue_free()
	_main = null
	await _frames(4)


## Yüzeyi üç boyutta ölçer; `frame` null ise sınır ekranın kendisi.
func _measure(lang: String, surface: String, layer: Node, frame: Control) -> void:
	var problems: Array[String] = []
	for size: Vector2i in SIZES:
		get_window().size = size
		await _frames(4)
		var root: Node = frame if frame != null else layer
		var box: Rect2 = frame.get_global_rect().grow(2.0) if frame != null \
			else Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).grow(2.0)
		var out: Array[String] = []
		if root == null or (root is CanvasItem and not (root as CanvasItem).is_visible_in_tree()) \
				or (root is CanvasLayer and not (root as CanvasLayer).visible):
			out.append("yüzey görünmüyor")
		else:
			_collect(root, box, false, out)
		for item: String in out:
			problems.append("%dx%d %s" % [size.x, size.y, item])
	get_window().size = SIZES[0]
	await _frames(3)
	_found[lang][surface] = problems


## Ölçütün kendisi çalışıyor mu: dar kutudaki uzun tek satır, "…" ile kırpılan etiket ve dar düğme yakalanmalı.
func _positive_control() -> void:
	var holder := Control.new()
	holder.size = Vector2(400, 400)
	add_child(holder)
	var long_label := Label.new()
	long_label.text = "SCHLIESSEN ÜBERSPRINGEN"
	long_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	long_label.clip_text = true
	long_label.size = Vector2(60, 40)
	holder.add_child(long_label)
	var ok_label := Label.new()
	ok_label.text = "OK"
	ok_label.size = Vector2(200, 40)
	holder.add_child(ok_label)
	await get_tree().process_frame
	_c("kontrol: kırpılan uzun etiket yakalanır, kısa etiket temiz", not _label_fits(long_label) and _label_fits(ok_label))
	holder.queue_free()


func _collect(node: Node, box: Rect2, scrolled: bool, out: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is ScrollContainer:
		scrolled = true
	var text: String = ""
	var fits: bool = true
	var rect: Rect2
	if node is Label and not (node as Label).text.is_empty():
		var label: Label = node
		text = label.text
		rect = label.get_global_rect()
		fits = _label_fits(label)
		_measured += 1
	elif node is Button and not (node as Button).text.is_empty():
		var button: Button = node
		text = button.text
		rect = button.get_global_rect()
		var font: Font = button.get_theme_font("font")
		var natural: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size("font_size")).x
		fits = button.get_minimum_size().x <= button.size.x + 1.0 and (not button.clip_text or natural <= button.size.x)
		_measured += 1
	if not text.is_empty():
		var inside: bool = rect.position.x >= box.position.x and rect.end.x <= box.end.x
		if not scrolled:
			inside = inside and rect.position.y >= box.position.y and rect.end.y <= box.end.y
		if not inside:
			out.append("dışarıda '%s'" % text)
		elif not fits:
			out.append("sığmıyor '%s'" % text)
	for child: Node in node.get_children():
		_collect(child, box, scrolled, out)


## Etiket yazısı alanına sığıyor mu: tek satır (kırpma / "…" dahil) doğal genişlik ≤ alan; satır kaydırmalıda görünür
## satır sınırı aşılmıyor ve metin yüksekliği alanı aşmıyor.
func _label_fits(label: Label) -> bool:
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var natural: float = 0.0
		for line: String in label.text.split("
"):
			natural = maxf(natural, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		return natural <= label.size.x + 1.0
	if label.max_lines_visible > 0 and label.get_line_count() > label.max_lines_visible:
		return false
	var height: float = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, font_size).y
	return height <= label.size.y + font.get_height(font_size) * 0.5


## İngilizcede de olan bulgu (aynı yüzey + boyut + tür) yeni dile yazılmaz; İngilizcenin kendi bulguları raporlanır.
func _report() -> void:
	print("-- rapor")
	var baseline: Dictionary = _found.get("en", {})
	for surface: String in baseline:
		var items: Array = baseline[surface]
		if not items.is_empty():
			print("  bilgi (en, kontrol): %s %s" % [surface, str(items.slice(0, 4))])
	for lang: String in LANGUAGES:
		if lang == "en":
			continue
		for surface: String in _found[lang]:
			var en_kinds: Array = []
			for item: String in baseline.get(surface, []):
				en_kinds.append(_kind(item))
			var fresh: Array = []
			for item: String in _found[lang][surface]:
				if not en_kinds.has(_kind(item)):
					fresh.append(item)
			_c("%s %s: 3 boyutta taşma yok %s" % [lang, surface, str(fresh.slice(0, 5))], fresh.is_empty())


## "720x1280 sığmıyor 'X'" -> "720x1280 sığmıyor" (dilden bağımsız tür).
func _kind(item: String) -> String:
	return item.get_slice("'", 0).strip_edges()


func _teardown() -> void:
	DailyRewards.auto_popup_enabled = _popup_flag_before
	SaveManager.save_path = _saved_path
	SaveManager.data = _saved_data.duplicate(true)
	_remove_files()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)
	Localization.apply(_locale_before, false)
	if _window_before != Vector2i.ZERO:
		get_window().size = _window_before


func _write_save(data: Dictionary) -> void:
	_remove_files()
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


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


## Oyunu ilerletmiş bir oyuncu (localization_meta_test fikstürüyle aynı): birkaç yıldız, parça, güç, Hamur.
func _fixture() -> Dictionary:
	var d: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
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


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_settled() -> void:
	await _wait(0.45)
	await get_tree().process_frame
