extends Node
## Analitik (owner kararı 2026-10-28, GAME_DESIGN §5.12) — kısa headless test, sahte analitik arka ucu +
## gerçek MonetizationManager (FakeAdBackend). Kayda dokunmaz (yönetici ve Analytics kayıt yazmaz).
##   A: eklenti yok / yapılandırma yok -> sessiz no-op
##   B: UNKNOWN (yaş sorulmadı) / UNDER_13 -> SDK'ya hiç olay yok, toplama açılmaz
##   C: TEEN / ADULT + UMP bitmeden olay yok; NOT_EEA izin -> toplama + bekleyenler gönderilir
##   D: EEA: TCF Purpose 1 rızası -> izinli; yoksa / rıza formu hatası -> toplama KAPALI
##   E: oturum ortasında 13 altı -> toplama kapanır
##   F: yük: yalnız izinli anahtarlar, yasak anahtar / değer yok (gün, yaş, doğum, reklam kimliği, skor değeri)
##   G: kaynak sözleşmesi (Main kancaları, export eklentisi manifest bayrakları, AAR'lar, yapılandırma ayrıştırma)

const FORBIDDEN_KEY_PARTS: Array[String] = ["birth", "age", "band", "day", "date", "ad_id", "aaid", "advert", "user",
	"email", "device", "t_msec", "dough", "code", "message"]

var _fails: int = 0
var _checks: int = 0


class FakeAnalytics extends RefCounted:
	var configured: bool = true
	var tcf: Dictionary = {"gdpr_applies": -1, "purpose1": -1}
	var collection: bool = false
	var consent_granted: bool = false
	var events: Array[Dictionary] = []
	var init_calls: int = 0
	var collection_calls: Array[bool] = []

	func initialize(_options: Dictionary) -> bool:
		init_calls += 1
		return configured

	func set_collection_enabled(enabled: bool) -> void:
		collection = enabled
		collection_calls.append(enabled)

	func set_consent(granted: bool) -> void:
		consent_granted = granted

	func log_event(name: String, params: Dictionary) -> void:
		events.append({"name": name, "params": params.duplicate()})

	func get_tcf_consent() -> Dictionary:
		return tcf.duplicate()


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	await get_tree().process_frame
	MonetizationManager.time_scale = 0.05
	await _a_noop()
	await _b_closed_bands()
	await _c_not_eea()
	await _d_eea()
	await _e_band_change()
	await _f_payload()
	_g_sources()
	MonetizationManager.time_scale = 1.0
	UiKit.set_banner_slot(0.0)
	print("=== SONUC: %d/%d kontrol, %d kaldi ===" % [_checks - _fails, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _settle(frames: int = 2) -> void:
	for i in maxi(frames, 1):
		await get_tree().process_frame


func _manager(fake: FakeAdBackend, band: int) -> MonetizationManager:
	var m: MonetizationManager = MonetizationManager.create(fake, AdConfig.test_defaults())
	m.set_onboarding_completed(true)
	if band != AgeGate.Band.UNKNOWN:
		m.set_age_band(band)
	add_child(m)
	m.set_process(false)
	await _settle(1)
	return m


func _analytics(ads: Node, backend: FakeAnalytics) -> Analytics:
	var a := Analytics.new()
	if backend != null:
		a.use_backend(backend)
	a.setup(ads)
	add_child(a)
	await _settle(1)
	return a


func _free(nodes: Array) -> void:
	for n: Node in nodes:
		if n != null and is_instance_valid(n):
			n.queue_free()
	await _settle(2)
	UiKit.set_banner_slot(0.0)


## Oyunun olay kaynaklarının hepsini bir kez tetikler (Main kancaları + reklam / günlük / tutorial dikişleri).
func _fire_all(a: Analytics) -> void:
	var level := LevelData.new()
	level.level_number = 3
	a.level_start(level)
	a.round_end(level, true, 1234)
	var endless := LevelData.new()
	endless.is_endless = true
	a.round_end(endless, false, 7777)
	a.daily_challenge_end(false)
	TutorialEvents.emit(&"tutorial_completed", {"day_key": "2026-10-28", "source": "tutorial", "elapsed_ms": 5})
	AdEvents.emit(&"daily_free_chest_claimed", {"day_key": "2026-10-28", "dough": 40})
	AdEvents.emit(&"daily_ad_chest_earned", {"day_key": "2026-10-28", "dough": 40, "skin": "x", "rarity": "rare"})
	AdEvents.emit(&"daily_dough_earned", {"day_key": "2026-10-28", "dough": 150})
	AdEvents.emit(&"rewarded_impression", {"placement": "revive", "ad_id": "ca-app-pub-test/123", "power": ""})
	AdEvents.emit(&"interstitial_impression", {"ad_id": "ca-app-pub-test/456", "natural_break": "round_finish",
		"active_elapsed_sec": 301.0})


# --- A ----------------------------------------------------------------------------------

func _a_noop() -> void:
	print("-- A: eklenti / yapılandırma yok -> no-op")
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	var m: MonetizationManager = await _manager(fake, AgeGate.Band.ADULT)
	var desktop: Analytics = await _analytics(m, null)
	_fire_all(desktop)
	_c("masaüstü (singleton yok): kullanılamaz, karar OFF, olaylar sessizce düşer",
		not desktop.is_available() and desktop.decision() == Analytics.Decision.OFF and desktop.pending_count() == 0)
	var unconfigured := FakeAnalytics.new()
	unconfigured.configured = false
	var a: Analytics = await _analytics(m, unconfigured)
	fake.complete_consent_update(true)
	fake.complete_init()
	await _settle(1)
	_fire_all(a)
	_c("Firebase yapılandırılmamış (initialize false): olay yok, toplama hiç açılmadı, bekleyen yok",
		unconfigured.init_calls == 1 and unconfigured.events.is_empty() and unconfigured.collection_calls.is_empty()
		and a.pending_count() == 0)
	await _free([desktop, a, m])


# --- B ----------------------------------------------------------------------------------

func _b_closed_bands() -> void:
	print("-- B: UNKNOWN / UNDER_13 -> olay yok")
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	var m: MonetizationManager = await _manager(fake, AgeGate.Band.UNKNOWN)
	var backend := FakeAnalytics.new()
	var a: Analytics = await _analytics(m, backend)
	for i in 3:
		_fire_all(a)
	_c("UNKNOWN: karar PENDING, SDK'ya HİÇ olay yok, toplama açılmadı",
		a.decision() == Analytics.Decision.PENDING and backend.events.is_empty() and not backend.collection
		and not backend.consent_granted)
	_c("UNKNOWN: bekleyenler yalnız bellekte ve sınırlı (%d <= %d)" % [a.pending_count(), Analytics.PENDING_LIMIT],
		a.pending_count() == Analytics.PENDING_LIMIT)
	m.set_age_band(AgeGate.Band.UNDER_13)
	a.refresh()
	_fire_all(a)
	_c("UNDER_13: karar DENIED, olay yok, bekleyenler silindi, toplama kapalı",
		a.decision() == Analytics.Decision.DENIED and backend.events.is_empty() and a.pending_count() == 0
		and not backend.collection)
	await _free([a, m])


# --- C ----------------------------------------------------------------------------------

func _c_not_eea() -> void:
	print("-- C: 13+ bant, UMP bitmeden olay yok; NOT_EEA -> izin")
	for band in [AgeGate.Band.TEEN, AgeGate.Band.ADULT]:
		var name: String = AgeGate.band_name(band)
		var fake := FakeAdBackend.new()
		fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
		var m: MonetizationManager = await _manager(fake, band)
		var backend := FakeAnalytics.new()
		var a: Analytics = await _analytics(m, backend)
		a.log_event("tutorial_complete")
		_c("%s: UMP sürerken (CONSENT_CHECKING) olay SDK'ya gitmedi, toplama kapalı, 1 bekleyen" % name,
			m.ads_state() == MonetizationManager.AdsState.CONSENT_CHECKING and backend.events.is_empty()
			and not backend.collection and a.pending_count() == 1)
		fake.complete_consent_update(true)
		await _settle(1)
		_c("%s + NOT_EEA: UMP izin verdi -> toplama AÇIK, analytics_storage GRANTED, bekleyen gönderildi" % name,
			a.applied_decision() == Analytics.Decision.GRANTED and backend.collection and backend.consent_granted
			and backend.events.size() == 1 and backend.events[0]["name"] == "tutorial_complete" and a.pending_count() == 0)
		_fire_all(a)
		_c("%s: izinden sonra 10 olayın hepsi gönderildi" % name, backend.events.size() == 11)
		await _free([a, m])


# --- D ----------------------------------------------------------------------------------

func _d_eea() -> void:
	print("-- D: EEA -> analytics_storage UMP / TCF sonucuna bağlı")
	for purpose in [1, 0, -1]:
		var fake := FakeAdBackend.new()
		fake.status = AdBackend.ConsentStatus.REQUIRED
		fake.form_available = true
		var m: MonetizationManager = await _manager(fake, AgeGate.Band.ADULT)
		var backend := FakeAnalytics.new()
		backend.tcf = {"gdpr_applies": 1, "purpose1": purpose}
		var a: Analytics = await _analytics(m, backend)
		fake.complete_consent_update(true)
		fake.complete_form_load(true)
		_fire_all(a)
		var before: bool = backend.events.is_empty() and not backend.collection
		fake.dismiss_form(AdBackend.ConsentStatus.OBTAINED)
		await _settle(1)
		_fire_all(a)
		if purpose == 1:
			_c("EEA, form açıkken olay yok; rıza (TCF Purpose 1 = 1) -> toplama AÇIK, bekleyenler + yeniler gönderildi",
				before and backend.collection and backend.consent_granted and backend.events.size() == 20)
		else:
			_c("EEA, TCF Purpose 1 = %d (reddedildi / yok): reklam izinli olsa da toplama KAPALI, olay yok" % purpose,
				before and m.ads_allowed() and a.decision() == Analytics.Decision.DENIED and not backend.collection
				and not backend.consent_granted and backend.events.is_empty() and a.pending_count() == 0)
		await _free([a, m])
	# Rıza formu hatası -> ADS_NOT_ALLOWED -> kapalı.
	var denied := FakeAdBackend.new()
	denied.status = AdBackend.ConsentStatus.REQUIRED
	denied.form_available = true
	var m2: MonetizationManager = await _manager(denied, AgeGate.Band.TEEN)
	var backend2 := FakeAnalytics.new()
	backend2.tcf = {"gdpr_applies": 1, "purpose1": 1}
	var a2: Analytics = await _analytics(m2, backend2)
	denied.complete_consent_update(true)
	denied.complete_form_load(true)
	denied.dismiss_form(-1, 4, "form error")
	await _settle(1)
	_fire_all(a2)
	_c("EEA, rıza alınamadı (ADS_NOT_ALLOWED): toplama KAPALI, olay yok",
		not m2.ads_allowed() and a2.decision() == Analytics.Decision.DENIED and not backend2.collection
		and backend2.events.is_empty())
	# OBTAINED ama TCF verisi yok (gdpr_applies -1): rıza durumu EEA sayılır -> Purpose 1 gerekmeli.
	var obtained := FakeAdBackend.new()
	obtained.status = AdBackend.ConsentStatus.OBTAINED
	var m3: MonetizationManager = await _manager(obtained, AgeGate.Band.ADULT)
	var backend3 := FakeAnalytics.new()
	var a3: Analytics = await _analytics(m3, backend3)
	obtained.complete_consent_update(true)
	await _settle(1)
	_fire_all(a3)
	_c("UMP OBTAINED + TCF yok: fail-closed (EEA sayılır, Purpose 1 yok) -> toplama KAPALI",
		m3.ads_allowed() and not backend3.collection and backend3.events.is_empty())
	await _free([a2, m2, a3, m3])


# --- E ----------------------------------------------------------------------------------

func _e_band_change() -> void:
	print("-- E: oturum ortasında bant değişimi")
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	var m: MonetizationManager = await _manager(fake, AgeGate.Band.ADULT)
	var backend := FakeAnalytics.new()
	var a: Analytics = await _analytics(m, backend)
	fake.complete_consent_update(true)
	fake.complete_init()
	await _settle(1)
	var on: bool = backend.collection
	m.set_age_band(AgeGate.Band.UNDER_13)
	await _settle(1)
	var count: int = backend.events.size()
	_fire_all(a)
	_c("ADULT izinli -> 13 altı: toplama KAPANDI (sinyalle), sonraki olaylar gitmedi",
		on and not backend.collection and not backend.consent_granted and backend.events.size() == count)
	await _free([a, m])


# --- F ----------------------------------------------------------------------------------

func _f_payload() -> void:
	print("-- F: yük — yalnız izinli anahtarlar, kişisel / kimlik verisi yok")
	var fake := FakeAdBackend.new()
	fake.status = AdBackend.ConsentStatus.NOT_REQUIRED
	var m: MonetizationManager = await _manager(fake, AgeGate.Band.TEEN)
	var backend := FakeAnalytics.new()
	var a: Analytics = await _analytics(m, backend)
	fake.complete_consent_update(true)
	await _settle(1)
	_fire_all(a)
	a.log_event("level_end", {"level": 2, "success": true, "score": 999, "birth_date": "2010-01-01", "age_band": 2,
		"ad_id": "x", "day_key": "2026-10-28"})
	a.log_event("custom_event", {"x": 1})
	var names: Array[String] = []
	var bad: Array[String] = []
	for e: Dictionary in backend.events:
		names.append(e["name"])
		for key: String in (e["params"] as Dictionary):
			if not (Analytics.EVENTS[e["name"]] as Array).has(key):
				bad.append("%s.%s" % [e["name"], key])
			for part: String in FORBIDDEN_KEY_PARTS:
				if key.contains(part):
					bad.append("%s.%s" % [e["name"], key])
			var value: Variant = e["params"][key]
			if value is String and (String(value).contains("ca-app-pub") or String(value).contains("2026-")):
				bad.append("%s.%s=%s" % [e["name"], key, value])
	_c("yasak / izinsiz anahtar ya da değer yok %s" % str(bad), bad.is_empty())
	_c("izinsiz olay adı gönderilmedi (custom_event yok); tüm adlar EVENTS'te",
		not names.has("custom_event") and names.all(func(n: String) -> bool: return Analytics.EVENTS.has(n)))
	var expected: Array[String] = ["level_start", "level_end", "endless_end", "daily_challenge_end", "tutorial_complete",
		"daily_reward_claim", "ad_impression_rewarded", "ad_impression_interstitial"]
	_c("8 olay türünün hepsi üretildi %s" % str(names), expected.all(func(n: String) -> bool: return names.has(n)))
	var level_end: Dictionary = backend.events[1]["params"]
	_c("level_end: level_name / level / success / score_bucket (skor değeri değil kova) %s" % str(level_end),
		level_end == {"level_name": "level_3", "level": 3, "success": true, "score_bucket": "1000-2499"})
	_c("endless_end kova '5000-9999'; daily_reward_claim türleri free_chest / ad_chest / ad_dough; yerleşimler revive / round_finish",
		backend.events[2]["params"] == {"score_bucket": "5000-9999"}
		and backend.events.filter(func(e: Dictionary) -> bool: return e["name"] == "daily_reward_claim").map(
			func(e: Dictionary) -> String: return e["params"]["reward_type"]) == ["free_chest", "ad_chest", "ad_dough"]
		and backend.events[8]["params"] == {"placement": "revive"} and backend.events[9]["params"] == {"placement": "round_finish"})
	_c("skor kovaları: 0 -> 0-99, 250 -> 250-499, 10000+ -> 10000+",
		Analytics.score_bucket(0) == "0-99" and Analytics.score_bucket(250) == "250-499"
		and Analytics.score_bucket(123456) == "10000+")
	await _free([a, m])


# --- G ----------------------------------------------------------------------------------

func _g_sources() -> void:
	print("-- G: kaynak sözleşmesi")
	var main: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	_c("Main: Analytics düğümü (autoload değil) + 3 kanca (level_start / round_end / daily_challenge_end)",
		main.contains("_analytics = Analytics.new()") and main.contains("_analytics.setup(_ads)")
		and main.contains("_analytics.level_start(level)") and main.contains("_analytics.round_end(_current_level, won, score)")
		and main.contains("_analytics.daily_challenge_end(won)")
		and not FileAccess.get_file_as_string("res://project.godot").contains("Analytics=\"*res://"))
	var enabled: PackedStringArray = ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())
	var exporter: String = FileAccess.get_file_as_string("res://addons/SquishyAnalytics/SquishyAnalytics.gd")
	_c("export eklentisi etkin; firebase-analytics 24.0.0; manifest: toplama / AAID / SSAID / rıza varsayılanları false",
		enabled.has("res://addons/SquishyAnalytics/plugin.cfg")
		and exporter.contains("com.google.firebase:firebase-analytics:24.0.0")
		and exporter.contains("\"firebase_analytics_collection_enabled\"")
		and exporter.contains("\"google_analytics_adid_collection_enabled\"")
		and exporter.contains("\"google_analytics_ssaid_collection_enabled\"")
		and exporter.contains("\"google_analytics_default_allow_ad_personalization_signals\"")
		and exporter.contains("android:value=\\\"false\\\""))
	var ok_aars: bool = true
	for variant: String in ["debug", "release"]:
		var path: String = "res://addons/SquishyAnalytics/bin/%s/SquishyAnalytics-%s.aar" % [variant, variant]
		var zip := ZIPReader.new()
		if zip.open(path) != OK:
			ok_aars = false
			continue
		var manifest: String = zip.read_file("AndroidManifest.xml").get_string_from_utf8()
		ok_aars = ok_aars and zip.get_files().has("classes.jar") \
			and manifest.contains("org.godotengine.plugin.v2.SquishyAnalytics") \
			and manifest.contains("com.obappstudio.squishyanalytics.SquishyAnalyticsPlugin")
		zip.close()
	_c("commit edilmiş AAR'lar (debug + release) eklenti v2 meta-data'sını taşıyor", ok_aars)
	_c("eklenti kaynağı Godot'tan gizli (.gdignore); google-services.json repoda yok",
		FileAccess.file_exists("res://android_plugins/squishy_analytics/.gdignore")
		and not FileAccess.file_exists("res://google-services.json")
		and not FileAccess.file_exists("res://addons/SquishyAnalytics/google-services.json")
		and not FileAccess.file_exists("res://android_plugins/squishy_analytics/google-services.json"))
	var cfg: GDScript = load("res://addons/SquishyAnalytics/firebase_config.gd")
	var sample: String = JSON.stringify({"project_info": {"project_number": "111", "project_id": "demo-proj"},
		"client": [{"client_info": {"mobilesdk_app_id": "1:111:android:other", "android_client_info": {"package_name": "com.other"}},
				"api_key": [{"current_key": "KEY_OTHER"}]},
			{"client_info": {"mobilesdk_app_id": "1:111:android:abc", "android_client_info": {"package_name": "com.obappstudio.squishymerge"}},
				"api_key": [{"current_key": "KEY_TEST"}]}]})
	var parsed: Dictionary = cfg.parse(sample)
	_c("yapılandırma: yalnız paket eşleşen istemcinin 4 alanı; bozuk / eksik -> {}",
		parsed == {"google_app_id": "1:111:android:abc", "google_api_key": "KEY_TEST", "project_id": "demo-proj",
			"gcm_defaultSenderId": "111"} and cfg.parse("{}").is_empty() and cfg.parse("not json").is_empty()
		and cfg.parse(sample, "com.obappstudio.squishymerge.qa").is_empty())
	var xml: String = cfg.values_xml(parsed)
	_c("üretilen kaynaklar: google_app_id / google_api_key / project_id / gcm_defaultSenderId",
		xml.contains("name=\"google_app_id\" translatable=\"false\">1:111:android:abc<")
		and xml.contains("name=\"gcm_defaultSenderId\"") and cfg.r_txt().contains("int string google_app_id 0x0"))
	var dir: String = "user://analytics_config_test"
	var aar: String = cfg.write_aar(parsed, dir)
	var zip := ZIPReader.new()
	var aar_ok: bool = not aar.is_empty() and zip.open(dir.path_join(cfg.AAR_NAME)) == OK
	if aar_ok:
		var files: PackedStringArray = zip.get_files()
		aar_ok = files.has("AndroidManifest.xml") and files.has("classes.jar") and files.has("R.txt") \
			and files.has("res/values/values.xml") and zip.read_file("res/values/values.xml").get_string_from_utf8() == xml
		zip.close()
	cfg.remove_aar(dir)
	_c("üretilen yapılandırma AAR'ı: manifest + boş classes.jar + R.txt + res/values (kaynak-yalnız); silinebiliyor",
		aar_ok and not FileAccess.file_exists(dir.path_join(cfg.AAR_NAME)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
