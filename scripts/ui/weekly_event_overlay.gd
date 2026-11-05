class_name WeeklyEventOverlay
extends CanvasLayer
## Haftalık Etkinlik penceresi (İZOLE PROTOTİP — Main'e bağlı değil; yalnız `weekly_event_shots` açar). GÖREVLER ile aynı
## modal iskelet. Metin az (K10): ikon + tek kelime + sayı. YALNIZ GÖSTERİR: kayda yazmaz, ödül vermez.

signal closed

const TITLE: String = "WEV_TITLE"
const POINTS_UNIT: String = "WEV_POINTS"
const DAYS_LEFT: String = "WEV_DAYS_LEFT"
const LAST_DAY: String = "WEV_LAST_DAY"
const NOTE: String = "WEV_NOTE"
const WIDTH: float = 600.0
const TROPHY_ICON: String = "trophy"
const BADGE_SIZE: float = 96.0
const TINTS: Dictionary = {
	WeeklyEvent.BRONZE: Color("d98a4e"),
	WeeklyEvent.SILVER: Color("aab7d4"),
	WeeklyEvent.GOLD: Color("ffc93c"),
}
const LOCKED_TINT: Color = Color("e6e0f4")
const LOCKED_RING: Color = Color("cfc6e6")
const LOCKED_ICON: Color = Color("a79bcb")

var _frame: Control
var _points: Label
var _time: Label
var _bar: ProgressBar
var _badges: HBoxContainer
var _sources: VBoxContainer
var _center: Control
var _dim: ColorRect
var _anchor: CenterContainer
var _view: Dictionary = {}


func _ready() -> void:
	visible = false
	layer = 20
	_center = Control.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	_dim = ColorRect.new()
	_dim.color = Color(0.08, 0.05, 0.2, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.add_child(_dim)
	_anchor = CenterContainer.new()
	_anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.add_child(_anchor)
	_frame = UiKit.modal_shell(Localization.t(TITLE), WIDTH, &"ribbon", false, true)
	_frame.name = "WeeklyEventShell"
	_anchor.add_child(_frame)
	_build_hero(_frame.get_meta(&"hero"))
	var body: VBoxContainer = _frame.get_meta(&"body")
	body.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	_sources = VBoxContainer.new()
	_sources.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	body.add_child(_sources)
	var note := UiKit.label(Localization.t(NOTE), &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	note.name = "Note"
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	GestureGuard.on_pressed(_frame.get_meta(&"close_button") as Button, close_event)
	UiKit.attach_dim_close(_dim, close_event)
	UiKit.modal_relayout(_frame)


func _build_hero(hero: VBoxContainer) -> void:
	hero.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(row)
	_points = UiKit.label("0", &"LabelTitle")
	_points.name = "Points"
	_points.add_theme_font_size_override("font_size", 40)
	row.add_child(_points)
	var unit := UiKit.label(Localization.t(POINTS_UNIT), &"LabelBadge")
	unit.add_theme_font_size_override("font_size", 17)
	unit.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(unit)
	var calendar := UiKit.icon("calendar", 22, UiTokens.PINK_DEEP)
	calendar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(calendar)
	_time = UiKit.label("", &"LabelBadge")
	_time.name = "TimeLeft"
	_time.add_theme_font_size_override("font_size", 17)
	_time.add_theme_color_override("font_color", UiTokens.PINK_DEEP)
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_time)
	_bar = UiKit.progress_bar(0.0, &"ProgressBarGold", 18.0)
	_bar.name = "Rail"
	hero.add_child(_bar)
	_badges = HBoxContainer.new()
	_badges.name = "Badges"
	_badges.alignment = BoxContainer.ALIGNMENT_CENTER
	_badges.add_theme_constant_override("separation", 34)
	_badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(_badges)


## `WeeklyEvent.view` görünümünü çizer.
func present(view_data: Dictionary) -> void:
	_view = view_data.duplicate(true)
	_points.text = "%d / %d" % [mini(int(_view["points"]), int(_view["goal"])), int(_view["goal"])]
	var days: int = int(_view["days_left"])
	_time.text = Localization.t(LAST_DAY) if days <= 1 else Localization.t(DAYS_LEFT, [days])
	_bar.value = clampf(float(_view["points"]) / maxf(float(_view["goal"]), 1.0), 0.0, 1.0) * _bar.max_value
	for child in _badges.get_children():
		_badges.remove_child(child)
		child.queue_free()
	for milestone: Dictionary in _view["milestones"]:
		_badges.add_child(_badge(milestone))
	for child in _sources.get_children():
		_sources.remove_child(child)
		child.queue_free()
	for source: Dictionary in _view["sources"]:
		_sources.add_child(_source_row(source))


func open_event(view_data: Dictionary) -> void:
	present(view_data)
	visible = true
	UiKit.seat_modal_below_safe_top(_anchor, _frame, -1.0)
	UiMotion.modal_open(_frame, _dim)


func close_event() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func view() -> Dictionary:
	return _view


func _badge(milestone: Dictionary) -> Control:
	var earned: bool = bool(milestone["earned"])
	var tint: Color = TINTS[milestone["id"]] if earned else LOCKED_TINT
	var box := VBoxContainer.new()
	box.name = "Badge_%s" % String(milestone["id"])
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(holder)
	# Düz daire: kazanılan rozet tam renk + beyaz halka, kilitli soluk lavanta (yıldız patlaması sanatı tonlanınca okunmuyordu).
	var disc := Panel.new()
	disc.set_anchors_preset(Control.PRESET_FULL_RECT)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(int(BADGE_SIZE * 0.5))
	style.set_border_width_all(6)
	style.border_color = Color.WHITE if earned else LOCKED_RING
	style.shadow_color = Color(0.16, 0.1, 0.36, 0.28 if earned else 0.0)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0.0, 3.0)
	disc.add_theme_stylebox_override("panel", style)
	holder.add_child(disc)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(center)
	center.add_child(UiKit.icon(TROPHY_ICON if earned else "lock", 48 if earned else 38, Color.WHITE if earned else LOCKED_ICON))
	var name_label := UiKit.label(Localization.t(String(milestone["name"])), &"LabelBadge", HORIZONTAL_ALIGNMENT_CENTER)
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY if earned else UiTokens.TEXT_SECONDARY)
	box.add_child(name_label)
	var points_label := UiKit.label(str(int(milestone["points"])), &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	points_label.add_theme_font_size_override("font_size", 15)
	points_label.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	box.add_child(points_label)
	return box


func _source_row(source: Dictionary) -> Control:
	var panel: PanelContainer = UiKit.panel(&"PanelCard")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon := UiKit.icon(String(source["icon"]), 30, UiTokens.PINK_DEEP)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	var title := UiKit.label(Localization.t(String(source["title"])), &"LabelBadge")
	title.add_theme_font_size_override("font_size", 18)
	column.add_child(title)
	var ratio: float = float(source["value"]) / maxf(float(source["cap"]), 1.0)
	column.add_child(UiKit.progress_bar(ratio, &"ProgressBarMint", 12.0))
	var count := UiKit.label("%d / %d" % [int(source["value"]), int(source["cap"])], &"LabelBadge", HORIZONTAL_ALIGNMENT_RIGHT)
	count.custom_minimum_size = Vector2(84.0, 0.0)
	count.add_theme_font_size_override("font_size", 17)
	row.add_child(count)
	var each := UiKit.label("+%d" % int(source["each"]), &"LabelTitle", HORIZONTAL_ALIGNMENT_RIGHT)
	each.custom_minimum_size = Vector2(56.0, 0.0)
	each.add_theme_font_size_override("font_size", 20)
	each.add_theme_color_override("font_color", UiTokens.GOLD_DEEP)
	row.add_child(each)
	return panel
