class_name StoreProductCard
extends Control
## Store V4 — real-money product card in the approved Shop V3 language (cream V3 face, candy rim, owner art, one CTA).
## Two layouts from ONE component:
##
##   TILE (216 wide, 3 columns — power packs, Dough packs)      WIDE (full width — Remove Ads)
##   ┌──────────────┐                                           ┌───────────────────────────────────────────────┐
##   │  [art ×N]    │  contents: art + count chips              │ (no-ads)  REMOVE ADS             [LIFETIME]   │
##   │  MINI PACK   │  name                                     │           Removes banner ads and automatic …  │
##   │ [ TEST 0,99 ]│  CTA = Google Play's formatted price       │                              [  TEST 2,99  ] │
##   └──────────────┘                                           └───────────────────────────────────────────────┘
##
## RULES: the price text is ONLY what the caller passes from Play (`set_price_text`); empty price → no CTA (the screen
## hides the card anyway). No discount / old price / invented savings. Owner 2026-10-28: HONEST value labels only —
## "BEST VALUE" (gold) and "+N%" (mint) chips over the art, computed by the store from Play's real prices
## (`IapCatalog.value_labels`; nothing shown when unknown). The card never buys or grants: it emits
## `buy_requested(product_id)` only in AVAILABLE; every other state shows a disabled CTA with a short word or an owned
## plate. States come from the billing service (screen maps `status()` / `can_purchase()` / `owns()`).

signal buy_requested(product_id: String)

enum CardState {
	AVAILABLE,   ## price CTA enabled
	IN_FLIGHT,   ## Play purchase sheet is opening / open for THIS product — CTA disabled "OPENING…"
	BUSY,        ## another purchase is in flight app-wide — CTA disabled, price still shown
	PENDING,     ## Play reports a pending payment — CTA disabled "PENDING"
	SAVING,      ## granted in memory, durable save pending — CTA disabled "SAVING…"
	OWNED,       ## non-consumable owned (Remove Ads: lifetime) — no CTA, "✓ OWNED" plate
	FILLING,     ## owner 2026-10-28 Dough Jar below DoughJar.MIN_BREAK — CTA disabled "FILLING" (price still shown)
}

const TILE_WIDTH: float = 216.0
const PAD: float = 12.0
const TILE_ART: float = 128.0
const WIDE_ART: float = 132.0
const NAME_SIZE_TILE: int = 21
const NAME_SIZE_WIDE: int = 26
const WIGGLE_TIME: float = 0.22

var _product_id: String = ""
var _wide: bool = false
var _state: CardState = CardState.AVAILABLE
var _price: String = ""
var _column: VBoxContainer
var _art_holder: Control
var _art: StoreProductArt
var _name_label: Label
var _tag: PanelContainer
var _tag_label: Label
var _desc_label: Label
var _action: Control
var _buy: SquishyButton
var _plate: PanelContainer
var _plate_label: Label
## Owner 2026-10-28 honest value labels (overlay on the art; no layout effect).
var _best_chip: PanelContainer
var _bonus_chip: PanelContainer
var _bonus_pct: int = 0
## Owner 2026-10-28 Dough Jar (wide card): fill bar + "amount / cap" instead of the description.
var _jar_row: HBoxContainer
var _jar_bar: ProgressBar
var _jar_label: Label


static func create(product_id: String, wide: bool = false) -> StoreProductCard:
	var card := StoreProductCard.new()
	card.setup(product_id, wide)
	return card


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(product_id: String, wide: bool) -> void:
	_product_id = product_id
	_wide = wide
	name = "StoreCard_%s" % product_id
	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	add_child(_column)
	var art_box: float = WIDE_ART if wide else TILE_ART
	_art_holder = Control.new()
	_art_holder.name = "ArtHolder"
	_art_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_holder.custom_minimum_size = Vector2(art_box, art_box)
	_art = StoreProductArt.create(product_id, art_box)
	_art_holder.add_child(_art)
	_art_holder.resized.connect(func() -> void:
		_art.size = _art.get_combined_minimum_size()
		_art.position = (_art_holder.size - _art.size) * 0.5)
	_name_label = UiType.v3_label("", UiType.V3_CARD_TITLE, false,
		HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER, NAME_SIZE_WIDE if wide else NAME_SIZE_TILE)
	_name_label.name = "Name"
	_name_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	_tag = PanelContainer.new()
	_tag.name = "Tag"
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tag.add_theme_stylebox_override("panel", UiKit.v3_chip(UiTokens.NAVY_PURPLE, 2))
	_tag_label = UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_CENTER, 17)
	_tag_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	_tag.add_child(_tag_label)
	_tag.visible = false
	_action = Control.new()
	_action.name = "Action"
	_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_class: int = SquishyButton.SizeClass.NORMAL if wide else SquishyButton.SizeClass.COMPACT
	_action.custom_minimum_size = Vector2(0.0, float(SquishyButton.HEIGHTS[size_class]))
	_buy = SquishyButton.new("", SquishyButton.Kind.PRIMARY, size_class)
	_buy.name = "Buy"
	# Inside the Shop's ScrollContainer (M8.6-06.3): PASS — a drag that starts on the CTA scrolls, never buys.
	_buy.set_scrollable(true)
	GestureGuard.on_pressed(_buy, _on_buy)
	_action.add_child(_buy)
	_plate = PanelContainer.new()
	_plate.name = "StatePlate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate_box: StyleBoxFlat = UiKit.v3_box(UiTokens.MINT, float(UiTokens.RADIUS_CONTROL), Color.WHITE, 3)
	plate_box.content_margin_left = 14.0
	plate_box.content_margin_right = 16.0
	plate_box.content_margin_top = 4.0
	plate_box.content_margin_bottom = 6.0
	UiTokens.shadow_apply(plate_box, UiTokens.DEPTH_RESTING)
	_plate.add_theme_stylebox_override("panel", plate_box)
	var plate_row := HBoxContainer.new()
	plate_row.alignment = BoxContainer.ALIGNMENT_CENTER
	plate_row.add_theme_constant_override("separation", UiTokens.SPACE_XS + 2)
	plate_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(plate_row)
	var check := UiKit.icon("check", 24, UiTokens.TEXT_ON_ACCENT)
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate_row.add_child(check)
	_plate_label = UiType.v3_label("", UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER, 18)
	_plate_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT)
	plate_row.add_child(_plate_label)
	_plate.visible = false
	_action.add_child(_plate)
	_action.resized.connect(_place_action)
	_plate.minimum_size_changed.connect(_place_action)
	_buy.minimum_size_changed.connect(_place_action)
	if wide:
		_build_wide()
	else:
		_build_tile()
	_best_chip = _overlay_chip("BestValue", UiTokens.GOLD, UiTokens.TEXT_ON_ACCENT)  # i18n-ok düğüm adı
	_bonus_chip = _overlay_chip("Bonus", UiTokens.MINT, UiTokens.TEXT_ON_ACCENT)  # i18n-ok düğüm adı
	_art_holder.resized.connect(_place_chips)
	_column.minimum_size_changed.connect(_sync_min)
	resized.connect(_place)
	retranslate()
	_sync_min()


func _build_tile() -> void:
	custom_minimum_size.x = TILE_WIDTH
	_column.add_child(_art_holder)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_name_label)
	_column.add_child(_action)


func _build_wide() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	# Owner 2026-10-28: an art wider than its box (Value Pack: 4 powers + Dough in one row; the no-ads bundle) gets a full
	# line above the text (never drawn outside the card); the square arts stay beside the text.
	var art_min: Vector2 = _art.get_combined_minimum_size()
	if art_min.x > WIDE_ART + 1.0:
		_art_holder.custom_minimum_size = art_min
		_art_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_column.add_child(_art_holder)
		_column.add_child(row)
	else:
		_column.add_child(row)
		_art_holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(_art_holder)
	var text := VBoxContainer.new()
	text.name = "Text"
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", UiTokens.SPACE_XS + 2)
	row.add_child(text)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	text.add_child(head)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_name_label)
	head.add_child(_tag)
	_desc_label = UiType.v3_label("", UiType.V3_BODY, false, HORIZONTAL_ALIGNMENT_LEFT, 19)
	_desc_label.name = "Desc"
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_desc_label.custom_minimum_size = Vector2(200.0, 0.0)
	text.add_child(_desc_label)
	if _product_id == IapCatalog.DOUGH_JAR:
		_jar_row = HBoxContainer.new()
		_jar_row.name = "JarRow"
		_jar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_jar_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
		_jar_bar = UiKit.progress_bar(0.0, &"ProgressBarGold", 22.0)
		_jar_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_jar_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_jar_row.add_child(_jar_bar)
		_jar_label = UiType.v3_label("", UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_RIGHT, 19)
		_jar_label.name = "JarAmount"
		_jar_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
		_jar_row.add_child(_jar_label)
		text.add_child(_jar_row)
	_column.add_child(_action)


# --- API -----------------------------------------------------------------------------------------------------------------

## Play's formatted price, verbatim ("" = no price → no CTA).
func set_price_text(value: String) -> void:
	_price = value.strip_edges()
	_apply()


func set_card_state(value: CardState) -> void:
	_state = value
	_apply()


## Re-reads every translated text (locale switch).
func retranslate() -> void:
	_name_label.text = StoreText.product_name(_product_id)
	var tag_key: String = StoreText.tag_key(_product_id)
	_tag_label.text = StoreText.t(tag_key) if not tag_key.is_empty() else ""
	_tag.visible = _wide and not tag_key.is_empty()
	if _desc_label != null:
		_desc_label.text = StoreText.product_desc(_product_id)
	if _best_chip != null:
		_retranslate_chips()
	_apply()


## Owner 2026-10-28: honest value labels from the store (IapCatalog.value_labels over Play's real prices). `best` →
## "BEST VALUE"; `bonus_pct` > 0 → "+N%" vs the category's smallest pack. Both hidden by default.
func set_value_labels(best: bool, bonus_pct: int) -> void:
	_bonus_pct = maxi(bonus_pct, 0)
	_best_chip.visible = best
	_bonus_chip.visible = _bonus_pct > 0
	_retranslate_chips()
	_place_chips()


## Owner 2026-10-28 Dough Jar: amount (0..cap) → fill bar, "amount / cap" and the jar art level.
func set_jar(amount: int, cap: int) -> void:
	if _jar_bar == null:
		return
	var ratio: float = clampf(float(amount) / float(maxi(cap, 1)), 0.0, 1.0)
	_jar_bar.step = 0.0
	_jar_bar.value = ratio
	_jar_label.text = "%s / %s" % [StoreText.amount(amount), StoreText.amount(cap)]
	_art.set_fill(ratio)


func jar_text() -> String:
	return _jar_label.text if _jar_label != null else ""


func value_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for chip: PanelContainer in [_best_chip, _bonus_chip]:
		if chip.visible:
			out.append((chip.get_meta(&"label") as Label).text)
	return out


## Short wiggle + pop when the purchase is granted (screen calls it; feedback only).
func celebrate() -> void:
	UiMotion.pop(self, 1.05)


# --- Read (tests / screen) -------------------------------------------------------------------------------------------------

func product_id() -> String:
	return _product_id


func is_wide() -> bool:
	return _wide


func card_state() -> CardState:
	return _state


func price_text() -> String:
	return _price


func price_button() -> SquishyButton:
	return _buy


## CTA visible AND pressable (AVAILABLE + price).
func can_buy() -> bool:
	return _buy.visible and _buy.is_enabled()


## What the CTA currently reads (price, or the state word).
func button_text() -> String:
	return _buy.title() if _buy.visible else ""


func plate_text() -> String:
	return _plate_label.text if _plate.visible else ""


func state_plate() -> Control:
	return _plate


func name_text() -> String:
	return _name_label.text


func tag_text() -> String:
	return _tag_label.text if _tag.visible else ""


func desc_text() -> String:
	return _desc_label.text if _desc_label != null else ""


func art() -> StoreProductArt:
	return _art


# --- Internal ------------------------------------------------------------------------------------------------------------

func _on_buy() -> void:
	if _state == CardState.AVAILABLE and not _price.is_empty():
		buy_requested.emit(_product_id)


func _apply() -> void:
	if _buy == null:
		return
	var owned: bool = _state == CardState.OWNED
	_plate.visible = owned
	_plate_label.text = StoreText.t("IAP_STATE_OWNED")
	_buy.visible = not owned and not _price.is_empty()
	_buy.set_title(_price)
	match _state:
		CardState.AVAILABLE:
			_buy.set_state(SquishyButton.State.NORMAL)
		CardState.IN_FLIGHT:
			_buy.set_state(SquishyButton.State.DISABLED, StoreText.t("IAP_STATE_OPENING"))
		CardState.PENDING:
			_buy.set_state(SquishyButton.State.DISABLED, StoreText.t("IAP_STATE_PENDING"))
		CardState.SAVING:
			_buy.set_state(SquishyButton.State.DISABLED, StoreText.t("IAP_STATE_SAVING"))
		CardState.FILLING:
			_buy.set_state(SquishyButton.State.DISABLED, StoreText.t("IAP_JAR_FILLING"))
		_:
			_buy.set_state(SquishyButton.State.DISABLED)
	_place_action()
	queue_redraw()


func _place_action() -> void:
	if _action == null:
		return
	var buy_min: Vector2 = _buy.get_combined_minimum_size()
	var w: float = _action.size.x if not _wide else minf(maxf(buy_min.x, 260.0), _action.size.x)
	_buy.size = Vector2(maxf(w, buy_min.x), buy_min.y)
	_buy.position = Vector2(_action.size.x - _buy.size.x if _wide else (_action.size.x - _buy.size.x) * 0.5, 0.0)
	_plate.size = _plate.get_combined_minimum_size()
	_plate.position = Vector2(_action.size.x - _plate.size.x if _wide else (_action.size.x - _plate.size.x) * 0.5,
		(_action.size.y - _plate.size.y) * 0.5)


func _overlay_chip(chip_name: String, color: Color, text_color: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = chip_name
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = UiKit.v3_chip(color, 2)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 3.0
	chip.add_theme_stylebox_override("panel", box)
	var label := UiType.v3_label("", UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER, 15)
	label.add_theme_color_override("font_color", text_color)
	chip.add_child(label)
	chip.set_meta(&"label", label)
	chip.visible = false
	chip.minimum_size_changed.connect(_place_chips)
	add_child(chip)
	return chip


## Hidden chips carry no text (nothing "invented" sits in the tree when no honest label applies).
func _retranslate_chips() -> void:
	(_best_chip.get_meta(&"label") as Label).text = StoreText.t("IAP_TAG_BEST_VALUE") if _best_chip.visible else ""
	(_bonus_chip.get_meta(&"label") as Label).text = Localization.t("IAP_BONUS_PCT", [_bonus_pct]) \
		if _bonus_chip.visible else ""


## BEST VALUE centred at the top of the art, +N% at the art's right edge (inside the card, no layout effect).
func _place_chips() -> void:
	if _best_chip == null or _art_holder == null:
		return
	var origin: Vector2 = _column.position + _art_holder.position
	if _art_holder.get_parent() != _column:
		origin = _art_holder.get_global_transform().origin - get_global_transform().origin
	_best_chip.size = _best_chip.get_combined_minimum_size()
	_best_chip.position = Vector2(origin.x + (_art_holder.size.x - _best_chip.size.x) * 0.5, origin.y - 4.0)
	_bonus_chip.size = _bonus_chip.get_combined_minimum_size()
	_bonus_chip.position = Vector2(minf(origin.x + _art_holder.size.x - _bonus_chip.size.x * 0.6,
		size.x - _bonus_chip.size.x - 4.0), origin.y + _art_holder.size.y * 0.42)


func _sync_min() -> void:
	var inner: Vector2 = _column.get_combined_minimum_size()
	var w: float = TILE_WIDTH if not _wide else inner.x + PAD * 2.0
	custom_minimum_size = Vector2(w, inner.y + PAD * 2.0 + UiTokens.LIP_CARD)
	_place()


func _place() -> void:
	if _column == null:
		return
	_column.position = Vector2(PAD, PAD)
	_column.size = Vector2(maxf(size.x - PAD * 2.0, 0.0), maxf(size.y - PAD * 2.0 - UiTokens.LIP_CARD, 0.0))
	_place_chips.call_deferred()


func _draw() -> void:
	var owned: bool = _state == CardState.OWNED
	var face: Color = UiTokens.SURFACE_NEUTRAL if owned else UiTokens.SURFACE_ELEVATED
	UiKit.draw_candy(self, Rect2(Vector2.ZERO, size), face, UiTokens.SURFACE_NEUTRAL_DEEP, UiTokens.RADIUS_FEATURE - 4.0,
		UiTokens.LIP_CARD, UiTokens.LIP_CARD, UiTokens.DEPTH_ELEVATED, UiTokens.LAVENDER_LIGHT,
		float(UiTokens.BORDER_STANDARD), UiTokens.GLOSS_ALPHA * 0.5, 0.20)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _name_label != null:
		retranslate()
