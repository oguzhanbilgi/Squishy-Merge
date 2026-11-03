extends Node
## Gameplay shell / responsive regresyon testi (M8.6-02). Headless, kayda
## YAZMAZ (SaveManager.data yalnızca bellekte; sonunda geri konur).
##
##   godot --headless --audio-driver Dummy --path . res://tools/gameplay_shell_test.tscn
##
## Kontroller: production HUD bileşenleri var ve doğru variation'da;
## Sıradaki / Hedef production plaka; güç slotları UiKit.power_slot; evrim
## şeridi tam 8 giriş ve gerçek tier dokuları; hedef kompozisyonlarda
## (720x1280 / 720x1560 / 720x1440 / 720x1600 + banner 0 ve 100) hiçbir
## kontrol ölçülebilir şekilde çakışmıyor, board etkileşim alanı HUD
## kontrolleriyle çakışmıyor, dokunma hedefleri >= 48, banner seam var ve
## hiçbir kontrol içine girmiyor; kamera dönüşümü tersinir; ayarlar
## duraklatması board'u donduruyor; runtime'da _visual_source / spike
## referansı yok.

const GAME_BOARD_SCENE: PackedScene = preload("res://scenes/game/game_board.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DUMPLING_VISUAL: GDScript = preload("res://scripts/game/dumpling_visual.gd")
## Mantıksal tuval kompozisyonları. 540x960 → 720x1280, 1080x2340 → 720x1560
## (canvas_items + expand: genişlik 720'ye sabit, yükseklik oranla).
const VIEWS: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 1560), Vector2(720, 1440), Vector2(720, 1600)]
const BANNERS: Array[float] = [0.0, 100.0]
const RUNTIME_FILES: Array[String] = [
	"res://scripts/game/game_board.gd", "res://scripts/ui/gameplay_hud.gd",
	"res://scripts/ui/power_bar.gd", "res://scripts/ui/evolution_strip.gd",
	"res://scripts/ui/gameplay_layout.gd", "res://scripts/ui/ui_kit.gd",
	"res://scenes/game/game_board.tscn", "res://scenes/ui/power_bar.tscn",
	"res://assets/visual/ui_theme.tres",
]
const FORBIDDEN: Array[String] = ["_visual_source", "layerlab_spike", "layerlab_casual_game", "unitypackage"]

var _fails: int = 0
var _checks: int = 0
var _saved: Dictionary = {}


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı doğrular → dil açıkça tr (kaydedilmez).
	Localization.apply("tr", false)
	# Otomatik GÜNLÜK ÖDÜLLER penceresi (M8.9-02) bu harness'in konusu değil.
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved = SaveManager.data.duplicate(true)
	SaveManager.data["powerups"] = {"bomb": 2, "upgrade": 0, "shake": 1, "clear_small": 3}

	print("-- bileşenler")
	var board: Node2D = await _make_board("res://resources/levels/level_04.tres")
	var hud: GameplayHud = board.get_node("HUD")
	_c("HUD katmanı GameplayHud", hud != null)
	_c("skor plakası PanelHudScore (glossy lavanta)", hud.score_plate != null and hud.score_plate.theme_type_variation == &"PanelHudScore")
	_c("skor etiketi LabelHudScore", hud.score_label.theme_type_variation == &"LabelHudScore")
	_c("Sıradaki production kart (PanelHudFrame + PanelHudPill)", hud.next_plate.theme_type_variation == &"PanelHudFrame"
		and (hud.next_plate.get_meta(&"card") as PanelContainer).theme_type_variation == &"PanelHudPill")
	_c("Sıradaki gerçek tier dokusu", hud.next_art.texture == DUMPLING_VISUAL.TEXTURES[board._next_tier - 1])
	_c("Hedef production kart (PanelHudFrame + PanelHudCard)", hud.goal_plate.theme_type_variation == &"PanelHudFrame"
		and (hud.goal_plate.get_meta(&"card") as PanelContainer).theme_type_variation == &"PanelHudCard")
	_c("geri / ayarlar ButtonHud, çıkış ButtonHudExit (pembe)", hud.back_button.theme_type_variation == &"ButtonHud"
		and hud.settings_button.theme_type_variation == &"ButtonHud"
		and hud.exit_button.theme_type_variation == &"ButtonHudExit")
	_c("hedef çubuğu ProgressBarHud + yüzde", hud.goal_bar.theme_type_variation == &"ProgressBarHud"
		and hud.goal_percent != null)
	# TASK/060 HUD V3: görünür tepsi / yuva çerçevesi kalktı — ikili kutusu boş stil, dokunma almaz.
	_c("güç ikilileri görünür tepsi çizmez (boş stil, IGNORE)", hud.tray_left.get_theme_stylebox("panel") is StyleBoxEmpty
		and hud.tray_right.get_theme_stylebox("panel") is StyleBoxEmpty
		and hud.tray_left.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and hud.tray_right.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_c("level rozeti PanelHudBadge (altın bevel)", hud.level_badge.theme_type_variation == &"PanelHudBadge" and hud.level_label.text == "4")
	_c("hedef tier dokusu gerçek", hud.goal_art.texture == DUMPLING_VISUAL.TEXTURES[5])
	_c("hedef adı", hud.goal_label.text == TierConfig.tier_name(6) and hud.goal_caption.text == "HEDEF")
	_c("taban dokusu görünür bölgeden çiziliyor (saydam üst pay yok)",
		board.FLOOR_TEXTURE_REGION.position.y >= 108.0 and board.FLOOR_TEXTURE_REGION.end.y <= 235.0)
	_c("ilerleme çubuğu var", hud.goal_bar != null)
	_c("ayarlar butonu var", hud.settings_button != null)
	_c("eski serbest metin yok (ScoreLabel/NextLabel/ObjectiveLabel)",
		hud.get_node_or_null("ScoreLabel") == null and hud.get_node_or_null("NextLabel") == null
		and hud.get_node_or_null("ObjectiveLabel") == null and hud.get_node_or_null("TopPlate") == null)

	print("-- güç slotları")
	var bar: PowerBar = hud.power_bar
	var slot_ok: bool = true
	for type in PowerUp.all():
		var slot: Button = bar.slot(int(type))
		slot_ok = slot_ok and slot != null and slot.has_meta(&"power_slot") \
			and String(slot.theme_type_variation).begins_with("PowerSlot")
	_c("dört slot UiKit.power_slot (TASK/060: PowerMedallion)", slot_ok and bar.slot(int(PowerUp.Type.BOMB)) is PowerMedallion)
	_c("slot owner güç sanatı", (bar.slot(int(PowerUp.Type.BOMB)).get_meta(&"art") as TextureRect).texture == PowerUp.icon(PowerUp.Type.BOMB))
	var bomb_slot: PowerMedallion = bar.slot(int(PowerUp.Type.BOMB))
	_c("stok kabarcığı YALNIZ rakam '2' ('×' yok)", bar.displayed_count(int(PowerUp.Type.BOMB)) == 2
		and bomb_slot.count_text() == "2" and not bomb_slot.count_text().contains("×"))
	_c("madalyon kendi candy gövdesini çizer (tema stil kutusu boş: tek çerçeve)",
		bomb_slot.get_theme_stylebox("normal") is StyleBoxEmpty and bomb_slot.get_theme_stylebox("pressed") is StyleBoxEmpty)
	_c("stok 0 sanat rengini koruyor (tam gri degil)",
		(bar.slot(int(PowerUp.Type.UPGRADE)).get_meta(&"art") as TextureRect).self_modulate.a > 0.5)
	_c("stok 0 slotu PowerSlotEmpty + kabarcık '0' (rakam; eski '+' rozeti yok)",
		bar.slot(int(PowerUp.Type.UPGRADE)).theme_type_variation == &"PowerSlotEmpty"
		and (bar.slot(int(PowerUp.Type.UPGRADE)) as PowerMedallion).count_text() == "0"
		and not bar.slot(int(PowerUp.Type.UPGRADE)).has_meta(&"badge_plus"))
	bar.set_armed(int(PowerUp.Type.BOMB))
	_c("silahlı slot PowerSlotArmed + parıltı", bar.slot(int(PowerUp.Type.BOMB)).theme_type_variation == &"PowerSlotArmed"
		and (bar.slot(int(PowerUp.Type.BOMB)).get_meta(&"glow") as Control).visible)
	bar.set_armed(PowerUpController.ARMED_NONE)
	_c("silah indi", bar.slot(int(PowerUp.Type.BOMB)).theme_type_variation == &"PowerSlot")
	bar.set_enabled(false)
	_c("kapalıyken disabled", bar.slot(int(PowerUp.Type.SHAKE)).disabled)
	bar.set_enabled(true)
	_c("açılınca disabled değil", not bar.slot(int(PowerUp.Type.SHAKE)).disabled)

	print("-- evrim şeridi")
	var strip: EvolutionStrip = hud.strip
	_c("tam 8 giriş", strip.entry_count() == TierConfig.MAX_TIER)
	var tex_ok: bool = true
	for i in TierConfig.MAX_TIER:
		tex_ok = tex_ok and strip.entry_texture(i) == DUMPLING_VISUAL.TEXTURES[i]
	_c("8 giriş gerçek tier dokuları, sırayla", tex_ok)
	_c("şerit PanelStrip", strip.theme_type_variation == &"PanelStrip")
	_c("şeritte metin yok", strip.find_children("*", "Label", true, false).is_empty())
	board._spawn_dumpling(3, Vector2(board._center_x(), board.FLOOR_Y - 100.0))
	_c("ulaşılan tier 3", strip.reached() == 3)
	_c("hedef işareti tier 6", strip._targets[5].visible and not strip._targets[3].visible)

	print("-- yerleşim / çakışma")
	for view in VIEWS:
		for banner in BANNERS:
			GameplayLayout.set_banner_height(banner)
			board._apply_layout(view)
			await get_tree().process_frame
			await get_tree().process_frame
			await _check_composition(board, hud, view, banner)
	GameplayLayout.set_banner_height(0.0)
	# Punch-hole / centik: A36 ust guvenli pay 92 px fiziksel = 61 tuval px.
	board._apply_layout(Vector2(720, 1560), 61.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_composition(board, hud, Vector2(720, 1560), 0.0)
	_c("safe_top 61: HUD satir 1 payin altinda", hud.settings_button.get_global_rect().position.y >= 65.0
		and hud.score_plate.get_global_rect().position.y >= 65.0)
	board._apply_layout(Vector2(720, 1280), 0.0)
	await get_tree().process_frame

	print("-- kamera / girdi")
	var p := Vector2(board._center_x() + 123.0, board.FLOOR_Y - 77.0)
	_c("screen_to_world(world_to_screen(p)) == p",
		board.screen_to_world(board.world_to_screen(p)).distance_to(p) < 0.01)
	var frame: Rect2 = board.reference_frame()
	var region: Rect2 = board.layout()["board"]
	var shown: Rect2 = board.board_screen_rect()
	_c("referans pencere BOARD bölgesinde", region.grow(1.0).encloses(shown))
	_c("fizik ölçüleri değişmedi (FLOOR_Y 1180 / RIM 420 / duvar 20)",
		board.FLOOR_Y == 1180.0 and board.RIM_ABOVE_LINE == 420.0 and board.WALL_THICKNESS == 20.0
		and frame.size.x > 0.0)

	print("-- ayarlar duraklatması")
	board.set_menu_paused(true)
	_c("menü duraklatması _is_paused", board._is_paused() and not bar._enabled)
	board.set_menu_paused(false)
	_c("menü çözüldü", not board._is_paused() and bar._enabled)
	var got_signal: Array = []
	board.settings_requested.connect(func() -> void: got_signal.append(true))
	hud.settings_button.pressed.emit()
	_c("ayarlar butonu settings_requested yayıyor", got_signal.size() == 1)
	var got_pause: Array = []
	board.pause_requested.connect(func() -> void: got_pause.append(true))
	hud.back_button.pressed.emit()
	hud.exit_button.pressed.emit()
	_c("geri ve çıkış butonları pause_requested yayıyor (2)", got_pause.size() == 2)

	print("-- skor / Sıradaki / durum")
	GameState.add_score(1234)
	_c("skor 1 234 formatı", hud.score_label.text == "1 234")
	_c("skor pop'u kartın sağ omzunda", absf(hud.score_pop_home().x + hud.score_pop.size.x + 6.0 - hud.score_plate.get_global_rect().end.x) < 0.5
		and hud.score_pop_home().y < hud.score_plate.get_global_rect().position.y)
	hud.set_status("Taştı!")
	await get_tree().process_frame
	_c("durum plakası görünür ve board ortasında", hud.status_plate.visible
		and hud.status_label.text == "Taştı!"
		and absf(hud.status_plate.get_global_rect().get_center().x - 360.0) < 2.0)
	hud.set_status("")
	_c("durum plakası boş metinde gizli", not hud.status_plate.visible)
	board._next_tier = 2
	board._refresh_preview()
	_c("Sıradaki tier 2 dokusu", hud.next_art.texture == DUMPLING_VISUAL.TEXTURES[1])

	print("-- sonsuz mod HUD")
	board.queue_free()
	await get_tree().process_frame
	var endless: Node2D = await _make_board("res://resources/levels/endless.tres")
	var ehud: GameplayHud = endless.get_node("HUD")
	_c("sonsuz: rozet SONSUZ, başlık REKOR", ehud.level_label.text == "SONSUZ" and ehud.goal_caption.text == "REKOR")
	_c("sonsuz: hedef işareti yok", not ehud.strip._targets.any(func(m: Control) -> bool: return m.visible))
	endless._apply_layout(Vector2(720, 1280))
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_composition(endless, ehud, Vector2(720, 1280), 0.0)
	endless.queue_free()
	await get_tree().process_frame

	# quality/feel (owner 2026-11-03): nişan kılavuzu, çizgiye yaklaşma rampası, sonsuz YENİ REKOR, hedef hücresi.
	await _feel_aim_guide()
	await _feel_near_line()
	await _feel_endless_best()
	await _feel_goal_strip()

	print("-- mola / çıkış akışı (Main)")
	# M8.10: bu harness KABUGU olcuyor — onboarding tamamlanmis olmali,
	# yoksa Main dogrudan ilk acilis tutorial'ina girer. Kayit dosyasini
	# geri koymayan baska bir suite diske `false` birakmis olabilir.
	SaveManager.data["onboarding_completed"] = true
	var main: Node2D = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._start_level(load("res://resources/levels/level_02.tres"))
	await get_tree().process_frame
	await get_tree().process_frame
	_c("board açıldı", main._board != null and is_instance_valid(main._board))
	_c("Android geri: motor quit_on_go_back kapalı (aksi halde mola açılsa da uygulama kapanır)",
		get_tree().quit_on_go_back == false)
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	# Godot 4.6 Android ayni basisi iki kez iletir: kopya yok sayilmali.
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_c("Android geri (cift iletim): mola açıldı, board donuk, uygulama kapanmadı",
		main.is_pause_open() and main._board._is_paused())
	await get_tree().create_timer(0.3).timeout
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_c("Android geri (ikinci basis, cift iletim): mola kapandı, oyun sürüyor",
		not main.is_pause_open() and not main._board._is_paused())
	main._board.get_node("HUD").back_button.pressed.emit()
	await get_tree().process_frame
	_c("HUD Geri: mola açıldı", main.is_pause_open())
	main._pause.resume_pressed.emit()
	await get_tree().process_frame
	_c("Devam Et: kapandı, board çözüldü", not main.is_pause_open() and not main._board._is_paused())
	main._board.get_node("HUD").exit_button.pressed.emit()
	await get_tree().process_frame
	var old_board: Node2D = main._board
	main._pause.restart_pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("Yeniden Başlat: yeni board", main._board != null and main._board != old_board and not main.is_pause_open())
	main.open_pause_menu()
	await get_tree().process_frame
	main._pause.exit_pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("Ana Menüye Dön: board silindi, harita sekmesi, sonuç yok",
		main._board == null and main._active_tab == 1 and not main._result.visible)
	main.queue_free()
	await get_tree().process_frame

	print("-- runtime referans taraması")
	var hits: Array[String] = []
	for path in RUNTIME_FILES:
		var text: String = FileAccess.get_file_as_string(path)
		for word in FORBIDDEN:
			if text.contains(word):
				hits.append("%s: %s" % [path, word])
	_c("runtime'da _visual_source / layerlab_spike referansı yok", hits.is_empty())
	for hit in hits:
		print("      ", hit)
	_c("eski spike klasörü yok", not DirAccess.dir_exists_absolute("res://assets/visual/ui/layerlab_spike"))

	SaveManager.data = _saved
	print("\n=== gameplay_shell_test: %d kontrol, %d hata ===" % [_checks, _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _make_board(level: String) -> Node2D:
	var board: Node2D = GAME_BOARD_SCENE.instantiate()
	board.setup(load(level))
	add_child(board)
	await get_tree().process_frame
	await get_tree().process_frame
	return board


func _rect(control: Control) -> Rect2:
	return control.get_global_rect()


func _check_composition(board: Node2D, hud: GameplayHud, view: Vector2, banner: float) -> void:
	var tag: String = "%dx%d banner %d" % [int(view.x), int(view.y), int(banner)]
	var controls: Dictionary = {
		"geri": _rect(hud.back_button), "ayarlar": _rect(hud.settings_button),
		"cikis": _rect(hud.exit_button), "skor": _rect(hud.score_plate),
		"siradaki": _rect(hud.next_plate), "hedef": _rect(hud.goal_plate),
		"serit": _rect(hud.strip),
	}
	# Tepsiler slotlarin arkasindaki gorsel yuva: slotlarla cakisir, digerleriyle degil.
	var trays: Array[Rect2] = [_rect(hud.tray_left), _rect(hud.tray_right)]
	var tray_ok: bool = true
	for name in ["skor", "siradaki", "hedef", "serit"]:
		for t in trays:
			tray_ok = tray_ok and not GameplayLayout.overlaps(t, controls[name])
	_c("%s: tepsiler kart/plakalarla çakışmıyor" % tag, tray_ok)
	for type in PowerUp.all():
		controls["slot_" + PowerUp.SAVE_KEYS[type]] = _rect(hud.power_bar.slot(int(type)))
	var names: Array = controls.keys()
	var overlap: Array[String] = []
	for i in names.size():
		for j in range(i + 1, names.size()):
			if GameplayLayout.overlaps(controls[names[i]], controls[names[j]]):
				overlap.append("%s x %s" % [names[i], names[j]])
	_c("%s: kontroller çakışmıyor" % tag, overlap.is_empty())
	for o in overlap:
		print("      ", o)
	var board_rect: Rect2 = board.board_screen_rect()
	var board_hit: Array[String] = []
	for name in names:
		if name != "serit" and GameplayLayout.overlaps(board_rect, controls[name]):
			board_hit.append(name)
	_c("%s: board alanı HUD kontrolleriyle çakışmıyor" % tag, board_hit.is_empty())
	for b in board_hit:
		print("      ", b)
	_c("%s: şerit board'un altında" % tag, controls["serit"].position.y >= board_rect.end.y - 0.5)
	var view_rect := Rect2(Vector2.ZERO, view)
	var inside: bool = true
	for name in names:
		inside = inside and view_rect.grow(0.5).encloses(controls[name])
	_c("%s: her kontrol ekran içinde" % tag, inside)
	var touch_ok: bool = true
	for type in PowerUp.all():
		var r: Rect2 = controls["slot_" + PowerUp.SAVE_KEYS[type]]
		touch_ok = touch_ok and r.size.x >= UiTokens.TOUCH_MIN and r.size.y >= UiTokens.TOUCH_MIN
	touch_ok = touch_ok and controls["ayarlar"].size.x >= UiTokens.TOUCH_MIN 		and controls["geri"].size.x >= UiTokens.TOUCH_MIN and controls["cikis"].size.x >= UiTokens.TOUCH_MIN
	_c("%s: dokunma hedefleri >= 48" % tag, touch_ok)
	# TASK/060: güç madalyonlarının GERÇEK dokunma alanı (düğme dikdörtgeni) her iki boyutta >= TOUCH_TARGET (84).
	var power_touch: bool = true
	for type in PowerUp.all():
		var pr: Rect2 = controls["slot_" + PowerUp.SAVE_KEYS[type]]
		power_touch = power_touch and pr.size.x >= UiTokens.TOUCH_TARGET and pr.size.y >= UiTokens.TOUCH_TARGET
	_c("%s: güç dokunma alanları >= %d (TASK/060)" % [tag, UiTokens.TOUCH_TARGET], power_touch)
	var seam: Rect2 = _rect(hud.banner_seam)
	_c("%s: banner seam var (y %d, h %d)" % [tag, int(seam.position.y), int(seam.size.y)],
		absf(seam.size.y - banner) < 0.5 and absf(seam.end.y - view.y) < 0.5)
	var seam_hit: bool = false
	for name in names:
		seam_hit = seam_hit or (banner > 0.0 and GameplayLayout.overlaps(seam, controls[name]))
	seam_hit = seam_hit or (banner > 0.0 and GameplayLayout.overlaps(seam, board_rect))
	_c("%s: banner seam'e kontrol/board girmiyor" % tag, not seam_hit)
	var region: Rect2 = board.layout()["board"]
	_c("%s: board bölgesi kullanışlı (>= 700 px)" % tag, region.size.y >= 700.0)


# --- quality/feel (owner 2026-11-03) ---------------------------------------------------------------------------

## Board'a doğrudan parmak olayı (headless: pencere ölçeği yok — dünya → board ekranı).
func _board_touch(board: Node2D, world_x: float, pressed: bool, canceled: bool = false) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = board.world_to_screen(Vector2(world_x, board.drop_line_y() + 200.0))
	t.pressed = pressed
	t.canceled = canceled
	board._unhandled_input(t)


func _feel_aim_guide() -> void:
	print("-- nişan kılavuzu (quality/feel)")
	SaveManager.data["powerups"] = {"bomb": 2, "upgrade": 0, "shake": 1, "clear_small": 3}
	var board: Node2D = await _make_board("res://resources/levels/level_04.tres")
	var x: float = board._center_x() + 60.0
	_c("parmak yokken kılavuz yok", not board.aim_guide_wanted() and board.aim_guide_alpha() == 0.0)
	_board_touch(board, x, true)
	await get_tree().create_timer(0.3).timeout
	_c("parmak basılı (nişan): kılavuz görünür, nişan x'inde", board.aim_guide_wanted()
		and board.aim_guide_alpha() > 0.99 and absf(board._aim_x - x) < 1.0)
	var r: float = TierConfig.radius(board._pending_tier)
	_c("boş kap: iniş tabanda", is_equal_approx(board.guide_landing_y(x, r), board.FLOOR_Y - r))
	_c("iniş taramasının kaba elemesi en büyük tier yarıçapı", board.GUIDE_MAX_RADIUS == TierConfig.radius(TierConfig.MAX_TIER))
	var under: Dumpling = board._spawn_dumpling(4, Vector2(x, board.FLOOR_Y - 42.0))
	under.set_simulation_frozen(true)
	under.has_landed = true
	var expect: float = under.global_position.y - (r + TierConfig.radius(4))
	_c("inmiş parçanın üstü: iniş = ilk temas (daire süpürmesi)", absf(board.guide_landing_y(x, r) - expect) < 0.5)
	_c("yandaki parça (temas yok) inişi değiştirmez",
		is_equal_approx(board.guide_landing_y(x + r + TierConfig.radius(4) + 4.0, r), board.FLOOR_Y - r))
	var falling: Dumpling = board._spawn_dumpling(2, Vector2(x, board.overflow_line_y()))
	falling.set_simulation_frozen(true)
	_c("düşen (inmemiş) parça sayılmaz — kılavuz yığın yüzeyini gösterir", absf(board.guide_landing_y(x, r) - expect) < 0.5)
	falling.queue_free()
	board._powerups.request(PowerUp.Type.BOMB)
	_c("güç hedeflemesinde kılavuz gizli", board._powerups.is_armed() and not board.aim_guide_wanted())
	board._powerups.cancel()
	_c("hedefleme iptal, parmak hâlâ basılı: kılavuz geri", board.aim_guide_wanted())
	board.set_menu_paused(true)
	_c("duraklatma: kılavuz gizli, nişan parmağı unutuldu (bırakışı pencereye gidebilir)",
		not board.aim_guide_wanted() and board._aim_touch == -1)
	board.set_menu_paused(false)
	_c("duraklatmadan dönüş: yeni basış olmadan kılavuz yok", not board.aim_guide_wanted())
	_board_touch(board, x, true)
	_c("yeni basış: kılavuz", board.aim_guide_wanted())
	var before: int = board.live_dumplings().size()
	_board_touch(board, x, false)
	_c("bırakış: parça düştü (oyun aynı), kılavuz kapandı", board.live_dumplings().size() == before + 1
		and not board.aim_guide_wanted() and board._aim_touch == -1)
	_board_touch(board, x, true)
	_c("bırakma beklemesinde basış: kılavuz yok", board._drop_cooldown > 0.0 and not board.aim_guide_wanted())
	await get_tree().create_timer(board.DROP_COOLDOWN + 0.1).timeout
	_c("bekleme bitti, parmak basılı: kılavuz", board.aim_guide_wanted())
	_board_touch(board, x, false, true)
	_c("iptal edilen bırakış (ACTION_CANCEL): parça düşmez, kılavuz kapanır",
		board.live_dumplings().size() == before + 1 and not board.aim_guide_wanted())
	board.queue_free()
	await get_tree().process_frame


func _feel_near_line() -> void:
	print("-- çizgiye yaklaşma uyarısı (quality/feel)")
	var board: Node2D = await _make_board("res://resources/levels/level_10.tres")
	var line: float = board.overflow_line_y()
	var cx: float = board._center_x()
	_c("eşikler: rampa 120 px, gerçek tehlike şeridi aynen (IDLE 0.20 / MAX 1.0)", board.NEAR_LINE_DEPTH == 120.0
		and board.DANGER_STRIPE_ALPHA_IDLE == 0.20 and board.DANGER_STRIPE_ALPHA_MAX == 1.0)
	_c("boş board: rampa 0", board.near_line_target() == 0.0)
	var low: Dumpling = board._spawn_dumpling(4, Vector2(cx + 100.0, line + board.NEAR_LINE_DEPTH + 30.0 + 42.0))
	low.set_simulation_frozen(true)
	low.has_landed = true
	_c("yığın tepesi rampanın altında (çizgi + 150): 0", board.near_line_target() == 0.0)
	var mid: Dumpling = board._spawn_dumpling(3, Vector2(cx - 100.0, line + 60.0 + 34.0))
	mid.set_simulation_frozen(true)
	mid.has_landed = true
	_c("tepe çizginin 60 px altında: 0.5", absf(board.near_line_target() - 0.5) < 0.01)
	var fast: Dumpling = board._spawn_dumpling(2, Vector2(cx, line - 10.0 + 27.0))
	fast.has_landed = true
	fast.linear_velocity = Vector2(0.0, 400.0)
	_c("hızla geçen (inmiş ama hızlı) parça sayılmaz — yanlış alarm yok", absf(board.near_line_target() - 0.5) < 0.01)
	fast.linear_velocity = Vector2.ZERO
	_c("aynı parça yavaşken çizgide: 1", board.near_line_target() == 1.0)
	fast.has_landed = false
	_c("inmemiş parça sayılmaz", absf(board.near_line_target() - 0.5) < 0.01)
	fast.has_landed = true
	fast.is_merging = true
	_c("merge'deki parça sayılmaz", absf(board.near_line_target() - 0.5) < 0.01)
	fast.is_merging = false
	board._near_line = 0.0
	board._tick_near_line(0.1)
	_c("yumuşatma: tek karede sıçramaz (%.2f)" % board.near_line_level(), board.near_line_level() > 0.0
		and board.near_line_level() <= board.NEAR_LINE_RISE * 0.1 + 0.001)
	board.set_menu_paused(true)
	var held: float = board.near_line_level()
	board._tick_near_line(0.5)
	_c("duraklatmada rampa donar", board.near_line_level() == held)
	board.set_menu_paused(false)
	board._overflow_elapsed = 0.0
	board._finish(false)
	board._tick_near_line(5.0)
	_c("round bitince rampa söner", board.near_line_level() == 0.0)
	board.queue_free()
	await get_tree().process_frame


func _sparkles(hud: GameplayHud) -> int:
	var n: int = 0
	for child in hud.get_children():
		if child is CPUParticles2D and not child.is_queued_for_deletion():
			n += 1
	return n


func _feel_endless_best() -> void:
	print("-- sonsuz mod rekor kartı (quality/feel)")
	var haptic_ms: Array[int] = []
	Haptics.set_sink(func(ms: int, _amp: float) -> void: haptic_ms.append(ms), true)
	Haptics.reset_counters()
	SaveManager.data["endless_high_score"] = 0
	var board: Node2D = await _make_board("res://resources/levels/endless.tres")
	var hud: GameplayHud = board.get_node("HUD")
	_c("ilk tur (rekor yok): başlık REKOR, 'Rekor bekliyor', çubuk boş, yüzde '–' (eski 'REKOR 0' + dolu çubuk yok)",
		hud.goal_caption.text == "REKOR" and hud.goal_label.text == Localization.t("GAME_RECORD_NONE")
		and hud.goal_bar.value == 0.0 and hud.goal_percent.text == "–")
	GameState.add_score(350)
	_c("ilk turda skor 350: çubuk hâlâ boş, YENİ REKOR anı YOK", hud.goal_bar.value == 0.0
		and not board.new_best_shown() and not hud.is_new_best() and _sparkles(hud) == 0)
	_c("sonsuz: hedef çerçevesi / yıldızı hiçbir hücrede yok", not range(TierConfig.MAX_TIER).any(
		func(i: int) -> bool: return hud.strip.goal_frame(i).visible or hud.strip.goal_star(i).visible))
	board.queue_free()
	await get_tree().process_frame

	SaveManager.data["endless_high_score"] = 1000
	board = await _make_board("res://resources/levels/endless.tres")
	hud = board.get_node("HUD")
	Haptics.reset_counters()
	haptic_ms.clear()
	_c("rekor 1 000: 'REKOR' + '1 000', %0", hud.goal_caption.text == "REKOR" and hud.goal_label.text == "1 000"
		and hud.goal_percent.text == "0%" and board.endless_record() == 1000)
	GameState.add_score(900)
	_c("900 / 1 000: çubuk 0.9, kutlama yok", absf(hud.goal_bar.value - 0.9) < 0.001 and hud.goal_percent.text == "90%"
		and not board.new_best_shown())
	GameState.add_score(100)
	_c("rekora EŞİT (1 000): henüz yeni rekor değil", not board.new_best_shown() and not hud.is_new_best())
	GameState.add_score(50)
	_c("rekor GEÇİLDİ: başlık YENİ REKOR!, ad canlı skor, taç, altın dolu çubuk", board.new_best_shown() and hud.is_new_best()
		and hud.goal_caption.text == Localization.t("GAME_NEW_BEST") and hud.goal_label.text == "1 050"
		and hud.percent_crown().visible and not hud.goal_percent.visible and hud.goal_bar.value == 1.0)
	_c("tek parıltı + tek HAFİF titreşim", _sparkles(hud) == 1 and haptic_ms.size() == 1
		and haptic_ms[0] == Haptics.DURATION_MS[Haptics.Strength.LIGHT])
	GameState.add_score(200)
	_c("sonraki skor: ad canlı (1 250), ikinci kutlama YOK", hud.goal_label.text == "1 250" and _sparkles(hud) == 1
		and haptic_ms.size() == 1)
	Localization.apply("en")
	_c("dil değişimi (oyun içi Ayarlar) kartı korur (NEW BEST! / 1 250)", hud.goal_caption.text == "NEW BEST!"
		and hud.goal_label.text == "1 250" and hud.is_new_best())
	Localization.apply("tr")
	_c("kayda yazılmadı (rekor yine round sonunda Main'de)", SaveManager.endless_high_score() == 1000)
	board.queue_free()
	await get_tree().process_frame
	Haptics.set_sink(Callable(), false)
	Haptics.reset_counters()


func _feel_goal_strip() -> void:
	print("-- evrim şeridi hedef hücresi (quality/feel)")
	var board: Node2D = await _make_board("res://resources/levels/level_04.tres")
	var strip: EvolutionStrip = board.get_node("HUD").strip
	await get_tree().process_frame
	var only_goal: bool = true
	for i in TierConfig.MAX_TIER:
		var want: bool = i == 5
		only_goal = only_goal and strip.goal_frame(i).visible == want and strip.goal_glow(i).visible == want \
			and strip.goal_star(i).visible == want
	_c("hedef T6: altın çerçeve + hale + yıldız yalnız T6 hücresinde", only_goal)
	_c("ulaşılmamış hedef: sanat tam opak, boş yıldız, periyodik zıplama", strip._arts[5].self_modulate.a == 1.0
		and strip.goal_star(5).texture == strip.STAR_EMPTY and strip.goal_hopping() and not strip.goal_reached())
	_c("hedef dışı ulaşılmamış tier soluk kalır", strip._arts[6].self_modulate.a < 1.0)
	var strip_rect: Rect2 = strip.get_global_rect().grow(2.0)
	_c("hedef çerçevesi şeridin içinde", strip_rect.encloses(strip.goal_frame(5).get_global_rect()))
	board.set_menu_paused(true)
	await get_tree().process_frame
	_c("duraklatmada (pencere / mola) zıplama durur, sanat dinlenmede — dinlenmede tween yok", not strip.goal_hopping()
		and strip.motion_paused() and absf(strip._arts[5].offset_top - strip._art_rest[5]) < 0.01)
	board.set_menu_paused(false)
	await get_tree().process_frame
	_c("oyun sürünce zıplama geri gelir", strip.goal_hopping() and not strip.motion_paused())
	strip.set_reached(6)
	await get_tree().process_frame
	_c("hedefe ulaşıldı: dolu yıldız, zıplama durdu, çerçeve kalır", strip.goal_reached()
		and strip.goal_star(5).texture == strip.STAR_FILLED and not strip.goal_hopping() and strip.goal_frame(5).visible)
	_c("zıplama durunca sanat dinlenme yerinde", absf(strip._arts[5].offset_top - strip._art_rest[5]) < 0.01)
	_c("şeritte hâlâ metin yok", strip.find_children("*", "Label", true, false).is_empty())
	board.queue_free()
	await get_tree().process_frame
