class_name SectionMarker
extends RefCounted
## TASK/064 — hub ekranlarında hafif bölüm işaretleri (Mağaza V3 Phase 1A.1 dilinin Koleksiyon / Profil'deki karşılığı,
## UI_VISUAL_SYSTEM §33.9): büyük M8.6 oval plaka (`UiKit.section_header`) yerine
##
##   `make(title)`      ince çizgi · küçük açık lavanta başlık (Baloo 20) [· aksesuar] · ince çizgi — 34 px
##   `rarity(rarity)`   rarity renginde hap ("YAYGIN") + gerçek sahiplik ("3/8", çağırandan) + ince çizgi — 40 px
##
## Ölçü ve renkler Mağaza V3 ile AYNI: `make` sprint wave 2'den beri Mağaza bölüm işaretlerinin de kurucusu
## (`ShopScreen._section_marker`); `rarity` = `ShopScreen._make_rarity_header` ölçüsü (Mağaza kendi kurucusunu tutar — onun
## rarity başlığı "section_marker" metasını TAŞIMAZ, `section_headers()` yalnız ana bölümleri sayar). Meta:
## "section_marker", "title_label", "accessory" / "count_label". Dokunma almaz (IGNORE) — kaydırma işaretin üstünden de başlar.

const HEIGHT: float = 34.0
const TEXT_SIZE: int = 20
const LINE_ALPHA: float = 0.30
const RARITY_HEIGHT: float = 40.0
const RARITY_TEXT_SIZE: int = 18
const RARITY_LINE_ALPHA: float = 0.32


static func make(title: String, accessory: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	row.custom_minimum_size = Vector2(0.0, HEIGHT)
	row.add_child(_line(LINE_ALPHA))
	var label := UiType.v3_label(title, UiType.V3_SECTION, true, HORIZONTAL_ALIGNMENT_CENTER, TEXT_SIZE)
	label.name = "Title"
	label.add_theme_color_override("font_color", UiTokens.LAVENDER_LIGHT)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	if accessory != null:
		accessory.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(accessory)
		row.set_meta(&"accessory", accessory)
	row.add_child(_line(LINE_ALPHA))
	row.set_meta(&"section_marker", true)
	row.set_meta(&"title_label", label)
	return row


## Rarity alt başlığı. Sayaç metni çağıranın (`set_rarity_count`); yazı rengi hapın tonuna göre (Yaygın / Efsanevi açık
## hap → koyu yazı, Nadir / Epik → beyaz) — Mağaza V3 ile aynı kontrast kararı.
static func rarity(rarity_value: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.SPACE_SM + 2)
	row.custom_minimum_size = Vector2(0.0, RARITY_HEIGHT)
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: StyleBoxFlat = UiKit.v3_chip(UiTokens.rarity_color(rarity_value), 2)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", box)
	var light_pill: bool = rarity_value == SkinData.Rarity.COMMON or rarity_value == SkinData.Rarity.LEGENDARY
	var title := UiType.v3_label(SkinData.rarity_display_upper(rarity_value), UiType.V3_BADGE, not light_pill,
		HORIZONTAL_ALIGNMENT_CENTER, RARITY_TEXT_SIZE)
	title.name = "Title"
	title.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT if light_pill else UiTokens.TEXT_ON_DARK)
	pill.add_child(title)
	row.add_child(pill)
	var count := UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_LEFT, RARITY_TEXT_SIZE)
	count.name = "Count"
	row.add_child(count)
	row.add_child(_line(RARITY_LINE_ALPHA))
	row.set_meta(&"section_marker", true)
	row.set_meta(&"title_label", title)
	row.set_meta(&"count_label", count)
	return row


static func set_rarity_count(row: Control, owned: int, total: int) -> void:
	(row.get_meta(&"count_label") as Label).text = "%d/%d" % [owned, total]


static func title_text(row: Control) -> String:
	return (row.get_meta(&"title_label") as Label).text


static func _line(alpha: float) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(UiTokens.LAVENDER_LIGHT, alpha)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
