extends Node
## TASK/062 Phase 1B — Başlangıç Paketi kartı ÖNİZLEME çekimleri (dev aracı; `--headless` İLE ÇALIŞMAZ). Ürün ayrıntısı
## SAHTE ve açıkça "TEST" etiketli (fiyat metni "TEST 9,99" — Google Play'den DEĞİL; kodda fiyat yok). Kart üretimde HİÇBİR
## ekrana bağlı değil: bu araç kartı yalnız çekim için gerçek Ana Sayfa'nın `OfferSlot` yuvasına koyar (home_screen.gd
## DEĞİŞMEDİ — TASK/062 sözleşmesinin önizlemesi, INTEGRATION_PLAN §2).
##
## Gerçek `main.tscn`. Kayıt yolu `user://qa_starter_pack_shots/`'a YÖNLENDİRİLİR; sahibin kayıt ailesi başta / sonda bayt
## bayt karşılaştırılır; çıkışta yol / bellek / bayraklar / saat geri alınır.
##
##   01_home_offer        Ana Sayfa + teklif (kalan > 24 saat: "2G 23S")
##   02_home_last_hours   Ana Sayfa + teklif (kalan < 24 saat: "04:59:59")
##   03_home_pending      Ana Sayfa + bekleyen ödeme (CTA "BEKLEMEDE", süre yok)
##   04_card_states       kart durumları yan yana değil alt alta: OFFER · BUSY · PAYMENT_PENDING (koyu zemin)
##
##   godot --resolution GxY --path . res://tools/starter_pack_shots.tscn -- <çıktı> [GxY] [safe=N]
## Her karenin piksel boyutu doğrulanır: tutmazsa "BOYUT HATASI" ve çıkış 3 (5 PNG yazılamadı, 6 hiç kare, 4 --headless).

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const SHOT_SIZE := Vector2i(720, 1280)
const DIR: String = "user://qa_starter_pack_shots"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-10-14"
const T0: int = 1792000000
const TEST_PRICE: String = "TEST 9,99"

var _out_dir: String = ""
var _size: Vector2i = SHOT_SIZE
var _safe_top: float = -1.0
var _main: Node2D
var _main_script: GDScript = load("res://scripts/main.gd")
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _shots: int = 0
var _size_errors: int = 0
var _png_errors: int = 0
var _finished: bool = false
var _redirected: bool = false
var _card: StarterPackCard
var _banner_label: Label


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("HATA: --headless ile çalışmaz (ekran görüntüsü). Kayda dokunulmadı.")
		_finished = true
		get_tree().quit(4)
		return
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://starter_pack_shots")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_size = _shot_size(args)
	for arg in args:
		if String(arg).begins_with("safe="):
			_safe_top = float(String(arg).trim_prefix("safe="))
	DisplayServer.window_set_size(_size)
	await get_tree().process_frame
	await get_tree().process_frame

	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _family_snapshot()
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	_redirected = true
	DailyRewards.clock_override = DAY
	StarterPack.clock_override_unix = T0 + 3600
	get_tree().create_timer(300.0).timeout.connect(func() -> void:
		if not _finished:
			print("HATA: bekçi — çekim 300 s'de bitmedi, SaveManager geri alındı")
			_finish(2))
	_write_fixture()
	SaveManager.load_game()

	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	fake.adaptive_height_dp = 0
	_main_script.ads_backend_override = fake
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_main_script.ads_backend_override = null
	_apply_safe_top()
	_main._show_tab(0)
	await _settle()
	_build_test_banner()

	await _run_states()

	print("SHOT-OWNER-SAVE %s" % ("byte-identical" if _family_snapshot() == _owner_family else "DIFFERS"))
	print("bitti -> %s (%d kare, %d boyut hatası, %d PNG hatası)" % [_out_dir, _shots, _size_errors, _png_errors])
	_finish(3 if _size_errors > 0 else (5 if _png_errors > 0 else (6 if _shots == 0 else 0)))


func _run_states() -> void:
	var home: CanvasLayer = _main._screens[0]
	var slot: Control = home.offer_slot()
	_card = StarterPackCard.new()
	_card.name = "StarterPackCardPreview"
	_card.set_price_text(TEST_PRICE)
	_card.remaining_provider = func() -> int: return SaveManager.starter_offer_remaining(StarterPack.now_unix())
	slot.add_child(_card)
	slot.visible = true
	await _settle()
	_print_measures(home, slot)
	await _capture("01_home_offer")
	StarterPack.clock_override_unix = T0 + StarterPack.WINDOW_SEC - 5 * 3600 + 1
	_card.refresh_timer()
	await _settle()
	await _capture("02_home_last_hours")
	_card.set_mode(StarterPackCard.Mode.PAYMENT_PENDING)
	await _settle()
	await _capture("03_home_pending")
	slot.visible = false
	slot.remove_child(_card)
	_card.free()
	await _card_states()


## Üç durum alt alta, Ana Sayfa'nın üstünde koyu bir örtü katmanında (yalnız çekim).
func _card_states() -> void:
	StarterPack.clock_override_unix = T0 + 3600
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var bg := ColorRect.new()
	bg.color = UiTokens.WORLD_INDIGO
	bg.size = view
	layer.add_child(bg)
	var y: float = maxf(_safe_top, 0.0) + 70.0
	for mode: int in [StarterPackCard.Mode.OFFER, StarterPackCard.Mode.BUSY, StarterPackCard.Mode.PAYMENT_PENDING]:
		var card := StarterPackCard.new()
		card.set_price_text(TEST_PRICE)
		card.remaining_provider = func() -> int: return SaveManager.starter_offer_remaining(StarterPack.now_unix())
		layer.add_child(card)
		card.set_mode(mode)
		await get_tree().process_frame
		await get_tree().process_frame
		var h: float = card.get_combined_minimum_size().y
		card.position = Vector2((view.x - 640.0) * 0.5, y)
		card.size = Vector2(640.0, h)
		y += h + 48.0
	_banner_label.text = "ÖNİZLEME · TEST (Google Play DEĞİL) · OFFER / BUSY / BEKLEMEDE"
	await _settle()
	await _capture("04_card_states")


func _print_measures(home: CanvasLayer, slot: Control) -> void:
	print("SHOT-MEASURE canvas=%s safe_top=%d card=%s slot=%s mascot=%s play=%s daily=%s nav_top=%d timer='%s'" % [
		str(get_viewport().get_visible_rect().size), int(_safe_top), str(_card.size), str(slot.get_global_rect()),
		str(home.mascot_rect().size), str(home.play_button().get_global_rect()), str(home.daily_card().get_global_rect()),
		int(_main.global_nav().footprint().position.y), _card.timer_text()])


func _build_test_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_banner_label = _add_test_label(layer, "ÖNİZLEME · TEST ÜRÜN AYRINTISI (Google Play DEĞİL)")


func _add_test_label(layer: CanvasLayer, text: String) -> Label:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var plate := ColorRect.new()
	plate.color = Color(0.85, 0.1, 0.25, 0.85)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = Vector2(0.0, maxf(_safe_top, 0.0))
	plate.size = Vector2(view.x, 34.0)
	layer.add_child(plate)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.position = plate.position
	label.size = plate.size
	layer.add_child(label)
	return label


func _apply_safe_top() -> void:
	if _safe_top < 0.0:
		return
	for screen in _main._screens:
		if screen.has_method("_layout_with_safe_top"):
			screen._layout_with_safe_top(_safe_top)
	if _main.has_method("global_nav"):
		_main.global_nav().relayout()


func _write_fixture() -> void:
	var content: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2, "4": 2},
		"endless_high_score": 0, "dough": 335, "total_merges": 140, "merges_since_bonus_chest": 10,
		"unlocked_skins": ["common_01", "common_02", "rare_02", "epic_01"], "profile_showcase": ["rare_02"],
		"powerups": {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "daily_streak": 3,
		"last_login_date": DAY, "age_ad_band": "ADULT", "next_age_transition_date": "",
		"player_meta_version": 1, "player_xp": 400, "total_rounds_played": 12, "highest_tier_created": 5,
		"daily_rewards": {"day_key": DAY, "free_chest_claimed": false, "ad_chests_claimed": 1, "dough_ad_claimed": false,
			"popup_seen_day": DAY, "last_seen_day_key": DAY},
		"starter_offer": {"version": 1, "status": "active", "start_unix": T0, "seen_max_unix": T0}}
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(content, "\t"))
	file.close()


func _finish(code: int) -> void:
	if _finished:
		return
	_finished = true
	if _main != null and is_instance_valid(_main):
		_main.free()
	_restore()
	get_tree().quit(code)


func _exit_tree() -> void:
	if _finished:
		return
	_finished = true
	print("HATA: çekim bitmeden ağaçtan çıkıldı — SaveManager geri alındı")
	_restore()


func _restore() -> void:
	if not _redirected:
		return
	DailyRewards.clock_override = ""
	StarterPack.clock_override_unix = -1
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _settle() -> void:
	await get_tree().create_timer(0.5).timeout
	await get_tree().process_frame


func _tag() -> String:
	return "%dx%d%s" % [_size.x, _size.y, ("_safe%d" % int(_safe_top)) if _safe_top >= 0.0 else ""]


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var file: String = "%s_%s.png" % [name, _tag()]
	var err: int = img.save_png(_out_dir.path_join(file))
	_shots += 1
	if err != OK:
		_png_errors += 1
	if img.get_size() != _size:
		_size_errors += 1
		print("BOYUT HATASI: %s = %s, beklenen %s" % [file, str(img.get_size()), str(_size)])
	print(("kaydedildi : " if err == OK else "HATA       : "), file, " ", img.get_size())


func _shot_size(args: PackedStringArray) -> Vector2i:
	if args.size() < 2:
		return SHOT_SIZE
	var parts: PackedStringArray = args[1].split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return SHOT_SIZE
	return Vector2i(int(parts[0]), int(parts[1]))


func _family_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _clean() -> void:
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
