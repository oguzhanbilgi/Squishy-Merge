class_name StarterPack
extends RefCounted
## TASK/062 Phase 1B — Başlangıç Paketi (Product Vision V3 Issue #1 §6): ürün içeriği, 72 saatlik uygunluk penceresi ve
## satın alma defteri için SAF model (kayıt bloklarının biçimi, doğrulaması ve türetilmiş durum). Kayda YAZMAZ — yazma
## SaveManager'da (`observe_starter_offer`, `grant_starter_pack_checked`); billing akışı BillingService'te.
##
## ÖZELLİK BAYRAĞI: varsayılan KAPALI (`billing_enabled` / `offer_enabled` false; ücretli mağaza `IapCatalog.store_enabled`
## false). Teklif bayrağı = `flags_on()` (eski çift YA DA ücretli mağaza) — pencere başlatma da AYNI kuralı izler (RC P1-5).
## Kapalıyken oyunda hiçbir şey görünmez: BillingService kurulmaz (`create` null), pencere başlamaz, `is_offer_visible`
## false; kayda yalnız DEFAULT_DATA'nın etkisiz varsayılan blokları (`starter_offer` none, boş `iap` defteri) girer.
## Bayraklar yalnız *_DEFAULT sabitiyle değişir: scripts/ içinde bu statiklere atama release kapısında CODE engelidir.
##
## KİLİTLİ İÇERİK (owner, Issue #1 §6): Bomba ×3 · Büyütücü ×3 · Sarsıntı ×3 · Temizleyici ×3 (12 güç) + 500 Hamur; bir kez
## satın alınır; yeni oyuncuya 72 saat; süre yeniden başlatmayla sıfırlanmaz; yinelenen callback / çift satın alma çift
## vermez; Ana Sayfa'da kalan süre görünür. FİYAT VE İNDİRİM KARARLAŞTIRILMADI — kodda fiyat YOK; yalnız Google Play'in
## ürün ayrıntısındaki biçimlendirilmiş fiyat gösterilir (BillingService.starter_price_text).
##
## KAYIT BLOKLARI (SaveManager.DEFAULT_DATA; göç `_migrate_starter_offer`, yalnız bellekte):
##   starter_offer = {version: 1, status: "none" | "active" | "ineligible" | "purchased", start_unix, seen_max_unix}
##     none        pencere henüz başlamadı (yeni kayıt) — başlangıç olayı START_TRIGGER
##     active      start_unix > 0; kalan süre her okumada HESAPLANIR (geri sayım saklanmaz); bitti = türetilmiş EXPIRED
##     ineligible  eski kayıt (LEGACY_POLICY) ya da bozuk blok (fail-closed: bozuk veri ASLA yeni pencere açmaz)
##     purchased   paket bu kayda verildi (defterle AYNI işlemde yazılır)
##     seen_max_unix  yalnız İLERİ giden duvar saati yüksek su işareti: geçen = max(şimdi, seen_max) − start. Saat geri
##                  alınınca süre geri akmaz / teklif uzamaz; ileri alınırsa teklif erken biter (oyuncunun kaybı).
##   iap = {version: 1, granted: [{product, token_sha256, unix}]}
##     Verilen satın almaların defteri: ham jeton / sipariş kimliği SAKLANMAZ ve loglanmaz, yalnız jetonun SHA-256'sı.
##     Bozuk defter ONARILMAZ (boş deftere çevirmek verilmiş paketi yeniden verdirebilirdi): ham değer kayıtta kalır, hak
##     verme reddedilir (LEDGER_CORRUPT), teklif gizlenir — onaylanmayan ödeme Play tarafından 3 günde iade edilir.
##
## OWNER KARARLARI (Phase 0 08_OWNER_DECISION_MATRIX — varsayılanlar Phase 0 önerisi, hepsi ONAY BEKLİYOR):
##   PRODUCT_ID         D-B1/D-P1 — Play Console'da owner oluşturur; "starter_pack_v1" yalnız öneri
##   START_TRIGGER      D-E1 — OWNER KARARI 2026-10-28: oyuncunun İLK KAYBEDİLEN round'undan sonra (FIRST_LOSS; önce öneri S2:
##                      onboarding tamamlanınca)
##   LEGACY_POLICY      D-E2 — öneri: bloksuz eski kayıt UYGUN DEĞİL
##   RESTORE_POLICY     D-B4 — öneri: Play'de sahip olunan (onaylı) ürün boş / yeni kayıtta BİR KEZ yeniden verilir
##   İade (refund)      D-B5 — yerel geri alma YOK (harcanmış güç / Hamur geri alınamaz); bkz. DOC_NOTES

# --- Bayraklar (varsayılan KAPALI) -------------------------------------------------------------------------------------

const BILLING_ENABLED_DEFAULT: bool = false
const OFFER_ENABLED_DEFAULT: bool = false
## Billing servisi çalışır mı (bağlantı, ürün ayrıntısı, bekleyen ödeme / geri yükleme / onay). Yayımdan sonra teklif
## kapatılsa bile bu AÇIK kalmalı: bekleyen ödemesi tamamlanan oyuncu paketini almalı (INTEGRATION_PLAN §6).
static var billing_enabled: bool = BILLING_ENABLED_DEFAULT
## Teklif kartı gösterilebilir mi (billing_enabled ile BİRLİKTE gerekir).
static var offer_enabled: bool = OFFER_ENABLED_DEFAULT

# --- Ürün ----------------------------------------------------------------------------------------------------------------

## Play Console tek seferlik ürün kimliği — OWNER KARARI (öneri; içerik değişirse yeni kimlik, ör. _v2).
const PRODUCT_ID: String = IapCatalog.STARTER_PACK
## Paketteki her güçten adet ve Hamur (KİLİTLİ, Issue #1 §6).
const POWER_COUNT: int = 3
const DOUGH: int = 500
## Pencere: 72 saat = 259 200 s (takvim günü DEĞİL).
const WINDOW_SEC: int = 259200
## seen_max_unix'in diske taşınma adımı: aktif pencerede gözlem noktası (açılış / öne dönüş) en çok bu aralıkla bir kez
## yazar. Geri alınan saat teklifi en fazla bu kadar uzatabilir; pencere bitişi her zaman hemen kalıcılaşır.
const SEEN_PERSIST_STEP_SEC: int = 300
## Geçerli duvar saati aralığı (UTC): dışındaki saat bozuk sayılır → teklif GİZLİ, pencere başlamaz, işaret ilerlemez.
const MIN_VALID_UNIX: int = 1767225600   # 2026-01-01T00:00:00Z
const MAX_VALID_UNIX: int = 4102444800   # 2100-01-01T00:00:00Z
const BLOCK_VERSION: int = 1
const LEDGER_VERSION: int = 1
## Defterin okunan en fazla kaydı (IAP dalgası 4: 8 ürün, tüketilebilirler tekrar alınır). Fazlası bozuk sayılır
## (fail-closed). Büyüme sınırlı: tüketimi kesinleşmiş (consumed) tüketilebilir kayıtlarından yalnız en yeni
## LEDGER_KEEP_CONSUMED tanesi tutulur (`prune_ledger`); TÜKETİLMEMİŞ jetonlar ve tüketilmeyen ürünler ASLA atılmaz —
## Play o jetonu yeniden döndürebilir, kayıt atılırsa ikinci kez verilirdi.
const LEDGER_CAP: int = 512
const LEDGER_KEEP_CONSUMED: int = 128

const KEY_BLOCK: String = "starter_offer"
const KEY_LEDGER: String = "iap"
const STATUS_NONE: String = "none"
const STATUS_ACTIVE: String = "active"
const STATUS_INELIGIBLE: String = "ineligible"
const STATUS_PURCHASED: String = "purchased"
const STATUSES: Array[String] = ["none", "active", "ineligible", "purchased"]

## Pencere ne zaman başlar (OWNER KARARI D-E1).
##   ONBOARDING_COMPLETE  eski öneri S2 — tutorial bitince / atlanınca ilk gözlem noktası (Main: tamamlanma + açılış + öne dönüş)
##   FIRST_LAUNCH         S1 — kaydın ilk gözlem noktası (tutorial süresini de sayar)
##   FIRST_LOSS           OWNER KARARI 2026-10-28 (varsayılan) — oyuncunun ilk KAYBEDİLEN sabit level round'u (Main
##                        `_on_round_finished`: kayıp + Sonsuz değil + meydan okuma değil). Bayrak kapalıyken kayıp pencereyi
##                        başlatmaz; mağaza açıldıktan sonraki ilk kayıp başlatır. ADULT'ta 72 saat geri sayım görünür, TEEN'de
##                        (13–17) sayaç METNİ yok (`countdown_allowed`) — pencere yine sessizce geçerli.
enum StartTrigger { ONBOARDING_COMPLETE, FIRST_LAUNCH, FIRST_LOSS }
const START_TRIGGER_DEFAULT: StartTrigger = StartTrigger.FIRST_LOSS
static var start_trigger: StartTrigger = START_TRIGGER_DEFAULT

## Bloğu OLMAYAN (Phase 1B öncesi) kayıt (OWNER KARARI D-E2).
##   INELIGIBLE        öneri — paket "yeni oyuncuya özel"; yayın öncesi bu kayıtlar yalnız owner / QA kayıtları
##   ONE_TIME_WINDOW   güncellemeden sonraki ilk gözlemde tek seferlik 72 saat
enum LegacyPolicy { INELIGIBLE, ONE_TIME_WINDOW }
const LEGACY_POLICY_DEFAULT: LegacyPolicy = LegacyPolicy.INELIGIBLE
static var legacy_policy: LegacyPolicy = LEGACY_POLICY_DEFAULT

## Play'de ONAYLI (başka kayıtta / cihazda verilmiş) ama bu kaydın defterinde olmayan satın alma (OWNER KARARI D-B4).
##   GRANT_ONCE_PER_SAVE  öneri — yeniden kurulum / yeni telefon: içerik bu kayda BİR KEZ verilir (aynı kayıtta asla iki kez)
##   MARK_OWNED_ONLY      içerik verilmez; yalnız teklif gizlenir (Play sahipliği)
## ONAYSIZ satın alma (ödendi, hiçbir kayda henüz verilmedi — ör. callback kaçtı) bu politikadan BAĞIMSIZ her zaman verilir.
enum RestorePolicy { GRANT_ONCE_PER_SAVE, MARK_OWNED_ONLY }
const RESTORE_POLICY_DEFAULT: RestorePolicy = RestorePolicy.GRANT_ONCE_PER_SAVE
static var restore_policy: RestorePolicy = RESTORE_POLICY_DEFAULT

## Türetilmiş teklif durumu (`state`).
enum State {
	NOT_STARTED,    ## pencere başlamadı (status none)
	ACTIVE,         ## pencere açık, kalan > 0
	EXPIRED,        ## pencere bitti
	INELIGIBLE,     ## eski kayıt / bozuk blok / bozuk defter
	PURCHASED,      ## paket bu kayda verildi
	CLOCK_INVALID,  ## duvar saati geçersiz — fail-closed GİZLİ
}

## YALNIZ testler / önizleme: unix saati (−1 = sistem saati).
static var clock_override_unix: int = -1


# --- Saat ----------------------------------------------------------------------------------------------------------------

## Şimdiki duvar saati (UTC unix saniye). Doğrulanmaz — `is_valid_unix` ile kontrol edilir.
static func now_unix() -> int:
	if clock_override_unix >= 0:
		return clock_override_unix
	return int(Time.get_unix_time_from_system())


static func is_valid_unix(value: int) -> bool:
	return value >= MIN_VALID_UNIX and value <= MAX_VALID_UNIX


# --- İçerik --------------------------------------------------------------------------------------------------------------

## Paket içeriği: güç tipi → adet (dört güç, PowerUp.all() sırası).
static func power_contents() -> Dictionary:
	var out: Dictionary = {}
	for type in PowerUp.all():
		out[type] = POWER_COUNT
	return out


## Paketin toplam güç sayısı (12).
static func total_powers() -> int:
	return POWER_COUNT * PowerUp.all().size()


# --- Uygunluk bloğu ------------------------------------------------------------------------------------------------------

static func default_block() -> Dictionary:
	return {"version": BLOCK_VERSION, "status": STATUS_NONE, "start_unix": 0, "seen_max_unix": 0}


static func ineligible_block() -> Dictionary:
	var block: Dictionary = default_block()
	block["status"] = STATUS_INELIGIBLE
	return block


## Bloğu OLMAYAN eski kayıt için başlangıç bloğu (LEGACY_POLICY).
static func legacy_block() -> Dictionary:
	if legacy_policy == LegacyPolicy.ONE_TIME_WINDOW:
		return default_block()
	return ineligible_block()


## Kayıttaki ham bloğun doğrulanmış kopyası. FAIL-CLOSED: sözlük değil / bilinmeyen sürüm / bilinmeyen durum / sayı
## değil / negatif / aralık dışı / aktif ama başlangıcı geçersiz → `ineligible` (bozuk veri ASLA yeni pencere açmaz).
## seen_max başlangıcın gerisindeyse başlangıca çekilir (geçen süre hiçbir zaman negatif değil).
static func sanitize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return ineligible_block()
	var src: Dictionary = raw
	if _as_unix(src.get("version"), -1) != BLOCK_VERSION:
		return ineligible_block()
	var status_raw: Variant = src.get("status")
	if typeof(status_raw) != TYPE_STRING or not STATUSES.has(String(status_raw)):
		return ineligible_block()
	var status: String = String(status_raw)
	var start: int = _as_unix(src.get("start_unix"), -1)
	var seen: int = _as_unix(src.get("seen_max_unix"), -1)
	if start < 0 or seen < 0:
		return ineligible_block()
	if (start > 0 and not is_valid_unix(start)) or (seen > 0 and not is_valid_unix(seen)):
		return ineligible_block()
	if status == STATUS_ACTIVE and start == 0:
		return ineligible_block()
	if start > 0:
		seen = maxi(seen, start)
	return {"version": BLOCK_VERSION, "status": status, "start_unix": start, "seen_max_unix": seen}


## Geçen süre (s): max(şimdi, seen_max) − start. Pencere başlamadıysa 0.
static func elapsed_sec(block: Dictionary, now: int) -> int:
	var start: int = int(block.get("start_unix", 0))
	if start <= 0:
		return 0
	return maxi(maxi(now, int(block.get("seen_max_unix", 0))) - start, 0)


## Kalan süre (s) — yalnız ACTIVE'de > 0.
static func remaining_sec(block: Dictionary, now: int, ledger_ok: bool = true) -> int:
	if state(block, now, ledger_ok) != State.ACTIVE:
		return 0
	return maxi(WINDOW_SEC - elapsed_sec(block, now), 0)


## Türetilmiş durum. `ledger_ok` false (bozuk defter) → INELIGIBLE (satın alma verilemez → teklif gösterilmez).
static func state(block: Dictionary, now: int, ledger_ok: bool = true) -> State:
	var status: String = String(block.get("status", STATUS_INELIGIBLE))
	if status == STATUS_PURCHASED:
		return State.PURCHASED
	if status == STATUS_INELIGIBLE or not ledger_ok:
		return State.INELIGIBLE
	if not is_valid_unix(now):
		return State.CLOCK_INVALID
	if status == STATUS_NONE:
		return State.NOT_STARTED
	if elapsed_sec(block, now) >= WINDOW_SEC:
		return State.EXPIRED
	return State.ACTIVE


## Pencere bu gözlemde başlamalı mı (START_TRIGGER)? Yalnız status none + geçerli saat. `lost_round`: bu gözlem bir
## kaybedilen sabit level round'unun bitişi (FIRST_LOSS).
static func should_start(block: Dictionary, now: int, onboarding_done: bool, lost_round: bool = false) -> bool:
	if String(block.get("status", "")) != STATUS_NONE or not is_valid_unix(now):
		return false
	match start_trigger:
		StartTrigger.FIRST_LAUNCH:
			return true
		StartTrigger.FIRST_LOSS:
			return onboarding_done and lost_round
	return onboarding_done


static func after_start(block: Dictionary, now: int) -> Dictionary:
	var out: Dictionary = block.duplicate()
	out["status"] = STATUS_ACTIVE
	out["start_unix"] = now
	out["seen_max_unix"] = now
	return out


## Gözlem: seen_max'i yalnız İLERİ taşır. Döner {block, persist}: persist = bu ilerleme diske yazılmalı (aktif pencerede
## adım SEEN_PERSIST_STEP_SEC aşıldı ya da pencere bu gözlemde bitti — bitiş saat geri alınarak açılamasın). Geçersiz saat,
## başlamamış / bitmiş / satın alınmış / uygun olmayan blok: değişiklik yok.
static func after_observe(block: Dictionary, now: int) -> Dictionary:
	var out: Dictionary = {"block": block, "persist": false}
	if String(block.get("status", "")) != STATUS_ACTIVE or not is_valid_unix(now):
		return out
	var start: int = int(block.get("start_unix", 0))
	var seen: int = int(block.get("seen_max_unix", 0))
	if now <= seen:
		return out
	# Owner 2026-10-28: takip teklifi (Değer Paketi) başlangıç penceresinin ARDINDAN aynı uzunlukta bir pencere daha —
	# gözlem FOLLOW_UP_END_SEC'e kadar sürer; iki sınır (72 sa / 144 sa) aşıldığı gözlemde hemen kalıcılaşır.
	var was_open: bool = seen - start < FOLLOW_UP_END_SEC
	if not was_open:
		return out
	var ends_now: bool = (seen - start < WINDOW_SEC and now - start >= WINDOW_SEC) or now - start >= FOLLOW_UP_END_SEC
	if now - seen < SEEN_PERSIST_STEP_SEC and not ends_now:
		return out
	var next: Dictionary = block.duplicate()
	next["seen_max_unix"] = now
	return {"block": next, "persist": true}


static func after_purchase(block: Dictionary) -> Dictionary:
	var out: Dictionary = block.duplicate()
	out["status"] = STATUS_PURCHASED
	return out


## Teklif kartı gösterilebilir mi? Bayraklar AÇIK + Play ürün ayrıntısı (fiyat) yüklendi + Play'de sahip olunmuyor + pencere
## ACTIVE (kalan > 0, defter sağlam, saat geçerli). Herhangi biri değilse false — sahte buton / fiyat yok.
static func is_offer_visible(block: Dictionary, now: int, details_loaded: bool, owned_on_play: bool,
		ledger_ok: bool = true) -> bool:
	if not flags_on():
		return false
	if not details_loaded or owned_on_play:
		return false
	return state(block, now, ledger_ok) == State.ACTIVE


## Teklif bayrakları: eski Başlangıç Paketi çifti (billing + teklif) YA DA ücretli mağaza bayrağı (IapCatalog.store_enabled).
static func flags_on() -> bool:
	return (billing_enabled and offer_enabled) or IapCatalog.store_enabled


# --- Takip teklifi: Değer Paketi (owner kararı 2026-10-28) ---------------------------------------------------------------
#
# Başlangıç Paketi ALINMADAN pencere biterse (EXPIRED) `value_pack_v1` aynı pencere kuralıyla bir kez sunulur: başlangıç
# penceresinin bitişinden (start + WINDOW_SEC) itibaren WINDOW_SEC daha. Ayrı kayıt anahtarı YOK — aynı blok + aynı yüksek su
# işareti (saat geri alınınca uzamaz). Başlangıç Paketi alınmışsa, blok uygun değilse ya da defter bozuksa takip teklifi yok.

## Değer Paketi (IapCatalog.VALUE_PACK) penceresinin sonu (başlangıçtan saniye) = iki pencere.
const FOLLOW_UP_END_SEC: int = WINDOW_SEC * 2


## Takip teklifi durumu: NOT_STARTED (başlangıç penceresi sürüyor / başlamadı) · ACTIVE · EXPIRED · INELIGIBLE (başlangıç
## paketi alındı / blok uygun değil / defter bozuk) · CLOCK_INVALID.
static func follow_up_state(block: Dictionary, now: int, ledger_ok: bool = true) -> State:
	var base: State = state(block, now, ledger_ok)
	match base:
		State.PURCHASED, State.INELIGIBLE, State.CLOCK_INVALID:
			return State.INELIGIBLE if base == State.PURCHASED else base
		State.NOT_STARTED, State.ACTIVE:
			return State.NOT_STARTED
	if elapsed_sec(block, now) >= FOLLOW_UP_END_SEC:
		return State.EXPIRED
	return State.ACTIVE


static func follow_up_remaining_sec(block: Dictionary, now: int, ledger_ok: bool = true) -> int:
	if follow_up_state(block, now, ledger_ok) != State.ACTIVE:
		return 0
	return maxi(FOLLOW_UP_END_SEC - elapsed_sec(block, now), 0)


## Geri sayım METNİ gösterilebilir mi (owner kararı 2026-10-28; Play / politika: TEEN 13–17'ye aciliyet / FOMO baskısı yok):
## yalnız ADULT yaş bandında. TEEN / bilinmeyen bantta pencere aynen geçerli, yalnız sayaç görünmez.
static func countdown_allowed() -> bool:
	return SaveManager.stored_age_band(AgeGate.today()) == AgeGate.Band.ADULT


## Kalan süre metni (TEXT-LIGHT, owner onayı bekliyor): > 24 saat "2G 5S" (gün · saat); ≤ 24 saat "05:12:09".
static func format_remaining(sec: int) -> String:
	var s: int = maxi(sec, 0)
	if s > 86400:
		return "%dG %dS" % [s / 86400, (s % 86400) / 3600]  # i18n-ok eski Türkçe biçim (üretim StoreText.remaining kullanır)
	return "%02d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]


# --- Satın alma defteri --------------------------------------------------------------------------------------------------

static func default_ledger() -> Dictionary:
	return {"version": LEDGER_VERSION, "granted": []}


## Ham jetonun defter anahtarı (SHA-256, küçük harf hex). Ham jeton hiçbir yere yazılmaz / loglanmaz.
static func hash_token(token: String) -> String:
	return token.sha256_text()


static func is_token_hash(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var text: String = String(value)
	if text.length() != 64:
		return false
	for i in text.length():
		if "0123456789abcdef".find(text[i]) < 0:
			return false
	return true


## Doğrulanmış defter kopyası ya da {} (BOZUK — çağıran hak VERMEZ). Kurallar: sözlük, bilinen sürüm, `granted` dizi,
## en fazla LEDGER_CAP kayıt, her kayıt {product: boş olmayan metin, token_sha256: 64 hex, unix: ≥ 0} + İSTEĞE BAĞLI
## (IAP dalgası 4) {consumed: bool, revoked: bool, missing: 0..9}, tekrar eden özet yok. İsteğe bağlı alan yoksa varsayılan
## (false / false / 0) — eski defterler aynen geçerli.
static func sanitize_ledger(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var src: Dictionary = raw
	if _as_unix(src.get("version"), -1) != LEDGER_VERSION:
		return {}
	var granted_raw: Variant = src.get("granted")
	if not granted_raw is Array or (granted_raw as Array).size() > LEDGER_CAP:
		return {}
	var clean: Array = []
	var seen: Dictionary = {}
	for item: Variant in granted_raw:
		if not item is Dictionary:
			return {}
		var entry: Dictionary = item
		var product: Variant = entry.get("product")
		var token_hash: Variant = entry.get("token_sha256")
		var unix: int = _as_unix(entry.get("unix"), -1)
		if typeof(product) != TYPE_STRING or String(product).is_empty() or not is_token_hash(token_hash) or unix < 0:
			return {}
		if seen.has(String(token_hash)):
			return {}
		var consumed: Variant = entry.get("consumed", false)
		var revoked: Variant = entry.get("revoked", false)
		var missing: int = _as_unix(entry.get("missing", 0), -1)
		if typeof(consumed) != TYPE_BOOL or typeof(revoked) != TYPE_BOOL or missing < 0 or missing > 9:
			return {}
		seen[String(token_hash)] = true
		var clean_entry: Dictionary = {"product": String(product), "token_sha256": String(token_hash), "unix": unix}
		if consumed:
			clean_entry["consumed"] = true
		if revoked:
			clean_entry["revoked"] = true
		if missing > 0:
			clean_entry["missing"] = missing
		clean.append(clean_entry)
	return {"version": LEDGER_VERSION, "granted": clean}


static func ledger_has_token(ledger: Dictionary, token_hash: String) -> bool:
	for entry: Dictionary in ledger.get("granted", []):
		if String(entry.get("token_sha256", "")) == token_hash:
			return true
	return false


static func ledger_has_product(ledger: Dictionary, product_id: String) -> bool:
	for entry: Dictionary in ledger.get("granted", []):
		if String(entry.get("product", "")) == product_id:
			return true
	return false


static func ledger_after_grant(ledger: Dictionary, product_id: String, token_hash: String, now: int) -> Dictionary:
	var out: Dictionary = ledger.duplicate(true)
	var granted: Array = out.get("granted", [])
	granted.append({"product": product_id, "token_sha256": token_hash, "unix": maxi(now, 0)})
	out["granted"] = granted
	return prune_ledger(out)


## Defter kaydı (kopya) ya da {}.
static func ledger_entry(ledger: Dictionary, token_hash: String) -> Dictionary:
	for entry: Dictionary in ledger.get("granted", []):
		if String(entry.get("token_sha256", "")) == token_hash:
			return entry.duplicate()
	return {}


## `token_hash` kaydının alanlarını `fields` ile günceller (kopya). Kayıt yoksa defter aynen.
static func ledger_with(ledger: Dictionary, token_hash: String, fields: Dictionary) -> Dictionary:
	var out: Dictionary = ledger.duplicate(true)
	for entry: Dictionary in out.get("granted", []):
		if String(entry.get("token_sha256", "")) == token_hash:
			for key: String in fields:
				var value: Variant = fields[key]
				if (value is bool and value == false) or (value is int and value == 0):
					entry.erase(key)
				else:
					entry[key] = value
	return out


## Ürünün etkin (iade / geri alma ile düşmemiş) bir kaydı var mı.
static func ledger_has_active_product(ledger: Dictionary, product_id: String) -> bool:
	for entry: Dictionary in ledger.get("granted", []):
		if String(entry.get("product", "")) == product_id and not bool(entry.get("revoked", false)):
			return true
	return false


## Büyüme sınırı: tüketimi kesinleşmiş TÜKETİLEBİLİR kayıtlardan yalnız en yeni LEDGER_KEEP_CONSUMED tanesi kalır (eskiler
## atılır — Play tüketilmiş jetonu bir daha döndürmez). Tüketilmemiş jetonlar ve tüketilmeyen ürünler hiç atılmaz.
static func prune_ledger(ledger: Dictionary) -> Dictionary:
	var granted: Array = ledger.get("granted", [])
	var consumed_idx: Array[int] = []
	for i in granted.size():
		var entry: Dictionary = granted[i]
		if bool(entry.get("consumed", false)) and IapCatalog.is_consumable(String(entry.get("product", ""))):
			consumed_idx.append(i)
	var drop: int = consumed_idx.size() - LEDGER_KEEP_CONSUMED
	if drop <= 0:
		return ledger
	var out: Dictionary = ledger.duplicate(true)
	var kept: Array = []
	var dropped: Dictionary = {}
	for k in drop:
		dropped[consumed_idx[k]] = true
	for i in granted.size():
		if not dropped.has(i):
			kept.append((granted[i] as Dictionary).duplicate())
	out["granted"] = kept
	return out


# --- İç ------------------------------------------------------------------------------------------------------------------

## JSON sayısı (float) ya da int → tam sayı; tam olmayan / NaN / aralık dışı / sayı olmayan → `fallback`.
static func _as_unix(value: Variant, fallback: int) -> int:
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			var number: float = value
			if is_nan(number) or is_inf(number) or absf(number) > 9.0e15 or number != floorf(number):
				return fallback
			return int(number)
	return fallback
