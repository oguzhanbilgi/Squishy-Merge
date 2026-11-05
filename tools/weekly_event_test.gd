extends Node
## Haftalık Etkinlik modeli (saf): puan türetme, eşik ulaşılabilirliği, çift ödül, hafta geçişi, saat oyunu, kayıt güvenliği, ekonomi yok.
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
	_settle()
	_clock()
	_reach()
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
		for key: String in ["WEV_TITLE", "WEV_HOME", "WEV_CHALLENGES", "WEV_POINTS", "WEV_LAST_DAY", "WEV_NOTE", "WEV_MERGES", "WEV_ROUNDS", "WEV_CLEARS",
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


func _settle() -> void:
	print("-- uzlaştırma: çift ödül ve hafta geçişi")
	var block: Dictionary = WeeklyEvent.default_block()
	var first: Dictionary = WeeklyEvent.settle(block, _missions(TUE, 120, 12, 5), TUE, "")
	_c("340 puan: Bronz + Gümüş", (first["new"] as Array).size() == 2 and bool(first["changed"]))
	var repeated: Dictionary = first
	var stable: bool = true
	for i in 10:
		repeated = WeeklyEvent.settle(repeated["block"], _missions(TUE, 120, 12, 5), TUE, "")
		stable = stable and not bool(repeated["changed"]) and (repeated["new"] as Array).is_empty()
	_c("on tekrar: değişiklik yok, ikinci ödül yok", stable)
	_c("toplam 1 kaldı", int(repeated["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	var won: Dictionary = WeeklyEvent.settle(repeated["block"], _missions(TUE, 120, 12, 5), TUE, TUE)
	_c("meydan okuma günü +20 işlendi", (won["block"][WeeklyEvent.KEY_DAYS] as Array) == [TUE])
	var won_again: Dictionary = WeeklyEvent.settle(won["block"], _missions(TUE, 120, 12, 5), TUE, TUE)
	_c("aynı gün ikinci kez sayılmaz", not bool(won_again["changed"]))
	var claimed: Dictionary = _missions(TUE, 120, 12, 5)
	claimed[Missions.KEY_WEEKLY_REWARDED] = ["weekly_merges", "weekly_rounds", "weekly_clears"]
	_c("görev ödülü alınınca puan düşmez", WeeklyEvent.points(claimed, won["block"]) == 360)
	_c("alınınca rozet tekrarlanmaz", not bool(WeeklyEvent.settle(won["block"], claimed, TUE, TUE)["changed"]))
	var closed: Dictionary = WeeklyEvent.settle(WeeklyEvent.default_block(), _missions(TUE, 120, 12, 5), NEXT_MON, TUE)
	_c("uygulama kapalıyken hafta geçti: eski haftanın rozetleri kaybolmaz", int(closed["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1
		and int(closed["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 1)
	_c("yeni hafta temiz başlar", closed["block"][WeeklyEvent.KEY_WEEK] == NEXT_MON and (closed["block"][WeeklyEvent.KEY_EARNED] as Array).is_empty()
		and (closed["block"][WeeklyEvent.KEY_DAYS] as Array).is_empty())
	_c("hafta başı görünüm 0 puan", int(WeeklyEvent.view(Missions.for_day(_missions(TUE, 120, 12, 5), NEXT_MON), closed["block"], NEXT_MON)["points"]) == 0)
	var new_week_win: Dictionary = WeeklyEvent.settle(WeeklyEvent.default_block(), _missions(TUE, 120, 12, 5), NEXT_MON, NEXT_MON)
	_c("eski görevler + yeni haftanın meydan okuması: gün yeni haftaya işlenir", (new_week_win["block"][WeeklyEvent.KEY_DAYS] as Array) == [NEXT_MON]
		and int(new_week_win["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 1)
	var old_day: Dictionary = WeeklyEvent.settle(closed["block"], Missions.fresh_state(NEXT_MON), NEXT_MON, TUE)
	_c("geçen haftanın meydan okuma günü bu haftaya işlenmez", not bool(old_day["changed"]))
	_c("görülmemiş rozet işaretlenir", (closed["block"][WeeklyEvent.KEY_UNSEEN] as Array).size() == 2)
	_c("pencere görülmüş yapar, toplamı değiştirmez", (WeeklyEvent.mark_seen(closed["block"])[WeeklyEvent.KEY_UNSEEN] as Array).is_empty()
		and int(WeeklyEvent.mark_seen(closed["block"])[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	_c("görülmemiş işaret hafta geçişinde kalır", (WeeklyEvent.rollover(closed["block"], "2026-11-16")[WeeklyEvent.KEY_UNSEEN] as Array).size() == 2)


func _clock() -> void:
	print("-- saat oyunu")
	var earned: Dictionary = WeeklyEvent.settle(WeeklyEvent.default_block(), _missions(NEXT_MON, 120, 12, 5), NEXT_MON, NEXT_MON)["block"]
	var back: Dictionary = WeeklyEvent.settle(earned, _missions(NEXT_MON, 120, 12, 5), TUE, TUE)
	_c("saat geri: hafta geri gelmez, ödül tekrarlanmaz", not bool(back["changed"]) and back["block"][WeeklyEvent.KEY_WEEK] == NEXT_MON)
	var forward: Dictionary = WeeklyEvent.settle(earned, _missions(NEXT_MON, 120, 12, 5), "2027-01-04", NEXT_MON)
	_c("saat ileri: boş hafta rozet üretmez", (forward["new"] as Array).is_empty()
		and int(forward["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1 and int(forward["block"][WeeklyEvent.KEY_TOTALS][WeeklyEvent.GOLD]) == 0)
	var returned: Dictionary = WeeklyEvent.settle(forward["block"], _missions("2027-01-04", 0, 0, 0), NEXT_MON, NEXT_MON)
	_c("ileri + geri: eski haftaya dönüp yeniden kazanılmaz", not bool(returned["changed"]) and (returned["new"] as Array).is_empty())
	var bad_day: Dictionary = WeeklyEvent.settle(earned, _missions(NEXT_MON, 120, 12, 5), "yok", "")
	_c("bozuk saat: hafta aynı, ödül yok", bad_day["block"][WeeklyEvent.KEY_WEEK] == NEXT_MON and (bad_day["new"] as Array).is_empty())


## Eşiklerin ulaşılabilirliği: gerçek `Missions.advance` + `settle` kurallarıyla oyuncu tipleri. Tur başına birleşme bot ölçümünden
## (bölüm 5: ~23, 8: ~80, 12: ~50); oyuncu tipleri tahmindir, gerçek veri gelince yeniden bakılır.
func _reach() -> void:
	print("-- eşik ulaşılabilirliği")
	_persona("yeni oyuncu, tek oturum (5 kısa tur, 5 bölüm)", 5, 12, 5, 0, [WeeklyEvent.BRONZE])
	_persona("çok hafif, 2 gün 2'şer tur + 1 meydan okuma", 4, 15, 2, 1, [WeeklyEvent.BRONZE])
	_persona("hafif, 3 gün 2'şer tur + 2 meydan okuma", 6, 20, 3, 2, [WeeklyEvent.BRONZE, WeeklyEvent.SILVER])
	_persona("düzenli, 5 gün 2'şer tur + 4 meydan okuma", 10, 20, 5, 4, [WeeklyEvent.BRONZE, WeeklyEvent.SILVER, WeeklyEvent.GOLD])
	_persona("yoğun, her gün 3 tur + 6 meydan okuma", 21, 30, 12, 6, [WeeklyEvent.BRONZE, WeeklyEvent.SILVER, WeeklyEvent.GOLD])
	_persona("meydan okumasız en çok: Altın en az 3 meydan okuma ister", 30, 40, 20, 0, [WeeklyEvent.BRONZE, WeeklyEvent.SILVER])
	_persona("yalnız meydan okuma, 5 gün", 0, 0, 0, 5, [WeeklyEvent.BRONZE])
	_persona("tek kısa oturum (1 tur + 1 meydan okuma): rozet yok", 1, 10, 1, 1, [])
	_c("Altın en çok puanın altında (480)", WeeklyEvent.goal_points() < WeeklyEvent.max_points())


func _persona(label: String, rounds: int, merges_each: int, clears: int, challenges: int, expected: Array) -> void:
	var state: Dictionary = Missions.fresh_state("2026-11-02")
	var block: Dictionary = WeeklyEvent.default_block()
	for i in rounds:
		state = Missions.advance(state, merges_each, 1, 1 if i < clears else 0)["state"]
		block = WeeklyEvent.settle(block, state, "2026-11-02", "")["block"]
	for i in challenges:
		var day: String = "2026-11-%02d" % (2 + i)
		block = WeeklyEvent.settle(block, state, day, day)["block"]
	var earned: Array = []
	for id: String in block[WeeklyEvent.KEY_EARNED]:
		earned.append(StringName(id))
	var score: int = WeeklyEvent.points(state, block)
	_c("%s = %d puan %s" % [label, score, str(earned)], earned == expected)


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
	# Yedek: sağlam dosya varken yazma önceki sağlam kopyayı `.bak` yapar.
	var bak: String = PATH + WeeklyEvent.BACKUP_SUFFIX
	var one: Dictionary = WeeklyEvent.apply_points(WeeklyEvent.default_block(), 100)["block"]
	var two: Dictionary = WeeklyEvent.apply_points(one, 250)["block"]
	WeeklyEvent.save_block(one, PATH)
	WeeklyEvent.save_block(one, PATH)
	WeeklyEvent.save_block(two, PATH)
	_c("yedek önceki kopya", FileAccess.file_exists(bak) and int(WeeklyEvent._read(bak)[WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 0)
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[weekly\nbozuk===")
	file.close()
	var healed: Dictionary = WeeklyEvent.load_block(PATH)
	_c("asıl bozuk: yedekten kurtarılır", int(healed[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	_c("asıl dosya onarıldı", not WeeklyEvent._read(PATH).is_empty())
	_c("onarım yedeği korur", not WeeklyEvent._read(bak).is_empty())
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[weekly\nbozuk===")
	file.close()
	WeeklyEvent.save_block(two, PATH)
	_c("bozuk asıl dosya sağlam yedeği ezmez", int(WeeklyEvent._read(bak)[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1
		and int(WeeklyEvent._read(PATH)[WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 1)
	DirAccess.remove_absolute(PATH)
	_c("asıl yok (yazma ortasında kesildi): yedekten", int(WeeklyEvent.load_block(PATH)[WeeklyEvent.KEY_TOTALS][WeeklyEvent.BRONZE]) == 1)
	DirAccess.remove_absolute(PATH)
	file = FileAccess.open(bak, FileAccess.WRITE)
	file.store_string("bozuk")
	file.close()
	_c("ikisi de bozuk / yok: varsayılan", WeeklyEvent.load_block(PATH) == WeeklyEvent.default_block())
	WeeklyEvent.save_block(two, PATH)
	_c("sonra yazılan okunur", int(WeeklyEvent.load_block(PATH)[WeeklyEvent.KEY_TOTALS][WeeklyEvent.SILVER]) == 1)
	for leftover: String in [PATH, bak, PATH + WeeklyEvent.TEMP_SUFFIX]:
		if FileAccess.file_exists(leftover):
			DirAccess.remove_absolute(leftover)
	DirAccess.remove_absolute(DIR)
