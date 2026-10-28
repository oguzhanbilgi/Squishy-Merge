class_name ShopStore
extends Node
## Store V4 (release sprint, owner 2026-10-20) — the real-money half of the Shop, inside the approved Shop V3 screen.
## Owned by `ShopScreen` (one child node); builds its sections into the Shop's content column ONLY once the billing
## service reports the store available, so with billing unavailable / flag OFF the Shop is exactly Shop V3 (no paid node,
## no paid category chip). Talks to the billing service only through the contract surface (`StoreBillingPort.conforms`).
##
## Sections (category order FREE · SPECIAL OFFER · POWER-UPS · DOUGH · COLLECTION · REMOVE ADS):
##   SPECIAL OFFER  `StarterPackCard` (localized, 72 h countdown, ONE-TIME tag) — visible while the offer window is open
##                  (`is_offer_visible`) or its purchase is in flight / pending; gone once bought or expired
##   POWER-UPS      existing Dough powers (screen) + PACKS sub-header + Mini / Super / Mega tiles (3 columns)
##   DOUGH          Small / Large / Giant tiles (3 columns)
##   REMOVE ADS     one wide card (LIFETIME tag, what is removed / what stays, owned → "✓ OWNED")
## Owner 2026-10-28: SPECIAL OFFER also holds the one-time VALUE PACK (wide card) while its follow-up window is open
## (`is_value_offer_visible`, after the starter offer expired unbought); REMOVE ADS also holds the NO ADS + DOUGH bundle
## (hidden for Remove Ads owners; when the bundle is owned the plain Remove Ads card hides — `no_ads` is sold once).
## Honest value labels on the power / Dough packs (`IapCatalog.value_labels` over Play's real price micros; none when
## unknown). The starter countdown text only for the ADULT band (`StarterPack.countdown_allowed`).
## A card shows only with Play's price (`price_text` non-empty) — or, for an owned lifetime product, its owned plate.
##
## Purchase: card CTA → `StorePurchaseDialog` confirm (dismissable) → BUY closes the window, then ONE `purchase()` call
## (`can_purchase` re-checked; a flow already LAUNCHING → ignored). Feedback from `purchase_updated` for the product the
## player started: GRANTED → card pop + mint plate (+ Dough pill pop); SAVE_PENDING → gold "SAVE PENDING" plate;
## PAYMENT_PENDING / FAILED / SAVE_FAILED / ALREADY_OWNED / UNAVAILABLE → status window; CANCELLED → silent. The store
## never grants: the service does.

signal overlay_changed
signal sections_changed

const KEY_OFFER: StringName = &"offer"
const KEY_DOUGH: StringName = &"dough"
const KEY_ADS: StringName = &"remove_ads"
const PACK_COLUMN_GAP: float = 12.0
const PACK_ROW_GAP: float = 14.0
const SECTION_SPACER: float = 14.0
const OFFER_ART: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
const DOUGH_ART: Texture2D = preload("res://assets/visual/ui/icon_dough.png")

var _screen: CanvasLayer
var _content: VBoxContainer
var _categories: ShopCategoryBar
var _billing: Node = null
var _built: bool = false
## True while `_build` runs: a card signal fired on entering the tree (e.g. the starter card's `expired` from its first
## timer read) must not refresh a half-built store.
var _building: bool = false
var _offer_header: Control
var _offer_card: StarterPackCard
var _offer_spacer: Control
var _packs_header: Control
var _packs_grid: GridContainer
var _dough_header: Control
var _dough_grid: GridContainer
var _dough_spacer: Control
var _ads_spacer: Control
var _ads_header: Control
var _cards: Dictionary = {}
var _dialog: StorePurchaseDialog
## Product whose purchase the player started from this Shop (feedback windows only for it).
var _awaiting: String = ""
## Test / harness counters.
var _purchase_calls: int = 0


func setup(screen: CanvasLayer, content: VBoxContainer, categories: ShopCategoryBar) -> void:
	_screen = screen
	_content = content
	_categories = categories
	name = "Store"


# --- Billing ---------------------------------------------------------------------------------------------------------------

## Any node implementing the contract surface (real BillingService or a test double); null / non-conforming = no store.
func set_billing(service: Node) -> void:
	if _billing != null and is_instance_valid(_billing):
		for pair: Array in _signal_pairs():
			if _billing.is_connected(String(pair[0]), pair[1]):
				_billing.disconnect(String(pair[0]), pair[1])
	_billing = service if StoreBillingPort.conforms(service) else null
	if _billing != null:
		for pair: Array in _signal_pairs():
			_billing.connect(String(pair[0]), pair[1])
	_awaiting = ""
	refresh()


func billing() -> Node:
	return _billing


func _signal_pairs() -> Array:
	return [["products_changed", refresh], ["entitlements_changed", refresh],
		["purchase_updated", _on_purchase_updated]]


## Store available = conforming service + `is_store_available()` (flag ON + connected + details loaded).
func is_available() -> bool:
	return _billing != null and is_instance_valid(_billing) and bool(_billing.is_store_available())


func _price(id: String) -> String:
	return String(_billing.price_text(id)).strip_edges() if is_available() else ""


func _owns(id: String) -> bool:
	return is_available() and bool(_billing.owns(id))


func _status(id: String) -> int:
	return int(_billing.status(id)) if is_available() else StoreBillingPort.PurchaseStatus.IDLE


# --- Build -----------------------------------------------------------------------------------------------------------------

func is_built() -> bool:
	return _built


## Paid sections are created the first time the store is available (never while unavailable / flag OFF).
func _build() -> void:
	_built = true
	_building = true
	var free_spacer: Control = _content.get_node("FreeSpacer")
	var power_grid: Control = _content.get_node("PowerGrid")
	var skins_header: Control = _content.get_node("SkinsHeader")
	# SPECIAL OFFER after FREE.
	_offer_header = _marker("OfferHeader", "SHOP_CAT_OFFER")  # i18n-ok düğüm adı
	_offer_card = StarterPackCard.new()
	_offer_card.name = "StarterOffer"
	_offer_card.set_localized(true)
	_offer_card.set_scrollable(true)
	_offer_card.remaining_provider = func() -> int:
		return int(_billing.remaining_sec()) if is_available() else 0
	_offer_card.buy_pressed.connect(func() -> void: _request(IapCatalog.STARTER_PACK))
	_offer_card.expired.connect(refresh)
	_offer_spacer = _spacer("OfferSpacer")  # i18n-ok düğüm adı
	var value_card: StoreProductCard = _card(IapCatalog.VALUE_PACK, true)
	_insert_after(free_spacer, [_offer_header, _offer_card, value_card, _offer_spacer])
	# POWER-UPS packs right under the Dough power grid.
	_packs_header = _sub_header("PacksHeader", "SHOP_PACKS")  # i18n-ok düğüm adı
	_packs_grid = _grid("PackGrid")  # i18n-ok düğüm adı
	for product: Dictionary in IapCatalog.in_category(IapCatalog.Category.POWER_UPS):
		_packs_grid.add_child(_card(String(product["id"]), false))
	_insert_after(power_grid, [_packs_header, _packs_grid])
	# DOUGH before COLLECTION.
	_dough_header = _marker("DoughHeader", "SHOP_CAT_DOUGH")  # i18n-ok düğüm adı
	_dough_grid = _grid("DoughGrid")  # i18n-ok düğüm adı
	for product: Dictionary in IapCatalog.in_category(IapCatalog.Category.DOUGH):
		if String(product["id"]) != IapCatalog.DOUGH_JAR:
			_dough_grid.add_child(_card(String(product["id"]), false))
	_dough_spacer = _spacer("DoughSpacer")  # i18n-ok düğüm adı
	# Owner 2026-10-28: Dough Jar — one wide card at the top of DOUGH (fill bar + amount; breaks at ≥ MIN_BREAK).
	var jar_card: StoreProductCard = _card(IapCatalog.DOUGH_JAR, true)
	_insert_before(skins_header, [_dough_header, jar_card, _dough_grid, _dough_spacer])
	# REMOVE ADS at the end (after the collection).
	_ads_spacer = _spacer("AdsSpacer")  # i18n-ok düğüm adı
	_ads_header = _marker("AdsHeader", "SHOP_CAT_REMOVE_ADS")  # i18n-ok düğüm adı
	_content.add_child(_ads_spacer)
	_content.add_child(_ads_header)
	_content.add_child(_card(IapCatalog.REMOVE_ADS, true))
	_content.add_child(_card(IapCatalog.NO_ADS_BUNDLE, true))
	# Category chips at their places in the order.
	_categories.add_category(KEY_OFFER, StoreText.t("SHOP_CAT_OFFER"), OFFER_ART, null,
		_categories.keys().find(&"powers"))
	_categories.add_category(KEY_DOUGH, StoreText.t("SHOP_CAT_DOUGH"), DOUGH_ART, null,
		_categories.keys().find(&"collection"))
	_categories.add_category(KEY_ADS, StoreText.t("SHOP_CAT_REMOVE_ADS"), null,
		StoreProductArt.create(IapCatalog.REMOVE_ADS, ShopCategoryBar.ICON))
	_dialog = StorePurchaseDialog.new()
	_dialog.confirmed.connect(_on_confirmed)
	_dialog.visibility_changed.connect(func() -> void: overlay_changed.emit())
	_screen.add_child(_dialog)
	_building = false


func _card(id: String, wide: bool) -> StoreProductCard:
	var card := StoreProductCard.create(id, wide)
	card.buy_requested.connect(_request)
	_cards[id] = card
	return card


func _marker(marker_name: String, key: String) -> HBoxContainer:
	var row: HBoxContainer = SectionMarker.make(StoreText.t(key))
	row.name = marker_name
	row.set_meta(&"store_key", key)
	return row


## Small sub-header inside POWER-UPS ("PACKS"): gold pill + thin line (rarity sub-header family, no count).
func _sub_header(header_name: String, key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = header_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.SPACE_SM + 2)
	row.custom_minimum_size = Vector2(0.0, 40.0)
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: StyleBoxFlat = UiKit.v3_chip(UiTokens.GOLD, 2)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", box)
	var title := UiType.v3_label(StoreText.t(key), UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER, 18)
	title.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT)
	pill.add_child(title)
	row.add_child(pill)
	var line := ColorRect.new()
	line.color = Color(UiTokens.LAVENDER_LIGHT, 0.32)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	row.set_meta(&"title_label", title)
	row.set_meta(&"store_key", key)
	return row


func _grid(grid_name: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = 3
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", int(PACK_COLUMN_GAP))
	grid.add_theme_constant_override("v_separation", int(PACK_ROW_GAP))
	return grid


func _spacer(spacer_name: String) -> Control:
	var spacer := Control.new()
	spacer.name = spacer_name
	spacer.custom_minimum_size = Vector2(0.0, SECTION_SPACER)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _insert_after(anchor: Control, nodes: Array) -> void:
	var at: int = anchor.get_index() + 1
	for node: Control in nodes:
		_content.add_child(node)
		_content.move_child(node, at)
		at += 1


func _insert_before(anchor: Control, nodes: Array) -> void:
	var at: int = anchor.get_index()
	for node: Control in nodes:
		_content.add_child(node)
		_content.move_child(node, at)
		at += 1


# --- Refresh -------------------------------------------------------------------------------------------------------------

## Visibility + state of every paid section / card / chip from the service (read-only). Called by the Shop on entry, on
## every service signal and after the offer timer runs out.
func refresh() -> void:
	if _building:
		return
	var on: bool = is_available()
	if on and not _built:
		_build()
	if not _built:
		return
	var starter_shown: bool = on and _refresh_offer()
	var offer_shown: bool = starter_shown
	_offer_card.visible = starter_shown
	var packs_shown: bool = false
	var dough_shown: bool = false
	var ads_shown: bool = false
	for id: String in _cards:
		var card: StoreProductCard = _cards[id]
		var shown: bool = on and _refresh_card(card)
		card.visible = shown
		match int(IapCatalog.find(id)["category"]):
			IapCatalog.Category.SPECIAL_OFFER:
				offer_shown = offer_shown or shown
			IapCatalog.Category.POWER_UPS:
				packs_shown = packs_shown or shown
			IapCatalog.Category.DOUGH:
				dough_shown = dough_shown or shown
			IapCatalog.Category.REMOVE_ADS:
				ads_shown = ads_shown or shown
	for node: Control in [_offer_header, _offer_spacer]:
		node.visible = offer_shown
	if on:
		_apply_value_labels()
	_packs_header.visible = packs_shown
	_packs_grid.visible = packs_shown
	for node: Control in [_dough_header, _dough_grid, _dough_spacer]:
		node.visible = dough_shown
	for node: Control in [_ads_spacer, _ads_header]:
		node.visible = ads_shown
	_categories.set_category_visible(KEY_OFFER, offer_shown)
	_categories.set_category_visible(KEY_DOUGH, dough_shown)
	_categories.set_category_visible(KEY_ADS, ads_shown)
	if not on and _dialog != null and _dialog.is_open() and _dialog.mode() == StorePurchaseDialog.Mode.CONFIRM:
		_dialog.close()
	sections_changed.emit()


## Starter offer card: shown with Play's price while the 72 h window is open, or while its purchase is in flight /
## pending; never once owned (bought — once ever) or expired.
func _refresh_offer() -> bool:
	var id: String = IapCatalog.STARTER_PACK
	var price: String = _price(id)
	if price.is_empty() or _owns(id):
		return false
	var st: int = _status(id)
	var busy: bool = st == StoreBillingPort.PurchaseStatus.LAUNCHING or st == StoreBillingPort.PurchaseStatus.SAVE_PENDING
	var pending: bool = st == StoreBillingPort.PurchaseStatus.PAYMENT_PENDING
	if not (busy or pending or bool(_billing.is_offer_visible())):
		return false
	_offer_card.show_countdown = StarterPack.countdown_allowed()
	_offer_card.set_price_text(price)
	if pending:
		_offer_card.set_mode(StarterPackCard.Mode.PAYMENT_PENDING)
	elif busy or not bool(_billing.can_purchase(id)):
		_offer_card.set_mode(StarterPackCard.Mode.BUSY)
	else:
		_offer_card.set_mode(StarterPackCard.Mode.OFFER)
	return true


## One product card from the service; returns whether it is shown.
func _refresh_card(card: StoreProductCard) -> bool:
	var id: String = card.product_id()
	var price: String = _price(id)
	var lifetime_owned: bool = not IapCatalog.is_consumable(id) and _owns(id)
	# Owner 2026-10-28: the Value Pack is an offer — shown only while its window is open (or its purchase is in flight /
	# pending), never as an owned plate.
	if id == IapCatalog.VALUE_PACK:
		var st: int = _status(id)
		var busy: bool = st == StoreBillingPort.PurchaseStatus.LAUNCHING or st == StoreBillingPort.PurchaseStatus.SAVE_PENDING \
			or st == StoreBillingPort.PurchaseStatus.PAYMENT_PENDING
		if lifetime_owned or price.is_empty() or not (busy or _value_offer_visible()):
			return false
	# `no_ads` is sold once: bundle hidden for Remove Ads owners, Remove Ads hidden once the bundle is owned.
	if id == IapCatalog.NO_ADS_BUNDLE and _owns(IapCatalog.REMOVE_ADS):
		return false
	if id == IapCatalog.REMOVE_ADS and _owns(IapCatalog.NO_ADS_BUNDLE):
		return false
	if price.is_empty() and not lifetime_owned:
		return false
	card.set_price_text(price)
	card.set_card_state(card_state_for(id))
	if id == IapCatalog.DOUGH_JAR:
		card.set_jar(_jar_amount(), DoughJar.CAP)
	return true


func _jar_amount() -> int:
	return int(_billing.jar_amount()) if is_available() and _billing.has_method("jar_amount") else 0


func _value_offer_visible() -> bool:
	return is_available() and _billing.has_method("is_value_offer_visible") and bool(_billing.is_value_offer_visible())


## Owner 2026-10-28 honest labels: BEST VALUE / +N% from Play's real price micros (same currency); unknown → none.
func _apply_value_labels() -> void:
	var micros: Dictionary = {}
	var currency: Dictionary = {}
	if _billing.has_method("price_micros"):
		for id: String in _cards:
			micros[id] = int(_billing.price_micros(id))
			currency[id] = String(_billing.price_currency(id)) if _billing.has_method("price_currency") else ""
	var labels: Dictionary = IapCatalog.value_labels(micros, currency)
	for id: String in _cards:
		var info: Dictionary = labels.get(id, {})
		(_cards[id] as StoreProductCard).set_value_labels(bool(info.get("best", false)), int(info.get("bonus_pct", 0)))


## Service state → card state (also used by tests).
func card_state_for(id: String) -> StoreProductCard.CardState:
	if not IapCatalog.is_consumable(id) and _owns(id):
		return StoreProductCard.CardState.OWNED
	match _status(id):
		StoreBillingPort.PurchaseStatus.LAUNCHING:
			return StoreProductCard.CardState.IN_FLIGHT
		StoreBillingPort.PurchaseStatus.PAYMENT_PENDING:
			return StoreProductCard.CardState.PENDING
		StoreBillingPort.PurchaseStatus.SAVE_PENDING:
			return StoreProductCard.CardState.SAVING
	if is_available() and bool(_billing.can_purchase(id)) and not _price(id).is_empty():
		return StoreProductCard.CardState.AVAILABLE
	if id == IapCatalog.DOUGH_JAR and not DoughJar.can_break(_jar_amount()):
		return StoreProductCard.CardState.FILLING
	return StoreProductCard.CardState.BUSY


# --- Purchase flow -----------------------------------------------------------------------------------------------------

## Card / offer CTA: opens the purchase window (only if the service would allow the purchase now).
func _request(id: String) -> void:
	if not is_available() or not bool(_billing.can_purchase(id)) or _price(id).is_empty():
		refresh()
		return
	if _dialog.is_open():
		return
	_screen.hide_feedback()
	_dialog.open_confirm(id, _price(id))


## Integration (wave 4): the Home OfferSlot starter card opens the SAME confirm window as the Shop's own CTA (same checks;
## no purchase without the window).
func request_purchase(id: String) -> void:
	_request(id)


## BUY in the window (the window is already closed): at most ONE purchase call.
func _on_confirmed(id: String) -> void:
	if not is_available():
		_dialog.open_status(StorePurchaseDialog.Status.UNAVAILABLE)
		refresh()
		return
	if not _awaiting.is_empty() and _status(_awaiting) == StoreBillingPort.PurchaseStatus.LAUNCHING:
		return
	if not bool(_billing.can_purchase(id)):
		refresh()
		return
	_purchase_calls += 1
	if bool(_billing.purchase(id)):
		_awaiting = id
	else:
		_dialog.open_status(StorePurchaseDialog.Status.UNAVAILABLE)
	refresh()


func _on_purchase_updated(product_id: String, status: int) -> void:
	refresh()
	var mine: bool = product_id == _awaiting
	match status:
		StoreBillingPort.PurchaseStatus.LAUNCHING, StoreBillingPort.PurchaseStatus.IDLE:
			return
		StoreBillingPort.PurchaseStatus.GRANTED:
			if mine:
				_awaiting = ""
			_celebrate(product_id)
		StoreBillingPort.PurchaseStatus.SAVE_PENDING:
			if mine:
				_awaiting = ""
			if _screen.visible:
				AudioManager.play(&"ui_select")
				_screen.show_feedback(StoreText.t("SHOP_TOAST_PENDING"), UiTokens.GOLD, UiTokens.TEXT_ON_ACCENT,
					_card_node(product_id), 1.8)
		StoreBillingPort.PurchaseStatus.CANCELLED:
			if mine:
				_awaiting = ""
		_:
			if not mine:
				return
			_awaiting = ""
			var window: int = -1
			match status:
				StoreBillingPort.PurchaseStatus.PAYMENT_PENDING:
					window = StorePurchaseDialog.Status.PENDING
				StoreBillingPort.PurchaseStatus.SAVE_FAILED:
					window = StorePurchaseDialog.Status.SAVE_FAILED
				StoreBillingPort.PurchaseStatus.ALREADY_OWNED:
					window = StorePurchaseDialog.Status.OWNED
				StoreBillingPort.PurchaseStatus.UNAVAILABLE:
					window = StorePurchaseDialog.Status.UNAVAILABLE
				_:
					window = StorePurchaseDialog.Status.FAILED
			if _screen.visible:
				AudioManager.play(&"ui_invalid" if status != StoreBillingPort.PurchaseStatus.PAYMENT_PENDING else &"ui_select")
				_dialog.open_status(window)


func _celebrate(product_id: String) -> void:
	_screen.refresh_balance(true)
	if not _screen.visible:
		return
	AudioManager.play(&"ui_purchase")
	Haptics.medium()
	var card: Control = _card_node(product_id)
	if card != null and card.visible and card.has_method("celebrate"):
		card.celebrate()
	var product: Dictionary = IapCatalog.find(product_id)
	var message: String = StoreText.t("IAP_TOAST_POWERS")
	if product_id == IapCatalog.STARTER_PACK:
		message = StoreText.t("IAP_TOAST_STARTER")
	elif not String(product.get("entitlement", "")).is_empty():
		message = StoreText.t("IAP_TOAST_NO_ADS")
	elif int(product.get("dough", 0)) > 0:
		message = StoreText.t("IAP_TOAST_DOUGH").replace("%s", StoreText.amount(int(product["dough"])))
	elif product_id == IapCatalog.DOUGH_JAR:
		message = StoreText.t("IAP_TOAST_DOUGH").replace("%s", StoreText.amount(SaveManager.last_jar_break()))
	_screen.show_feedback(message, UiTokens.MINT, UiTokens.TEXT_ON_ACCENT, card if (card != null and card.visible)
		else null)


func _card_node(product_id: String) -> Control:
	if product_id == IapCatalog.STARTER_PACK:
		return _offer_card
	return _cards.get(product_id)


# --- Screen hooks --------------------------------------------------------------------------------------------------------

## Android BACK: an open store window closes first.
func handle_back() -> bool:
	if _dialog != null and _dialog.is_open():
		_dialog.close()
		return true
	return false


func is_dialog_open() -> bool:
	return _dialog != null and _dialog.is_open()


func relayout() -> void:
	if _dialog != null:
		_dialog.relayout()


func retranslate() -> void:
	if not _built:
		return
	for header: Control in [_offer_header, _dough_header, _ads_header, _packs_header]:
		(header.get_meta(&"title_label") as Label).text = StoreText.t(String(header.get_meta(&"store_key")))
	_categories.set_category_title(KEY_OFFER, StoreText.t("SHOP_CAT_OFFER"))
	_categories.set_category_title(KEY_DOUGH, StoreText.t("SHOP_CAT_DOUGH"))
	_categories.set_category_title(KEY_ADS, StoreText.t("SHOP_CAT_REMOVE_ADS"))
	for id: String in _cards:
		(_cards[id] as StoreProductCard).retranslate()
	refresh()


func section_header(key: StringName) -> Control:
	if not _built:
		return null
	match key:
		KEY_OFFER:
			return _offer_header
		KEY_DOUGH:
			return _dough_header
		KEY_ADS:
			return _ads_header
	return null


# --- Read (tests / shots) ------------------------------------------------------------------------------------------------

func card(id: String) -> StoreProductCard:
	return _cards.get(id)


func cards() -> Dictionary:
	return _cards


func offer_card() -> StarterPackCard:
	return _offer_card


func packs_header() -> Control:
	return _packs_header


func dialog() -> StorePurchaseDialog:
	return _dialog


func awaiting() -> String:
	return _awaiting


func purchase_calls() -> int:
	return _purchase_calls


## Every paid node the store created (flag-OFF proof: empty).
func paid_nodes() -> Array[Control]:
	var out: Array[Control] = []
	if not _built:
		return out
	for node: Control in [_offer_header, _offer_card, _offer_spacer, _packs_header, _packs_grid, _dough_header,
			_dough_grid, _dough_spacer, _ads_spacer, _ads_header, _dialog]:
		out.append(node)
	for id: String in _cards:
		out.append(_cards[id])
	return out
