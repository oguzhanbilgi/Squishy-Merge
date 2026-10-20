class_name StorePurchaseDialog
extends Control
## Store V4 — the real-money purchase window and the purchase-state windows, in the same V3 modal language as the Shop's
## Dough confirm (`UiKit.confirm_shell` / `modal_shell`, ribbon + seated X, dim closes on a real release — TASK/055).
##
##   CONFIRM  ribbon = product name · contents art · short description · ONE-TIME / LIFETIME tag · Google Play's price
##            (verbatim) · "Payment through Google Play." · CANCEL / BUY. Dismissable: X, CANCEL, dim, Android BACK.
##            BUY closes the window FIRST, then emits `confirmed(product_id)` once (a second tap lands on a hidden
##            button → GestureGuard drops it). The window never buys or grants anything itself.
##   STATUS   PAYMENT PENDING · PURCHASE FAILED · NOT SAVED YET · ALREADY OWNED · STORE UNAVAILABLE — icon + one short
##            sentence + OK. Shown by the screen only for the purchase the player started.
## All text from `localization/store.csv`.

signal confirmed(product_id: String)
signal closed

enum Mode { NONE, CONFIRM, STATUS }
enum Status { PENDING, FAILED, SAVE_FAILED, OWNED, UNAVAILABLE }

const THEME: Theme = preload("res://assets/visual/ui_theme.tres")
const WIDTH: float = 560.0
const ART_BOX: float = 150.0
## Status → [title key, body key, icon role, icon tint].
const STATUS_SPEC: Dictionary = {
	Status.PENDING: ["IAP_PENDING_TITLE", "IAP_PENDING_BODY", "refresh", UiTokens.GOLD_DEEP],
	Status.FAILED: ["IAP_FAILED_TITLE", "IAP_FAILED_BODY", "close", UiTokens.ATTENTION],
	Status.SAVE_FAILED: ["IAP_SAVE_FAILED_TITLE", "IAP_SAVE_FAILED_BODY", "info", UiTokens.GOLD_DEEP],
	Status.OWNED: ["IAP_OWNED_TITLE", "IAP_OWNED_BODY", "check", UiTokens.ROLE_REWARD_DEEP],
	Status.UNAVAILABLE: ["IAP_UNAVAILABLE_TITLE", "IAP_UNAVAILABLE_BODY", "info", UiTokens.TEXT_SECONDARY],
}

var _mode: Mode = Mode.NONE
var _status: int = Status.FAILED
var _product_id: String = ""
var _price: String = ""
var _dim: ColorRect
var _anchor: CenterContainer
var _confirm: Control
var _confirm_title: Label
var _confirm_desc: Label
var _confirm_art_holder: Control
var _confirm_tag: PanelContainer
var _confirm_tag_label: Label
var _confirm_price: Label
var _confirm_note: Label
var _yes: SquishyButton
var _no: SquishyButton
var _status_frame: Control
var _status_title: Label
var _status_body: Label
var _status_icon: TextureRect
var _ok: SquishyButton


func _init() -> void:
	name = "StoreDialog"
	theme = THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0.05, 0.0, 0.06, 0.62)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_anchor = CenterContainer.new()
	_anchor.name = "Anchor"
	_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_anchor)
	_build_confirm()
	_build_status()
	UiKit.attach_dim_close(_dim, close)
	visible = false


func _build_confirm() -> void:
	_confirm = UiKit.confirm_shell("", "", StoreText.t("SHOP_BUY"), StoreText.t("SHOP_CANCEL"),
		SquishyButton.Kind.PRIMARY, WIDTH)
	_confirm.name = "Confirm"
	_anchor.add_child(_confirm)
	_confirm_title = (_confirm.get_meta(&"ribbon") as Control).get_meta(&"title_label")
	var body: VBoxContainer = _confirm.get_meta(&"body")
	_confirm_desc = _confirm.get_meta(&"message_label")
	_confirm_desc.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_confirm_art_holder = CenterContainer.new()
	_confirm_art_holder.name = "ArtHolder"
	_confirm_art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_art_holder.custom_minimum_size = Vector2(0.0, ART_BOX + 8.0)
	body.add_child(_confirm_art_holder)
	body.move_child(_confirm_art_holder, 0)
	var tag_row := CenterContainer.new()
	tag_row.name = "TagRow"
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tag_row)
	_confirm_tag = PanelContainer.new()
	_confirm_tag.name = "Tag"
	_confirm_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_tag.add_theme_stylebox_override("panel", UiKit.v3_chip(UiTokens.NAVY_PURPLE, 2))
	_confirm_tag_label = UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_CENTER, 17)
	_confirm_tag_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	_confirm_tag.add_child(_confirm_tag_label)
	tag_row.add_child(_confirm_tag)
	_confirm_price = UiType.v3_label("", UiType.V3_SCREEN_TITLE, false, HORIZONTAL_ALIGNMENT_CENTER, 36)
	_confirm_price.name = "Price"
	_confirm_price.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	body.add_child(_confirm_price)
	_confirm_note = UiType.v3_label("", UiType.V3_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER, 17)
	_confirm_note.name = "Note"
	_confirm_note.add_theme_color_override("font_color", UiTokens.TEXT_TERTIARY)
	body.add_child(_confirm_note)
	_yes = _confirm.get_meta(&"primary_button")
	_yes.name = "Yes"
	GestureGuard.on_pressed(_yes, _on_yes)
	_no = _confirm.get_meta(&"secondary_button")
	_no.name = "No"
	GestureGuard.on_pressed(_no, close)
	GestureGuard.on_pressed(_confirm.get_meta(&"close_button") as Button, close)
	_confirm.visible = false


func _build_status() -> void:
	_status_frame = UiKit.modal_shell("", WIDTH - 40.0)
	_status_frame.name = "Status"
	_anchor.add_child(_status_frame)
	_status_title = (_status_frame.get_meta(&"ribbon") as Control).get_meta(&"title_label")
	var body: VBoxContainer = _status_frame.get_meta(&"body")
	var icon_row := CenterContainer.new()
	icon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(icon_row)
	_status_icon = UiKit.icon("info", 72.0, UiTokens.GOLD_DEEP)
	_status_icon.name = "Icon"
	icon_row.add_child(_status_icon)
	_status_body = UiType.v3_label("", UiType.V3_BODY, false, HORIZONTAL_ALIGNMENT_CENTER)
	_status_body.name = "Message"
	_status_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_body.custom_minimum_size = Vector2(WIDTH - 136.0, 0.0)
	_status_body.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	body.add_child(_status_body)
	var footer: VBoxContainer = _status_frame.get_meta(&"footer")
	_ok = SquishyButton.new("", SquishyButton.Kind.PRIMARY)
	_ok.name = "Ok"
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	footer.add_child(_ok)
	GestureGuard.on_pressed(_ok, close)
	GestureGuard.on_pressed(_status_frame.get_meta(&"close_button") as Button, close)
	_status_frame.visible = false


# --- API -----------------------------------------------------------------------------------------------------------------

## Purchase window for `product_id` with Play's formatted `price` (verbatim). Empty price → not opened.
func open_confirm(product_id: String, price: String) -> bool:
	if price.strip_edges().is_empty() or not IapCatalog.is_known(product_id):
		return false
	_product_id = product_id
	_price = price.strip_edges()
	for child in _confirm_art_holder.get_children():
		_confirm_art_holder.remove_child(child)
		child.queue_free()
	var art_box: float = ART_BOX if int(IapCatalog.find(product_id)["dough"]) == 0 or \
		int(IapCatalog.find(product_id)["powers"]) == 0 else 96.0
	_confirm_art_holder.add_child(StoreProductArt.create(product_id, art_box))
	_mode = Mode.CONFIRM
	_confirm.visible = true
	_status_frame.visible = false
	_retranslate()
	_show(_confirm)
	return true


func open_status(status: int) -> void:
	_status = status
	_product_id = ""
	_mode = Mode.STATUS
	_confirm.visible = false
	_status_frame.visible = true
	_retranslate()
	_show(_status_frame)


func close() -> void:
	var was: bool = visible
	_mode = Mode.NONE
	_product_id = ""
	visible = false
	if was:
		AudioManager.play(&"ui_modal_close")
		closed.emit()


func is_open() -> bool:
	return visible


func mode() -> Mode:
	return _mode


func status() -> int:
	return _status


func product_id() -> String:
	return _product_id


func relayout() -> void:
	if _confirm.visible:
		UiKit.modal_relayout(_confirm)
	if _status_frame.visible:
		UiKit.modal_relayout(_status_frame)


func confirm_frame() -> Control:
	return _confirm


func status_frame() -> Control:
	return _status_frame


func yes_button() -> SquishyButton:
	return _yes


func no_button() -> SquishyButton:
	return _no


func ok_button() -> SquishyButton:
	return _ok


func title_text() -> String:
	return _confirm_title.text if _mode == Mode.CONFIRM else _status_title.text


func body_text() -> String:
	return _confirm_desc.text if _mode == Mode.CONFIRM else _status_body.text


func price_text() -> String:
	return _confirm_price.text if _mode == Mode.CONFIRM else ""


func tag_text() -> String:
	return _confirm_tag_label.text if _confirm_tag.visible else ""


func note_text() -> String:
	return _confirm_note.text


# --- Internal ------------------------------------------------------------------------------------------------------------

func _show(frame: Control) -> void:
	visible = true
	UiKit.modal_relayout(frame)
	UiMotion.modal_open(frame, _dim)
	AudioManager.play(&"ui_modal_open")


func _on_yes() -> void:
	if _mode != Mode.CONFIRM or _product_id.is_empty():
		return
	var id: String = _product_id
	# Window closes FIRST: a fast second tap hits a hidden button (GestureGuard drops it) — one launch at most.
	close()
	confirmed.emit(id)


func _retranslate() -> void:
	_yes.set_title(StoreText.t("SHOP_BUY"))
	_no.set_title(StoreText.t("SHOP_CANCEL"))
	_ok.set_title(StoreText.t("IAP_OK"))
	if _mode == Mode.CONFIRM:
		_confirm_title.text = StoreText.product_name(_product_id)
		_confirm_desc.text = StoreText.product_desc(_product_id)
		var tag_key: String = StoreText.tag_key(_product_id)
		_confirm_tag_label.text = StoreText.t(tag_key) if not tag_key.is_empty() else ""
		_confirm_tag.get_parent().visible = not tag_key.is_empty()
		_confirm_tag.visible = not tag_key.is_empty()
		_confirm_price.text = _price
		_confirm_note.text = StoreText.t("IAP_CONFIRM_NOTE")
	elif _mode == Mode.STATUS:
		var spec: Array = STATUS_SPEC[_status]
		_status_title.text = StoreText.t(String(spec[0]))
		_status_body.text = StoreText.t(String(spec[1]))
		_status_icon.texture = UiKit.icon_texture(String(spec[2]))
		_status_icon.self_modulate = spec[3]


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _yes != null:
		_retranslate()
