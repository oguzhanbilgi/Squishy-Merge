extends CanvasLayer
## Mağaza V3 (TASK/062 Phase 1A — GAME_DESIGN §5.6 koleksiyon parçaları, §5.7 güçler). Dikey bir oyun mağazası, ayar
## listesi DEĞİL; Squishy UI System V3 dili, TEXT-LIGHT / ICON-FIRST (UI_VISUAL_SYSTEM §29):
##
##   ÜST      `ScreenTopBar` (sabit): pembe "MAĞAZA" kurdelesi · Hamur pill'i ("+" YOK, geri oku YOK — TASK/057).
##   KATEGORİ `ShopCategoryBar` (sabit, üst satırın altında): ÜCRETSİZ · GÜÇLER · KOLEKSİYON — dokununca bölüme kayar,
##            seçili cip kaydırmayı izler; yeni sahne / ikinci Mağaza yok.
##   İÇERİK   gerçek ScrollContainer (sabit bölgenin ALTINDAN kayar, koyu haze ile solar); bölümler hafif ortalı
##            işaretlerle ayrılır (ince çizgi · küçük başlık · ince çizgi — TASK/062 Phase 1A.1: kategori cipinin büyük
##            plaka tekrarı DEĞİL; kaydırma hedefi ve seçili cip yine bu işaretler):
##              ÜCRETSİZ   tek GÜNLÜK özellik kartı (sandık sanatı + durum cipi + "!" + AÇ → `daily_rewards_requested` →
##                         Main AYNI GÜNLÜK ÖDÜLLER penceresini açar; kart ödül VERMEZ; onboarding bitmeden gizli)
##              GÜÇLER     2×2 `ShopPowerCard` (büyük sanat · stok yalnız rakam · fiyat = CTA)
##              KOLEKSİYON "N/20" + rarity alt başlıkları (YAYGIN 5/8 …) + 3 sütun `ShopSkinCard`
##            altta rahat pay (+ cihaz alt güvenli alanı + banner yuvası + küresel gezinme kabuğu payı).
##   ZEMİN    candy-night dünya (ShellBackdrop) Home ayarında + kenar vignette.
##
## Oyun içi para birimi Hamur. Ödüllü güç refill'i Mağaza'da YOK (TASK/060: yalnız oyunda, stok 0). Hamur fiyatları burada
## hardcode DEĞİL: güçler `PowerUpEconomy.DOUGH_PRICES`, parçalar `Shop.PRICES`.
##
## STORE V4 (release sprint, owner 2026-10-20 — 8 gerçek para ürünü, `IapCatalog`): ücretli yarı `ShopStore` çocuğunda
## (ÖZEL TEKLİF · güç paketleri · HAMUR · REKLAMLARI KALDIR). Main `set_billing(service)` ile sözleşme yüzeyli servisi verir
## (IAP_CONTRACT §2). Servis yok / mağaza kullanılamıyor (bayrak KAPALI, bağlantı yok, Play fiyatı yok) → ücretli düğüm ve
## kategori cipi HİÇ kurulmaz: Mağaza onaylı Shop V3'ün AYNISI (sözleşme §3). Metinler `localization/store.csv`
## anahtarlarından (`StoreText.t`; İngilizce önce, Türkçe ikinci); dil değişince `NOTIFICATION_TRANSLATION_CHANGED` ile
## yeniden yazılır.
##
## Satın alma: kart fiyat CTA'sı → V3 onay penceresi (`UiKit.confirm_shell`: büyük sanat, kısa mekanik, stok n → n+1,
## fiyat, bakiye önce → sonra, SATIN AL / VAZGEÇ / X) → KANONİK tek transaction (`PowerUpEconomy.purchase_checked` /
## `Shop.purchase_checked` → SaveManager) → sonuç SINIFINA göre geri bildirim: PURCHASED kutlanır (kart pop + stok +
## parıltı + kısa plaka + ses + titreşim); PENDING "KAYIT BEKLİYOR" (kutlama yok); SAVE_FAILED "KAYDEDİLEMEDİ" (işlem geri
## alındı, sahte başarı yok); yetmiyor → "HAMUR YETMİYOR". Bu dosya Hamur'a / kayda doğrudan DOKUNMAZ. Onay açılış /
## kapanışında Main 300 ms parmak yatışması kurar (`overlay_changed`).

## GÜNLÜK kartı → Main pencereyi açar. Kart ödül VERMEZ, kayda yazmaz; durumu yalnız `DailyRewards.state()`'ten okur.
signal daily_rewards_requested
## TASK/057: ekran içi pencere (onay) açıldı / kapandı — Main gezinme kabuğunu gizler / gösterir + parmak yatışması.
signal overlay_changed

## Metinler: `localization/store.csv` anahtarları (Store V4).
const TITLE: String = "SHOP_TITLE"
const SIDE_MARGIN: float = 24.0
const POWER_COLUMN_GAP: float = 16.0
const POWER_ROW_GAP: float = 16.0
const SKIN_COLUMN_GAP: float = 12.0
const SKIN_ROW_GAP: float = 14.0
const SKIN_COLUMNS: int = 3
## Kategori çubuğu: üst satırın altında bu kadar boşlukla; altında düz bant biraz devam eder, sonra HAZE_FADE'de solar.
const CATEGORY_GAP_TOP: float = 8.0
const CATEGORY_BAND_BELOW: float = 6.0
const HAZE_FADE: float = 30.0
const SECTION_GAP: float = 12.0
const SECTION_SPACER: float = 14.0
const BOTTOM_PADDING: float = 64.0
const ENTRY_TIME: float = 0.18
const SCROLL_TIME: float = 0.32
const TOAST_BOTTOM: float = 150.0
const TOAST_CARD_GAP: float = 12.0
const TOAST_RISE: float = 34.0
const TOAST_TIME: float = 1.1
const TOAST_TIME_LONG: float = 1.8
## Onay penceresi ürün sunumu: alan, güç kuyusu / sanatı, parça kuyusu / önizlemesi.
const CONFIRM_ART_HEIGHT: float = 184.0
const CONFIRM_POWER_WELL: float = 164.0
const CONFIRM_POWER_ART: float = 134.0
const CONFIRM_SKIN_WELL: float = 164.0
const CONFIRM_SKIN_PREVIEW: float = 178.0
const CONFIRM_BUBBLE: float = 44.0
## Kategori anahtarları (bölüm sırası).
const CATEGORY_FREE: StringName = &"free"
const CATEGORY_POWERS: StringName = &"powers"
const CATEGORY_COLLECTION: StringName = &"collection"
const FREE_TITLE: String = "SHOP_CAT_FREE"
const POWERS_TITLE: String = "SHOP_CAT_POWERS"
const SKINS_TITLE: String = "SHOP_CAT_COLLECTION"
## GÜNLÜK kartı (M8.9-02 → V3): tek kelime + durum cipi + AÇ.
const DAILY_TITLE: String = "SHOP_DAILY_TITLE"
const DAILY_BUTTON: String = "SHOP_DAILY_OPEN"
## Onay ve geri bildirim metinleri (satın alma / hata metni açık kalır — §29).
const CONFIRM_BUY: String = "SHOP_BUY"
const CONFIRM_CANCEL: String = "SHOP_CANCEL"
const SKIN_PURPOSE: String = "SHOP_SKIN_PURPOSE"
const STOCK_WORD: String = "SHOP_STOCK"
const BALANCE_WORD: String = "SHOP_BALANCE"
const TOAST_POWER_DONE: String = "SHOP_TOAST_POWER_DONE"
const TOAST_SKIN_DONE: String = "SHOP_TOAST_SKIN_DONE"
const TOAST_PENDING: String = "SHOP_TOAST_PENDING"
const TOAST_FAILED: String = "SHOP_TOAST_FAILED"
const TOAST_SHORT: String = "SHOP_TOAST_SHORT"
const TOAST_SHORT_LATE: String = "SHOP_TOAST_SHORT_LATE"
const TOAST_UNAVAILABLE: String = "SHOP_TOAST_UNAVAILABLE"
## GÜNLÜK durum cipi metinleri — çevrilmiş (dil anında); `_LEFT` "%d" yer tutuculu (çeviri yer tutucusuzsa yalnız sayı).
var DAILY_STATUS_READY: String:
	get:
		return StoreText.t("SHOP_DAILY_READY")
var DAILY_STATUS_LEFT: String:
	get:
		return StoreText.pattern("SHOP_DAILY_LEFT", "%d")
var DAILY_STATUS_DONE: String:
	get:
		return StoreText.t("SHOP_DAILY_DONE")
const CHEST_ART: Texture2D = preload("res://assets/visual/ui/chest_closed.png")
const DOUGH_ART: Texture2D = preload("res://assets/visual/ui/icon_dough.png")
const POWERS_ART: Texture2D = preload("res://assets/visual/ui/power_bomb.png")
## Kategori çipinin Squishy sanatı: kanonik (Sade) koleksiyon parçasının final önizlemesi.
const COLLECTION_ART_ID: StringName = &"common_01"

var _bar: ScreenTopBar
var _header_block: Control
var _categories: ShopCategoryBar
var _free_header: HBoxContainer
var _daily_card: FeatureCard
var _free_spacer: Control
var _powers_header: HBoxContainer
var _collection_header: HBoxContainer
var _collection_count: Label
var _daily_status: String = ""
var _power_cards: Array[ShopPowerCard] = []
var _skin_cards: Array[ShopSkinCard] = []
var _rarity_headers: Dictionary = {}
var _rarity_counts: Dictionary = {}
var _skin_grids: Dictionary = {}
## Kart kimliği -> kart: "power_<tip>" ve parça id (String). Testler ve satın alma sonrası pop için.
var _cards: Dictionary = {}
var _pending_skin: SkinData = null
## Onay bekleyen güç tipi, ya da -1.
var _pending_power: int = -1
var _frame: Control
var _confirm_art: Control
var _confirm_ribbon_label: Label
var _confirm_detail: Label
var _confirm_stock_row: HBoxContainer
var _confirm_stock_from: Label
var _confirm_stock_to: Label
var _confirm_price: Label
var _confirm_balance: Label
var _confirm_yes: SquishyButton
var _confirm_no: SquishyButton
var _confirm_stock_word: Label
var _confirm_balance_word: Label
## Store V4: gerçek para yarısı (ücretli bölümler yalnız mağaza kullanılabilirken kurulur).
var _store: ShopStore
var _toast: Control
var _toast_plate: PanelContainer
var _toast_label: Label
var _time: float = 0.0
var _entry_tween: Tween
var _scroll_tween: Tween
## Programatik (kategori) kaydırması sürerken seçili cip kaydırmayı İZLEMEZ (hedef seçili kalır).
var _category_lock: bool = false
## Son satın almanın sonucu (SaveManager.PurchaseResult; testler / çekim aracı). -1 = henüz yok.
var _last_result: int = -1
## Test kancası: cihaz üst güvenli payı (A36 punch-hole) masaüstünde okunamaz; negatif = gerçek değeri kullan.
var _safe_top_override: float = -1.0
## TASK/057: küresel gezinme kabuğunun alt payı (Main `set_nav_inset`); kabuksuz 0.
var _nav_inset: float = 0.0

@onready var _root: Control = $Root
@onready var _backdrop: Control = $Root/Backdrop
@onready var _vignette: TextureRect = $Root/Vignette
@onready var _scroll: ScrollContainer = $Root/Scroll
@onready var _margin: MarginContainer = $Root/Scroll/Margin
@onready var _content: VBoxContainer = $Root/Scroll/Margin/Content
@onready var _haze: TextureRect = $Root/Haze
@onready var _confirm: Control = $Confirm
@onready var _confirm_dim: ColorRect = $Confirm/Dim
@onready var _confirm_anchor: CenterContainer = $Confirm/Anchor


func _ready() -> void:
	# TASK/062 Phase 1A.3 (A36): dışa aktarılmış derlemede export, `Backdrop` örneğine `anchors_preset = 0` geçersiz kılması
	# yazıyor; alt sahne kökü export'ta `layout_mode = 3` taşıdığı için bu ön ayar UYGULANIYOR → çapalar 0, boyut 0, gece
	# kasabası hiç çizilmiyor (cihazda düz gri = varsayılan temizleme rengi). Editörde / masaüstünde kaynak .tscn yüklendiği
	# için görülmez. Çapalar burada açıkça kurulur (TASK/046.1 yaş ekranıyla aynı düzeltme).
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tune_backdrop()
	_vignette.texture = _radial_vignette()
	_haze.texture = _band_gradient(Color(UiTokens.WORLD_INDIGO, 0.94), Color(UiTokens.WORLD_INDIGO, 0.0))
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Sabit bölge (üst satır + kategori çubuğu + düz bant) dokunuşu YUTAR: içerik bu bölgenin altından kayar; cipler
	# arası / üstündeki boşluğa dokunuş alttaki görünmeyen karta (CTA'ya) düşmesin. Haze'in üstünde, ciplerin altında.
	_header_block = Control.new()
	_header_block.name = "HeaderBlock"
	_header_block.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_header_block)
	_build_categories()
	_bar = ScreenTopBar.new(_t(TITLE), false)
	# TASK/057 Tur 2: üst satırda geri oku yok — Ana Sayfa'ya dönüş küresel gezinme kabuğunda + Android GERİ.
	_root.add_child(_bar)
	_build_content()
	_build_confirm()
	_build_toast()
	# Store V4: ücretli yarı (görsel düğüm YOK — bölümler yalnız mağaza kullanılabilir olunca kurulur).
	_store = ShopStore.new()
	_store.setup(self, _content, _categories)
	_store.overlay_changed.connect(func() -> void: overlay_changed.emit())
	add_child(_store)
	_confirm.visibility_changed.connect(func() -> void: overlay_changed.emit())
	_root.resized.connect(_layout)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _sync_category())
	# Bölüm görünürlüğü / yerleşim değişince (ör. ÜCRETSİZ açıldı) seçili cip yeniden hesaplanır.
	_content.sort_children.connect(_sync_category)
	# Oyuncu programatik kaydırmayı parmakla keserse kaydırma ona geçer, cip yeniden kaydırmayı izler.
	_scroll.scroll_started.connect(_stop_scroll_tween)
	visibility_changed.connect(func() -> void:
		set_process(visible)
		if visible:
			_layout()
			_play_entry.call_deferred()
		else:
			_hide_toast())
	set_process(visible)
	_layout()
	refresh()


# --- Kurulum ------------------------------------------------------------------

## Kabuk zemini Mağaza'da Home ayarında: gece kasabası görünür, karartma azalır, alt solma kalır.
func _tune_backdrop() -> void:
	var night: CanvasItem = _backdrop.get_node_or_null("Night")
	if night != null:
		night.modulate = Color(0.80, 0.78, 0.94, 1.0)
	var scrim: ColorRect = _backdrop.get_node_or_null("Scrim")
	if scrim != null:
		scrim.color = Color(0.07, 0.05, 0.18, 0.30)
	var fade: CanvasItem = _backdrop.get_node_or_null("BottomFade")
	if fade != null:
		fade.modulate = Color(1, 1, 1, 0.70)


func _build_categories() -> void:
	_categories = ShopCategoryBar.new()
	_categories.add_category(CATEGORY_FREE, _t(FREE_TITLE), CHEST_ART)
	_categories.add_category(CATEGORY_POWERS, _t(POWERS_TITLE), POWERS_ART)
	var squishy: SkinData = SkinLibrary.find(COLLECTION_ART_ID)
	_categories.add_category(CATEGORY_COLLECTION, _t(SKINS_TITLE),
		squishy.preview_texture if squishy != null else DOUGH_ART)
	_categories.category_selected.connect(func(key: StringName) -> void: scroll_to_section(key, true))
	_root.add_child(_categories)


func _build_content() -> void:
	_content.add_theme_constant_override("separation", SECTION_GAP)
	_build_free_section()
	_powers_header = _section_marker("PowersHeader", _t(POWERS_TITLE))  # i18n-ok düğüm adı
	_content.add_child(_powers_header)
	var power_grid := _make_grid("PowerGrid", 2, POWER_COLUMN_GAP, POWER_ROW_GAP)  # i18n-ok düğüm adı
	_content.add_child(power_grid)
	for type in PowerUp.all():
		var card := ShopPowerCard.create(type)
		card.buy_requested.connect(_on_power_buy_requested)
		power_grid.add_child(card)
		_power_cards.append(card)
		_cards["power_%d" % int(type)] = card
	_content.add_child(_make_spacer(SECTION_SPACER))
	# TASK/044: koleksiyon parçaları (Squishy) — "skin" dili oyuncuya gösterilmez. Başlıkta gerçek sahiplik "N/20".
	_collection_count = UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_CENTER, 18)
	_collection_count.name = "Count"
	var count_chip := PanelContainer.new()
	count_chip.name = "CountChip"
	count_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_chip.add_theme_stylebox_override("panel", UiKit.v3_chip(Color(UiTokens.NAVY_PURPLE_DEEP, 0.55)))
	count_chip.add_child(_collection_count)
	_collection_header = _section_marker("SkinsHeader", _t(SKINS_TITLE), count_chip)  # i18n-ok düğüm adı
	_content.add_child(_collection_header)
	var by_rarity: Dictionary = {}
	for entry in SkinEntry.all(false):
		if not by_rarity.has(int(entry.rarity)):
			by_rarity[int(entry.rarity)] = []
		(by_rarity[int(entry.rarity)] as Array).append(entry)
	for rarity in [SkinData.Rarity.COMMON, SkinData.Rarity.RARE, SkinData.Rarity.EPIC, SkinData.Rarity.LEGENDARY]:
		var entries: Array = by_rarity.get(int(rarity), [])
		if entries.is_empty():
			continue
		var header: HBoxContainer = _make_rarity_header(int(rarity))
		_content.add_child(header)
		_rarity_headers[int(rarity)] = header
		var grid := _make_grid("SkinGrid_%s" % SkinData.rarity_display_upper(rarity), SKIN_COLUMNS, SKIN_COLUMN_GAP,  # i18n-ok düğüm adı
			SKIN_ROW_GAP)
		_content.add_child(grid)
		_skin_grids[int(rarity)] = grid
		for entry: SkinEntry in entries:
			var card := ShopSkinCard.create(entry)
			card.buy_requested.connect(_on_skin_buy_requested)
			grid.add_child(card)
			_skin_cards.append(card)
			_cards[String(entry.id)] = card


## ÜCRETSİZ bölümü: tek GÜNLÜK özellik kartı (FeatureCard — Ana Sayfa GÜNLÜK karosuyla aynı aile: pembe kuyu, koyu hub
## yüzü). Kartın tamamı tek hedef; AÇ görsel CTA. Ödül burada verilmez; onboarding bitmeden bölüm gizli (`_refresh_daily`).
func _build_free_section() -> void:
	_free_header = _section_marker("FreeHeader", _t(FREE_TITLE))  # i18n-ok düğüm adı
	_content.add_child(_free_header)
	_daily_card = FeatureCard.new(_t(DAILY_TITLE), "", UiTokens.PINK, CHEST_ART)
	_daily_card.name = "DailyCard"
	_daily_card.set_cta(_t(DAILY_BUTTON), SquishyButton.Kind.PRIMARY)
	# ScrollContainer içinde (M8.6-06.3): basış kaydırmayı engellemez, kaydırma başlayınca basış görseli bırakılır.
	_daily_card.set_scrollable(true)
	GestureGuard.on_pressed(_daily_card, func() -> void: daily_rewards_requested.emit())
	_content.add_child(_daily_card)
	_free_spacer = _make_spacer(SECTION_SPACER)
	_free_spacer.name = "FreeSpacer"
	_content.add_child(_free_spacer)


## Bölüm işareti (TASK/062 Phase 1A.1): ince çizgi · küçük açık lavanta başlık (+ aksesuar, ör. KOLEKSİYON "4/20") · ince
## çizgi. Sabit kategori çubuğu gezinmenin sahibi; içerikte aynı kelime büyük mor plaka olarak TEKRARLANMAZ, yalnız bölüm
## sınırını gösterir (rarity alt başlığından hafif — o renkli hap). Sprint wave 2: paylaşılan `SectionMarker.make` (TASK/064;
## bu dosyadaki eski kurucuyla birebir: 34 px, Baloo 20 açık lavanta, çizgi alfası 0.30, aynı düğüm ağacı ve meta
## "section_marker" / "title_label" / "accessory"); burada yalnız düğüm adı verilir (`_section_header` / testler).
func _section_marker(marker_name: String, title: String, accessory: Control = null) -> HBoxContainer:
	var row: HBoxContainer = SectionMarker.make(title, accessory)
	row.name = marker_name
	return row


## Rarity alt başlığı: rarity renginde hap ("YAYGIN") + gerçek sahiplik ("5/8", kayıttan) + ince çizgi.
func _make_rarity_header(rarity: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "RarityHeader_%s" % SkinData.rarity_display_upper(rarity)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTokens.SPACE_SM + 2)
	row.custom_minimum_size = Vector2(0.0, 40.0)
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: StyleBoxFlat = UiKit.v3_chip(UiTokens.rarity_color(rarity), 2)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", box)
	var light_pill: bool = rarity == SkinData.Rarity.COMMON or rarity == SkinData.Rarity.LEGENDARY
	var title := UiType.v3_label(SkinData.rarity_display_upper(rarity), UiType.V3_BADGE, not light_pill,
		HORIZONTAL_ALIGNMENT_CENTER, 18)
	title.add_theme_color_override("font_color", UiTokens.TEXT_ON_ACCENT if light_pill else UiTokens.TEXT_ON_DARK)
	pill.add_child(title)
	row.add_child(pill)
	var count := UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_LEFT, 18)
	count.name = "Count"
	row.add_child(count)
	_rarity_counts[rarity] = count
	var line := ColorRect.new()
	line.color = Color(UiTokens.LAVENDER_LIGHT, 0.32)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	row.set_meta(&"title_label", title)
	row.set_meta(&"count_label", count)
	return row


func _make_grid(grid_name: String, columns: int, h_gap: float, v_gap: float) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = columns
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", int(h_gap))
	grid.add_theme_constant_override("v_separation", int(v_gap))
	return grid


func _make_spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


## V3 onay penceresi (`UiKit.confirm_shell` — modal_shell v2 + VAZGEÇ / SATIN AL SquishyButton'ları + oturmuş X):
## kurdele = ürün adı; gövde = büyük sanat · kısa mekanik · (güçte) STOK n → n+1 · fiyat · BAKİYE önce → sonra. SATIN AL
## nane para birimi CTA'sı (Hamur ikonu). Karartma bırakışta kapatır, iptal kapatmaz (TASK/055).
func _build_confirm() -> void:
	_frame = UiKit.confirm_shell(_t(CONFIRM_BUY), "", _t(CONFIRM_BUY), _t(CONFIRM_CANCEL), SquishyButton.Kind.CURRENCY, 560.0)
	_confirm_anchor.add_child(_frame)
	_confirm_ribbon_label = (_frame.get_meta(&"ribbon") as Control).get_meta(&"title_label")
	var body: VBoxContainer = _frame.get_meta(&"body")
	_confirm_detail = _frame.get_meta(&"message_label")
	_confirm_detail.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_confirm_art = Control.new()
	_confirm_art.name = "Art"
	_confirm_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_art.custom_minimum_size = Vector2(0, CONFIRM_ART_HEIGHT)
	body.add_child(_confirm_art)
	body.move_child(_confirm_art, 0)
	_confirm_stock_row = HBoxContainer.new()
	_confirm_stock_row.name = "StockRow"
	_confirm_stock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_stock_row.add_theme_constant_override("separation", UiTokens.SPACE_SM + 2)
	_confirm_stock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_confirm_stock_row)
	_confirm_stock_word = UiType.v3_label(_t(STOCK_WORD), UiType.V3_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER, 18)
	_confirm_stock_word.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_confirm_stock_row.add_child(_confirm_stock_word)
	_confirm_stock_from = _confirm_bubble(_confirm_stock_row, UiTokens.NAVY_PURPLE)
	var arrow := UiKit.icon("arrow_next", 26.0, UiTokens.TEXT_SECONDARY)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_confirm_stock_row.add_child(arrow)
	_confirm_stock_to = _confirm_bubble(_confirm_stock_row, UiTokens.ROLE_REWARD_DEEP)
	var price_row := HBoxContainer.new()
	price_row.name = "PriceRow"
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(price_row)
	var dough := UiKit.art(DOUGH_ART, 44.0)
	dough.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dough.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price_row.add_child(dough)
	_confirm_price = UiType.v3_label("", UiType.V3_SCREEN_TITLE, false, HORIZONTAL_ALIGNMENT_CENTER, 36)
	_confirm_price.name = "Price"
	_confirm_price.add_theme_color_override("font_color", UiTokens.CURRENCY_ON_LIGHT)
	price_row.add_child(_confirm_price)
	var balance_row := HBoxContainer.new()
	balance_row.name = "BalanceRow"
	balance_row.alignment = BoxContainer.ALIGNMENT_CENTER
	balance_row.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	balance_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(balance_row)
	_confirm_balance_word = UiType.v3_label(_t(BALANCE_WORD), UiType.V3_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER, 17)
	_confirm_balance_word.add_theme_color_override("font_color", UiTokens.TEXT_TERTIARY)
	balance_row.add_child(_confirm_balance_word)
	var small_dough := UiKit.art(DOUGH_ART, 24.0)
	small_dough.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	small_dough.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	balance_row.add_child(small_dough)
	_confirm_balance = UiType.v3_label("", UiType.V3_SECONDARY, false, HORIZONTAL_ALIGNMENT_CENTER, 19)
	_confirm_balance.name = "Balance"
	_confirm_balance.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	balance_row.add_child(_confirm_balance)
	_confirm_yes = _frame.get_meta(&"primary_button")
	_confirm_yes.name = "Yes"
	GestureGuard.on_pressed(_confirm_yes, _on_confirm_yes)
	_confirm_no = _frame.get_meta(&"secondary_button")
	_confirm_no.name = "No"
	GestureGuard.on_pressed(_confirm_no, _close_confirm)
	GestureGuard.on_pressed(_frame.get_meta(&"close_button") as Button, _close_confirm)
	# TASK/055: karartma = Vazgeç, tüm ikincil pencerelerle TEK anlam (UiKit.attach_dim_close): gerçek, iptal edilmemiş
	# bırakışta kapanır.
	UiKit.attach_dim_close(_confirm_dim, _close_confirm)
	_confirm.visible = false


## Onaydaki stok kabarcığı (gameplay madalyonu dili): candy daire + beyaz rakam.
func _confirm_bubble(parent: HBoxContainer, color: Color) -> Label:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(CONFIRM_BUBBLE, CONFIRM_BUBBLE)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.draw.connect(func() -> void:
		UiKit.draw_candy_circle(holder, Vector2(CONFIRM_BUBBLE, CONFIRM_BUBBLE) * 0.5 - Vector2(0.0, 1.0),
			CONFIRM_BUBBLE - 4.0, color, color.darkened(0.35), 3.0, 3.0, UiTokens.DEPTH_RESTING, Color.WHITE, 3.0, 0.24))
	parent.add_child(holder)
	var label := UiType.v3_label("0", UiType.V3_BUTTON, true, HORIZONTAL_ALIGNMENT_CENTER, 24)
	label.position = Vector2(0.0, -3.0)
	label.size = Vector2(CONFIRM_BUBBLE, CONFIRM_BUBBLE)
	holder.add_child(label)
	return label


## Geri bildirim plakası: candy `title_oval` plaka (gameplay "Taştı!" plakasıyla aynı dil) + açık halka + erik gölge.
func _build_toast() -> void:
	_toast = Control.new()
	_toast.name = "Toast"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	var shadow := UiKit.patch("popup_glow", Color(0.22, 0.09, 0.36, 0.30))
	UiKit.inset(shadow, -14.0, -8.0, -14.0, -18.0)
	_toast.add_child(shadow)
	var rim := UiKit.flat_plate("title_oval", UiTokens.LAVENDER_LIGHT)
	UiKit.inset(rim, -3.0, -3.0, -3.0, -3.0)
	_toast.add_child(rim)
	_toast_plate = UiKit.panel(&"PanelShopToast")
	_toast_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast.add_child(_toast_plate)
	_toast_label = UiType.v3_label("", UiType.V3_BUTTON, true, HORIZONTAL_ALIGNMENT_CENTER, 22)
	_toast_plate.add_child(_toast_label)
	var gloss := UiKit.patch("btn_bevel_light", Color(1, 1, 1, 0.30))
	gloss.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_left = 10.0
	gloss.offset_right = -10.0
	gloss.offset_top = 3.0
	gloss.offset_bottom = 20.0
	_toast.add_child(gloss)
	add_child(_toast)


# --- Yerleşim -----------------------------------------------------------------

func _safe_top() -> float:
	if _safe_top_override >= 0.0:
		return _safe_top_override
	return UiKit.safe_top(_root.size)


## Sabit bölgenin (üst satır + kategori çubuğu + düz bant + solma) alt kenarı: içerik dinlenmede bunun altında başlar.
func _content_top() -> float:
	return _category_bottom() + CATEGORY_BAND_BELOW + HAZE_FADE


func _category_bottom() -> float:
	return _bar.height() + CATEGORY_GAP_TOP + ShopCategoryBar.HEIGHT


func _layout() -> void:
	if _root == null or _bar == null:
		return
	var view: Vector2 = _root.size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var safe_top: float = _safe_top()
	_bar.layout(view.x, safe_top)
	# Store V4: cipler sığarsa Shop V3 dikdörtgeni aynen; ücretli kategorilerle sığmazsa ekran boyu yatay kaydırılan şerit.
	_categories.place(Rect2(SIDE_MARGIN, _bar.height() + CATEGORY_GAP_TOP, view.x - SIDE_MARGIN * 2.0,
		ShopCategoryBar.HEIGHT), view.x)
	_vignette.position = Vector2.ZERO
	_vignette.size = view
	var band_end: float = _category_bottom() + CATEGORY_BAND_BELOW
	_header_block.position = Vector2.ZERO
	_header_block.size = Vector2(view.x, band_end)
	_haze.position = Vector2.ZERO
	_haze.size = Vector2(view.x, band_end + HAZE_FADE)
	var band: GradientTexture2D = _haze.texture as GradientTexture2D
	if band != null and band.gradient != null:
		# Düz bant kategori çubuğunun altına kadar; solma HAZE_FADE boyunca.
		band.gradient.offsets = PackedFloat32Array([0.0, band_end / _haze.size.y, 1.0])
	# İçerik tam ekran kayar; üst pay = sabit bölge. Kartlar sabit bölgenin altına girince haze ile solar.
	_scroll.position = Vector2.ZERO
	_scroll.size = view
	_margin.add_theme_constant_override("margin_left", int(SIDE_MARGIN))
	_margin.add_theme_constant_override("margin_right", int(SIDE_MARGIN))
	_margin.add_theme_constant_override("margin_top", int(_content_top()))
	_margin.add_theme_constant_override("margin_bottom", int(BOTTOM_PADDING + UiKit.bottom_inset(view) + _nav_inset))
	if _frame != null:
		UiKit.modal_relayout(_frame)
	if _store != null:
		_store.relayout()


# --- Tazeleme -----------------------------------------------------------------

## Sekmeye her girişte (main._show_tab) ve satın almada: kartlar ve bakiye kanonik modelden. Kartlar yeniden KURULMAZ;
## giriş kaydırmayı en üste alır ve ilk görünen kategoriyi seçer.
func refresh() -> void:
	_refresh_states(false)
	_stop_scroll_tween()
	_scroll.scroll_vertical = 0
	_sync_category()


## Koleksiyon'dan MAĞAZAYA GİT (M8.6-06): oyuncunun baktığı parça kartı sabit bölgenin hemen altına getirilir ve bir
## kez pop'lar. Sekme girişinin `refresh()`'i kaydırmayı sıfırladıktan ve yerleşim oturduktan SONRA çalışır (bir kare
## bekler). Bilinmeyen id → hiçbir şey olmaz (Mağaza en üstte).
func focus_skin(id: StringName) -> void:
	var card: Control = _cards.get(String(id))
	if card == null:
		return
	_focus_card(card)


func _focus_card(card: Control) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or not visible or not is_instance_valid(card):
		return
	_stop_scroll_tween()
	var target: float = card.global_position.y + float(_scroll.scroll_vertical) - _content_top()
	_scroll.scroll_vertical = int(maxf(target, 0.0))
	UiMotion.pop(card, 1.03)


## Kategoriye kaydır: bölüm başlığı sabit bölgenin hemen altına gelir (içerik sonu sınırında kalır). `animate` kısa
## yumuşak kaydırma (kategori cipi); false anında (test / çekim).
func scroll_to_section(key: StringName, animate: bool = true) -> void:
	var header: Control = _section_header(key)
	if header == null or not header.visible:
		return
	_categories.set_selected(key)
	var max_scroll: float = maxf(_scroll.get_v_scroll_bar().max_value - _scroll.size.y, 0.0)
	var target: float = clampf(header.position.y, 0.0, max_scroll)
	_stop_scroll_tween()
	if not animate or not is_inside_tree():
		_scroll.scroll_vertical = int(target)
		_sync_category()
		return
	_category_lock = true
	_scroll_tween = create_tween()
	_scroll_tween.tween_property(_scroll, "scroll_vertical", int(target), SCROLL_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_callback(func() -> void:
		_category_lock = false
		_categories.set_selected(key))


func _stop_scroll_tween() -> void:
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = null
	_category_lock = false


## Seçili cip kaydırmayı izler: başlığı sabit bölgenin alt kenarını geçmiş son bölüm; içerik sonunda son görünen bölüm.
func _sync_category() -> void:
	if _category_lock or _categories == null:
		return
	var shown: Array[StringName] = []
	for key in _categories.keys():
		var header: Control = _section_header(key)
		if header != null and header.visible:
			shown.append(key)
	if shown.is_empty():
		return
	var scroll_y: float = float(_scroll.scroll_vertical)
	# En üstte her zaman ilk bölüm (yerleşim henüz oturmamış olsa da — başlık konumları 0 okunabilir).
	var chosen: StringName = shown[0]
	if scroll_y > 1.0:
		for key in shown:
			if _section_header(key).position.y <= scroll_y + 12.0:
				chosen = key
		var max_scroll: float = _scroll.get_v_scroll_bar().max_value - _scroll.size.y
		if max_scroll > 0.0 and scroll_y >= max_scroll - 2.0:
			chosen = shown[shown.size() - 1]
	_categories.set_selected(chosen)


func _section_header(key: StringName) -> Control:
	match key:
		CATEGORY_FREE:
			return _free_header
		CATEGORY_POWERS:
			return _powers_header
		CATEGORY_COLLECTION:
			return _collection_header
	# Store V4 ücretli bölümler (ÖZEL TEKLİF / HAMUR / REKLAMLARI KALDIR) — kurulmadıysa yok.
	return _store.section_header(key) if _store != null else null


func _refresh_states(pop_balance: bool) -> void:
	if _store != null:
		_store.refresh()
	_refresh_daily()
	for card in _power_cards:
		card.refresh()
	for card in _skin_cards:
		card.refresh()
	_refresh_collection_counts()
	_bar.set_value(str(SaveManager.dough()), pop_balance)


## GÜNLÜK kartı kanonik modelden (yalnız OKUR); onboarding bitmeden bölüm + ÜCRETSİZ cipi gizli (ilk gün kuralı).
## Durum cipi: dört günlük hakkın hepsi duruyor → HAZIR · bir kısmı → "N KALDI" · hiçbiri → ✓ TAMAM. Ücretsiz bir şey
## alınabilirken (giriş ödülü ya da ücretsiz sandık) Ana Sayfa GÜNLÜK karosuyla aynı "!" dikkat rozeti.
func _refresh_daily() -> void:
	if _daily_card == null:
		return
	var shown: bool = Onboarding.daily_rewards_unlocked()
	_free_header.visible = shown
	_daily_card.visible = shown
	_free_spacer.visible = shown
	_categories.set_category_visible(CATEGORY_FREE, shown)
	if not shown:
		_daily_card.badge().clear()
		return
	var state: Dictionary = DailyRewards.state()
	var left: int = int(state["remaining_total"])
	var max_total: int = DailyRewards.FREE_CHESTS_PER_DAY + DailyRewards.AD_CHESTS_PER_DAY + DailyRewards.AD_DOUGH_PER_DAY
	if left >= max_total:
		_daily_status = DAILY_STATUS_READY
	elif left > 0:
		_daily_status = DAILY_STATUS_LEFT % left
	else:
		_daily_status = DAILY_STATUS_DONE
	_daily_card.set_tag(_daily_status, null, left <= 0)
	var free_ready: bool = DailyReward.is_claimable() or bool(state["free_chest_available"])
	if free_ready:
		_daily_card.badge().show_claim()
	else:
		_daily_card.badge().clear()


## KOLEKSİYON "N/20" ve rarity "n/m" sayaçları — gerçek kayıttan (SkinEntry.owned_count*), kayda yazmaz.
func _refresh_collection_counts() -> void:
	_collection_count.text = "%d/%d" % [SkinEntry.owned_count(), SkinLibrary.total_count()]
	for rarity: int in _rarity_counts:
		var total: int = SkinLibrary.by_rarity(rarity as SkinData.Rarity).size()
		(_rarity_counts[rarity] as Label).text = "%d/%d" % [SkinEntry.owned_count_by_rarity(rarity as SkinData.Rarity),
			total]


func _play_entry() -> void:
	if not is_inside_tree() or not visible:
		return
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	_scroll.modulate.a = 0.0
	_entry_tween = create_tween()
	_entry_tween.tween_property(_scroll, "modulate:a", 1.0, ENTRY_TIME)


func _process(delta: float) -> void:
	_time += delta
	for card in _skin_cards:
		card.tick_sparkles(_time)


# --- Satın alma akışı ---------------------------------------------------------

func _on_power_buy_requested(type: PowerUp.Type) -> void:
	if not PowerUpEconomy.can_afford(type):
		_reject(_cards.get("power_%d" % int(type)), PowerUpEconomy.price(type))
		return
	_open_power_confirm(type)


func _on_skin_buy_requested(skin: SkinData) -> void:
	var entry: SkinEntry = SkinEntry.for_skin(skin)
	if not entry.is_purchasable():
		return
	if not entry.can_afford():
		_reject(_cards.get(String(skin.id)), Shop.price_of(skin))
		return
	_open_confirm(skin)


## Hamur yetmedi: kart sallanır, `ui_invalid`, pembe plaka (eksik miktarla). Hiçbir state değişmez; bedava Hamur / reklam
## rotası YOK.
func _reject(card: Control, price: int) -> void:
	if card != null and is_instance_valid(card) and card.has_method("reject"):
		card.reject()
	AudioManager.play(&"ui_invalid")
	Haptics.light()
	_show_toast(StoreText.pattern(TOAST_SHORT, "%d") % maxi(price - SaveManager.dough(), 1), UiTokens.PINK, UiTokens.TEXT_ON_DARK, card)


func _open_confirm(skin: SkinData) -> void:
	_pending_skin = skin
	_pending_power = -1
	_set_confirm_art_skin(skin)
	_confirm_ribbon_label.text = UiType.upper_tr(skin.title())
	_confirm_detail.text = _t(SKIN_PURPOSE)
	_confirm_stock_row.visible = false
	_show_confirm(Shop.price_of(skin))


func _open_power_confirm(type: PowerUp.Type) -> void:
	_pending_skin = null
	_pending_power = int(type)
	_set_confirm_art_power(type)
	_confirm_ribbon_label.text = UiType.upper_tr(PowerUp.display_name(type))
	_confirm_detail.text = ShopPowerCard.purpose(type)
	var stock: int = SaveManager.powerup_count(type)
	_confirm_stock_from.text = str(stock)
	_confirm_stock_to.text = str(stock + 1)
	_confirm_stock_row.visible = true
	_show_confirm(PowerUpEconomy.price(type))


func _set_confirm_art_power(type: PowerUp.Type) -> void:
	_clear_confirm_art()
	var well := UiKit.candy_well(PowerUp.icon(type), PowerUp.accent(type), CONFIRM_POWER_WELL, CONFIRM_POWER_ART)
	well.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	well.offset_left = -CONFIRM_POWER_WELL * 0.5
	well.offset_right = CONFIRM_POWER_WELL * 0.5
	well.offset_top = -(CONFIRM_POWER_WELL + 6.0) * 0.5
	well.offset_bottom = (CONFIRM_POWER_WELL + 6.0) * 0.5
	_confirm_art.add_child(well)


func _set_confirm_art_skin(skin: SkinData) -> void:
	_clear_confirm_art()
	# Onay, alınacak şeyi gösterir: önizleme kopyası "sahip" çizilir (kilit rozeti / soluk ton yok). Yalnız bu yerel
	# SkinEntry kopyası — kayıt ve kartlar etkilenmez.
	var entry: SkinEntry = SkinEntry.for_skin(skin)
	entry.owned = true
	# Kartla aynı sahne: rarity renginde düşük alfa hale → krem kuyu → gerçek sanat; altta rarity etiketi.
	var glow := UiKit.patch("popup_glow", Color(UiTokens.rarity_color(int(skin.rarity))
		if skin.rarity != SkinData.Rarity.COMMON else UiTokens.LAVENDER, 0.18))
	glow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	glow.offset_left = -CONFIRM_SKIN_PREVIEW * 0.72
	glow.offset_right = CONFIRM_SKIN_PREVIEW * 0.72
	glow.offset_top = -CONFIRM_SKIN_PREVIEW * 0.72
	glow.offset_bottom = CONFIRM_SKIN_PREVIEW * 0.72
	_confirm_art.add_child(glow)
	var well := UiKit.patch("item_circle_inner", UiTokens.TRAY_CREAM)
	well.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	well.offset_left = -CONFIRM_SKIN_WELL * 0.5
	well.offset_right = CONFIRM_SKIN_WELL * 0.5
	well.offset_top = -CONFIRM_SKIN_WELL * 0.5 - 6.0
	well.offset_bottom = CONFIRM_SKIN_WELL * 0.5 - 6.0
	_confirm_art.add_child(well)
	var swatch := SkinSwatch.new()
	swatch.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	swatch.offset_left = -CONFIRM_SKIN_PREVIEW * 0.5
	swatch.offset_right = CONFIRM_SKIN_PREVIEW * 0.5
	swatch.offset_top = -CONFIRM_SKIN_PREVIEW * 0.5 - 8.0
	swatch.offset_bottom = CONFIRM_SKIN_PREVIEW * 0.5 - 8.0
	swatch.setup(entry, true)
	_confirm_art.add_child(swatch)
	var tag := UiKit.rarity_tag(int(skin.rarity))
	tag.name = "RarityTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_confirm_art.add_child(tag)


func _clear_confirm_art() -> void:
	for child in _confirm_art.get_children():
		_confirm_art.remove_child(child)
		child.queue_free()


func _show_confirm(price: int) -> void:
	# Önceki satın almanın plakası yeni onayın üstünde süzülmesin.
	_hide_toast()
	var balance: int = SaveManager.dough()
	_confirm_price.text = GameplayHud._thousands(price)
	_confirm_balance.text = "%s → %s" % [GameplayHud._thousands(balance), GameplayHud._thousands(balance - price)]
	_confirm.visible = true
	UiKit.modal_relayout(_frame)
	UiMotion.modal_open(_frame, _confirm_dim)
	AudioManager.play(&"ui_modal_open")


func _close_confirm() -> void:
	_pending_skin = null
	_pending_power = -1
	if _confirm.visible:
		AudioManager.play(&"ui_modal_close")
	_confirm.visible = false


## Geri tuşu: onay penceresi (Store V4: gerçek para / durum penceresi önce) açıksa onu kapatır (true), değilse main.gd
## Ana Sayfa'ya döner (false).
func handle_back() -> bool:
	if _store != null and _store.handle_back():
		return true
	if _confirm.visible:
		_close_confirm()
		return true
	return false


## SATIN AL: pencere ÖNCE kapanır (ikinci basış görünmeyen düğmede eylem üretmez — GestureGuard), sonra TEK kanonik
## işlem; geri bildirim sonucun SINIFINDAN (yalnız PURCHASED kutlanır).
func _on_confirm_yes() -> void:
	var skin: SkinData = _pending_skin
	var power: int = _pending_power
	_close_confirm()
	var result: int = -1
	var key: String = ""
	if power >= 0:
		key = "power_%d" % power
		result = PowerUpEconomy.purchase_checked(power as PowerUp.Type)
	elif skin != null:
		key = String(skin.id)
		result = Shop.purchase_checked(skin)
	else:
		return
	_last_result = result
	# Başarılı da olsa başarısız da olsa tazele: stok, bakiye ve "yetmiyor" durumları anında kanonik modelden. Bakiye pop'u
	# yalnız KALICI satın almada (PENDING kutlanmaz).
	_refresh_states(result == SaveManager.PurchaseResult.PURCHASED)
	var card: Control = _cards.get(key)
	_present_result(result, power, card)


func _present_result(result: int, power: int, card: Control) -> void:
	match result:
		SaveManager.PurchaseResult.PURCHASED:
			AudioManager.play(&"ui_purchase")
			Haptics.medium()
			if card != null and is_instance_valid(card) and card.has_method("celebrate"):
				card.celebrate()
			var message: String = _t(TOAST_SKIN_DONE)
			if power >= 0:
				message = StoreText.pattern(TOAST_POWER_DONE, "%s") % UiType.upper_tr(PowerUp.display_name(power as PowerUp.Type))
			_show_toast(message, UiTokens.MINT, UiTokens.TEXT_ON_ACCENT, card)
		SaveManager.PurchaseResult.PENDING:
			# Satın alma bellekte ve kurtarma kopyasında — kaybolmaz; kanonik kayıt henüz yok: kutlama YOK.
			AudioManager.play(&"ui_select")
			_show_toast(_t(TOAST_PENDING), UiTokens.GOLD, UiTokens.TEXT_ON_ACCENT, card, TOAST_TIME_LONG)
		SaveManager.PurchaseResult.SAVE_FAILED:
			AudioManager.play(&"ui_invalid")
			Haptics.light()
			_show_toast(_t(TOAST_FAILED), UiTokens.PINK, UiTokens.TEXT_ON_DARK, card, TOAST_TIME_LONG)
		SaveManager.PurchaseResult.INSUFFICIENT:
			# Araya başka bir harcama girdiyse (teorik) sessizce düşmesin.
			AudioManager.play(&"ui_invalid")
			_show_toast(_t(TOAST_SHORT_LATE), UiTokens.PINK, UiTokens.TEXT_ON_DARK, card)
		_:
			AudioManager.play(&"ui_invalid")
			_show_toast(_t(TOAST_UNAVAILABLE), UiTokens.PINK, UiTokens.TEXT_ON_DARK, card)


## Geri bildirim: yükselip sönen candy plaka. `card` verilirse plaka o kartın hemen altında belirir (göz ve parmak
## oradadır); ekrana sığmazsa kartın üstüne alınır; kart yoksa alt kenara yakın. Sabit bölgenin ve kabuğun arasında kalır.
func _show_toast(message: String, tint: Color, text_color: Color = UiTokens.TEXT_ON_DARK,
		card: Control = null, time: float = TOAST_TIME) -> void:
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", text_color)
	_toast_plate.add_theme_stylebox_override("panel",
		UiKit.style("title_oval", tint, Vector4(26, 6, 26, 12)))
	var min: Vector2 = _toast_plate.get_combined_minimum_size()
	var w: float = maxf(min.x, 240.0)
	var h: float = maxf(min.y, 56.0)
	var view: Vector2 = _root.size
	var low: float = view.y - UiKit.bottom_inset(view) - _nav_inset - 24.0
	_toast.size = Vector2(w, h)
	var y: float = view.y - TOAST_BOTTOM - UiKit.bottom_inset(view) - _nav_inset - h
	if card != null and is_instance_valid(card):
		var rect: Rect2 = card.get_global_rect()
		y = rect.end.y + TOAST_CARD_GAP
		if y + h > low:
			y = rect.position.y - h - TOAST_CARD_GAP
	# Üst sınır plakanın yükselişini (TOAST_RISE) de hesaba katar: plaka kategori çubuğunun üstüne binmez.
	var high: float = _category_bottom() + 8.0 + TOAST_RISE
	y = clampf(y, high, maxf(low - h, high))
	_toast.set_meta(&"toast_home", Vector2((view.x - w) * 0.5, y))
	UiMotion.toast(_toast, TOAST_RISE, time)


## Sekmeden çıkınca süren geri bildirim plakası biter (başka ekrana / geri dönüşe taşınmaz).
func _hide_toast() -> void:
	if _toast == null:
		return
	if _toast.has_meta(&"ui_motion_tween"):
		var tween: Tween = _toast.get_meta(&"ui_motion_tween")
		if tween != null and tween.is_valid():
			tween.kill()
	_toast.modulate.a = 0.0
	if _toast.has_meta(&"toast_home"):
		_toast.position = _toast.get_meta(&"toast_home")


# --- Store V4 / dil -------------------------------------------------------------

## Main (lead entegrasyonu): sözleşme yüzeyli billing servisi (gerçek servis ya da test çifti;
## `StoreBillingPort.conforms`); null = mağaza yok. Servis kullanılamıyorken ücretli hiçbir şey kurulmaz / görünmez.
func set_billing(service: Node) -> void:
	_store.set_billing(service)
	_sync_category()


func store() -> ShopStore:
	return _store


## ShopStore geri bildirimi: aynı candy plaka (kartın altında / üstünde).
func show_feedback(message: String, tint: Color, text_color: Color = UiTokens.TEXT_ON_DARK, card: Control = null,
		time: float = TOAST_TIME) -> void:
	_show_toast(message, tint, text_color, card, time)


func hide_feedback() -> void:
	_hide_toast()


## Satın alma hak edildi (servis kaydetti): kartlar + Hamur pill'i kanonik modelden, isteğe bağlı pop.
func refresh_balance(pop: bool) -> void:
	_refresh_states(pop)


func _t(key: String) -> String:
	return StoreText.t(key)


## Dil değişti: bütün sabit metinler anahtarlarından yeniden; durum metinleri `_refresh_states`'ten.
func _retranslate() -> void:
	_bar.set_title(_t(TITLE))
	_categories.set_category_title(CATEGORY_FREE, _t(FREE_TITLE))
	_categories.set_category_title(CATEGORY_POWERS, _t(POWERS_TITLE))
	_categories.set_category_title(CATEGORY_COLLECTION, _t(SKINS_TITLE))
	(_free_header.get_meta(&"title_label") as Label).text = _t(FREE_TITLE)
	(_powers_header.get_meta(&"title_label") as Label).text = _t(POWERS_TITLE)
	(_collection_header.get_meta(&"title_label") as Label).text = _t(SKINS_TITLE)
	_daily_card.set_title(_t(DAILY_TITLE))
	if _daily_card.cta() != null:
		_daily_card.cta().set_title(_t(DAILY_BUTTON))
	_confirm_yes.set_title(_t(CONFIRM_BUY))
	_confirm_no.set_title(_t(CONFIRM_CANCEL))
	_confirm_stock_word.text = _t(STOCK_WORD)
	_confirm_balance_word.text = _t(BALANCE_WORD)
	for card in _power_cards:
		card.retranslate()
	for card in _skin_cards:
		card.retranslate()
	_store.retranslate()
	_refresh_states(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _store != null:
		_retranslate()


# --- Dokular (programatik, asset yok) ----------------------------------------

## Üst haze: düz bant + solma (offset'ler `_layout`'ta sabit bölgeye göre güncellenir).
static func _band_gradient(top: Color, bottom: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.66, 1.0])
	gradient.colors = PackedColorArray([top, top, bottom])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 128
	return tex


## Yumuşak erik vignette (Harita ile aynı): merkez temiz, kenarlar hafif koyu.
static func _radial_vignette() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([Color(0.2, 0.08, 0.32, 0.0),
		Color(0.2, 0.08, 0.32, 0.0), Color(0.2, 0.08, 0.32, 0.30)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 128
	tex.height = 128
	return tex


# --- Testler / çekim aracı ----------------------------------------------------

func _layout_with_safe_top(safe_top: float) -> void:
	_safe_top_override = safe_top
	_layout()


## TASK/057: küresel gezinme kabuğunun alt payı (tuval px): son içerik + geri bildirim plakası kabuğun üstünde.
func set_nav_inset(px: float) -> void:
	_nav_inset = maxf(px, 0.0)
	_layout()


## TASK/057: ekran içi pencere açık mı (onay; Store V4 gerçek para / durum penceresi) — açıkken gezinme kabuğu gizlenir.
func has_open_overlay() -> bool:
	return (_confirm != null and _confirm.visible) or (_store != null and _store.is_dialog_open())


func top_bar() -> ScreenTopBar:
	return _bar


func category_bar() -> ShopCategoryBar:
	return _categories


func scroll() -> ScrollContainer:
	return _scroll


func content_top() -> float:
	return _content_top()


func power_cards() -> Array[ShopPowerCard]:
	return _power_cards


func skin_cards() -> Array[ShopSkinCard]:
	return _skin_cards


func power_card(type: PowerUp.Type) -> ShopPowerCard:
	return _cards.get("power_%d" % int(type))


func skin_card(id: StringName) -> ShopSkinCard:
	return _cards.get(String(id))


func skin_grid(rarity: int) -> GridContainer:
	return _skin_grids.get(rarity)


func rarity_header(rarity: int) -> HBoxContainer:
	return _rarity_headers.get(rarity)


func collection_count_text() -> String:
	return _collection_count.text


func daily_card() -> FeatureCard:
	return _daily_card


## GÜNLÜK kartının kendisi (tek dokunma hedefi; AÇ görsel CTA).
func daily_button() -> Button:
	return _daily_card


func daily_status_text() -> String:
	return _daily_status


## Ana bölüm işaretleri (ÜCRETSİZ / GÜÇLER / KOLEKSİYON; gizli olanlar dahil).
func section_headers() -> Array[Control]:
	var out: Array[Control] = []
	for child in _content.get_children():
		if child is HBoxContainer and child.has_meta(&"section_marker"):
			out.append(child)
	return out


func section_header(key: StringName) -> Control:
	return _section_header(key)


func confirm_frame() -> Control:
	return _frame


func confirm_yes_button() -> SquishyButton:
	return _confirm_yes


func confirm_no_button() -> SquishyButton:
	return _confirm_no


func confirm_title_text() -> String:
	return _confirm_ribbon_label.text


func confirm_detail_text() -> String:
	return _confirm_detail.text


func confirm_price_text() -> String:
	return _confirm_price.text


func confirm_stock_text() -> String:
	return "%s → %s" % [_confirm_stock_from.text, _confirm_stock_to.text] if _confirm_stock_row.visible else ""


func is_confirm_open() -> bool:
	return _confirm.visible


func last_result() -> int:
	return _last_result


func toast_plate() -> Control:
	return _toast


func haze() -> TextureRect:
	return _haze


func confirm_balance_text() -> String:
	return _confirm_balance.text


func toast_text() -> String:
	return _toast_label.text


func is_toast_visible() -> bool:
	return _toast.modulate.a > 0.05
