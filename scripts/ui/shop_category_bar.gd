class_name ShopCategoryBar
extends ScrollContainer
## Mağaza V3 (TASK/062 Phase 1A) — kompakt kategori gezinmesi: üst satırın altında SABİT duran candy cipler
## (ÜCRETSİZ · GÜÇLER · KOLEKSİYON). Cip yeni sahne / ikinci Mağaza açmaz: yalnız `category_selected(key)` yayar, ekran
## ilgili bölüme kaydırır; kaydırma sürerken seçili cipi ekran `set_selected` ile günceller (oyuncu doğal dikey kaydırmaya
## devam eder). Seçili dil küresel gezinme kabuğuyla AYNI aile: krem kaide + koyu mor yazı + sıcak altın kenar; seçili
## olmayan cip koyu hub yüzü + beyaz yazı. Her cip ≥ TOUCH_COMPACT (64) yükseklik, eylem `GestureGuard.on_pressed`
## (TASK/055: iptal edilen dokunuş seçmez). Ekonomi / kayıt YOK.
##
## Store V4 (release sprint): ücretli kategoriler (ÖZEL TEKLİF · HAMUR · REKLAMLARI KALDIR) mağaza açıkken eklenir. İki kip,
## `place(slot, view_width)` karar verir:
##   SIĞAR    görünür ciplerin en küçük genişlikleri slot'a sığıyor → Shop V3 ile BİREBİR: eşit genişlikte cipler, slot
##            dikdörtgeninde, kırpma yok, dokunuş cipte (STOP), çubuk IGNORE (onaylı Shop V3 görünümü aynen).
##   TAŞAR    sığmıyor → yatay kaydırılan şerit: çubuk ekran genişliğinde (kenar payları içeride, seçili hale kırpılmasın),
##            cipler içerik genişliğinde, parmakla yatay kaydırılır (cip PASS; kaydırma başlayınca basış bırakılır — M8.6-06.3
##            kuralı), seçili cip görünür alana kaydırılır. Okunurluk: yazı küçültülmez (21 px), kısaltılmaz.

signal category_selected(key: StringName)

const HEIGHT: float = 64.0
const ICON: float = 36.0
const TEXT_SIZE: int = 21
const GAP: int = 10
## Cip içi yatay pay (satır `Chip._place`: 10 + 10).
const CHIP_PAD: float = 20.0
## TAŞAR kipinde seçili hale (Chip glow: yanlarda 14, üstte 12, altta 14 px) kırpılmasın diye şerit payları.
const OVERFLOW_PAD_TOP: float = 14.0
const OVERFLOW_PAD_BOTTOM: float = 16.0

var _chips: Dictionary = {}
var _order: Array[StringName] = []
var _selected: StringName = &""
var _pad: MarginContainer
var _row: HBoxContainer
var _slot: Rect2 = Rect2()
var _view_width: float = 0.0
var _overflow: bool = false


func _init() -> void:
	name = "CategoryBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = false
	clip_contents = false
	custom_minimum_size = Vector2(0.0, HEIGHT)
	_pad = MarginContainer.new()
	_pad.name = "Pad"
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		_pad.add_theme_constant_override("margin_" + side, 0)
	add_child(_pad)
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", GAP)
	_row.custom_minimum_size = Vector2(0.0, HEIGHT)
	_pad.add_child(_row)


## Cipi ekler: `index` < 0 → sona, yoksa o sıraya (ücretli kategoriler sonradan araya girer). `art` owner sanatı (sandık /
## güç / Squishy); `icon_node` verilirse doku yerine o çizilen ikon kullanılır.
func add_category(key: StringName, title: String, art: Texture2D, icon_node: Control = null, index: int = -1) -> Button:
	var chip := Chip.new(title, art, icon_node)
	chip.name = "Chip_%s" % String(key)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GestureGuard.on_pressed(chip, func() -> void:
		set_selected(key)
		category_selected.emit(key))
	_row.add_child(chip)
	if index >= 0 and index < _order.size():
		_row.move_child(chip, index)
		_order.insert(index, key)
	else:
		_order.append(key)
	_chips[key] = chip
	chip.minimum_size_changed.connect(_refit_deferred)
	if _selected == &"":
		set_selected(key)
	_refit()
	return chip


func has_category(key: StringName) -> bool:
	return _chips.has(key)


func set_selected(key: StringName) -> void:
	if not _chips.has(key):
		return
	_selected = key
	for chip_key: StringName in _chips:
		(_chips[chip_key] as Chip).set_selected(chip_key == key)
	if _overflow:
		_reveal_selected.call_deferred()


func selected() -> StringName:
	return _selected


## Bölüm gizliyse (ör. onboarding öncesi ÜCRETSİZ, mağaza kapalıyken ücretli bölümler) cipi de gizli; seçili olan gizlenirse
## ilk görünen seçilir.
func set_category_visible(key: StringName, value: bool) -> void:
	if not _chips.has(key):
		return
	var was: bool = (_chips[key] as Control).visible
	(_chips[key] as Control).visible = value
	if not value and _selected == key:
		for other: StringName in _order:
			if (_chips[other] as Control).visible:
				set_selected(other)
				break
	if was != value:
		_refit()


func set_category_title(key: StringName, title: String) -> void:
	if _chips.has(key):
		(_chips[key] as Chip).set_title(title)


func chip(key: StringName) -> Button:
	return _chips.get(key)


func keys() -> Array[StringName]:
	return _order


## Görünür ciplerin sırası (testler).
func visible_keys() -> Array[StringName]:
	var out: Array[StringName] = []
	for key in _order:
		if (_chips[key] as Control).visible:
			out.append(key)
	return out


## TAŞAR kipi mi (yatay kaydırılan şerit).
func is_overflowing() -> bool:
	return _overflow


## Ekran yerleşimi: `slot` = SIĞAR kipindeki dikdörtgen (yan paylar içinde, HEIGHT yüksekliğinde), `view_width` = tuval
## genişliği (TAŞAR kipinde şerit ekran boyunca).
func place(slot: Rect2, view_width: float) -> void:
	_slot = slot
	_view_width = view_width
	_refit()


## Görünür ciplerin en küçük genişlik toplamı + aralar.
func needed_width() -> float:
	var total: float = 0.0
	var count: int = 0
	for key in _order:
		var chip_node: Control = _chips[key]
		if chip_node.visible:
			total += chip_node.get_combined_minimum_size().x
			count += 1
	return total + float(GAP) * float(maxi(count - 1, 0))


func _refit_deferred() -> void:
	_refit.call_deferred()


func _refit() -> void:
	if _slot.size.x <= 0.0:
		return
	_overflow = needed_width() > _slot.size.x + 0.5
	var chip_filter: int = Control.MOUSE_FILTER_PASS if _overflow else Control.MOUSE_FILTER_STOP
	for key in _order:
		(_chips[key] as Control).mouse_filter = chip_filter
	# Paylar ÖNCE (çubuğun en küçük boyu payı içerir), sonra dikdörtgen — yoksa eski pay boyu sıkıştırır.
	if not _overflow:
		_set_pad(0.0, 0.0, 0.0, 0.0)
		clip_contents = false
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll_horizontal = 0
		update_minimum_size()
		position = _slot.position
		size = _slot.size
		return
	var width: float = maxf(_view_width, _slot.end.x)
	_set_pad(_slot.position.x, OVERFLOW_PAD_TOP, maxf(width - _slot.end.x, 0.0), OVERFLOW_PAD_BOTTOM)
	clip_contents = true
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	mouse_filter = Control.MOUSE_FILTER_STOP
	update_minimum_size()
	position = Vector2(0.0, _slot.position.y - OVERFLOW_PAD_TOP)
	size = Vector2(width, HEIGHT + OVERFLOW_PAD_TOP + OVERFLOW_PAD_BOTTOM)
	_reveal_selected.call_deferred()


func _set_pad(left: float, top: float, right: float, bottom: float) -> void:
	_pad.add_theme_constant_override("margin_left", int(left))
	_pad.add_theme_constant_override("margin_top", int(top))
	_pad.add_theme_constant_override("margin_right", int(right))
	_pad.add_theme_constant_override("margin_bottom", int(bottom))


## TAŞAR kipinde seçili cip (yan payıyla) görünür alana alınır.
func _reveal_selected() -> void:
	if not _overflow or not _chips.has(_selected) or not is_inside_tree():
		return
	var chip_node: Control = _chips[_selected]
	# İçerik koordinatı (kaydırmadan bağımsız): satır, Pad'in sol payı kadar içeride.
	var at: float = _row.position.x + chip_node.position.x
	var left: float = at - _slot.position.x
	var right: float = at + chip_node.size.x + (_view_width - _slot.end.x)
	if left < float(scroll_horizontal):
		scroll_horizontal = int(maxf(left, 0.0))
	elif right > float(scroll_horizontal) + size.x:
		scroll_horizontal = int(right - size.x)


## Tek kategori cipi: candy yüz (dudak + gloss + halka), ikon + tek kelime. Basınca yüz dudağa iner.
class Chip extends Button:
	var _selected_state: bool = false
	var _lip: float = UiTokens.LIP_CARD
	var _row: HBoxContainer
	var _icon: Control
	var _label: Label
	var _glow: NinePatchRect

	func _init(title: String, art: Texture2D, icon_node: Control = null) -> void:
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
		if icon_node != null:
			_icon = icon_node
		else:
			var tex_rect := TextureRect.new()
			tex_rect.texture = art
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_icon = tex_rect
		_icon.name = "Icon"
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
		# Store V4: en küçük genişlik = içerik (ikon + kelime + iç pay) — SIĞAR kipinde eşit pay bundan büyük kalır (Shop V3
		# görünümü aynen), TAŞAR kipinde cip içeriği kadar.
		_row.minimum_size_changed.connect(_sync_min)
		UiMotion.attach_press(self)
		_apply()
		_sync_min()

	func set_selected(value: bool) -> void:
		_selected_state = value
		_apply()

	func is_selected() -> bool:
		return _selected_state

	func title_text() -> String:
		return _label.text

	func set_title(value: String) -> void:
		_label.text = value

	func _sync_min() -> void:
		custom_minimum_size = Vector2(ceilf(_row.get_combined_minimum_size().x + ShopCategoryBar.CHIP_PAD),
			ShopCategoryBar.HEIGHT)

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
		# TAŞAR kipinde (PASS) yatay kaydırma başladı: BaseButton basışı iptal eder, button_up yaymaz → yüz geri.
		elif what == NOTIFICATION_SCROLL_BEGIN:
			_set_lip(UiTokens.LIP_CARD)
