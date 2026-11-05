class_name DailyShare
extends RefCounted
## Günlük meydan okuma paylaşımı (owner kararı 2026-11-05, GAME_DESIGN §5.11) — SAF model: kartın ve paylaşım metninin
## içeriği. Kayda YAZMAZ, UI / Android bilmez. KİŞİSEL BİLGİ YOK: `view_for` yalnız aşağıdaki sonuç alanlarını taşır
## (ad, unvan, avatar, oyuncu seviyesi, kimlik, Hamur YOK).
##
##   Adalet   Aynı TAKVİM GÜNÜ herkese aynı preset + aynı parça dizisi (`DailyChallenge`, önek sm-dc-v1, test vektörü
##            kilitli). Fizik her cihazda ve her denemede farklı işler: aynı dizi aynı skoru GARANTİ ETMEZ — metinler
##            "aynı parçalar" der, "aynı oyun" demez.
##   Gün      Kart denemenin BAŞLADIĞI günü gösterir (Main'in `day_key`'i; gece yarısını geçen deneme o güne aittir).

const GAME_NAME: String = "Squishy Merge"  # i18n-ok: marka adı
## Paylaşım metninin bağlantısı (üretim paketi; QA derlemesinde de üretim sayfasını gösterir).
const STORE_URL: String = "https://play.google.com/store/apps/details?id=com.obappstudio.squishymerge"  # i18n-ok: adres
## Tek dosya: her paylaşım üstüne yazar, birikmez. Oyuncu kaydıyla ilgisi yok.
const CARD_DIR: String = "user://share"
const CARD_PATH: String = CARD_DIR + "/daily_card.png"
const CARD_SIZE: Vector2i = Vector2i(1080, 1350)

const BUTTON: String = "SHARE_BUTTON"
const CHOOSER: String = "SHARE_CHOOSER"
const INVITE: String = "SHARE_INVITE"
const MESSAGE: String = "SHARE_MESSAGE"


## Bu sonuç paylaşılabilir mi: geçerli gün ve en az bir merge skoru (0 puanlık kart davet değildir).
static func can_share(outcome: Dictionary) -> bool:
	return Missions.is_day_key(outcome.get("day_key", "")) and int(outcome.get("score", 0)) > 0


## Kartın ve metnin tek veri kaynağı. Sonucun YALNIZ bu alanları çıkar (kişisel bilgi girişi yok).
static func view_for(outcome: Dictionary) -> Dictionary:
	var day: String = String(outcome.get("day_key", ""))
	var score: int = maxi(int(outcome.get("score", 0)), 0)
	return {
		"day_key": day,
		"date_text": date_text(day),
		"score": score,
		"score_text": GameplayHud._thousands(score),
		"won": bool(outcome.get("won", false)),
		"drops_used": int(outcome.get("drops_used", 0)),
		"drop_budget": int(outcome.get("drop_budget", 0)),
		"target_tier": clampi(int(outcome.get("target_tier", 1)), 1, TierConfig.MAX_TIER),
	}


## "4 Kasım 2026" — ay adları yaş seçicinin çevirilerinden; sıra dile göre. Geçersiz gün boş.
static func date_text(day_key: String) -> String:
	if not Missions.is_day_key(day_key):
		return ""
	var parts: PackedStringArray = day_key.split("-")
	var year: int = int(parts[0])
	var day: int = int(parts[2])
	var month: String = Localization.t("AGE_MONTH_%d" % int(parts[1]))  # i18n-ok: anahtar
	match Localization.current():
		"en":
			return "%s %d, %d" % [month, day, year]
		"de":
			return "%d. %s %d" % [day, month, year]
		"es":
			return "%d de %s de %d" % [day, month, year]  # i18n-ok: tarih biçimi
	return "%d %s %d" % [day, month, year]


## Paylaşım menüsüne giden metin: oyun adı + skor + tarih + davet + bağlantı.
static func message(view: Dictionary) -> String:
	var line: String = Localization.t(MESSAGE, [String(view.get("score_text", "0")), String(view.get("date_text", ""))])
	return "%s\n%s\n%s" % [GAME_NAME, line, STORE_URL]
