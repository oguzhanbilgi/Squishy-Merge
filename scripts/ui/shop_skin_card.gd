class_name ShopSkinCard
extends Control
## Mağaza V3 koleksiyon parçası (Squishy; iç ad tarihsel "skin") ürün kartı (TASK/062 Phase 1A; M8.6-05 kartının
## yerine). Yirmi parça bu TEK bileşenden, rarity alt başlıkları altında 3 sütun ızgara.
##
##   ┌──────────────┐
##   │  ( Squishy ) │  GERÇEK owner sanatı (SkinSwatch), TAM renk, kilit rozeti YOK (TASK/062 Phase 1A.1 — Mağaza ürünü
##   │   Karabiber  │  gösterir; Koleksiyon ekranının kilit dili aynen), rarity renginde yumuşak hale · ad (Baloo)
##   │ [AL ● 150 ]  │  satılık: fiyat = satın alma CTA'sı (SquishyButton CURRENCY, küçük "AL") · sahip: TEK "✓ SAHİPSİN"
##   └──────────────┘  cipi, CTA YOK — satılık / sahip ayrımını fiyat ve sahiplik durumu verir, kilit değil
##
## Rarity dili kartın kenarında (etiket yok — rarity bölüm alt başlığında): Yaygın açık lavanta · Nadir okunur mavi ·
## Epik zengin mor + hafif hale · Efsanevi altın kalın kenar + altın hale + sessiz pırıltı (yalnız Efsanevi; her kart altına
## boğulmaz). Sahip olunan kart bir ton geri vanilya yüz. Durumlar `SkinEntry`'den (tek kaynak); kart yalnız
## `buy_requested` yayar, kayda YAZMAZ. TASK/044: "TAKILI" / takma dili YOK.

signal buy_requested(skin: SkinData)

enum State { LOCKED, OWNED }

## 3 sütun: 24 + 216 + 12 + 216 + 12 + 216 + 24 = 720. Yükseklik içerikten (`_sync_min`).
const WIDTH: float = 216.0
const PAD: float = 12.0
const STAGE_HEIGHT: float = 150.0
const PREVIEW_SIZE: float = 144.0
const GLOW_SIZE: float = 176.0
const NAME_SIZE: int = 21
## Store V4: translation anahtarı (`localization/store.csv`; "OWNED" / "SAHİPSİN").
const OWNED_TEXT: String = "SHOP_OWNED"
const WIGGLE_TIME: float = 0.22
const SPARKLE_ART: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
const GLOW_ALPHA: Dictionary = {
	SkinData.Rarity.COMMON: 0.16, SkinData.Rarity.RARE: 0.20,
	SkinData.Rarity.EPIC: 0.22, SkinData.Rarity.LEGENDARY: 0.28,
}
## Efsanevi pırıltıları: kart uzayı konum, kutu, faz — deterministik, yalnız sanat sahnesinde.
const LEGENDARY_SPARKLES: Array = [
	[Vector2(30.0, 30.0), 16.0, 0.0],
	[Vector2(186.0, 40.0), 12.0, 1.9],
	[Vector2(184.0, 132.0), 15.0, 3.6],
]

var _id: StringName = &""
var _skin: SkinData = null
var _state: State = State.LOCKED
var _affordable: bool = true
var _rarity: int = 0
var _halo: NinePatchRect
var _column: VBoxContainer
var _stage: Control
var _glow: NinePatchRect
var _swatch: SkinSwatch
var _name_label: Label
var _action: Control
var _buy: SquishyButton
var _owned_plate: PanelContainer
var _owned_label: Label
var _owned_icon: TextureRect
var _sparkles: Array[TextureRect] = []
var _wiggle: Tween


static func create(entry: SkinEntry) -> ShopSkinCard:
	var card := ShopSkinCard.new()
	card.setup(entry)
	return card


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Epik / Efsanevi halesi: kartın ARKASINDA (show_behind_parent), yalnız o rarity'lerde.
	_halo = UiKit.patch("popup_glow", Color(UiTokens.GOLD, 0.0))
	_halo.name = "Halo"
	_halo.show_behind_parent = true
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_halo.offset_left = -26.0
	_halo.offset_right = 26.0
	_halo.offset_top = -22.0
	_halo.offset_bottom = 28.0
	_halo.visible = false
	add_child(_halo)
	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.add_theme_constant_override("separation", UiTokens.SPACE_XS + 2)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.custom_minimum_size = Vector2(0.0, STAGE_HEIGHT)
	_column.add_child(_stage)
	# Rarity renginde çok düşük alfa radyal candy hale (kart düz krem okunmasın).
	_glow = UiKit.patch("popup_glow", Color(UiTokens.LAVENDER, 0.0))
	_glow.name = "Glow"
	_glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_glow.offset_left = -GLOW_SIZE * 0.5
	_glow.offset_right = GLOW_SIZE * 0.5
	_glow.offset_top = -GLOW_SIZE * 0.5
	_glow.offset_bottom = GLOW_SIZE * 0.5
	_stage.add_child(_glow)
	_swatch = SkinSwatch.new()
	_swatch.name = "Preview"
	_swatch.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_swatch.offset_left = -PREVIEW_SIZE * 0.5
	_swatch.offset_right = PREVIEW_SIZE * 0.5
	_swatch.offset_top = -PREVIEW_SIZE * 0.5
	_swatch.offset_bottom = PREVIEW_SIZE * 0.5
	_stage.add_child(_swatch)
	_name_label = UiType.v3_label("", UiType.V3_CARD_TITLE, false, HORIZONTAL_ALIGNMENT_CENTER, NAME_SIZE)
	_name_label.name = "Name"
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_column.add_child(_name_label)
	# Eylem yuvası: fiyat CTA'sı YA DA sahiplik cipi (aynı yükseklik — ızgara ritmi bozulmaz).
	_action = Control.new()
	_action.name = "Action"
	_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action.custom_minimum_size = Vector2(0.0, float(UiTokens.BUTTON_HEIGHT_COMPACT))
	_column.add_child(_action)
	_buy = SquishyButton.new("", SquishyButton.Kind.CURRENCY, SquishyButton.SizeClass.COMPACT)
	_buy.name = "Buy"
	_buy.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Butondan başlayan dikey sürükleme Mağaza'yı kaydırsın (M8.6-06.3): PASS; dokunuş tek `pressed` → buy_requested.
	_buy.set_scrollable(true)
	GestureGuard.on_pressed(_buy, func() -> void:
		if _skin != null:
			buy_requested.emit(_skin))
	_action.add_child(_buy)
	_owned_plate = PanelContainer.new()
	_owned_plate.name = "StatePlate"
	_owned_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate_box: StyleBoxFlat = UiKit.v3_box(UiTokens.MINT, float(UiTokens.RADIUS_CONTROL), Color.WHITE, 3)
	plate_box.content_margin_left = 14.0
	plate_box.content_margin_right = 16.0
	plate_box.content_margin_top = 4.0
	plate_box.content_margin_bottom = 6.0
	UiTokens.shadow_apply(plate_box, UiTokens.DEPTH_RESTING)
	_owned_plate.add_theme_stylebox_override("panel", plate_box)
	var owned_row := HBoxContainer.new()
	owned_row.alignment = BoxContainer.ALIGNMENT_CENTER
	owned_row.add_theme_constant_override("separation", UiTokens.SPACE_XS + 2)
	owned_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_owned_plate.add_child(owned_row)
	_owned_icon = UiKit.icon("check", 24, UiTokens.TEXT_ON_ACCENT)
	_owned_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	owned_row.add_child(_owned_icon)
	_owned_label = UiType.v3_label(StoreText.t(OWNED_TEXT), UiType.V3_BADGE, false, HORIZONTAL_ALIGNMENT_CENTER, 18)
	_owned_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT)
	owned_row.add_child(_owned_label)
	_owned_plate.visible = false
	_action.add_child(_owned_plate)
	_owned_plate.minimum_size_changed.connect(_layout_state_plate)
	_action.resized.connect(_layout_state_plate)
	for spec in LEGENDARY_SPARKLES:
		var spark := UiKit.art(SPARKLE_ART, float(spec[1]))
		spark.position = (spec[0] as Vector2) - Vector2(float(spec[1]), float(spec[1])) * 0.5
		spark.size = Vector2(float(spec[1]), float(spec[1]))
		spark.pivot_offset = spark.size * 0.5
		spark.visible = false
		add_child(spark)
		_sparkles.append(spark)
	_column.minimum_size_changed.connect(_sync_min)
	resized.connect(_place)
	_sync_min()


func setup(entry: SkinEntry) -> void:
	_id = entry.id
	_skin = entry.skin
	_rarity = int(entry.rarity)
	name = "SkinCard_%s" % String(_id)
	_name_label.text = entry.display_name
	var rarity_color: Color = UiTokens.rarity_color(_rarity)
	var glow_color: Color = rarity_color
	match _rarity:
		SkinData.Rarity.EPIC:
			_halo.self_modulate = Color(rarity_color, 0.30)
			_halo.visible = true
		SkinData.Rarity.LEGENDARY:
			_halo.self_modulate = Color(UiTokens.GOLD_BRIGHT, 0.55)
			_halo.visible = true
			glow_color = UiTokens.GOLD
		SkinData.Rarity.COMMON:
			_halo.visible = false
			glow_color = UiTokens.LAVENDER
		_:
			_halo.visible = false
	_glow.self_modulate = Color(glow_color, float(GLOW_ALPHA.get(_rarity, 0.16)))
	for spark in _sparkles:
		spark.visible = _rarity == SkinData.Rarity.LEGENDARY
	_buy.set_price(entry.price)
	_apply_entry(entry)


## Dil değişti: ad + SAHİPSİN + eylem kelimesi yeniden.
func retranslate() -> void:
	var entry: SkinEntry = SkinEntry.find(_id)
	if entry != null:
		_name_label.text = entry.display_name
	_owned_label.text = StoreText.t(OWNED_TEXT)
	refresh()


## Durumu kanonik modelden yeniden okur (`SkinEntry.find`), kayda yazmaz.
func refresh() -> void:
	var entry: SkinEntry = SkinEntry.find(_id)
	if entry != null:
		_apply_entry(entry)


func _apply_entry(entry: SkinEntry) -> void:
	_state = State.OWNED if entry.owned else State.LOCKED
	# Satılık parça da gerçek sanatıyla (owner kararı, M8.5-14) ve TASK/062 Phase 1A.1'den beri TAM renk, kilit rozeti
	# olmadan: Mağaza kartı ürünü gösterir (sanatın yüzü kapanmaz). Önizleme kopyası "sahip" çizilir — YALNIZ bu yerel
	# SkinEntry kopyası; kayıt, kartın durumu ve Koleksiyon ekranının kilit dili DEĞİŞMEZ.
	var preview: SkinEntry = SkinEntry.for_skin(entry.skin) if entry.skin != null else entry
	if preview != entry:
		preview.owned = true
	_swatch.setup(preview, true)
	_buy.set_price(entry.price)
	_buy.visible = _state == State.LOCKED
	_owned_plate.visible = _state == State.OWNED
	_layout_state_plate()
	set_affordable(entry.can_afford() if _state == State.LOCKED else true)
	queue_redraw()


## Hamur yetiyor mu: nane "AL ● 150" ↔ INSUFFICIENT (dokunulabilir; yalnız "● 150", "AL" yok).
func set_affordable(affordable: bool) -> void:
	_affordable = affordable
	_buy.set_state(SquishyButton.State.NORMAL if affordable else SquishyButton.State.INSUFFICIENT)
	_buy.set_lead(ShopPowerCard.buy_word_label() if (affordable and _state == State.LOCKED) else "")


## Hamur yetmedi: kısa sallanma.
func reject() -> void:
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	pivot_offset = size * 0.5
	rotation = 0.0
	_wiggle = create_tween()
	_wiggle.tween_property(self, "rotation", deg_to_rad(-2.2), WIGGLE_TIME * 0.25)
	_wiggle.tween_property(self, "rotation", deg_to_rad(2.2), WIGGLE_TIME * 0.5)
	_wiggle.tween_property(self, "rotation", 0.0, WIGGLE_TIME * 0.25)


## KALICI satın alma (PURCHASED): sahiplik cipi gelir, kart pop, Squishy pop.
func celebrate() -> void:
	refresh()
	UiMotion.pop(self, 1.04)
	UiMotion.pop(_swatch, 1.12)
	UiMotion.pop(_owned_plate, 1.15)


## Efsanevi pırıltıları (ekran `_process`'inden; sinüs, RNG yok).
func tick_sparkles(time: float) -> void:
	if _rarity != SkinData.Rarity.LEGENDARY:
		return
	for i in _sparkles.size():
		var phase: float = float(LEGENDARY_SPARKLES[i][2])
		var twinkle: float = 0.35 + 0.55 * (0.5 + 0.5 * sin(TAU * time / 2.6 + phase))
		_sparkles[i].modulate.a = twinkle
		_sparkles[i].scale = Vector2.ONE * (0.75 + 0.35 * twinkle)


# --- Yerleşim / çizim ----------------------------------------------------------------

func _sync_min() -> void:
	var inner: Vector2 = _column.get_combined_minimum_size()
	custom_minimum_size = Vector2(WIDTH, ceilf(inner.y + PAD * 2.0 + UiTokens.LIP_CARD))
	_place()


func _place() -> void:
	_column.position = Vector2(PAD, PAD)
	_column.size = Vector2(maxf(size.x - PAD * 2.0, 0.0), maxf(size.y - PAD * 2.0 - UiTokens.LIP_CARD, 0.0))


## SAHİPSİN cipi eylem yuvasında ortalanır (içerik genişliğine göre).
func _layout_state_plate() -> void:
	if _owned_plate == null or _action == null:
		return
	var min: Vector2 = _owned_plate.get_combined_minimum_size()
	var w: float = minf(maxf(min.x, 140.0), maxf(_action.size.x, min.x))
	var h: float = maxf(min.y, 44.0)
	_owned_plate.position = Vector2((_action.size.x - w) * 0.5, (_action.size.y - h) * 0.5 - 2.0)
	_owned_plate.size = Vector2(w, h)


func rim_color() -> Color:
	match _rarity:
		SkinData.Rarity.RARE:
			return UiTokens.RARITY_RARE.lerp(Color.WHITE, 0.25)
		SkinData.Rarity.EPIC:
			return UiTokens.RARITY_EPIC.lerp(Color.WHITE, 0.22)
		SkinData.Rarity.LEGENDARY:
			return UiTokens.GOLD
	return UiTokens.LAVENDER_LIGHT


func _draw() -> void:
	var owned: bool = _state == State.OWNED
	var face: Color = UiTokens.SURFACE_NEUTRAL if owned else UiTokens.SURFACE_ELEVATED
	if _rarity == SkinData.Rarity.LEGENDARY and not owned:
		face = UiTokens.SURFACE_ELEVATED.lerp(UiTokens.GOLD_BRIGHT, 0.10)
	var rim_w: float = float(UiTokens.BORDER_PREMIUM) if _rarity == SkinData.Rarity.LEGENDARY \
		else float(UiTokens.BORDER_STANDARD)
	UiKit.draw_candy(self, Rect2(Vector2.ZERO, size), face, UiTokens.SURFACE_NEUTRAL_DEEP, UiTokens.RADIUS_FEATURE - 4.0,
		UiTokens.LIP_CARD, UiTokens.LIP_CARD, UiTokens.DEPTH_ELEVATED, rim_color(), rim_w, UiTokens.GLOSS_ALPHA * 0.5, 0.20)


# --- Okuma (test / ekran) ------------------------------------------------------------

func skin_id() -> StringName:
	return _id


func skin() -> SkinData:
	return _skin


func state() -> State:
	return _state


func is_owned() -> bool:
	return _state != State.LOCKED


func is_affordable() -> bool:
	return _affordable


func rarity() -> int:
	return _rarity


func buy_button() -> SquishyButton:
	return _buy


func state_plate() -> PanelContainer:
	return _owned_plate


func state_text() -> String:
	return _owned_label.text if _owned_plate.visible else ""


## Fiyat CTA'sının rakamı ("150"; Hamur ikonu CTA'da).
func price_text() -> String:
	return _buy.price_text()


## Fiyat CTA'sının eylem kelimesi ("AL"; Hamur yetmezken ya da sahipken "").
func buy_word_text() -> String:
	return _buy.lead_text() if _buy.visible else ""


func name_text() -> String:
	return _name_label.text


func name_label() -> Label:
	return _name_label


func swatch() -> SkinSwatch:
	return _swatch


func halo() -> Control:
	return _halo


func glow() -> Control:
	return _glow


func sparkles() -> Array[TextureRect]:
	return _sparkles
