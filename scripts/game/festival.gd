class_name Festival
extends RefCounted
## Ay Yeni Yılı Festivali (vc10, owner kararı 2026-12-13; GAME_DESIGN §5.13.1). Yeni sunucu yok, yeni oyun modu yok, yeni görsel
## yok: festival HAFTALARINDA Haftalık Etkinlik "festival" kılığına girer — başlık, rozet adları (fener) ve kırmızı-altın ton.
## Puan kuralları, eşikler ve ödül türü AYNEN §5.13: yalnız kozmetik; Hamur / güç / XP / sandık / yıldız / satın alma YOK.
##
##   Pencere  START..END (yerel takvim, ikisi dahil). İki tam görev haftası: 2027-02-01 (pzt) – 2027-02-14 (paz).
##            Bir haftanın festival sayılması için haftanın başlangıcı (pazartesi) pencerenin içinde olmalı.
##   İz       Festival haftasında kazanılan rozetler `WeeklyEvent` bloğunda ayrıca sayılır (KEY_FESTIVAL) — Profil gösterir.
##   SAF      Kayda yazmaz; tek kaynak bu sabitler (tarih değişikliği tek yerde).

const ID: String = "lny2027"  # i18n-ok: kayıt anahtarı
const START: String = "2027-02-01"
const END: String = "2027-02-14"

const TITLE: String = "FEST_TITLE"
const HOME_LABEL: String = "FEST_HOME"
const NOTE: String = "FEST_NOTE"
const PROFILE_LABEL: String = "FEST_PROFILE"
## Haftalık rozet kimliği → festival rozet adı (çeviri anahtarı).
const BADGE_NAMES: Dictionary = {
	&"bronze": "FEST_BADGE_RED",
	&"silver": "FEST_BADGE_GOLD",
	&"gold": "FEST_BADGE_DRAGON",
}
## Festival tonları (rozet dairesi): kırmızı fener, altın fener, ejder (koyu kırmızı-altın).
const TINTS: Dictionary = {
	&"bronze": Color("e5483f"),
	&"silver": Color("f2b233"),
	&"gold": Color("b8202b"),
}
const ACCENT: Color = Color("d8342c")

## Testler sabit tarihleri değiştirebilir (boşsa sabitler).
static var start_override: String = ""
static var end_override: String = ""


static func start_day() -> String:
	return start_override if not start_override.is_empty() else START


static func end_day() -> String:
	return end_override if not end_override.is_empty() else END


## Gün festival penceresinde mi (geçersiz gün: hayır).
static func is_active(day_key: String) -> bool:
	if not Missions.is_day_key(day_key):
		return false
	return day_key >= start_day() and day_key <= end_day()


## Görev haftası (pazartesi anahtarı) festival haftası mı.
static func is_festival_week(week_start: String) -> bool:
	return Missions.is_day_key(week_start) and week_start >= start_day() and week_start <= end_day()


## Rozetin festival adı; bilinmeyen kimlikte boş.
static func badge_name(id: StringName) -> String:
	return String(BADGE_NAMES.get(id, ""))


static func tint(id: StringName) -> Color:
	return TINTS.get(id, ACCENT)
