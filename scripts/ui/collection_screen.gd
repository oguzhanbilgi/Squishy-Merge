extends CanvasLayer
## Koleksiyon — koleksiyon parçaları (Squishy) ALBÜMÜ (M8.6-06 production
## ekranı; TASK/044 owner kararı: gameplay skinleri EMEKLİ, koleksiyon
## tamamlama / statü hedefi). Envanter tablosu DEĞİL: kartlar albümün kendisi,
## dokunulan parça büyük detay penceresinde incelenir.
##
##   ÜST      `ScreenTopBar` (sabit; TASK/057 Tur 2'den beri geri okusuz) · pembe
##            "KOLEKSİYON" kurdelesi · Hamur pill'i + nane "+" (→ Mağaza:
##            kilitli parçaların satın alma yeri).
##   BAŞLIK   (sabit, satırın altında) albüm plakası: KOLEKSİYON N/20 + nane
##            ilerleme rayı (20/20 altın + yıldız) · altın VİTRİN N/3 çipi.
##            (TASK/064: rarity sayaçları plakadan albümün rarity alt
##            başlıklarına taşındı — aynı bilgi iki kez gösterilmez.)
##   ALBÜM    gerçek ScrollContainer (başlığın altından tabana): rarity alt
##            başlıkları (TASK/064, Mağaza V3 dili: rarity hapı + "n/m" + ince
##            çizgi) + 3 sütun `CollectionSkinCard` (20 katalog parçası,
##            katalog sırası). "Varsayılan" kart YOK (TASK/044: takılacak bir
##            görünüm kalmadı; kanonik Squishy bir koleksiyon parçası değil).
##   DETAY    karta dokunmak detay penceresini açar (`UiKit.modal_shell`,
##            "SQUISHY" kurdelesi): `CollectibleStage` (rarity halesi + candy
##            kaide + nefes alan GERÇEK sanat) · ad · rarity etiketi + durum
##            çipi · kısa not (TASK/064 TEXT-LIGHT) · eylem (V3 `SquishyButton`
##            84 px — Mağaza V3 onay penceresiyle aynı aile):
##              sahip, vitrinde değil → VİTRİNE EKLE (vitrin doluysa AÇIK bir
##                                       "hangisinin yerine?" adımı — sessiz /
##                                       rastgele değiştirme YOK)
##              vitrinde              → VİTRİNDEN ÇIKAR (+ ilk yuvada değilse
##                                       AVATAR YAP)
##              kilitli               → MAĞAZAYA GİT (Koleksiyon satın ALMAZ)
##   ZEMİN    candy-night dünya (ShellBackdrop) Home ayarında + erik vignette.
##
## Kayıt: yalnız SaveManager'ın vitrin işlemleri (`showcase_add` / `_remove` /
## `_replace` / `_make_first` — kanonik, tek yazma) ve yalnız detay eylemleriyle.
## Koleksiyon Hamur harcamaz, parça vermez, satın almaz; gameplay'e hiçbir etkisi
## yok. Durum `SkinEntry` tek kaynak; `skin_granted` / `showcase_changed`
## sinyalleriyle senkron (görünmezken keşfedilen yeni parça bir sonraki açılışta
## albümde öne alınır).

## Hamur "+" (→ Mağaza, main._on_shop_requested).
signal shop_requested
## Kilitli parçanın MAĞAZAYA GİT'i: Mağaza o parçanın kartına kaydırır
## (main → ShopScreen.focus_skin). Koleksiyon satın ALMAZ.
signal shop_skin_requested(skin_id: StringName)
## Detay penceresi KAPALIYKEN açıldı (main: kısa parmak yatışması — çift dokunuşun
## ikincisi karartmaya düşüp pencereyi hemen kapatmasın; TASK/044 A36 kapısı).
signal detail_opened
## TASK/057: ekran içi pencere (parça detayı) açıldı / kapandı — Main gezinme kabuğunu gizler / gösterir.
signal overlay_changed

## Yerelleştirme: oyuncu metinleri ÇEVİRİ ANAHTARI (localization/meta.csv, EN varsayılan + TR); görünen metin
## `Localization.t` ile, dil değişince `_on_locale_changed` açık albümü / detayı yeniden yazar.
const TITLE: String = "COLL_TITLE"
const SIDE_MARGIN: float = 24.0
const COLUMNS: int = 3
const COLUMN_GAP: float = 12.0
const ROW_GAP: float = 12.0
const SECTION_GAP: float = 12.0
const GALLERY_TOP_PAD: float = 16.0
## Başlık altı dikişi: başlığın gölgesi albüme düşer (kartlar bir yüzeyin
## ALTINA kayar, düz kesilmez).
const GALLERY_HAZE_ABOVE: float = 14.0
const GALLERY_HAZE_BELOW: float = 36.0
const BOTTOM_PADDING: float = 64.0
## Üst haze: yalnız satır bandında; son HAZE_FADE px sıfıra solar.
const HAZE_FADE: float = 24.0
const HEADER_GAP: float = 10.0
## TASK/064: rarity çip satırı kalktı (sayaçlar albümün rarity alt başlıklarında) — plaka 128 → 84 px, albüme ~44 px.
const HEADER_HEIGHT: float = 84.0
const HEADER_AFTER: float = 6.0
const PROGRESS_TEXT: String = "COLL_TITLE"
const SHOWCASE_CHIP_TEXT: String = "COLL_SHOWCASE_CHIP"
const STAR_ART: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
const DOUGH_ART: Texture2D = ScreenTopBar.DOUGH_ART
## Rarity alt başlığı ile ilk kart sırası arası.
const HEADER_SECTION_GAP: float = 6.0
const ENTRY_TIME: float = 0.18

# --- Detay penceresi ---
## Kurdele: oyunun özel adı (her dilde "SQUISHY").
const DETAIL_TITLE: String = "SQUISHY"  # i18n-ok özel ad
const DETAIL_WIDTH: float = 600.0
const DETAIL_STAGE: Vector2 = Vector2(300.0, 282.0)
const ADD_TEXT: String = "COLL_ADD_SHOWCASE"
const REMOVE_TEXT: String = "COLL_REMOVE_SHOWCASE"
const AVATAR_TEXT: String = "COLL_SET_AVATAR"
const SHOP_TEXT: String = "COLL_GO_SHOP"
const CANCEL_TEXT: String = "UI_CANCEL"
const OWNED_TEXT: String = "COLL_OWNED"
const SHOWCASED_TEXT: String = "COLL_SHOWCASED"
const LOCKED_TEXT: String = "COLL_LOCKED"
## TASK/064 TEXT-LIGHT (§29): notlar tek kısa satır; eylemin kendisi CTA'da, durum çipte. Künye ("KOLEKSİYON
## PARÇASI") kurdeleyi (SQUISHY) tekrarladığı için yalnız değiştirme adımında (VİTRİN DOLU · 3/3) görünür.
const NOTE_OWNED: String = "COLL_NOTE_OWNED"
const NOTE_OWNED_FULL: String = "COLL_NOTE_OWNED_FULL"
const NOTE_AVATAR: String = "COLL_NOTE_AVATAR"
const NOTE_SLOT: String = "COLL_NOTE_SLOT"
const NOTE_LOCKED: String = "COLL_NOTE_LOCKED"
const REPLACE_KICKER: String = "COLL_REPLACE_KICKER"
const REPLACE_NOTE: String = "COLL_REPLACE_NOTE"
const SLOT_AVATAR_TEXT: String = "COLL_SLOT_AVATAR"
const SLOT_TEXT: String = "COLL_SLOT"
const REPLACE_TILE: Vector2 = Vector2(164.0, 200.0)
const BURST_COUNT: int = 8
const BURST_TIME: float = 0.55
## Detay eylemlerinden sonra kısa kilit: birincil buton her yazmadan sonra anlam
## değiştirir (VİTRİNE EKLE → AVATAR YAP / VİTRİNDEN ÇIKAR) ve pencere yeniden
## ortalanır — hızlı çift dokunuşun ikinci yarısı istenmeyen bir eyleme düşmesin.
const ACTION_LOCK_MSEC: int = 350
## TASK/054 dokunuş sahipliği (bkz. `_own_gesture`): basışın gerçek (iptal edilmemiş) bırakışı görüldü mü / basılı mı.
const META_GESTURE_RELEASED: StringName = &"collection_gesture_released"
const META_GESTURE_HELD: StringName = &"collection_gesture_held"

var _bar: ScreenTopBar
var _cards: Array[CollectionSkinCard] = []
## id (String) -> kart.
var _card_by_id: Dictionary = {}
var _headers: Array[Control] = []
## rarity (int) -> rarity alt başlığı (TASK/064: sayaç "n/m" burada).
var _rarity_headers: Dictionary = {}
var _pending_focus: StringName = &""
var _has_pending_focus: bool = false
# Başlık
var _header: Control
var _header_count: Label
var _header_star: TextureRect
var _header_bar: ProgressBar
var _showcase_chip: PanelContainer
var _showcase_chip_label: Label
# Detay
var _detail: Control
var _detail_dim: ColorRect
var _detail_frame: Control
var _detail_stage: CollectibleStage
var _detail_kicker: Label
var _detail_name: Label
var _detail_tag_slot: Control
var _detail_tag: PanelContainer
var _detail_chip: PanelContainer
var _detail_chip_icon: TextureRect
var _detail_chip_label: Label
var _detail_note: Label
var _detail_primary: SquishyButton
var _detail_secondary: SquishyButton
var _replace_box: VBoxContainer
var _replace_row: HBoxContainer
var _replace_tiles: Array[Button] = []
var _detail_id: StringName = &""
var _replacing: bool = false
var _action_lock_until: int = 0
## TASK/054: karartmanın o an işlenen bırakışı iptal mi (ACTION_CANCEL) — kapanış işleyicisi okur.
var _dim_release_canceled: bool = false
var _burst: Array[TextureRect] = []
var _burst_tween: Tween
var _entry_tween: Tween
var _time: float = 0.0
## Test kancası: cihaz üst güvenli payı (A36 punch-hole) masaüstünde
## okunamaz; negatif = gerçek değeri kullan.
var _safe_top_override: float = -1.0
## TASK/057: küresel gezinme kabuğunun alt payı (Main `set_nav_inset`); kabuksuz 0.
var _nav_inset: float = 0.0

@onready var _root: Control = $Root
@onready var _backdrop: Control = $Root/Backdrop
@onready var _vignette: TextureRect = $Root/Vignette
@onready var _scroll: ScrollContainer = $Root/Gallery
@onready var _margin: MarginContainer = $Root/Gallery/Margin
@onready var _content: VBoxContainer = $Root/Gallery/Margin/Content
@onready var _gallery_haze: TextureRect = $Root/GalleryHaze
@onready var _haze: TextureRect = $Root/Haze
@onready var _fx: Control = $Root/Fx


func _ready() -> void:
	# TASK/062 Phase 1A.4 (A36): export, `Root/Backdrop` örneğine `anchors_preset = 0` yazıyor → cihazda zemin 0×0, düz gri
	# (Mağaza'daki Phase 1A.3 hatasıyla aynı). Çapalar burada açıkça kurulur (ShopScreen._ready ile aynı düzeltme).
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tune_backdrop()
	_vignette.texture = _radial_vignette()
	_haze.texture = _band_gradient(Color(UiTokens.WORLD_INDIGO, 0.72), Color(UiTokens.WORLD_INDIGO, 0.0))
	_gallery_haze.texture = _seam_gradient(Color(UiTokens.WORLD_INDIGO, 0.82),
		GALLERY_HAZE_ABOVE / (GALLERY_HAZE_ABOVE + GALLERY_HAZE_BELOW))
	_bar = ScreenTopBar.new(Localization.t(TITLE), true)
	# TASK/064: Hamur "+" görseli 48 px; dokunma alanı V3 ana hedefe (84) büyür — pill yalnız gösterim, satırda başka
	# dokunma hedefi yok (kurdele dokunma almaz).
	HitPadButton.extend_to(_bar.add_button(), _bar.add_button().custom_minimum_size, float(UiTokens.TOUCH_TARGET))
	# TASK/054: gezinme yalnız ekrandaki üst çubuktan ve gerçek (iptal edilmemiş) bırakışla (bkz. `_own_gesture`).
	# TASK/057 Tur 2: geri oku yok (Ana Sayfa'ya dönüş küresel gezinme kabuğunda + Android GERİ).
	_own_gesture(_bar.add_button())
	_bar.add_pressed.connect(func() -> void:
		if _gesture_ok(_bar.add_button()):
			shop_requested.emit())
	_root.add_child(_bar)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_build_header()
	_build_gallery()
	_build_detail()
	_build_burst()
	_root.resized.connect(_layout)
	visibility_changed.connect(func() -> void:
		set_process(visible)
		if visible:
			_layout()
			_play_entry.call_deferred()
		else:
			# Sekmeden çıkınca açık detay kapanır; aynı sekmede tazeleme
			# (Hamur yenilemesi) detayı KORUR. TASK/045.1'den beri otomatik
			# günlük pencere detay açıkken açılmaz (Main kapısı).
			close_detail(false))
	set_process(visible)
	SaveManager.skin_granted.connect(_on_skin_granted)
	SaveManager.showcase_changed.connect(_on_showcase_changed)
	Localization.locale_changed.connect(_on_locale_changed)
	_layout()
	refresh()


# --- Kurulum ------------------------------------------------------------------

## Kabuk zemini Home/Mağaza ayarında: gece kasabası görünür, karartma azalır.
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


## Albüm başlığı: Home üst satır pill'i dili (koyu lavanta gövde + açık halka +
## erik gölge + gloss) — içinde KOLEKSİYON N/20 + altın VİTRİN çipi, nane ray.
## Dashboard değil: tek candy plaka (TASK/064: rarity sayaçları albümde).
func _build_header() -> void:
	_header = Control.new()
	_header.name = "AlbumHeader"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow := UiKit.patch("popup_glow", Color(0.22, 0.09, 0.36, 0.26))
	UiKit.inset(shadow, -14.0, -9.0, -14.0, -19.0)
	_header.add_child(shadow)
	var rim := UiKit.flat_plate("frame_round20", UiTokens.LAVENDER_LIGHT)
	UiKit.inset(rim, -3.0, -3.0, -3.0, -3.0)
	_header.add_child(rim)
	var plate := UiKit.panel(&"PanelHomePill")
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.add_theme_stylebox_override("panel",
		UiKit.style("frame_round20", UiTokens.LAVENDER_DEEP, Vector4(18, 12, 18, 14)))
	_header.add_child(plate)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	# Sabit plakada içerik dikeyde ortalı (altta boş bant kalmasın).
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(column)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var caption := UiKit.label(Localization.t(PROGRESS_TEXT), &"LabelBadgeOnDark")
	Localization.bind(caption, PROGRESS_TEXT)
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	_header_star = UiKit.art(STAR_ART, 22)
	_header_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header_star.visible = false
	row.add_child(_header_star)
	_header_count = UiKit.label("0/20", &"LabelStatOnDark")
	_header_count.name = "Count"
	_header_count.add_theme_font_size_override("font_size", 22)
	_header_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_header_count)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	# VİTRİN N/3: altın çip (vitrin = sergi dili; kartlardaki VİTRİNDE ile aynı).
	_showcase_chip = PanelContainer.new()
	_showcase_chip.name = "ShowcaseChip"
	_showcase_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_showcase_chip.add_theme_stylebox_override("panel",
		UiKit.style("frame_round20", UiTokens.GOLD, Vector4(12, 3, 14, 5)))
	var chip_row := HBoxContainer.new()
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_theme_constant_override("separation", 5)
	_showcase_chip.add_child(chip_row)
	var chip_star := UiKit.art(STAR_ART, 18)
	chip_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip_row.add_child(chip_star)
	_showcase_chip_label = UiKit.label("", &"LabelBadge")
	_showcase_chip_label.add_theme_font_size_override("font_size", 15)
	_showcase_chip_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	chip_row.add_child(_showcase_chip_label)
	row.add_child(_showcase_chip)
	_header_bar = UiKit.progress_bar(0.0, &"ProgressBarMint", 12.0)
	_header_bar.name = "ProgressBar"
	column.add_child(_header_bar)
	var gloss := UiKit.patch("btn_bevel_light", Color(1, 1, 1, 0.24))
	gloss.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_left = 10.0
	gloss.offset_right = -10.0
	gloss.offset_top = 3.0
	gloss.offset_bottom = 26.0
	_header.add_child(gloss)
	_root.add_child(_header)
	# Başlık haze'lerin ÖNÜNDE, detayın ARKASINDA (detay en son eklenir).
	_root.move_child(_header, _haze.get_index() + 1)


## Albüm: rarity başına alt başlık + 3 sütunlu kart sıraları (katalog
## sırası: SkinLibrary rarity + id). Sıralar `HBoxContainer` (ortalı): eksik
## son sıra (YAYGIN 3+3+2, EPİK 3+1, EFSANEVİ 2) ortada durur. TASK/064: alt
## başlık Mağaza V3'ün rarity alt başlığıyla aynı dil (`SectionMarker.rarity`:
## rarity hapı + gerçek sahiplik "n/m" + ince çizgi) — M8.6 oval plaka değil.
func _build_gallery() -> void:
	_content.add_theme_constant_override("separation", SECTION_GAP)
	var sections: Dictionary = {}
	for rarity in [SkinData.Rarity.COMMON, SkinData.Rarity.RARE,
			SkinData.Rarity.EPIC, SkinData.Rarity.LEGENDARY]:
		var header := SectionMarker.rarity(int(rarity))
		header.name = "Header_%s" % SkinData.rarity_name(rarity)
		_content.add_child(header)
		_headers.append(header)
		_rarity_headers[int(rarity)] = header
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, HEADER_SECTION_GAP)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(spacer)
		var section := VBoxContainer.new()
		section.name = "Grid_%s" % SkinData.rarity_name(rarity)
		section.mouse_filter = Control.MOUSE_FILTER_IGNORE
		section.add_theme_constant_override("separation", int(ROW_GAP))
		_content.add_child(section)
		sections[rarity] = section
	for entry in SkinEntry.all(false):
		var card := CollectionSkinCard.create(entry)
		_own_gesture(card)
		card.selected.connect(_on_card_selected)
		var section: VBoxContainer = sections[entry.rarity]
		var row: HBoxContainer = section.get_child(section.get_child_count() - 1) if section.get_child_count() > 0 else null
		if row == null or row.get_child_count() >= COLUMNS:
			row = HBoxContainer.new()
			row.name = "Row%d" % (section.get_child_count() + 1)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", int(COLUMN_GAP))
			section.add_child(row)
		row.add_child(card)
		_cards.append(card)
		_card_by_id[String(entry.id)] = card


## Detay penceresi: tam ekran karartma + ortalayıcı + `UiKit.modal_shell`
## (Mağaza onay penceresiyle aynı ekran-içi desen). Sabit üst bölge (hero):
## `CollectibleStage`; kaydırılan gövde: künye / ad / etiketler / açıklama /
## (vitrin doluyken) değiştirme adımı; sabit altlık: eylem butonları.
func _build_detail() -> void:
	_detail = Control.new()
	_detail.visibility_changed.connect(func() -> void: overlay_changed.emit())
	_detail.name = "Detail"
	_detail.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.visible = false
	_root.add_child(_detail)
	_detail_dim = ColorRect.new()
	_detail_dim.name = "Dim"
	_detail_dim.color = Color(0.05, 0.0, 0.06, 0.62)
	_detail_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail.add_child(_detail_dim)
	var anchor := CenterContainer.new()
	anchor.name = "Anchor"
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(anchor)
	_detail_frame = UiKit.modal_shell(DETAIL_TITLE, DETAIL_WIDTH, &"ribbon", false, true)
	anchor.add_child(_detail_frame)
	var hero: VBoxContainer = _detail_frame.get_meta(&"hero")
	var stage_host := Control.new()
	stage_host.name = "StageHost"
	stage_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_host.custom_minimum_size = Vector2(0, DETAIL_STAGE.y + 12.0)
	hero.add_child(stage_host)
	_detail_stage = CollectibleStage.new(true, true)
	_detail_stage.name = "Stage"
	_detail_stage.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_detail_stage.offset_left = -DETAIL_STAGE.x * 0.5
	_detail_stage.offset_right = DETAIL_STAGE.x * 0.5
	_detail_stage.offset_top = 14.0
	_detail_stage.offset_bottom = 14.0 + DETAIL_STAGE.y
	stage_host.add_child(_detail_stage)
	var body: VBoxContainer = _detail_frame.get_meta(&"body")
	body.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	# Künye: yalnız değiştirme adımında ("VİTRİN DOLU · 3/3"); normal detayda gizli (TASK/064 — kurdele zaten SQUISHY).
	_detail_kicker = UiKit.label("", &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	_detail_kicker.name = "Kicker"
	_detail_kicker.visible = false
	_detail_kicker.add_theme_font_size_override("font_size", 15)
	_detail_kicker.add_theme_color_override("font_color", UiTokens.TEXT_TERTIARY)
	body.add_child(_detail_kicker)
	_detail_name = UiKit.label("", &"LabelTitle", HORIZONTAL_ALIGNMENT_CENTER)
	_detail_name.name = "Name"
	_detail_name.add_theme_font_size_override("font_size", 34)
	_detail_name.clip_text = true
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body.add_child(_detail_name)
	var tag_row := HBoxContainer.new()
	tag_row.name = "TagRow"
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tag_row.add_theme_constant_override("separation", 10)
	body.add_child(tag_row)
	_detail_tag_slot = Control.new()
	_detail_tag_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_tag_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag_row.add_child(_detail_tag_slot)
	_detail_chip = PanelContainer.new()
	_detail_chip.name = "StateChip"
	_detail_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chip_row := HBoxContainer.new()
	chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip_row.add_theme_constant_override("separation", 5)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_chip.add_child(chip_row)
	_detail_chip_icon = UiKit.art(STAR_ART, 20)
	_detail_chip_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip_row.add_child(_detail_chip_icon)
	_detail_chip_label = UiKit.label("", &"LabelBadge", HORIZONTAL_ALIGNMENT_CENTER)
	_detail_chip_label.add_theme_font_size_override("font_size", 17)
	chip_row.add_child(_detail_chip_label)
	tag_row.add_child(_detail_chip)
	_detail_note = UiKit.label("", &"LabelBody", HORIZONTAL_ALIGNMENT_CENTER)
	_detail_note.name = "Note"
	_detail_note.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_detail_note.add_theme_font_size_override("font_size", 18)
	_detail_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_detail_note)
	_build_replace(body)
	var footer: VBoxContainer = _detail_frame.get_meta(&"footer")
	footer.add_theme_constant_override("separation", UiTokens.SPACE_MD)
	# TASK/064: V3 CTA ailesi (`SquishyButton` NORMAL = 84 px = A36'da 48 dp; Mağaza V3 onay penceresiyle aynı) —
	# M8.6 candy_button 64 / 58 px yerine. Tür (PRIMARY / SECONDARY) duruma göre `_set_button`'da.
	_detail_primary = SquishyButton.new(Localization.t(ADD_TEXT), SquishyButton.Kind.PRIMARY, SquishyButton.SizeClass.NORMAL)
	_detail_primary.name = "Primary"
	_own_gesture(_detail_primary)
	_detail_primary.pressed.connect(_on_detail_primary)
	footer.add_child(_detail_primary)
	_detail_secondary = SquishyButton.new(Localization.t(REMOVE_TEXT), SquishyButton.Kind.SECONDARY, SquishyButton.SizeClass.NORMAL)
	_detail_secondary.name = "Secondary"
	_own_gesture(_detail_secondary)
	_detail_secondary.pressed.connect(_on_detail_secondary)
	footer.add_child(_detail_secondary)
	# X / karartma yalnız kapatır (kapalı detayda kapanış etkisiz). TASK/054: iptal edilen dokunuş (ACTION_CANCEL — ör.
	# hareketli gezinmede karartmadan başlayan geri kaydırması) kapatmaz: X sahiplik korumasından geçer; karartmanın
	# bırakış kaydı paylaşılan `attach_dim_close` işleyicisinden ÖNCE bağlanır (aynı olayda önce o çalışır).
	var close_button: Button = _detail_frame.get_meta(&"close_button")
	_own_gesture(close_button)
	close_button.pressed.connect(func() -> void:
		if _gesture_ok(close_button):
			close_detail())
	_detail_dim.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and not event.is_pressed():
			_dim_release_canceled = event.is_canceled())
	UiKit.attach_dim_close(_detail_dim, func() -> void:
		if not _dim_release_canceled:
			close_detail())


## Vitrin doluyken AÇIK değiştirme adımı: vitrindeki üç parça (yuva sırası;
## ilki AVATAR) seçilebilir kutucuk. Oyuncu seçmeden hiçbir şey değişmez.
func _build_replace(body: VBoxContainer) -> void:
	_replace_box = VBoxContainer.new()
	_replace_box.name = "Replace"
	_replace_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_replace_box.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	_replace_box.visible = false
	body.add_child(_replace_box)
	_replace_row = HBoxContainer.new()
	_replace_row.name = "Slots"
	_replace_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_replace_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_replace_row.add_theme_constant_override("separation", 12)
	_replace_box.add_child(_replace_row)
	for i in SaveManager.SHOWCASE_MAX:
		var tile := _make_replace_tile(i)
		_replace_row.add_child(tile)
		_replace_tiles.append(tile)


func _make_replace_tile(slot: int) -> Button:
	var tile := Button.new()
	tile.name = "Slot%d" % (slot + 1)
	tile.focus_mode = Control.FOCUS_NONE
	tile.custom_minimum_size = REPLACE_TILE
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		tile.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	var rim := UiKit.flat_plate("frame_round20", UiTokens.LAVENDER_LIGHT)
	UiKit.inset(rim, -3.0, -3.0, -3.0, -3.0)
	tile.add_child(rim)
	var body := UiKit.panel(&"PanelCollectionCard")
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile.add_child(body)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	body.add_child(column)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", UiKit.style("frame_round20",
		UiTokens.GOLD if slot == 0 else UiTokens.LAVENDER_SURFACE, Vector4(10, 1, 10, 3)))
	var badge_label := UiKit.label("", &"LabelBadge", HORIZONTAL_ALIGNMENT_CENTER)
	if slot == 0:
		Localization.bind(badge_label, SLOT_AVATAR_TEXT)
	else:
		Localization.bind(badge_label, SLOT_TEXT, [slot + 1])
	badge_label.add_theme_font_size_override("font_size", 13)
	badge_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	badge.add_child(badge_label)
	column.add_child(badge)
	var swatch := SkinSwatch.new()
	swatch.name = "Preview"
	swatch.custom_minimum_size = Vector2(104, 104)
	swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(swatch)
	var name_label := UiKit.label("", &"LabelSection", HORIZONTAL_ALIGNMENT_CENTER)
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(name_label)
	tile.set_meta(&"swatch", swatch)
	tile.set_meta(&"name_label", name_label)
	tile.set_meta(&"slot", slot)
	_own_gesture(tile)
	tile.pressed.connect(func() -> void: _on_replace_slot(slot))
	UiMotion.attach_press(tile)
	return tile


## Vitrin kutlaması: sahne merkezinden dışarı uçan 8 owner yıldızı (havuz).
func _build_burst() -> void:
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Kutlama detay penceresinin ÖNÜNDE.
	_root.move_child(_fx, _root.get_child_count() - 1)
	for i in BURST_COUNT:
		var star := UiKit.art(STAR_ART, 22.0)
		star.size = Vector2(22, 22)
		star.pivot_offset = star.size * 0.5
		star.visible = false
		_fx.add_child(star)
		_burst.append(star)


# --- Yerleşim -----------------------------------------------------------------

func _safe_top() -> float:
	if _safe_top_override >= 0.0:
		return _safe_top_override
	return UiKit.safe_top(_root.size)


func _layout() -> void:
	if _root == null or _bar == null:
		return
	var view: Vector2 = _root.size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var safe_top: float = _safe_top()
	_bar.layout(view.x, safe_top)
	_vignette.position = Vector2.ZERO
	_vignette.size = view
	_haze.position = Vector2.ZERO
	_haze.size = Vector2(view.x, _bar.height())
	var band: GradientTexture2D = _haze.texture as GradientTexture2D
	if band != null and band.gradient != null:
		band.gradient.offsets = PackedFloat32Array([0.0, maxf(_bar.height() - HAZE_FADE, 0.0) / _haze.size.y, 1.0])
	var header_y: float = _bar.height() + HEADER_GAP
	_header.position = Vector2(SIDE_MARGIN, header_y)
	_header.size = Vector2(view.x - SIDE_MARGIN * 2.0, HEADER_HEIGHT)
	var gallery_y: float = header_y + HEADER_HEIGHT + HEADER_AFTER
	_scroll.position = Vector2(0.0, gallery_y)
	_scroll.size = Vector2(view.x, maxf(view.y - gallery_y, 0.0))
	_margin.add_theme_constant_override("margin_left", int(SIDE_MARGIN))
	_margin.add_theme_constant_override("margin_right", int(SIDE_MARGIN))
	_margin.add_theme_constant_override("margin_top", int(GALLERY_TOP_PAD))
	_margin.add_theme_constant_override("margin_bottom", int(BOTTOM_PADDING + UiKit.bottom_inset(view) + _nav_inset))
	_gallery_haze.position = Vector2(0.0, gallery_y - GALLERY_HAZE_ABOVE)
	_gallery_haze.size = Vector2(view.x, GALLERY_HAZE_ABOVE + GALLERY_HAZE_BELOW)
	_fx.position = Vector2.ZERO
	_fx.size = view
	if _detail.visible:
		UiKit.modal_relayout(_detail_frame)


# --- Tazeleme -----------------------------------------------------------------

## Sekmeye her girişte (main._show_tab): kartlar, başlık ve bakiye kanonik
## modelden. Kartlar yeniden KURULMAZ. Açık detay yalnız tazelenir (sekmeden
## çıkınca zaten kapanır — `visibility_changed`); böylece Profil'den açılan
## detay aynı sekme tazelemesinde (Hamur yenilemesi) kaybolmaz — otomatik günlük
## pencere ise TASK/045.1'den beri detay açıkken hiç açılmaz. Görünmezken
## keşfedilen yeni parça varsa albüm ona kaydırır ve kart pop'lar.
func refresh() -> void:
	_refresh_detail()
	for card in _cards:
		card.refresh()
	_refresh_header()
	_bar.set_value(str(SaveManager.dough()), false)
	_scroll.scroll_vertical = 0
	if _has_pending_focus:
		_has_pending_focus = false
		focus_card(_pending_focus)


## Dil değişti (Ayarlar): kurdele, rarity hapları, kartlar, başlık sayaçları ve AÇIK detay yeniden yazılır —
## kaydırma / açık pencere / değiştirme adımı korunur (yeniden başlatma yok). Bağlı (`bind`) etiketler zaten yenilendi.
func _on_locale_changed(_locale: String) -> void:
	_bar.set_title(Localization.t(TITLE))
	for rarity: int in _rarity_headers:
		MetaText.refresh_rarity_marker(_rarity_headers[rarity], rarity)
	for card in _cards:
		card.refresh()
	_refresh_header()
	_refresh_detail()
	_layout()


func _refresh_header() -> void:
	var total: int = SkinLibrary.total_count()
	var owned: int = SkinEntry.owned_count()
	_header_count.text = "%d/%d" % [owned, total]
	_header_bar.value = float(owned) / float(maxi(total, 1))
	var complete: bool = total > 0 and owned >= total
	_header_bar.theme_type_variation = &"ProgressBarGold" if complete else &"ProgressBarMint"
	_header_star.visible = complete
	_header_count.add_theme_color_override("font_color", UiTokens.GOLD_BRIGHT if complete else UiTokens.TEXT_ON_DARK)
	_showcase_chip_label.text = Localization.t(SHOWCASE_CHIP_TEXT,
		[SaveManager.profile_showcase().size(), SaveManager.SHOWCASE_MAX])
	for rarity: int in _rarity_headers:
		SectionMarker.set_rarity_count(_rarity_headers[rarity], SkinEntry.owned_count_by_rarity(rarity as SkinData.Rarity),
			SkinLibrary.by_rarity(rarity as SkinData.Rarity).size())


## Albümü bir kartın üstüne kaydırır ve kartı pop'lar (yeni keşif / Profil'den
## gelen istek). Yerleşim oturduktan SONRA (bir kare).
func focus_card(skin_id: StringName) -> void:
	var card: CollectionSkinCard = _card_by_id.get(String(skin_id))
	if card == null:
		return
	await get_tree().process_frame
	if not is_inside_tree() or not visible or not is_instance_valid(card):
		return
	var target: float = card.global_position.y + float(_scroll.scroll_vertical) \
		- _scroll.global_position.y - GALLERY_TOP_PAD
	_scroll.scroll_vertical = int(maxf(target, 0.0))
	UiMotion.pop(card, 1.05)


func _on_card_selected(skin_id: StringName) -> void:
	var card: CollectionSkinCard = _card_by_id.get(String(skin_id))
	if card == null or not _gesture_ok(card):
		return
	AudioManager.play(&"ui_select")
	open_detail(skin_id)


func _play_entry() -> void:
	if not is_inside_tree() or not visible:
		return
	if _entry_tween != null and _entry_tween.is_valid():
		_entry_tween.kill()
	# Ekran girişi (0.18 s): başlık + albüm solarak gelir (main'in
	# `UiMotion.screen_in`'i yalnız Container çocuklarını kaydırır).
	_scroll.modulate.a = 0.0
	_header.modulate.a = 0.0
	_entry_tween = create_tween()
	_entry_tween.set_parallel(true)
	_entry_tween.tween_property(_scroll, "modulate:a", 1.0, ENTRY_TIME)
	_entry_tween.tween_property(_header, "modulate:a", 1.0, ENTRY_TIME)


## Boşta: Legendary kartların pırıltıları (kartlar kendi _process'ini
## çalıştırmaz; gizliyken işlem yok).
func _process(delta: float) -> void:
	_time += delta
	for card in _cards:
		card.tick_sparkles(_time)


# --- Detay --------------------------------------------------------------------

## Parçanın detay penceresi (albüm kartı, Profil vitrini). Bilinmeyen id →
## hiçbir şey olmaz.
func open_detail(skin_id: StringName) -> void:
	var entry: SkinEntry = SkinEntry.find(skin_id)
	if entry == null or entry.is_default():
		return
	var was_open: bool = _detail.visible
	_detail_id = skin_id
	_replacing = false
	_action_lock_until = 0
	_detail.visible = true
	_apply_detail(entry)
	(_detail_frame.get_meta(&"scroll") as ScrollContainer).scroll_vertical = 0
	if not was_open:
		UiMotion.modal_open(_detail_frame, _detail_dim)
		AudioManager.play(&"ui_modal_open")
		detail_opened.emit()


func close_detail(with_sound: bool = true) -> void:
	if not _detail.visible:
		return
	_detail.visible = false
	_replacing = false
	_detail_id = &""
	if with_sound:
		AudioManager.play(&"ui_modal_close")


func _refresh_detail() -> void:
	if not _detail.visible:
		return
	var entry: SkinEntry = SkinEntry.find(_detail_id)
	if entry == null:
		close_detail(false)
		return
	_apply_detail(entry)


## Detay içeriği tek kaynaktan (SkinEntry): sahne, künye, ad, rarity etiketi,
## durum çipi, açıklama ve TEK hâkim eylem (+ gerekirse ikincil).
func _apply_detail(entry: SkinEntry) -> void:
	_detail_stage.setup(entry, true)
	_detail_name.text = entry.display_name
	if _detail_tag != null:
		_detail_tag_slot.remove_child(_detail_tag)
		_detail_tag.queue_free()
		_detail_tag = null
	_detail_tag = UiKit.rarity_tag(int(entry.rarity))
	(_detail_tag.get_meta(&"title_label") as Label).add_theme_font_size_override("font_size", 18)
	_detail_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_tag_slot.add_child(_detail_tag)
	_detail_tag_slot.custom_minimum_size = _detail_tag.get_combined_minimum_size()
	_detail_tag.size = _detail_tag_slot.custom_minimum_size
	var showcase_size: int = SaveManager.profile_showcase().size()
	var full: bool = showcase_size >= SaveManager.SHOWCASE_MAX
	_detail_kicker.visible = false
	_replace_box.visible = false
	if entry.is_locked():
		_set_chip(Localization.t(LOCKED_TEXT), UiKit.icon_texture("lock"), UiTokens.NAVY_PURPLE, UiTokens.GOLD)
		_detail_note.text = Localization.t(NOTE_LOCKED, [entry.price])
		_set_button(_detail_primary, SHOP_TEXT, SquishyButton.Kind.PRIMARY, true)
		_detail_secondary.visible = false
	elif entry.showcased:
		_set_chip(Localization.t(SHOWCASED_TEXT), STAR_ART, UiTokens.GOLD, UiTokens.TEXT_PRIMARY)
		_detail_note.text = Localization.t(NOTE_AVATAR) if entry.showcase_slot == 0 \
			else Localization.t(NOTE_SLOT, [entry.showcase_slot + 1])
		if entry.showcase_slot > 0:
			_set_button(_detail_primary, AVATAR_TEXT, SquishyButton.Kind.PRIMARY, true)
			_set_button(_detail_secondary, REMOVE_TEXT, SquishyButton.Kind.SECONDARY, true)
		else:
			_set_button(_detail_primary, REMOVE_TEXT, SquishyButton.Kind.SECONDARY, true)
			_detail_secondary.visible = false
	else:
		_set_chip(Localization.t(OWNED_TEXT), UiKit.icon_texture("check"), UiTokens.MINT, UiTokens.TEXT_ON_ACCENT)
		_detail_note.text = Localization.t(NOTE_OWNED_FULL, [showcase_size, SaveManager.SHOWCASE_MAX]) if full \
			else Localization.t(NOTE_OWNED, [SaveManager.SHOWCASE_MAX])
		_set_button(_detail_primary, ADD_TEXT, SquishyButton.Kind.PRIMARY, true)
		_detail_secondary.visible = false
	if _replacing and not entry.is_locked() and not entry.showcased and full:
		_show_replace_step()
	else:
		# Değiştirme artık geçerli değil (vitrin boşaldı / parça vitrine girdi).
		_replacing = false
	UiKit.modal_relayout(_detail_frame)


## Değiştirme adımı: vitrindeki parçalar yuva sırasıyla; altlıkta yalnız VAZGEÇ.
func _show_replace_step() -> void:
	var showcase: Array[SkinEntry] = SkinEntry.showcase_entries()
	_detail_kicker.text = Localization.t(REPLACE_KICKER, [showcase.size(), SaveManager.SHOWCASE_MAX])
	_detail_kicker.visible = true
	_detail_note.text = Localization.t(REPLACE_NOTE)
	for i in _replace_tiles.size():
		var tile: Button = _replace_tiles[i]
		if i < showcase.size():
			tile.visible = true
			(tile.get_meta(&"swatch") as SkinSwatch).setup(showcase[i])
			(tile.get_meta(&"name_label") as Label).text = showcase[i].display_name
			tile.set_meta(&"skin_id", showcase[i].id)
		else:
			tile.visible = false
	_replace_box.visible = true
	_detail_primary.visible = false
	_set_button(_detail_secondary, CANCEL_TEXT, SquishyButton.Kind.SECONDARY, true)


func _set_chip(text: String, icon: Texture2D, fill: Color, text_color: Color) -> void:
	_detail_chip.add_theme_stylebox_override("panel",
		UiKit.style("frame_round20", fill, Vector4(12, 3, 14, 5)))
	_detail_chip_icon.texture = icon
	_detail_chip_icon.self_modulate = text_color if icon != STAR_ART else Color.WHITE
	_detail_chip_label.text = text
	_detail_chip_label.add_theme_color_override("font_color", text_color)


## `key`: çeviri anahtarı (ADD_TEXT …).
func _set_button(button: SquishyButton, key: String, kind: SquishyButton.Kind, shown: bool) -> void:
	button.visible = shown
	button.set_title(Localization.t(key))
	button.set_kind(kind)


func _actions_locked() -> bool:
	return Time.get_ticks_msec() < _action_lock_until


func _lock_actions() -> void:
	_action_lock_until = Time.get_ticks_msec() + ACTION_LOCK_MSEC


func _on_detail_primary() -> void:
	if _actions_locked() or not _gesture_ok(_detail_primary):
		return
	var entry: SkinEntry = SkinEntry.find(_detail_id)
	if entry == null:
		return
	_lock_actions()
	if entry.is_locked():
		var target: StringName = entry.id
		close_detail(false)
		shop_skin_requested.emit(target)
		return
	if entry.showcased:
		if entry.showcase_slot > 0:
			if SaveManager.showcase_make_first(entry.id):
				_celebrate()
		else:
			_remove_from_showcase(entry.id)
		return
	match SaveManager.showcase_add(entry.id):
		SaveManager.ShowcaseResult.ADDED:
			_celebrate()
		SaveManager.ShowcaseResult.FULL:
			# Sessiz değiştirme YOK: oyuncu hangi yuvanın değişeceğini seçer.
			_replacing = true
			AudioManager.play(&"ui_select")
			_apply_detail(entry)


func _on_detail_secondary() -> void:
	if _actions_locked() or not _gesture_ok(_detail_secondary):
		return
	_lock_actions()
	if _replacing:
		_replacing = false
		_refresh_detail()
		return
	var entry: SkinEntry = SkinEntry.find(_detail_id)
	if entry != null and entry.showcased:
		_remove_from_showcase(entry.id)


## Dokunuş sesi basışta (candy buton `UiMotion.attach_press`) — ikinci kez çalınmaz.
func _remove_from_showcase(skin_id: StringName) -> void:
	SaveManager.showcase_remove(skin_id)


func _on_replace_slot(slot: int) -> void:
	if _actions_locked() or not _replacing or slot >= _replace_tiles.size() or not _gesture_ok(_replace_tiles[slot]):
		return
	var tile: Button = _replace_tiles[slot]
	if not tile.has_meta(&"skin_id"):
		return
	var old_id: StringName = tile.get_meta(&"skin_id")
	_replacing = false
	_lock_actions()
	if SaveManager.showcase_replace(old_id, _detail_id):
		_celebrate()
	else:
		_refresh_detail()


## Vitrin değişti (bu ekran ya da başka bir yer): kartlar, başlık, açık detay.
func _on_showcase_changed(_ids: Array) -> void:
	for card in _cards:
		card.refresh()
	_refresh_header()
	_refresh_detail()


## Vitrine eklendi / avatar oldu: sanat pop + yıldız patlaması + onay sesi.
func _celebrate() -> void:
	if not visible or not _detail.visible:
		return
	AudioManager.play(&"ui_equip")
	Haptics.light()
	_detail_stage.celebrate()
	var card: CollectionSkinCard = _card_by_id.get(String(_detail_id))
	if card != null:
		UiMotion.pop(card.showcase_plate(), 1.2)
	if _burst_tween != null and _burst_tween.is_valid():
		_burst_tween.kill()
	var art: Control = _detail_stage.art_box()
	var center: Vector2 = art.global_position + art.size * 0.5 - _fx.global_position
	_burst_tween = create_tween()
	_burst_tween.set_parallel(true)
	for i in _burst.size():
		var star: TextureRect = _burst[i]
		var angle: float = TAU * float(i) / float(_burst.size()) - PI * 0.5
		var dir := Vector2(cos(angle), sin(angle))
		star.visible = true
		star.modulate = Color(UiTokens.GOLD_BRIGHT, 1.0)
		star.position = center + dir * 50.0 - star.size * 0.5
		star.scale = Vector2.ONE * 0.5
		_burst_tween.tween_property(star, "position", center + dir * 150.0 - star.size * 0.5, BURST_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_burst_tween.tween_property(star, "scale", Vector2.ONE * 1.1, BURST_TIME * 0.4)
		_burst_tween.tween_property(star, "modulate:a", 0.0, BURST_TIME * 0.5).set_delay(BURST_TIME * 0.5)
	_burst_tween.chain().tween_callback(func() -> void:
		for star in _burst:
			star.visible = false)


## Albüm kurulmadan kazanılan parça (Main'in ertelenen sekmesi): sinyal gelmiş gibi işlenir.
func note_skin_granted(skin_id: StringName) -> void:
	_on_skin_granted(skin_id)


func _on_skin_granted(skin_id: StringName) -> void:
	if not visible:
		# Sekme açılınca refresh() geliyor (main.gd); o anda albümde öne alınır.
		_pending_focus = skin_id
		_has_pending_focus = true
		return
	for card in _cards:
		card.refresh()
	_refresh_header()
	_refresh_detail()
	focus_card(skin_id)


## Android geri: açık değiştirme adımı → detaya; açık detay → kapat (true);
## değilse main.gd Ana Sayfa'ya döner (false). Geri tuşu eylem kilidine
## takılmaz (yazma yapmaz).
func handle_back() -> bool:
	if _detail.visible:
		if _replacing:
			_replacing = false
			AudioManager.play(&"ui_tap")
			_refresh_detail()
		else:
			close_detail()
		return true
	return false


# --- Dokunuş sahipliği (TASK/054) ----------------------------------------------

## Koleksiyon düğmesinin dokunuşu, basışın başladığı ve HÂLÂ ekranda olan yüzeye aittir. Godot (4.6) basılı bir
## düğmenin fare odağını düşürürken — düğme gizlenince (Android GERİ, sekme değişimi, detay kapanışı) ya da pencere
## odağı gidince (Android onPause: arka plan, ekran kilidi, arama) — ona iç aygıtlı sentetik bir bırakış yollar; son
## girdi işlenmemişse (cihazda GERİ tuşunun kendisi ya da bir ses tuşu; masaüstünde parmak titremesi) BaseButton bunu
## `pressed` sayar — gizli albümde detay açılır, kapanmış detayın vitrin eylemi kayda yazar, GERİ'den sonra Mağaza'ya
## gidilirdi. Android ACTION_CANCEL bırakışını da `pressed` sayar (iptal bayrağına bakmaz). Bu yüzden:
## (1) eylem yalnız `_gesture_ok`'ta: düğme hâlâ ekranda VE basış varsa onun gerçek, iptal edilmemiş bırakışı görüldü
##     (`gui_input`'tan: sentetik bırakış bu sinyali yaymaz, gerçek olay BaseButton'dan önce gelir). Basışsız gelen
##     `pressed` (kodla yayılan, erişilebilirlik tıklaması) yalnız görünürlükten geçer;
## (2) basılıyken gizlenen düğmenin basışı genel API'yle hemen bitirilir — `visibility_changed` CanvasItem
##     bildiriminde, Control'ün gizleme işinden (sentetik bırakış) ÖNCE yayılır; odak kaybında bırakış düşerse basış
##     `_notification`'da biter. Basılı durum asılı kalmaz (kalsaydı sonraki basış button_down / dokunuş sesi / basış
##     ölçeği üretmezdi).
## Not: Android uzun basış = sağ tık (enable_long_press_as_right_click) KAPALI kalmalı — açılırsa motor uzun basışta
## ACTION_CANCEL üretir, uzun tutuşlar sessizce eylemsiz kalır.
func _own_gesture(button: BaseButton) -> void:
	button.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT:
			button.set_meta(META_GESTURE_RELEASED, not click.pressed and not click.canceled))
	button.button_down.connect(func() -> void: button.set_meta(META_GESTURE_HELD, true))
	button.button_up.connect(func() -> void: button.set_meta(META_GESTURE_HELD, false))
	button.visibility_changed.connect(func() -> void:
		if not button.is_visible_in_tree() and button.get_meta(META_GESTURE_HELD, false):
			_end_press(button))


## Bu düğmenin `pressed`'i eylem üretebilir: düğme hâlâ ekranda VE (basış yok YA DA basışın gerçek bırakışı görüldü).
func _gesture_ok(button: BaseButton) -> bool:
	return button.is_visible_in_tree() and (not button.get_meta(META_GESTURE_HELD, false)
		or button.get_meta(META_GESTURE_RELEASED, false))


## Pencere odağı gitti: kök Viewport fare odağını bu bildirimden ÖNCE düşürdü; bırakışı düşen (son girdi işlenmişti)
## basılı düğmenin basışı burada biter.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for button: Node in find_children("*", "BaseButton", true, false):
			if button.get_meta(META_GESTURE_HELD, false):
				_end_press(button as BaseButton)


## Basılı düğmenin basışını (gizlenince / odak kaybında) bitirir: `disabled` basış durumunu (press_attempt /
## pressing_inside / pressed_down_with_focus) sıfırlar ve button_up yayar (UiMotion basış ölçeğini bırakır); eylem
## üretmez.
static func _end_press(button: BaseButton) -> void:
	if button.disabled:
		return
	button.disabled = true
	button.disabled = false


# --- Dokular (programatik, asset yok) ----------------------------------------

static func _band_gradient(top: Color, bottom: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([top, top, bottom])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 128
	return tex


## Albüm dikişi: başlığın altında kartların kırpıldığı çizgi — ortası koyu,
## iki yana sıfıra solan yumuşak bant.
static func _seam_gradient(peak: Color, peak_at: float = 0.5) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, peak_at, 1.0])
	gradient.colors = PackedColorArray([Color(peak, 0.0), peak, Color(peak, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 128
	return tex


## Yumuşak erik vignette (Harita/Mağaza ile aynı): merkez temiz, kenarlar koyu.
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

## TASK/057: küresel gezinme kabuğunun alt payı (tuval px): galerinin son satırı kabuğun üstüne kayar.
func set_nav_inset(px: float) -> void:
	_nav_inset = maxf(px, 0.0)
	_layout()


## TASK/057: ekran içi pencere açık mı (parça detayı) — açıkken gezinme kabuğu gizlenir.
func has_open_overlay() -> bool:
	return _detail != null and _detail.visible


func _layout_with_safe_top(safe_top: float) -> void:
	_safe_top_override = safe_top
	_layout()


func top_bar() -> ScreenTopBar:
	return _bar


func scroll() -> ScrollContainer:
	return _scroll


func header() -> Control:
	return _header


func header_count_text() -> String:
	return _header_count.text


func header_bar() -> ProgressBar:
	return _header_bar


func showcase_chip_text() -> String:
	return _showcase_chip_label.text


## Rarity sayacı ("YAYGIN 3/8") — TASK/064'ten beri albümün rarity alt başlığından (hap + sayaç).
func rarity_chip_text(rarity: SkinData.Rarity) -> String:
	var header: Control = _rarity_headers.get(int(rarity))
	return "%s %s" % [SectionMarker.title_text(header), (header.get_meta(&"count_label") as Label).text]


func rarity_header(rarity: SkinData.Rarity) -> Control:
	return _rarity_headers.get(int(rarity))


func cards() -> Array[CollectionSkinCard]:
	return _cards


func card(skin_id: StringName) -> CollectionSkinCard:
	return _card_by_id.get(String(skin_id))


func section_headers() -> Array[Control]:
	return _headers


func is_detail_open() -> bool:
	return _detail.visible


func is_replacing() -> bool:
	return _detail.visible and _replacing


func detail_id() -> StringName:
	return _detail_id


func detail_frame() -> Control:
	return _detail_frame


func detail_stage() -> CollectibleStage:
	return _detail_stage


func detail_name_text() -> String:
	return _detail_name.text


func detail_rarity_text() -> String:
	return (_detail_tag.get_meta(&"title_label") as Label).text if _detail_tag != null else ""


func detail_state_text() -> String:
	return _detail_chip_label.text


func detail_note_text() -> String:
	return _detail_note.text


func detail_primary() -> SquishyButton:
	return _detail_primary


func detail_secondary() -> SquishyButton:
	return _detail_secondary


func detail_primary_text() -> String:
	return _detail_primary.title() if _detail_primary.visible else ""


func detail_secondary_text() -> String:
	return _detail_secondary.title() if _detail_secondary.visible else ""


func detail_kicker_text() -> String:
	return _detail_kicker.text if _detail_kicker.visible else ""


func replace_tiles() -> Array[Button]:
	return _replace_tiles


func haze() -> TextureRect:
	return _haze
