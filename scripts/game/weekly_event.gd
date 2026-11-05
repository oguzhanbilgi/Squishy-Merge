class_name WeeklyEvent
extends RefCounted
## Haftalık Etkinlik (owner kararı 2026-11-05 — İZOLE PROTOTİP: Main'e / Ana Sayfa'ya BAĞLI DEĞİL). Yeni sunucu yok, 8 tier
## aynen, Hamur / güç / XP / sandık VERMEZ: ödül yalnız kozmetik rozet.
##
##   Hafta   Görevlerle AYNI hafta: pazartesi 00:00 – pazar 23:59 yerel takvim (`Missions.week_start(accepted_day)`).
##           Saat geri alınırsa kayıtlı haftanın gerisine düşmez; ileri almak yeni haftayı açar (görevlerle aynı kabul).
##   Puan    Mevcut sistemlerden TÜRER, ayrı sayaç yok: HAFTALIK görev ilerlemesi (birleşme ×1, tur ×10, bölüm ×20; görev
##           hedefinde tavanlı) + haftanın farklı günlerinde kazanılan MEYDAN OKUMA ×20. En çok 480.
##           Paylaşım puan VERMEZ (ödüllü paylaşım teşvik edilmez).
##   Rozet   100 Bronz · 250 Gümüş · 400 Altın. Alma düğmesi YOK: eşik geçildiği an (round sonu / meydan okuma başarısı /
##           pencere açılışı — `observe`) kalıcı kazanılır, kaçırılamaz. Hafta başına her eşik bir kez.
##   Kayıt   `user://weekly_event.cfg` — oyun kaydı DEĞİL (kayıt dosyaları faturalandırma kaydıyla sabitli; TutorialHints /
##           ReviewPrompt deseni). Yazma: `.tmp` + yeniden adlandırma. Bozuk dosya → varsayılan; oyun kaydını ETKİLEMEZ.

const VERSION: int = 1
const STATE_PATH: String = "user://weekly_event.cfg"
const SECTION: String = "weekly"
const KEY_VERSION: String = "version"
const KEY_WEEK: String = "week_start"
const KEY_DAYS: String = "challenge_days"
const KEY_EARNED: String = "earned"
const KEY_TOTALS: String = "totals"

const MERGE_POINTS: int = 1
const ROUND_POINTS: int = 10
const CLEAR_POINTS: int = 20
const CHALLENGE_POINTS: int = 20
const CHALLENGE_DAYS_MAX: int = 7

const BRONZE: StringName = &"bronze"
const SILVER: StringName = &"silver"
const GOLD: StringName = &"gold"
## Eşikler (artan). Rozet adı `name` çeviri anahtarı.
const MILESTONES: Array[Dictionary] = [
	{"id": BRONZE, "points": 100, "name": "WEV_BADGE_BRONZE"},
	{"id": SILVER, "points": 250, "name": "WEV_BADGE_SILVER"},
	{"id": GOLD, "points": 400, "name": "WEV_BADGE_GOLD"},
]
## Toplam sayaç tavanı (bozuk dosya uçuk değer üretmesin): 52 hafta × 100 yıl.
const TOTAL_CAP: int = 5200
const DAYS_PER_WEEK: int = 7


static func max_points() -> int:
	return _capped(&"weekly_merges") * MERGE_POINTS + _capped(&"weekly_rounds") * ROUND_POINTS \
		+ _capped(&"weekly_clears") * CLEAR_POINTS + CHALLENGE_DAYS_MAX * CHALLENGE_POINTS


static func _capped(id: StringName) -> int:
	return Missions.target_of(id)


# --- Kayıt bloğu (SAF) -----------------------------------------------------------------------

static func default_block() -> Dictionary:
	return {KEY_VERSION: VERSION, KEY_WEEK: "", KEY_DAYS: [], KEY_EARNED: [], KEY_TOTALS: {BRONZE: 0, SILVER: 0, GOLD: 0}}


## Ham bloğu güvenli biçime indirir: bilinmeyen sürüm / sözlük değil → varsayılan; geçersiz gün / id / sayı düşer.
static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = default_block()
	if not raw is Dictionary:
		return out
	var src: Dictionary = raw
	if typeof(src.get(KEY_VERSION)) != TYPE_INT or int(src.get(KEY_VERSION)) != VERSION:
		return out
	if Missions.is_day_key(src.get(KEY_WEEK)):
		out[KEY_WEEK] = String(src[KEY_WEEK])
	var days: Array = []
	if src.get(KEY_DAYS) is Array:
		for day: Variant in (src[KEY_DAYS] as Array).slice(0, CHALLENGE_DAYS_MAX * 2):
			if Missions.is_day_key(day) and Missions.week_start(String(day)) == out[KEY_WEEK] and not days.has(String(day)):
				days.append(String(day))
	out[KEY_DAYS] = days
	var earned: Array = []
	if src.get(KEY_EARNED) is Array:
		for entry: Dictionary in MILESTONES:
			if (src[KEY_EARNED] as Array).has(String(entry["id"])) or (src[KEY_EARNED] as Array).has(entry["id"]):
				earned.append(String(entry["id"]))
	out[KEY_EARNED] = earned
	if src.get(KEY_TOTALS) is Dictionary:
		for entry: Dictionary in MILESTONES:
			var value: Variant = (src[KEY_TOTALS] as Dictionary).get(String(entry["id"]), (src[KEY_TOTALS] as Dictionary).get(entry["id"], 0))
			if typeof(value) == TYPE_INT:
				out[KEY_TOTALS][entry["id"]] = clampi(value, 0, TOTAL_CAP)
	return out


## Bloğu kabul edilen günün haftasına getirir — SAF. Yeni hafta: meydan okuma günleri + hafta rozetleri sıfırlanır, toplam
## rozetler KALIR. Eski gün (saat geri): blok aynen. Geçersiz gün: blok aynen.
static func rollover(block: Dictionary, day_key: String) -> Dictionary:
	var out: Dictionary = sanitize(block)
	var week: String = Missions.week_start(day_key)
	if week.is_empty() or week <= String(out[KEY_WEEK]):
		return out
	out[KEY_WEEK] = week
	out[KEY_DAYS] = []
	out[KEY_EARNED] = []
	return out


## Haftanın puanı — SAF. `mission_state`: `Missions.current()` biçimi (yalnız OKUNUR; görev hedefinde tavanlı).
static func points(mission_state: Dictionary, block: Dictionary) -> int:
	var days: int = mini((block.get(KEY_DAYS, []) as Array).size(), CHALLENGE_DAYS_MAX)
	return mini(Missions.progress_of(mission_state, &"weekly_merges"), _capped(&"weekly_merges")) * MERGE_POINTS \
		+ mini(Missions.progress_of(mission_state, &"weekly_rounds"), _capped(&"weekly_rounds")) * ROUND_POINTS \
		+ mini(Missions.progress_of(mission_state, &"weekly_clears"), _capped(&"weekly_clears")) * CLEAR_POINTS \
		+ days * CHALLENGE_POINTS


## Puana göre kazanılan rozetleri işler — SAF, idempotent, monoton. Döner: {block, new: Array[StringName]}.
static func apply_points(block: Dictionary, score: int) -> Dictionary:
	var out: Dictionary = sanitize(block)
	var fresh: Array[StringName] = []
	for entry: Dictionary in MILESTONES:
		var id: String = String(entry["id"])
		if score >= int(entry["points"]) and not (out[KEY_EARNED] as Array).has(id):
			(out[KEY_EARNED] as Array).append(id)
			out[KEY_TOTALS][entry["id"]] = mini(int(out[KEY_TOTALS][entry["id"]]) + 1, TOTAL_CAP)
			fresh.append(entry["id"])
	return {"block": out, "new": fresh}


## Meydan okuma başarısı: o gün bu haftanınsa haftaya bir kez işlenir — SAF.
static func add_challenge_day(block: Dictionary, day_key: String) -> Dictionary:
	var out: Dictionary = rollover(block, day_key)
	if Missions.week_start(day_key) == String(out[KEY_WEEK]) and not (out[KEY_DAYS] as Array).has(day_key):
		(out[KEY_DAYS] as Array).append(day_key)
	return out


## Haftanın bitimine kalan takvim günü, bugün dahil (pazartesi 7 … pazar 1). Geçersiz gün 0.
static func days_left(day_key: String) -> int:
	var index: int = DailyChallenge.weekday_index(day_key)
	return DAYS_PER_WEEK - index if index >= 0 else 0


## Ekran görünümü — SAF: {points, max, days_left, milestones[{id, name, points, earned, total}], sources[...]}.
static func view(mission_state: Dictionary, block: Dictionary, day_key: String) -> Dictionary:
	var current: Dictionary = rollover(block, day_key)
	var score: int = points(mission_state, current)
	var applied: Dictionary = apply_points(current, score)
	var settled: Dictionary = applied["block"]
	var rows: Array[Dictionary] = []
	for entry: Dictionary in MILESTONES:
		rows.append({"id": entry["id"], "name": entry["name"], "points": entry["points"],
			"earned": (settled[KEY_EARNED] as Array).has(String(entry["id"])),
			"total": int(settled[KEY_TOTALS][entry["id"]])})
	return {
		"points": score,
		"goal": int(MILESTONES[MILESTONES.size() - 1]["points"]),
		"days_left": days_left(day_key),
		"milestones": rows,
		"sources": [
			_source("WEV_MERGES", "goal", Missions.progress_of(mission_state, &"weekly_merges"), _capped(&"weekly_merges"), MERGE_POINTS),
			_source("WEV_ROUNDS", "refresh", Missions.progress_of(mission_state, &"weekly_rounds"), _capped(&"weekly_rounds"), ROUND_POINTS),
			_source("WEV_CLEARS", "map", Missions.progress_of(mission_state, &"weekly_clears"), _capped(&"weekly_clears"), CLEAR_POINTS),
			_source("CHAL_TITLE", "target", (settled[KEY_DAYS] as Array).size(), CHALLENGE_DAYS_MAX, CHALLENGE_POINTS),
		],
	}


static func _source(title: String, icon: String, value: int, cap: int, each: int) -> Dictionary:
	return {"title": title, "icon": icon, "value": mini(value, cap), "cap": cap, "each": each}


# --- Dosya -----------------------------------------------------------------------------------

## Kayıtlı blok; dosya yok / bozuk → varsayılan (oyun kaydına dokunmaz).
static func load_block(path: String = STATE_PATH) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return default_block()
	var raw: Dictionary = {}
	for key: String in [KEY_VERSION, KEY_WEEK, KEY_DAYS, KEY_EARNED, KEY_TOTALS]:
		raw[key] = file.get_value(SECTION, key, null)
	return sanitize(raw)


## `.tmp` yazılır, sonra asıl ada taşınır: yarım dosya kalmaz. Dönüş: kalıcı oldu mu.
static func save_block(block: Dictionary, path: String = STATE_PATH) -> bool:
	var clean: Dictionary = sanitize(block)
	var file := ConfigFile.new()
	for key: String in clean:
		file.set_value(SECTION, key, clean[key])
	var temp: String = path + ".tmp"
	if file.save(temp) != OK:
		return false
	return DirAccess.rename_absolute(temp, path) == OK
