class_name ShopPowerCard
extends Control
## Mağaza V3 güç ürün kartı (TASK/062 Phase 1A; M8.6-05 kartının yerine). Dört tüketilebilir güç (Bomba / Büyütücü /
## Sarsıntı / Temizleyici) bu TEK bileşenden. Squishy UI System V3 dili (TASK/060 güç madalyonu + refill penceresi):
##
##   ┌───────────────────┐
##   │   ( güç sanatı ) ③ │  büyük owner sanatı vurgu renginde candy kuyuda; stok YALNIZ rakam (lacivert kabarcık;
##   │       BOMBA       │  0'da da AYNI lacivert — stok 0 "satın alınamaz" DEMEK DEĞİL) — "Stok ×N" / "x3" YOK
##   │   [ AL ● 120   ]  │  fiyat = satın alma CTA'sı (SquishyButton CURRENCY: küçük "AL" + Hamur ikonu + rakam; Hamur
##   │                   │  yetmezken yalnız ikon + mercan rakam), "Hamur" kelimesi YOK
##   └───────────────────┘
##
## Krem V3 yüzey (yükseltilmiş kart derinliği, ince lavanta halka) — çerçeve içinde çerçeve yok. Mekanik açıklama kartta
## DEĞİL: onay penceresinde tek satır (`purpose`). Durumlar: Hamur yetiyor → nane CTA; yetmiyor → INSUFFICIENT (krem yüz,
## mercan fiyat; DOKUNULABİLİR — ekran kısa geri bildirim verir, `disabled` DEĞİL); başarı → `celebrate` (kart pop + stok
## kabarcığı pop + nane parıltı + birkaç yıldız). Ekonomi burada YOK: fiyat `PowerUpEconomy.price`, stok `SaveManager.
## powerup_count`, karar `PowerUpEconomy.can_afford`; kart yalnız `buy_requested` yayar, kayda YAZMAZ.

signal buy_requested(type: PowerUp.Type)

## 2 sütun ızgarada kart: genişlik sabit (24 + 328 + 16 + 328 + 24 = 720), yükseklik içerikten (`_sync_min`).
const WIDTH: float = 328.0
const PAD: float = 16.0
const WELL_SIZE: float = 150.0
## Owner güç sanatı kuyunun içinde (TASK/060 madalyonunda 92/112 oranı; burada kartın odak noktası).
const WELL_ART_SIZE: float = 124.0
const STOCK_SIZE: float = 58.0
const STOCK_TEXT: int = 32
const NAME_SIZE: int = 26
const WIGGLE_TIME: float = 0.22
const FLASH_TIME: float = 0.5
const SPARKLE_ART: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
## Mağaza fiyat CTA'larının küçük eylem kelimesi (TASK/062 Phase 1A.1, Varyant B — owner görsel kararına açık). Parça
## kartı da bunu kullanır. Yalnız Hamur yetiyorken görünür. Çekim aracı A/B karşılaştırması için boşaltabilir (static).
## Store V4: translation anahtarı (`localization/store.csv`; "BUY" / "AL"); `buy_word` boşsa kelime yok.
const BUY_WORD: String = "SHOP_BUY_WORD"
static var buy_word: String = BUY_WORD
## Gücün ne yaptığı — GERÇEK mekanik (PowerUpController / GameBoard), onay penceresinde tek satır: Bomba seçilen tek
## dumpling'i yok eder; Büyütücü seçileni bir üst tier'a çıkarır (tier 8 hariç); Sarsıntı bütün canlı parçalara impulse
## uygular; Temizleyici tier 1..CLEAR_SMALL_MAX_TIER parçaları kaldırır. Metinler `localization/store.csv` anahtarları.
const PURPOSES: Dictionary = {
	PowerUp.Type.BOMB: "SHOP_POWER_PURPOSE_BOMB",
	PowerUp.Type.UPGRADE: "SHOP_POWER_PURPOSE_UPGRADE",
	PowerUp.Type.SHAKE: "SHOP_POWER_PURPOSE_SHAKE",
	PowerUp.Type.CLEAR_SMALL: "SHOP_POWER_PURPOSE_CLEAR",
}

var _type: PowerUp.Type = PowerUp.Type.BOMB
var _affordable: bool = true
var _column: VBoxContainer
var _well_holder: Control
var _well: Control
var _stock_bubble: Control
var _stock_label: Label
var _stock: int = 0
var _flash: float = 0.0
var _name_label: Label
var _buy: SquishyButton
var _wiggle: Tween
var _flash_tween: Tween


static func create(type: PowerUp.Type) -> ShopPowerCard:
	var card := ShopPowerCard.new()
	card.setup(type)
	return card


## Kısa mekanik açıklama (onay penceresi). Temizleyici'nin boy sınırı kuraldan (sabit) gelir — metin sayı uydurmaz.
static func purpose(type: PowerUp.Type) -> String:
	var key: String = String(PURPOSES.get(type, ""))
	if key.is_empty():
		return ""
	if type == PowerUp.Type.CLEAR_SMALL:
		return StoreText.pattern(key, "%d") % PowerUp.CLEAR_SMALL_MAX_TIER
	return StoreText.t(key)


## Fiyat CTA'sının küçük eylem kelimesi, çevrilmiş ("" = kelime yok; A/B çekiminde boşaltılır).
static func buy_word_label() -> String:
	return StoreText.t(buy_word) if not buy_word.is_empty() else ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column = VBoxContainer.new()
	_column.name = "Column"
	_column.alignment = BoxContainer.ALIGNMENT_BEGIN
	_column.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_well_holder = Control.new()
	_well_holder.name = "WellHolder"
	_well_holder.custom_minimum_size = Vector2(WELL_SIZE, WELL_SIZE + 6.0)
	_well_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_well_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_well_holder)
	_well = UiKit.candy_well(null, UiTokens.CYAN, WELL_SIZE, WELL_ART_SIZE)
	_well.name = "Well"
	_well_holder.add_child(_well)
	# Stok kabarcığı: kuyunun sağ üst omzunda (gameplay madalyonu / refill penceresiyle aynı yer ve dil).
	_stock_bubble = Control.new()
	_stock_bubble.name = "Stock"
	_stock_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stock_bubble.size = Vector2(STOCK_SIZE, STOCK_SIZE)
	_stock_bubble.position = Vector2(WELL_SIZE - STOCK_SIZE * 0.62, -STOCK_SIZE * 0.06)
	_stock_bubble.pivot_offset = Vector2(STOCK_SIZE, STOCK_SIZE) * 0.5
	_stock_bubble.draw.connect(_draw_stock)
	_well_holder.add_child(_stock_bubble)
	_stock_label = UiType.v3_label("0", UiType.V3_BUTTON, true, HORIZONTAL_ALIGNMENT_CENTER, STOCK_TEXT)
	_stock_label.name = "Count"
	_stock_label.position = Vector2(0.0, -3.0)
	_stock_label.size = Vector2(STOCK_SIZE, STOCK_SIZE)
	_stock_bubble.add_child(_stock_label)
	_name_label = UiType.v3_label("", UiType.V3_CARD_TITLE, false, HORIZONTAL_ALIGNMENT_CENTER, NAME_SIZE)
	_name_label.name = "Name"
	_column.add_child(_name_label)
	# NORMAL boy (84 = TOUCH_TARGET): fiyat 26 px + 36 px Hamur ikonu — kartın büyük sanatıyla dengeli, okunur fiyat.
	_buy = SquishyButton.new("", SquishyButton.Kind.CURRENCY, SquishyButton.SizeClass.NORMAL)
	_buy.name = "Buy"
	_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Butondan başlayan dikey sürükleme Mağaza'yı kaydırsın (M8.6-06.3: PASS + kaydırma başlayınca basış görseli
	# bırakılır — SquishyButton kendi NOTIFICATION_SCROLL_BEGIN'inde); dokunuş yine tek `pressed` → buy_requested.
	_buy.set_scrollable(true)
	GestureGuard.on_pressed(_buy, func() -> void: buy_requested.emit(_type))
	_column.add_child(_buy)
	_column.minimum_size_changed.connect(_sync_min)
	resized.connect(_place)
	_sync_min()


func setup(type: PowerUp.Type) -> void:
	_type = type
	name = "PowerCard_%s" % PowerUp.save_key(type)
	(_well.get_meta(&"art") as TextureRect).texture = PowerUp.icon(type)
	UiKit.set_candy_well_accent(_well, PowerUp.accent(type))
	_name_label.text = UiType.upper_tr(PowerUp.display_name(type))
	_buy.set_price(PowerUpEconomy.price(type))
	refresh()


## Dil değişti: ad + eylem kelimesi yeniden.
func retranslate() -> void:
	_name_label.text = UiType.upper_tr(PowerUp.display_name(_type))
	refresh()


## Stok ve Hamur durumunu kanonik modelden yeniden okur (kayda yazmaz).
func refresh() -> void:
	_stock = SaveManager.powerup_count(_type)
	_stock_label.text = str(_stock)
	# Stok 0 da aynı lacivert aile + net beyaz rakam (TASK/062 Phase 1A.1): gri / soluk "pasif" görünümü YOK — satın
	# alınabilirlik yalnız Hamur'dan (fiyat CTA'sı).
	_stock_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	_stock_bubble.queue_redraw()
	set_affordable(PowerUpEconomy.can_afford(_type))


## Hamur yetiyor mu: nane fiyat CTA'sı ("AL ● 120") ↔ INSUFFICIENT (dokunulabilir soluk, yalnız "● 120" — "AL" yanlış
## beklenti yaratmasın; gerçek pasif DEĞİL).
func set_affordable(affordable: bool) -> void:
	_affordable = affordable
	_buy.set_state(SquishyButton.State.NORMAL if affordable else SquishyButton.State.INSUFFICIENT)
	_buy.set_lead(buy_word_label() if affordable else "")


## Hamur yetmedi: kart kısa sallanır (kilitli harita düğümüyle aynı dil).
func reject() -> void:
	if _wiggle != null and _wiggle.is_valid():
		_wiggle.kill()
	pivot_offset = size * 0.5
	rotation = 0.0
	_wiggle = create_tween()
	_wiggle.tween_property(self, "rotation", deg_to_rad(-2.2), WIGGLE_TIME * 0.25)
	_wiggle.tween_property(self, "rotation", deg_to_rad(2.2), WIGGLE_TIME * 0.5)
	_wiggle.tween_property(self, "rotation", 0.0, WIGGLE_TIME * 0.25)


## KALICI satın alma (PURCHASED): kart pop + stok kabarcığı pop + nane parıltı (yeni sayı) + kuyudan yükselen birkaç yıldız
## (UI-yerel, RNG yok — sabit açılar). PENDING / SAVE_FAILED'de çağrılmaz (ekran yalnız durumu tazeler).
func celebrate() -> void:
	refresh()
	UiMotion.pop(self, 1.04)
	UiMotion.pop(_stock_bubble, 1.3)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(value: float) -> void:
		_flash = value
		_stock_bubble.queue_redraw(), 1.0, 0.0, FLASH_TIME)
	var origin: Vector2 = _well_holder.position + _column.position + Vector2(WELL_SIZE * 0.5, WELL_SIZE * 0.42)
	for i in 5:
		var angle: float = -PI * 0.5 + (float(i) - 2.0) * 0.55
		var spark := UiKit.art(SPARKLE_ART, 20.0)
		spark.modulate = Color(1.0, 0.92, 0.6, 1.0)
		spark.position = origin - Vector2(10.0, 10.0)
		spark.pivot_offset = Vector2(10.0, 10.0)
		spark.scale = Vector2(0.4, 0.4)
		add_child(spark)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "position", spark.position + Vector2(cos(angle), sin(angle)) * 82.0, 0.42) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "scale", Vector2(1.0, 1.0), 0.2)
		tween.tween_property(spark, "modulate:a", 0.0, 0.3).set_delay(0.16)
		tween.chain().tween_callback(spark.queue_free)


# --- Yerleşim / çizim ----------------------------------------------------------------

func _sync_min() -> void:
	var inner: Vector2 = _column.get_combined_minimum_size()
	custom_minimum_size = Vector2(WIDTH, ceilf(inner.y + PAD * 2.0 + UiTokens.LIP_CARD))
	_place()


func _place() -> void:
	_column.position = Vector2(PAD, PAD)
	_column.size = Vector2(maxf(size.x - PAD * 2.0, 0.0), maxf(size.y - PAD * 2.0 - UiTokens.LIP_CARD, 0.0))


func _draw() -> void:
	UiKit.draw_candy(self, Rect2(Vector2.ZERO, size), UiTokens.SURFACE_ELEVATED, UiTokens.SURFACE_NEUTRAL_DEEP,
		UiTokens.RADIUS_FEATURE, UiTokens.LIP_CARD, UiTokens.LIP_CARD, UiTokens.DEPTH_ELEVATED, UiTokens.LAVENDER_LIGHT,
		float(UiTokens.BORDER_STANDARD), UiTokens.GLOSS_ALPHA * 0.55, 0.22)


func _draw_stock() -> void:
	var color: Color = stock_fill_color()
	UiKit.draw_candy_circle(_stock_bubble, Vector2(STOCK_SIZE, STOCK_SIZE) * 0.5 - Vector2(0.0, 1.0), STOCK_SIZE - 4.0,
		color, color.darkened(0.35), 4.0, 4.0, UiTokens.DEPTH_RESTING, Color.WHITE, 3.5, 0.24)


# --- Okuma (test / ekran) ------------------------------------------------------------

func type() -> PowerUp.Type:
	return _type


func is_affordable() -> bool:
	return _affordable


func buy_button() -> SquishyButton:
	return _buy


## Stok rozeti metni: YALNIZ rakam ("3").
func stock_text() -> String:
	return _stock_label.text


## Fiyat CTA'sının rakamı ("120"; Hamur ikonu CTA'da, "Hamur" kelimesi yok).
func price_text() -> String:
	return _buy.price_text()


## Fiyat CTA'sının eylem kelimesi ("AL"; Hamur yetmezken "").
func buy_word_text() -> String:
	return _buy.lead_text()


func name_text() -> String:
	return _name_label.text


func name_label() -> Label:
	return _name_label


func well() -> Control:
	return _well


func stock_badge() -> Control:
	return _stock_bubble


## Stok kabarcığının dolgusu: her stokta (0 dahil) aynı lacivert; yalnız kutlama parıltısında nane-altına kayar.
func stock_fill_color() -> Color:
	var color: Color = UiTokens.NAVY_PURPLE
	if _flash > 0.0:
		color = color.lerp(UiTokens.ROLE_REWARD_DEEP, _flash)
	return color
