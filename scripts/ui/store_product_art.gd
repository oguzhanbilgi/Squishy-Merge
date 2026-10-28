class_name StoreProductArt
extends Control
## Store V4 — the "contents" picture of a real-money product, built ONLY from owner art already in the game (power-up
## art, Dough icon) plus simple drawn shapes (no new assets). Used by the product cards and the purchase window.
##
##   power packs   2×2 power-up art, each with a "×N" count chip (N = IapCatalog `powers`, each of the 4 power-ups)
##   dough packs   big Dough art + amount chip ("1.200")
##   remove ads    drawn "no ads" mark: candy disc + film picto + coral ring and slash
##   starter pack  4 power-ups ×3 + Dough 500 in one row (value pack: ×6 + 1.200 — owner 2026-10-28)
##   no-ads bundle "no ads" mark + Dough tile with the amount (owner 2026-10-28)
##   dough jar     drawn candy jar whose Dough fill follows `set_fill` (owner 2026-10-28; no countdown / overflow cue)
## Counts come from `IapCatalog` (single source) — never typed here.

const DOUGH_ART: Texture2D = preload("res://assets/visual/ui/icon_dough.png")

var _product_id: String = ""
var _box: float = 120.0
var _no_ads: bool = false
## The no-ads mark's box when the art also shows Dough (bundle); empty = whole art.
var _mark_rect: Rect2 = Rect2()
var _jar: bool = false
var _fill: float = 0.0


static func create(product_id: String, box: float) -> StoreProductArt:
	var art := StoreProductArt.new()
	art.setup(product_id, box)
	return art


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(product_id: String, box: float) -> void:
	_product_id = product_id
	_box = box
	name = "Art"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var product: Dictionary = IapCatalog.find(product_id)
	_no_ads = not product.is_empty() and not String(product["entitlement"]).is_empty()
	_mark_rect = Rect2()
	_jar = product_id == IapCatalog.DOUGH_JAR
	if _jar:
		custom_minimum_size = Vector2(box, box)
		var lid_art := UiKit.art(DOUGH_ART, box * 0.34)
		lid_art.name = "JarDough"
		lid_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		lid_art.position = Vector2(box * 0.33, box * 0.40)
		lid_art.size = Vector2(box * 0.34, box * 0.34)
		add_child(lid_art)
		queue_redraw()
		return
	if _no_ads and int(product["dough"]) > 0:
		# Owner 2026-10-28 bundle: mark (left) + Dough tile (right).
		custom_minimum_size = Vector2(box * 1.8, box)
		_mark_rect = Rect2(Vector2.ZERO, Vector2(box, box))
		var tile: Control = _tile(DOUGH_ART, box * 0.78, StoreText.amount(int(product["dough"])))
		tile.position = Vector2(box * 1.0, box * 0.11)
		add_child(tile)
		queue_redraw()
		return
	if product.is_empty() or _no_ads:
		custom_minimum_size = Vector2(box, box)
		queue_redraw()
		return
	var powers: int = int(product["powers"])
	var dough: int = int(product["dough"])
	if powers > 0 and dough > 0:
		_build_row(powers, dough)
	elif powers > 0:
		_build_power_grid(powers)
	else:
		_build_dough(dough)
	queue_redraw()


func product_id() -> String:
	return _product_id


## Dough Jar fill (0..1) — drawn level only.
func set_fill(ratio: float) -> void:
	_fill = clampf(ratio, 0.0, 1.0)
	queue_redraw()


func fill() -> float:
	return _fill


## Count chips as shown ("×3", "500") — tests.
func count_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for label in find_children("Count", "Label", true, false):
		out.append((label as Label).text)
	return out


func _build_power_grid(count: int) -> void:
	custom_minimum_size = Vector2(_box, _box)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(grid)
	var cell: float = floorf((_box - 2.0) * 0.5)
	for type in PowerUp.all():
		grid.add_child(_tile(PowerUp.icon(type), cell, "×%d" % count))


func _build_dough(amount: int) -> void:
	custom_minimum_size = Vector2(_box, _box)
	var tile: Control = _tile(DOUGH_ART, _box, StoreText.amount(amount))
	tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tile)


func _build_row(powers: int, dough: int) -> void:
	var row := HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(row)
	var cell: float = _box * 0.62
	for type in PowerUp.all():
		row.add_child(_tile(PowerUp.icon(type), cell, "×%d" % powers))
	row.add_child(_tile(DOUGH_ART, cell, StoreText.amount(dough)))
	custom_minimum_size = Vector2(cell * 5.0 + 16.0, cell)


## One picture + count chip at its bottom edge.
func _tile(tex: Texture2D, cell: float, count_text: String) -> Control:
	var tile := Control.new()
	tile.name = "Tile"
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.custom_minimum_size = Vector2(cell, cell)
	var picture := UiKit.art(tex, cell * 0.80)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picture.position = Vector2(cell * 0.10, cell * 0.02)
	picture.size = Vector2(cell * 0.80, cell * 0.80)
	tile.add_child(picture)
	var chip := PanelContainer.new()
	chip.name = "Chip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", UiKit.v3_chip(UiTokens.NAVY_PURPLE, 2))
	var label := UiType.v3_label(count_text, UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_CENTER,
		clampi(int(cell * 0.30), 16, 22))
	label.name = "Count"
	label.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	chip.add_child(label)
	tile.add_child(chip)
	var seat := func() -> void:
		chip.size = chip.get_combined_minimum_size()
		chip.position = Vector2((cell - chip.size.x) * 0.5, cell - chip.size.y * 0.80)
	chip.minimum_size_changed.connect(seat)
	seat.call()
	return tile


func _draw() -> void:
	if _jar:
		_draw_jar()
		return
	if not _no_ads:
		return
	var area: Rect2 = _mark_rect if _mark_rect.has_area() else Rect2(Vector2.ZERO, size)
	var c: Vector2 = area.position + area.size * 0.5
	var d: float = minf(area.size.x, area.size.y) * 0.86
	UiKit.draw_candy_circle(self, c, d, UiTokens.PINK, UiTokens.PINK.darkened(0.35), 4.0, 4.0,
		UiTokens.DEPTH_RESTING, Color.WHITE, 4.0, 0.24)
	var film: Texture2D = UiKit.icon_texture("movie")
	if film != null:
		var s: float = d * 0.52
		draw_texture_rect(film, Rect2(c - Vector2(s, s) * 0.5 - Vector2(0.0, 2.0), Vector2(s, s)), false)
	var r: float = d * 0.40
	draw_arc(c - Vector2(0.0, 2.0), r, 0.0, TAU, 48, UiTokens.ATTENTION, maxf(d * 0.07, 4.0), true)
	var k: Vector2 = Vector2(r, -r) * 0.7071
	draw_line(c - Vector2(0.0, 2.0) - k, c - Vector2(0.0, 2.0) + k, UiTokens.ATTENTION, maxf(d * 0.07, 4.0), true)


## Candy jar: lid + glass body; the Dough level rises with `_fill` (gold), glass highlight on top.
func _draw_jar() -> void:
	var w: float = size.x
	var h: float = size.y
	var body := Rect2(Vector2(w * 0.16, h * 0.20), Vector2(w * 0.68, h * 0.76))
	var lid := Rect2(Vector2(w * 0.26, h * 0.06), Vector2(w * 0.48, h * 0.16))
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(UiTokens.LAVENDER_LIGHT, 0.55)
	glass.set_corner_radius_all(int(w * 0.16))
	glass.border_color = Color.WHITE
	glass.set_border_width_all(4)
	draw_style_box(glass, body)
	if _fill > 0.0:
		var inner: Rect2 = body.grow(-6.0)
		var level: float = inner.size.y * _fill
		var dough := StyleBoxFlat.new()
		dough.bg_color = UiTokens.GOLD
		dough.set_corner_radius_all(int(w * 0.12))
		draw_style_box(dough, Rect2(Vector2(inner.position.x, inner.end.y - level), Vector2(inner.size.x, level)))
	var cap := StyleBoxFlat.new()
	cap.bg_color = UiTokens.PINK
	cap.set_corner_radius_all(int(w * 0.06))
	cap.border_color = UiTokens.PINK.darkened(0.3)
	cap.set_border_width_all(3)
	draw_style_box(cap, lid)
	draw_rect(Rect2(body.position + Vector2(w * 0.08, h * 0.08), Vector2(w * 0.06, h * 0.40)), Color(1, 1, 1, 0.45))

