class_name ShopCategoryBar
extends HBoxContainer
## Mağaza V3 (TASK/062 Phase 1A) — kompakt kategori gezinmesi: üst satırın altında SABİT duran üç candy cip
## (ÜCRETSİZ · GÜÇLER · KOLEKSİYON). Cip yeni sahne / ikinci Mağaza açmaz: yalnız `category_selected(key)` yayar, ekran
## ilgili bölüme kaydırır; kaydırma sürerken seçili cipi ekran `set_selected` ile günceller (oyuncu doğal dikey kaydırmaya
## devam eder). Seçili dil küresel gezinme kabuğuyla AYNI aile: krem kaide + koyu mor yazı + sıcak altın kenar; seçili
## olmayan cip koyu hub yüzü + beyaz yazı. Her cip ≥ TOUCH_COMPACT (64) yükseklik, eylem `GestureGuard.on_pressed`
## (TASK/055: iptal edilen dokunuş seçmez). Ekonomi / kayıt YOK.

signal category_selected(key: StringName)

const HEIGHT: float = 64.0
const ICON: float = 36.0
const TEXT_SIZE: int = 21
const GAP: int = 10

var _chips: Dictionary = {}
var _order: Array[StringName] = []
var _selected: StringName = &""


func _init() -> void:
	name = "CategoryBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", GAP)
	custom_minimum_size = Vector2(0.0, HEIGHT)


## Cipi ekler (soldan sağa). `art` owner sanatı (sandık / güç / Squishy).
func add_category(key: StringName, title: String, art: Texture2D) -> Button:
	var chip := Chip.new(title, art)
	chip.name = "Chip_%s" % String(key)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GestureGuard.on_pressed(chip, func() -> void:
		set_selected(key)
		category_selected.emit(key))
	add_child(chip)
	_chips[key] = chip
	_order.append(key)
	if _selected == &"":
		set_selected(key)
	return chip


func set_selected(key: StringName) -> void:
	if not _chips.has(key):
		return
	_selected = key
	for chip_key: StringName in _chips:
		(_chips[chip_key] as Chip).set_selected(chip_key == key)


func selected() -> StringName:
	return _selected


## Bölüm gizliyse (ör. onboarding öncesi ÜCRETSİZ) cipi de gizli; seçili olan gizlenirse ilk görünen seçilir.
func set_category_visible(key: StringName, value: bool) -> void:
	if not _chips.has(key):
		return
	(_chips[key] as Control).visible = value
	if not value and _selected == key:
		for other: StringName in _order:
			if (_chips[other] as Control).visible:
				set_selected(other)
				return


func chip(key: StringName) -> Button:
	return _chips.get(key)


func keys() -> Array[StringName]:
	return _order


## Tek kategori cipi: candy yüz (dudak + gloss + halka), ikon + tek kelime. Basınca yüz dudağa iner.
class Chip extends Button:
	var _selected_state: bool = false
	var _lip: float = UiTokens.LIP_CARD
	var _row: HBoxContainer
	var _icon: TextureRect
	var _label: Label
	var _glow: NinePatchRect

	func _init(title: String, art: Texture2D) -> void:
		focus_mode = Control.FOCUS_NONE
		text = ""
		for style_name in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
		custom_minimum_size = Vector2(0.0, ShopCategoryBar.HEIGHT)
		# Seçili cipin arkasında sıcak altın hale (kabuğun seçili ailesiyle aynı ışıma).
		_glow = UiKit.patch("popup_glow", UiTokens.NAV_SELECTED_GLOW)
		_glow.name = "Glow"
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.show_behind_parent = true
		_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		_glow.offset_left = -14.0
		_glow.offset_right = 14.0
		_glow.offset_top = -12.0
		_glow.offset_bottom = 14.0
		_glow.visible = false
		add_child(_glow)
		_row = HBoxContainer.new()
		_row.name = "Row"
		_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
		_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_row)
		_icon = TextureRect.new()
		_icon.name = "Icon"
		_icon.texture = art
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_icon.custom_minimum_size = Vector2(ShopCategoryBar.ICON, ShopCategoryBar.ICON)
		_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(_icon)
		_label = UiType.v3_label(title, UiType.V3_BUTTON, true, HORIZONTAL_ALIGNMENT_CENTER, ShopCategoryBar.TEXT_SIZE)
		_label.name = "Title"
		_row.add_child(_label)
		button_down.connect(func() -> void: _set_lip(UiTokens.LIP_PRESSED))
		button_up.connect(func() -> void: _set_lip(UiTokens.LIP_CARD))
		mouse_exited.connect(func() -> void:
			if not button_pressed:
				_set_lip(UiTokens.LIP_CARD))
		resized.connect(_place)
		UiMotion.attach_press(self)
		_apply()

	func set_selected(value: bool) -> void:
		_selected_state = value
		_apply()

	func is_selected() -> bool:
		return _selected_state

	func title_text() -> String:
		return _label.text

	func _apply() -> void:
		_glow.visible = _selected_state
		UiType.v3(_label, UiType.V3_BUTTON, not _selected_state, ShopCategoryBar.TEXT_SIZE)
		_label.add_theme_color_override("font_color", UiTokens.NAV_ICON_SELECTED if _selected_state
			else UiTokens.TEXT_ON_DARK)
		_place()
		queue_redraw()

	func _set_lip(value: float) -> void:
		_lip = value
		_place()
		queue_redraw()

	func _place() -> void:
		if _row == null:
			return
		var face_y: float = UiTokens.LIP_CARD - _lip
		_row.position = Vector2(10.0, face_y)
		_row.size = Vector2(maxf(size.x - 20.0, 0.0), maxf(size.y - UiTokens.LIP_CARD, 1.0))

	func _draw() -> void:
		var face: Color = UiTokens.NAV_SELECTED if _selected_state else UiTokens.SURFACE_HUB
		var deep: Color = UiTokens.NAV_SELECTED_DEEP if _selected_state else UiTokens.SURFACE_HUB_DEEP
		var rim: Color = UiTokens.BORDER_COLOR_SELECTED if _selected_state else Color(UiTokens.LAVENDER_LIGHT, 0.75)
		var rim_w: float = float(UiTokens.BORDER_SELECTED) if _selected_state else float(UiTokens.BORDER_STANDARD)
		UiKit.draw_candy(self, Rect2(Vector2.ZERO, size), face, deep, UiTokens.RADIUS_CONTROL, _lip, UiTokens.LIP_CARD,
			UiTokens.DEPTH_RESTING, rim, rim_w, UiTokens.GLOSS_ALPHA * 0.6)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_set_lip(UiTokens.LIP_CARD)
