class_name WeeklyEvent
extends RefCounted
## Haftalık Etkinlik (owner onayı 2026-11-05; GAME_DESIGN §5.13). Yeni sunucu yok, 8 tier aynen, Hamur / güç / XP / sandık /
## yıldız VERMEZ: ödül yalnız kozmetik rozet.
##
##   Hafta   Görevlerle AYNI hafta: pazartesi 00:00 – pazar 23:59 yerel takvim (`Missions.week_start(accepted_day)`).
##           Saat geri alınırsa kayıtlı haftanın gerisine düşmez; ileri almak yeni haftayı açar (görevlerle aynı kabul).
##   Puan    Mevcut sistemlerden TÜRER, ayrı sayaç yok: HAFTALIK görev ilerlemesi (birleşme ×1, tur ×10, bölüm ×20; görev
##           hedefinde tavanlı) + haftanın farklı günlerinde kazanılan MEYDAN OKUMA ×20. En çok 480.
##           Paylaşım puan VERMEZ (ödüllü paylaşım teşvik edilmez).
##   Rozet   100 Bronz · 250 Gümüş · 400 Altın. Alma düğmesi YOK: eşik geçildiği an kalıcı kazanılır, kaçırılamaz. Hafta başına
##           her eşik bir kez. `totals` = ömür boyu kazanım (Profil gösterir); hafta değişiminde sıfırlanmaz.
##   Dönem   `settle` önce KAYITLI görev haftasının puanını işler, sonra haftayı ilerletir: görev dönemi sıfırlanmadan önce
##           kazanılan rozet kaybolmaz (uygulama kapalıyken hafta geçse de).
##   Kayıt   `user://weekly_event.cfg` + `.bak` — oyun kaydı DEĞİL (kayıt dosyaları faturalandırma kaydıyla sabitli; TutorialHints /
##           ReviewPrompt deseni). Yazma: `.tmp` + yeniden adlandırma. Bozuk dosya → yedek → varsayılan; oyun kaydını ETKİLEMEZ.

const VERSION: int = 1
const STATE_PATH: String = "user://weekly_event.cfg"
const BACKUP_SUFFIX: String = ".bak"
const TEMP_SUFFIX: String = ".tmp"
const SECTION: String = "weekly"
const KEY_VERSION: String = "version"
const KEY_WEEK: String = "week_start"
const KEY_DAYS: String = "challenge_days"
const KEY_EARNED: String = "earned"
const KEY_TOTALS: String = "totals"
## Kazanılmış ama pencerede henüz görülmemiş rozetler (Ana Sayfa dikkat rozeti).
const KEY_UNSEEN: String = "unseen"
## vc10 (owner 2026-12-13, §5.13.1): festival haftalarında kazanılan rozetler, festival kimliği başına ({"lny2027": {bronze: n, ...}}).
## Ömür boyu; hafta değişiminde silinmez. Eski dosyada yoksa boş (VERSION aynı — geriye uyumlu).
const KEY_FESTIVAL: String = "festival"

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

## Testler kendi klasörüne yönlendirir.
static var state_path: String = STATE_PATH


static func max_points() -> int:
	return _capped(&"weekly_merges") * MERGE_POINTS + _capped(&"weekly_rounds") * ROUND_POINTS \
		+ _capped(&"weekly_clears") * CLEAR_POINTS + CHALLENGE_DAYS_MAX * CHALLENGE_POINTS


static func goal_points() -> int:
	return int(MILESTONES[MILESTONES.size() - 1]["points"])


static func _capped(id: StringName) -> int:
	return Missions.target_of(id)


# --- Kayıt bloğu (SAF) -----------------------------------------------------------------------

static func default_block() -> Dictionary:
	return {KEY_VERSION: VERSION, KEY_WEEK: "", KEY_DAYS: [], KEY_EARNED: [], KEY_TOTALS: {BRONZE: 0, SILVER: 0, GOLD: 0}, KEY_UNSEEN: [],
		KEY_FESTIVAL: {}}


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
	out[KEY_EARNED] = _known_ids(src.get(KEY_EARNED))
	out[KEY_UNSEEN] = _known_ids(src.get(KEY_UNSEEN))
	if src.get(KEY_TOTALS) is Dictionary:
		for entry: Dictionary in MILESTONES:
			var value: Variant = (src[KEY_TOTALS] as Dictionary).get(String(entry["id"]), (src[KEY_TOTALS] as Dictionary).get(entry["id"], 0))
			if typeof(value) == TYPE_INT:
				out[KEY_TOTALS][entry["id"]] = clampi(value, 0, TOTAL_CAP)
	if src.get(KEY_FESTIVAL) is Dictionary:
		var fest: Dictionary = src[KEY_FESTIVAL]
		var fest_raw: Variant = fest.get(Festival.ID)
		if fest_raw is Dictionary:
			var counts: Dictionary = {}
			for entry: Dictionary in MILESTONES:
				var value: Variant = (fest_raw as Dictionary).get(String(entry["id"]), (fest_raw as Dictionary).get(entry["id"], 0))
				counts[entry["id"]] = clampi(value, 0, TOTAL_CAP) if typeof(value) == TYPE_INT else 0
			out[KEY_FESTIVAL][Festival.ID] = counts
	return out


## Festival rozet sayıları ({bronze, silver, gold} → int); hiç yoksa sıfırlar — SAF.
static func festival_counts(block: Dictionary) -> Dictionary:
	var counts: Dictionary = {BRONZE: 0, SILVER: 0, GOLD: 0}
	var fest: Variant = (sanitize(block)[KEY_FESTIVAL] as Dictionary).get(Festival.ID)
	if fest is Dictionary:
		for id: StringName in counts.keys():
			counts[id] = int((fest as Dictionary).get(id, 0))
	return counts


## Bilinen rozet id'leri, eşik sırasıyla, yinelenmeden (metin).
static func _known_ids(raw: Variant) -> Array:
	var ids: Array = []
	if raw is Array:
		for entry: Dictionary in MILESTONES:
			if (raw as Array).has(String(entry["id"])) or (raw as Array).has(entry["id"]):
				ids.append(String(entry["id"]))
	return ids


## Bloğu kabul edilen günün haftasına getirir — SAF. Yeni hafta: meydan okuma günleri + hafta rozetleri sıfırlanır, toplam
## rozetler ve görülmemiş işaretleri KALIR. Eski gün (saat geri): blok aynen. Geçersiz gün: blok aynen.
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
			if not (out[KEY_UNSEEN] as Array).has(id):
				(out[KEY_UNSEEN] as Array).append(id)
			out[KEY_TOTALS][entry["id"]] = mini(int(out[KEY_TOTALS][entry["id"]]) + 1, TOTAL_CAP)
			if Festival.is_festival_week(String(out[KEY_WEEK])):
				var fest: Dictionary = (out[KEY_FESTIVAL] as Dictionary).get(Festival.ID, {BRONZE: 0, SILVER: 0, GOLD: 0})
				fest[entry["id"]] = mini(int(fest.get(entry["id"], 0)) + 1, TOTAL_CAP)
				out[KEY_FESTIVAL][Festival.ID] = fest
			fresh.append(entry["id"])
	return {"block": out, "new": fresh}


## Meydan okuma başarısı: o gün bu haftanınsa haftaya bir kez işlenir — SAF.
static func add_challenge_day(block: Dictionary, day_key: String) -> Dictionary:
	var out: Dictionary = rollover(block, day_key)
	if Missions.is_day_key(day_key) and Missions.week_start(day_key) == String(out[KEY_WEEK]) and not (out[KEY_DAYS] as Array).has(day_key):
		(out[KEY_DAYS] as Array).append(day_key)
	return out


## Tek uzlaştırma noktası — SAF, idempotent; aynı girdiyle ikinci çağrı hiçbir şey değiştirmez. Sıra önemli:
##   1. KAYITLI görev haftası (dönem henüz sıfırlanmadıysa eski hafta): o haftanın meydan okuma günü ve puanı işlenir.
##   2. Hafta kabul edilen güne ilerler; bu haftanın meydan okuma günü işlenir; bu haftanın puanı işlenir.
## `raw_missions`: kayıttaki `missions` (ham), `accepted`: `Missions.accepted_day()`, `challenge_day`: son kazanılan meydan okuma
## günü (Main verir). Döner: {block, new: Array[StringName], changed: bool}.
static func settle(block: Dictionary, raw_missions: Variant, accepted: String, challenge_day: String) -> Dictionary:
	var before: Dictionary = sanitize(block)
	var out: Dictionary = before.duplicate(true)
	var fresh: Array[StringName] = []
	var stored: Dictionary = Missions.sanitize(raw_missions)
	var stored_week: String = String(stored.get(Missions.KEY_WEEK, ""))
	if Missions.is_day_key(stored_week):
		out = rollover(out, stored_week)
		if String(out[KEY_WEEK]) == stored_week:
			if Missions.week_start(challenge_day) == stored_week:
				out = add_challenge_day(out, challenge_day)
			var applied: Dictionary = apply_points(out, points(stored, out))
			out = applied["block"]
			fresh.append_array(applied["new"])
	out = rollover(out, accepted)
	if Missions.is_day_key(challenge_day) and Missions.week_start(challenge_day) == String(out[KEY_WEEK]):
		out = add_challenge_day(out, challenge_day)
	var current_state: Dictionary = Missions.for_day(raw_missions, accepted)
	if String(current_state.get(Missions.KEY_WEEK, "")) == String(out[KEY_WEEK]):
		var again: Dictionary = apply_points(out, points(current_state, out))
		out = again["block"]
		fresh.append_array(again["new"])
	return {"block": out, "new": fresh, "changed": out != before}


## Pencere açıldı: görülmemiş rozetler görüldü — SAF.
static func mark_seen(block: Dictionary) -> Dictionary:
	var out: Dictionary = sanitize(block)
	out[KEY_UNSEEN] = []
	return out


## Haftanın bitimine kalan takvim günü, bugün dahil (pazartesi 7 … pazar 1). Geçersiz gün 0.
static func days_left(day_key: String) -> int:
	var index: int = DailyChallenge.weekday_index(day_key)
	return DAYS_PER_WEEK - index if index >= 0 else 0


## Ekran görünümü — SAF: {points, goal, days_left, unseen, milestones[{id, name, points, earned, total, fresh}], sources[...],
## festival (bool), title, note, home}. vc10: festival haftasında başlık / not / madalyon etiketi / rozet adları festival metinleri.
static func view(mission_state: Dictionary, block: Dictionary, day_key: String) -> Dictionary:
	var current: Dictionary = rollover(block, day_key)
	var score: int = points(mission_state, current)
	var applied: Dictionary = apply_points(current, score)
	var settled: Dictionary = applied["block"]
	var festival: bool = Festival.is_festival_week(String(settled[KEY_WEEK]))
	var rows: Array[Dictionary] = []
	for entry: Dictionary in MILESTONES:
		rows.append({"id": entry["id"], "name": Festival.badge_name(entry["id"]) if festival else entry["name"], "points": entry["points"],
			"earned": (settled[KEY_EARNED] as Array).has(String(entry["id"])),
			"total": int(settled[KEY_TOTALS][entry["id"]]),
			"fresh": (settled[KEY_UNSEEN] as Array).has(String(entry["id"]))})
	return {
		"points": score,
		"goal": goal_points(),
		"days_left": days_left(day_key),
		"unseen": (settled[KEY_UNSEEN] as Array).size(),
		"festival": festival,
		"title": Festival.TITLE if festival else "WEV_TITLE",
		"note": Festival.NOTE if festival else "WEV_NOTE",
		"home": Festival.HOME_LABEL if festival else "WEV_HOME",
		"milestones": rows,
		"sources": [
			_source("WEV_MERGES", "goal", Missions.progress_of(mission_state, &"weekly_merges"), _capped(&"weekly_merges"), MERGE_POINTS),
			_source("WEV_ROUNDS", "refresh", Missions.progress_of(mission_state, &"weekly_rounds"), _capped(&"weekly_rounds"), ROUND_POINTS),
			_source("WEV_CLEARS", "map", Missions.progress_of(mission_state, &"weekly_clears"), _capped(&"weekly_clears"), CLEAR_POINTS),
			_source("WEV_CHALLENGES", "target", (settled[KEY_DAYS] as Array).size(), CHALLENGE_DAYS_MAX, CHALLENGE_POINTS),
		],
	}


static func _source(title: String, icon: String, value: int, cap: int, each: int) -> Dictionary:
	return {"title": title, "icon": icon, "value": mini(value, cap), "cap": cap, "each": each}


# --- Dosya -----------------------------------------------------------------------------------

## Kayıtlı blok; asıl dosya yok / bozuk → yedek; o da yoksa varsayılan (oyun kaydına dokunmaz).
static func load_block(path: String = "") -> Dictionary:
	var target: String = path if not path.is_empty() else state_path
	var raw: Dictionary = _read(target)
	if not raw.is_empty():
		return sanitize(raw)
	raw = _read(target + BACKUP_SUFFIX)
	if raw.is_empty():
		return default_block()
	# Asıl dosya yedekten onarılır (yedeğe dokunulmaz): bozuk dosya her okumada yeniden denenmesin.
	var clean: Dictionary = sanitize(raw)
	_write(clean, target)
	return clean


static func _read(path: String) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section(SECTION):
		return {}
	var raw: Dictionary = {}
	for key: String in [KEY_VERSION, KEY_WEEK, KEY_DAYS, KEY_EARNED, KEY_TOTALS, KEY_UNSEEN]:
		raw[key] = file.get_value(SECTION, key, null)
	return raw


## `.tmp` yazılır; eski dosya `.bak` olur; `.tmp` asıl ada taşınır. Hangi adımda kesilirse kesilsin okunabilir bir kopya kalır.
## Dönüş: kalıcı oldu mu.
static func save_block(block: Dictionary, path: String = "") -> bool:
	var target: String = path if not path.is_empty() else state_path
	var backup: String = target + BACKUP_SUFFIX
	# Yalnız sağlam dosya yedeğe geçer: bozuk asıl dosya sağlam yedeği ezmez.
	if FileAccess.file_exists(target) and not _read(target).is_empty():
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		DirAccess.rename_absolute(target, backup)
	return _write(sanitize(block), target)


static func _write(clean: Dictionary, target: String) -> bool:
	var file := ConfigFile.new()
	for key: String in clean:
		file.set_value(SECTION, key, clean[key])
	var temp: String = target + TEMP_SUFFIX
	if file.save(temp) != OK:
		return false
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	return DirAccess.rename_absolute(temp, target) == OK
