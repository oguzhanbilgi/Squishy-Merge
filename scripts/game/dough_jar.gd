class_name DoughJar
extends RefCounted
## Hamur Kavanozu (owner kararı 2026-10-28 — GAME_DESIGN §5.6.1): oyuncu oynadıkça dolan, gerçek parayla KIRILAN bir
## kavanoz (`IapCatalog.DOUGH_JAR`, tüketilebilir). SAF kurallar — kayda yazma SaveManager'da (`add_to_jar`, kırma
## `grant_iap_checked` içinde TEK işlem), satın alma BillingService'te.
##
##   dolum      her merge +PER_MERGE, kazanılan her SABİT level +PER_WIN (kesinleşen normal round — Main
##              `_on_round_finished`, round kaydıyla AYNI yazma); tavan CAP (fazlası boşa gider, taşma baskısı metni YOK)
##   kırma      yalnız miktar ≥ MIN_BREAK iken satın alınabilir; verilen Hamur = kavanozdaki miktar (en az MIN_BREAK — ödeme
##              yapılmış nadir bir yarışta oyuncu asla eksik almaz), kavanoz 0'a döner; aynı jeton iki kez vermez (defter)
##   bayrak     yalnız ücretli mağaza açıkken dolar ve görünür (IapCatalog.store_enabled; varsayılan KAPALI → kayıt değişmez)
## Geri sayım / "taşmak üzere" baskı metni YOK. Sayılar GEÇİCİ başlangıç değerleri (owner onayı: oranlar).

const PER_MERGE: int = 1
const PER_WIN: int = 20
const CAP: int = 1500
const MIN_BREAK: int = 500
const BLOCK_VERSION: int = 1
const KEY: String = "dough_jar"


static func default_block() -> Dictionary:
	return {"version": BLOCK_VERSION, "amount": 0}


## Kesinleşen bir round'un kavanoza kattığı Hamur (tavan uygulanmadan).
static func fill_for_round(merges: int, fixed_level_won: bool) -> int:
	return maxi(merges, 0) * PER_MERGE + (PER_WIN if fixed_level_won else 0)


## Doğrulanmış miktar: sözlük değil / sürüm farklı / sayı değil → 0; [0, CAP] aralığına sıkıştırılır.
static func sanitize_amount(raw: Variant) -> int:
	if not raw is Dictionary or int((raw as Dictionary).get("version", 0)) != BLOCK_VERSION:
		return 0
	var value: Variant = (raw as Dictionary).get("amount", 0)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return 0
	var number: float = float(value)
	if is_nan(number) or is_inf(number):
		return 0
	return clampi(int(number), 0, CAP)


static func can_break(amount: int) -> bool:
	return amount >= MIN_BREAK


## Kırınca verilen Hamur (kavanozdaki miktar, en az MIN_BREAK).
static func break_amount(amount: int) -> int:
	return maxi(clampi(amount, 0, CAP), MIN_BREAK)


static func fill_ratio(amount: int) -> float:
	return clampf(float(amount) / float(CAP), 0.0, 1.0)
