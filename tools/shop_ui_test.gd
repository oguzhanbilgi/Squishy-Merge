extends Node
## Mağaza V3 (TASK/062 Phase 1A; M8.6-05 dükkânının yerine) regresyon testi. Headless, kaydı byte-identical geri koyar.
##
##   godot --headless --audio-driver Dummy --path . res://tools/shop_ui_test.tscn
##
## Kontroller: yapı (ScreenTopBar + "MAĞAZA", "+" / geri oku / sekme çubuğu yok, gerçek ScrollContainer, sabit kategori
## çubuğu ÜCRETSİZ · GÜÇLER · KOLEKSİYON, üç bölüm plakası, GÜNLÜK özellik kartı, tam 4 güç kartı 2 sütun / 20 parça
## kartı 4 rarity ızgarasında 3 sütun, eski M8.6 parçası yok); güç verisi (kanonik fiyatlar 120/180/100/160 fiyat
## CTA'sında, stok YALNIZ rakam, Türkçe büyük harf ad, mekanik onay penceresinde); V3 ölçüler (kart 328 / 216, CTA ≥ 84 /
## 64, sanat 124 / 144, stok kabarcığı kuyunun omzunda, rarity kenarı / halesi / pırıltısı, gerçek sahiplik sayaçları);
## kategori gezinmesi (cip → bölüm, kaydırma → cip, ilk / son bölüm, ÜCRETSİZ gizliyken cip yok); satın alma (yeter →
## V3 onay → tek transaction, sonuç PURCHASED, plaka; yetmez → hiçbir şey değişmez + "HAMUR YETMİYOR · N EKSİK"; onay
## kapatmak harcamaz); parçalar (50/150/400/900, sahip ≠ satılık, tek SAHİPSİN, TAKILI yok, vitrine otomatik ekleme yok);
## fiyat CTA'sı üzerinden sürükleme (06.3: kaydırır, onay açılmaz, kayıt değişmez, basılı kalmaz; dokunuş tam bir onay);
## rotalar + Android geri; dört pencere + A36 payı; kayıt dosyası değişmez; kaynak hijyeni + sahte ürün / paket / reklam
## ürünü / gerçek para fiyatı yok.
##
## Store V4 (release sprint): Mağaza metinleri `localization/store.csv` anahtarlarından. Bu test onaylı Shop V3'ün TÜRKÇE
## metnini doğrular: store.csv çevirileri test içinde kaydedilir (LOC yükleyicisi entegre olunca da zararsız) ve dil "tr"
## yapılır; sonda "en"e dönülür. Main'e billing servisi verilmez (bayrak KAPALI yolu) → ücretli düğüm / metin YOK.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STORE_LOCALE: GDScript = preload("res://tools/store_locale.gd")
const VIEWS: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1560),
	Vector2i(540, 960), Vector2i(1080, 2340)]
## A36 punch-hole: 92 px fiziksel / 1.5 = 61 tuval px (M8.6-02 cihaz kapısı).
const A36_SAFE_TOP: float = 61.0
const RUNTIME_FILES: Array[String] = [
	"res://scripts/ui/shop_screen.gd", "res://scripts/ui/shop_power_card.gd",
	"res://scripts/ui/shop_skin_card.gd", "res://scripts/ui/shop_category_bar.gd", "res://scripts/ui/screen_top_bar.gd",
	"res://scenes/ui/shop_screen.tscn", "res://assets/visual/ui_theme.tres",
	"res://scripts/ui/shop_store.gd", "res://scripts/ui/store_product_card.gd", "res://scripts/ui/store_product_art.gd",
	"res://scripts/ui/store_purchase_dialog.gd", "res://scripts/ui/store_billing_port.gd",
	"res://scripts/ui/store_text.gd", "res://localization/store.csv",
]
const FORBIDDEN: Array[String] = ["_visual_source", "layerlab_spike", "layerlab_casual_game", "unitypackage"]
## Sahte monetizasyon: gerçek para, indirim, gem, reklamsız, paket, abonelik (Phase 1A: Başlangıç Paketi / billing YOK).
const FAKE_MONETIZATION: Array[String] = ["TRY", "₺", "USD", "$", "indirim", "İndirim", "%",
	"gem", "Gem", "Reklamsız", "reklamsız", "Starter", "starter", "Paket", "paket", "PAKET", "abonelik",
	"Best", "Popular", "Popüler", "No Ads"]
const EXPECTED_POWER_PRICES: Dictionary = {
	PowerUp.Type.BOMB: 120, PowerUp.Type.UPGRADE: 180,
	PowerUp.Type.SHAKE: 100, PowerUp.Type.CLEAR_SMALL: 160,
}
const EXPECTED_SKIN_PRICES: Dictionary = {
	SkinData.Rarity.COMMON: 50, SkinData.Rarity.RARE: 150,
	SkinData.Rarity.EPIC: 400, SkinData.Rarity.LEGENDARY: 900,
}
const RARITIES: Array = [SkinData.Rarity.COMMON, SkinData.Rarity.RARE, SkinData.Rarity.EPIC, SkinData.Rarity.LEGENDARY]

var _fails: int = 0
var _checks: int = 0
var _saved: Dictionary = {}
var _save_bytes: PackedByteArray = PackedByteArray()
var _had_save: bool = false
var _main: Node2D
## Test bitti mi: `_exit_tree` bundan önce gelirse kayıt yine de geri konur ve FAIL basılır.
var _finished: bool = false
## Onay penceresinin açılma sayısı (visibility_changed; lambda kopya tutar, sayaç üye olmalı).
var _confirm_opens: int = 0
## Beklenen tuval: pencere → tuval (720 geniş, yükseklik oranla).
const EXPECTED_CANVAS: Dictionary = {
	Vector2i(720, 1280): Vector2(720, 1280), Vector2i(720, 1560): Vector2(720, 1560),
	Vector2i(540, 960): Vector2(720, 1280), Vector2i(1080, 2340): Vector2(720, 1560),
}


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı (parça adları / rarity, LOC-2 grup B)
	# doğrular → dil açıkça tr (kaydedilmez).
	Localization.apply("tr", false)
	# Otomatik GÜNLÜK ÖDÜLLER penceresi (M8.9-02) bu harness'in konusu değil.
	DailyRewards.auto_popup_enabled = false
	# Store V4: onaylı Türkçe Shop V3 metni (store.csv "tr" sütunu).
	_c("store.csv çevirileri kaydedildi (en + tr), dil tr", STORE_LOCALE.register() == 2)
	STORE_LOCALE.use("tr")
	await get_tree().process_frame
	_saved = SaveManager.data.duplicate(true)
	var save_path: String = SaveManager.SAVE_PATH
	_had_save = FileAccess.file_exists(save_path)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(save_path)
	# Günlük ödül bugün alınmış gibi: main._ready kayda yazmasın.
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()
	# M8.10: bu harness KABUĞU ölçüyor — onboarding tamamlanmış olmalı, yoksa Main ilk açılış tutorial'ına girer.
	SaveManager.data["onboarding_completed"] = true
	_apply_mid()
	# Bekçi: test 150 s'de bitmezse (askı) kayıt geri konur, çıkış 2.
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 150 s'de bitmedi — kayıt geri kondu")
			SaveManager.data = _saved
			_restore_save_file()
			get_tree().quit(2))

	get_window().size = Vector2i(720, 1000)
	await get_tree().process_frame
	await _resize(VIEWS[0])
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	var shop: CanvasLayer = _main._screens[3]

	print("-- yapı")
	_main._show_tab(3)
	await get_tree().process_frame
	await get_tree().process_frame
	var bar: ScreenTopBar = shop.top_bar()
	_c("üst satır ScreenTopBar, geri oku yok (TASK/057), Hamur PanelHomePill", bar != null and bar.back_button() == null
		and (bar.pill().get_meta(&"pill") as PanelContainer).theme_type_variation == &"PanelHomePill")
	_c("Mağaza kaynağında geri oku yok (home_requested / back_button() yok), ScreenTopBar'da back_pressed yok",
		not FileAccess.get_file_as_string("res://scripts/ui/shop_screen.gd").contains("home_requested")
		and not FileAccess.get_file_as_string("res://scripts/ui/shop_screen.gd").contains("back_button()")
		and not FileAccess.get_file_as_string("res://scripts/ui/screen_top_bar.gd").contains("back_pressed"))
	_c("başlık 'MAĞAZA' (noktalı İ, Ğ) pembe HeaderRibbon", bar.title_text() == "MAĞAZA"
		and bar.title_plate().theme_type_variation == &"HeaderRibbon")
	_c("Mağaza'da Hamur pill'inde '+' YOK (kendine giden rota yok)", bar.add_button() == null
		and _count_variation(shop, &"ButtonHomeAdd") == 0 and _count_variation(shop, &"ButtonResourceAdd") == 0)
	_c("Mağaza'da sekme çubuğu YOK", _main.get_node_or_null("TabBar") == null and not ("_tabs" in _main))
	_c("gerçek ScrollContainer (yatay kapalı, dikey kaydırma açık, çubuk gizli)", shop.scroll() != null
		and shop.scroll().horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
		and shop.scroll().vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER)
	var cats: ShopCategoryBar = shop.category_bar()
	_c("kategori çubuğu: ÜCRETSİZ · GÜÇLER · KOLEKSİYON (sırayla), SABİT (Root'ta, kaydırma içeriğinde DEĞİL), ≥ 64 px",
		cats != null and cats.keys() == [&"free", &"powers", &"collection"] and cats.get_parent() == shop.get_node("Root")
		and not shop.scroll().is_ancestor_of(cats)
		and cats.chip(&"free").title_text() == "ÜCRETSİZ" and cats.chip(&"powers").title_text() == "GÜÇLER"
		and cats.chip(&"collection").title_text() == "KOLEKSİYON" and cats.chip(&"powers").size.y >= 64.0)
	var headers: Array[Control] = shop.section_headers()
	_c("üç bölüm işareti: ÜCRETSİZ, GÜÇLER, KOLEKSİYON (KOLEKSİYON sayaç aksesuarlı)", headers.size() == 3
		and (headers[0].get_meta(&"title_label") as Label).text == "ÜCRETSİZ"
		and (headers[1].get_meta(&"title_label") as Label).text == "GÜÇLER"
		and (headers[2].get_meta(&"title_label") as Label).text == "KOLEKSİYON"
		and headers[2].has_meta(&"accessory"))
	var markers_light: bool = true
	for header in headers:
		var title_label: Label = header.get_meta(&"title_label")
		# Phase 1A.1: kategori cipinin büyük mor plaka tekrarı YOK — panel / plaka yok (sayaç aksesuarı hariç), <= 40 px, yazı
		# cip yazısından küçük.
		var panels: Array[Node] = header.find_children("*", "PanelContainer", false, false)
		if header.has_meta(&"accessory"):
			panels.erase(header.get_meta(&"accessory"))
		if header.has_meta(&"plate") or not panels.is_empty() \
				or header.get_combined_minimum_size().y > 40.0 \
				or title_label.get_theme_font_size("font_size") >= ShopCategoryBar.TEXT_SIZE:
			markers_light = false
	_c("bölüm işaretleri HAFİF (Phase 1A.1): büyük oval plaka yok, ≤ 40 px, başlık < cip yazısı (%d)"
		% ShopCategoryBar.TEXT_SIZE, markers_light)
	# Sprint wave 2: bölüm işaretleri paylaşılan SectionMarker.make ile kurulur — Phase 1A.1 ölçüsü birebir: 34 px, Baloo 20
	# açık lavanta, iki çizgi (alfa 0.30, 2 px), dokunma almaz; düğüm adları (FreeHeader / PowersHeader / SkinsHeader) aynen.
	var shared_ok: bool = headers.size() == 3
	var names: Array[String] = ["FreeHeader", "PowersHeader", "SkinsHeader"]
	for i in headers.size():
		var row: Control = headers[i]
		var title_label: Label = row.get_meta(&"title_label")
		var lines: Array[Node] = row.find_children("*", "ColorRect", false, false)
		var lines_ok: bool = lines.size() == 2
		for line: ColorRect in lines:
			lines_ok = (lines_ok and line.color.is_equal_approx(Color(UiTokens.LAVENDER_LIGHT, SectionMarker.LINE_ALPHA))
				and is_equal_approx(line.custom_minimum_size.y, 2.0))
		shared_ok = (shared_ok and i < names.size() and String(row.name) == names[i]
			and is_equal_approx(row.custom_minimum_size.y, SectionMarker.HEIGHT) and is_equal_approx(SectionMarker.HEIGHT, 34.0)
			and title_label.get_theme_font_size("font_size") == SectionMarker.TEXT_SIZE and SectionMarker.TEXT_SIZE == 20
			and title_label.get_theme_color("font_color").is_equal_approx(UiTokens.LAVENDER_LIGHT)
			and row.mouse_filter == Control.MOUSE_FILTER_IGNORE and lines_ok)
	_c("bölüm işaretleri paylaşılan SectionMarker (34 px, Baloo 20 açık lavanta, çizgi 0.30, IGNORE, adlar aynen)", shared_ok)
	_c("GÜNLÜK kartı: FeatureCard, başlık TEK kelime 'GÜNLÜK' (bölüm başlığını tekrarlamaz), AÇ CTA, alt yazı YOK, PASS",
		shop.daily_card() is FeatureCard and shop.daily_card().title_text() == "GÜNLÜK"
		and shop.daily_card().cta() != null and shop.daily_card().cta().title() == "AÇ"
		and shop.daily_card().subtitle_text() == "" and shop.daily_button().mouse_filter == Control.MOUSE_FILTER_PASS
		and shop.daily_status_text() != "")
	_c("tam 4 güç ürünü (ShopPowerCard), sırası PowerUp.all()", shop.power_cards().size() == 4
		and _count_class(shop, "ShopPowerCard") == 4 and shop.power_cards()[0].type() == PowerUp.Type.BOMB
		and shop.power_cards()[3].type() == PowerUp.Type.CLEAR_SMALL)
	_c("tam 20 parça kartı (ShopSkinCard), katalog sırası", shop.skin_cards().size() == SkinLibrary.total_count()
		and _count_class(shop, "ShopSkinCard") == 20 and shop.skin_cards()[0].skin_id() == &"common_01"
		and shop.skin_cards()[19].skin_id() == &"legendary_02")
	var grids_ok: bool = _grid_columns(shop, "PowerGrid") == 2
	for rarity in RARITIES:
		var grid: GridContainer = shop.skin_grid(int(rarity))
		grids_ok = grids_ok and grid != null and grid.columns == 3 \
			and grid.get_child_count() == SkinLibrary.by_rarity(rarity as SkinData.Rarity).size() \
			and shop.rarity_header(int(rarity)) != null and shop.rarity_header(int(rarity)).get_index() == grid.get_index() - 1
	_c("güçler 2 sütun; parçalar rarity alt başlığı + 3 sütun ızgara (Yaygın 8 · Nadir 6 · Epik 4 · Efsanevi 2)", grids_ok)
	_c("eski M8.6 parçaları yok (ButtonBuyLocked / PanelShopCard* / OwnedBadge / CandyButton / RichTextLabel / TabBar)",
		_count_variation(shop, &"ButtonBuyLocked") == 0 and _count_variation(shop, &"PanelShopCard") == 0
		and _count_variation(shop, &"PanelShopCardPower") == 0 and _count_variation(shop, &"OwnedBadge") == 0
		and _count_class(shop, "CandyButton") == 0 and _count_class(shop, "RichTextLabel") == 0
		and shop.get_node_or_null("TabBar") == null)
	_c("her güç kartı OWNER güç sanatını taşıyor (picto değil)", _power_art_ok(shop))
	_c("her parça kartı canlı önizleme (SkinSwatch) taşıyor", _count_class(shop, "SkinSwatch") >= 20)
	_c("üst satır Root'un son çocuğu (içeriğin ve kategori çubuğunun ÜSTÜNDE çizilir, sabit)",
		bar.get_parent() == shop.get_node("Root") and bar.get_index() == shop.get_node("Root").get_child_count() - 1)
	_c("Başlangıç Paketi / OfferCard / ödüllü reklam CTA'sı Mağaza'da YOK (Phase 1A; TASK/060 refill yalnız oyunda)",
		_count_class(shop, "OfferCard") == 0 and _count_rewarded_ad(shop) == 0)

	print("-- güç verisi (orta oyuncu: 335 Hamur, stok 3/1/0/2)")
	for card in shop.power_cards():
		var type: PowerUp.Type = card.type()
		var price: int = int(EXPECTED_POWER_PRICES[type])
		_c("%s: fiyat CTA'sı '%d' (Hamur ikonu + rakam, PowerUpEconomy ile aynı), ad '%s'" % [PowerUp.display_name(type),
			price, UiType.upper_tr(PowerUp.display_name(type))], card.price_text() == str(price)
			and PowerUpEconomy.price(type) == price and card.buy_button().kind() == SquishyButton.Kind.CURRENCY
			and card.name_text() == UiType.upper_tr(PowerUp.display_name(type)))
	_c("stok rozetleri kayıttan, YALNIZ rakam: 3 · 1 · 0 · 2", shop.power_card(PowerUp.Type.BOMB).stock_text() == "3"
		and shop.power_card(PowerUp.Type.UPGRADE).stock_text() == "1"
		and shop.power_card(PowerUp.Type.SHAKE).stock_text() == "0"
		and shop.power_card(PowerUp.Type.CLEAR_SMALL).stock_text() == "2")
	var power_text: String = ""
	for card in shop.power_cards():
		power_text += _collect_text(card)
	_c("güç kartlarında 'Stok' / '×' / 'x3' / 'Hamur' kelimesi / açıklama alt yazısı YOK (TEXT-LIGHT)",
		not power_text.contains("Stok") and not power_text.contains("×") and not power_text.contains("Hamur")
		and not power_text.contains("dumpling"))
	_c("stok 0 kart yine satılık (335 ≥ 100): NORMAL fiyat CTA'sı, disabled DEĞİL",
		shop.power_card(PowerUp.Type.SHAKE).is_affordable()
		and shop.power_card(PowerUp.Type.SHAKE).buy_button().state() == SquishyButton.State.NORMAL
		and not shop.power_card(PowerUp.Type.SHAKE).buy_button().disabled)
	_c("mekanik açıklamalar GERÇEK oyundan (onay penceresi): yok eder / üst seviye / sarsar / 1–%d. boy" %
		PowerUp.CLEAR_SMALL_MAX_TIER, ShopPowerCard.purpose(PowerUp.Type.BOMB).contains("yok eder")
		and ShopPowerCard.purpose(PowerUp.Type.UPGRADE).contains("üst seviye")
		and ShopPowerCard.purpose(PowerUp.Type.SHAKE).contains("sarsar")
		and ShopPowerCard.purpose(PowerUp.Type.CLEAR_SMALL).contains("1–%d. boy" % PowerUp.CLEAR_SMALL_MAX_TIER))
	_c("Hamur pill'i kayıttaki değeri gösteriyor (335)", (bar.pill().get_meta(&"value_label") as Label).text == "335")
	var bomb_buy_row: HBoxContainer = shop.power_card(PowerUp.Type.BOMB).buy_button().row()
	_c("fiyat CTA'sı eylemi gösterir (Phase 1A.1 Varyant B): küçük 'AL' (ikonun solunda) + Hamur ikonu + rakam, fiyat baskın",
		shop.power_card(PowerUp.Type.BOMB).buy_word_text() == "AL"
		and shop.power_card(PowerUp.Type.BOMB).price_text() == "120" and bomb_buy_row.get_child(0).name == &"Lead"
		and bomb_buy_row.get_child(1).name == &"Icon"
		and (bomb_buy_row.get_child(0) as Label).get_theme_font_size("font_size")
			< (bomb_buy_row.get_node("Price") as Label).get_theme_font_size("font_size"))

	print("-- stok × Hamur matrisi (Phase 1A.1: stok 0 ≠ satın alınamaz)")
	SaveManager.data["dough"] = 170
	SaveManager.data["powerups"] = {"bomb": 0, "upgrade": 0, "shake": 1, "clear_small": 12}
	shop.refresh()
	await get_tree().process_frame
	var matrix: Array = [[PowerUp.Type.BOMB, "0", true], [PowerUp.Type.UPGRADE, "0", false],
		[PowerUp.Type.SHAKE, "1", true], [PowerUp.Type.CLEAR_SMALL, "12", true]]
	for row: Array in matrix:
		var mcard: ShopPowerCard = shop.power_card(row[0])
		var enough: bool = row[2]
		_c("%s stok %s / Hamur %s: rakam net (beyaz), CTA %s" % [PowerUp.display_name(row[0]), row[1],
			"yeterli" if enough else "yetersiz", "NORMAL 'AL ● fiyat'" if enough else "INSUFFICIENT yalnız '● fiyat' (AL yok)"],
			mcard.stock_text() == row[1] and _stock_digit_color(mcard).is_equal_approx(UiTokens.TEXT_ON_DARK)
			and mcard.is_affordable() == enough and not mcard.buy_button().disabled
			and mcard.buy_button().state() == (SquishyButton.State.NORMAL if enough else SquishyButton.State.INSUFFICIENT)
			and mcard.buy_word_text() == ("AL" if enough else ""))
	_c("stok 0 kabarcığı stoklu kabarcıkla AYNI lacivert aile (gri / pasif görünüm yok)",
		shop.power_card(PowerUp.Type.BOMB).stock_fill_color() == shop.power_card(PowerUp.Type.CLEAR_SMALL).stock_fill_color()
		and shop.power_card(PowerUp.Type.BOMB).stock_fill_color() == UiTokens.NAVY_PURPLE)
	SaveManager.data["dough"] = 150
	SaveManager.data["powerups"] = {"bomb": 0, "upgrade": 1, "shake": 3, "clear_small": 12}
	shop.refresh()
	await get_tree().process_frame
	_c("stok 3 / Hamur yeterli (Sarsıntı, 150 ≥ 100): NORMAL 'AL'", shop.power_card(PowerUp.Type.SHAKE).stock_text() == "3"
		and shop.power_card(PowerUp.Type.SHAKE).buy_word_text() == "AL")
	shop.power_card(PowerUp.Type.BOMB).buy_button().pressed.emit()
	await get_tree().process_frame
	_c("stok 0 + yeterli Hamur → onay açılır ('STOK 0 → 1'), onaysız satın alma YOK", shop.is_confirm_open()
		and shop.confirm_stock_text() == "0 → 1" and SaveManager.powerup_count(PowerUp.Type.BOMB) == 0
		and SaveManager.dough() == 150)
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("stok 0'dan satın alma: PURCHASED, stok 1, Hamur 30, kabarcık '1'",
		shop.last_result() == SaveManager.PurchaseResult.PURCHASED and SaveManager.powerup_count(PowerUp.Type.BOMB) == 1
		and SaveManager.dough() == 30 and shop.power_card(PowerUp.Type.BOMB).stock_text() == "1")
	_c("30 Hamur: dört güç de yetersiz → hiçbirinde 'AL' yok, yalnız fiyat", _no_buy_word(shop))
	await get_tree().create_timer(0.4).timeout
	_apply_mid()
	shop.refresh()
	await get_tree().process_frame

	print("-- V3 ölçüler ve rarity dili")
	var bomb_card: ShopPowerCard = shop.power_card(PowerUp.Type.BOMB)
	var common_card: ShopSkinCard = shop.skin_card(&"common_03")
	var rare_card: ShopSkinCard = shop.skin_card(&"rare_03")
	var epic_card: ShopSkinCard = shop.skin_card(&"epic_02")
	var legendary_card: ShopSkinCard = shop.skin_card(&"legendary_01")
	_c("güç kartı 328 geniş (2 sütun: 24+328+16+328+24 = 720), fiyat CTA'sı NORMAL ≥ 84 (TOUCH_TARGET)",
		is_equal_approx(bomb_card.size.x, 328.0) and bomb_card.buy_button().size.y >= float(UiTokens.TOUCH_TARGET)
		and bomb_card.buy_button().size_class() == SquishyButton.SizeClass.NORMAL)
	_c("parça kartı 216 geniş (3 sütun: 24+216+12+216+12+216+24 = 720), fiyat CTA'sı ≥ 64 (TOUCH_COMPACT)",
		is_equal_approx(common_card.size.x, 216.0) and common_card.buy_button().size.y >= float(UiTokens.TOUCH_COMPACT)
		and common_card.buy_button().size.x >= 132.0)
	var power_art: TextureRect = bomb_card.well().get_meta(&"art")
	_c("güç sanatı 124 px kuyu 150 içinde (M8.6: 96 / 130)", is_equal_approx(power_art.size.x, 124.0)
		and is_equal_approx(bomb_card.well().size.x, 150.0))
	_c("parça önizlemesi 144 px, kartın ÜST yarısında ve gövdenin içinde (kırpma yok)",
		is_equal_approx(common_card.swatch().size.x, 144.0)
		and common_card.swatch().get_global_rect().get_center().y < common_card.get_global_rect().get_center().y
		and common_card.get_global_rect().grow(1.0).encloses(common_card.swatch().get_global_rect()))
	var badge_rect: Rect2 = bomb_card.stock_badge().get_global_rect()
	var well_rect: Rect2 = bomb_card.well().get_global_rect()
	_c("stok kabarcığı kuyunun sağ üst omzunda (kesişir), kartın içinde, ≥ 56 px",
		badge_rect.intersects(well_rect) and badge_rect.position.x > well_rect.get_center().x
		and badge_rect.position.y < well_rect.position.y + 20.0 and bomb_card.get_global_rect().encloses(badge_rect)
		and badge_rect.size.x >= 56.0)
	_c("rarity kenarı: Yaygın açık lavanta · Nadir mavi · Epik mor · Efsanevi altın",
		common_card.rim_color().is_equal_approx(UiTokens.LAVENDER_LIGHT)
		and rare_card.rim_color().b > rare_card.rim_color().r
		and epic_card.rim_color().is_equal_approx(UiTokens.RARITY_EPIC.lerp(Color.WHITE, 0.22))
		and legendary_card.rim_color().is_equal_approx(UiTokens.GOLD))
	_c("hale yalnız Epik + Efsanevi; pırıltı yalnız Efsanevi (her kart altına boğulmaz)",
		not common_card.halo().visible and not rare_card.halo().visible and epic_card.halo().visible
		and legendary_card.halo().visible and legendary_card.sparkles()[0].visible and not epic_card.sparkles()[0].visible)
	_c("parça halesi rarity renginde düşük alfa (≤ .3), önizlemenin arkasında",
		legendary_card.glow().self_modulate.a <= 0.3 and common_card.glow().get_index() < common_card.swatch().get_index())
	_c("KOLEKSİYON sayacı gerçek kayıttan '4/20'; rarity sayaçları YAYGIN 2/8 · NADİR 1/6 · EPİK 1/4 · EFSANEVİ 0/2",
		shop.collection_count_text() == "4/20"
		and _rarity_count(shop, SkinData.Rarity.COMMON) == "2/8" and _rarity_count(shop, SkinData.Rarity.RARE) == "1/6"
		and _rarity_count(shop, SkinData.Rarity.EPIC) == "1/4" and _rarity_count(shop, SkinData.Rarity.LEGENDARY) == "0/2")
	_c("rarity alt başlıkları Türkçe büyük harf: YAYGIN / NADİR / EPİK / EFSANEVİ",
		(shop.rarity_header(SkinData.Rarity.COMMON).get_meta(&"title_label") as Label).text == "YAYGIN"
		and (shop.rarity_header(SkinData.Rarity.RARE).get_meta(&"title_label") as Label).text == "NADİR"
		and (shop.rarity_header(SkinData.Rarity.EPIC).get_meta(&"title_label") as Label).text == "EPİK"
		and (shop.rarity_header(SkinData.Rarity.LEGENDARY).get_meta(&"title_label") as Label).text == "EFSANEVİ")

	print("-- kategori gezinmesi")
	shop.scroll().scroll_vertical = 0
	await get_tree().process_frame
	_c("en üstte ÜCRETSİZ seçili", cats.selected() == &"free" and cats.chip(&"free").is_selected()
		and not cats.chip(&"powers").is_selected())
	cats.chip(&"powers").pressed.emit()
	await _settle(0.6)
	var powers_y: float = shop.section_header(&"powers").get_global_rect().position.y
	_c("GÜÇLER cipi → GÜÇLER başlığı sabit bölgenin hemen altında (y %d ≈ %d), cip seçili, tek Mağaza" % [int(powers_y),
		int(shop.content_top())], absf(powers_y - shop.content_top()) <= 2.0 and cats.selected() == &"powers"
		and _count_children_of_scene(_main, "res://scenes/ui/shop_screen.tscn") == 1 and _main._active_tab == 3)
	cats.chip(&"collection").pressed.emit()
	await _settle(0.6)
	var coll_y: float = shop.section_header(&"collection").get_global_rect().position.y
	_c("KOLEKSİYON cipi → KOLEKSİYON başlığı üstte (y %d), cip seçili" % int(coll_y),
		absf(coll_y - shop.content_top()) <= 2.0 and cats.selected() == &"collection")
	shop.scroll().scroll_vertical = int(shop.section_header(&"powers").position.y) + 60
	await get_tree().process_frame
	_c("elle kaydırma GÜÇLER bölümüne → cip kaydırmayı izler (GÜÇLER)", cats.selected() == &"powers")
	shop.scroll().scroll_vertical = 100000
	await get_tree().process_frame
	_c("içerik sonu → KOLEKSİYON", cats.selected() == &"collection")
	cats.chip(&"free").pressed.emit()
	await _settle(0.6)
	_c("ÜCRETSİZ cipi → en üst (kaydırma 0), ÜCRETSİZ seçili", shop.scroll().scroll_vertical == 0
		and cats.selected() == &"free")
	SaveManager.data["onboarding_completed"] = false
	shop.refresh()
	await get_tree().process_frame
	_c("onboarding bitmeden: ÜCRETSİZ bölümü + cipi GİZLİ, en üstte GÜÇLER seçili", not shop.daily_card().visible
		and not cats.chip(&"free").visible and cats.selected() == &"powers")
	SaveManager.data["onboarding_completed"] = true
	shop.refresh()
	await get_tree().process_frame
	_c("onboarding sonrası ÜCRETSİZ geri geldi, en üstte seçili", shop.daily_card().visible and cats.chip(&"free").visible
		and cats.selected() == &"free")

	print("-- satın alma (kanonik tek transaction)")
	_apply_mid()
	shop.refresh()
	await get_tree().process_frame
	var bomb: ShopPowerCard = shop.power_card(PowerUp.Type.BOMB)
	var dough_before: int = SaveManager.dough()
	var stock_before: int = SaveManager.powerup_count(PowerUp.Type.BOMB)
	bomb.buy_button().pressed.emit()
	await get_tree().process_frame
	_c("fiyat CTA'sı → onay penceresi açılır, satın alma HENÜZ yok", shop.is_confirm_open()
		and SaveManager.dough() == dough_before and SaveManager.powerup_count(PowerUp.Type.BOMB) == stock_before)
	_c("onay: kurdele 'BOMBA', mekanik, STOK '3 → 4', fiyat '120', bakiye '335 → 215'",
		shop.confirm_title_text() == "BOMBA" and shop.confirm_detail_text() == ShopPowerCard.purpose(PowerUp.Type.BOMB)
		and shop.confirm_stock_text() == "3 → 4" and shop.confirm_price_text() == "120"
		and shop.confirm_balance_text() == "335 → 215")
	_c("onay V3 (confirm_shell): SATIN AL = nane para birimi CTA'sı (Hamur ikonu), VAZGEÇ ikincil, X oturmuş, ≥ 84 px",
		shop.confirm_yes_button().title() == "SATIN AL" and shop.confirm_yes_button().kind() == SquishyButton.Kind.CURRENCY
		and shop.confirm_no_button().title() == "VAZGEÇ" and shop.confirm_no_button().kind() == SquishyButton.Kind.SECONDARY
		and shop.confirm_yes_button().size.y >= 84.0 and shop.confirm_frame().get_meta(&"close_button") != null
		and (shop.confirm_frame().get_meta(&"close_button") as Control).has_meta(&"seat_ring"))
	_c("onay açıkken gezinme kabuğu gizli", not _main.global_nav().visible and shop.has_open_overlay())
	shop.confirm_no_button().pressed.emit()
	await get_tree().process_frame
	_c("VAZGEÇ → pencere kapanır, hiçbir şey harcanmaz, kabuk geri", not shop.is_confirm_open()
		and SaveManager.dough() == dough_before and SaveManager.powerup_count(PowerUp.Type.BOMB) == stock_before
		and _main.global_nav().visible)
	bomb.buy_button().pressed.emit()
	await get_tree().process_frame
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(save_path) if FileAccess.file_exists(save_path) else PackedByteArray()
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("SATIN AL → sonuç PURCHASED, Hamur tam fiyat düştü (335 → 215), stok 3 → 4, kart rozeti '4'",
		shop.last_result() == SaveManager.PurchaseResult.PURCHASED and SaveManager.dough() == dough_before - 120
		and SaveManager.powerup_count(PowerUp.Type.BOMB) == stock_before + 1 and bomb.stock_text() == "4")
	_c("bakiye pill'i anında kanonik model (215)", (bar.pill().get_meta(&"value_label") as Label).text == "215")
	# Plaka 0.12 s'de belirir (UiMotion.toast) — görünürlük o süreden sonra okunur.
	await get_tree().create_timer(0.13).timeout
	_c("onay kapandı, kısa başarı plakası 'BOMBA +1'", not shop.is_confirm_open() and shop.is_toast_visible()
		and shop.toast_text() == "BOMBA +1")
	var written: Dictionary = _read_save_file()
	_c("dosyadaki Hamur ve stok tutarlı (215 / bomb 4 — tek transaction sonucu)",
		int(written.get("dough", -1)) == 215 and int((written.get("powerups", {}) as Dictionary).get("bomb", -1)) == 4)
	_c("kayıt dosyası yazıldı", FileAccess.get_file_as_bytes(save_path) != file_before)
	_c("diğer kartlar da tazelendi (215 ≥ 180: hepsi satılık)", shop.power_card(PowerUp.Type.UPGRADE).is_affordable())

	print("-- yetersiz Hamur")
	_apply_mid()
	SaveManager.data["dough"] = 80
	shop.refresh()
	await get_tree().process_frame
	_c("80 Hamur: dört güç kartı INSUFFICIENT (dokunulabilir soluk — disabled DEĞİL)", _all_power_locked(shop)
		and not bomb.buy_button().disabled)
	var stock_poor: int = SaveManager.powerup_count(PowerUp.Type.BOMB)
	file_before = FileAccess.get_file_as_bytes(save_path)
	bomb.buy_button().pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("yetmezken fiyat CTA'sı → onay AÇILMAZ, satın alma YOK", not shop.is_confirm_open()
		and SaveManager.dough() == 80 and SaveManager.powerup_count(PowerUp.Type.BOMB) == stock_poor)
	await get_tree().create_timer(0.13).timeout
	_c("geri bildirim 'HAMUR YETMİYOR · 40 EKSİK', kart sallanıyor", shop.is_toast_visible()
		and shop.toast_text() == "HAMUR YETMİYOR · 40 EKSİK" and bomb._wiggle != null and bomb._wiggle.is_valid())
	_c("kayıt dosyası DEĞİŞMEDİ (sessiz mutasyon yok)", FileAccess.get_file_as_bytes(save_path) == file_before)
	await get_tree().create_timer(0.3).timeout
	_c("sallanma bitti, kart düz (rotation ≈ 0)", absf(bomb.rotation) < 0.001)
	_apply_mid()
	shop.refresh()
	await get_tree().process_frame
	bomb.buy_button().pressed.emit()
	await get_tree().process_frame
	SaveManager.data["dough"] = 10
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	_c("onay açıkken Hamur yetmez olursa: INSUFFICIENT, satın alma yok, 'HAMUR YETMEDİ'", SaveManager.dough() == 10
		and SaveManager.powerup_count(PowerUp.Type.BOMB) == 3 and shop.toast_text() == "HAMUR YETMEDİ"
		and shop.last_result() == SaveManager.PurchaseResult.INSUFFICIENT)

	print("-- parçalar")
	_apply_mid()
	shop.refresh()
	await get_tree().process_frame
	var rarity_ok: bool = true
	for card in shop.skin_cards():
		var expected: int = int(EXPECTED_SKIN_PRICES[card.rarity()])
		if Shop.price(card.rarity()) != expected:
			rarity_ok = false
		if not card.is_owned() and card.price_text() != str(expected):
			rarity_ok = false
			print("    fiyat uyuşmadı: ", card.skin_id(), " ", card.price_text())
	_c("satılık kartlarda rarity fiyatı 50/150/400/900 fiyat CTA'sında (Shop.PRICES ile aynı)", rarity_ok
		and Shop.PRICES == [50, 150, 400, 900])
	var owned_card: ShopSkinCard = shop.skin_card(&"common_01")
	var showcased_card: ShopSkinCard = shop.skin_card(&"rare_02")
	var locked_card: ShopSkinCard = shop.skin_card(&"rare_03")
	_c("sahip olunan kart: TEK 'SAHİPSİN' cipi, fiyat CTA'sı YOK, ikinci açıklama YOK", owned_card.is_owned()
		and owned_card.state_text() == "SAHİPSİN" and owned_card.state_plate().visible
		and not owned_card.buy_button().visible and not _collect_text(owned_card).contains("Koleksiyonunda"))
	_c("vitrindeki parça da Mağaza'da yalnız SAHİPSİN (TASK/044: TAKILI durumu / takma dili YOK)", showcased_card.is_owned()
		and showcased_card.state_text() == "SAHİPSİN" and not showcased_card.buy_button().visible
		and not showcased_card.has_method("is_equipped") and not ShopSkinCard.State.has("EQUIPPED"))
	var takili: bool = false
	for card in shop.skin_cards():
		var text: String = _collect_text(card)
		if text.contains("TAKILI") or text.to_lower().contains(" tak"):
			takili = true
	_c("hiçbir Mağaza kartında TAKILI / 'tak' yok", not takili)
	_c("satılık kart (Phase 1A.1): gerçek FINAL önizleme TAM renk, kilit rozeti YOK + fiyat CTA'sı; sahiplik plakası yok",
		not locked_card.is_owned() and locked_card.swatch()._image.texture == SkinLibrary.find(&"rare_03").preview_texture
		and not locked_card.swatch()._lock.visible and locked_card.swatch()._image.modulate == Color.WHITE
		and locked_card.buy_button().visible and not locked_card.state_plate().visible
		and locked_card.price_text() == "150" and not SaveManager.owns_skin(&"rare_03"))
	var no_lock: bool = true
	for card in shop.skin_cards():
		if card.swatch()._lock.visible:
			no_lock = false
	_c("Mağaza'da HİÇBİR parça kartında kilit rozeti yok (16 satılık + 4 sahip)", no_lock)
	var album: CanvasLayer = _main._screens[2]
	_c("Koleksiyon ekranının kendi kilit dili AYNEN: sahip olunmayan albüm kartında kilit var, sahip olunanda yok",
		album.card(&"rare_03").swatch()._lock.visible and not album.card(&"common_01").swatch()._lock.visible)
	_c("parça CTA'sı: satılık + yeterli 'AL ● 150'; sahip olunan kartta CTA da 'AL' da yok",
		locked_card.buy_word_text() == "AL" and owned_card.buy_word_text() == "" and not owned_card.buy_button().visible)
	var showcase_before: Array[StringName] = SaveManager.profile_showcase()
	var granted: Array = []
	SaveManager.skin_granted.connect(func(id: StringName) -> void: granted.append(id))
	locked_card.buy_button().pressed.emit()
	await get_tree().process_frame
	_c("parça fiyat CTA'sı → onay (kurdele ad büyük harf, 'Koleksiyonuna kalıcı eklenir.', 150, rarity etiketi NADİR, STOK yok)",
		shop.is_confirm_open() and shop.confirm_title_text() == UiType.upper_tr(SkinLibrary.find(&"rare_03").display_name)
		and shop.confirm_detail_text() == "Koleksiyonuna kalıcı eklenir." and shop.confirm_price_text() == "150"
		and shop.confirm_stock_text() == "" and _confirm_rarity_text(shop) == "NADİR"
		and not shop.confirm_detail_text().contains("skin"))
	var confirm_swatch: SkinSwatch = shop._confirm_art.find_children("*", "SkinSwatch", false, false)[0]
	_c("onay önizlemesi alınacak parçayı tam renk gösterir (kilit yok, soluk ton yok); kart satılık kalır",
		not confirm_swatch._lock.visible and confirm_swatch._image.modulate == Color.WHITE
		and confirm_swatch._image.texture == SkinLibrary.find(&"rare_03").preview_texture
		and locked_card.buy_button().visible and not SaveManager.owns_skin(&"rare_03"))
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("parça satın alındı (PURCHASED), Hamur −150 (335 → 185), skin_granted BİR kez", SaveManager.owns_skin(&"rare_03")
		and SaveManager.dough() == 185 and granted == [&"rare_03"] and shop.last_result() == SaveManager.PurchaseResult.PURCHASED)
	_c("başarı plakası 'KOLEKSİYONA EKLENDİ'", shop.toast_text() == "KOLEKSİYONA EKLENDİ")
	_c("vitrine OTOMATİK ekleme YOK: vitrin aynen (rare_02)", SaveManager.profile_showcase() == showcase_before
		and showcase_before.size() == 1 and showcase_before[0] == &"rare_02")
	_c("kart SAHİPSİN'e döndü (CTA yok); sayaçlar canlı: 5/20, NADİR 2/6", locked_card.is_owned()
		and locked_card.state_text() == "SAHİPSİN" and not locked_card.buy_button().visible
		and shop.collection_count_text() == "5/20" and _rarity_count(shop, SkinData.Rarity.RARE) == "2/6")
	written = _read_save_file()
	_c("dosyada Hamur 185 ve unlocked_skins rare_03 birlikte (tek transaction sonucu)", int(written.get("dough", -1)) == 185
		and (written.get("unlocked_skins", []) as Array).has("rare_03"))
	var legendary: ShopSkinCard = shop.skin_card(&"legendary_01")
	_c("185 Hamur: Efsanevi (900) INSUFFICIENT, Yaygın (50) NORMAL", not legendary.is_affordable()
		and legendary.buy_button().state() == SquishyButton.State.INSUFFICIENT and not legendary.buy_button().disabled
		and shop.skin_card(&"common_03").is_affordable())
	legendary.buy_button().pressed.emit()
	await get_tree().process_frame
	_c("yetmeyen parça → onay yok, satın alma yok, 'HAMUR YETMİYOR · 715 EKSİK'", not shop.is_confirm_open()
		and not SaveManager.owns_skin(&"legendary_01") and SaveManager.dough() == 185
		and shop.toast_text() == "HAMUR YETMİYOR · 715 EKSİK")
	SaveManager.data["profile_showcase"] = ["rare_03"]
	shop.scroll().scroll_vertical = 600
	await get_tree().process_frame
	_c("ön koşul: kaydırma 600'e alınabildi (içerik uzun)", shop.scroll().scroll_vertical == 600)
	_main._show_tab(2)
	_main._show_tab(3)
	await get_tree().process_frame
	_c("vitrin değişince Mağaza'ya dönüşte iki kart da SAHİPSİN (vitrin Mağaza'da durum değil)",
		locked_card.state_text() == "SAHİPSİN" and showcased_card.state_text() == "SAHİPSİN")
	_c("sekmeye giriş kaydırmayı en üste alır (600 → 0), ÜCRETSİZ seçili", shop.scroll().scroll_vertical == 0
		and cats.selected() == &"free")

	print("-- fiyat CTA'sı üzerinden sürükleme (06.3, A36: STOP ile 0 px)")
	_apply_mid()
	_main._show_tab(3)
	shop.refresh()
	await get_tree().process_frame
	shop.scroll().scroll_vertical = 0
	await get_tree().process_frame
	shop._confirm.visibility_changed.connect(func() -> void:
		if shop._confirm.visible:
			_confirm_opens += 1)
	_c("ön koşul: dokunmatik kaydırma yolu etkin (emulate_touch_from_mouse)", DisplayServer.is_touchscreen_available())
	var bomb_buy: SquishyButton = bomb.buy_button()
	_c("güç fiyat CTA'sı: MOUSE_FILTER_PASS (basış ScrollContainer'a da ulaşır)",
		bomb_buy.mouse_filter == Control.MOUSE_FILTER_PASS and bomb.is_affordable())
	var drag: Dictionary = await _drag_from(bomb_buy, shop, 8, -30.0)
	_c("güç CTA'sı üstünden yavaş dikey sürükleme → Mağaza kaydı (%d → %d px), onay AÇILMADI" % [drag["before"], drag["during"]],
		drag["during"] >= drag["before"] + 200 and not drag["confirm"] and not shop.is_confirm_open())
	_c("sürükleme hiçbir şeyi değiştirmedi: kayıt dosyası aynı, Hamur 335, stok bomb 3", drag["file_same"]
		and SaveManager.dough() == 335 and SaveManager.powerup_count(PowerUp.Type.BOMB) == 3)
	_c("bırakıştan sonra güç CTA'sı basılı kalmadı (pressed yok, basış görseli yok, ölçek 1.0)", not bomb_buy.is_pressed()
		and not bomb_buy.is_pressed_visual() and bomb_buy.scale.is_equal_approx(Vector2.ONE))
	shop.scroll().scroll_vertical = 0
	await _settle(0.3)
	var opens_before: int = _confirm_opens
	await _tap(bomb_buy)
	_c("sürüklemeden sonra normal dokunuş: onay TAM BİR kez açıldı (BOMBA), satın alma yok", _confirm_opens == opens_before + 1
		and shop.is_confirm_open() and shop.confirm_title_text() == "BOMBA" and SaveManager.dough() == 335)
	shop.confirm_no_button().pressed.emit()
	await _settle(0.4)
	drag = await _drag_from(bomb_buy, shop, 3, -120.0)
	_c("güç CTA'sı üstünden hızlı fling → Mağaza kaydı (%d → %d px), onay yok" % [drag["before"], drag["during"]],
		drag["during"] >= drag["before"] + 200 and not drag["confirm"] and not shop.is_confirm_open() and drag["file_same"])
	shop.focus_skin(&"rare_01")
	await _settle(0.5)
	var drag_card: ShopSkinCard = shop.skin_card(&"rare_01")
	var rare_buy: SquishyButton = drag_card.buy_button()
	var rare_center: Vector2 = rare_buy.get_global_rect().get_center()
	_c("parça fiyat CTA'sı: MOUSE_FILTER_PASS, görünür ve tuvalin içinde (focus_skin: sabit bölgenin altında)",
		rare_buy.mouse_filter == Control.MOUSE_FILTER_PASS and rare_buy.is_visible_in_tree()
		and get_viewport().get_visible_rect().has_point(rare_center) and drag_card.is_affordable()
		and drag_card.get_global_rect().position.y >= shop.content_top() - 2.0)
	drag = await _drag_from(rare_buy, shop, 8, -30.0)
	_c("parça CTA'sı üstünden yavaş dikey sürükleme → Mağaza kaydı (%d → %d px), onay AÇILMADI" % [drag["before"], drag["during"]],
		drag["during"] >= drag["before"] + 200 and not drag["confirm"] and not shop.is_confirm_open())
	_c("sürükleme hiçbir şeyi değiştirmedi: kayıt dosyası aynı, Hamur 335, parça verilmedi", drag["file_same"]
		and SaveManager.dough() == 335 and not SaveManager.owns_skin(&"rare_01"))
	_c("bırakıştan sonra parça CTA'sı basılı kalmadı", not rare_buy.is_pressed() and not rare_buy.is_pressed_visual()
		and rare_buy.scale.is_equal_approx(Vector2.ONE))
	shop.focus_skin(&"rare_01")
	await _settle(0.5)
	opens_before = _confirm_opens
	await _tap(rare_buy)
	_c("sürüklemeden sonra parça CTA'sı dokunuşu: onay TAM BİR kez (KARABİBER), satın alma yok",
		_confirm_opens == opens_before + 1 and shop.is_confirm_open() and shop.confirm_title_text() == "KARABİBER"
		and SaveManager.dough() == 335)
	shop.confirm_no_button().pressed.emit()
	await _settle(0.4)
	shop.focus_skin(&"rare_01")
	await _settle(0.5)
	drag = await _drag_from(rare_buy, shop, 3, -120.0)
	_c("parça CTA'sı üstünden hızlı fling → Mağaza kaydı (%d → %d px), onay yok" % [drag["before"], drag["during"]],
		drag["during"] >= drag["before"] + 200 and not drag["confirm"] and not shop.is_confirm_open() and drag["file_same"])
	shop.scroll().scroll_vertical = 0
	await _settle(0.3)
	var chip: Button = cats.chip(&"collection")
	drag = await _drag_from(chip, shop, 4, -30.0)
	_c("kategori cipi üstünden sürükleme: kaydırmaz (sabit çubuk; %d → %d px), bırakış cip DIŞINDA → seçim YOK, onay yok"
		% [drag["before"], drag["during"]], drag["during"] == drag["before"] and shop.scroll().scroll_vertical == 0
		and cats.selected() == &"free" and not shop.is_confirm_open() and drag["file_same"])

	print("-- sabit bölge boşlukları dokunuşu yutar (altından kayan CTA'ya düşmez)")
	var free_chip: Rect2 = cats.chip(&"free").get_global_rect()
	var powers_chip: Rect2 = cats.chip(&"powers").get_global_rect()
	var chip_mid_y: float = free_chip.get_center().y
	var gap_point := Vector2((free_chip.end.x + powers_chip.position.x) * 0.5, chip_mid_y)
	# Kategori çubuğunun altındaki düz bant 6 px, üst satırla arasındaki boşluk 8 px: ikisinin de ortası.
	var band_point := Vector2(gap_point.x, free_chip.end.y + 3.0)
	var top_gap_point := Vector2(gap_point.x, free_chip.position.y - 4.0)
	var buy_center_y: float = bomb_buy.get_global_rect().get_center().y + float(shop.scroll().scroll_vertical)
	shop.scroll().scroll_vertical = int(buy_center_y - chip_mid_y)
	await _settle(0.4)
	var buy_rect: Rect2 = bomb_buy.get_global_rect()
	_c("ön koşul: Bomba fiyat CTA'sı cip arası / bant / üst boşluk noktalarının ALTINDA (kaydırılmış, görünmüyor)",
		powers_chip.position.x - free_chip.end.x >= 4.0 and buy_rect.has_point(gap_point)
		and buy_rect.has_point(band_point) and buy_rect.has_point(top_gap_point)
		and not free_chip.has_point(gap_point) and not powers_chip.has_point(gap_point))
	opens_before = _confirm_opens
	var selected_before: StringName = cats.selected()
	for point: Vector2 in [gap_point, band_point, top_gap_point]:
		await _tap_at(point)
	_c("cip arası / bant / üst boşluk dokunuşu: onay AÇILMADI, cip seçimi aynı, harcama yok",
		_confirm_opens == opens_before and not shop.is_confirm_open() and cats.selected() == selected_before
		and SaveManager.dough() == 335 and SaveManager.powerup_count(PowerUp.Type.BOMB) == 3)
	# Pozitif kontrol: aynı CTA sabit bölgenin hemen altına (üst 20 px'i bölgenin altında) indirilir; bölgenin 10 px
	# altındaki dokunuş CTA'ya ulaşır — yani yukarıdaki üç nokta CTA'nın canlı olduğu bir konumda yutuldu.
	var band_end: float = free_chip.end.y + 6.0
	shop.scroll().scroll_vertical -= int(band_end - 20.0 - buy_rect.position.y)
	await _settle(0.4)
	var live_point := Vector2(gap_point.x, band_end + 10.0)
	var live_rect: Rect2 = bomb_buy.get_global_rect()
	await _tap_at(live_point)
	_c("pozitif kontrol: CTA'nın sabit bölge ALTINDA kalan kısmına dokunuş onayı açar (y %d, CTA %d..%d)"
		% [int(live_point.y), int(live_rect.position.y), int(live_rect.end.y)], live_rect.has_point(live_point)
		and _confirm_opens == opens_before + 1 and shop.is_confirm_open() and shop.confirm_title_text() == "BOMBA")
	shop.confirm_no_button().pressed.emit()
	await _settle(0.4)

	print("-- parmak yatışması (300 ms; gerçek ScreenTouch dizisi)")
	shop.scroll().scroll_vertical = 0
	await _settle(0.4)
	bomb_buy.pressed.emit()
	await get_tree().process_frame
	await get_tree().create_timer(0.08).timeout
	var yes_pos: Vector2 = shop.confirm_yes_button().get_global_rect().get_center()
	await _finger(yes_pos, true)
	var swallowed: bool = _main._settled_sequences.has(0)
	await _finger(yes_pos, false)
	await get_tree().process_frame
	_c("onay açılışından < 300 ms sonra parmakla SATIN AL: dizi yutuldu, satın alma YOK, onay açık",
		swallowed and shop.is_confirm_open() and SaveManager.dough() == 335
		and SaveManager.powerup_count(PowerUp.Type.BOMB) == 3)
	await get_tree().create_timer(0.35).timeout
	yes_pos = shop.confirm_yes_button().get_global_rect().get_center()
	await _finger(yes_pos, true)
	var live: bool = not _main._settled_sequences.has(0)
	await _finger(yes_pos, false)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("yatışma bitince (> 300 ms) parmakla SATIN AL: satın alındı (Hamur 335 → 215, stok 3 → 4), onay kapandı",
		live and not shop.is_confirm_open() and SaveManager.dough() == 215
		and SaveManager.powerup_count(PowerUp.Type.BOMB) == 4 and shop.last_result() == SaveManager.PurchaseResult.PURCHASED)
	opens_before = _confirm_opens
	var again_pos: Vector2 = bomb_buy.get_global_rect().get_center()
	await _finger(again_pos, true)
	swallowed = _main._settled_sequences.has(0)
	await _finger(again_pos, false)
	await _settle(0.3)
	_c("kapanıştan hemen sonra (< 300 ms) ikinci parmak dokunuşu: yutuldu, onay yeniden AÇILMADI, ikinci satın alma yok",
		swallowed and _confirm_opens == opens_before and not shop.is_confirm_open() and SaveManager.dough() == 215
		and SaveManager.powerup_count(PowerUp.Type.BOMB) == 4)

	print("-- rotalar")
	_apply_mid()
	_main._show_tab(3)
	await get_tree().process_frame
	var nav_before: int = _main.nav_navigations
	_main.global_nav().item_button(0).pressed.emit()
	_c("kabuk ANA SAYFA → Ana Sayfa (tam 1 gezinme)", _main._active_tab == 0 and _main._screens[0].visible and not shop.visible
		and _main.nav_navigations == nav_before + 1)
	_main.global_nav().item_button(3).pressed.emit()
	_c("kabuk MAĞAZA → Mağaza (tek örnek, çubuk yok)", _main._active_tab == 3 and shop.visible
		and _main.get_node_or_null("TabBar") == null and _count_class(_main, "ShopPowerCard") == 4)
	_main._show_tab(0)
	_c("TASK/058: Ana Sayfa'da Mağaza kısayolu yok (madalyon / Hamur '+')", _main._screens[0].feature_button(&"shop") == null
		and not (_main._screens[0].dough_pill() as Control).has_meta(&"add_button"))
	_main._show_tab(1)
	_main._screens[1].top_bar().add_button().pressed.emit()
	_c("Harita Hamur '+' → Mağaza", _main._active_tab == 3 and shop.visible)
	_c("Mağaza CanvasLayer main'de tek kez (çift örnek yok)", _count_children_of_scene(_main, "res://scenes/ui/shop_screen.tscn") == 1)

	print("-- Android geri")
	_main._show_tab(3)
	_main._last_back_msec = -1000
	_main._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_c("Mağaza'da geri → Ana Sayfa (çıkış yok)", _main._active_tab == 0 and _main._screens[0].visible)
	_main._show_tab(3)
	bomb.buy_button().pressed.emit()
	await get_tree().process_frame
	_main._last_back_msec = -1000
	_main._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_c("onay açıkken geri → önce onay kapanır, Mağaza kalır, harcama yok", not shop.is_confirm_open()
		and _main._active_tab == 3 and SaveManager.dough() == 335)
	_main._last_back_msec = -1000
	_main._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_c("ikinci geri → Ana Sayfa", _main._active_tab == 0)
	_main._show_tab(3)
	_main._last_back_msec = -1000
	_main.open_settings()
	_main._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_c("Mağaza'da ayarlar açıkken geri → ayarlar kapanır, Mağaza kalır", not _main._settings.visible and _main._active_tab == 3)
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	_c("gameplay geri tuşu politikası aynen (debounce + quit_on_go_back=false)", main_src.contains("quit_on_go_back = false")
		and main_src.contains("BACK_DEBOUNCE_MSEC"))
	_c("onay açılış / kapanışı 300 ms parmak yatışması kurar (Main: shop.overlay_changed → settle_touch_input)",
		main_src.contains("shop.overlay_changed.connect(settle_touch_input)"))

	print("-- yerleşim")
	_apply_mid()
	for view in VIEWS:
		await _resize(view)
		_main._show_tab(3)
		await get_tree().process_frame
		await get_tree().process_frame
		await _check_layout(shop, EXPECTED_CANVAS[view], 0.0, "%dx%d" % [view.x, view.y])
	await _resize(VIEWS[1])
	_main._show_tab(3)
	shop._layout_with_safe_top(A36_SAFE_TOP)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_layout(shop, Vector2(VIEWS[1]), A36_SAFE_TOP, "720x1560")
	_c("A36: üst satır punch-hole altından başlar (Hamur pill'i y ≥ 61), kategori çubuğu satırın altında",
		bar.pill().global_position.y >= A36_SAFE_TOP and cats.get_global_rect().position.y >= bar.height())
	shop._layout_with_safe_top(-1.0)
	await _resize(VIEWS[0])

	print("-- kayıt")
	_restore_save_file()
	file_before = FileAccess.get_file_as_bytes(save_path) if FileAccess.file_exists(save_path) else PackedByteArray()
	_apply_mid()
	SaveManager.data["dough"] = 20
	for i in 3:
		_main._show_tab(3)
		await get_tree().process_frame
	bomb.buy_button().pressed.emit()
	shop.skin_card(&"legendary_02").buy_button().pressed.emit()
	cats.chip(&"collection").pressed.emit()
	await _settle(0.5)
	var file_after: PackedByteArray = FileAccess.get_file_as_bytes(save_path) if FileAccess.file_exists(save_path) else PackedByteArray()
	_c("Mağaza çizimi / yenilemesi / kategori / yetmeyen dokunuş kayıt dosyasını değiştirmedi", file_before == file_after)
	var shop_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_screen.gd")
	var power_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_power_card.gd")
	var skin_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_skin_card.gd")
	var cat_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_category_bar.gd")
	_c("Mağaza Hamur'a / kayda doğrudan dokunmuyor (add_dough / spend_dough / data[\"dough\"] / grant_ / save_game yok)",
		not shop_src.contains("add_dough(") and not shop_src.contains("spend_dough(")
		and not shop_src.contains("data[\"dough\"]") and not shop_src.contains("grant_")
		and not shop_src.contains("save_game") and not shop_src.contains("equip_skin(")
		and not shop_src.contains("showcase_add(") and not cat_src.contains("SaveManager")
		and not power_src.contains("SaveManager.data") and not skin_src.contains("SaveManager.data")
		and not power_src.contains("purchase") and not skin_src.contains("purchase("))
	_c("satın alma yalnız kanonik sonuç sınıflı yoldan (PowerUpEconomy.purchase_checked / Shop.purchase_checked)",
		shop_src.contains("PowerUpEconomy.purchase_checked(") and shop_src.contains("Shop.purchase_checked(")
		and not shop_src.contains("purchase_powerup_") and not shop_src.contains("purchase_skin_"))
	var price_literal := RegEx.new()
	price_literal.compile("\"\\d+ Hamur\"|set_price\\(\\d")
	_c("fiyat hardcode yok (\"N Hamur\" / sabit set_price yok; PowerUpEconomy.price / SkinEntry.price)",
		price_literal.search(shop_src) == null and price_literal.search(power_src) == null
		and price_literal.search(skin_src) == null
		and power_src.contains("PowerUpEconomy.price(") and skin_src.contains("entry.price"))

	print("-- kaynak hijyeni")
	var clean: bool = true
	for path in RUNTIME_FILES:
		var text: String = FileAccess.get_file_as_string(path)
		for word in FORBIDDEN:
			if text.contains(word):
				clean = false
				print("    yasak referans: ", path, " -> ", word)
	_c("runtime dosyalarında _visual_source / spike referansı yok", clean)
	var fake: bool = false
	var visible_text: String = _collect_text(shop)
	var all_text: String = _collect_all_text(shop)
	for word in FAKE_MONETIZATION:
		if all_text.contains(word):
			fake = true
			print("    sahte ürün metni: ", word)
	# Tarama gizli düğümleri de kapsıyor: kapalı onay penceresinin "BAKİYE" satırı yalnız tam taramada görünür.
	_c("Mağaza'da (gizli onay / plaka dahil) sahte monetizasyon yok (gerçek para / indirim / gem / reklamsız / paket)",
		not fake and all_text.contains("BAKİYE") and not visible_text.contains("BAKİYE"))
	_c("ekranda yalnız gerçek ürünler (GÜNLÜK + 4 güç + 20 parça); Power Pack / Başlangıç Paketi / reklam ürünü YOK",
		_count_class(shop, "ShopPowerCard") == 4 and _count_class(shop, "ShopSkinCard") == 20
		and not shop_src.contains("Mini") and not shop_src.contains("Mega") and not all_text.contains("REKLAM")
		and not all_text.contains("BAŞLANGIÇ"))
	# Store V4 bayrak KAPALI yolu: billing servisi yok → ücretli yarı hiç kurulmadı, 3 kategori.
	_c("Store V4 bayrak KAPALI: ücretli bölüm / kart / pencere / cip YOK (ShopStore kurulmadı, 3 kategori)",
		not shop.store().is_built() and shop.store().paid_nodes().is_empty() and cats.keys().size() == 3
		and _count_class(shop, "StoreProductCard") == 0 and _count_class(shop, "StarterPackCard") == 0
		and _count_class(shop, "StorePurchaseDialog") == 0)
	_c("Ana Sayfa teklif yuvası (TASK/062 sözleşmesi) Phase 1A'da BOŞ ve gizli", not _main._screens[0].offer_slot().visible
		and _main._screens[0].offer_slot().get_child_count() == 0)

	print("-- zemin: kaynak sahne + dışa aktarılmış başlangıç (TASK/062 Phase 1A.3–1A.4, A36 düz gri zemin)")
	_c("kaynak sahne: Mağaza zemini tam ekran, gece görseli çiziliyor, en altta, dokunuşa kapalı — %s" % _backdrop_desc(shop),
		_backdrop_full(shop))
	var exported: Array = await _exported_backdrop("res://scenes/ui/shop_screen.tscn")
	_c("dışa aktarılmış başlangıç (çapa 0, boyut 0) → Mağaza zemini yine TAM ekran — %s" % exported[1], exported[0])

	_main.queue_free()
	await get_tree().process_frame
	SaveManager.data = _saved
	_restore_save_file()
	STORE_LOCALE.use("en")
	_finished = true
	print("=== SONUC: %d/%d kontrol, %d kaldi ===" % [_checks - _fails, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Kayıt güvenlik ağı: test SONUC'a varmadan ağaçtan çıkarsa FAIL basılır ve owner kaydı byte'ıyla geri konur.
func _exit_tree() -> void:
	if _finished:
		return
	print("  [FAIL] test SONUC'tan önce ağaçtan çıktı (uygulama kapandı / betik hatası) — kayıt geri kondu")
	SaveManager.data = _saved
	_restore_save_file()


# --- Yardımcılar ---

func _restore_save_file() -> void:
	if not _had_save:
		if FileAccess.file_exists(SaveManager.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.SAVE_PATH))
		return
	var file := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_buffer(_save_bytes)
		file.close()


func _read_save_file() -> Dictionary:
	if not FileAccess.file_exists(SaveManager.SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.SAVE_PATH))
	return parsed if parsed is Dictionary else {}


func _resize(view: Vector2i) -> void:
	get_window().size = view
	await get_tree().process_frame
	await get_tree().process_frame


## Gerçek işaretçi dizisi: basış → `steps` dikey hareket (`step_y` px/kare) → bırakış. ScrollContainer'ın dokunmatik
## sürükleme yolu (cihazla aynı).
func _drag_from(button: Button, shop: CanvasLayer, steps: int, step_y: float) -> Dictionary:
	var scroll: ScrollContainer = shop.scroll()
	var before: int = scroll.scroll_vertical
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	var pos: Vector2 = button.get_global_rect().get_center()
	_pointer(pos, true)
	await get_tree().process_frame
	for i in steps:
		pos.y += step_y
		_pointer_motion(pos, Vector2(0.0, step_y))
		await get_tree().process_frame
	var during: int = scroll.scroll_vertical
	var confirm_during: bool = shop.is_confirm_open()
	_pointer(pos, false)
	await _settle(0.5)
	return {"before": before, "during": during, "confirm": confirm_during or shop.is_confirm_open(),
		"file_same": FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_before}


## Normal dokunuş: basış, bir kare, aynı noktada bırakış (hareket yok).
func _tap(button: Button) -> void:
	await _tap_at(button.get_global_rect().get_center())


func _tap_at(pos: Vector2) -> void:
	_pointer(pos, true)
	await get_tree().process_frame
	_pointer(pos, false)
	await _settle(0.3)


## Gerçek parmak olayı (ScreenTouch, device ≠ öykünme): Main'in 300 ms yatışması YALNIZ parmak dizilerine uygulanır;
## GUI'ye Godot'nun dokunuştan öykünen faresiyle ulaşır (cihazdaki yol).
func _finger(pos: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = pos
	touch.pressed = pressed
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _pointer(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	if pressed:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)


func _pointer_motion(pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.relative = rel
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await get_tree().process_frame


func _apply_mid() -> void:
	SaveManager.data["highest_level_unlocked"] = 4
	SaveManager.data["level_stars"] = {"1": 2, "2": 3, "3": 3}
	SaveManager.data["dough"] = 335
	SaveManager.data["unlocked_skins"] = ["common_01", "common_02", "rare_02", "epic_01"]
	SaveManager.data["profile_showcase"] = ["rare_02"]
	SaveManager.data["powerups"] = {"bomb": 3, "upgrade": 1, "shake": 0, "clear_small": 2}
	SaveManager.data["endless_high_score"] = 0
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()


func _no_buy_word(shop: CanvasLayer) -> bool:
	for card in shop.power_cards():
		if card.buy_word_text() != "":
			return false
	return true


func _stock_digit_color(card: ShopPowerCard) -> Color:
	return (card.stock_badge().get_node("Count") as Label).get_theme_color("font_color")


func _all_power_locked(shop: CanvasLayer) -> bool:
	for card in shop.power_cards():
		if card.is_affordable() or card.buy_button().state() != SquishyButton.State.INSUFFICIENT:
			return false
	return true


func _power_art_ok(shop: CanvasLayer) -> bool:
	for card in shop.power_cards():
		var art: TextureRect = card.well().get_meta(&"art")
		if art == null or art.texture == null or art.texture != PowerUp.icon(card.type()):
			return false
	return true


func _rarity_count(shop: CanvasLayer, rarity: int) -> String:
	return (shop.rarity_header(rarity).get_meta(&"count_label") as Label).text


func _confirm_rarity_text(shop: CanvasLayer) -> String:
	var tag: Node = shop._confirm_art.find_child("RarityTag", false, false)
	return (tag.get_meta(&"title_label") as Label).text if tag != null else ""


func _count_rewarded_ad(root: Node) -> int:
	var count: int = 0
	for node in root.find_children("*", "SquishyButton", true, false):
		if (node as SquishyButton).kind() == SquishyButton.Kind.REWARDED_AD:
			count += 1
	return count


func _grid_columns(root: Node, grid_name: String) -> int:
	var grid := root.find_child(grid_name, true, false) as GridContainer
	return grid.columns if grid != null else 0


func _count_variation(root: Node, variation: StringName) -> int:
	var count: int = 0
	for node in _all_controls(root):
		if node.theme_type_variation == variation:
			count += 1
	return count


func _count_class(root: Node, klass: String) -> int:
	return root.find_children("*", klass, true, false).size()


func _count_children_of_scene(root: Node, scene_path: String) -> int:
	var count: int = 0
	for child in root.get_children():
		if child.scene_file_path == scene_path:
			count += 1
	return count


func _all_controls(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Control:
			out.append(node)
		for child in node.get_children():
			stack.append(child)
	return out


func _collect_text(node: Node) -> String:
	var parts: PackedStringArray = []
	for child in node.get_children():
		var label := child as Label
		if label != null and label.is_visible_in_tree():
			parts.append(label.text)
		var button := child as Button
		if button != null:
			parts.append(button.text)
		parts.append(_collect_text(child))
	return "\n".join(parts)


## Gizli olanlar DAHİL bütün metin (onay penceresi, plaka, kapalı bölümler): sahte ürün metni gizli bir düğümde de olmasın.
func _collect_all_text(node: Node) -> String:
	var parts: PackedStringArray = []
	for child in _all_controls(node):
		var label := child as Label
		if label != null:
			parts.append(label.text)
		var button := child as Button
		if button != null:
			parts.append(button.text)
	return "
".join(parts)


func _all_cards(shop: CanvasLayer) -> Array[Control]:
	var out: Array[Control] = []
	for card in shop.power_cards():
		out.append(card)
	for card in shop.skin_cards():
		out.append(card)
	return out


## Yerleşim: üst satır güvenli payın altında ve sabit; kategori çubuğu satırın altında, ekranda, ≥ 64; kartlar yatayda
## ekranda, birbiriyle kesişmiyor; ilk bölüm sabit bölgenin altında; CTA'lar ≥ 84 / 64; kaydırma sonunda son kart
## tamamen görünür ve kabuk / banner payının üstünde; kaydırma üst satırı ve çubuğu oynatmıyor.
func _check_layout(shop: CanvasLayer, view: Vector2, safe_top: float, window_tag: String) -> void:
	var tag: String = "%s (tuval %dx%d)%s" % [window_tag, int(view.x), int(view.y), " +A36" if safe_top > 0.0 else ""]
	var visible: Rect2 = get_viewport().get_visible_rect()
	_c("%s tuval genişliği 720" % tag, is_equal_approx(visible.size.x, 720.0) and is_equal_approx(visible.size.y, view.y))
	var bar: ScreenTopBar = shop.top_bar()
	var cats: ShopCategoryBar = shop.category_bar()
	var scroll: ScrollContainer = shop.scroll()
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var bar_bottom: float = bar.height()
	var screen: Rect2 = Rect2(Vector2(0, safe_top), Vector2(720.0, view.y - safe_top))
	var bar_ok: bool = screen.encloses(bar.pill().get_global_rect()) and screen.encloses(bar.title_plate().get_global_rect())
	_c("%s üst satır güvenli payın altında, ekranda; geri oku yok" % tag, bar_ok and bar.back_button() == null)
	var cat_rect: Rect2 = cats.get_global_rect()
	var chips_ok: bool = cat_rect.position.y >= bar_bottom and cat_rect.position.x >= 24.0 - 0.5 and cat_rect.end.x <= 696.5
	for key in cats.keys():
		var chip: Button = cats.chip(key)
		if chip.visible and (chip.size.y < 64.0 or chip.size.x < 150.0 or not screen.encloses(chip.get_global_rect())):
			chips_ok = false
	_c("%s kategori çubuğu satırın altında, ekranda, cipler ≥ 64 × 150" % tag, chips_ok)
	var cards: Array[Control] = _all_cards(shop)
	var inside_x: bool = true
	var touch: bool = true
	var overlap: bool = false
	for card in cards:
		var rect: Rect2 = card.get_global_rect()
		if rect.position.x < 0.0 or rect.end.x > 720.0:
			inside_x = false
			print("    yatay taşma: ", card.name, " ", rect)
		var buy: Button = card.buy_button()
		if buy.visible and (buy.size.y < float(UiTokens.TOUCH_COMPACT) or buy.size.x < 132.0):
			touch = false
	for i in cards.size():
		for j in range(i + 1, cards.size()):
			if cards[i].get_global_rect().intersects(cards[j].get_global_rect()):
				overlap = true
				print("    kart çakışması: ", cards[i].name, " x ", cards[j].name)
	_c("%s 24 kart yatayda ekranda (güç 2 sütun 24 / 696, parça 3 sütun 24 / 696)" % tag, inside_x
		and is_equal_approx(cards[0].get_global_rect().position.x, 24.0)
		and is_equal_approx(cards[1].get_global_rect().end.x, 696.0)
		and is_equal_approx(shop.skin_cards()[2].get_global_rect().end.x, 696.0))
	_c("%s kartlar birbiriyle kesişmiyor" % tag, not overlap)
	_c("%s fiyat CTA'ları ≥ 64 (güç ≥ 84 × 240)" % tag, touch
		and shop.power_cards()[0].buy_button().size.x >= 240.0
		and shop.power_cards()[0].buy_button().size.y >= float(UiTokens.TOUCH_TARGET))
	var badge_ok: bool = true
	for card in shop.power_cards():
		if not card.get_global_rect().encloses(card.stock_badge().get_global_rect()):
			badge_ok = false
	_c("%s stok kabarcıkları kartların içinde" % tag, badge_ok)
	var first_header: Rect2 = shop.section_headers()[0].get_global_rect()
	_c("%s ilk bölüm plakası sabit bölgenin (satır + kategori + solma) altında (y %d ≥ %d)" % [tag,
		int(first_header.position.y), int(shop.content_top())], first_header.position.y >= shop.content_top() - 1.0
		and first_header.position.y >= cat_rect.end.y)
	var first: Rect2 = cards[0].get_global_rect()
	_c("%s ilk güç satırı ekranda tamamen görünür" % tag, first.end.y <= view.y and cards[1].get_global_rect().end.y <= view.y)
	var bomb: ShopPowerCard = shop.power_cards()[0]
	var buy_rect: Rect2 = bomb.buy_button().get_global_rect()
	var well_rect: Rect2 = bomb.well().get_global_rect()
	var name_rect: Rect2 = bomb.name_label().get_global_rect()
	_c("%s güç kartı içi: CTA / ad / kuyu kartın içinde, birbiriyle kesişmiyor" % tag,
		first.encloses(buy_rect) and first.encloses(name_rect) and first.grow(1.0).encloses(well_rect)
		and not name_rect.intersects(buy_rect) and not well_rect.intersects(buy_rect))
	var skin: ShopSkinCard = shop.skin_cards()[0]
	var skin_rect: Rect2 = skin.get_global_rect()
	_c("%s parça kartı: önizleme + ad + SAHİPSİN cipi / CTA kartın içinde" % tag,
		skin_rect.grow(1.0).encloses(skin.swatch().get_global_rect())
		and skin_rect.encloses(skin.name_label().get_global_rect())
		and skin_rect.encloses(skin.state_plate().get_global_rect())
		and shop.skin_cards()[2].get_global_rect().encloses(shop.skin_cards()[2].buy_button().get_global_rect()))
	var bar_pos_before: Vector2 = bar.pill().global_position
	var cat_pos_before: Vector2 = cats.global_position
	var max_scroll: float = scroll.get_v_scroll_bar().max_value - scroll.size.y
	scroll.scroll_vertical = int(max_scroll) + 10
	await get_tree().process_frame
	await get_tree().process_frame
	var last: Rect2 = cards[cards.size() - 1].get_global_rect()
	var floor_y: float = view.y - UiKit.bottom_inset(view) - _main.global_nav().reserve()
	_c("%s içerik kaydırılabilir; sonunda son kart tamamen ekranda, kabuk / banner payının ÜSTÜNDE (son y %d ≤ %d)" %
		[tag, int(last.end.y), int(floor_y)], max_scroll > 0.0 and last.end.y <= floor_y
		and last.position.y >= cat_rect.end.y)
	_c("%s kaydırma üst satırı ve kategori çubuğunu oynatmadı (sabit)" % tag, bar.pill().global_position == bar_pos_before
		and cats.global_position == cat_pos_before)
	_c("%s kaydırma sonunda ilk kart sabit bölgenin altına girip kayboldu" % tag, cards[0].get_global_rect().end.y < bar_bottom)
	_c("%s ScrollContainer tam ekran (y 0, yükseklik = tuval): içerik sabit bölgenin ALTINDAN kayar, kırpılmaz" % tag,
		scroll.global_position.y == 0.0 and is_equal_approx(scroll.size.y, view.y))
	var haze: TextureRect = shop.haze()
	var haze_tex: GradientTexture2D = haze.texture as GradientTexture2D
	_c("%s üst haze kategori çubuğunun altına kadar düz bant (≥ .88 alfa) + %d px solma" % [tag, int(shop.HAZE_FADE)],
		haze.global_position.y == 0.0 and haze.size.y >= cat_rect.end.y + shop.HAZE_FADE - 1.0
		and haze_tex.gradient.colors[0].a >= 0.88 and haze_tex.gradient.colors[1].a >= 0.88
		and haze_tex.gradient.offsets[1] * haze.size.y >= cat_rect.end.y - 1.0)
	scroll.scroll_vertical = 0
	await get_tree().process_frame


## TASK/062 Phase 1A.4: ekranın ShellBackdrop zemini tam ekran (çapa 0,0,1,1 + Root boyutu), gece görseli çiziliyor
## (doku var, görünür, Root boyutunda), en altta (Root'un ilk çocuğu) ve dokunuşa kapalı (zemin + katmanları IGNORE).
func _backdrop_full(screen: CanvasLayer) -> bool:
	var root: Control = screen.get_node("Root")
	var backdrop: Control = root.get_node("Backdrop")
	var night: TextureRect = backdrop.get_node("Night")
	var inert: bool = backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE
	for layer in backdrop.get_children():
		inert = inert and (layer as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE
	return (root.size.x > 0.0 and root.size.y > 0.0 and backdrop.size.is_equal_approx(root.size)
		and backdrop.position == Vector2.ZERO
		and Vector4(backdrop.anchor_left, backdrop.anchor_top, backdrop.anchor_right, backdrop.anchor_bottom) == Vector4(0, 0, 1, 1)
		and night.texture != null and night.visible and night.modulate.a > 0.0 and night.size.is_equal_approx(root.size)
		and backdrop.get_index() == 0 and inert)


func _backdrop_desc(screen: CanvasLayer) -> String:
	var root: Control = screen.get_node("Root")
	var backdrop: Control = root.get_node("Backdrop")
	return "Root %s, Backdrop %s çapa (%s, %s, %s, %s), Night %s" % [str(root.size), str(backdrop.size), backdrop.anchor_left,
		backdrop.anchor_top, backdrop.anchor_right, backdrop.anchor_bottom, str((backdrop.get_node("Night") as Control).size)]


## Dışa aktarılmış derlemenin başlangıç durumu: export `Root/Backdrop` örneğine `anchors_preset = 0` yazıyor → çapalar ve
## kenar payları 0 (cihazda zemin 0×0, düz gri; masaüstünde kaynak .tscn yüklendiği için görülmez). Aynı durum elle
## kurulur; ekran _ready'de zemini kendisi tam ekrana almalı. Döner: [geçti, açıklama].
func _exported_backdrop(scene_path: String) -> Array:
	var screen: CanvasLayer = (load(scene_path) as PackedScene).instantiate()
	var backdrop: Control = screen.get_node("Root/Backdrop")
	backdrop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	backdrop.set_offsets_preset(Control.PRESET_TOP_LEFT)
	var start_zero: bool = Vector4(backdrop.anchor_left, backdrop.anchor_top, backdrop.anchor_right,
		backdrop.anchor_bottom) == Vector4.ZERO
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	var result: Array = [start_zero and _backdrop_full(screen), _backdrop_desc(screen)]
	screen.queue_free()
	await get_tree().process_frame
	return result
