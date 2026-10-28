class_name RemoveAdsNudge
extends CanvasLayer
## Owner kararı 2026-10-28 — nazik "Reklamları Kaldır" önerisi (GAME_DESIGN §12.4). Oyuncunun o günkü 3. GERÇEK geçiş
## reklamından sonra, bir sonraki SAKİN kabuk anında (oyun / sonuç / başka pencere / tam ekran reklam yok — Main
## `_maybe_offer_remove_ads`) küçük, kapatılabilir bir kart: Reklamları Kaldır ve Reklamsız + Hamur paketi, Play fiyatıyla.
## Günde en çok bir kez, sahiplerine asla, geri sayım / "son şans" YOK, yalnız ücretli mağaza açıkken.
##
## YALNIZ SUNAR: satın alma yapmaz, hak vermez, kayda yazmaz. Bir ürüne dokunmak `buy_requested(product_id)` yayar → Main
## Mağaza'yı açar ve AYNI onay penceresini (StorePurchaseDialog) gösterir — onaysız satın alma yok. X / karartma / Android
## geri kapatır (`closed`).

signal buy_requested(product_id: String)
signal closed

const THEME: Theme = preload("res://assets/visual/ui_theme.tres")
const MODAL_WIDTH: float = 560.0
const ART_BOX: float = 120.0
const ROW_BUTTON_MIN: float = 220.0

var _dim: ColorRect
var _anchor: CenterContainer
var _frame: Control
var _rows: Dictionary = {}


func _init() -> void:
	name = "RemoveAdsNudge"
	layer = 12
	visible = false
	var root := Control.new()
	root.name = "Center"
	root.theme = THEME
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.05, 0.0, 0.06, 0.62)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_dim)
	_anchor = CenterContainer.new()
	_anchor.name = "Anchor"
	_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_anchor)


func _ready() -> void:
	_frame = UiKit.modal_shell(StoreText.t("IAP_NUDGE_TITLE"), MODAL_WIDTH, &"ribbon", false, true)
	_frame.name = "NudgeShell"
	_anchor.add_child(_frame)
	var body: VBoxContainer = _frame.get_meta(&"body")
	body.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	var art_host := CenterContainer.new()
	art_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_host.add_child(StoreProductArt.create(IapCatalog.REMOVE_ADS, ART_BOX))
	body.add_child(art_host)
	for id: String in [IapCatalog.REMOVE_ADS, IapCatalog.NO_ADS_BUNDLE]:
		body.add_child(_row(id))
	GestureGuard.on_pressed(_frame.get_meta(&"close_button") as Button, close_nudge)
	UiKit.attach_dim_close(_dim, close_nudge)
	UiKit.modal_relayout(_frame)


## Bir satır: ürün adı + Play fiyatlı buton (fiyat boşsa satır gizli).
func _row(id: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_%s" % id
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	var label := UiType.v3_label(StoreText.product_name(id), UiType.V3_CARD_TITLE, false, HORIZONTAL_ALIGNMENT_LEFT, 22)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	row.add_child(label)
	var button := UiKit.button("", &"ButtonPrimary")
	button.name = "Buy"
	button.custom_minimum_size = Vector2(ROW_BUTTON_MIN, 0.0)
	GestureGuard.on_pressed(button, func() -> void: _on_buy(id))
	row.add_child(button)
	row.set_meta(&"label", label)
	row.set_meta(&"button", button)
	_rows[id] = row
	return row


## `prices`: {product_id: Play'in biçimlendirilmiş fiyatı}; boş fiyatlı ürün gösterilmez. Hiç ürün yoksa açılmaz (false).
func open_nudge(prices: Dictionary) -> bool:
	var any: bool = false
	for id: String in _rows:
		var row: HBoxContainer = _rows[id]
		var price: String = String(prices.get(id, "")).strip_edges()
		row.visible = not price.is_empty()
		(row.get_meta(&"label") as Label).text = StoreText.product_name(id)
		(row.get_meta(&"button") as Button).text = price
		any = any or row.visible
	if not any:
		return false
	(_frame.get_meta(&"ribbon").get_meta(&"title_label") as Label).text = StoreText.t("IAP_NUDGE_TITLE")
	visible = true
	UiKit.modal_relayout(_frame)
	UiMotion.modal_open(_frame, _dim)
	AudioManager.play(&"ui_modal_open")
	return true


func close_nudge() -> void:
	if not visible:
		return
	visible = false
	AudioManager.play(&"ui_modal_close")
	closed.emit()


func _on_buy(id: String) -> void:
	if not visible:
		return
	visible = false
	buy_requested.emit(id)


# --- Okuma (test / araç) -------------------------------------------------------------------------------------------------

func frame() -> Control:
	return _frame


func shown_products() -> Array[String]:
	var out: Array[String] = []
	for id: String in _rows:
		if (_rows[id] as Control).visible:
			out.append(id)
	return out


func buy_button(id: String) -> Button:
	return (_rows[id] as Control).get_meta(&"button") if _rows.has(id) else null
