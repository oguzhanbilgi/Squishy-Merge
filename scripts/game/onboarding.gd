class_name Onboarding
extends RefCounted
## İlk açılış (onboarding / tutorial) durumunun TEK yetkili noktası (M8.10 —
## docs/TUTORIAL_SYSTEM.md). Kalıcılık SaveManager'da, akış
## TutorialController'da; "tamamlandı mı", "hangi gün tamamlandı" ve
## "günlük ödüller açıldı mı" sorularının cevabı YALNIZ burada.
##
## NEDEN AYRI BİR SINIF: ilk gün kuralı (§15) en az beş yüzeyi ilgilendiriyor
## (giriş ödülü, otomatik pencere, Ana Sayfa madalyonu, Mağaza bölümü,
## pencere içi kotalar). `today == onboarding_completed_day` karşılaştırması
## UI'lara dağılsaydı biri unutulurdu; hepsi `daily_rewards_unlocked()`
## okuyor.
##
## ÜRÜN KURALI (owner kararı 2026-12-13, vc10 — önceki M8.10 "ilk gün kuralı" KALDIRILDI):
##   günlük ödül sistemi onboarding bittiği AN açılır — tutorial'ın bitirildiği
##   gün de +15 giriş ödülü, seri 1. gün, otomatik pencere, ücretsiz/reklamlı
##   sandık ve +150 Hamur vardır. Gerekçe: yeni oyuncu 1. gün hiçbir günlük ödül
##   görmüyordu; 1. gün geri dönüşü için ilk günü boş bırakmamak.
##   Korunan tek şey saat koruması: tamamlanma günü efektif günden İLERİDEYSE
##   (bozuk ya da elle düzenlenmiş kayıt) sistem kapalı kalır.
##
## ESKİ KAYITLAR: `onboarding_completed` true ama `onboarding_completed_day`
## boşsa oyuncu "yerleşik" sayılır ve HİÇBİR bastırma uygulanmaz — bugünün
## tarihi UYDURULMAZ (§14). Mevcut gerçek oyuncuların günlük davranışı
## değişmez.

## Tutorial nasıl bitti (analitik bağlamı + `complete` çağrısının kaynağı).
const SOURCE_TUTORIAL: String = "tutorial"
const SOURCE_SKIP: String = "skip"

## vc12 (owner 2026-12-22): ilk bu kadar level KESİNTİSİZ — nötr yaş ekranı, otomatik günlük pencere, bildirim izni ve
## değerlendirme istemi bu level'lar bitince başlar. Yaş çözülene kadar reklam / UMP / analitik gönderimi zaten kapalıdır.
const UNINTERRUPTED_LEVELS: int = 3


static func is_completed() -> bool:
	return SaveManager.onboarding_completed()


## Oyuncu ilk kesintisiz level'ları bitirdi mi (`UNINTERRUPTED_LEVELS`). Yalnız OKUR.
static func first_levels_done() -> bool:
	return SaveManager.highest_level_unlocked() > UNINTERRUPTED_LEVELS


## Bugün tutorial'ın bitirildiği gün mü (vc12: ilk gün geçiş reklamı yok). Günü bilinmeyen eski kayıtta false.
static func is_first_day() -> bool:
	return is_completed() and not completed_day().is_empty() and DailyRewards.day_key() == completed_day()


## Tutorial'ın tamamlandığı yerel takvim günü (YYYY-MM-DD), ya da boş:
## "tamamlanmadı" (onboarding false) ya da "eski/yerleşik kayıt" (§14).
static func completed_day() -> String:
	return SaveManager.onboarding_completed_day()


## Tutorial bitti/atlandı. TEK yazma, geri alınmaz, IDEMPOTENT: ikinci çağrı
## hiçbir alanı değiştirmez ve false döner (çift dokunuş / çift callback
## güvenliği, §26). Tamamlanma günü aynı transaction'da yazılır; gün
## anahtarı `DailyRewards.day_key()` (saat geri alma korumasıyla aynı
## efektif gün — ileride geri alınan saat ilk günü "geçmiş" yapamaz).
##
## `context`: olaya eklenecek ek bağlam (adım, süre) — tamamlanma olayı
## YALNIZ buradan yayılır, böylece çift çağrı ikinci bir olay üretemez.
##
## Dönüş: bu çağrı gerçekten tamamladıysa true.
static func complete(source: String = SOURCE_TUTORIAL, context: Dictionary = {}) -> bool:
	if SaveManager.onboarding_completed():
		return false
	var day: String = DailyRewards.day_key()
	SaveManager.complete_onboarding(day)
	var event: Dictionary = context.duplicate()
	event["day_key"] = day
	event["source"] = source
	TutorialEvents.emit(&"tutorial_skipped" if source == SOURCE_SKIP
		else &"tutorial_completed", event)
	return true


## GÜNLÜK ÖDÜLLER sistemi şu an açık mı? Tek kapı.
##
##   onboarding bitmedi                        -> kapalı (M8.9-02 davranışı)
##   tamamlanma günü boş (eski/yerleşik kayıt)  -> açık (§14)
##   efektif gün >= tamamlanma günü            -> açık (vc10: tamamlanma günü dahil)
##   efektif gün  < tamamlanma günü            -> kapalı (gelecek tarihli kayıt; ödül sızmaz)
##
## Efektif gün `DailyRewards.day_key()`: cihaz saati geri alınırsa görülen en
## yeni günün gerisine DÜŞMEZ (§17).
static func daily_rewards_unlocked() -> bool:
	if not SaveManager.onboarding_completed():
		return false
	var day: String = SaveManager.onboarding_completed_day()
	if day.is_empty():
		return true
	return DailyRewards.day_key() >= day


## Günlük sistem "henüz gelmemiş bir tamamlanma günü" yüzünden mi kapalı (gelecek tarihli kayıt: saat ileri alınıp tutorial
## bitirilmiş, sonra geri alınmış). Ana Sayfa karosu bu durumda "YARIN" gösterir. vc10 (owner 2026-12-13) öncesinde bu,
## tutorial gününün kendisini de kapsıyordu (ilk gün kuralı, kaldırıldı). Kayda dokunmaz.
static func is_first_day_suppressed() -> bool:
	if not SaveManager.onboarding_completed():
		return false
	var day: String = SaveManager.onboarding_completed_day()
	return not day.is_empty() and DailyRewards.day_key() < day
