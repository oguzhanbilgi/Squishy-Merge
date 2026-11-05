class_name ShareCard
extends Control
## Günlük meydan okumanın paylaşılan görseli (1080×1350, ekran dışı). Skor kahraman; tarih, oyun adı (logo), davet.
## Görselde kişisel bilgi YOK — yalnız `DailyShare.view_for` alanları.

const DUMPLING_VISUAL: Script = preload("res://scripts/game/dumpling_visual.gd")
const LOGO_ART: Texture2D = preload("res://assets/visual/ui/logo_lockup.png")
const HERO_ART: Texture2D = preload("res://assets/visual/ui/hero_mascot.png")
const BURST_ART: Texture2D = preload("res://assets/visual/ui/badge_starburst.png")
const SKY_TOP: Color = Color("5b3fb8")
const SKY_BOTTOM: Color = Color("1c1240")
const INK: Color = Color("2a1f5c")
const INK_SOFT: Color = Color("6a5fa0")
const PANEL_FILL: Color = Color("fff8ec")
const PANEL_WIN: Color = Color("ffd166")
const PANEL_FAIL: Color = Color("b9a8e8")
const TITLE_KEY: String = "CHAL_HUB_TITLE"
const WON_KEY: String = "RES_CHALLENGE_DONE"
const FAILED_KEY: String = "RES_FAILED"
const SCORE_KEY: String = "RES_CHIP_SCORE"
const MOVES_KEY: String = "RES_CHIP_MOVES"
const GOAL_KEY: String = "RES_CHIP_GOAL"
## Metin kutuları: genişlik aşılırsa yazı küçülür, satır taşmaz.
const WIDE: float = 960.0
const PANEL_INNER: float = 840.0

var _view: Dictionary = {}
var labels: Dictionary = {}


func present(view: Dictionary) -> void:
	_view = view.duplicate()
	var card_size := Vector2(DailyShare.CARD_SIZE)
	size = card_size
	custom_minimum_size = card_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func view() -> Dictionary:
	return _view


func _build() -> void:
	var card_size := Vector2(DailyShare.CARD_SIZE)
	_add_sky(card_size)
	var won: bool = bool(_view.get("won", false))
	var target: int = clampi(int(_view.get("target_tier", 1)), 1, TierConfig.MAX_TIER)
	# Oyun adı.
	_add_art(LOGO_ART, Rect2(170.0, 48.0, 740.0, 112.0))
	# Başlık + tarih.
	_add_text(&"title", Localization.t(TITLE_KEY), Rect2(60.0, 172.0, WIDE, 64.0), 50, Color.WHITE)
	_add_text(&"date", String(_view.get("date_text", "")), Rect2(60.0, 236.0, WIDE, 52.0), 38, PANEL_WIN)
	# Sahne: maskot + günün hedefi.
	# Kazanınca tam renk hale (yarı saydam hali koyu zeminde çamurlaşıyordu, A36); kaybedince hale yok.
	if won:
		_add_art(BURST_ART, Rect2(170.0, 294.0, 740.0, 448.0))
	_add_art(HERO_ART, Rect2(270.0, 296.0, 440.0, 428.0))
	_add_art(DUMPLING_VISUAL.TEXTURES[target - 1], Rect2(690.0, 520.0, 200.0, 200.0))
	# Skor paneli.
	var panel := Panel.new()
	panel.position = Vector2(80.0, 748.0)
	panel.size = Vector2(920.0, 392.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_FILL
	style.set_corner_radius_all(56)
	style.set_border_width_all(10)
	style.border_color = PANEL_WIN if won else PANEL_FAIL
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_add_text(&"status", Localization.t(WON_KEY if won else FAILED_KEY), Rect2(120.0, 770.0, PANEL_INNER, 60.0), 44, INK)
	_add_text(&"score_caption", Localization.t(SCORE_KEY), Rect2(120.0, 832.0, PANEL_INNER, 44.0), 32, INK_SOFT)
	_add_text(&"score", String(_view.get("score_text", "0")), Rect2(120.0, 866.0, PANEL_INNER, 150.0), 132, INK)
	var moves: String = "%s  %d / %d" % [Localization.t(MOVES_KEY), int(_view.get("drops_used", 0)), int(_view.get("drop_budget", 0))]
	var goal: String = "%s  %s" % [Localization.t(GOAL_KEY), TierConfig.tier_name(target)]
	_add_text(&"moves", moves, Rect2(120.0, 1022.0, PANEL_INNER, 46.0), 34, INK_SOFT)
	_add_text(&"goal", goal, Rect2(120.0, 1068.0, PANEL_INNER, 46.0), 34, INK_SOFT)
	# Davet.
	var invite := _add_text(&"invite", Localization.t(DailyShare.INVITE), Rect2(60.0, 1160.0, WIDE, 150.0), 50, Color.WHITE)
	invite.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _add_sky(card_size: Vector2) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, SKY_TOP)
	gradient.set_color(1, SKY_BOTTOM)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 16
	texture.height = 256
	var sky := TextureRect.new()
	sky.texture = texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = card_size
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)


func _add_art(texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node


func _add_text(id: StringName, text: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label: Label = UiKit.label(text, &"LabelTitle", HORIZONTAL_ALIGNMENT_CENTER)
	label.name = String(id)
	label.position = rect.position
	label.size = rect.size
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", _fitted_size(text, rect.size.x, font_size, id == &"invite"))
	add_child(label)
	labels[id] = label
	return label


## Tek satırlık metin kutuya sığana dek küçülür. Davet iki satıra sarılır: sınır iki satırın genişliği.
func _fitted_size(text: String, width: float, wanted: int, wraps: bool) -> int:
	var font: Font = UiKit.theme().get_font("font", &"LabelTitle")
	var room: float = width * (1.7 if wraps else 1.0)
	var font_size: int = wanted
	while font_size > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 2
	return font_size
