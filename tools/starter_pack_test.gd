extends Node
## TASK/062 Phase 1B — Başlangıç Paketi + billing iskeleti (StarterPack, BillingService + FakeBillingBackend, SaveManager
## `grant_starter_pack_checked`, StarterPackCard). Headless. GERÇEK Play / ağ / para YOK: yalnız deterministik TEST arka
## ucu — bu test "BILLING PASS" KANITI DEĞİLDİR (gerçek Play test ürünü doğrulaması ayrı, owner kapısı).
## Kayıt yolu `user://qa_starter_pack/`'a YÖNLENDİRİLİR (sahibin kaydına hiç yazılmaz); sonda yol / bellek / bayraklar /
## saat / hata enjeksiyonu geri alınır, test klasörü silinir, sahibin kayıt ailesi bayt bayt karşılaştırılır.
##
##   godot --headless --audio-driver Dummy --path . res://tools/starter_pack_test.tscn
##
## Bölümler:
##   A  saf model: blok / defter doğrulaması (fail-closed), durum, kalan süre, gözlem yazma kuralı, süre metni
##   B  bayrak KAPALI: servis yok, pencere başlamaz, kayda yazılmaz, teklif gizli
##   C  72 saat penceresi: başlangıç olayı, yeniden başlatma kalıcılığı, eski kayıt politikası, yeni kayıt
##   D  saat: geri alma uzatmaz (yeniden başlatma dahil), ileri alma erken bitirir ve kalıcı, geçersiz saat gizli
##   E  bozuk defter / blok: hak yok, defter onarılmaz
##   F  servis: bağlantı, fiyat (yalnız Play ayrıntısı), kopma / yeniden bağlanma
##   G  satın alma: CANCELLED / FAILED / ITEM_ALREADY_OWNED / PURCHASED (tek hak + kalıcı + sonra onay), yanlış ürün
##   H  yinelenen callback / aynı jeton iki kez / onay yoldayken tekrar / başka jeton (kayıt başına bir kez)
##   I  PENDING → hak yok → sonra PURCHASED → tek hak
##   J  geri yükleme: yeniden kurulum (boş kayıt + onaylı satın alma), MARK_OWNED_ONLY, onaysız (kaçan callback)
##   K  onay hatası + yeniden deneme; onaydan önce yeniden başlatma
##   L  SAVE_FAILED (geri alma, onay yok, yeniden deneme TEK hak) · SAVE_PENDING (onay kalıcılığa kadar ertelenir)
##   M  akış ortasında yeniden başlatma (callback kayboldu / bekleyen ödeme) · süre bitse de ödenen verilir
##   N  kart: fiyat yokken CTA yok, adetler, süre metni, kipler, buy_pressed, expired
##   O  kaynak sözleşmesi: bu dalda hiçbir ekrana bağlı değil, kodda fiyat / jeton logu yok
## RC P1-3: sahte satın almalar süreç içinde üretilen TEST RSA anahtarıyla imzalanır; açık yarısı proje ayarına YALNIZ
## bellekte konur (sonda geri alınır). RC P1-5 (C): yalnız ücretli mağaza bayrağı açıkken YENİ kayıtta pencere başlar.

const DIR: String = "user://qa_starter_pack"
const PATH: String = DIR + "/save.json"
const TMP: String = PATH + SaveFile.TEMP_SUFFIX
const BAK: String = PATH + SaveFile.BACKUP_SUFFIX
## Sabit test saati (2026-10-14 civarı, UTC).
const T0: int = 1792000000
const W: int = StarterPack.WINDOW_SEC
const TEST_PRICE: String = "TEST 9,99"
const BASE_DOUGH: int = 500

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _s: BillingService = null
var _f: FakeBillingBackend = null
var _outcomes: Array = []
var _granted_signals: int = 0
## Bu dosyadaki tüm sahte arka uçların consume çağrı toplamı (Başlangıç Paketi asla tüketilmez).
var _consume_total: int = 0
var _key_before: Variant = null


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _owner_snapshot()
	_c("ön koşul: kayıt yolu sahibin yolu, hata enjeksiyonu yok, bayraklar KAPALI (varsayılan)",
		SaveManager.save_path == SaveManager.SAVE_PATH and SaveFile.fault == SaveFile.Fault.NONE
		and not StarterPack.billing_enabled and not StarterPack.offer_enabled
		and not StarterPack.BILLING_ENABLED_DEFAULT and not StarterPack.OFFER_ENABLED_DEFAULT and IapCatalog.STORE_ENABLED_DEFAULT)
	IapCatalog.store_enabled = false   # varsayılan artık AÇIK (owner 2026-10-31, A36 kanıtı): kapalı-mağaza yolu burada açıkça denenir
	_key_before = ProjectSettings.get_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) \
		if ProjectSettings.has_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) else null
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, FakeBillingBackend.test_public_key_base64())
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	SaveManager.starter_pack_granted.connect(_on_granted)
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 240 s'de bitmedi — kayıt yolu geri alındı")
			_teardown()
			get_tree().quit(2))

	_model()
	_flags_off()
	_window()
	_clock()
	_corrupt()
	_service_basic()
	_purchase_paths()
	_duplicates()
	_pending()
	_restore()
	_ack_retry()
	_save_failed()
	_save_pending()
	_restart_mid_flow()
	await _card_ui()
	_sources()

	_teardown()
	_c("son: kayıt yolu / bayraklar / saat / hata enjeksiyonu geri alındı, test klasörü silindi, sahibin kayıt ailesi bayt "
		+ "bayt aynı", SaveManager.save_path == SaveManager.SAVE_PATH and SaveFile.fault == SaveFile.Fault.NONE
		and not StarterPack.billing_enabled and not StarterPack.offer_enabled and StarterPack.clock_override_unix == -1
		and IapCatalog.store_enabled == IapCatalog.STORE_ENABLED_DEFAULT and PurchaseVerifier.configured_key() == String(_key_before if _key_before != null else "")
		and not DirAccess.dir_exists_absolute(DIR) and _owner_snapshot() == _owner_family)
	_finished = true
	print("SONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if _finished:
		return
	print("  [FAIL] test SONUC'tan önce ağaçtan çıktı — kayıt yolu geri alındı")
	_teardown()


func _teardown() -> void:
	_drop()
	SaveFile.fault = SaveFile.Fault.NONE
	StarterPack.billing_enabled = StarterPack.BILLING_ENABLED_DEFAULT
	StarterPack.offer_enabled = StarterPack.OFFER_ENABLED_DEFAULT
	StarterPack.start_trigger = StarterPack.START_TRIGGER_DEFAULT
	StarterPack.legacy_policy = StarterPack.LEGACY_POLICY_DEFAULT
	StarterPack.restore_policy = StarterPack.RESTORE_POLICY_DEFAULT
	StarterPack.clock_override_unix = -1
	IapCatalog.store_enabled = IapCatalog.STORE_ENABLED_DEFAULT
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, _key_before)
	if SaveManager.starter_pack_granted.is_connected(_on_granted):
		SaveManager.starter_pack_granted.disconnect(_on_granted)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


# --- A) Saf model ------------------------------------------------------------------------------------------------------

func _model() -> void:
	print("-- A: saf model")
	var inel: Dictionary = StarterPack.ineligible_block()
	_c("A içerik KİLİTLİ: 4 güç × 3 = 12 + 500 Hamur; pencere 259 200 s; ürün kimliği tek sabit",
		StarterPack.POWER_COUNT == 3 and StarterPack.DOUGH == 500 and StarterPack.total_powers() == 12
		and StarterPack.power_contents().size() == 4 and W == 259200 and not StarterPack.PRODUCT_ID.is_empty())
	_c("A sanitize fail-closed: sözlük değil / null / sürüm 2 / bilinmeyen durum / negatif / aralık dışı / aktif+start 0 → "
		+ "ineligible", StarterPack.sanitize("x") == inel and StarterPack.sanitize(null) == inel
		and StarterPack.sanitize(_block("active", T0, T0, 2)) == inel
		and StarterPack.sanitize(_block("weird", T0, T0)) == inel and StarterPack.sanitize(_block("active", -5, T0)) == inel
		and StarterPack.sanitize(_block("active", 100, 100)) == inel and StarterPack.sanitize(_block("active", 0, 0)) == inel
		and StarterPack.sanitize({"version": 1, "status": "active", "start_unix": "1792000000", "seen_max_unix": 0}) == inel
		and StarterPack.sanitize({"version": 1, "status": "active", "start_unix": 1792000000.5, "seen_max_unix": 0}) == inel)
	var good: Dictionary = StarterPack.sanitize({"version": 1.0, "status": "active", "start_unix": float(T0),
		"seen_max_unix": float(T0 - 50)})
	_c("A sanitize: JSON float sayılar kabul, seen_max start'ın gerisindeyse start'a çekilir",
		good == _block("active", T0, T0))
	var active: Dictionary = _block("active", T0, T0)
	_c("A durum: ACTIVE, kalan = W − geçen; bitiş anında EXPIRED; none → NOT_STARTED; purchased → PURCHASED",
		StarterPack.state(active, T0 + 10) == StarterPack.State.ACTIVE
		and StarterPack.remaining_sec(active, T0 + 3600) == W - 3600
		and StarterPack.state(active, T0 + W) == StarterPack.State.EXPIRED and StarterPack.remaining_sec(active, T0 + W) == 0
		and StarterPack.state(StarterPack.default_block(), T0) == StarterPack.State.NOT_STARTED
		and StarterPack.state(_block("purchased", T0, T0), T0) == StarterPack.State.PURCHASED)
	_c("A geçersiz saat (1970 / 2100 sonrası) → CLOCK_INVALID, kalan 0; bozuk defter → INELIGIBLE",
		StarterPack.state(active, 0) == StarterPack.State.CLOCK_INVALID
		and StarterPack.state(active, StarterPack.MAX_VALID_UNIX + 1) == StarterPack.State.CLOCK_INVALID
		and StarterPack.remaining_sec(active, 0) == 0 and StarterPack.state(active, T0, false) == StarterPack.State.INELIGIBLE)
	var obs: Dictionary = StarterPack.after_observe(active, T0 + 60)
	var obs2: Dictionary = StarterPack.after_observe(active, T0 + StarterPack.SEEN_PERSIST_STEP_SEC)
	var near_end: Dictionary = _block("active", T0, T0 + W - 10)
	var obs3: Dictionary = StarterPack.after_observe(near_end, T0 + W + 1)
	_c("A gözlem: adım altında yazma yok; adımda yazma; bitişi geçen gözlem adım altında da YAZAR; geri saat hiçbir şey",
		not bool(obs["persist"]) and bool(obs2["persist"])
		and int((obs2["block"] as Dictionary)["seen_max_unix"]) == T0 + StarterPack.SEEN_PERSIST_STEP_SEC
		and bool(obs3["persist"]) and not bool(StarterPack.after_observe(active, T0 - 5000)["persist"])
		and not bool(StarterPack.after_observe(StarterPack.default_block(), T0 + 9999)["persist"]))
	# Owner 2026-10-28: takip teklifi (Değer Paketi) — başlangıç penceresi bittikten sonra aynı uzunlukta bir pencere.
	_c("A takip teklifi: başlangıç ACTIVE iken NOT_STARTED; W..2W ACTIVE (kalan 2W − geçen); 2W'de EXPIRED; satın alınmış / "
		+ "uygun değil → INELIGIBLE; gözlem 2W'ye kadar sürer ve 2W'yi geçen gözlem YAZAR",
		StarterPack.follow_up_state(active, T0 + 10) == StarterPack.State.NOT_STARTED
		and StarterPack.follow_up_state(active, T0 + W) == StarterPack.State.ACTIVE
		and StarterPack.follow_up_remaining_sec(active, T0 + W + 3600) == W - 3600
		and StarterPack.follow_up_state(active, T0 + 2 * W) == StarterPack.State.EXPIRED
		and StarterPack.follow_up_state(_block("purchased", T0, T0), T0 + W + 5) == StarterPack.State.INELIGIBLE
		and StarterPack.follow_up_state(inel, T0 + W + 5) == StarterPack.State.INELIGIBLE
		and bool(StarterPack.after_observe(_block("active", T0, T0 + W + 5), T0 + W + 5 + StarterPack.SEEN_PERSIST_STEP_SEC)["persist"])
		and bool(StarterPack.after_observe(_block("active", T0, T0 + 2 * W - 10), T0 + 2 * W + 1)["persist"])
		and not bool(StarterPack.after_observe(_block("active", T0, T0 + 2 * W + 1), T0 + 3 * W)["persist"]))
	_c("A süre metni: > 24 saat '2G 5S', ≤ 24 saat 'SS:DD:ss', negatif 00:00:00",
		StarterPack.format_remaining(2 * 86400 + 5 * 3600 + 59) == "2G 5S"
		and StarterPack.format_remaining(3725) == "01:02:05" and StarterPack.format_remaining(86400) == "24:00:00"
		and StarterPack.format_remaining(-4) == "00:00:00")
	var h: String = StarterPack.hash_token("abc")
	_c("A jeton özeti: SHA-256 hex (64), ham jetondan farklı; is_token_hash biçim denetimi",
		h.length() == 64 and StarterPack.is_token_hash(h) and h != "abc" and not StarterPack.is_token_hash("abc")
		and not StarterPack.is_token_hash(h.to_upper()) and not StarterPack.is_token_hash(7))
	var entry: Dictionary = {"product": StarterPack.PRODUCT_ID, "token_sha256": h, "unix": T0}
	var too_many: Array = []
	for i in StarterPack.LEDGER_CAP + 1:
		too_many.append({"product": "p", "token_sha256": StarterPack.hash_token(str(i)), "unix": 1})
	_c("A defter fail-closed: sözlük değil / sürüm yok / granted dizi değil / biçimsiz kayıt / tekrar eden özet / tavan aşımı "
		+ "→ {} ; sağlam defter aynen", StarterPack.sanitize_ledger("x").is_empty()
		and StarterPack.sanitize_ledger({"granted": []}).is_empty()
		and StarterPack.sanitize_ledger({"version": 1, "granted": "x"}).is_empty()
		and StarterPack.sanitize_ledger({"version": 1, "granted": [{"product": "p", "token_sha256": "kisa", "unix": 1}]}).is_empty()
		and StarterPack.sanitize_ledger({"version": 1, "granted": [entry, entry]}).is_empty()
		and StarterPack.sanitize_ledger({"version": 1, "granted": too_many}).is_empty()
		and StarterPack.sanitize_ledger({"version": 1, "granted": [entry]}) == {"version": 1, "granted": [entry]})
	StarterPack.billing_enabled = true
	StarterPack.offer_enabled = true
	_c("A is_offer_visible: bayraklar + Play fiyatı + Play sahipliği yok + ACTIVE — herhangi biri eksikse false",
		StarterPack.is_offer_visible(active, T0 + 5, true, false)
		and not StarterPack.is_offer_visible(active, T0 + 5, false, false)
		and not StarterPack.is_offer_visible(active, T0 + 5, true, true)
		and not StarterPack.is_offer_visible(active, T0 + W + 5, true, false)
		and not StarterPack.is_offer_visible(active, T0 + 5, true, false, false)
		and not StarterPack.is_offer_visible(StarterPack.default_block(), T0, true, false))
	StarterPack.offer_enabled = false
	var only_billing: bool = StarterPack.is_offer_visible(active, T0 + 5, true, false)
	StarterPack.billing_enabled = false
	StarterPack.offer_enabled = true
	var only_offer: bool = StarterPack.is_offer_visible(active, T0 + 5, true, false)
	_flags(false)
	_c("A is_offer_visible: bayraklardan biri kapalıysa false (billing tek başına / teklif tek başına)",
		not only_billing and not only_offer and not StarterPack.is_offer_visible(active, T0 + 5, true, false))


# --- B) Bayrak KAPALI --------------------------------------------------------------------------------------------------

func _flags_off() -> void:
	print("-- B: özellik bayrağı KAPALI (varsayılan)")
	_flags(false)
	_reset({"starter_offer": StarterPack.default_block()})
	var before: PackedByteArray = _bytes(PATH)
	var fake := FakeBillingBackend.new()
	fake.auto_connect = true
	_c("B BillingService.create(fake) → null; arka uca dokunulmadı (bağlantı isteği 0)",
		BillingService.create(fake) == null and fake.connect_calls == 0)
	_c("B gözlem hiçbir şey yazmaz, pencere başlamaz (blok 'none', disk bayt bayt aynı)",
		not SaveManager.observe_starter_offer(T0) and String(SaveManager.starter_offer_block()["status"]) == "none"
		and _bytes(PATH) == before)
	_reset({"starter_offer": _block("active", T0, T0)})
	_c("B aktif pencere + fiyat olsa da teklif GİZLİ", not StarterPack.is_offer_visible(SaveManager.starter_offer_block(),
		T0 + 5, true, false))
	StarterPack.billing_enabled = true
	var svc: BillingService = BillingService.create(fake)
	var play_null: bool = BillingService.create() == null
	_c("B yalnız billing AÇIK, teklif KAPALI: servis kurulabilir ama kart HIDDEN (fiyat yüklü olsa da); masaüstünde eklenti "
		+ "yok → create() null", svc != null and play_null and not PlayBillingBackend.is_available())
	if svc != null:
		svc.auto_reconnect = false
		add_child(svc)
		fake.emit_details([BillingBackend.product_detail(StarterPack.PRODUCT_ID, TEST_PRICE)])
		_c("B (devam) fiyat yüklü, kart HIDDEN, satın alma açılmaz", svc.has_price()
			and svc.card_state(T0 + 5) == BillingService.CardState.HIDDEN and not svc.buy_starter_pack()
			and fake.launch_calls.is_empty())
		remove_child(svc)
		svc.free()
	_flags(false)


# --- C) 72 saat penceresi ---------------------------------------------------------------------------------------------

func _window() -> void:
	print("-- C: 72 saat penceresi")
	_flags(true)
	StarterPack.clock_override_unix = T0
	_reset({"starter_offer": StarterPack.default_block(), "onboarding_completed": false, "onboarding_completed_day": ""})
	var before: PackedByteArray = _bytes(PATH)
	_c("C onboarding bitmeden (öneri S2) pencere BAŞLAMAZ, yazma yok", not SaveManager.observe_starter_offer(T0)
		and String(SaveManager.starter_offer_block()["status"]) == "none" and _bytes(PATH) == before
		and SaveManager.starter_offer_state(T0) == StarterPack.State.NOT_STARTED)
	SaveManager.complete_onboarding("2026-10-14")
	_c("C owner 2026-10-28 FIRST_LOSS (varsayılan): onboarding tamam ama kayıp yok → gözlem pencereyi BAŞLATMAZ",
		StarterPack.START_TRIGGER_DEFAULT == StarterPack.StartTrigger.FIRST_LOSS and not SaveManager.observe_starter_offer(T0)
		and String(_disk_block()["status"]) == "none")
	_c("C ilk KAYBEDİLEN round gözlemi pencereyi başlatır (TEK yazma): disk active, start = şimdi",
		SaveManager.observe_starter_offer(T0, true) and _disk_block() == _block("active", T0, T0)
		and SaveManager.starter_offer_remaining(T0) == W)
	_c("C ikinci gözlem (aynı an) yazmaz; kalan süre zamanla azalır", not SaveManager.observe_starter_offer(T0 + 60)
		and SaveManager.starter_offer_remaining(T0 + 3600) == W - 3600)
	SaveManager.load_game()
	_c("C yeniden başlatma (load_game) süreyi SIFIRLAMAZ: start aynı, kalan W − 2 saat",
		int(SaveManager.starter_offer_block()["start_unix"]) == T0 and SaveManager.starter_offer_remaining(T0 + 7200) == W - 7200)
	_c("C aktif pencerede gözlem adımı (≥ 300 s) seen_max'i diske taşır",
		SaveManager.observe_starter_offer(T0 + 400) and int(_disk_block()["seen_max_unix"]) == T0 + 400)
	StarterPack.start_trigger = StarterPack.StartTrigger.FIRST_LAUNCH
	_reset({"starter_offer": StarterPack.default_block(), "onboarding_completed": false, "onboarding_completed_day": ""})
	_c("C başlangıç olayı FIRST_LAUNCH (S1): onboarding beklenmeden ilk gözlemde başlar",
		SaveManager.observe_starter_offer(T0) and String(_disk_block()["status"]) == "active")
	StarterPack.start_trigger = StarterPack.START_TRIGGER_DEFAULT
	_reset({})
	before = _bytes(PATH)
	_c("C bloğu OLMAYAN eski kayıt (öneri INELIGIBLE): bellekte 'ineligible', yüklemede yazma yok, gözlem başlatmaz",
		String(SaveManager.starter_offer_block()["status"]) == "ineligible" and _bytes(PATH) == before
		and not SaveManager.observe_starter_offer(T0) and SaveManager.starter_offer_state(T0) == StarterPack.State.INELIGIBLE)
	StarterPack.legacy_policy = StarterPack.LegacyPolicy.ONE_TIME_WINDOW
	SaveManager.load_game()
	_c("C eski kayıt politikası ONE_TIME_WINDOW: 'none' → ilk kayıp gözleminde tek seferlik 72 saat",
		String(SaveManager.starter_offer_block()["status"]) == "none" and SaveManager.observe_starter_offer(T0, true)
		and String(_disk_block()["status"]) == "active")
	StarterPack.legacy_policy = StarterPack.LEGACY_POLICY_DEFAULT
	_clean()
	SaveManager.load_game()
	_c("C YENİ kayıt (dosya yok): blok 'none' + boş defter diskte (başlangıç hediyesi yazmasıyla), pencere başlamadı",
		String(_disk_block()["status"]) == "none" and _disk().get("iap") is Dictionary
		and int((_disk()["iap"] as Dictionary).get("version", 0)) == 1 and (_disk()["iap"] as Dictionary).get("granted") == []
		and SaveManager.starter_offer_state(T0) == StarterPack.State.NOT_STARTED)
	_flags(false)
	_store_flag_window()


## RC P1-5: YALNIZ ücretli mağaza bayrağı (IapCatalog.store_enabled) açık, eski çift KAPALI — tohumlanmış blok YOK, YENİ kayıt
## (dosya yok) → onboarding bitmeden başlamaz; bitince ilk gözlem pencereyi başlatır; kart teklifi aynı kuralla görünür.
func _store_flag_window() -> void:
	_flags(false)
	IapCatalog.store_enabled = true
	StarterPack.clock_override_unix = T0
	_clean()
	SaveManager.load_game()
	var fresh: bool = String(SaveManager.starter_offer_block()["status"]) == "none" and not SaveManager.onboarding_completed() \
		and not StarterPack.billing_enabled and not StarterPack.offer_enabled and StarterPack.flags_on()
	var waits: bool = not SaveManager.observe_starter_offer(T0) and String(_disk_block()["status"]) == "none"
	SaveManager.complete_onboarding("2026-10-14")
	var started: bool = SaveManager.observe_starter_offer(T0, true) and _disk_block() == _block("active", T0, T0) \
		and SaveManager.starter_offer_state(T0) == StarterPack.State.ACTIVE and SaveManager.starter_offer_remaining(T0) == W
	_boot()
	var card: bool = _s.card_state(T0 + 5) == BillingService.CardState.OFFER and _s.can_purchase(StarterPack.PRODUCT_ID)
	_drop()
	_c("C RC P1-5: yalnız ücretli mağaza bayrağı AÇIK (eski çift kapalı), YENİ kayıt / tohumsuz blok: onboarding öncesi "
		+ "başlamaz; onboarding sonrası ilk kayıp gözlemi pencereyi başlatır (disk active, kalan 72 s); kart OFFER + satın alınabilir",
		fresh and waits and started and card)
	IapCatalog.store_enabled = false
	_reset({"starter_offer": StarterPack.default_block()})
	_c("C bayrakların hepsi KAPALI → gözlem yine hiçbir şey yazmaz", not SaveManager.observe_starter_offer(T0)
		and String(SaveManager.starter_offer_block()["status"]) == "none")


# --- D) Saat ----------------------------------------------------------------------------------------------------------

func _clock() -> void:
	print("-- D: saat geri / ileri / geçersiz")
	_flags(true)
	_reset({"starter_offer": _block("active", T0, T0)})
	SaveManager.observe_starter_offer(T0 + 7200)
	var back: int = T0 - 86400
	_c("D saat 1 gün GERİ: kalan süre ARTMAZ (W − 2 saat), teklif uzamaz", SaveManager.starter_offer_remaining(back) == W - 7200
		and SaveManager.starter_offer_state(back) == StarterPack.State.ACTIVE)
	SaveManager.load_game()
	_c("D geri alınmış saatle yeniden başlatma: yine W − 2 saat (yüksek su işareti diskte)",
		SaveManager.starter_offer_remaining(back) == W - 7200 and not SaveManager.observe_starter_offer(back))
	_c("D saat İLERİ (pencere sonrası): EXPIRED + bitiş HEMEN diske", SaveManager.observe_starter_offer(T0 + W + 10)
		and SaveManager.starter_offer_state(T0 + W + 10) == StarterPack.State.EXPIRED
		and int(_disk_block()["seen_max_unix"]) == T0 + W + 10)
	SaveManager.load_game()
	_c("D saat düzeltilip yeniden başlatılsa da EXPIRED kalır (teklif geri gelmez)",
		SaveManager.starter_offer_state(T0 + 100) == StarterPack.State.EXPIRED and SaveManager.starter_offer_remaining(T0 + 100) == 0)
	_reset({"starter_offer": _block("active", T0, T0)})
	var before: PackedByteArray = _bytes(PATH)
	_c("D geçersiz saat (0 / 2100 sonrası): CLOCK_INVALID, gözlem yazmaz, teklif gizli",
		SaveManager.starter_offer_state(0) == StarterPack.State.CLOCK_INVALID and not SaveManager.observe_starter_offer(0)
		and not SaveManager.observe_starter_offer(StarterPack.MAX_VALID_UNIX + 10) and _bytes(PATH) == before
		and not StarterPack.is_offer_visible(SaveManager.starter_offer_block(), 0, true, false))
	_flags(false)


# --- E) Bozuk defter / blok -------------------------------------------------------------------------------------------

func _corrupt() -> void:
	print("-- E: bozuk defter / blok")
	_flags(true)
	var g: Dictionary = SaveManager.StarterGrantResult
	_reset({"starter_offer": _block("active", T0, T0), "iap": "bozuk"})
	var before: PackedByteArray = _bytes(PATH)
	var stocks: Array = _stocks()
	_c("E bozuk defter: ledger_ok false, durum INELIGIBLE (teklif gizli), hak → LEDGER_CORRUPT, hiçbir alan / disk değişmedi",
		not SaveManager.starter_ledger_ok() and SaveManager.starter_offer_state(T0) == StarterPack.State.INELIGIBLE
		and SaveManager.grant_starter_pack_checked(StarterPack.hash_token("t1"), BillingBackend.PurchaseState.PURCHASED,
			false, T0) == g.LEDGER_CORRUPT and _stocks() == stocks and SaveManager.dough() == BASE_DOUGH
		and _bytes(PATH) == before)
	SaveManager.save_game()
	_c("E bozuk defter ONARILMAZ: doğal kayıttan sonra diskte ham değer aynen ('bozuk')", _disk().get("iap") == "bozuk")
	_reset({"starter_offer": {"version": 9, "status": "active", "start_unix": T0, "seen_max_unix": T0}})
	_c("E bozuk / bilinmeyen sürümlü blok → yüklemede 'ineligible' (yeni pencere açmaz)",
		String(SaveManager.starter_offer_block()["status"]) == "ineligible")
	_reset({"starter_offer": null})
	_c("E blok null → 'ineligible'", String(SaveManager.starter_offer_block()["status"]) == "ineligible")
	_reset({"starter_offer": _block("active", T0, T0)})
	_c("E hak doğrulama: biçimsiz özet → INVALID, PENDING / belirsiz durum → NOT_PURCHASED; yazma yok",
		SaveManager.grant_starter_pack_checked("kisa", BillingBackend.PurchaseState.PURCHASED, false, T0) == g.INVALID
		and SaveManager.grant_starter_pack_checked(StarterPack.hash_token("p"), BillingBackend.PurchaseState.PENDING, false,
			T0) == g.NOT_PURCHASED
		and SaveManager.grant_starter_pack_checked(StarterPack.hash_token("p"), BillingBackend.PurchaseState.UNSPECIFIED,
			false, T0) == g.NOT_PURCHASED and _stocks() == [1, 1, 1, 1])
	_flags(false)


# --- F) Servis: bağlantı ve fiyat -------------------------------------------------------------------------------------

func _service_basic() -> void:
	print("-- F: servis — bağlantı, fiyat, kopma")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_drop()
	_f = FakeBillingBackend.new()
	_s = BillingService.create(_f)
	_s.auto_reconnect = false
	add_child(_s)
	_c("F create + ağaç: CONNECTING, bağlantı isteği 1, kart HIDDEN (fiyat yok)", _s.state() == BillingService.State.CONNECTING
		and _f.connect_calls == 1 and _s.card_state() == BillingService.CardState.HIDDEN)
	_f.complete_connection(true)
	_c("F bağlandı: READY, ürün ayrıntısı + satın alma sorgusu istendi, ayrıntı gelmeden kart HIDDEN",
		_s.state() == BillingService.State.READY and _f.details_calls == 1 and _f.query_calls == 1
		and _s.card_state() == BillingService.CardState.HIDDEN and not _s.buy_starter_pack())
	_f.emit_details([BillingBackend.product_detail(StarterPack.PRODUCT_ID, "")])
	var no_price: bool = _s.card_state() == BillingService.CardState.HIDDEN
	_f.emit_details([BillingBackend.product_detail("baska_urun", TEST_PRICE)])
	var wrong: bool = _s.card_state() == BillingService.CardState.HIDDEN
	_c("F fiyatsız ayrıntı / başka ürün → kart HIDDEN (sahte fiyat yok)", no_price and wrong and not _s.has_price())
	_f.emit_details([BillingBackend.product_detail(StarterPack.PRODUCT_ID, TEST_PRICE, "TEST")])
	_c("F Play fiyatı geldi → OFFER, fiyat metni AYNEN Play'inki", _s.card_state() == BillingService.CardState.OFFER
		and _s.starter_price_text() == TEST_PRICE and _s.is_offer_visible())
	_f.emit_details_failed()
	_c("F ayrıntı hatası → fiyat silinir, HIDDEN", _s.card_state() == BillingService.CardState.HIDDEN and not _s.has_price())
	_f.drop_connection()
	_c("F bağlantı koptu → DISCONNECTED (kendiliğinden yeniden bağlanma testte kapalı)",
		_s.state() == BillingService.State.DISCONNECTED and _f.connect_calls == 1)
	_s.on_app_resumed()
	_c("F öne dönüş yeniden bağlanır (CONNECTING, istek 2)", _s.state() == BillingService.State.CONNECTING
		and _f.connect_calls == 2)
	_f.complete_connection(false)
	_c("F bağlantı hatası → DISCONNECTED", _s.state() == BillingService.State.DISCONNECTED)
	_s.on_app_resumed()
	_f.complete_connection(true)
	_c("F yeniden bağlandı: ayrıntı yeniden istendi (fiyat geri) + sorgu", _s.state() == BillingService.State.READY
		and _f.details_calls == 2 and _f.query_calls == 2)
	_drop()
	_flags(false)


# --- G) Satın alma yolları --------------------------------------------------------------------------------------------

func _purchase_paths() -> void:
	print("-- G: satın alma — iptal / hata / zaten sahip / başarı")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var o: Dictionary = BillingService.Outcome
	_c("G hazır: OFFER", _s.card_state() == BillingService.CardState.OFFER)
	_c("G CTA → Play sayfası açılır (tek istek), kart BUSY, ikinci basış açmaz", _s.buy_starter_pack()
		and _f.launch_calls == [StarterPack.PRODUCT_ID] and _s.card_state() == BillingService.CardState.BUSY
		and not _s.buy_starter_pack() and _f.launch_calls.size() == 1)
	_f.fail_purchase(BillingBackend.Response.USER_CANCELED)
	_c("G USER_CANCELED → CANCELLED, hiçbir şey verilmedi, kart yeniden OFFER", _last() == [o.CANCELLED, false]
		and _stocks() == [1, 1, 1, 1] and SaveManager.dough() == BASE_DOUGH and _granted_signals == 0
		and _s.card_state() == BillingService.CardState.OFFER)
	_s.buy_starter_pack()
	_f.fail_purchase(BillingBackend.Response.ERROR)
	_c("G ERROR → FAILED, hiçbir şey verilmedi", _last() == [o.FAILED, false] and _stocks() == [1, 1, 1, 1]
		and SaveManager.iap_ledger()["granted"] == [])
	var queries: int = _f.query_calls
	_s.buy_starter_pack()
	_f.fail_purchase(BillingBackend.Response.ITEM_ALREADY_OWNED)
	_c("G ITEM_ALREADY_OWNED → ALREADY_OWNED + queryPurchases (tek yol), hiçbir şey verilmedi",
		_last() == [o.ALREADY_OWNED, false] and _f.query_calls == queries + 1 and _stocks() == [1, 1, 1, 1])
	_f.complete_purchase("baska_urun", BillingBackend.PurchaseState.PURCHASED, "tok-other")
	_c("G başka ürünün satın alması yok sayılır (hak / onay yok)", _stocks() == [1, 1, 1, 1] and _f.ack_calls.is_empty())
	_s.buy_starter_pack()
	var token: String = _f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-A")
	var disk: Dictionary = _disk()
	_c("G PURCHASED → GRANTED: her güç +3 (1 → 4), Hamur +500, defter 1 kayıt (özet), teklif 'purchased', starter_pack_granted 1",
		_last() == [o.GRANTED, false] and _stocks() == [4, 4, 4, 4] and SaveManager.dough() == BASE_DOUGH + 500
		and SaveManager.iap_ledger()["granted"].size() == 1 and _granted_signals == 1
		and StarterPack.ledger_has_token(SaveManager.iap_ledger(), StarterPack.hash_token(token))
		and SaveManager.starter_pack_owned() and SaveManager.starter_offer_state(T0) == StarterPack.State.PURCHASED)
	_c("G hak KALICI (kanonik disk aynı değerler) ve ONAY yalnız ondan sonra (tek istek)",
		int(disk.get("dough", -1)) == BASE_DOUGH + 500 and int((disk.get("powerups", {}) as Dictionary).get("clear_small", -1)) == 4
		and String((disk.get("starter_offer", {}) as Dictionary).get("status", "")) == "purchased"
		and SaveManager.starter_grant_is_durable(StarterPack.hash_token(token)) and _f.ack_calls == [token])
	_c("G gizlilik: ham jeton kayıt dosyasında YOK (yalnız SHA-256)", not FileAccess.get_file_as_string(PATH).contains(token)
		and FileAccess.get_file_as_string(PATH).contains(StarterPack.hash_token(token)))
	_c("G sahip olunca kart HIDDEN, CTA satın alma açmaz", _s.card_state() == BillingService.CardState.HIDDEN
		and not _s.buy_starter_pack() and _f.launch_calls.size() == 4)
	_f.finish_acks()
	_c("G onay tamam: Play listesinde acknowledged", _acked_on_play(token))
	_drop()
	_flags(false)


# --- H) Yinelenen callback / aynı jeton -------------------------------------------------------------------------------

func _duplicates() -> void:
	print("-- H: yinelenen callback / aynı jeton / başka jeton")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var o: Dictionary = BillingService.Outcome
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-B")
	var after_first: PackedByteArray = _bytes(PATH)
	_f.replay_update("tok-B")
	_f.replay_update("tok-B")
	_c("H yinelenen callback (onay yoldayken ×2): ikinci hak YOK, ikinci kutlama YOK, disk aynı, onay isteği TEK",
		_stocks() == [4, 4, 4, 4] and SaveManager.dough() == BASE_DOUGH + 500 and _count(o.GRANTED) == 1
		and _bytes(PATH) == after_first and _f.ack_calls == ["tok-B"] and _granted_signals == 1)
	_f.finish_acks()
	_f.emit_query()
	_f.emit_query()
	_c("H aynı jeton sorgudan iki kez daha (onaylı): DUPLICATE — hak / onay / yazma yok",
		_stocks() == [4, 4, 4, 4] and _count(o.GRANTED) == 1 and _f.ack_calls.is_empty() and _bytes(PATH) == after_first)
	var g: Dictionary = SaveManager.StarterGrantResult
	_c("H doğrudan çağrı: aynı özet → DUPLICATE; başka özet (kayıt zaten aldı) → ALREADY_OWNED; yazma yok",
		SaveManager.grant_starter_pack_checked(StarterPack.hash_token("tok-B"), BillingBackend.PurchaseState.PURCHASED, true,
			T0) == g.DUPLICATE and SaveManager.grant_starter_pack_checked(StarterPack.hash_token("tok-X"),
			BillingBackend.PurchaseState.PURCHASED, false, T0) == g.ALREADY_OWNED and _bytes(PATH) == after_first)
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-C")
	_c("H aynı kayda BAŞKA jetonla ikinci satın alma (hesap değişimi): ALREADY_OWNED — hak YOK, ONAY YOK (Play 3 günde iade "
		+ "eder)", _last() == [o.ALREADY_OWNED, false] and _stocks() == [4, 4, 4, 4] and not _f.ack_calls.has("tok-C")
		and _bytes(PATH) == after_first)
	_drop()
	_flags(false)


# --- I) PENDING -------------------------------------------------------------------------------------------------------

func _pending() -> void:
	print("-- I: PENDING → hak yok → PURCHASED → tek hak")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var o: Dictionary = BillingService.Outcome
	var before: PackedByteArray = _bytes(PATH)
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PENDING, "tok-P")
	_c("I PENDING: PAYMENT_PENDING, hak YOK, onay YOK, disk aynı, kart PAYMENT_PENDING (CTA satın alma açmaz)",
		_last() == [o.PAYMENT_PENDING, false] and _stocks() == [1, 1, 1, 1] and _f.ack_calls.is_empty()
		and _bytes(PATH) == before and _s.card_state() == BillingService.CardState.PAYMENT_PENDING
		and _s.is_payment_pending() and not _s.buy_starter_pack())
	var outcomes: int = _outcomes.size()
	_f.replay_update("tok-P")
	_f.emit_query()
	_c("I bekleyen ödeme tekrarı / sorgusu: yeni sonuç yok, hak yok", _outcomes.size() == outcomes and _stocks() == [1, 1, 1, 1]
		and _s.card_state() == BillingService.CardState.PAYMENT_PENDING)
	_f.settle_pending("tok-P")
	_s.on_app_resumed()
	_c("I ödeme uygulama dışında tamamlandı → öne dönüş sorgusu: GRANTED (restored), her güç +3 TEK kez, onay 1",
		_last() == [o.GRANTED, true] and _stocks() == [4, 4, 4, 4] and SaveManager.dough() == BASE_DOUGH + 500
		and _f.ack_calls == ["tok-P"] and not _s.is_payment_pending()
		and _s.card_state() == BillingService.CardState.HIDDEN)
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-P")
	_c("I aynı jetonun geç gelen PURCHASED callback'i: ikinci hak YOK", _stocks() == [4, 4, 4, 4] and _count(o.GRANTED) == 1)
	# Uygulama açıkken PENDING → PURCHASED callback'i.
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PENDING, "tok-P2")
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-P2")
	_c("I uygulama açıkken PENDING → PURCHASED callback'i: GRANTED tek kez + onay", _last() == [o.GRANTED, false]
		and _stocks() == [4, 4, 4, 4] and _f.ack_calls == ["tok-P2"] and not _s.is_payment_pending())
	_drop()
	_flags(false)


# --- J) Geri yükleme --------------------------------------------------------------------------------------------------

func _restore() -> void:
	print("-- J: geri yükleme (yeniden kurulum / başka cihaz / kaçan callback)")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	var o: Dictionary = BillingService.Outcome
	_clean()
	SaveManager.load_game()
	var fresh_dough: int = SaveManager.dough()
	_boot()
	_f.owned = [BillingBackend.purchase(StarterPack.PRODUCT_ID, "tok-R", BillingBackend.PurchaseState.PURCHASED, true)]
	_s.reconcile()
	_c("J yeniden kurulum (boş kayıt) + Play'de ONAYLI satın alma, politika GRANT_ONCE_PER_SAVE: GRANTED (restored) bir kez, "
		+ "onay isteği YOK (zaten onaylı)", _last() == [o.GRANTED, true] and _stocks() == [4, 4, 4, 4]
		and SaveManager.dough() == fresh_dough + 500 and _f.ack_calls.is_empty() and SaveManager.starter_pack_owned())
	_s.reconcile()
	_s.on_app_resumed()
	_c("J sonraki sorgular: aynı kayda ikinci kez YOK", _stocks() == [4, 4, 4, 4] and _count(o.GRANTED) == 1)
	StarterPack.restore_policy = StarterPack.RestorePolicy.MARK_OWNED_ONLY
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var before: PackedByteArray = _bytes(PATH)
	_f.owned = [BillingBackend.purchase(StarterPack.PRODUCT_ID, "tok-R", BillingBackend.PurchaseState.PURCHASED, true)]
	_s.reconcile()
	_c("J politika MARK_OWNED_ONLY: onaylı satın alma içerik VERMEZ (disk aynı), teklif gizlenir (Play sahipliği)",
		_stocks() == [1, 1, 1, 1] and _bytes(PATH) == before and _s.is_owned_on_play()
		and _s.card_state() == BillingService.CardState.HIDDEN and _f.ack_calls.is_empty())
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_f.owned = [BillingBackend.purchase(StarterPack.PRODUCT_ID, "tok-U", BillingBackend.PurchaseState.PURCHASED, false)]
	_s.reconcile()
	_c("J ONAYSIZ satın alma (ödendi, hiçbir kayda verilmedi — kaçan callback) politikadan bağımsız VERİLİR + onay",
		_last() == [o.GRANTED, true] and _stocks() == [4, 4, 4, 4] and _f.ack_calls == ["tok-U"])
	StarterPack.restore_policy = StarterPack.RESTORE_POLICY_DEFAULT
	_drop()
	_flags(false)


# --- K) Onay hatası + yeniden deneme ----------------------------------------------------------------------------------

func _ack_retry() -> void:
	print("-- K: onay hatası + yeniden deneme")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-K")
	_f.ack_results = [BillingBackend.Response.ERROR]
	_f.finish_acks()
	_c("K onay hatası: Play'de onaysız kalır, hak tek kez verilmiş", not _acked_on_play("tok-K")
		and _stocks() == [4, 4, 4, 4])
	_s.on_app_resumed()
	_c("K öne dönüş: DUPLICATE (hak yok) + onay YENİDEN istendi", _f.ack_calls == ["tok-K"] and _stocks() == [4, 4, 4, 4])
	_f.finish_acks()
	_s.on_app_resumed()
	_c("K ikinci onay başarılı; sonraki öne dönüşte onay isteği yok", _acked_on_play("tok-K")
		and _f.ack_calls.is_empty())
	# Onay sonucu gelmeden uygulama öldü.
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-K2")
	_f.ack_calls.clear()
	_reboot_with_load()
	_c("K onaydan önce yeniden başlatma: yeni oturum sorgusu hak VERMEZ (defter diskte), onayı yeniden ister (tek)",
		_stocks() == [4, 4, 4, 4] and _f.ack_calls == ["tok-K2"] and _count(BillingService.Outcome.GRANTED) == 1)
	_drop()
	_flags(false)


# --- L) Kayıt hatası --------------------------------------------------------------------------------------------------

func _save_failed() -> void:
	print("-- L1: SAVE_FAILED sırasında hak")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var o: Dictionary = BillingService.Outcome
	var before: PackedByteArray = _bytes(PATH)
	_s.buy_starter_pack()
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-F")
	_c("L1 SAVE_FAILED: işlem GERİ alındı (güç / Hamur / defter / teklif durumu), disk aynı, ONAY YOK, kutlama yok",
		_last() == [o.SAVE_FAILED, false] and _stocks() == [1, 1, 1, 1] and SaveManager.dough() == BASE_DOUGH
		and SaveManager.iap_ledger()["granted"] == [] and String(SaveManager.starter_offer_block()["status"]) == "active"
		and _bytes(PATH) == before and _f.ack_calls.is_empty() and _granted_signals == 0)
	_s.on_app_resumed()
	_c("L1 yeniden deneme (öne dönüş sorgusu): GRANTED TEK kez + onay", _last() == [o.GRANTED, true]
		and _stocks() == [4, 4, 4, 4] and SaveManager.dough() == BASE_DOUGH + 500 and _f.ack_calls == ["tok-F"])
	_s.on_app_resumed()
	_c("L1 sonraki sorgu: ikinci hak yok", _stocks() == [4, 4, 4, 4] and _count(o.GRANTED) == 1)
	_drop()
	_flags(false)


func _save_pending() -> void:
	print("-- L2: SAVE_PENDING (kayıt kurtarma kopyasında)")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	var o: Dictionary = BillingService.Outcome
	_s.buy_starter_pack()
	SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-S")
	_c("L2 SAVE_PENDING: bellek hakkı TAŞIR (geri alınmaz), kanonik yok + .tmp var, ONAY YOK (kalıcı değil)",
		_last() == [o.SAVE_PENDING, false] and _stocks() == [4, 4, 4, 4] and not FileAccess.file_exists(PATH)
		and FileAccess.file_exists(TMP) and _f.ack_calls.is_empty()
		and not SaveManager.starter_grant_is_durable(StarterPack.hash_token("tok-S")))
	_s.reconcile()
	_c("L2 uzlaştırma (hâlâ yalnız .tmp): DUPLICATE, onay hâlâ YOK", _f.ack_calls.is_empty() and _stocks() == [4, 4, 4, 4])
	_reboot_with_load()
	_c("L2 yeniden başlatma: .tmp kanonik ada kurtarıldı, hak TEK kez, şimdi kalıcı → onay 1",
		FileAccess.file_exists(PATH) and _stocks() == [4, 4, 4, 4] and SaveManager.dough() == BASE_DOUGH + 500
		and SaveManager.starter_grant_is_durable(StarterPack.hash_token("tok-S")) and _f.ack_calls == ["tok-S"])
	# Aynı oturumda: sonraki doğal kayıt kurtarma kopyasını kanonik ada taşır → onay.
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PURCHASED, "tok-S2")
	SaveManager.save_game()
	_s.reconcile()
	_c("L2 aynı oturumda doğal kayıttan sonra uzlaştırma: kalıcı → onay 1, hak tek kez",
		_f.ack_calls == ["tok-S2"] and _stocks() == [4, 4, 4, 4])
	_drop()
	_flags(false)


# --- M) Akış ortasında yeniden başlatma -------------------------------------------------------------------------------

func _restart_mid_flow() -> void:
	print("-- M: akış ortasında yeniden başlatma / süre bitmiş")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	var o: Dictionary = BillingService.Outcome
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	# Ödeme Play'de tamamlandı ama uygulama callback'ten ÖNCE öldü (callback hiç gelmez).
	_f.owned = [BillingBackend.purchase(StarterPack.PRODUCT_ID, "tok-M", BillingBackend.PurchaseState.PURCHASED, false)]
	_reboot_with_load()
	_c("M callback kayboldu → yeniden açılış sorgusu: GRANTED (restored) tek kez + onay", _last() == [o.GRANTED, true]
		and _stocks() == [4, 4, 4, 4] and _f.ack_calls == ["tok-M"])
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_s.buy_starter_pack()
	_f.complete_purchase(StarterPack.PRODUCT_ID, BillingBackend.PurchaseState.PENDING, "tok-M2")
	_reboot_with_load()
	_c("M bekleyen ödemeyle yeniden açılış: kart PAYMENT_PENDING, hak YOK", _stocks() == [1, 1, 1, 1]
		and _s.card_state() == BillingService.CardState.PAYMENT_PENDING)
	# Süre bitti, sonra ödeme tamamlandı: parası ödenen VERİLİR.
	StarterPack.clock_override_unix = T0 + W + 3600
	_f.settle_pending("tok-M2")
	_c("M süre bittikten sonra (EXPIRED) teklif yok ama bekleyen ödeme kartı duruyor", SaveManager.starter_offer_state(
		StarterPack.now_unix()) == StarterPack.State.EXPIRED)
	_s.on_app_resumed()
	_c("M süre bittikten sonra tamamlanan ödeme yine VERİLİR (tek) + onay; kart HIDDEN", _last() == [o.GRANTED, true]
		and _stocks() == [4, 4, 4, 4] and _f.ack_calls == ["tok-M2"] and _s.card_state() == BillingService.CardState.HIDDEN)
	_reset({"starter_offer": _block("active", T0, T0)})
	_boot()
	_c("M süre bitmiş pencere: fiyat yüklü olsa da kart HIDDEN, CTA açmaz",
		_s.card_state() == BillingService.CardState.HIDDEN and not _s.buy_starter_pack())
	_drop()
	_flags(false)


# --- N) Kart ----------------------------------------------------------------------------------------------------------

func _card_ui() -> void:
	print("-- N: StarterPackCard")
	var root := Control.new()
	root.size = Vector2(640, 900)
	add_child(root)
	var card := StarterPackCard.new()
	root.add_child(card)
	card.position = Vector2(40, 80)
	card.size = Vector2(560, card.get_combined_minimum_size().y)
	await get_tree().process_frame
	var presses: Array = [0]
	var expiries: Array = [0]
	card.buy_pressed.connect(func() -> void: presses[0] += 1)
	card.expired.connect(func() -> void: expiries[0] += 1)
	_c("N fiyat yokken CTA GİZLİ (sahte satın alma düğmesi yok), basılamaz", not card.price_button().visible
		and not card.can_buy())
	card.price_button().pressed.emit()
	_c("N fiyatsız CTA sinyali buy_pressed üretmez", presses[0] == 0)
	card.set_price_text(TEST_PRICE)
	_c("N Play fiyatı → CTA görünür, başlık AYNEN fiyat metni", card.price_button().visible and card.can_buy()
		and card.price_button().title() == TEST_PRICE)
	_c("N içerik: 5 karo (4 güç × '3' + Hamur '500'), başlık BAŞLANGIÇ PAKETİ, değer / indirim etiketi YOK",
		card.reward_amounts() == PackedStringArray(["3", "3", "3", "3", "500"])
		and card.offer_card().title_text() == "BAŞLANGIÇ PAKETİ" and card.offer_card().value_tag_text().is_empty())
	card.remaining_provider = func() -> int: return 2 * 86400 + 5 * 3600 + 30
	card.refresh_timer()
	var long_text: String = card.timer_text()
	card.remaining_provider = func() -> int: return 3725
	card.refresh_timer()
	_c("N süre cipi: '2G 5S' / '01:02:05'", long_text == "2G 5S" and card.timer_text() == "01:02:05")
	card.price_button().pressed.emit()
	_c("N OFFER'da CTA → buy_pressed (1)", presses[0] == 1)
	card.set_mode(StarterPackCard.Mode.BUSY)
	card.price_button().pressed.emit()
	_c("N BUSY: CTA görünür ama pasif, buy_pressed YOK", card.price_button().visible and not card.can_buy() and presses[0] == 1)
	card.set_mode(StarterPackCard.Mode.PAYMENT_PENDING)
	card.price_button().pressed.emit()
	_c("N PAYMENT_PENDING: CTA pasif 'BEKLEMEDE', süre cipi gizli, buy_pressed YOK", not card.can_buy()
		and card.price_button().title() == StarterPackCard.PENDING_TEXT and card.timer_text().is_empty() and presses[0] == 1)
	card.set_mode(StarterPackCard.Mode.OFFER)
	card.remaining_provider = func() -> int: return 0
	card.refresh_timer()
	card.refresh_timer()
	_c("N süre 0 → expired TEK kez, '00:00:00'", expiries[0] == 1 and card.timer_text() == "00:00:00")
	card.set_price_text("")
	await get_tree().process_frame
	await get_tree().process_frame
	var bare: Vector2 = card.get_combined_minimum_size()
	card.set_price_text(TEST_PRICE)
	await get_tree().process_frame
	await get_tree().process_frame
	var min_size: Vector2 = card.get_combined_minimum_size()
	print("    kart en küçük boyu: CTA'lı %s · CTA'sız %s" % [str(min_size), str(bare)])
	_c("N kart boyu: genişlik ≥ OfferCard.WIDTH_MIN; CTA görününce en küçük boy CTA kadar büyür (Ana Sayfa OfferSlot en "
		+ "küçük boyu okur)", min_size.x >= OfferCard.WIDTH_MIN and min_size.y > bare.y + 40.0 and bare.y > 100.0)
	root.queue_free()
	await get_tree().process_frame


# --- O) Kaynak sözleşmesi ---------------------------------------------------------------------------------------------

func _sources() -> void:
	print("-- O: kaynak sözleşmesi")
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var home_src: String = FileAccess.get_file_as_string("res://scripts/ui/home_screen.gd")
	var shop_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_screen.gd")
	# Entegrasyon (dalga 4): bağlama YALNIZ Main'de — servis bayrak açıkken fabrikadan, Ana Sayfa kartı yerelleştirilmiş
	# StarterPackCard (OfferSlot'a çocuk); Main hak VERMEZ (yalnız servis). Ana Sayfa / Mağaza ekranı paketi bilmez.
	_c("O bağlama yalnız Main'de (bayrak + fabrika + yerelleştirilmiş kart, hak vermez); Ana Sayfa / Mağaza ekranı "
		+ "StarterPack'i bilmez", main_src.contains("BillingService.service_enabled()")
		and main_src.contains("BillingService.create(") and main_src.contains("StarterPackCard.new()")
		and main_src.contains("set_localized(true)") and not main_src.contains("grant_iap_checked")
		and not main_src.contains("grant_starter_pack_checked")
		and not home_src.contains("StarterPack") and not shop_src.contains("StarterPack"))
	var card_code: String = _code_only(FileAccess.get_file_as_string("res://scripts/ui/starter_pack_card.gd"))
	var model_code: String = _code_only(FileAccess.get_file_as_string("res://scripts/game/starter_pack.gd"))
	var money: Array[String] = ["₺", "TRY", "USD", "EUR", "€", "$", "indirim", "İNDİRİM"]
	var hits: Array[String] = []
	for word in money:
		if card_code.contains(word) or model_code.contains(word):
			hits.append(word)
	_c("O kart / model KODUNDA fiyat / para birimi / indirim yok (%s); kartta '%%' yok" % str(hits), hits.is_empty()
		and not card_code.contains("%"))
	var service: String = _code_only(FileAccess.get_file_as_string("res://scripts/game/billing/billing_service.gd"))
	var play: String = _code_only(FileAccess.get_file_as_string("res://scripts/game/billing/play_billing_backend.gd"))
	var verifier: String = _code_only(FileAccess.get_file_as_string("res://scripts/game/billing/purchase_verifier.gd"))
	_c("O jeton loglanmaz: servis / Play arka ucu / doğrulayıcı / model kodunda print yok; Play arka ucu sipariş kimliğini "
		+ "almaz, imza + original_json'u YALNIZ doğrulama için taşır (RC P1-3); doğrulayıcı kayda / dosyaya yazmaz",
		not service.contains("print(") and not play.contains("print(") and not verifier.contains("print(")
		and not model_code.contains("print(") and not play.contains("\"order_id\"") and play.contains("\"signature\"")
		and play.contains("\"original_json\"") and not verifier.contains("SaveManager") and not verifier.contains("FileAccess")
		and not verifier.contains("set_setting"))
	_c("O servis / Play arka ucu sahte arka ucu bilmez; hak yalnız SaveManager.grant_iap_checked'ten (IAP dalgası 4: 8 ürün)",
		not service.contains("FakeBillingBackend") and not play.contains("FakeBillingBackend")
		and service.count("grant_iap_checked(") == 1 and not service.contains("save_game"))
	var sm: String = FileAccess.get_file_as_string("res://scripts/autoload/save_manager.gd")
	var grant_fn: String = sm.get_slice("func grant_iap_checked(", 1).get_slice("\nfunc ", 0)
	_c("O hak işlemi TEK kontrollü yazma (_settle_purchase), save_game yok", grant_fn.count("_settle_purchase(") == 1
		and not grant_fn.contains("save_game"))
	_c("O Başlangıç Paketi TÜKETİLMEZ (non-consumable): bu dosyanın hiçbir akışında consume çağrısı yok; servis yalnız "
		+ "IapCatalog.is_consumable ürünleri tüketir", _consume_total == 0 and service.contains("IapCatalog.is_consumable(product)"))


# --- Yardımcılar ------------------------------------------------------------------------------------------------------

func _flags(on: bool) -> void:
	StarterPack.billing_enabled = on
	StarterPack.offer_enabled = on


func _on_granted(_result: int) -> void:
	_granted_signals += 1


func _on_outcome(outcome: int, restored: bool) -> void:
	_outcomes.append([outcome, restored])


func _acked_on_play(token: String) -> bool:
	for p: Dictionary in _f.owned:
		if String(p["token"]) == token:
			return bool(p["acknowledged"])
	return false


func _last() -> Array:
	return _outcomes.back() if not _outcomes.is_empty() else []


func _count(outcome: int) -> int:
	var n: int = 0
	for item: Array in _outcomes:
		if int(item[0]) == outcome:
			n += 1
	return n


## Hazır servis: bağlı, Play fiyatı yüklü; `auto_query` false ise bağlanınca sorgu yanıtı gelmez (test elle çağırır).
func _boot(auto_query: bool = true) -> void:
	_drop()
	_outcomes.clear()
	_granted_signals = 0
	_f = FakeBillingBackend.new()
	_f.auto_connect = true
	_f.auto_details = true
	_f.auto_query = auto_query
	_f.details = [BillingBackend.product_detail(StarterPack.PRODUCT_ID, TEST_PRICE, "TEST")]
	_start_service()


## Aynı Play durumuyla (sahte arka uç) YENİ servis — süreç yeniden başlaması (kayıt bellekte aynen).
func _reboot() -> void:
	_drop()
	_f.ack_calls.clear()
	_start_service()


## Süreç ölümü + yeniden açılış: kayıt diskten yeniden yüklenir, sonra yeni servis.
func _reboot_with_load() -> void:
	_drop()
	SaveManager.load_game()
	_f.ack_calls.clear()
	_start_service()


func _start_service() -> void:
	_s = BillingService.create(_f)
	_s.auto_reconnect = false
	_s.purchase_outcome.connect(_on_outcome)
	add_child(_s)


func _drop() -> void:
	if _f != null:
		_consume_total += _f.consume_calls.size()
	if _s != null and is_instance_valid(_s):
		if _s.get_parent() == self:
			remove_child(_s)
		_s.free()
	_s = null


func _stocks() -> Array:
	return [SaveManager.powerup_count(PowerUp.Type.BOMB), SaveManager.powerup_count(PowerUp.Type.UPGRADE),
		SaveManager.powerup_count(PowerUp.Type.SHAKE), SaveManager.powerup_count(PowerUp.Type.CLEAR_SMALL)]


func _block(status: String, start: int, seen: int, version: int = 1) -> Dictionary:
	return {"version": version, "status": status, "start_unix": start, "seen_max_unix": seen}


func _fixture(extra: Dictionary) -> Dictionary:
	var out: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2}, "endless_high_score": 0,
		"dough": BASE_DOUGH, "total_merges": 40, "merges_since_bonus_chest": 0,
		"unlocked_skins": ["common_01", "common_02"], "profile_showcase": [],
		"powerups": {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1},
		"powerup_starter_granted": true, "onboarding_completed": true, "onboarding_completed_day": "2026-10-01",
		"daily_streak": 3, "last_login_date": Time.get_date_string_from_system(), "age_ad_band": "ADULT",
		"next_age_transition_date": "", "player_meta_version": 1, "player_xp": 0, "total_rounds_played": 0,
		"highest_tier_created": 0}
	for key in extra:
		out[key] = extra[key]
	return out


func _reset(extra: Dictionary) -> void:
	SaveFile.fault = SaveFile.Fault.NONE
	_clean()
	_put(PATH, JSON.stringify(_fixture(extra), "\t").to_utf8_buffer())
	SaveManager.load_game()


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _disk() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


## Diskteki blok, sayılar tam sayıya çevrilmiş (JSON float).
func _disk_block() -> Dictionary:
	var raw: Variant = _disk().get("starter_offer")
	if not raw is Dictionary:
		return {}
	var b: Dictionary = raw
	return {"version": int(b.get("version", 0)), "status": String(b.get("status", "")),
		"start_unix": int(b.get("start_unix", 0)), "seen_max_unix": int(b.get("seen_max_unix", 0))}


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _clean() -> void:
	for path in [PATH, TMP, BAK]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Yorum satırları atılmış kaynak.
func _code_only(text: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	for line in text.split("\n"):
		var stripped: String = line.strip_edges()
		if stripped.begins_with("#"):
			continue
		var hash: int = line.find(" # ")
		out.append(line.substr(0, hash) if hash >= 0 else line)
	return "\n".join(out)
