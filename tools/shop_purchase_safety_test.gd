extends Node
## TASK/062 Phase 1A — Hamur satın alma kayıt güvenliği (SaveManager.purchase_powerup_checked / purchase_skin_checked).
## Headless. Kayıt yolu `user://qa_shop_purchase_safety/`'a YÖNLENDİRİLİR (sahibin kaydına hiç yazılmaz); sonda yol /
## bellek / hata enjeksiyonu geri alınır, test klasörü silinir.
##
##   godot --headless --audio-driver Dummy --path . res://tools/shop_purchase_safety_test.tscn
##
## Bölümler:
##   1) sonuç sözleşmesi: PURCHASED / INSUFFICIENT / INVALID / OWNED; eski bool API (purchase_*_with_dough,
##      PowerUpEconomy.purchase, Shop.purchase) = işlem geçerli mi; doğrulama reddi diske YAZMAZ.
##   2) hata matrisi — güç ve parça × her SaveFile hata türü (+ bozuk kanonik / bekleyen .tmp kurulumları): sonuç sınıfı
##      (SAVED → PURCHASED, PENDING → PENDING, FAILED → SAVE_FAILED); başlangıç Hamur / stok / sahiplik; işlem sonrası
##      bellek (FAILED: yalnız işlem alanları işlem ÖNCESİ, başarım dahil; diğer alanlar aynen); kanonik / .tmp / .bak;
##      aynı oturumda yeniden dokunuş; yeniden açılış (load_game); yeniden denemeden sonra son bakiye — çift ücret yok,
##      alınmamış ürüne başarı yok, kurtarılabilir işlem kaybolmuyor.
##   3) Mağaza arayüzü: onay → SATIN AL → sonuç sınıfına göre geri bildirim (yalnız PURCHASED kutlanır; PENDING "KAYIT
##      BEKLİYOR"; SAVE_FAILED "KAYDEDİLEMEDİ"); çift SATIN AL tek satın alma; pencere ilk basışta kapanır.
##   4) Oyun içi refill penceresi (Main): Hamur satın almasında SAVE_FAILED → pencere açık, "KAYDEDİLEMEDİ", hiçbir şey
##      verilmedi; sonra normal satın alma tam bir kez (satın alma sesi + titreşim); PENDING → güç verilir, pencere
##      kapanır, KUTLAMA YOK (titreşim / satın alma sesi yok); gerçek round'da PENDING → HUD durum plakası "KAYIT
##      BEKLİYOR" (~2 s), hedefleme / board akışı PURCHASED ile aynı (Phase 1A.1, P6).

const SHOP_SCENE: PackedScene = preload("res://scenes/ui/shop_screen.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STORE_LOCALE: GDScript = preload("res://tools/store_locale.gd")
const DIR: String = "user://qa_shop_purchase_safety"
const PATH: String = DIR + "/save.json"
const TMP: String = PATH + SaveFile.TEMP_SUFFIX
const BAK: String = PATH + SaveFile.BACKUP_SUFFIX
const BASE_DOUGH: int = 500
const POWER: PowerUp.Type = PowerUp.Type.BOMB
const SKIN_ID: StringName = &"rare_03"

var _checks: int = 0
var _fails: int = 0
var _finished: bool = false
var _saved_data: Dictionary = {}
var _owner_family: Dictionary = {}
var _main_script: GDScript = load("res://scripts/main.gd")


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı doğrular → dil açıkça tr (kaydedilmez),
	# LOC suite'leriyle aynı satır.
	Localization.apply("tr", false)
	DailyRewards.auto_popup_enabled = false
	# Store V4: Mağaza plakaları `localization/store.csv` anahtarlarından — Türkçe metin sözleşmesi için çeviriler test
	# içinde kaydedilir, dil tr (sonda en).
	_c("ön koşul: store.csv çevirileri kaydedildi (en + tr), dil tr", STORE_LOCALE.register() == 2)
	STORE_LOCALE.use("tr")
	await get_tree().process_frame
	_saved_data = SaveManager.data.duplicate(true)
	_owner_family = _owner_snapshot()
	_c("ön koşul: kayıt yolu sahibin yolu, hata enjeksiyonu yok", SaveManager.save_path == SaveManager.SAVE_PATH
		and SaveFile.fault == SaveFile.Fault.NONE)
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	get_tree().create_timer(300.0).timeout.connect(func() -> void:
		if not _finished:
			print("  [FAIL] bekçi: test 300 s'de bitmedi — kayıt yolu geri alındı")
			_teardown()
			get_tree().quit(2))

	_contract()
	_matrix()
	await _shop_ui()
	await _refill_path()

	_teardown()
	_c("son: kayıt yolu / hata enjeksiyonu geri alındı, test klasörü silindi, sahibin kayıt ailesi bayt bayt aynı",
		SaveManager.save_path == SaveManager.SAVE_PATH and SaveFile.fault == SaveFile.Fault.NONE
		and not DirAccess.dir_exists_absolute(DIR) and _owner_snapshot() == _owner_family)
	STORE_LOCALE.use("en")
	_finished = true
	print("SONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _exit_tree() -> void:
	if _finished:
		return
	print("  [FAIL] test SONUC'tan önce ağaçtan çıktı — kayıt yolu geri alındı")
	_teardown()


func _teardown() -> void:
	SaveFile.fault = SaveFile.Fault.NONE
	Haptics.set_sink(Callable(), false)
	DailyRewards.clock_override = ""
	_main_script.ads_backend_override = null
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


# --- 1) Sonuç sözleşmesi ------------------------------------------------------------------------

func _contract() -> void:
	print("-- sonuç sözleşmesi (PurchaseResult) + eski bool API")
	var r: Dictionary = SaveManager.PurchaseResult
	_reset({})
	var before: PackedByteArray = _bytes(PATH)
	_c("güç: adet 0 → INVALID, adet −2 → INVALID, geçersiz tip → INVALID; kayıt dosyası aynı",
		SaveManager.purchase_powerup_checked(POWER, 0) == r.INVALID
		and SaveManager.purchase_powerup_checked(POWER, -2) == r.INVALID
		and SaveManager.purchase_powerup_checked(99 as PowerUp.Type) == r.INVALID and _bytes(PATH) == before)
	SaveManager.data["dough"] = 100
	_c("güç: Hamur yetmiyor (100 < 120) → INSUFFICIENT, hiçbir alan değişmedi, disk aynı",
		SaveManager.purchase_powerup_checked(POWER) == r.INSUFFICIENT and SaveManager.dough() == 100
		and SaveManager.powerup_count(POWER) == 1 and _bytes(PATH) == before)
	_reset({})
	_c("güç: yeterli → PURCHASED, Hamur −120, stok +1, disk aynı değerleri taşıyor",
		SaveManager.purchase_powerup_checked(POWER) == r.PURCHASED and SaveManager.dough() == BASE_DOUGH - 120
		and SaveManager.powerup_count(POWER) == 2 and int(_disk().get("dough", -1)) == BASE_DOUGH - 120
		and int((_disk().get("powerups", {}) as Dictionary).get("bomb", -1)) == 2)
	_reset({})
	var skin: SkinData = SkinLibrary.find(SKIN_ID)
	before = _bytes(PATH)
	_c("parça: bilinmeyen id → INVALID, negatif fiyat → INVALID; disk aynı",
		SaveManager.purchase_skin_checked(&"yok_boyle_parca", 10) == r.INVALID
		and SaveManager.purchase_skin_checked(SKIN_ID, -1) == r.INVALID and _bytes(PATH) == before)
	SaveManager.data["dough"] = 100
	_c("parça: Hamur yetmiyor → INSUFFICIENT, sahiplik yok, disk aynı",
		SaveManager.purchase_skin_checked(SKIN_ID, Shop.price_of(skin)) == r.INSUFFICIENT
		and not SaveManager.owns_skin(SKIN_ID) and _bytes(PATH) == before)
	_reset({})
	var granted: Array = []
	var on_grant := func(id: StringName) -> void: granted.append(id)
	SaveManager.skin_granted.connect(on_grant)
	_c("parça: yeterli → PURCHASED, Hamur −150, sahip, skin_granted BİR kez, disk tutarlı",
		Shop.purchase_checked(skin) == r.PURCHASED and SaveManager.dough() == BASE_DOUGH - 150
		and SaveManager.owns_skin(SKIN_ID) and granted == [SKIN_ID]
		and (_disk().get("unlocked_skins", []) as Array).has(String(SKIN_ID)))
	before = _bytes(PATH)
	_c("parça: zaten sahip → OWNED, ikinci ücret yok, disk aynı",
		Shop.purchase_checked(skin) == r.OWNED and SaveManager.dough() == BASE_DOUGH - 150 and _bytes(PATH) == before
		and granted.size() == 1)
	_reset({})
	_c("eski bool API: PowerUpEconomy.purchase / Shop.purchase / purchase_*_with_dough true = işlem geçerli",
		PowerUpEconomy.purchase(POWER) and Shop.purchase(skin) and SaveManager.dough() == BASE_DOUGH - 270)
	_reset({})
	var grants_before: int = granted.size()
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	var ok_power: bool = SaveManager.purchase_powerup_with_dough(POWER)
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	var ok_skin: bool = SaveManager.purchase_skin_with_dough(SKIN_ID, Shop.price_of(skin))
	_c("eski bool API: kayıt yazılamadı (SAVE_FAILED) → false ve işlem geri alındı (Hamur / stok / sahiplik aynı), "
		+ "skin_granted YAYILMADI", not ok_power and not ok_skin and SaveManager.dough() == BASE_DOUGH
		and SaveManager.powerup_count(POWER) == 1 and not SaveManager.owns_skin(SKIN_ID) and granted.size() == grants_before)
	SaveFile.fault = SaveFile.Fault.NONE
	_reset({})
	var meta_signals: Array = [0]
	var on_meta := func() -> void: meta_signals[0] += 1
	SaveManager.player_meta_changed.connect(on_meta)
	SaveFile.fault = SaveFile.Fault.TEMP_SHORT
	var failed_skin: int = Shop.purchase_checked(skin)
	_c("5. parça SAVE_FAILED: koleksiyon başarımı (collection_5) AÇILMADI — başarım alanı da geri alındı, sinyal yok",
		failed_skin == r.SAVE_FAILED and not SaveManager.is_achievement_unlocked(&"collection_5")
		and meta_signals[0] == 0 and SaveManager.owned_skins().size() == 4)
	SaveFile.fault = SaveFile.Fault.NONE
	_c("5. parça yeniden deneme: PURCHASED + collection_5 aynı işlemde açık (bellek + disk), player_meta_changed BİR kez",
		Shop.purchase_checked(skin) == r.PURCHASED and SaveManager.is_achievement_unlocked(&"collection_5")
		and (_disk().get("unlocked_achievements", []) as Array).has("collection_5") and meta_signals[0] == 1)
	SaveManager.player_meta_changed.disconnect(on_meta)
	_reset({})
	SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
	_c("eski bool API: PENDING → true (işlem bellekte ve kurtarma kopyasında)",
		SaveManager.purchase_powerup_with_dough(POWER) and SaveManager.powerup_count(POWER) == 2)
	SaveFile.fault = SaveFile.Fault.NONE
	SaveManager.skin_granted.disconnect(on_grant)


# --- 2) Hata matrisi ----------------------------------------------------------------------------

## setup: "bak" = geçerli kanonik + aynı baytlı geçerli .bak · "corrupt" = bozuk kanonik + geçerli .bak (bellek .bak'tan)
## · "pending" = kanonik ad boş + doğrulanmış .tmp + .bak (önceki çift hata). Beklenen dosyalar: "same" (işlem öncesi
## bayt) · "absent" · "new" (bu işlemi taşıyan yük). TASK/061 kayıt güvenliği tablosuyla AYNI SaveFile davranışı.
func _cases() -> Array[Dictionary]:
	var saved: int = SaveFile.Outcome.SAVED
	var pending: int = SaveFile.Outcome.PENDING
	var failed: int = SaveFile.Outcome.FAILED
	return [
		{"fault": SaveFile.Fault.NONE, "setup": "bak", "expect": saved, "canonical": "new", "tmp": "absent", "bak": "same"},
		{"fault": SaveFile.Fault.TEMP_OPEN, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent", "bak": "same"},
		{"fault": SaveFile.Fault.TEMP_WRITE, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent", "bak": "same"},
		{"fault": SaveFile.Fault.TEMP_SHORT, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent", "bak": "same"},
		{"fault": SaveFile.Fault.CRASH_AFTER_TEMP, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "new",
			"bak": "same"},
		{"fault": SaveFile.Fault.BACKUP_MOVE, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent",
			"bak": "same"},
		{"fault": SaveFile.Fault.BACKUP_TARGET_DELETED, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent",
			"bak": "absent"},
		{"fault": SaveFile.Fault.CRASH_AFTER_BACKUP, "setup": "bak", "expect": pending, "canonical": "absent", "tmp": "new",
			"bak": "same"},
		{"fault": SaveFile.Fault.COMMIT, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent", "bak": "absent"},
		{"fault": SaveFile.Fault.COMMIT_AND_ROLLBACK, "setup": "bak", "expect": pending, "canonical": "absent", "tmp": "new",
			"bak": "same"},
		{"fault": SaveFile.Fault.COMMIT_TARGET_DELETED, "setup": "bak", "expect": failed, "canonical": "same", "tmp": "absent",
			"bak": "absent"},
		{"fault": SaveFile.Fault.COMMIT_TARGET_DELETED, "setup": "corrupt", "expect": pending, "canonical": "absent",
			"tmp": "new", "bak": "same"},
		{"fault": SaveFile.Fault.CRASH_AFTER_TEMP, "setup": "corrupt", "expect": pending, "canonical": "same", "tmp": "new",
			"bak": "same"},
		{"fault": SaveFile.Fault.COMMIT, "setup": "corrupt", "expect": failed, "canonical": "same", "tmp": "absent",
			"bak": "same"},
		{"fault": SaveFile.Fault.COMMIT_AND_ROLLBACK, "setup": "corrupt", "expect": failed, "canonical": "same",
			"tmp": "absent", "bak": "same"},
		{"fault": SaveFile.Fault.RECOVER_MOVE, "setup": "pending", "expect": failed, "canonical": "absent", "tmp": "same",
			"bak": "same"},
	]


func _matrix() -> void:
	print("-- hata matrisi: güç / parça × SaveFile hata türleri — sonuç, bellek, disk, ikinci dokunuş, yeniden açılış")
	var names: Array = SaveFile.Fault.keys()
	var r: Dictionary = SaveManager.PurchaseResult
	for op: String in ["power", "skin"]:
		for spec: Dictionary in _cases():
			var expect: int = int(spec["expect"])
			var label: String = "%s %s/%s" % [op, names[int(spec["fault"])], spec["setup"]]
			var want: int = r.PURCHASED if expect == SaveFile.Outcome.SAVED else (
				r.PENDING if expect == SaveFile.Outcome.PENDING else r.SAVE_FAILED)
			# --- Geçiş A: işlem → (sonuç / bellek / disk) → yeniden açılış → yeniden deneme → son bakiye.
			_setup(String(spec["setup"]))
			var start_dough: int = SaveManager.dough()
			var start_stock: int = SaveManager.powerup_count(POWER)
			var start_owned: bool = SaveManager.owns_skin(SKIN_ID)
			var mem_before: Dictionary = SaveManager.data.duplicate(true)
			var before: Dictionary = _family()
			SaveFile.fault = spec["fault"] as SaveFile.Fault
			var result: int = _op(op)
			SaveFile.fault = SaveFile.Fault.NONE
			var after: Dictionary = _family()
			_c("%s: başlangıç Hamur %d · %s → sonuç %s" % [label, start_dough,
				"stok %d" % start_stock if op == "power" else ("sahip" if start_owned else "sahip değil"),
				r.keys()[result]], result == want and start_dough == BASE_DOUGH and start_stock == 1 and not start_owned)
			var mem_ok: bool
			if expect == SaveFile.Outcome.FAILED:
				mem_ok = SaveManager.data == mem_before
			else:
				mem_ok = _applied(op) and _others_same(op, mem_before)
			_c("  … bellek: %s" % ("işlem ÖNCESİ, bayt bayt aynı sözlük (başarım dahil)" if expect == SaveFile.Outcome.FAILED
				else "işlem uygulanmış (Hamur %d), öteki alanlar aynen" % (BASE_DOUGH - _price(op))), mem_ok)
			_c("  … disk: kanonik %s · .tmp %s · .bak %s" % [spec["canonical"], spec["tmp"], spec["bak"]],
				_files_ok(spec, before, after, op))
			# Aynı oturumda yeniden dokunuş (yazma artık başarılı).
			var retry: int = _op(op)
			var retry_ok: bool
			if expect == SaveFile.Outcome.FAILED:
				retry_ok = retry == r.PURCHASED and _applied(op) and SaveManager.dough() == BASE_DOUGH - _price(op)
			elif op == "skin":
				retry_ok = retry == r.OWNED and SaveManager.dough() == BASE_DOUGH - _price(op)
			else:
				# Güç tüketilebilir: ikinci dokunuş AYRI ikinci satın alma (ikinci ürün + ikinci ücret) — aynı işlem iki
				# kez ücretlendirilmez.
				retry_ok = retry == r.PURCHASED and SaveManager.powerup_count(POWER) == 3 \
					and SaveManager.dough() == BASE_DOUGH - 2 * _price(op)
			_c("  … aynı oturumda yeniden dokunuş: %s" % ("TEK ürün, TEK ücret" if expect == SaveFile.Outcome.FAILED else
				("parça zaten sahip (ücret yok)" if op == "skin" else "ayrı ikinci güç (ikinci ürün, ikinci ücret)")), retry_ok)
			SaveManager.load_game()
			var final_dough: int = BASE_DOUGH - _price(op) * (2 if (op == "power" and expect != SaveFile.Outcome.FAILED) else 1)
			_c("  … yeniden açılış: son bakiye %d bellek + disk, ürün sayısı tutarlı" % final_dough,
				SaveManager.dough() == final_dough and int(_disk().get("dough", -1)) == final_dough
				and _applied(op, 2 if (op == "power" and expect != SaveFile.Outcome.FAILED) else 1))
			# --- Geçiş B: işlem → (yeniden dokunuş YOK) → yeniden açılış: kurtarılabilir işlem kaybolmadı mı?
			_setup(String(spec["setup"]))
			SaveFile.fault = spec["fault"] as SaveFile.Fault
			_op(op)
			SaveFile.fault = SaveFile.Fault.NONE
			SaveManager.load_game()
			var recovered: bool = _applied(op) if expect != SaveFile.Outcome.FAILED else _not_applied(op)
			_c("  … yalnız yeniden açılış: %s" % ("işlem kurtarıldı (Hamur %d)" % (BASE_DOUGH - _price(op))
				if expect != SaveFile.Outcome.FAILED else "önceki kayıt (Hamur %d, ürün yok)" % BASE_DOUGH), recovered)


# --- 3) Mağaza arayüzü --------------------------------------------------------------------------

func _shop_ui() -> void:
	print("-- Mağaza arayüzü: sonuç sınıfına göre geri bildirim, çift SATIN AL")
	_reset({})
	var shop: CanvasLayer = SHOP_SCENE.instantiate()
	add_child(shop)
	await get_tree().process_frame
	await get_tree().process_frame
	shop.refresh()
	var r: Dictionary = SaveManager.PurchaseResult
	var card: ShopPowerCard = shop.power_card(POWER)
	for spec: Array in [[SaveFile.Fault.TEMP_OPEN, r.SAVE_FAILED, "KAYDEDİLEMEDİ"],
			[SaveFile.Fault.COMMIT_AND_ROLLBACK, r.PENDING, "KAYIT BEKLİYOR"],
			[SaveFile.Fault.NONE, r.PURCHASED, "BOMBA +1"]]:
		_reset({})
		shop.refresh()
		await get_tree().process_frame
		var children_before: int = card.get_child_count()
		shop._open_power_confirm(POWER)
		await get_tree().process_frame
		SaveFile.fault = spec[0] as SaveFile.Fault
		shop.confirm_yes_button().pressed.emit()
		SaveFile.fault = SaveFile.Fault.NONE
		await get_tree().process_frame
		var celebrated: bool = card.get_child_count() > children_before
		# Plaka 0.12 s'de belirir (UiMotion.toast) — görünürlük o süreden sonra okunur.
		await get_tree().create_timer(0.2).timeout
		var expect_stock: int = 1 if int(spec[1]) == r.SAVE_FAILED else 2
		_c("Mağaza %s: sonuç %s, plaka '%s', pencere kapandı, kart stok %d, bakiye pill'i kanonik%s" % [
			SaveFile.Fault.keys()[int(spec[0])], r.keys()[int(spec[1])], spec[2], expect_stock,
			", KUTLAMA var" if int(spec[1]) == r.PURCHASED else ", kutlama YOK"],
			shop.last_result() == int(spec[1]) and shop.toast_text() == String(spec[2]) and shop.is_toast_visible()
			and not shop.is_confirm_open() and card.stock_text() == str(expect_stock)
			and SaveManager.powerup_count(POWER) == expect_stock
			and (shop.top_bar().pill().get_meta(&"value_label") as Label).text == str(SaveManager.dough())
			and celebrated == (int(spec[1]) == r.PURCHASED))
		await get_tree().create_timer(0.6).timeout
	# Çift SATIN AL: pencere ilk basışta kapanır, ikinci basış görünmeyen düğmede eylem üretmez.
	_reset({})
	shop.refresh()
	shop._open_power_confirm(POWER)
	await get_tree().process_frame
	shop.confirm_yes_button().pressed.emit()
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	_c("çift SATIN AL: TEK satın alma (Hamur %d, stok 2)" % (BASE_DOUGH - 120), SaveManager.dough() == BASE_DOUGH - 120
		and SaveManager.powerup_count(POWER) == 2 and int(_disk().get("dough", -1)) == BASE_DOUGH - 120)
	# Parça: SAVE_FAILED → sahiplik yok, kart satılık kalır; sonra PURCHASED → SAHİPSİN.
	_reset({})
	shop.refresh()
	var skin_card: ShopSkinCard = shop.skin_card(SKIN_ID)
	shop._open_confirm(SkinLibrary.find(SKIN_ID))
	await get_tree().process_frame
	SaveFile.fault = SaveFile.Fault.TEMP_WRITE
	shop.confirm_yes_button().pressed.emit()
	SaveFile.fault = SaveFile.Fault.NONE
	await get_tree().process_frame
	_c("Mağaza parça SAVE_FAILED: 'KAYDEDİLEMEDİ', sahiplik yok, kart satılık (fiyat CTA'sı görünür), Hamur aynı",
		shop.toast_text() == "KAYDEDİLEMEDİ" and not SaveManager.owns_skin(SKIN_ID) and not skin_card.is_owned()
		and skin_card.buy_button().visible and SaveManager.dough() == BASE_DOUGH)
	shop._open_confirm(SkinLibrary.find(SKIN_ID))
	await get_tree().process_frame
	shop.confirm_yes_button().pressed.emit()
	await get_tree().process_frame
	_c("Mağaza parça yeniden deneme: PURCHASED, 'KOLEKSİYONA EKLENDİ', SAHİPSİN, TEK ücret (Hamur %d)" % (BASE_DOUGH - 150),
		shop.last_result() == r.PURCHASED and shop.toast_text() == "KOLEKSİYONA EKLENDİ" and skin_card.is_owned()
		and skin_card.state_text() == "SAHİPSİN" and SaveManager.dough() == BASE_DOUGH - 150)
	shop.queue_free()
	await get_tree().process_frame


# --- 4) Oyun içi refill penceresi (Main) ----------------------------------------------------------

func _refill_path() -> void:
	print("-- oyun içi refill: Hamur satın almasında SAVE_FAILED")
	_reset({"powerups": {"bomb": 0, "upgrade": 1, "shake": 1, "clear_small": 1}})
	_main_script.ads_backend_override = null
	var main: Node2D = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var refill: CanvasLayer = main._refill
	refill.show_refill(POWER, false)
	await get_tree().process_frame
	SaveFile.fault = SaveFile.Fault.TEMP_OPEN
	main._on_dough_refill_requested(int(POWER))
	SaveFile.fault = SaveFile.Fault.NONE
	await get_tree().process_frame
	_c("refill SAVE_FAILED: pencere AÇIK, not 'KAYDEDİLEMEDİ' (Hamur yetersiz DEĞİL), stok 0, Hamur %d (bellek + disk)"
		% BASE_DOUGH, refill.visible and (refill._note as Label).text == "KAYDEDİLEMEDİ"
		and SaveManager.powerup_count(POWER) == 0 and SaveManager.dough() == BASE_DOUGH
		and int(_disk().get("dough", -1)) == BASE_DOUGH)
	# Geri bildirim ölçümü: titreşim politikası talepleri (sink ile, platform çağrısı yok) + ses olayı talepleri
	# (çalan + bastırılan). Yeniden deneme PURCHASED = pozitif kontrol (sayaçlar gerçekten sayıyor).
	var haptics_was: bool = Haptics.is_enabled()
	Haptics.set_sink(func(_ms: int, _amp: float) -> void: pass, true)
	Haptics.set_enabled(true)
	var marks: Array = _feedback_marks()
	main._on_dough_refill_requested(int(POWER))
	await get_tree().process_frame
	var fb: Dictionary = _feedback_delta(marks)
	_c("refill yeniden deneme: satın alındı (stok 1, Hamur %d, pencere kapandı) — TEK ücret" % (BASE_DOUGH - 120),
		not refill.visible and SaveManager.powerup_count(POWER) == 1 and SaveManager.dough() == BASE_DOUGH - 120
		and int(_disk().get("dough", -1)) == BASE_DOUGH - 120)
	_c("refill PURCHASED: satın alma sesi + titreşim (pozitif kontrol: haptic %d, ui_purchase %d)"
		% [fb.haptic, fb.purchase], fb.haptic >= 1 and fb.purchase >= 1)

	print("-- oyun içi refill: Hamur satın almasında PENDING (kurtarma kopyasında, kanonik yazılamadı)")
	_reset({"powerups": {"bomb": 0, "upgrade": 1, "shake": 1, "clear_small": 1}})
	refill.show_refill(POWER, false)
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	marks = _feedback_marks()
	SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
	main._on_dough_refill_requested(int(POWER))
	SaveFile.fault = SaveFile.Fault.NONE
	await get_tree().process_frame
	fb = _feedback_delta(marks)
	var tmp_disk: Dictionary = _json(TMP)
	_c("refill PENDING: güç verildi (stok 1, Hamur %d bellekte), pencere kapandı; .tmp işlemi taşıyor"
		% (BASE_DOUGH - 120), not refill.visible and SaveManager.powerup_count(POWER) == 1
		and SaveManager.dough() == BASE_DOUGH - 120 and int(tmp_disk.get("dough", -1)) == BASE_DOUGH - 120)
	_c("refill PENDING: KUTLAMA YOK — titreşim 0, ui_purchase 0, nötr ui_select ≥1 (haptic %d, purchase %d, select %d)"
		% [fb.haptic, fb.purchase, fb.select], fb.haptic == 0 and fb.purchase == 0 and fb.select >= 1)

	# TASK/062 Phase 1A.1 (P6): gerçek round'da PENDING → mevcut HUD durum plakasında kısa "KAYIT BEKLİYOR"; oyun / girdi /
	# hedefleme PURCHASED ile AYNI (stok verilir, pencere kapanır, hedefli güç niyetle yeniden açılır).
	print("-- oyun içi refill (gerçek round): PENDING → HUD 'KAYIT BEKLİYOR', akış aynen")
	_reset({"powerups": {"bomb": 0, "upgrade": 1, "shake": 1, "clear_small": 1}})
	main._start_level(load("res://resources/levels/level_01.tres"))
	await get_tree().process_frame
	await get_tree().process_frame
	var board: Node2D = main._board
	board._on_power_pressed(int(POWER))
	await get_tree().process_frame
	_c("ön koşul: round'da stok 0 Bomba → refill penceresi açık, board refill beklemede, durum plakası boş",
		refill.visible and board.is_refill_pending() and board._status_label.text == "")
	marks = _feedback_marks()
	SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
	main._on_dough_refill_requested(int(POWER))
	SaveFile.fault = SaveFile.Fault.NONE
	await get_tree().process_frame
	fb = _feedback_delta(marks)
	_c("refill PENDING (round): HUD durum plakası 'KAYIT BEKLİYOR' görünür; titreşim 0, satın alma sesi 0",
		board._status_label.text == "KAYIT BEKLİYOR" and board._hud.status_plate.visible and fb.haptic == 0
		and fb.purchase == 0)
	_c("refill PENDING (round): stok 1 + Hamur %d bellekte, .tmp işlemi taşıyor; pencere kapalı, board devam ediyor,"
		% (BASE_DOUGH - 120) + " Bomba hedeflemesi niyetle yeniden açıldı (PURCHASED ile aynı akış)",
		SaveManager.powerup_count(POWER) == 1 and SaveManager.dough() == BASE_DOUGH - 120
		and int(_json(TMP).get("dough", -1)) == BASE_DOUGH - 120 and not refill.visible
		and not board.is_refill_pending() and board._powerups.is_armed())
	refill._dough.pressed.emit()
	await get_tree().process_frame
	_c("refill PENDING sonrası kapalı penceredeki Hamur düğmesine basış ikinci satın alma YAPMAZ (stok 1, Hamur %d)"
		% (BASE_DOUGH - 120), SaveManager.powerup_count(POWER) == 1 and SaveManager.dough() == BASE_DOUGH - 120)
	await get_tree().create_timer(2.2).timeout
	_c("durum bildirimi kısa: ~2 s sonra kendiliğinden kalkar (oyun akışını kapatmaz)",
		board._status_label.text == "" and not board._hud.status_plate.visible)
	board._powerups.cancel()
	Haptics.set_sink(Callable(), false)
	Haptics.set_enabled(haptics_was)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Titreşim politikası talepleri + ses olayı talepleri (çalan + cooldown / ses yuvası yüzünden bastırılan).
func _feedback_marks() -> Array:
	return [Haptics.request_count, _sfx_requests(&"ui_purchase"), _sfx_requests(&"ui_select")]


func _feedback_delta(marks: Array) -> Dictionary:
	return {"haptic": Haptics.request_count - int(marks[0]),
		"purchase": _sfx_requests(&"ui_purchase") - int(marks[1]),
		"select": _sfx_requests(&"ui_select") - int(marks[2])}


func _sfx_requests(id: StringName) -> int:
	return int(AudioManager.play_count.get(id, 0)) + int(AudioManager.drop_count.get(id, 0))


# --- Yardımcılar --------------------------------------------------------------------------------

func _op(op: String) -> int:
	if op == "power":
		return PowerUpEconomy.purchase_checked(POWER)
	return Shop.purchase_checked(SkinLibrary.find(SKIN_ID))


func _price(op: String) -> int:
	return PowerUpEconomy.price(POWER) if op == "power" else Shop.price_of(SkinLibrary.find(SKIN_ID))


## İşlem TAM `count` kez uygulanmış mı (fixture: stok 1, Hamur BASE_DOUGH, parça sahip değil). Parça bir kez sahip olunur.
func _applied(op: String, count: int = 1) -> bool:
	if op == "power":
		return SaveManager.powerup_count(POWER) == 1 + count and SaveManager.dough() == BASE_DOUGH - count * _price(op)
	return SaveManager.owns_skin(SKIN_ID) and SaveManager.dough() == BASE_DOUGH - _price(op)


func _not_applied(op: String) -> bool:
	return SaveManager.dough() == BASE_DOUGH and (SaveManager.powerup_count(POWER) == 1 if op == "power"
		else not SaveManager.owns_skin(SKIN_ID))


## İşlemin dokunmadığı alanlar işlem öncesiyle aynı mı.
func _others_same(op: String, before: Dictionary) -> bool:
	var touched: Array = ["powerups", "dough"] if op == "power" else ["unlocked_skins", "dough", "unlocked_achievements"]
	for key in before:
		if touched.has(key):
			continue
		if not SaveManager.data.has(key) or SaveManager.data[key] != before[key]:
			return false
	return true


func _carries(bytes: Variant, op: String) -> bool:
	if bytes == null:
		return false
	var parsed: Variant = JSON.parse_string((bytes as PackedByteArray).get_string_from_utf8())
	if not parsed is Dictionary:
		return false
	var d: Dictionary = parsed
	if int(d.get("dough", -1)) != BASE_DOUGH - _price(op):
		return false
	if op == "power":
		return int((d.get("powerups", {}) as Dictionary).get("bomb", -1)) == 2
	return (d.get("unlocked_skins", []) as Array).has(String(SKIN_ID))


func _files_ok(spec: Dictionary, before: Dictionary, after: Dictionary, op: String) -> bool:
	for key: String in ["canonical", "tmp", "bak"]:
		var now: Variant = after[key]
		match String(spec[key]):
			"same":
				if now == null or before[key] == null or now != before[key]:
					return false
			"absent":
				if now != null:
					return false
			"new":
				if not _carries(now, op):
					return false
	return true


func _setup(kind: String) -> void:
	_reset({})
	SaveManager.save_game()
	SaveManager.save_game()
	match kind:
		"corrupt":
			_put(PATH, FileAccess.get_file_as_string(PATH).substr(0, 40).to_utf8_buffer())
			SaveManager.load_game()
		"pending":
			SaveFile.fault = SaveFile.Fault.COMMIT_AND_ROLLBACK
			SaveManager.save_game()
			SaveFile.fault = SaveFile.Fault.NONE


func _fixture(extra: Dictionary) -> Dictionary:
	var out: Dictionary = {"highest_level_unlocked": 5, "level_stars": {"1": 3, "2": 3, "3": 2}, "endless_high_score": 0,
		"dough": BASE_DOUGH, "total_merges": 40, "merges_since_bonus_chest": 0,
		# 4 parça: rare_03 satın alması 5. parçadır → koleksiyon başarımı (collection_5) AYNI işlemde açılır — FAILED'de
		# başarım da işlem öncesine dönmeli (TASK/045 başarımları satın alma transaction'ının parçası).
		"unlocked_skins": ["common_01", "common_02", "common_03", "common_04"],
		"profile_showcase": [], "powerups": {"bomb": 1, "upgrade": 1, "shake": 1, "clear_small": 1},
		"powerup_starter_granted": true, "onboarding_completed": true, "onboarding_completed_day": "2026-10-01",
		"daily_streak": 3, "last_login_date": Time.get_date_string_from_system(), "age_ad_band": "ADULT",
		"next_age_transition_date": "", "player_meta_version": 1, "player_xp": 0, "total_rounds_played": 0,
		"highest_tier_created": 0}
	for key in extra:
		out[key] = extra[key]
	return out


func _reset(extra: Dictionary) -> void:
	_clean()
	_put(PATH, JSON.stringify(_fixture(extra), "\t").to_utf8_buffer())
	SaveManager.load_game()


func _put(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _family() -> Dictionary:
	var out: Dictionary = {}
	for pair: Array in [["canonical", PATH], ["tmp", TMP], ["bak", BAK]]:
		out[pair[0]] = FileAccess.get_file_as_bytes(pair[1]) if FileAccess.file_exists(pair[1]) else null
	return out


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _disk() -> Dictionary:
	return _json(PATH)


func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _clean() -> void:
	for path in [PATH, TMP, BAK]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
