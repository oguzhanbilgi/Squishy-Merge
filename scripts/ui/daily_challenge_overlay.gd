class_name DailyChallengeOverlay
extends CanvasLayer
## Meydan Okuma merkezi V3 (TASK/063 Challenge Hub — TASK/047 MEYDAN OKUMA penceresinin evrimi; GAME_DESIGN §5.11,
## UI_VISUAL_SYSTEM §26 + TASK/063 bölümü). Ana Sayfa'nın MEYDAN karosu ve Harita'nın MEYDAN portalı AYNI merkezi açar.
## Main'e ait ikincil pencere (katman 12, GÖREVLER ailesi): `UiKit.modal_shell` + pembe kurdele + oturmuş X + karartma;
## yeni ekran / sekme / reklam yüzeyi DEĞİL (açan ekranın banner'ı aynen, pencere yuvanın üstüne oturur).
##
## Bilgi hiyerarşisi (Product Vision V3 §10; TEXT-LIGHT §29 — sanat + kısa kelime + sayı):
##   KURDELE  "BUGÜNÜN MEYDAN OKUMASI"
##   SAHNE    Harita portalının kimliği büyük: pembe yıldız halkası (yavaş döner) + pembe candy kuyu + bugünün GERÇEK hedef
##            dumpling'i (T5 / T6) + pırıltılar. Bugün tamamlandıysa sakin (halka durur, hale / pırıltı söner) + nane ✓.
##   HEDEF    "Büyük Dumpling Yap" (hedef adı TierConfig'ten)
##   CİPLER   "15 HAMLE" (bırakış bütçesi) · Hamur ikonu "+20 HAMUR" (ilk başarı ödülü) | tamam: nane Hamur "+20 ALINDI"
##   DURUM    açık: ↻ "Sınırsız deneme · parça sırası gün boyu aynı" | tamam: nane "✓ TAMAMLANDI" + "Yarın yenilenir"
##   NOT      "Görev, XP ve sandık ilerlemesine sayılmaz." (owner kilidi — her durumda, KALDIRILMAZ)
##   CTA      BAŞLA (`SquishyButton` PRIMARY HERO) | tamam: KAPAT (SECONDARY) — tekrar / pratik modu YOK (kural)
##
## "Bugün tamamlandı" ile "ödül alındı" AYNI durumdur: ilk başarının +20'si otomatik ve tamamlanmayla aynı kayıt yazmasında
## verilir (ayrı talep yok). Kilitli durum kural gereği görünmez: onboarding bitmeden / gün gerçeği yokken girişler gizli ve
## Main merkezi açmaz. Seri / takvim / haftalık zincir YOK (owner kararı ister — UI_VISUAL_SYSTEM §26.6).
##
## Açmak / kapatmak / BAŞLA kayda YAZMAZ: BAŞLA yalnız gösterilen günle `start_requested` yayar — Main günü YENİDEN okur,
## gün değiştiyse merkezi bugüne tazeler (eski günün meydan okuması başlamaz). X / karartma / KAPAT / Android geri (Main)
## kapatır; açılış ve kapanış Main'in 300 ms parmak yatışmasını başlatır (Main bağlar). Tüm düğmeler TASK/055
## `GestureGuard` sahipliğinde.

signal opened
signal closed
signal start_requested(day_key: String)

## Yerelleştirme: oyuncu metinleri ÇEVİRİ ANAHTARI (localization/meta.csv; KAPAT ortak core.csv). Statik etiketler
## bağlı; hedef / çipler / kurdele sığdırma dil değişince `_on_locale_changed` (açık merkezde de).
const TITLE: String = "CHAL_HUB_TITLE"
const WIDTH: float = 600.0
## Hedef satırı: "Büyük Dumpling Yap" / "Dev Dumpling Yap".
const GOAL_FORMAT: String = "CHAL_GOAL"
## Bırakış bütçesi: Ana Sayfa karosu ve oyun HUD'unun "HAMLE" kelimesi.
const MOVES_FORMAT: String = "CHAL_MOVES"
const REWARD_FORMAT: String = "DAILY_DOUGH_AMOUNT"
## Bugün tamamlandı = ilk başarı ödülü verildi (GÖREVLER'in ALINDI dili).
const CLAIMED_FORMAT: String = "CHAL_CLAIMED"
const HINT_TEXT: String = "CHAL_HINT"
const ISOLATION_TEXT: String = "CHAL_ISOLATION"
const START_TEXT: String = "CHAL_START"
const DONE_TEXT: String = "CHAL_DONE"
const TOMORROW_TEXT: String = "CHAL_TOMORROW"
const CLOSE_TEXT: String = "UI_CLOSE"
## Durum adları (test / inceleme).
const STATE_AVAILABLE: StringName = &"available"
const STATE_COMPLETED: StringName = &"completed"

## Sahne ölçüleri: kuyu çapı, yıldız halkası / kuyu oranı (portalla aynı 1.56), sanat / kuyu oranı.
const WELL_SIZE: float = 150.0
const BURST_SCALE: float = 1.56
const ART_SCALE: float = 0.78
## Sahnenin yüksekliği: yıldız halkası + nefes payı.
const STAGE_HEIGHT: float = 244.0
const DONE_BADGE: float = 54.0
const GOAL_SIZE: int = 36
const CHIP_TEXT: int = 22
const CHIP_ICON: float = 30.0
const HINT_SIZE: int = 17
const NOTE_SIZE: int = 16
## Kurdele yazısı: tema 32 px; uzun başlık kurdelenin iç genişliğine sığana kadar küçülür (en az 22).
const RIBBON_FONT_MAX: int = 30
const RIBBON_FONT_MIN: int = 22
## Hareket (portalla aynı sakin ritim; RNG yok).
const SPIN_PERIOD: float = 14.0
const BREATH_PERIOD: float = 2.2
const MEDAL_POP: float = 1.06
const BURST_ART: Texture2D = preload("res://assets/visual/ui/badge_starburst.png")
const STAR_ART: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
const DUMPLING_VISUAL: GDScript = preload("res://scripts/game/dumpling_visual.gd")

var _frame: Control
var _ribbon_label: Label
var _stage: Control
var _medal: Control
var _glow: NinePatchRect
var _burst: TextureRect
var _well: Control
var _sparkles: Array[TextureRect] = []
var _done_badge: Control
var _goal: Label
var _chips: HBoxContainer
var _moves_chip: PanelContainer
var _moves: Label
var _reward_chip: PanelContainer
var _reward: Label
var _claimed_chip: PanelContainer
var _claimed: Label
var _hint_row: HBoxContainer
var _hint: Label
var _done_row: HBoxContainer
var _done_chip: PanelContainer
var _tomorrow: Label
var _isolation: Label
var _start: SquishyButton
var _close_cta: SquishyButton
var _view: Dictionary = {}
var _completed: bool = false
var _target_tier: int = 5
var _time: float = 0.0
var _safe_top_override: float = -1.0

@onready var _dim: ColorRect = $Center/Dim
@onready var _anchor: CenterContainer = $Center/Anchor


func _ready() -> void:
	visible = false
	set_process(false)
	_frame = UiKit.modal_shell(Localization.t(TITLE), WIDTH, &"ribbon", false, true)
	_frame.name = "DailyChallengeShell"
	_anchor.add_child(_frame)
	_ribbon_label = (_frame.get_meta(&"ribbon") as Control).get_meta(&"title_label")
	Localization.bind(_ribbon_label, TITLE)
	_fit_ribbon()
	_build_hero(_frame.get_meta(&"hero"))
	_build_body(_frame.get_meta(&"body"))
	_build_footer(_frame.get_meta(&"footer"))
	GestureGuard.on_pressed(_frame.get_meta(&"close_button") as Button, close_sheet)
	UiKit.attach_dim_close(_dim, close_sheet)
	$Center.resized.connect(func() -> void:
		if visible:
			UiKit.seat_modal_below_safe_top(_anchor, _frame, _safe_top_override))
	Localization.locale_changed.connect(_on_locale_changed)
	_apply_state()
	UiKit.modal_relayout(_frame)


## Dil değişti: kurdele yeniden sığdırılır, hedef / çip metinleri uygulanan dilde (açık merkezde de; durum, gün ve akış
## korunur — kayda yazılmaz). Bağlı etiketler (kurdele, ipucu, not, düğmeler) zaten yenilendi.
func _on_locale_changed(_locale: String) -> void:
	_fit_ribbon()
	_apply_state()
	UiKit.modal_relayout(_frame)
	if visible:
		UiKit.seat_modal_below_safe_top(_anchor, _frame, _safe_top_override)


## Uzun kurdele başlığı kurdelenin iç genişliğine (pencere − iki oturak payı − kurdele iç payları) sığana kadar küçülür.
func _fit_ribbon() -> void:
	var ribbon: PanelContainer = _frame.get_meta(&"ribbon")
	var box: StyleBox = ribbon.get_theme_stylebox("panel")
	var room: float = WIDTH - 2.0 * UiKit.MODAL_SEAT_RIBBON_MARGIN - box.content_margin_left - box.content_margin_right
	var font: Font = _ribbon_label.get_theme_font("font")
	var px: int = RIBBON_FONT_MAX
	var title: String = Localization.t(TITLE)
	while px > RIBBON_FONT_MIN and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room - 8.0:
		px -= 1
	_ribbon_label.add_theme_font_size_override("font_size", px)


# --- Kurulum ------------------------------------------------------------------------------------------------------

func _build_hero(hero: VBoxContainer) -> void:
	hero.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.custom_minimum_size = Vector2(0.0, STAGE_HEIGHT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(_stage)
	_build_medal()
	_stage.resized.connect(_layout_stage)
	_goal = UiType.v3_label("", UiType.V3_SCREEN_TITLE, false, HORIZONTAL_ALIGNMENT_CENTER, GOAL_SIZE)
	_goal.name = "Goal"
	_goal.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	hero.add_child(_goal)
	_chips = HBoxContainer.new()
	_chips.name = "Chips"
	_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	_chips.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(_chips)
	_moves_chip = _chip(UiTokens.SURFACE_HUB, UiTokens.TEXT_ON_DARK, 0, null, "MovesChip")  # i18n-ok düğüm adı
	_moves = _moves_chip.get_meta(&"label")
	_chips.add_child(_moves_chip)
	_reward_chip = _chip(UiTokens.GOLD, UiTokens.TEXT_ON_ACCENT, 2, UiIcons.DOUGH, "RewardChip")  # i18n-ok düğüm adı
	_reward = _reward_chip.get_meta(&"label")
	Localization.bind(_reward, REWARD_FORMAT, [DailyChallenge.REWARD_DOUGH])
	_chips.add_child(_reward_chip)
	_claimed_chip = _chip(UiTokens.MINT, UiTokens.TEXT_ON_ACCENT, 2, UiIcons.DOUGH, "ClaimedChip")  # i18n-ok düğüm adı
	_claimed = _claimed_chip.get_meta(&"label")
	Localization.bind(_claimed, CLAIMED_FORMAT, [DailyChallenge.REWARD_DOUGH])
	_chips.add_child(_claimed_chip)


## Portalın kimliği büyük: hale → yıldız halkası → pembe candy kuyu (hedef sanatı) → pırıltılar → tamam rozeti.
func _build_medal() -> void:
	_medal = Control.new()
	_medal.name = "Medal"
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_medal)
	var burst_size: float = WELL_SIZE * BURST_SCALE
	_medal.size = Vector2(burst_size, burst_size)
	var center := Vector2(burst_size, burst_size) * 0.5
	_glow = UiKit.patch("popup_glow", Color(UiTokens.PINK, 0.55))
	_glow.name = "Glow"
	_place(_glow, Rect2(center - Vector2.ONE * burst_size * 0.74, Vector2.ONE * burst_size * 1.48))
	_glow.pivot_offset = _glow.size * 0.5
	_medal.add_child(_glow)
	_burst = UiKit.art(BURST_ART, burst_size)
	_burst.name = "Burst"
	_burst.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(_burst, Rect2(Vector2.ZERO, Vector2(burst_size, burst_size)))
	_burst.pivot_offset = center
	_medal.add_child(_burst)
	_well = UiKit.candy_well(DUMPLING_VISUAL.TEXTURES[_target_tier - 1], UiTokens.PINK, WELL_SIZE,
		WELL_SIZE * ART_SCALE)
	_well.name = "Portrait"
	_place(_well, Rect2(center - Vector2(WELL_SIZE * 0.5, WELL_SIZE * 0.5), Vector2(WELL_SIZE, WELL_SIZE + 6.0)))
	_medal.add_child(_well)
	var spark_specs: Array = [[Vector2(-0.66, -0.34), 0.22], [Vector2(0.64, 0.30), 0.17], [Vector2(0.50, -0.62), 0.13]]
	for spec: Array in spark_specs:
		var box: float = float(spec[1]) * WELL_SIZE
		var at: Vector2 = center + (spec[0] as Vector2) * WELL_SIZE
		var spark := UiKit.art(STAR_ART, box)
		spark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_place(spark, Rect2(at - Vector2(box, box) * 0.5, Vector2(box, box)))
		spark.pivot_offset = Vector2(box, box) * 0.5
		_medal.add_child(spark)
		_sparkles.append(spark)
	_done_badge = _build_done_badge()
	var corner: Vector2 = center + Vector2(WELL_SIZE * 0.38, -WELL_SIZE * 0.38)
	_place(_done_badge, Rect2(corner - Vector2(DONE_BADGE, DONE_BADGE) * 0.5, Vector2(DONE_BADGE, DONE_BADGE)))
	_medal.add_child(_done_badge)


## Tamamlandı rozeti: beyaz halka + nane daire + beyaz tik ikonu (portalın rozetiyle aynı; glif değil — §12 font kapsamı).
func _build_done_badge() -> Control:
	var badge := Control.new()
	badge.name = "DoneBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := UiKit.patch("btn_circle_flat", Color.WHITE)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -4.0
	ring.offset_top = -4.0
	ring.offset_right = 4.0
	ring.offset_bottom = 4.0
	badge.add_child(ring)
	var disc := UiKit.patch("btn_circle_flat", UiTokens.MINT_DEEP)
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.add_child(disc)
	var check := UiKit.icon("check", 32, UiTokens.TEXT_ON_DARK)
	check.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	check.offset_left = -16.0
	check.offset_right = 16.0
	check.offset_top = -16.0
	check.offset_bottom = 16.0
	badge.add_child(check)
	return badge


## Bilgi / ödül cipi (Ana Sayfa karosunun V3 cip dili, merkez boyunda): yuvarlak hap, isteğe bağlı ikon, Baloo rozet yazısı.
func _chip(bg: Color, fg: Color, border: int, icon: Texture2D, chip_name: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = chip_name
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := UiKit.v3_chip(bg, border)
	box.set_corner_radius_all(22)
	box.content_margin_left = 16.0
	box.content_margin_right = 18.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 7.0
	chip.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	if icon != null:
		var art := UiKit.art(icon, CHIP_ICON)
		art.name = "Icon"
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(art)
	var label := UiType.v3_label("", UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER, CHIP_TEXT)
	label.name = "Text"
	label.add_theme_color_override("font_color", fg)
	row.add_child(label)
	chip.set_meta(&"label", label)
	return chip


func _build_body(body: VBoxContainer) -> void:
	body.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	# Açık: tek kısa kural satırı (↻ ikon + kelimeler) — eski iki satırlık ipucunun yerine.
	_hint_row = HBoxContainer.new()
	_hint_row.name = "HintRow"
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	_hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_hint_row)
	var again := UiKit.icon("refresh", 22, UiTokens.TEXT_SECONDARY)
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint_row.add_child(again)
	_hint = UiType.v3_label(Localization.t(HINT_TEXT), UiType.V3_BODY, false, HORIZONTAL_ALIGNMENT_CENTER, HINT_SIZE)
	Localization.bind(_hint, HINT_TEXT)
	_hint.name = "Hint"
	_hint.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_hint_row.add_child(_hint)
	# Tamamlandı: nane "✓ TAMAMLANDI" çipi + "Yarın yenilenir" (GAME_DESIGN §5.11 kilitli kopya).
	_done_row = HBoxContainer.new()
	_done_row.name = "DoneRow"
	_done_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_done_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_done_row)
	_done_chip = PanelContainer.new()
	_done_chip.name = "DoneChip"
	_done_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var done_box := UiKit.v3_chip(UiTokens.MINT, 2)
	done_box.set_corner_radius_all(22)
	done_box.content_margin_left = 16.0
	done_box.content_margin_right = 20.0
	done_box.content_margin_top = 5.0
	done_box.content_margin_bottom = 7.0
	_done_chip.add_theme_stylebox_override("panel", done_box)
	_done_row.add_child(_done_chip)
	var chip_row := HBoxContainer.new()
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	_done_chip.add_child(chip_row)
	var check := UiKit.icon("check", 26, UiTokens.TEXT_ON_ACCENT)
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip_row.add_child(check)
	var done_label := UiType.v3_label(Localization.t(DONE_TEXT), UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER,
		CHIP_TEXT)
	Localization.bind(done_label, DONE_TEXT)
	done_label.name = "DoneLabel"
	done_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT)
	chip_row.add_child(done_label)
	_tomorrow = UiType.v3_label(Localization.t(TOMORROW_TEXT), UiType.V3_BODY, false, HORIZONTAL_ALIGNMENT_CENTER,
		HINT_SIZE + 1)
	Localization.bind(_tomorrow, TOMORROW_TEXT)
	_tomorrow.name = "Tomorrow"
	_tomorrow.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	body.add_child(_tomorrow)
	# Yalıtım notu (owner kilidi — kaldırılmaz): her iki durumda da görünür; 320 dp'de de okunur gövde yazısı.
	_isolation = UiType.v3_label(Localization.t(ISOLATION_TEXT), UiType.V3_BODY, false, HORIZONTAL_ALIGNMENT_CENTER,
		NOTE_SIZE)
	Localization.bind(_isolation, ISOLATION_TEXT)
	_isolation.name = "Isolation"
	_isolation.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_isolation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_isolation)


func _build_footer(footer: VBoxContainer) -> void:
	_start = SquishyButton.new(Localization.t(START_TEXT), SquishyButton.Kind.PRIMARY, SquishyButton.SizeClass.HERO, "play")
	Localization.bind(_start, START_TEXT)
	_start.name = "Start"
	GestureGuard.on_pressed(_start, _on_start_pressed)
	footer.add_child(_start)
	_close_cta = SquishyButton.new(Localization.t(CLOSE_TEXT), SquishyButton.Kind.SECONDARY, SquishyButton.SizeClass.NORMAL)
	Localization.bind(_close_cta, CLOSE_TEXT)
	_close_cta.name = "Close"
	GestureGuard.on_pressed(_close_cta, close_sheet)
	footer.add_child(_close_cta)


# --- Durum --------------------------------------------------------------------------------------------------------

## `view`: `DailyChallenge.current_view()` (Main okur — merkez kayda / saate bakmaz).
func open_sheet(view: Dictionary) -> void:
	var was_open: bool = visible
	show_view(view)
	visible = true
	set_process(not _completed)
	UiKit.seat_modal_below_safe_top(_anchor, _frame, _safe_top_override)
	(_frame.get_meta(&"scroll") as ScrollContainer).scroll_vertical = 0
	if not was_open:
		UiMotion.modal_open(_frame, _dim)
		UiMotion.pop(_medal, MEDAL_POP)
		AudioManager.play(&"ui_modal_open")
		opened.emit()


## İçeriği verilen güne göre kurar (açıkken de — gün değişince / bugün tamamlanınca Main tazeler). Yalnız GERÇEK veri:
## hedef tier'ı, bırakış bütçesi ve tamamlanma `view`'dan; ödül `DailyChallenge.REWARD_DOUGH`.
func show_view(view: Dictionary) -> void:
	_view = view.duplicate()
	_completed = bool(view.get("completed", false))
	_target_tier = clampi(int(view.get("target_tier", 5)), 1, TierConfig.MAX_TIER)
	_apply_state()
	if visible:
		set_process(not _completed)
	UiKit.modal_relayout(_frame)


func _apply_state() -> void:
	var picture: TextureRect = _well.get_meta(&"art")
	picture.texture = DUMPLING_VISUAL.TEXTURES[_target_tier - 1]
	_goal.text = Localization.t(GOAL_FORMAT, [TierConfig.tier_name(_target_tier)]) if not _view.is_empty() else ""
	_moves.text = Localization.t(MOVES_FORMAT, [int(_view.get("drop_budget", 0))])
	_moves_chip.visible = not _view.is_empty()
	_reward_chip.visible = not _completed
	_claimed_chip.visible = _completed
	_hint_row.visible = not _completed
	_done_row.visible = _completed
	_tomorrow.visible = _completed
	_start.visible = not _completed
	_close_cta.visible = _completed
	# Tamamlanınca sakin: yıldız halkası durur, hale / pırıltılar söner (dikkat çağıracak bir şey kalmadı).
	_done_badge.visible = _completed
	_glow.visible = not _completed
	for spark in _sparkles:
		spark.visible = not _completed
	_burst.self_modulate = Color(1, 1, 1, 0.78) if _completed else Color.WHITE
	if _completed:
		_burst.rotation = 0.0


func close_sheet(with_sound: bool = true) -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	if with_sound:
		AudioManager.play(&"ui_modal_close")
	closed.emit()


func _on_start_pressed() -> void:
	if not visible or _completed:
		return
	start_requested.emit(String(_view.get("day_key", "")))


## Android geri (Main): açıksa kapanır → true.
func handle_back() -> bool:
	if not visible:
		return false
	close_sheet()
	return true


# --- Yerleşim / hareket -------------------------------------------------------------------------------------------

func _layout_stage() -> void:
	var burst_size: float = WELL_SIZE * BURST_SCALE
	_medal.position = Vector2((_stage.size.x - burst_size) * 0.5, (_stage.size.y - burst_size) * 0.5)


## Yıldız halkası yavaş döner, hale nefes alır, pırıltılar sönümlenir (yalnız açık + tamamlanmamışken işler).
func _process(delta: float) -> void:
	_time += delta
	if _completed or not visible:
		return
	_burst.rotation = TAU * fmod(_time, SPIN_PERIOD) / SPIN_PERIOD
	var breath: float = 0.5 + 0.5 * sin(TAU * _time / BREATH_PERIOD)
	_glow.self_modulate.a = 0.45 + 0.30 * breath
	_glow.scale = Vector2.ONE * (1.0 + 0.05 * breath)
	for i in _sparkles.size():
		var twinkle: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(TAU * _time / 1.7 + float(i) * 2.1))
		_sparkles[i].self_modulate.a = twinkle
		_sparkles[i].scale = Vector2.ONE * (0.75 + 0.3 * twinkle)


static func _place(node: Control, rect: Rect2) -> void:
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	node.custom_minimum_size = Vector2.ZERO
	node.position = rect.position
	node.size = rect.size


# --- Testler / çekim aracı ----------------------------------------------------------------------------------------

func layout_with_safe_top(safe_top: float) -> void:
	_safe_top_override = safe_top
	if visible:
		UiKit.seat_modal_below_safe_top(_anchor, _frame, _safe_top_override)


func frame() -> Control:
	return _frame


func dim() -> ColorRect:
	return _dim


func view() -> Dictionary:
	return _view.duplicate()


func shown_day() -> String:
	return String(_view.get("day_key", ""))


## Merkezin durumu: STATE_AVAILABLE (BAŞLA) ya da STATE_COMPLETED (bugün tamamlandı = ödül alındı).
func hub_state() -> StringName:
	return STATE_COMPLETED if _completed else STATE_AVAILABLE


func title_text() -> String:
	return _ribbon_label.text


func ribbon_label() -> Label:
	return _ribbon_label


## "Büyük Dumpling Yap".
func goal_text() -> String:
	return _goal.text


## "15 HAMLE".
func moves_text() -> String:
	return _moves.text if _moves_chip.visible else ""


## "+20 HAMUR" (açık); tamamlanınca boş.
func reward_text() -> String:
	return _reward.text if _reward_chip.visible else ""


## "+20 ALINDI" (bugün tamamlandı = ödül alındı); açıkken boş.
func claimed_text() -> String:
	return _claimed.text if _claimed_chip.visible else ""


func hint_text() -> String:
	return _hint.text if _hint_row.visible else ""


func isolation_text() -> String:
	return _isolation.text if _isolation.visible else ""


func is_done_shown() -> bool:
	return _done_row.visible


func tomorrow_text() -> String:
	return _tomorrow.text if _tomorrow.visible else ""


func start_button() -> Button:
	return _start


func close_cta() -> Button:
	return _close_cta


func close_button() -> Button:
	return _frame.get_meta(&"close_button")


## Hedef portresi (pembe candy kuyu; sanatı `get_meta(&"art")`).
func portrait() -> Control:
	return _well


## Sahne madalyonu (yıldız halkası + kuyu + pırıltılar + tamam rozeti).
func medal() -> Control:
	return _medal


func stage() -> Control:
	return _stage


func burst() -> TextureRect:
	return _burst


func done_badge() -> Control:
	return _done_badge


func chips_row() -> HBoxContainer:
	return _chips
