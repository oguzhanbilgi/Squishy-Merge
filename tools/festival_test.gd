extends Node
## vc10 Ay Yeni Yılı Festivali (GAME_DESIGN §5.13.1): pencere, festival haftası görünümü, fener sayımı, geriye uyum, ekonomi yok.
##   godot --headless --audio-driver Dummy --path . res://tools/festival_test.tscn

const BEFORE_WEEK_DAY: String = "2027-01-28"   # perşembe, hafta 2027-01-25 (festival DEĞİL)
const FEST_TUE: String = "2027-02-02"          # 1. festival haftası (2027-02-01)
const FEST_SUN2: String = "2027-02-14"         # 2. festival haftasının son günü (2027-02-08)
const AFTER_MON: String = "2027-02-15"         # festival bitti

var _fails: int = 0
var _checks: int = 0


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _missions(day: String, merges: int, rounds: int, clears: int) -> Dictionary:
	var state: Dictionary = Missions.fresh_state(day)
	state[Missions.KEY_WEEKLY_PROGRESS] = {"weekly_merges": merges, "weekly_rounds": rounds, "weekly_clears": clears}
	return state


func _ready() -> void:
	var dough_before: int = SaveManager.dough()
	var data_before: Dictionary = SaveManager.data.duplicate(true)
	_window()
	_view()
	_counting()
	_compat()
	_strings()
	_c("oyun kaydı ve Hamur aynı (festival ekonomiye dokunmaz)", SaveManager.dough() == dough_before and SaveManager.data == data_before)
	var src: String = FileAccess.get_file_as_string("res://scripts/game/festival.gd")
	_c("kaynak: Festival kayda yazmaz, ekonomi API'si yok", not src.contains("SaveManager") and not src.contains("add_dough")
		and not src.contains("grant"))
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _window() -> void:
	print("-- pencere (1–14 Şubat 2027)")
	_c("31 Ocak: değil", not Festival.is_active("2027-01-31"))
	_c("1 Şubat: başlar", Festival.is_active("2027-02-01"))
	_c("14 Şubat: son gün", Festival.is_active(FEST_SUN2))
	_c("15 Şubat: bitti", not Festival.is_active(AFTER_MON))
	_c("geçersiz gün: değil", not Festival.is_active("") and not Festival.is_active("2027-2-1"))
	_c("festival haftaları: 2027-02-01 ve 2027-02-08", Festival.is_festival_week("2027-02-01")
		and Festival.is_festival_week("2027-02-08"))
	_c("önceki ve sonraki hafta değil", not Festival.is_festival_week("2027-01-25") and not Festival.is_festival_week("2027-02-15"))
	_c("hafta anahtarı Missions ile uyumlu (pzt)", Missions.week_start(FEST_TUE) == "2027-02-01"
		and Missions.week_start(FEST_SUN2) == "2027-02-08")


func _view() -> void:
	print("-- görünüm")
	var normal: Dictionary = WeeklyEvent.view(_missions(BEFORE_WEEK_DAY, 0, 0, 0), WeeklyEvent.default_block(), BEFORE_WEEK_DAY)
	_c("festival dışı: normal başlık / not / madalyon", not bool(normal["festival"]) and normal["title"] == "WEV_TITLE"
		and normal["note"] == "WEV_NOTE" and normal["home"] == "WEV_HOME")
	_c("festival dışı: Bronz / Gümüş / Altın adları", (normal["milestones"] as Array)[0]["name"] == "WEV_BADGE_BRONZE"
		and (normal["milestones"] as Array)[2]["name"] == "WEV_BADGE_GOLD")
	var fest: Dictionary = WeeklyEvent.view(_missions(FEST_TUE, 0, 0, 0), WeeklyEvent.default_block(), FEST_TUE)
	_c("festival haftası: festival başlığı / not / madalyon", bool(fest["festival"]) and fest["title"] == Festival.TITLE
		and fest["note"] == Festival.NOTE and fest["home"] == Festival.HOME_LABEL)
	_c("festival haftası: fener adları", (fest["milestones"] as Array)[0]["name"] == "FEST_BADGE_RED"
		and (fest["milestones"] as Array)[1]["name"] == "FEST_BADGE_GOLD" and (fest["milestones"] as Array)[2]["name"] == "FEST_BADGE_DRAGON")
	_c("eşikler aynı (100 / 250 / 400) ve hedef 400", int((fest["milestones"] as Array)[0]["points"]) == 100
		and int((fest["milestones"] as Array)[2]["points"]) == 400 and int(fest["goal"]) == 400)
	var after: Dictionary = WeeklyEvent.view(_missions(AFTER_MON, 0, 0, 0), WeeklyEvent.default_block(), AFTER_MON)
	_c("festival sonrası: normal görünüme döner", not bool(after["festival"]) and after["title"] == "WEV_TITLE")


func _counting() -> void:
	print("-- fener sayımı")
	var block: Dictionary = WeeklyEvent.rollover(WeeklyEvent.default_block(), FEST_TUE)
	var applied: Dictionary = WeeklyEvent.apply_points(block, 260)
	var counts: Dictionary = WeeklyEvent.festival_counts(applied["block"])
	_c("festival haftasında Bronz + Gümüş → Kırmızı + Altın fener 1'er", int(counts[WeeklyEvent.BRONZE]) == 1
		and int(counts[WeeklyEvent.SILVER]) == 1 and int(counts[WeeklyEvent.GOLD]) == 0)
	_c("haftalık toplamlar da arttı (aynı rozet)", int(applied["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var again: Dictionary = WeeklyEvent.apply_points(applied["block"], 260)
	_c("idempotent: aynı hafta ikinci kez sayılmaz", WeeklyEvent.festival_counts(again["block"]) == counts)
	var week2: Dictionary = WeeklyEvent.rollover(again["block"], FEST_SUN2)
	var w2: Dictionary = WeeklyEvent.apply_points(week2, 400)
	var c2: Dictionary = WeeklyEvent.festival_counts(w2["block"])
	_c("2. festival haftası: Kırmızı 2, Altın 2, Ejder 1", int(c2[WeeklyEvent.BRONZE]) == 2 and int(c2[WeeklyEvent.SILVER]) == 2
		and int(c2[WeeklyEvent.GOLD]) == 1)
	var week3: Dictionary = WeeklyEvent.rollover(w2["block"], AFTER_MON)
	var w3: Dictionary = WeeklyEvent.apply_points(week3, 400)
	_c("festival sonrası rozetler fener SAYILMAZ, fenerler KALIR", WeeklyEvent.festival_counts(w3["block"]) == c2
		and int(w3["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.GOLD]) == 2)
	var normal: Dictionary = WeeklyEvent.apply_points(WeeklyEvent.rollover(WeeklyEvent.default_block(), BEFORE_WEEK_DAY), 400)
	var zero: Dictionary = WeeklyEvent.festival_counts(normal["block"])
	_c("festival öncesi hafta: fener yok", int(zero[WeeklyEvent.BRONZE]) == 0 and int(zero[WeeklyEvent.GOLD]) == 0)


func _compat() -> void:
	print("-- kayıt uyumu")
	var old: Dictionary = WeeklyEvent.default_block()
	old.erase(WeeklyEvent.KEY_FESTIVAL)
	old[WeeklyEvent.KEY_TOTALS] = {"bronze": 3, "silver": 1, "gold": 0}
	var clean: Dictionary = WeeklyEvent.sanitize(old)
	_c("eski dosya (festival anahtarı yok): toplamlar korunur, fener boş", int(clean[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 3
		and (clean[WeeklyEvent.KEY_FESTIVAL] as Dictionary).is_empty())
	var bad: Dictionary = WeeklyEvent.default_block()
	bad[WeeklyEvent.KEY_FESTIVAL] = {Festival.ID: {"bronze": "x", "silver": -5, "gold": 99999999}}
	var fixed: Dictionary = WeeklyEvent.festival_counts(bad)
	_c("bozuk fener değerleri güvenli (0 / 0 / tavan)", int(fixed[WeeklyEvent.BRONZE]) == 0 and int(fixed[WeeklyEvent.SILVER]) == 0
		and int(fixed[WeeklyEvent.GOLD]) == WeeklyEvent.TOTAL_CAP)
	var junk: Dictionary = WeeklyEvent.default_block()
	junk[WeeklyEvent.KEY_FESTIVAL] = "junk"
	_c("festival anahtarı sözlük değilse boş", (WeeklyEvent.sanitize(junk)[WeeklyEvent.KEY_FESTIVAL] as Dictionary).is_empty())


func _strings() -> void:
	print("-- metinler (7 dil)")
	var keys: Array[String] = [Festival.TITLE, Festival.HOME_LABEL, Festival.NOTE, Festival.PROFILE_LABEL,
		"FEST_BADGE_RED", "FEST_BADGE_GOLD", "FEST_BADGE_DRAGON"]
	var before: String = Localization.current()
	for lang: String in ["en", "tr", "es", "de", "fr", "it", "id"]:
		Localization.apply(lang, false)
		var ok: bool = true
		for key: String in keys:
			var text: String = Localization.t(key)
			if text.is_empty() or text == key:
				ok = false
		_c("%s: festival metinleri çevrilmiş" % lang, ok)
	Localization.apply(before, false)
