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
## Counts come from `IapCatalog` (single source) — never typed here.

const DOUGH_ART: Texture2D = preload("res://assets/visual/ui/icon_dough.png")

var _product_id: String = ""
var _box: float = 120.0
var _no_ads: bool = false
## The no-ads mark's box when the art also shows Dough (bundle); empty = whole art.
var _mark_rect: Rect2 = Rect2()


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
