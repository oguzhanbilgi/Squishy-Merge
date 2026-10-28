extends Node
## TASK/062 Phase 1B — resmi Google Play Billing eklentisi 3.3.0 (addons/GodotGooglePlayBilling) + PlayBillingBackend
## eşlemesi. Headless, masaüstü: eklentinin Android singleton'ı YOK — eşleme, gerçek `BillingClient.gd` ile AYNI yüzeyli
## sahte istemciyle (tools/fake_billing_client.gd) sınanır. GERÇEK Play / para YOK — "BILLING PASS" kanıtı DEĞİLDİR.
## Kayıt yolu `user://qa_billing_plugin/`'e yönlendirilir; sonda yol / bayraklar / saat geri alınır, sahibin kayıt ailesi
## bayt bayt karşılaştırılır.
##
##   godot --headless --audio-driver Dummy --path . res://tools/billing_plugin_test.tscn
##
##   A  eklenti dosyaları: sabitlenmiş SHA-256'lar (release kapısı), sürüm, PBL bağımlılığı, MIT lisansı, docs/licenses
##      kopyası, project.godot'ta ETKİN DEĞİL; kapı: değiştirilmiş / eksik dosya → CODE engeli, klasör yok → engel yok
##   B  sarmalayıcı eklenti etkin değilken yüklenir ve singleton'sız ATIL; masaüstünde arka uç / servis kurulmaz
##   C  yüzey eşliği: gerçek BillingClient.gd ↔ sahte istemci ↔ PlayBillingBackend'in kullandığı adlar / enum değerleri
##   D  eşleme: bağlantı, ürün ayrıntısı (fiyat seçimi), satın alma sonuç kodları (CANCELLED / FAILED / ITEM_ALREADY_OWNED /
##      launch hatası), PENDING → PURCHASED, onay + hata + yeniden deneme, sorgu, geri yükleme, kopma; asla consume
##   E  export gerçekleri (yalnız kaynak / ayar okuması — export YAPILMAZ)
## RC P1-3 / P1-4: eklenti biçimli satın almalar (Utils.kt anahtarları) süreç içinde üretilen TEST RSA anahtarıyla
## imzalanır (original_json + signature); açık yarısı proje ayarına YALNIZ bellekte konur, sonda geri alınır.

const FakeClient: GDScript = preload("res://tools/fake_billing_client.gd")
const PLUGIN_DIR: String = "res://addons/GodotGooglePlayBilling"
const CLIENT_PATH: String = PLUGIN_DIR + "/BillingClient.gd"
const DIR: String = "user://qa_billing_plugin"
const PATH: String = DIR + "/save.json"
const TAMPER_DIR: String = DIR + "/tampered"
const T0: int = 1792000000
const PRICE: String = "TEST 9,99"

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _s: BillingService = null
var _fc: Node = null
var _outcomes: Array = []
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
	_c("ön koşul: sahibin kayıt yolu, bayraklar KAPALI", SaveManager.save_path == SaveManager.SAVE_PATH
		and not StarterPack.billing_enabled and not StarterPack.offer_enabled)
	_key_before = ProjectSettings.get_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) \
		if ProjectSettings.has_setting(PurchaseVerifier.SETTING_PUBLIC_KEY) else null
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, FakeBillingBackend.test_public_key_base64())
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 200 s'de bitmedi")
			_teardown()
			get_tree().quit(2))

	_plugin_files()
	_wrapper_inert()
	_surface()
	await _mapping()
	_export_facts()

	_teardown()
	_c("son: kayıt yolu / bayraklar / saat geri alındı, test klasörü silindi, sahibin kayıt ailesi bayt bayt aynı",
		SaveManager.save_path == SaveManager.SAVE_PATH and not StarterPack.billing_enabled and not StarterPack.offer_enabled
		and StarterPack.clock_override_unix == -1 and not DirAccess.dir_exists_absolute(DIR)
		and PurchaseVerifier.configured_key() == String(_key_before if _key_before != null else "") and _owner_snapshot() == _owner_family)
	_finished = true
	print("SONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if not _finished:
		print("  [FAIL] test SONUC'tan önce ağaçtan çıktı")
		_teardown()


func _teardown() -> void:
	_drop()
	IapCatalog.store_enabled = IapCatalog.STORE_ENABLED_DEFAULT
	StarterPack.billing_enabled = StarterPack.BILLING_ENABLED_DEFAULT
	StarterPack.offer_enabled = StarterPack.OFFER_ENABLED_DEFAULT
	StarterPack.clock_override_unix = -1
	ProjectSettings.set_setting(PurchaseVerifier.SETTING_PUBLIC_KEY, _key_before)
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	_rm_tree(TAMPER_DIR)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


# --- A) Eklenti dosyaları ---------------------------------------------------------------------------------------------

func _plugin_files() -> void:
	print("-- A: eklenti dosyaları + release kapısı")
	var mismatched: Array[String] = []
	for rel: String in ReleaseReadiness.BILLING_PLUGIN_FILES:
		var path: String = PLUGIN_DIR.path_join(rel)
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != String(ReleaseReadiness.BILLING_PLUGIN_FILES[rel]):
			mismatched.append(rel)
	_c("A altı dosya mevcut ve SHA-256'ları sabitlenmiş upstream 3.3.0 ile birebir (%s)" % str(mismatched),
		ReleaseReadiness.BILLING_PLUGIN_FILES.size() == 6 and mismatched.is_empty()
		and ReleaseReadiness.billing_plugin_problems(PLUGIN_DIR).is_empty())
	var cfg: String = FileAccess.get_file_as_string(PLUGIN_DIR + "/plugin.cfg")
	var exporter: String = FileAccess.get_file_as_string(PLUGIN_DIR + "/export_plugin.gd")
	_c("A plugin.cfg sürüm 3.3.0; export eklentisi PBL billing-ktx 9.1.0 ekler (debug + release AAR yolları)",
		cfg.contains("version=\"3.3.0\"") and cfg.contains("script=\"export_plugin.gd\"")
		and exporter.count(ReleaseReadiness.BILLING_LIBRARY_DEPENDENCY) == 2
		and exporter.contains("/bin/release/") and exporter.contains("/bin/debug/"))
	var license: String = FileAccess.get_file_as_string(PLUGIN_DIR + "/LICENSE")
	_c("A lisans MIT (Godot Engine contributors) ve docs/licenses kopyası bayt bayt aynı",
		license.begins_with("MIT License") and license.contains("Godot Engine contributors")
		and FileAccess.get_file_as_bytes("res://docs/licenses/billing/godot-google-play-billing_LICENSE.txt")
			== FileAccess.get_file_as_bytes(PLUGIN_DIR + "/LICENSE"))
	var enabled: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	# Owner kararı 2026-10-28: Play ürünleri ancak BILLING izinli bir build yüklenince oluşturulabiliyor -> eklenti
	# export'ta etkin; ücretli mağaza bayrakları KAPALI kalır (servis kurulmaz, satın alma sunulmaz).
	_c("A eklenti project.godot'ta ETKİN (owner, 2026-10-28 — BILLING izni için), AdMob eklentisi etkin",
		enabled.has(PLUGIN_DIR + "/plugin.cfg") and enabled.has("res://addons/AdmobPlugin/plugin.cfg"))
	# Kapı: değiştirilmiş kopya → CODE; eksik dosya → CODE; klasör yok → engel yok.
	DirAccess.make_dir_recursive_absolute(TAMPER_DIR + "/bin/release")
	DirAccess.make_dir_recursive_absolute(TAMPER_DIR + "/bin/debug")
	for rel: String in ReleaseReadiness.BILLING_PLUGIN_FILES:
		_put(TAMPER_DIR.path_join(rel), FileAccess.get_file_as_bytes(PLUGIN_DIR.path_join(rel)))
	var clean_copy: bool = ReleaseReadiness.billing_plugin_problems(TAMPER_DIR).is_empty()
	_put(TAMPER_DIR + "/BillingClient.gd", (FileAccess.get_file_as_string(PLUGIN_DIR + "/BillingClient.gd") + "\n#x").to_utf8_buffer())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TAMPER_DIR + "/bin/release/GodotGooglePlayBilling-release.aar"))
	var problems: Array = ReleaseReadiness.billing_plugin_problems(TAMPER_DIR)
	_c("A kapı: birebir kopya sorunsuz; değiştirilmiş BillingClient.gd + eksik release AAR → 2 sorun; klasör yok → []",
		clean_copy and problems.size() == 2 and str(problems).contains("BillingClient.gd")
		and str(problems).contains("release.aar") and ReleaseReadiness.billing_plugin_problems(DIR + "/yok").is_empty())
	var verdict: Dictionary = ReleaseReadiness.evaluate({"build": "release", "billing_plugin_problems": problems})
	var codes: int = 0
	for b: Dictionary in verdict["blockers"]:
		if String(b.get("category", "")) == ReleaseReadiness.CATEGORY_CODE and String(b.get("text", b.get("message", ""))).contains("GodotGooglePlayBilling"):
			codes += 1
	_c("A evaluate: eklenti sorunları CODE engeli olur (2) → BLOCKED", verdict["status"] == ReleaseReadiness.STATUS_BLOCKED
		and codes == 2)
	_rm_tree(TAMPER_DIR)


# --- B) Sarmalayıcı etkin değilken atıl --------------------------------------------------------------------------------

func _wrapper_inert() -> void:
	print("-- B: sarmalayıcı yüklenir, singleton'sız ATIL")
	var script: Script = load(CLIENT_PATH) as Script
	var global_path: String = ""
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == "BillingClient":
			global_path = String(entry.get("path", ""))
	_c("B BillingClient.gd ayrışır / yüklenir; global sınıf BillingClient bu yolda; PlayBillingBackend aynı yolu bulur",
		script != null and script.can_instantiate() and global_path == CLIENT_PATH
		and PlayBillingBackend.client_script_path() == CLIENT_PATH)
	var client: Node = script.new() as Node if script != null else null
	_c("B örnek: Node, singleton yok → is_ready false, bağlantı DISCONNECTED (0), purchase {} ; çağrılar no-op",
		client != null and not client.call("is_ready") and int(client.call("get_connection_state")) == 0
		and (client.call("purchase", StarterPack.PRODUCT_ID) as Dictionary).is_empty())
	if client != null:
		client.call("start_connection")
		client.call("query_purchases", 0)
		client.call("acknowledge_purchase", "x")
		client.free()
	_c("B masaüstü: singleton YOK → PlayBillingBackend.is_available false, create() null; bayraklar açık olsa da "
		+ "BillingService.create() null", not Engine.has_singleton(PlayBillingBackend.SINGLETON_NAME)
		and not PlayBillingBackend.is_available() and PlayBillingBackend.create() == null and _service_null_with_flags())


func _service_null_with_flags() -> bool:
	_flags(true)
	var svc: BillingService = BillingService.create()
	_flags(false)
	return svc == null


# --- C) Yüzey eşliği ----------------------------------------------------------------------------------------------------

func _surface() -> void:
	print("-- C: yüzey eşliği (gerçek BillingClient ↔ sahte ↔ arka uç)")
	var real: Script = load(CLIENT_PATH) as Script
	var fake: Script = FakeClient
	var used_signals: Array[String] = ["connected", "disconnected", "connect_error", "query_product_details_response",
		"query_purchases_response", "on_purchase_updated", "acknowledge_purchase_response"]
	var used_methods: Array[String] = ["start_connection", "end_connection", "is_ready", "query_product_details",
		"query_purchases", "purchase", "acknowledge_purchase"]
	var missing: Array[String] = []
	for name in used_signals:
		if not _has_signal(real, name):
			missing.append("real:" + name)
		if not _has_signal(fake, name):
			missing.append("fake:" + name)
	for name in used_methods:
		if not _has_method(real, name):
			missing.append("real:" + name + "()")
		if not _has_method(fake, name):
			missing.append("fake:" + name + "()")
	var backend_src: String = FileAccess.get_file_as_string("res://scripts/game/billing/play_billing_backend.gd")
	for name in used_signals:
		if not backend_src.contains("_wire(\"%s\"" % name):
			missing.append("backend wire:" + name)
	_c("C arka ucun kullandığı 7 sinyal + 7 yöntem gerçek sarmalayıcıda VE sahtede var; arka uç 7 sinyali bağlar (%s)"
		% str(missing), missing.is_empty())
	var real_types: Dictionary = real.get_script_constant_map()
	var fake_types: Dictionary = fake.get_script_constant_map()
	_c("C enum değerleri: ProductType.INAPP 0 · PurchaseState PURCHASED 1 / PENDING 2 = BillingBackend.PurchaseState; "
		+ "BillingResponseCode = BillingBackend.Response", int((real_types["ProductType"] as Dictionary)["INAPP"]) == 0
		and (real_types["ProductType"] as Dictionary) == (fake_types["ProductType"] as Dictionary)
		and int((real_types["PurchaseState"] as Dictionary)["PURCHASED"]) == BillingBackend.PurchaseState.PURCHASED
		and int((real_types["PurchaseState"] as Dictionary)["PENDING"]) == BillingBackend.PurchaseState.PENDING
		and _same_codes(real_types["BillingResponseCode"] as Dictionary))


func _same_codes(real_codes: Dictionary) -> bool:
	for key: String in real_codes:
		if not BillingBackend.Response.has(key) or int(BillingBackend.Response[key]) != int(real_codes[key]):
			return false
	return real_codes.size() == BillingBackend.Response.size()


# --- D) Eşleme --------------------------------------------------------------------------------------------------------

func _mapping() -> void:
	print("-- D: eşleme (sahte BillingClient yüzeyi → PlayBillingBackend → BillingService)")
	_flags(true)
	StarterPack.clock_override_unix = T0 + 60
	_reset({"starter_offer": {"version": 1, "status": "active", "start_unix": T0, "seen_max_unix": T0}})
	_boot()
	var o: Dictionary = BillingService.Outcome
	_c("D kurulum: istemci servis altına 'BillingClient' olarak eklendi, start_connection çağrıldı, CONNECTING",
		_fc.get_parent() == _s and _fc.name == "BillingClient" and _fc.call("count", "start_connection") == 1
		and _s.state() == BillingService.State.CONNECTING)
	_fc.set("ready_flag", true)
	_fc.emit_signal("connected")
	var details_call: Array = _fc.call("last", "query_product_details")
	var query_call: Array = _fc.call("last", "query_purchases")
	_c("D connected → READY; query_product_details(8 katalog ürünü, INAPP=0) + query_purchases(INAPP=0)",
		_s.state() == BillingService.State.READY and details_call.size() == 3
		and details_call[1] == PackedStringArray(IapCatalog.ids()) and int(details_call[2]) == 0
		and query_call.size() == 3 and int(query_call[1]) == 0)
	_fc.emit_signal("query_product_details_response", {"response_code": 0, "debug_message": "", "product_details": [
		{"product_id": StarterPack.PRODUCT_ID, "title": "TEST", "one_time_purchase_offer_details_list": [
			{"formatted_price": "TEST 4,99", "offer_id": "promo", "price_amount_micros": 4990000, "price_currency_code": "TST"},
			{"formatted_price": PRICE, "offer_id": "", "price_amount_micros": 9990000, "price_currency_code": "TST"}]}],
		"unfetched_products": []})
	_c("D ürün ayrıntısı: one_time_purchase_offer_details_list'ten TEKLİFSİZ temel fiyat seçildi, kart OFFER",
		_s.starter_price_text() == PRICE and _s.card_state() == BillingService.CardState.OFFER)
	_fc.emit_signal("query_product_details_response", {"response_code": 6, "debug_message": "x"})
	var hidden_on_error: bool = _s.card_state() == BillingService.CardState.HIDDEN
	_details()
	_c("D ayrıntı yanıtı OK değil → fiyat silinir (HIDDEN); yeniden OK → OFFER", hidden_on_error
		and _s.card_state() == BillingService.CardState.OFFER)
	_c("D CTA → purchase(ürün, '', '', false), BUSY", _s.buy_starter_pack()
		and _fc.call("last", "purchase") == ["purchase", StarterPack.PRODUCT_ID, "", "", false]
		and _s.card_state() == BillingService.CardState.BUSY)
	_fc.emit_signal("on_purchase_updated", {"response_code": 1, "debug_message": ""})
	var cancelled: bool = _last() == [o.CANCELLED, false] and _s.card_state() == BillingService.CardState.OFFER
	_s.buy_starter_pack()
	_fc.emit_signal("on_purchase_updated", {"response_code": 6, "debug_message": ""})
	var failed: bool = _last() == [o.FAILED, false]
	_s.buy_starter_pack()
	_fc.emit_signal("on_purchase_updated", {"response_code": 12, "debug_message": ""})
	var network: bool = _last() == [o.FAILED, false]
	var queries: int = _fc.call("count", "query_purchases")
	_s.buy_starter_pack()
	_fc.emit_signal("on_purchase_updated", {"response_code": 7, "debug_message": ""})
	_c("D on_purchase_updated kodları: 1 → CANCELLED · 6 → FAILED · 12 → FAILED · 7 → ALREADY_OWNED + query_purchases; "
		+ "hiçbirinde hak yok", cancelled and failed and network and _last() == [o.ALREADY_OWNED, false]
		and _fc.call("count", "query_purchases") == queries + 1 and _stocks() == [1, 1, 1, 1])
	_fc.set("purchase_result", {"response_code": 7, "debug_message": "launch"})
	_s.buy_starter_pack()
	await get_tree().process_frame
	_c("D purchase() hemen hata döndürür (launchBillingFlow 7) → sonraki karede ALREADY_OWNED, akış kapanır",
		_last() == [o.ALREADY_OWNED, false] and not _s.is_purchase_in_flight())
	_fc.set("purchase_result", {"response_code": 0, "debug_message": ""})
	_s.buy_starter_pack()
	_fc.emit_signal("on_purchase_updated", {"response_code": 0, "debug_message": "", "purchases": [
		_plugin_purchase("plug-1", 2, false)]})
	_c("D purchase_state 2 → PAYMENT_PENDING, hak / onay YOK", _last() == [o.PAYMENT_PENDING, false]
		and _stocks() == [1, 1, 1, 1] and _fc.call("count", "acknowledge_purchase") == 0
		and _s.card_state() == BillingService.CardState.PAYMENT_PENDING)
	_fc.emit_signal("on_purchase_updated", {"response_code": 0, "debug_message": "", "purchases": [
		_plugin_purchase("plug-1", 1, false)]})
	_c("D purchase_state 1 → GRANTED (12 güç + 500), acknowledge_purchase(jeton) TEK kez",
		_last() == [o.GRANTED, false] and _stocks() == [4, 4, 4, 4] and SaveManager.dough() == 1000
		and _fc.call("last", "acknowledge_purchase") == ["acknowledge_purchase", "plug-1"]
		and _fc.call("count", "acknowledge_purchase") == 1)
	_fc.emit_signal("acknowledge_purchase_response", {"response_code": 6, "debug_message": "", "token": "plug-1"})
	_s.on_app_resumed()
	_fc.emit_signal("query_purchases_response", {"response_code": 0, "debug_message": "", "purchases": [
		_plugin_purchase("plug-1", 1, false)]})
	_c("D onay yanıtı hata → öne dönüş query_purchases → onay YENİDEN (hak yine tek)",
		_fc.call("count", "acknowledge_purchase") == 2 and _stocks() == [4, 4, 4, 4])
	_fc.emit_signal("acknowledge_purchase_response", {"response_code": 0, "debug_message": "", "token": "plug-1"})
	_s.on_app_resumed()
	_fc.emit_signal("query_purchases_response", {"response_code": 0, "debug_message": "", "purchases": [
		_plugin_purchase("plug-1", 1, true)]})
	_fc.emit_signal("query_purchases_response", {"response_code": 2, "debug_message": "x"})
	_c("D onay OK + is_acknowledged true → onay isteği yok; sorgu hatası (2) etkisiz", _fc.call("count", "acknowledge_purchase") == 2
		and _stocks() == [4, 4, 4, 4] and _count(o.GRANTED) == 1)
	# Yeniden kurulum: boş kayıt + Play'de onaylı satın alma.
	_clean()
	SaveManager.load_game()
	_boot()
	_fc.set("ready_flag", true)
	_fc.emit_signal("connected")
	_fc.emit_signal("query_purchases_response", {"response_code": 0, "debug_message": "", "purchases": [
		_plugin_purchase("plug-1", 1, true)]})
	_c("D yeniden kurulum: query_purchases_response (onaylı) → GRANTED restored, onay isteği yok",
		_last() == [o.GRANTED, true] and _stocks() == [4, 4, 4, 4] and _fc.call("count", "acknowledge_purchase") == 0)
	_fc.emit_signal("disconnected")
	var dropped: bool = _s.state() == BillingService.State.DISCONNECTED
	_s.on_app_resumed()
	_fc.emit_signal("connect_error", 3, "billing unavailable")
	_c("D disconnected / connect_error(3) → DISCONNECTED; öne dönüş start_connection'ı yeniden çağırır",
		dropped and _s.state() == BillingService.State.DISCONNECTED and _fc.call("count", "start_connection") == 2)
	var raw9: Dictionary = _plugin_purchase("plug-9", 1, false)
	raw9["quantity"] = 3
	var normalized: Array = PlayBillingBackend.normalize_purchases([raw9])
	var n9: Dictionary = normalized[0] if normalized.size() == 1 else {}
	var keys: Array = n9.keys()
	keys.sort()
	_c("D normal biçim {product_ids, token, state, acknowledged, quantity, original_json, signature}: order_id / "
		+ "package_name ayrı TAŞINMAZ; imzalı veri + imza + adet (3) eklentiden AYNEN", keys == ["acknowledged",
		"original_json", "product_ids", "quantity", "signature", "state", "token"] and String(n9["token"]) == "plug-9"
		and int(n9["state"]) == 1 and int(n9["quantity"]) == 3 and String(n9["original_json"]) == String(raw9["original_json"])
		and String(n9["signature"]) == String(raw9["signature"]))
	_c("D paket hiçbir yolda TÜKETİLMEDİ (consume_purchase 0)", _fc.call("count", "consume_purchase") == 0)
	# RC P1-3 / P1-4 eklenti biçiminde: bozulmuş imzalı veri / imzasız / adet 2 → FAILED, hak / onay YOK.
	_clean()
	SaveManager.load_game()
	_boot()
	_fc.set("ready_flag", true)
	_fc.emit_signal("connected")
	var tampered: Dictionary = _plugin_purchase("plug-t", 1, false)
	tampered["original_json"] = String(tampered["original_json"]).replace("\"quantity\":1", "\"quantity\":1,\"x\":1")
	var unsigned: Dictionary = _plugin_purchase("plug-u", 1, false)
	unsigned.erase("signature")
	var multi: Dictionary = _plugin_purchase("plug-q", 1, false, StarterPack.PRODUCT_ID, 2)
	var acks: int = _fc.call("count", "acknowledge_purchase")
	_fc.emit_signal("query_purchases_response", {"response_code": 0, "debug_message": "", "purchases": [tampered, unsigned,
		multi]})
	_c("D eklenti biçimi: bozulmuş original_json / imza yok / quantity 2 → FAILED (restored), hak YOK, onay / tüketim isteği YOK",
		_last() == [o.FAILED, true] and _count(o.FAILED) == 3 and _stocks() == [1, 1, 1, 1]
		and _fc.call("count", "acknowledge_purchase") == acks and _fc.call("count", "consume_purchase") == 0)
	# IAP dalgası 4: tüketilebilir paket — acknowledge_purchase → consume_purchase(_response) eşlemesi.
	IapCatalog.store_enabled = true
	_reset({})
	_boot()
	_fc.set("ready_flag", true)
	_fc.emit_signal("connected")
	_fc.emit_signal("query_product_details_response", {"response_code": 0, "debug_message": "", "product_details": [
		{"product_id": IapCatalog.POWER_MINI, "title": "TEST", "one_time_purchase_offer_details_list": [
			{"formatted_price": PRICE, "offer_id": "", "price_amount_micros": 9990000, "price_currency_code": "TST"}]}]})
	var bought: bool = _s.purchase(IapCatalog.POWER_MINI)
	var mini: Dictionary = _plugin_purchase("plug-c", 1, false, IapCatalog.POWER_MINI)
	_fc.emit_signal("on_purchase_updated", {"response_code": 0, "debug_message": "", "purchases": [mini]})
	var acked_first: bool = _fc.call("count", "acknowledge_purchase") == 1 and _fc.call("count", "consume_purchase") == 0
	_fc.emit_signal("acknowledge_purchase_response", {"response_code": 0, "debug_message": "", "token": "plug-c"})
	var consumed_call: Array = _fc.call("last", "consume_purchase")
	_fc.emit_signal("consume_purchase_response", {"response_code": 0, "debug_message": "", "token": "plug-c"})
	_c("D tüketilebilir (power_mini_v1): GRANTED → acknowledge_purchase → yanıt OK → consume_purchase(jeton) → "
		+ "consume_purchase_response OK → defter 'consumed'", bought and _stocks() == [4, 4, 4, 4] and acked_first
		and consumed_call == ["consume_purchase", "plug-c"] and bool(StarterPack.ledger_entry(SaveManager.iap_ledger(),
			StarterPack.hash_token("plug-c")).get("consumed", false)))
	IapCatalog.store_enabled = false
	_drop()
	_flags(false)


func _details() -> void:
	_fc.emit_signal("query_product_details_response", {"response_code": 0, "debug_message": "", "product_details": [
		{"product_id": StarterPack.PRODUCT_ID, "title": "TEST", "one_time_purchase_offer_details_list": [
			{"formatted_price": PRICE, "offer_id": "", "price_amount_micros": 9990000, "price_currency_code": "TST"}]}]})


## Eklentinin Utils.kt satın alma sözlüğü biçimi (anahtarlar 3.3.0 kaynağından); değerler TEST. `original_json` Play
## biçiminde, `signature` süreç içi TEST anahtarıyla SHA1withRSA (FakeBillingBackend.signed).
func _plugin_purchase(token: String, state: int, acked: bool, product: String = StarterPack.PRODUCT_ID,
		quantity: int = 1) -> Dictionary:
	var signed: Dictionary = FakeBillingBackend.signed(BillingBackend.purchase(product, token, state, acked, quantity))
	return {"order_id": "TEST.ORDER", "purchase_token": token, "package_name": "com.obappstudio.squishymerge",
		"purchase_state": state, "purchase_time": 0, "original_json": String(signed["original_json"]),
		"is_acknowledged": acked, "is_auto_renewing": false, "is_suspended": false, "quantity": quantity,
		"signature": String(signed["signature"]), "product_ids": [product]}


# --- E) Export gerçekleri ---------------------------------------------------------------------------------------------

func _export_facts() -> void:
	print("-- E: export gerçekleri (kaynak / ayar okuması — export yapılmadı)")
	var exporter: String = FileAccess.get_file_as_string(PLUGIN_DIR + "/export_plugin.gd")
	var enabled: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	_c("E AAR + billing-ktx YALNIZ EditorExportPlugin ile eklenir; o da yalnız ETKİN EditorPlugin'in _enter_tree'sinde "
		+ "kaydolur — eklenti etkin (owner 2026-10-28) → AAR / billing-ktx (BILLING izni) Gradle derlemesine girer",
		exporter.contains("extends EditorPlugin") and exporter.contains("func _enter_tree():")
		and exporter.contains("add_export_plugin(export_plugin)") and exporter.contains("func _get_android_libraries(")
		and enabled.has(PLUGIN_DIR + "/plugin.cfg"))
	# Entegrasyon (dalga 4): Main servisi YALNIZ fabrikadan kurar (`BillingService.create` — bayrak kapalıyken null, eklenti /
	# singleton yokken null) ve Mağaza'ya sözleşme yüzeyiyle verir (`set_billing`). Sarmalayıcıyı (BillingClient /
	# PlayBillingBackend) hiçbir ekran ya da Main örneklemez; Ana Sayfa / Mağaza servisin sınıfını bilmez.
	var game_refs: Array[String] = []
	for path: String in ["res://scripts/main.gd", "res://scripts/ui/home_screen.gd", "res://scripts/ui/shop_screen.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		if src.contains("BillingClient") or src.contains("PlayBillingBackend"):
			game_refs.append(path)
		elif path != "res://scripts/main.gd" and src.contains("BillingService"):
			game_refs.append(path)
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	_c("E oyun kodunda sarmalayıcıyı örnekleyen tek yol PlayBillingBackend (yalnız singleton varken); Main servisi yalnız "
		+ "fabrikayla kurar, Ana Sayfa / Mağaza servisin sınıfını bilmez (%s)" % str(game_refs), game_refs.is_empty()
		and main_src.contains("BillingService.create(") and main_src.contains("BillingService.service_enabled()")
		and FileAccess.get_file_as_string("res://scripts/game/billing/play_billing_backend.gd").contains("Engine.has_singleton(SINGLETON_NAME)"))


# --- Yardımcılar ------------------------------------------------------------------------------------------------------

func _boot() -> void:
	_drop()
	_outcomes.clear()
	_fc = FakeClient.new()
	_s = BillingService.create(PlayBillingBackend.with_client(_fc))
	_s.auto_reconnect = false
	_s.purchase_outcome.connect(func(outcome: int, restored: bool) -> void: _outcomes.append([outcome, restored]))
	add_child(_s)


func _drop() -> void:
	if _s != null and is_instance_valid(_s):
		remove_child(_s)
		_s.free()
	_s = null
	_fc = null


func _flags(on: bool) -> void:
	StarterPack.billing_enabled = on
	StarterPack.offer_enabled = on


func _last() -> Array:
	return _outcomes.back() if not _outcomes.is_empty() else []


func _count(outcome: int) -> int:
	var n: int = 0
	for item: Array in _outcomes:
		if int(item[0]) == outcome:
			n += 1
	return n


func _stocks() -> Array:
	return [SaveManager.powerup_count(PowerUp.Type.BOMB), SaveManager.powerup_count(PowerUp.Type.UPGRADE),
		SaveManager.powerup_count(PowerUp.Type.SHAKE), SaveManager.powerup_count(PowerUp.Type.CLEAR_SMALL)]


func _has_signal(script: Script, name: String) -> bool:
	for s: Dictionary in script.get_script_signal_list():
		if String(s["name"]) == name:
			return true
	return false


func _has_method(script: Script, name: String) -> bool:
	for m: Dictionary in script.get_script_method_list():
		if String(m["name"]) == name:
			return true
	return false


func _reset(extra: Dictionary) -> void:
	_clean()
	var content: Dictionary = {"highest_level_unlocked": 5, "dough": 500, "total_merges": 40,
		"powerups": {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1}, "powerup_starter_granted": true,
		"onboarding_completed": true, "onboarding_completed_day": "2026-10-01", "age_ad_band": "ADULT",
		"next_age_transition_date": "", "player_meta_version": 1, "player_xp": 0, "total_rounds_played": 0}
	for key in extra:
		content[key] = extra[key]
	_put(PATH, JSON.stringify(content, "\t").to_utf8_buffer())
	SaveManager.load_game()


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _rm_tree(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_rm_tree(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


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
