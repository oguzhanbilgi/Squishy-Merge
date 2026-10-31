extends Node
## IAP dalgası 4 — Main entegrasyonu (BillingService + Store V4 + Ana Sayfa teklif yuvası + no_ads → reklam yöneticisi).
## Headless, masaüstü; YALNIZ sahte arka uçlar (FakeBillingBackend + FakeAdBackend) — gerçek Play / para YOK: bu bir
## "BILLING PASS" kanıtı DEĞİLDİR. Kayıt `user://qa_iap_integration/` altına yönlendirilir; bayraklar / saat / geçersiz
## kılmalar sonda geri alınır; sahibin kayıt ailesi bayt bayt karşılaştırılır.
##
##   godot --headless --audio-driver Dummy --path . res://tools/iap_integration_test.tscn
##
## Bölümler:
##   A bayrak KAPALI (varsayılan)  sahte billing arka ucu VERİLSE bile servis yok, bağlantı isteği yok, Mağaza'da ücretli düğüm
##                                 yok (Shop V3), Ana Sayfa teklif yuvası boş; reklamlar aynı (banner, geçiş reklamı
##                                 uygun + engelsiz, ödüllü hazır, no_ads kapalı)
##   B bayrak AÇIK + sahte arka uç  servis Main altında; Mağaza 8 kart (7 ürün + Başlangıç Paketi) Play'in fiyatıyla; Ana
##                                 Sayfa Başlangıç Paketi kartı (yerelleştirilmiş) → aynı onay penceresi
##   C tüketilebilir satın alma     Mağaza kartı → onay → TEK satın alma; PURCHASED → +400 Hamur tam bir kez (yinelenen
##                                 callback / sorgu ikinci kez vermez); onay sonra tüketim
##   D no_ads                       Reklamları Kaldır satın alındı → banner kalkar (yuva 0), hazır geçiş reklamı atılır,
##                                 otomatik geçiş reklamı engelli (no_ads), ödüllü reklam hazır kalır
##   E yaşam döngüsü               öne dönüş → servis uzlaşır (queryPurchases); yeni Main açılışı kayıttaki hakla no_ads
##   F owner 2026-10-28            Başlangıç Paketi penceresi İLK KAYBEDİLEN round'la başlar; nazik Reklamları Kaldır önerisi
##                                 günün 3. gerçek geçiş reklamından sonra sakin kabukta, günde bir kez, satın alma yine onay
##                                 penceresinden; reklamsız sahibine yok
## RC P1-3: sahte satın almalar süreç içi TEST RSA anahtarıyla imzalı; açık yarısı proje ayarına YALNIZ bellekte konur
## (sonda geri alınır).

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const DIR: String = "user://qa_iap_integration"
const PATH: String = DIR + "/save.json"
const T0: int = 1792000000
const SHOP_TAB: int = 3

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _saved_path: String = ""
var _owner_family: Dictionary = {}
var _locale_before: String = ""
var _main_script: GDScript = load("res://scripts/main.gd")
var _main: Node2D = null
var _ads_fake: FakeAdBackend = null
var _bill_fake: FakeBillingBackend = null
var _key_before: Variant = null


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_locale_before = Localization.current()
	Localization.apply("en", false)
	_saved_data = SaveManager.data.duplicate(true)
	_saved_path = SaveManager.save_path
	_owner_family = _owner_snapshot()
	_c("ön koşul: ücretli mağaza varsayılanı AÇIK (owner 2026-10-31), başlangıç bayrakları KAPALI, geçersiz kılma yok",
		IapCatalog.store_enabled and IapCatalog.STORE_ENABLED_DEFAULT and not StarterPack.billing_enabled
		and not StarterPack.offer_enabled and _main_script.billing_backend_override == null and _main_script.ads_backend_override == null)
	IapCatalog.store_enabled = false   # varsayılan artık AÇIK (owner 2026-10-31, A36 kanıtı): kapalı-mağaza yolu burada açıkça denenir
	_key_before = ProjectSettings.get_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) \
		if ProjectSettings.has_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) else null
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, FakeBillingBackend.test_public_key_base64())
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	StarterPack.clock_override_unix = T0 + 60
	MonetizationManager.time_scale = 0.05
	get_window().size = Vector2i(720, 1280)
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 240 s'de bitmedi")
			_teardown()
			get_tree().quit(2))

	await _a_flag_off()
	await _b_flag_on()
	await _c_consumable()
	await _d_no_ads()
	await _e_lifecycle()
	await _f_owner_1028()

	await _teardown()
	_c("son: kayıt yolu / bayraklar / saat / geçersiz kılmalar geri alındı, test klasörü silindi, sahibin kayıt ailesi aynı",
		SaveManager.save_path == _saved_path and IapCatalog.store_enabled == IapCatalog.STORE_ENABLED_DEFAULT and not StarterPack.billing_enabled
		and StarterPack.clock_override_unix == -1 and _main_script.billing_backend_override == null
		and _main_script.ads_backend_override == null and not DirAccess.dir_exists_absolute(DIR)
		and PurchaseVerifier.configured_key() == String(_key_before if _key_before != null else "") and _owner_snapshot() == _owner_family)
	_finished = true
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# --- A) Bayrak KAPALI ----------------------------------------------------------------------------------------------------

func _a_flag_off() -> void:
	print("-- A: bayrak KAPALI → servis yok, Shop V3, reklamlar aynı")
	_write_save({})
	var probe := FakeBillingBackend.new()
	probe.auto_connect = true
	probe.auto_details = true
	probe.details = _all_details()
	await _boot(probe)
	var shop: CanvasLayer = _main._screens[SHOP_TAB]
	_c("A: Main'de BillingService yok (sahte arka uç verilmişken bile), bağlantı / ayrıntı isteği yok",
		_main.billing_service() == null and _main.find_children("*", "BillingService", true, false).is_empty()
		and probe.connect_calls == 0 and probe.details_calls == 0)
	_main._show_tab(SHOP_TAB, false)
	await _settle(3)
	_c("A: Mağaza = Shop V3 — servis bağlı değil, ücretli bölüm kurulmadı, ücretli düğüm / kart / pencere yok",
		shop.store().billing() == null and not shop.store().is_built() and shop.store().paid_nodes().is_empty()
		and shop.find_children("*", "StoreProductCard", true, false).is_empty()
		and shop.find_children("*", "StarterPackCard", true, false).is_empty())
	_c("A: Ana Sayfa teklif yuvası boş ve gizli, Main'de teklif kartı yok", not _main._screens[0].offer_slot().visible
		and _main._screens[0].offer_slot().get_child_count() == 0 and _main.home_offer() == null)
	_main._show_tab(0, false)
	await _settle(2)
	var m: MonetizationManager = _main._ads
	var ids: Dictionary = await _ads_ready(m)
	_c("A: reklamlar aynı — no_ads kapalı, banner gösterildi (yuva > 0), geçiş reklamı hazır, ödüllü hazır",
		m != null and not m.ads_removed() and m.banner_state() == MonetizationManager.BannerState.SHOWN
		and _ads_fake.banner_shows.has(String(ids["banner"])) and m.banner_slot_px() > 0.0
		and m.is_interstitial_ready() and m.is_rewarded_ready())
	_make_interstitial_eligible(m)
	_c("A: otomatik geçiş reklamı uygun ve ENGELSİZ (no_ads yok)", m.interstitial_eligible()
		and m._interstitial_block_reason() == "")
	await _shutdown()


# --- B) Bayrak AÇIK + sahte arka uç --------------------------------------------------------------------------------------

func _b_flag_on() -> void:
	print("-- B: bayrak AÇIK (yalnız test) + sahte arka uç → 8 kart, Ana Sayfa teklifi")
	IapCatalog.store_enabled = true
	_write_save({})
	_bill_fake = FakeBillingBackend.new()
	_bill_fake.auto_connect = true
	_bill_fake.auto_details = true
	_bill_fake.auto_query = true
	_bill_fake.details = _all_details()
	await _boot(_bill_fake)
	var service: BillingService = _main.billing_service()
	_c("B: servis Main'in altında, bağlandı, fiyatlar yüklendi (mağaza kullanılabilir)", service != null
		and service.get_parent() == _main and service.is_store_available() and _bill_fake.connect_calls == 1)
	var shop: CanvasLayer = _main._screens[SHOP_TAB]
	_c("B: Mağaza servise sözleşme yüzeyiyle bağlı (set_billing)", shop.store().billing() == service)
	_main._show_tab(SHOP_TAB, false)
	await _settle(3)
	var cards: Dictionary = shop.store().cards()
	var shown: Array[String] = []
	var prices_ok: bool = true
	for id: String in cards:
		var card: StoreProductCard = cards[id]
		if card.is_visible_in_tree():
			shown.append(id)
			# Owner 2026-10-28: a filling Dough Jar (< 500) shows "FILLING" on its disabled CTA — its price is still Play's.
			var shown_price: String = card.price_text() if card.card_state() == StoreProductCard.CardState.FILLING 				else card.price_button().title()
			if shown_price != service.price_text(id):
				prices_ok = false
	var offer: StarterPackCard = shop.store().offer_card()
	if offer != null and offer.is_visible_in_tree():
		shown.append(IapCatalog.STARTER_PACK)
	# Owner 2026-10-28: + Reklamsız + Hamur paketi (görünür); Değer Paketi yalnız takip penceresinde (burada başlangıç
	# penceresi açık → gizli).
	_c("B: Mağaza'da 10 ücretli kart görünür (9 ürün + Başlangıç Paketi; Değer Paketi penceresi kapalı → gizli; Hamur Kavanozu "
		+ "dolarken de görünür) %s" % str(shown), shown.size() == 10 and cards.size() == 10 and not shown.has(IapCatalog.VALUE_PACK)
		and shown.has(IapCatalog.DOUGH_JAR))
	_c("B: kart fiyatları Play'in biçimlendirilmiş metni (AYNEN), Başlangıç Paketi CTA'sı da",
		prices_ok and offer != null and offer.price_text() == service.price_text(IapCatalog.STARTER_PACK)
		and offer.can_buy())
	_main._show_tab(0, false)
	await _settle(3)
	var home_offer: StarterPackCard = _main.home_offer()
	_c("B: Ana Sayfa OfferSlot'unda yerelleştirilmiş Başlangıç Paketi kartı, Play fiyatıyla, satın alınabilir",
		home_offer != null and home_offer.get_parent() == _main._screens[0].offer_slot()
		and _main._screens[0].offer_slot().visible and home_offer.is_localized()
		and home_offer.offer_card().title_text() == "STARTER PACK"
		and home_offer.price_text() == service.price_text(IapCatalog.STARTER_PACK) and home_offer.can_buy())
	var launches: int = _bill_fake.launch_calls.size()
	_press(home_offer.price_button())
	await _settle(3)
	var dialog: StorePurchaseDialog = shop.store().dialog()
	_c("B: Ana Sayfa kartı → Mağaza açıldı + AYNI onay penceresi (Başlangıç Paketi), satın alma henüz başlamadı",
		shop.visible and dialog != null and dialog.is_open() and dialog.product_id() == IapCatalog.STARTER_PACK
		and _bill_fake.launch_calls.size() == launches)
	_press(dialog.no_button())
	await _settle(2)
	_c("B: VAZGEÇ → pencere kapandı, satın alma yok", not dialog.is_open() and _bill_fake.launch_calls.size() == launches)


# --- C) Tüketilebilir --------------------------------------------------------------------------------------------------

func _c_consumable() -> void:
	print("-- C: tüketilebilir satın alma tam bir kez")
	var id: String = IapCatalog.DOUGH_SMALL
	var shop: CanvasLayer = _main._screens[SHOP_TAB]
	_main._show_tab(SHOP_TAB, false)
	await _settle(2)
	var dough_before: int = SaveManager.dough()
	var card: StoreProductCard = shop.store().card(id)
	_press(card.price_button())
	await _settle(1)
	var dialog: StorePurchaseDialog = shop.store().dialog()
	_c("C: kart → onay penceresi (Küçük Hamur, Play fiyatı)", dialog.is_open() and dialog.product_id() == id
		and dialog.price_text() == _main.billing_service().price_text(id))
	_press(dialog.yes_button())
	_press(dialog.yes_button())
	await _settle(1)
	_c("C: SATIN AL (çift dokunuş) → TEK Play akışı, hak henüz verilmedi", _bill_fake.launch_calls.count(id) == 1
		and SaveManager.dough() == dough_before)
	var token: String = _bill_fake.complete_purchase(id, BillingBackend.PurchaseState.PURCHASED)
	await _settle(2)
	var grant: int = int(IapCatalog.grant_of(id).get("dough", 0))
	_c("C: PURCHASED → +%d Hamur tam bir kez, onay istendi (tüketim onaydan SONRA)" % grant, grant == 400
		and SaveManager.dough() == dough_before + grant and _bill_fake.ack_calls.size() == 1
		and _bill_fake.consume_calls.is_empty())
	_bill_fake.replay_update(token)
	_bill_fake.emit_query()
	await _settle(2)
	_c("C: yinelenen callback + queryPurchases → ikinci hak YOK", SaveManager.dough() == dough_before + grant)
	_bill_fake.finish_acks()
	await _settle(1)
	_c("C: onay tamam → tüketim istendi", _bill_fake.consume_calls.size() == 1)
	_bill_fake.finish_consumes()
	_bill_fake.emit_query()
	await _settle(2)
	_c("C: tüketildi, Play listesinden kalktı, bakiye hâlâ tek hak; ürün yeniden satın alınabilir",
		SaveManager.dough() == dough_before + grant and _bill_fake.owned.is_empty()
		and _main.billing_service().can_purchase(id))


# --- D) no_ads -----------------------------------------------------------------------------------------------------------

func _d_no_ads() -> void:
	print("-- D: Reklamları Kaldır → banner + otomatik geçiş reklamı kapalı, ödüllü kalır")
	var m: MonetizationManager = _main._ads
	_main._show_tab(0, false)
	await _settle(2)
	var ids: Dictionary = await _ads_ready(m)
	_c("D: önce reklamlar açık — banner gösteriliyor, geçiş reklamı hazır, ödüllü hazır, no_ads kapalı",
		not m.ads_removed() and m.banner_state() == MonetizationManager.BannerState.SHOWN and m.is_interstitial_ready()
		and m.is_rewarded_ready())
	var consent_calls: int = _ads_fake.consent_update_calls
	var shop: CanvasLayer = _main._screens[SHOP_TAB]
	_main._show_tab(SHOP_TAB, false)
	await _settle(2)
	var id: String = IapCatalog.REMOVE_ADS
	_press(shop.store().card(id).price_button())
	await _settle(1)
	_press(shop.store().dialog().yes_button())
	await _settle(1)
	_bill_fake.complete_purchase(id, BillingBackend.PurchaseState.PURCHASED)
	await _settle(2)
	_c("D: PURCHASED → kayıtta no_ads, servis + Main yöneticiye iletti", SaveManager.iap_ads_removed()
		and _main.billing_service().ads_removed() and m.ads_removed())
	_main._show_tab(0, false)
	await _settle(2)
	_c("D: banner kaldırıldı (yuva 0, yüzey değişiminde yeniden yükleme yok), hazır geçiş reklamı atıldı",
		_ads_fake.banner_removed.has(String(ids["banner"])) and m.banner_state() == MonetizationManager.BannerState.IDLE
		and m.banner_slot_px() == 0.0 and _ads_fake.interstitial_removed.has(String(ids["interstitial"]))
		and not m.is_interstitial_ready())
	_make_interstitial_eligible(m)
	var shows: int = _ads_fake.interstitial_shows.size()
	var shown: bool = m.try_show_interstitial("round_finish", func() -> void: pass)
	_c("D: otomatik geçiş reklamı GÖSTERİLMEZ (sebep no_ads)", not shown and _ads_fake.interstitial_shows.size() == shows
		and m._interstitial_block_reason() == "no_ads")
	_c("D: oyuncunun başlattığı ödüllü reklam hazır kalır; rıza / UMP çağrıları değişmedi", m.is_rewarded_ready()
		and _ads_fake.consent_update_calls == consent_calls and m.ads_allowed())
	_c("D: Mağaza Reklamları Kaldır kartı SAHİPSİN (ömür boyu)", shop.store().card_state_for(id)
		== StoreProductCard.CardState.OWNED)


# --- E) Yaşam döngüsü ----------------------------------------------------------------------------------------------------

func _e_lifecycle() -> void:
	print("-- E: öne dönüş uzlaşması + yeni açılışta kayıttaki hak")
	var queries: int = _bill_fake.query_calls
	_main._notification(NOTIFICATION_APPLICATION_RESUMED)
	await _settle(2)
	_c("E: öne dönüş → servis Play ile uzlaştı (queryPurchases), no_ads korundu", _bill_fake.query_calls > queries
		and _main._ads.ads_removed())
	await _shutdown()
	IapCatalog.store_enabled = false
	await _boot(null)
	_c("E: bayrak KAPALI yeni açılış — servis yok ama kayıttaki no_ads hakkı reklam yöneticisine geldi (çevrimdışı)",
		_main.billing_service() == null and _main._ads != null and _main._ads.ads_removed())
	await _shutdown()


# --- F) Owner 2026-10-28 ---------------------------------------------------------------------------------------------

func _f_owner_1028() -> void:
	print("-- F: owner 2026-10-28 — ilk kayıp penceresi + Reklamları Kaldır önerisi")
	IapCatalog.store_enabled = true
	_write_save({"starter_offer": StarterPack.default_block()})
	_bill_fake = FakeBillingBackend.new()
	_bill_fake.auto_connect = true
	_bill_fake.auto_details = true
	_bill_fake.details = _all_details()
	await _boot(_bill_fake)
	_c("F: açılış gözlemi (kayıp yok) Başlangıç Paketi penceresini BAŞLATMAZ (FIRST_LOSS)",
		String(SaveManager.starter_offer_block()["status"]) == "none" and not _main._screens[0].offer_slot().visible)
	_main._start_level(load("res://resources/levels/level_04.tres"))
	await _settle(2)
	var board: Node2D = _main._board
	board._revives_used = board.MAX_REVIVES_PER_ROUND
	board._trigger_overflow_fail()
	await _settle(3)
	_c("F: ilk KAYBEDİLEN sabit level round'u pencereyi başlatır (active, start = şimdi, kalan 72 saat)",
		String(SaveManager.starter_offer_block()["status"]) == "active"
		and int(SaveManager.starter_offer_block()["start_unix"]) == T0 + 60
		and SaveManager.starter_offer_remaining(T0 + 60) == StarterPack.WINDOW_SEC)
	_main.abandon_run()
	await _settle(3)
	# Owner 2026-10-28 Hamur Kavanozu: yalnız ücretli mağaza açıkken, kesinleşen round kaydıyla dolar.
	var jar0: int = SaveManager.jar_amount()
	_main._start_level(load("res://resources/levels/level_04.tres"))
	await _settle(2)
	GameState.reset_run()
	GameState.merge_count = 7
	_main._board._finish(true)
	await _settle(3)
	_c("F: Hamur Kavanozu — kazanılan sabit level (7 merge) → +7 + 20 = +27, round kaydıyla diskte",
		SaveManager.jar_amount() == jar0 + 27 and int((_json(PATH).get("dough_jar", {}) as Dictionary).get("amount", -1)) == jar0 + 27)
	_main._result.hide_result()
	_main.abandon_run()
	await _settle(3)
	var nudge: RemoveAdsNudge = _main.remove_ads_nudge()
	var day: String = DailyRewards.day_key()
	_main._ads.interstitial_shown.emit()
	_main._ads.interstitial_shown.emit()
	_main._show_tab(0)
	await _settle(2)
	_c("F: 2 gerçek geçiş reklamı → öneri YOK", nudge != null and not nudge.visible and SaveManager.interstitials_on(day) == 2)
	_main._ads.interstitial_shown.emit()
	_main._show_tab(0)
	await _settle(2)
	_c("F: 3. geçiş reklamından sonraki sakin kabuk anı → öneri açık (Reklamları Kaldır + Reklamsız + Hamur, Play fiyatı), "
		+ "bugün işaretlendi", nudge.visible and nudge.shown_products() == [IapCatalog.REMOVE_ADS, IapCatalog.NO_ADS_BUNDLE]
		and nudge.buy_button(IapCatalog.NO_ADS_BUNDLE).text == _main.billing_service().price_text(IapCatalog.NO_ADS_BUNDLE)
		and SaveManager.remove_ads_nudge_offered_day() == day)
	var launches: int = _bill_fake.launch_calls.size()
	_press(nudge.buy_button(IapCatalog.NO_ADS_BUNDLE))
	await _settle(3)
	var dialog: StorePurchaseDialog = _main._screens[SHOP_TAB].store().dialog()
	_c("F: öneriden ürün → Mağaza + AYNI onay penceresi, satın alma henüz başlamadı", not nudge.visible
		and _main._active_tab == SHOP_TAB and dialog.is_open() and _bill_fake.launch_calls.size() == launches)
	dialog.close()
	_main._show_tab(0)
	await _settle(2)
	_c("F: aynı gün ikinci kez öneri YOK", not nudge.visible)
	SaveManager.mark_remove_ads_nudge_offered("")
	_main._ads.interstitial_shown.emit()
	_main._start_level(load("res://resources/levels/level_04.tres"))
	await _settle(2)
	_main._show_tab(0)
	_c("F: oyun sürerken (board var) öneri açılmaz", not nudge.visible)
	_main.abandon_run()
	await _settle(2)
	_main._last_back_msec = -100000
	if nudge.visible:
		_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle(1)
	_c("F: Android geri öneriyi kapatır", not nudge.visible)
	SaveManager.mark_remove_ads_nudge_offered("")
	var owned: bool = _main.billing_service().purchase(IapCatalog.REMOVE_ADS)
	_bill_fake.complete_purchase(IapCatalog.REMOVE_ADS, BillingBackend.PurchaseState.PURCHASED, "nudge-ra")
	await _settle(2)
	_main._show_tab(0)
	await _settle(2)
	_c("F: reklamsız sahibine öneri ASLA", owned and SaveManager.iap_ads_removed() and not nudge.visible)
	await _shutdown()
	IapCatalog.store_enabled = false
	_write_save({})
	await _boot(null)
	_c("F: bayrak KAPALI → öneri düğümü hiç yok", _main.remove_ads_nudge() == null)
	var jar_off: int = SaveManager.jar_amount()
	_main._start_level(load("res://resources/levels/level_04.tres"))
	await _settle(2)
	GameState.reset_run()
	GameState.merge_count = 9
	_main._board._finish(true)
	await _settle(3)
	_c("F: bayrak KAPALI → Hamur Kavanozu dolmaz", SaveManager.jar_amount() == jar_off)
	_main._result.hide_result()
	_main.abandon_run()
	await _settle(2)
	await _shutdown()


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


# --- Yardımcılar ---------------------------------------------------------------------------------------------------------

func _boot(billing: FakeBillingBackend) -> void:
	_ads_fake = FakeAdBackend.new()
	_ads_fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	_main_script.ads_backend_override = _ads_fake
	_main_script.billing_backend_override = billing
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _settle(3)
	_main_script.ads_backend_override = null
	_main_script.billing_backend_override = null
	if _main._ads != null:
		_main._ads.set_process(false)
		_ads_fake.complete_consent_update(true)
		_ads_fake.complete_init()
	await _settle(2)


func _shutdown() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
	_main = null
	await _settle(3)


## Banner / geçiş / ödüllü yüklemelerini tamamlar; kimlikleri döndürür.
func _ads_ready(m: MonetizationManager) -> Dictionary:
	await _settle(2)
	var banner: String = _ads_fake.complete_banner_load(true)
	var inter: String = _ads_fake.complete_interstitial_load(true) if not m.is_interstitial_ready() else ""
	if not m.is_rewarded_ready():
		_ads_fake.complete_rewarded_load(true)
	await _settle(2)
	if banner.is_empty() and not _ads_fake.banner_shows.is_empty():
		banner = _ads_fake.banner_shows[-1]
	if inter.is_empty():
		inter = m._interstitial_ready_id
	return {"banner": banner, "interstitial": inter}


func _make_interstitial_eligible(m: MonetizationManager) -> void:
	m.note_normal_round_finalized()
	m.note_normal_round_finalized()
	m._tick_active(AdPolicy.FORCED_INTERSTITIAL_MIN_INTERVAL_SEC)


func _all_details() -> Array:
	var out: Array = []
	var n: int = 0
	for id: String in IapCatalog.ids():
		n += 1
		out.append(BillingBackend.product_detail(id, "TEST %d,99" % n, "TEST"))
	return out


func _press(button: BaseButton) -> void:
	if button != null and button.is_visible_in_tree():
		button.pressed.emit()


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _write_save(extra: Dictionary) -> void:
	_clean()
	var content: Dictionary = {"highest_level_unlocked": 5, "dough": 500, "total_merges": 40,
		"powerups": {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "age_ad_band": "ADULT",
		"next_age_transition_date": "", "player_meta_version": 1, "player_xp": 0, "total_rounds_played": 0,
		"last_login_date": Time.get_date_string_from_system(), "language": "en",
		"starter_offer": {"version": 1, "status": "active", "start_unix": T0, "seen_max_unix": T0}}
	for key in extra:
		content[key] = extra[key]
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(content, "\t"))
	file.close()
	SaveManager.load_game()


func _teardown() -> void:
	if _main != null and is_instance_valid(_main):
		_main.free()
	_main = null
	_main_script.ads_backend_override = null
	_main_script.billing_backend_override = null
	IapCatalog.store_enabled = IapCatalog.STORE_ENABLED_DEFAULT
	StarterPack.billing_enabled = StarterPack.BILLING_ENABLED_DEFAULT
	StarterPack.offer_enabled = StarterPack.OFFER_ENABLED_DEFAULT
	StarterPack.clock_override_unix = -1
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, _key_before)
	MonetizationManager.time_scale = 1.0
	SaveFile.fault = SaveFile.Fault.NONE
	SaveManager.save_path = _saved_path
	SaveManager.data = _saved_data
	Localization.apply(_locale_before, false)
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)
	await get_tree().process_frame


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _clean() -> void:
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
