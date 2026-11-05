extends Node
## Haftalık Etkinlik modeli (izole prototip): puan türetme, hafta geçişi, saat geri, bozuk dosya, rozet monotonluğu, ekonomi yok.
##   godot --headless --audio-driver Dummy --path . res://tools/weekly_event_test.tscn

const DIR: String = "user://qa_weekly_event"
const PATH: String = DIR + "/weekly_event.cfg"
const TUE: String = "2026-11-03"
const SUN: String = "2026-11-08"
const NEXT_MON: String = "2026-11-09"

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
	_rules()
	_week()
	_files()
	_c("oyun kaydı ve Hamur aynı (etkinlik ekonomiye dokunmaz)", SaveManager.dough() == dough_before and SaveManager.data == data_before)
	var src: String = FileAccess.get_file_as_string("res://scripts/game/weekly_event.gd")
	_c("kaynak: SaveManager'a yazmaz, tier sabiti yok", not src.contains("SaveManager") and not src.contains("TierConfig"))
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _rules() -> void:
	print("-- puan ve rozet")
	var block: Dictionary = WeeklyEvent.default_block()
	block[WeeklyEvent.KEY_WEEK] = Missions.week_start(TUE)
	_c("üst sınır 480", WeeklyEvent.max_points() == 480)
	_c("sıfır", WeeklyEvent.points(_missions(TUE, 0, 0, 0), block) == 0)
	_c("birleşme + tur + bölüm", WeeklyEvent.points(_missions(TUE, 74, 6, 2), block) == 74 + 60 + 40)
	block[WeeklyEvent.KEY_DAYS] = [TUE]
	_c("meydan okuma günü +20", WeeklyEvent.points(_missions(TUE, 0, 0, 0), block) == 20)
	_c("aynı gün iki kez sayılmaz", (WeeklyEvent.add_challenge_day(block, TUE)[WeeklyEvent.KEY_DAYS] as Array).size() == 1)
	var applied: Dictionary = WeeklyEvent.apply_points(block, 99)
	_c("99: rozet yok", (applied["new"] as Array).is_empty())
	applied = WeeklyEvent.apply_points(block, 100)
	_c("100: Bronz", applied["new"] == [WeeklyEvent.BRONZE] and int(applied["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var again: Dictionary = WeeklyEvent.apply_points(applied["block"], 100)
	_c("idempotent: ikinci kez verilmez", (again["new"] as Array).is_empty()
		and int(again["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var all: Dictionary = WeeklyEvent.apply_points(WeeklyEvent.default_block(), 480)
	_c("480: üçü birden", (all["new"] as Array).size() == 3)
	var view: Dictionary = WeeklyEvent.view(_missions(TUE, 120, 12, 5), block, TUE)
	_c("görünüm: hedef 400, salı 6 gün", int(view["goal"]) == 400 and int(view["days_left"]) == 6)
	_c("görünüm: pazar son gün", WeeklyEvent.days_left(SUN) == 1)
	_c("görünüm saf: blok değişmedi", (block[WeeklyEvent.KEY_EARNED] as Array).is_empty())
	for locale: String in Localization.SUPPORTED:
		Localization.apply(locale, false)
		for key: String in ["WEV_TITLE", "WEV_POINTS", "WEV_LAST_DAY", "WEV_NOTE", "WEV_MERGES", "WEV_ROUNDS", "WEV_CLEARS",
				"WEV_BADGE_BRONZE", "WEV_BADGE_SILVER", "WEV_BADGE_GOLD"]:
			_c("%s %s" % [locale, key], Localization.t(key) != key)
		_c("%s gün sayısı" % locale, Localization.t("WEV_DAYS_LEFT", [3]).contains("3"))
	Localization.apply("en", false)


func _week() -> void:
	print("-- hafta sınırı ve saat")
	var block: Dictionary = WeeklyEvent.default_block()
	block[WeeklyEvent.KEY_WEEK] = Missions.week_start(TUE)
	block[WeeklyEvent.KEY_DAYS] = [TUE]
	block = WeeklyEvent.apply_points(block, 250)["block"]
	_c("hafta anahtarı pazartesi", block[WeeklyEvent.KEY_WEEK] == "2026-11-02")
	_c("aynı hafta (pazar): korunur", (WeeklyEvent.rollover(block, SUN)[WeeklyEvent.KEY_EARNED] as Array).size() == 2)
	var next: Dictionary = WeeklyEvent.rollover(block, NEXT_MON)
	_c("yeni hafta: hafta sıfır", next[WeeklyEvent.KEY_WEEK] == NEXT_MON and (next[WeeklyEvent.KEY_DAYS] as Array).is_empty()
		and (next[WeeklyEvent.KEY_EARNED] as Array).is_empty())
	_c("yeni hafta: kazanılan rozetler kalır", int(next[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1
		and int(next[WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 1)
	var back: Dictionary = WeeklyEvent.rollover(next, TUE)
	_c("saat geri: yeni haftada kalır", back[WeeklyEvent.KEY_WEEK] == NEXT_MON)
	_c("saat geri: eski gün yeni haftaya işlenmez", (WeeklyEvent.add_challenge_day(next, TUE)[WeeklyEvent.KEY_DAYS] as Array).is_empty())
	var again: Dictionary = WeeklyEvent.apply_points(next, 100)
	_c("yeni haftada yeniden kazanılır", int(again["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 2)
	_c("geçersiz gün: blok aynen", WeeklyEvent.rollover(next, "yok")[WeeklyEvent.KEY_WEEK] == NEXT_MON)


func _files() -> void:
	print("-- dosya güvenliği")
	DirAccess.make_dir_recursive_absolute(DIR)
	var block: Dictionary = WeeklyEvent.default_block()
	block[WeeklyEvent.KEY_WEEK] = "2026-11-02"
	block[WeeklyEvent.KEY_DAYS] = [TUE]
	block = WeeklyEvent.apply_points(block, 100)["block"]
	_c("yazıldı", WeeklyEvent.save_block(block, PATH))
	_c("geçici dosya kalmadı", not FileAccess.file_exists(PATH + ".tmp"))
	var loaded: Dictionary = WeeklyEvent.load_block(PATH)
	_c("okundu (hafta, gün, rozet)", loaded[WeeklyEvent.KEY_WEEK] == "2026-11-02" and loaded[WeeklyEvent.KEY_DAYS] == [TUE]
		and int(loaded[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[weekly\nbozuk===")
	file.close()
	_c("bozuk dosya: varsayılan", WeeklyEvent.load_block(PATH) == WeeklyEvent.default_block())
	_c("dosya yok: varsayılan", WeeklyEvent.load_block(DIR + "/yok.cfg") == WeeklyEvent.default_block())
	_c("bilinmeyen sürüm: varsayılan", WeeklyEvent.sanitize({WeeklyEvent.KEY_VERSION: 99, WeeklyEvent.KEY_WEEK: "2026-11-02"}) == WeeklyEvent.default_block())
	var dirty: Dictionary = WeeklyEvent.sanitize({WeeklyEvent.KEY_VERSION: 1, WeeklyEvent.KEY_WEEK: "2026-11-02",
		WeeklyEvent.KEY_DAYS: ["x", TUE, TUE, "2025-01-01"], WeeklyEvent.KEY_EARNED: ["elmas", "gold"],
		WeeklyEvent.KEY_TOTALS: {"gold": 999999, "bronze": "kötü"}})
	_c("kirli değerler düşer", dirty[WeeklyEvent.KEY_DAYS] == [TUE] and dirty[WeeklyEvent.KEY_EARNED] == ["gold"]
		and int(dirty[WeeklyEvent.KEY_TOTALS][WeeklyEvent.GOLD]) == WeeklyEvent.TOTAL_CAP
		and int(dirty[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 0)
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(DIR)
