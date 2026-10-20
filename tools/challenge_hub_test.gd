extends Node
## TASK/063 — Meydan Okuma merkezi V3 (Challenge Hub) odak testi. Headless; gerçek `main.tscn`, kayıt
## `user://qa_challenge_hub/`'a YÖNLENDİRİLİR (sahibin kayıt ailesi başta / sonda bayt bayt karşılaştırılır), saat kancası
## sabit gün (2026-10-01 Perşembe → T5 · 420 · 15; 2026-10-02 Cuma → T6 · 540 · 36). Girdi GERÇEK parmak olayları.
##
##   godot --headless --audio-driver Dummy --path . res://tools/challenge_hub_test.tscn
##
## Bölümler:
##   A hiyerarşi + kimlik   kurdele "BUGÜNÜN MEYDAN OKUMASI" → sahne (portalın yıldız halkası + pembe kuyu + gerçek hedef)
##                          → "Büyük Dumpling Yap" → "15 HAMLE" · "+20 HAMUR" → kural satırı → not → BAŞLA (HERO);
##                          text-light; hareket yalnız açık + tamamlanmamışken
##   B durumlar (GERÇEK kayıt) açık · gerçek kazanma akışıyla tamamlandı (+20 tam bir kez) = ödül alındı · eski tamamlanma ·
##                          ileri tamamlanma (monoton gün) · T6 günü · bozuk blok; tamamlanmışta BAŞLA talep yaymaz
##   C girişler             Ana Sayfa MEYDAN karosu ve Harita MEYDAN portalı AYNI merkezi açar (gerçek dokunuş, sahip ekran,
##                          kabuk gizli); GERİ / X / karartma / KAPAT; başka sekmeye geçiş kapatır
##   D kilit (kural)        onboarding bitmeden / gün gerçeği yokken girişler gizli, merkez açılmaz
##   E BAŞLA                Harita'dan açılan merkezden gerçek dokunuşla meydan okuma round'u — kilitli preset sayıları
##                          (hedef / genişlik / bütçe), ACTION_CANCEL round başlatmaz; kural sabitleri değişmedi
##   F kayıt                açmak / kapatmak (iki giriş, GERİ / X / karartma) kayda yazmaz
##   G yerleşim             720×1280 · +banner 112 · 320×568 + banner · 1080×2340 + üst 61 + banner · 720×1600, açık ve
##                          tamamlandı: ekranda, kurdele / X üst payın altında, banner'ın üstünde, kaydırmasız, öğeler
##                          çakışmaz, yazılar kırpılmaz, CTA ≥ 84 (BAŞLA 108)
##   H kaynak sözleşmesi    merkez kayda / reklama dokunmaz, düğmeler GestureGuard, Main kapıları aynen

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DUMPLING_VISUAL: GDScript = preload("res://scripts/game/dumpling_visual.gd")
const DIR: String = "user://qa_challenge_hub"
const PATH: String = DIR + "/save.json"
const MON: String = "2026-09-28"
const WED: String = "2026-09-30"
const THU: String = "2026-10-01"
const FRI: String = "2026-10-02"
const SECTIONS: int = 8
const BACK_GAP_MSEC: int = 320
const FIXTURE_DOUGH: int = 1240
## [pencere, üst güvenli pay, banner yuvası, etiket]
const VIEWS: Array = [
	[Vector2i(720, 1280), 0.0, 0.0, "720×1280"],
	[Vector2i(720, 1280), 0.0, 112.0, "720×1280 + banner 112"],
	[Vector2i(320, 568), 0.0, 112.0, "320×568 + banner 112"],
	[Vector2i(1080, 2340), 61.0, 112.0, "1080×2340 (A36) + üst 61 + banner 112"],
	[Vector2i(720, 1600), 0.0, 0.0, "720×1600"],
]
## Kilitli haftalık preset tablosu (GAME_DESIGN §5.11) — merkez kuralı DEĞİŞTİRMEZ.
const LOCKED_PRESETS: Array = [[5, 600.0, 18], [5, 480.0, 16], [6, 600.0, 38], [5, 420.0, 15], [6, 540.0, 36],
	[6, 480.0, 32], [6, 420.0, 30]]

var _fails: int = 0
var _checks: int = 0
var _sections_done: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _owner_state: Dictionary = {}
var _main: Node2D
var _last_back_msec: int = -100000


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı doğrular → dil açıkça tr (kaydedilmez).
	Localization.apply("tr", false)
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	get_tree().create_timer(280.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 280 s'de bitmedi — SaveManager geri alındı")
			if _main != null and is_instance_valid(_main):
				_main.free()
			_teardown()
			get_tree().quit(2))
	get_window().size = Vector2i(720, 1280)
	await get_tree().process_frame

	await _hierarchy()
	await _states()
	await _entries()
	await _locked()
	await _start_flow()
	await _no_writes()
	await _layout_all()
	_source_contract()
	_c("%d/%d bölüm sonuna kadar koştu (betik hatası yok)" % [_sections_done, SECTIONS], _sections_done == SECTIONS)

	print("-- kayıt")
	await _teardown_main()
	_teardown()
	_c("SaveManager gerçek yola döndü, test klasörü silindi, saat kancası boş, banner yuvası 0",
		SaveManager.save_path == SaveManager.SAVE_PATH and not DirAccess.dir_exists_absolute(DIR)
		and DailyRewards.clock_override == "" and is_zero_approx(UiKit.banner_slot()))
	_c("sahibin gerçek kayıt ailesi (kanonik + .tmp + .bak) bayt-aynı", _owner_snapshot() == _owner_state)
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		_teardown()


# --- A: hiyerarşi + kimlik -------------------------------------------------------------------------------------------

func _hierarchy() -> void:
	print("-- A: bilgi hiyerarşisi, portal kimliği, text-light, hareket")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	await _tap_at(_center_of(_home().challenge_button()))
	await _wait_settled()
	var view: Dictionary = DailyChallenge.current_view()
	_c("Ana Sayfa MEYDAN → merkez açık, kabuk gizli, durum 'available' (bugün %s, T%d · %d hamle)" % [String(view["day_key"]),
		int(view["target_tier"]), int(view["drop_budget"])], hub.visible and not _main.global_nav().visible
		and hub.hub_state() == DailyChallengeOverlay.STATE_AVAILABLE and String(view["day_key"]) == THU)
	var ribbon_label: Label = hub.ribbon_label()
	var ribbon: Control = hub.frame().get_meta(&"ribbon")
	_c("kurdele 'BUGÜNÜN MEYDAN OKUMASI', kurdeleye sığıyor (%d px yazı)" % ribbon_label.get_theme_font_size("font_size"),
		hub.title_text() == "BUGÜNÜN MEYDAN OKUMASI" and _text_width(ribbon_label) <= ribbon_label.size.x + 0.5
		and ribbon.get_global_rect().grow(0.5).encloses(ribbon_label.get_global_rect())
		and ribbon_label.get_theme_font_size("font_size") >= DailyChallengeOverlay.RIBBON_FONT_MIN)
	var art: TextureRect = hub.portrait().get_meta(&"art")
	var body: CanvasItem = hub.portrait().get_meta(&"body")
	_c("sahne = Harita portalının kimliği: aynı yıldız halkası sanatı + pembe candy kuyu + bugünün GERÇEK hedefi (T5)",
		hub.burst().texture == MapChallengePortal.BURST_ART and body.self_modulate == UiTokens.PINK
		and art.texture == DUMPLING_VISUAL.TEXTURES[int(view["target_tier"]) - 1])
	var portal_d: float = MapChallengePortal.WELL_DIAMETER
	_c("büyük hedef görseli: kuyu %.0f px ≥ 140 (portal %.0f, Ana Sayfa karosu %.0f)" % [hub.portrait().size.x, portal_d,
		FeatureTile.WELL], hub.portrait().size.x >= 140.0 and hub.portrait().size.x > portal_d)
	_c("hedef 'Büyük Dumpling Yap' (TierConfig adı) · cip '15 HAMLE' (gerçek bütçe) · cip '+20 HAMUR' (gerçek ödül)",
		hub.goal_text() == TierConfig.tier_name(5) + " Yap" and hub.moves_text() == "%d HAMLE" % int(view["drop_budget"])
		and hub.reward_text() == "+%d HAMUR" % DailyChallenge.REWARD_DOUGH and hub.claimed_text() == "")
	var start: SquishyButton = hub.start_button() as SquishyButton
	_c("BAŞLA = SquishyButton PRIMARY HERO (≥ %d px), KAPAT gizli" % UiTokens.BUTTON_HEIGHT_HERO, start != null
		and start.kind() == SquishyButton.Kind.PRIMARY and start.size_class() == SquishyButton.SizeClass.HERO
		and start.title() == "BAŞLA" and start.get_global_rect().size.y >= float(UiTokens.BUTTON_HEIGHT_HERO) - 0.5
		and start.is_visible_in_tree() and not hub.close_cta().visible)
	# Okuma sırası yukarıdan aşağı: kurdele → sahne → hedef → cipler → kural satırı → not → BAŞLA.
	var goal: Control = hub.frame().find_child("Goal", true, false)
	var hint: Control = hub.frame().find_child("HintRow", true, false)
	var note: Control = hub.frame().find_child("Isolation", true, false)
	var ys: Array[float] = [ribbon.get_global_rect().get_center().y, hub.portrait().get_global_rect().get_center().y,
		goal.get_global_rect().get_center().y, hub.chips_row().get_global_rect().get_center().y,
		hint.get_global_rect().get_center().y, note.get_global_rect().get_center().y, start.get_global_rect().get_center().y]
	var ordered: bool = true
	for i in range(1, ys.size()):
		ordered = ordered and ys[i] > ys[i - 1]
	_c("okuma sırası: kurdele → hedef görseli → ad → hamle / ödül → kural → not → BAŞLA %s" % str(ys.map(
		func(y: float) -> int: return int(y))), ordered)
	var long: Array[String] = []
	var count: int = 0
	for label in _visible_labels(hub.frame()):
		count += 1
		if label.text.length() > 46:
			long.append(label.text)
	var all_text: String = " ".join(_visible_labels(hub.frame()).map(func(l: Label) -> String: return l.text))
	_c("text-light: %d görünür yazı (≤ 9), hiçbiri 46 karakteri aşmaz %s; eski cümleler yok" % [count, str(long)],
		count <= 9 and long.is_empty() and not all_text.contains("hamlede") and not all_text.contains("İlk tamamlayışta")
		and not all_text.contains("Her gün yeni"))
	_c("yalıtım notu durur (owner kilidi): 'Görev, XP ve sandık ilerlemesine sayılmaz.'",
		hub.isolation_text() == "Görev, XP ve sandık ilerlemesine sayılmaz.")
	var r0: float = hub.burst().rotation
	await get_tree().create_timer(0.35).timeout
	_c("açık merkezde yıldız halkası döner, tamam rozeti gizli (%.3f → %.3f rad)" % [r0, hub.burst().rotation],
		not is_equal_approx(r0, hub.burst().rotation) and not hub.done_badge().visible and hub.is_processing())
	await _back()
	await _wait_settled()
	_c("GERİ → kapandı, hareket durdu (işlem kapalı)", not hub.visible and not hub.is_processing())
	_sections_done += 1


# --- B: durumlar (gerçek kayıt) --------------------------------------------------------------------------------------

func _states() -> void:
	print("-- B: durumlar — gerçek kayıt verisinden")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	var home: CanvasLayer = _home()
	_c("ön koşul: kayıtta tamamlanma yok, Hamur %d" % FIXTURE_DOUGH, SaveManager.daily_challenge_completed_day() == ""
		and SaveManager.dough() == FIXTURE_DOUGH)
	await _open_from(0)
	await _wait_settled()
	# Gerçek akış: BAŞLA → meydan okuma round'u → kazanma (board'un kendi bitişi) → Main'in tek ödül işlemi.
	await _tap_at(_center_of(hub.start_button()))
	await _settle(3)
	var board: Node2D = _main._board
	_c("BAŞLA → meydan okuma round'u", board != null and board.is_daily_challenge())
	if board != null:
		board._finish(true)
	await get_tree().create_timer(_main.RESULT_DELAY + 0.3).timeout
	await _settle(2)
	_c("kazanma: sonuç 'MEYDAN OKUMA TAMAM!', kayıt tamamlanma günü %s, Hamur tam +20 (%d)" % [THU, SaveManager.dough()],
		_main._result.visible and _main._result.title_text() == "MEYDAN OKUMA TAMAM!"
		and SaveManager.daily_challenge_completed_day() == THU and SaveManager.dough() == FIXTURE_DOUGH + 20)
	await _wait_settled()
	await _tap_at(_center_of(_main._result.primary_button()))
	await _wait_settled()
	_c("ANA SAYFA → Ana Sayfa; MEYDAN karosu nane TAMAM", _main._board == null and _main._active_tab == 0
		and home.is_challenge_done_shown())
	await _tap_at(_center_of(home.challenge_button()))
	await _wait_settled()
	_c("tamamlandı merkezi: 'completed', '+20 ALINDI' (ödül alındı), ✓ TAMAMLANDI + 'Yarın yenilenir', KAPAT; BAŞLA / '+20 HAMUR' / kural satırı yok",
		hub.visible and hub.hub_state() == DailyChallengeOverlay.STATE_COMPLETED and hub.claimed_text() == "+20 ALINDI"
		and hub.is_done_shown() and hub.tomorrow_text() == "Yarın yenilenir" and hub.close_cta().is_visible_in_tree()
		and (hub.close_cta() as SquishyButton).title() == "KAPAT" and not hub.start_button().visible
		and hub.reward_text() == "" and hub.hint_text() == "" and hub.moves_text() == "15 HAMLE"
		and hub.isolation_text() != "")
	var r0: float = hub.burst().rotation
	await get_tree().create_timer(0.3).timeout
	_c("tamamlandı: sahne sakin — halka durur, hale / pırıltı söner, nane ✓ rozeti", is_equal_approx(r0, hub.burst().rotation)
		and hub.done_badge().is_visible_in_tree() and not hub.is_processing())
	var requests: Array[int] = [0]
	hub.start_requested.connect(func(_d: String) -> void: requests[0] += 1)
	hub.start_button().pressed.emit()
	_c("tamamlanmış günde BAŞLA (kod yolu) talep YAYMAZ — tekrar / pratik modu yok", requests[0] == 0 and _main._board == null)
	var dough_now: int = SaveManager.dough()
	await _tap_at(_center_of(hub.close_cta()))
	await _wait_settled()
	_c("KAPAT kapatır; ikinci ödül yok (Hamur aynı)", not hub.visible and SaveManager.dough() == dough_now)
	# Harita'dan da aynı gerçek durum.
	await _tab(1)
	await _tap_at(_center_of_canvas_portal())
	await _wait_settled()
	_c("Harita portalı ✓ ve aynı tamamlandı merkezi", _map().challenge_portal().is_completed() and hub.visible
		and hub.hub_state() == DailyChallengeOverlay.STATE_COMPLETED)
	await _back()
	await _wait_settled()
	# Eski tamamlanma (dün) → bugün açık.
	await _boot({"daily_challenge": {"version": 1, "completed_day_key": WED}})
	hub = _hub()
	await _open_from(0)
	_c("dünün tamamlanması bugünü kilitlemez: açık, '+20 HAMUR'", hub.hub_state() == DailyChallengeOverlay.STATE_AVAILABLE
		and hub.reward_text() == "+20 HAMUR" and hub.shown_day() == THU)
	hub.close_sheet(false)
	await _wait_settled()
	# İleri tamamlanma (saat geri alındı): monoton gün — en yeni kabul edilen gün (Cuma) tamamlandı olarak kalır.
	await _boot({"daily_challenge": {"version": 1, "completed_day_key": FRI}})
	hub = _hub()
	await _open_from(0)
	_c("saat geri alınmış (kayıt Cuma tamam, saat Perşembe): merkez Cuma'da kalır, tamamlandı (eski gün açılmaz)",
		hub.shown_day() == FRI and hub.hub_state() == DailyChallengeOverlay.STATE_COMPLETED
		and hub.goal_text() == "Dev Dumpling Yap" and hub.moves_text() == "36 HAMLE")
	hub.close_sheet(false)
	await _wait_settled()
	# T6 günü (Cuma), tamamlanmamış.
	await _boot({}, FRI)
	hub = _hub()
	await _open_from(1)
	var art: TextureRect = hub.portrait().get_meta(&"art")
	_c("Cuma (T6 · 540 · 36): 'Dev Dumpling Yap', '36 HAMLE', T6 sanatı, '+20 HAMUR'", hub.goal_text() == "Dev Dumpling Yap"
		and hub.moves_text() == "36 HAMLE" and art.texture == DUMPLING_VISUAL.TEXTURES[5]
		and hub.reward_text() == "+20 HAMUR")
	hub.close_sheet(false)
	await _wait_settled()
	# Bozuk blok → varsayılan (tamamlanma yok).
	await _boot({"daily_challenge": {"version": 99, "completed_day_key": THU}})
	hub = _hub()
	await _open_from(0)
	_c("bozuk / bilinmeyen sürümlü blok → varsayılan: açık", hub.hub_state() == DailyChallengeOverlay.STATE_AVAILABLE)
	hub.close_sheet(false)
	await _wait_settled()
	_sections_done += 1


# --- C: girişler ---------------------------------------------------------------------------------------------------

func _entries() -> void:
	print("-- C: Ana Sayfa MEYDAN ve Harita MEYDAN aynı merkezi açar")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	var opens: Array[int] = [0]
	hub.opened.connect(func() -> void: opens[0] += 1)
	await _tap_at(_center_of(_home().challenge_button()))
	var home_view: Dictionary = hub.view()
	_c("Ana Sayfa karosu → merkez tam bir kez, sahibi Ana Sayfa, kabuk gizli", hub.visible and opens[0] == 1
		and int(_main._challenge_origin_tab) == 0 and not _main.global_nav().visible)
	await _tap_at(_center_of(_home().challenge_button()))
	_c("açıkken hızlı ikinci dokunuş ikinci açılış / round üretmez", opens[0] == 1 and _main._board == null)
	await _back()
	await _wait_settled()
	_c("GERİ → kapanır, Ana Sayfa'da kalınır, kabuk görünür", not hub.visible and _main._active_tab == 0
		and _main.global_nav().visible and _main.quit_requests == 0)
	await _tab(1)
	await _tap_at(_center_of_canvas_portal())
	_c("Harita portalı → AYNI merkez (aynı içerik), sahibi Harita, kabuk gizli", hub.visible and opens[0] == 2
		and hub.view() == home_view and int(_main._challenge_origin_tab) == 1 and _main._active_tab == 1
		and not _main.global_nav().visible)
	await _wait_settled()
	await _tap_at(_center_of(hub.close_button()))
	await _wait_settled()
	_c("X → kapanır, Harita'da kalınır", not hub.visible and _main._active_tab == 1 and _map().visible
		and _main.global_nav().visible)
	await _tap_at(_center_of_canvas_portal())
	await _wait_settled()
	await _tap_at(_screen(_dim_point(hub.frame())))
	await _wait_settled()
	_c("karartmaya dokunuş → kapanır, Harita'da kalınır", not hub.visible and _main._active_tab == 1)
	await _tap_at(_center_of_canvas_portal())
	await _settle(2)
	_main._show_tab(3)
	await _wait_settled()
	_c("Harita'dan açılan merkez başka sekmeye geçişte kapanır", not hub.visible and _main._active_tab == 3)
	await _tab(0)
	await _tap_at(_center_of(_home().challenge_button()))
	await _settle(2)
	_main._show_tab(1)
	await _wait_settled()
	_c("Ana Sayfa'dan açılan merkez Harita'ya geçişte kapanır", not hub.visible and _main._active_tab == 1)
	_sections_done += 1


# --- D: kilit (kural) -----------------------------------------------------------------------------------------------

func _locked() -> void:
	print("-- D: kilit — kural gereği girişler gizli, merkez açılmaz")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	SaveManager.data["onboarding_completed"] = false
	_home().refresh_daily_challenge()
	_map().refresh_challenge()
	_main.open_daily_challenge()
	_c("onboarding bitmeden: Ana Sayfa karosu + Harita portalı gizli, merkez açılmaz", not _home().challenge_button().visible
		and not _map().challenge_portal().visible and not hub.visible)
	SaveManager.data["onboarding_completed"] = true
	DailyRewards.clock_override = "bozuk-saat"
	SaveManager.data["daily_rewards"]["last_seen_day_key"] = ""
	_home().refresh_daily_challenge()
	_map().refresh_challenge()
	_main.open_daily_challenge()
	_c("gün gerçeği yok: girişler gizli, merkez açılmaz", not _home().challenge_button().visible
		and not _map().challenge_portal().visible and not hub.visible)
	DailyRewards.clock_override = THU
	SaveManager.data["daily_rewards"]["last_seen_day_key"] = THU
	_home().refresh_daily_challenge()
	_map().refresh_challenge()
	_c("gün geri gelince girişler görünür", _home().challenge_button().visible and _map().challenge_portal().visible)
	_sections_done += 1


# --- E: BAŞLA ------------------------------------------------------------------------------------------------------

func _start_flow() -> void:
	print("-- E: BAŞLA → kilitli kurallarla meydan okuma round'u")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	await _tab(1)
	await _tap_at(_center_of_canvas_portal())
	await _wait_settled()
	var start: Button = hub.start_button()
	await _finger(_center_of(start), true)
	await _cancel_finger(_center_of(start))
	_c("BAŞLA'da ACTION_CANCEL → round yok, merkez açık", _main._board == null and hub.visible)
	await _wait_settled()
	await _tap_at(_center_of(start))
	await _settle(3)
	var board: Node2D = _main._board
	var preset: Array = LOCKED_PRESETS[3]
	_c("Harita'dan açılan merkezin BAŞLA'sı → meydan okuma round'u, Perşembe preset'i T%d · %.0f · %d (kural aynen)" % [
		int(preset[0]), float(preset[1]), int(preset[2])], board != null and board.is_daily_challenge()
		and _main._challenge_day == THU and board.drop_budget() == int(preset[2])
		and board.level.target_tier == int(preset[0]) and is_equal_approx(board.level.container_width, float(preset[1]))
		and not hub.visible and board.drops_used() == 0)
	var table_ok: bool = DailyChallenge.PRESETS.size() == LOCKED_PRESETS.size()
	for i in LOCKED_PRESETS.size():
		var row: Array = LOCKED_PRESETS[i]
		var p: Dictionary = DailyChallenge.PRESETS[i]
		table_ok = table_ok and int(p["target_tier"]) == int(row[0]) \
			and is_equal_approx(float(p["container_width"]), float(row[1])) and int(p["drop_budget"]) == int(row[2])
	_c("kural sabitleri DEĞİŞMEDİ: haftalık tablo, ödül 20, yatışma 1.5 / 5.0, önek sm-dc-v1", table_ok
		and DailyChallenge.REWARD_DOUGH == 20 and is_equal_approx(DailyChallenge.SETTLE_QUIET_SEC, 1.5)
		and is_equal_approx(DailyChallenge.SETTLE_CAP_SEC, 5.0) and DailyChallenge.SEQUENCE_PREFIX == "sm-dc-v1")
	if board != null:
		_main.abandon_run()
		await _wait_settled()
	_c("terk → Ana Sayfa (mevcut çıkış kuralı), ödül / tamamlanma yok", _main._board == null and _main._active_tab == 0
		and SaveManager.daily_challenge_completed_day() == "" and SaveManager.dough() == FIXTURE_DOUGH)
	_sections_done += 1


# --- F: kayıt yazılmaz ---------------------------------------------------------------------------------------------

func _no_writes() -> void:
	print("-- F: merkezi açmak / kapatmak kayda yazmaz")
	await _boot()
	var hub: DailyChallengeOverlay = _hub()
	var before: Dictionary = _test_family()
	await _tap_at(_center_of(_home().challenge_button()))
	await _back()
	await _wait_settled()
	await _tab(1)
	await _tap_at(_center_of_canvas_portal())
	await _wait_settled()
	await _tap_at(_center_of(hub.close_button()))
	await _wait_settled()
	await _tap_at(_center_of_canvas_portal())
	await _wait_settled()
	await _tap_at(_screen(_dim_point(hub.frame())))
	await _wait_settled()
	_c("test kaydı bayt-aynı (Ana Sayfa / Harita girişi, GERİ, X, karartma)", not hub.visible and _test_family() == before)
	_sections_done += 1


# --- G: yerleşim ---------------------------------------------------------------------------------------------------

func _layout_all() -> void:
	print("-- G: yerleşim — 5 görünüm × açık / tamamlandı")
	for spec in VIEWS:
		get_window().size = spec[0]
		UiKit.set_banner_slot(float(spec[2]))
		for done: bool in [false, true]:
			var extra: Dictionary = {"daily_challenge": {"version": 1, "completed_day_key": THU if done else ""}}
			await _boot(extra)
			await _apply_view(float(spec[1]), float(spec[2]))
			await _open_from(0)
			await _check_layout("%s %s" % [String(spec[3]), "tamamlandı" if done else "açık"], float(spec[1]))
			_hub().close_sheet(false)
			_hub().layout_with_safe_top(-1.0)
	get_window().size = Vector2i(720, 1280)
	UiKit.set_banner_slot(0.0)
	_sections_done += 1


func _apply_view(safe_top: float, slot: float) -> void:
	for screen: CanvasLayer in _main._screens:
		if screen.has_method("_layout_with_safe_top"):
			screen._layout_with_safe_top(safe_top)
	_hub().layout_with_safe_top(safe_top if safe_top > 0.0 else -1.0)
	_main._on_banner_slot_changed(slot)
	await _settle(2)


func _check_layout(tag: String, safe_top: float) -> void:
	var hub: DailyChallengeOverlay = _hub()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var frame: Rect2 = hub.frame().get_global_rect()
	var ribbon: Rect2 = (hub.frame().get_meta(&"ribbon") as Control).get_global_rect()
	var close: Rect2 = hub.close_button().get_global_rect()
	var floor_y: float = view.y - UiKit.bottom_inset(view)
	_c("%s: pencere ekranda; kurdele / X üst payın altında, gövde banner yuvasının üstünde (alt %.0f ≤ %.0f)" % [tag,
		frame.end.y, floor_y], frame.position.x >= 0.0 and frame.end.x <= view.x + 0.5 and ribbon.position.y >= safe_top - 0.5
		and close.position.y >= safe_top - 0.5 and frame.end.y <= floor_y + 0.5)
	_c("%s: kaydırma gerekmez — merkezin tamamı tek bakışta" % tag, not bool(hub.frame().get_meta(&"body_scrolls", true)))
	var cta: Button = hub.close_cta() if hub.close_cta().visible else hub.start_button()
	var cta_rect: Rect2 = cta.get_global_rect()
	var min_h: float = float(UiTokens.BUTTON_HEIGHT_HERO if cta == hub.start_button() else UiTokens.TOUCH_TARGET)
	_c("%s: CTA (%s) pencere içinde, ≥ %.0f px; X ≥ 48" % [tag, (cta as SquishyButton).title(), min_h],
		frame.grow(0.5).encloses(cta_rect) and cta_rect.size.y >= min_h - 0.5 and close.size.x >= 48.0)
	# Madalyon = yıldız halkasının DÖNMEMİŞ dikdörtgeni (halka döner — kendi global dikdörtgeni dönüşle kayar).
	var burst: Rect2 = hub.medal().get_global_rect()
	var goal: Rect2 = (hub.frame().find_child("Goal", true, false) as Control).get_global_rect()
	var chips: Rect2 = hub.chips_row().get_global_rect()
	var stage: Rect2 = hub.stage().get_global_rect()
	_c("%s: yıldız halkası sahnede, ada / ciplere binmez, ribbon'un altında; cipler pencere içinde" % tag,
		stage.grow(1.0).encloses(burst) and burst.end.y <= goal.position.y + 1.0 and goal.end.y <= chips.position.y + 1.0
		and burst.position.y >= ribbon.end.y - 30.0 and frame.grow(0.5).encloses(chips))
	if hub.done_badge().visible:
		_c("%s: ✓ rozeti sahnede" % tag, stage.grow(1.0).encloses(hub.done_badge().get_global_rect()))
	var clipped: Array[String] = []
	for label in _visible_labels(hub.frame()):
		var lr: Rect2 = label.get_global_rect()
		var fits: bool = label.get_visible_line_count() >= label.get_line_count() \
			if label.autowrap_mode != TextServer.AUTOWRAP_OFF else _text_width(label) <= label.size.x + 0.5
		if not fits or lr.position.x < frame.position.x - 0.5 or lr.end.x > frame.end.x + 0.5 or lr.end.y > frame.end.y + 0.5:
			clipped.append(label.text)
	_c("%s: yazılar kırpılmıyor, pencere içinde %s" % [tag, str(clipped)], clipped.is_empty())


# --- H: kaynak sözleşmesi ------------------------------------------------------------------------------------------

func _source_contract() -> void:
	print("-- H: kaynak sözleşmesi")
	var code: String = _strip_comments(FileAccess.get_file_as_string("res://scripts/ui/daily_challenge_overlay.gd"))
	var hits: Array[String] = []
	for token: String in ["SaveManager", "save_game", "complete_daily_challenge", "add_dough", "MonetizationManager",
			"AdEvents", "show_rewarded", "try_show_interstitial", "set_surface", "DailyRewards"]:
		if code.contains(token):
			hits.append(token)
	_c("merkez kayda / saate / reklama dokunmaz (yalnız Main'in verdiği görünüm) %s" % str(hits), hits.is_empty())
	_c("merkezin üç düğmesi TASK/055 GestureGuard'da (X / BAŞLA / KAPAT)",
		code.contains("GestureGuard.on_pressed(_frame.get_meta(&\"close_button\") as Button, close_sheet)")
		and code.contains("GestureGuard.on_pressed(_start, _on_start_pressed)")
		and code.contains("GestureGuard.on_pressed(_close_cta, close_sheet)"))
	var main_code: String = _strip_comments(FileAccess.get_file_as_string("res://scripts/main.gd"))
	var open_fn: String = _function(main_code, "func open_daily_challenge(")
	_c("Main kapıları aynen: onboarding, tutorial, round, yalnız Ana Sayfa / Harita, yaş ekranı, diğer pencereler, gün gerçeği",
		open_fn.contains("Onboarding.is_completed()") and open_fn.contains("is_tutorial_active()")
		and open_fn.contains("_active_tab != 0 and _active_tab != 1") and open_fn.contains("_age_panel")
		and open_fn.contains("_missions") and open_fn.contains("view.is_empty()"))
	_sections_done += 1


# --- Yardımcılar ---------------------------------------------------------------------------------------------------

func _home() -> CanvasLayer:
	return _main._screens[0]


func _map() -> CanvasLayer:
	return _main._screens[1]


func _hub() -> DailyChallengeOverlay:
	return _main._challenge_sheet


## Merkezi verilen ekrandan kod yoluyla açar (Main'in gerçek kapısıyla) ve açılış animasyonunu bekler.
func _open_from(tab: int) -> void:
	_main._show_tab(tab)
	await _settle(2)
	_main.open_daily_challenge()
	await get_tree().create_timer(UiMotion.MODAL_TIME + 0.25).timeout
	await _settle(2)


func _center_of_canvas_portal() -> Vector2:
	var portal: MapChallengePortal = _map().challenge_portal()
	return _screen(portal.global_position + portal.well_center())


func _fixture(extra: Dictionary, day: String) -> Dictionary:
	var content: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2, "4": 3},
		"endless_high_score": 0, "dough": FIXTURE_DOUGH, "total_merges": 40, "merges_since_bonus_chest": 10,
		"unlocked_skins": ["common_01"], "profile_showcase": [],
		"powerups": {"bomb": 0, "upgrade": 2, "shake": 1, "clear_small": 1}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "", "daily_streak": 3,
		"last_login_date": Time.get_date_string_from_system(), "age_ad_band": "ADULT", "next_age_transition_date": "",
		"player_meta_version": 1, "player_xp": 400, "total_rounds_played": 12, "highest_tier_created": 4,
		"unlocked_achievements": [], "daily_challenge": {"version": 1, "completed_day_key": ""},
		"daily_rewards": {"day_key": day, "free_chest_claimed": true, "ad_chests_claimed": 2,
			"dough_ad_claimed": true, "popup_seen_day": day, "last_seen_day_key": day},
		"missions": {"version": 1, "day_key": day, "week_start_day_key": MON,
			"daily_progress": {"daily_merges": 5, "daily_rounds": 0, "daily_clear": 0}, "daily_rewarded": [],
			"weekly_progress": {"weekly_merges": 30, "weekly_rounds": 4, "weekly_clears": 2}, "weekly_rewarded": []}}
	for key: String in extra:
		content[key] = extra[key]
	return content


## Temiz kayıt + Main (Ana Sayfa), sabit gün.
func _boot(extra: Dictionary = {}, day: String = THU) -> void:
	await _teardown_main()
	_clean()
	DailyRewards.clock_override = day
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(_fixture(extra, day), "\t"))
	file.close()
	SaveManager.load_game()
	_main = MAIN_SCENE.instantiate()
	_main.set("quit_suppressed", true)
	add_child(_main)
	await _settle(3)
	await _wait_settled()


func _tab(index: int) -> void:
	_main._show_tab(index)
	await _wait_settled()


func _touch_event(pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = pos
	touch.pressed = pressed
	return touch


func _finger(pos: Vector2, pressed: bool) -> void:
	Input.parse_input_event(_touch_event(pos, pressed))
	Input.flush_buffered_events()
	await get_tree().process_frame


func _cancel_finger(pos: Vector2) -> void:
	var cancel := _touch_event(pos, false)
	cancel.canceled = true
	Input.parse_input_event(cancel)
	Input.flush_buffered_events()
	await _settle(2)


func _tap_at(pos: Vector2) -> void:
	await _finger(pos, true)
	await _finger(pos, false)
	await _settle(3)


## Android geri (Main'in 250 ms debounce'u gerçek saatle).
func _back() -> void:
	var gap: int = maxi(_last_back_msec + BACK_GAP_MSEC, int(_main.get("_last_back_msec")) + BACK_GAP_MSEC) \
		- Time.get_ticks_msec()
	if gap > 0:
		await get_tree().create_timer(float(gap) / 1000.0).timeout
	_last_back_msec = Time.get_ticks_msec()
	_notify_tree(get_tree().root, NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle(1)


func _notify_tree(node: Node, what: int) -> void:
	node.notification(what)
	var i: int = 0
	while i < node.get_child_count(true):
		var child: Node = node.get_child(i, true)
		if not (child is Window):
			_notify_tree(child, what)
		i += 1


func _screen(canvas: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * canvas


func _center_of(control: Control) -> Vector2:
	return _screen(control.get_global_rect().get_center())


## Karartmada pencerenin dışında kalan bir nokta (tuval).
func _dim_point(frame: Control) -> Vector2:
	var rect: Rect2 = frame.get_global_rect()
	var view_h: float = get_viewport().get_visible_rect().size.y
	var below: float = view_h - rect.end.y
	var above: float = rect.position.y - UiKit.MODAL_RIBBON_OVERHANG
	return Vector2(rect.get_center().x, rect.end.y + below * 0.5) if below >= above \
		else Vector2(rect.get_center().x, above * 0.5)


func _visible_labels(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	for node in _all_nodes(root):
		if node is Label and (node as Label).is_visible_in_tree() and not (node as Label).text.is_empty():
			out.append(node)
	return out


func _all_nodes(root: Node) -> Array[Node]:
	var out: Array[Node] = [root]
	for child in root.get_children():
		out.append_array(_all_nodes(child))
	return out


func _text_width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size("font_size")).x


func _strip_comments(code: String) -> String:
	var lines: PackedStringArray = []
	for line in code.split("\n"):
		var at: int = line.find("#")
		lines.append(line if at == -1 else line.substr(0, at))
	return "\n".join(lines)


func _function(code: String, header: String) -> String:
	var start: int = code.find(header)
	if start < 0:
		return ""
	var end: int = code.find("\nfunc ", start + header.length())
	return code.substr(start, (end if end >= 0 else code.length()) - start)


func _wait_settled() -> void:
	await get_tree().create_timer(0.45).timeout
	await _settle(1)


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _teardown_main() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
		_main = null
		await _settle(2)


func _teardown() -> void:
	DailyRewards.clock_override = ""
	DailyRewards.auto_popup_enabled = false
	UiKit.set_banner_slot(0.0)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _clean() -> void:
	for p: String in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_family() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out
