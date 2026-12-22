extends Node
## İLK AÇILIŞ TUTORIAL'I deterministik testi (M8.10) — İNTERNET, CİHAZ,
## EKLENTİ YOK. Durum makinesi, girdi kapıları, deterministik ilk iki drop,
## GERÇEK merge şartı, tamamlanma/atlama atomikliği, geri onayı, ilk gün
## günlük bastırması, ertelenmiş monetizasyon ve onboarded oyuncunun Level 1
## tekrarında tutorial görmemesi.
##
## KAYIT DOSYASINA YAZAR. Test başında yedekler, sonunda byte-identical geri
## koyar ve bunu kontrol eder.
##
## Kullanım:
##   godot --headless --audio-driver Dummy --path . res://tools/tutorial_test.tscn

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const FAKE_BACKEND: GDScript = preload("res://tools/fake_ad_backend.gd")
const DAY_A: String = "2026-09-22"
const DAY_B: String = "2026-09-23"
## Owner 2026-11-03: bağlamsal ipucu durumu bu suite'te ayrı dosyada (TutorialHints.state_path_override).
const HINTS_PATH: String = "user://qa_tutorial_test_hints.cfg"

var _fails: int = 0
var _checks: int = 0
var _save_bytes: PackedByteArray = PackedByteArray()
var _had_save: bool = false
var _events: Array[Dictionary] = []
var _main: Node2D = null


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı doğrular → dil açıkça tr (kaydedilmez).
	Localization.apply("tr", false)
	await get_tree().process_frame
	_had_save = FileAccess.file_exists(SaveManager.SAVE_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	MonetizationManager.time_scale = 0.05
	TutorialController.time_scale = 0.05
	DailyRewards.auto_popup_enabled = false
	TutorialEvents.subscribe(_on_event)
	# Owner 2026-11-03: ipucu durumu test dosyasında (gerçek user://tutorial_hints.cfg'ye dokunulmaz).
	TutorialHints.state_path_override = HINTS_PATH
	_delete_hints()

	# Oturma niteliği + üretim izolasyonu: Main YOKKEN, kendi board'uyla —
	# tutorial board'una hiç dokunmaz (çapraz merge sinyali riski sıfır).
	await _test_settle_qualification()
	await _test_fresh_boot()
	await _test_welcome_gate()
	await _test_first_drop()
	await _test_match_drop_and_merge()
	await _test_explain_steps()
	await _test_ready_completion()
	await _test_merge_identity()
	await _test_first_day_persistence()
	await _test_skip_path()
	await _test_back_prompt()
	await _test_restart_before_completion()
	await _test_onboarded_replay()
	await _test_monetization_defer()
	await _test_danger_signal()
	await _test_contextual_hints()
	await _test_next_after_tutorial()
	await _test_daily_tap_asks_age()
	await _test_next_prompts()

	TutorialEvents.unsubscribe(_on_event)
	await _teardown_main()
	_delete_hints()
	TutorialHints.state_path_override = ""
	TutorialHints.time_scale = 1.0
	DailyRewards.clock_override = ""
	DailyRewards.auto_popup_enabled = true
	TutorialController.time_scale = 1.0
	MonetizationManager.time_scale = 1.0
	Main_reset()
	_restore_save_file()
	SaveManager.load_game()
	var restored: bool = not _had_save \
		or FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == _save_bytes
	_c("kayıt dosyası test sonunda byte-identical geri kondu", restored)
	print("=== SONUC: %d/%d kontrol, %d kaldi ===" % [_checks - _fails, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func Main_reset() -> void:
	var main_script: GDScript = load("res://scripts/main.gd")
	main_script.set("ads_backend_override", null)


func _on_event(_name: StringName, event: Dictionary) -> void:
	_events.append(event)


func _events_named(name: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event in _events:
		if event["name"] == name:
			out.append(event)
	return out


# --- Kurulum yardımcıları -----------------------------------------------------

func _delete_save() -> void:
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.SAVE_PATH))


func _write_json(data: Dictionary) -> void:
	var file := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func _restore_save_file() -> void:
	if _had_save:
		var file := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
		file.store_buffer(_save_bytes)
		file.close()
	else:
		_delete_save()


func _disk() -> Dictionary:
	if not FileAccess.file_exists(SaveManager.SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.SAVE_PATH))
	return parsed if parsed is Dictionary else {}


func _teardown_main() -> void:
	if _main != null and is_instance_valid(_main):
		_main.queue_free()
		_main = null
		await get_tree().process_frame
		await get_tree().process_frame


func _delete_hints() -> void:
	if FileAccess.file_exists(HINTS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HINTS_PATH))


## Sıfırdan bir oyuncu: kayıt dosyası yok, gün DAY_A, sahte reklam arka ucu.
func _boot_fresh(with_ads: bool = false) -> void:
	await _teardown_main()
	_delete_save()
	_delete_hints()
	DailyRewards.clock_override = DAY_A
	SaveManager.load_game()
	var main_script: GDScript = load("res://scripts/main.gd")
	main_script.set("ads_backend_override", FAKE_BACKEND.new() if with_ads else null)
	_events.clear()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame


func _tutorial() -> TutorialController:
	return _main._tutorial as TutorialController


func _overlay() -> TutorialOverlay:
	return _main._tutorial_overlay as TutorialOverlay


func _board() -> Node2D:
	return _main._board


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Oyuncunun gerçek sürükle/bırak hareketi: nişan al, sonra bırak.
## `GameBoard._drop()` girdi kilidini KENDİSİ kontrol ediyor (kilitliyken
## hiçbir şey olmaz) — testler bu yüzden doğrudan çağırabiliyor.
func _player_drop(world_x: float) -> void:
	var board: Node2D = _board()
	board._set_aim(world_x)
	board._drop()
	await get_tree().physics_frame


## Android geri basışı. Main'in 250 ms debounce'u gerçek saatle çalışıyor
## (aynı basışın ikinci GO_BACK kopyasını eler) — headless kareler çok hızlı
## olduğundan her basıştan önce gerçek süre bekliyoruz.
func _back() -> void:
	await get_tree().create_timer(0.3).timeout
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame


## Bu ada sahip bir `tutorial_step` olayı yayıldı mı (anlık adım yerine
## GEÇMİŞ kontrolü: kısa adımlar fizik karelerinin arasında geçebiliyor).
func _saw_step(step: String) -> bool:
	for event in _events_named(&"tutorial_step"):
		if String(event.get("step", "")) == step:
			return true
	return false


func _pieces() -> Array:
	return _board().live_dumplings()


func _tiers() -> Array[int]:
	var out: Array[int] = []
	for piece: Dumpling in _pieces():
		out.append(piece.tier)
	out.sort()
	return out


# --- 1. Yeni kayıt: tutorial kendiliğinden açılıyor ----------------------------

func _test_fresh_boot() -> void:
	print("\n-- yeni kayıt açılışı --")
	await _boot_fresh()
	_c("yeni kayıtta onboarding_completed = false", not SaveManager.onboarding_completed())
	_c("yeni kayıtta onboarding_completed_day boş", SaveManager.onboarding_completed_day() == "")
	_c("günlük ödüller kilitli (Onboarding.daily_rewards_unlocked false)",
		not Onboarding.daily_rewards_unlocked())
	_c("tutorial otomatik başladı (WELCOME)",
		_tutorial().current_step() == TutorialController.Step.WELCOME)
	_c("gerçek Level 1 board'u kuruldu", _board() != null and _board().level.level_number == 1)
	_c("kabuk ekranlarının hiçbiri görünmüyor (Ana Sayfa atlandı)",
		not _main._screens[0].visible and not _main._screens[1].visible)
	_c("günlük pencere açılmadı", not _main._daily_rewards.visible)
	_c("giriş ödülü İŞLENMEDİ (+15 yok, seri 0)",
		SaveManager.dough() == 0 and SaveManager.daily_streak() == 0
		and SaveManager.last_login_date() == "")
	_c("banner yuvası 0 (onboarding false)", is_equal_approx(UiKit.banner_slot(), 0.0))
	_c("tutorial_started olayı bir kez", _events_named(&"tutorial_started").size() == 1)
	_c("başlangıç güçleri yalnız bir kez verildi (starter bayrağı)",
		bool(SaveManager.data.get("powerup_starter_granted", false)))


# --- 2. WELCOME: board girdisi kapalı ------------------------------------------

func _test_welcome_gate() -> void:
	print("\n-- WELCOME girdi kapısı --")
	_c("board girdisi kilitli", _board().is_tutorial_input_locked())
	_c("board tutorial-pause'ta", _board().is_tutorial_paused())
	_c("tutorial pause fail-pending DEĞİL", not _board().is_fail_pending())
	_c("tutorial pause refill-pending DEĞİL", not _board().is_refill_pending())
	_c("overlay açık", _overlay().is_open())
	_c("karşılama metni", _overlay().title_text() == "Hoş geldin!")
	_c("CTA BAŞLA görünür", _overlay().cta_button().visible)
	var cta_hit: HitPadButton = _overlay().cta_button() as HitPadButton
	_c("TASK/065: BAŞLA görseli 58 px aynen, dokunma alanı dikeyde ≥ %d, kartın içinde" % UiTokens.TOUCH_TARGET,
		cta_hit != null and absf(cta_hit.size.y - 58.0) < 0.5
		and cta_hit.hit_rect_global().size.y >= UiTokens.TOUCH_TARGET - 0.5
		and _overlay().card_rect().encloses(cta_hit.hit_rect_global()))
	_c("ATLA kontrolü görünür ama ana CTA değil", _overlay().skip_button().visible)
	await _player_drop(360.0)
	_c("WELCOME'ta bırakma yok sayıldı (board boş)", _pieces().is_empty())
	_c("adım hâlâ WELCOME", _tutorial().current_step() == TutorialController.Step.WELCOME)


# --- 3. FIRST_DROP: yalnız geçerli bırakma ilerletir ---------------------------

func _test_first_drop() -> void:
	print("\n-- FIRST_DROP --")
	var bag_before: int = _board().tutorial_queue_size()
	_c("tutorial kuyruğunda iki öğretim parçası hazır (T1,T1 çekildi)", bag_before == 0)
	_c("bekleyen parça T1", _board()._pending_tier == 1)
	_c("sıradaki parça da T1", _board()._next_tier == 1)
	_tutorial().advance()
	await get_tree().process_frame
	_c("BAŞLA -> FIRST_DROP", _tutorial().current_step() == TutorialController.Step.FIRST_DROP)
	_c("board girdisi açıldı", not _board().is_tutorial_input_locked())
	_c("board çözüldü (tutorial pause yok)", not _board().is_tutorial_paused())

	# Uç noktadan bırakma: güvenli banda kırpılır (sol/sağ duvara yapışmaz).
	var board: Node2D = _board()
	var center: float = board.get_viewport_rect().size.x * 0.5
	var half: float = board.level.container_width * TutorialController.FIRST_DROP_CLAMP_RATIO
	board._set_aim(0.0)
	_c("sol uçta nişan güvenli banda kırpıldı", board._aim_x >= center - half - 0.5)
	board._set_aim(10000.0)
	_c("sağ uçta nişan güvenli banda kırpıldı", board._aim_x <= center + half + 0.5)

	await _player_drop(center - 500.0)
	_c("ilk parça doğdu", _pieces().size() == 1)
	var first_tiers: Array[int] = _tiers()
	_c("ilk parça T1", first_tiers.size() == 1 and first_tiers[0] == 1)
	var first: Dumpling = _pieces()[0]
	_c("ilk parça güvenli bandın içinde düştü", absf(first.position.x - center) <= half + 1.0)
	_c("tutorial_first_drop olayı", _events_named(&"tutorial_first_drop").size() == 1)
	_c("ikinci drop'a kadar girdi kapandı", _board().is_tutorial_input_locked())
	await _frames(140)
	_c("parça oturunca MATCH_DROP",
		_tutorial().current_step() == TutorialController.Step.MATCH_DROP)


# --- 3b. "Oturdu" niteliği: doğuş karesi SAYILMAZ (M8.10 kapı 2) -----------------
#
# Hata: yeni doğmuş bir parçanın `linear_velocity`'si SIFIRDIR (fizik henüz
# işlemedi), yalnız hıza bakmak "anında oturdu" diyordu ve FIRST_DROP adımı
# parça daha düşerken atlanıyordu. Düzeltme TUTORIAL'A AİT: gözlem penceresi
# + kaba inme + durma. GameBoard/Dumpling üretim davranışına DOKUNULMADI —
# bu bölüm ikisini de ölçüyor.

func _test_settle_qualification() -> void:
	print("\n-- oturma niteliği + üretim fiziği izolasyonu --")
	# AYRI bir üretim board'u: tutorial board'una parça eklemiyoruz (eklesek
	# iki T1 birleşir, ölçülen adımı bozardı).
	var plain: Node2D = load("res://scenes/game/game_board.tscn").instantiate()
	plain.setup(load("res://resources/levels/level_04.tres"))
	add_child(plain)
	await _frames(3)

	# Doğuş karesi: hız SIFIR ama parça HENÜZ düşme bölgesinde -> oturmuş DEĞİL.
	var fresh: Dumpling = plain._spawn_dumpling(1, Vector2(plain._center_x(), plain.drop_line_y()))
	await get_tree().physics_frame
	_c("yeni doğan parçanın hızı ~sıfır (hatanın kaynağı buydu)",
		fresh.linear_velocity.length() < TutorialController.SETTLE_SPEED)
	_c("doğuş karesinde 'oturdu' SAYILMAZ (taşma çizgisinin üstünde)",
		fresh.global_position.y <= plain.overflow_line_y()
		and not TutorialController.piece_settled(fresh, plain))
	# Düşerken (hızlı) de sayılmaz.
	await _frames(12)
	_c("düşerken 'oturdu' SAYILMAZ (hareket ediyor)",
		not TutorialController.piece_settled(fresh, plain)
		or fresh.linear_velocity.length() < TutorialController.SETTLE_SPEED)
	# Kaba inip durunca sayılır.
	await _frames(150)
	_c("kaba inip durunca 'oturdu' sayılır", TutorialController.piece_settled(fresh, plain))
	_c("oturmuş parça gerçekten oyun alanında (taşma çizgisinin ALTINDA)",
		fresh.global_position.y > plain.overflow_line_y())
	_c("gözlem penceresi sabiti makul (>= 0.3 sn)", TutorialController.SETTLE_MIN >= 0.3)

	# --- ÜRETİM İZOLASYONU: tutorial dışı board'da hiçbir kanca kurulmaz ---
	_c("üretim board'u: tutorial kuyruğu boş (torba yetkili)",
		plain.tutorial_queue_size() == 0)
	_c("üretim board'u: girdi kilidi ve tutorial pause KAPALI",
		not plain.is_tutorial_input_locked() and not plain.is_tutorial_paused())
	_c("üretim board'u: SNAP kılavuzu yok (yardım NONE)",
		plain.tutorial_guide_screen_x() < 0.0)
	# Nişan: yardım NONE iken yalnız duvar payı sınırlar (eski davranış birebir).
	var margin: float = TierConfig.radius(plain._pending_tier)
	plain._set_aim(-9999.0)
	_c("üretim nişanı sol duvar payında (yardım karışmıyor)",
		is_equal_approx(plain._aim_x, plain._left_x() + margin))
	plain._set_aim(9999.0)
	_c("üretim nişanı sağ duvar payında", is_equal_approx(plain._aim_x, plain._right_x() - margin))
	var free_x: float = plain._center_x() + 120.0
	plain._set_aim(free_x)
	_c("üretim nişanı serbest (clamp/snap yok)", is_equal_approx(plain._aim_x, free_x))
	# Bırakma: parça TAM nişan alınan x'te doğar, cooldown eski sabitte.
	plain._drop_cooldown = 0.0
	var aim_before: float = plain._aim_x
	var before_count: int = plain.live_dumplings().size()
	plain._drop()
	await get_tree().physics_frame
	var live: Array = plain.live_dumplings()
	var newest: Dumpling = live[live.size() - 1]
	_c("üretim bırakması nişan x'inde doğdu (yardım uygulanmadı)",
		live.size() == before_count + 1 and absf(newest.position.x - aim_before) < 0.01)
	# Sabit 0.4 (M1'den beri); bırakmadan sonra sayaç işlemeye başlamış olur.
	_c("drop cooldown sabiti değişmedi (0.4 sn) ve bırakmada kuruldu",
		is_equal_approx(plain.DROP_COOLDOWN, 0.4)
		and plain._drop_cooldown > 0.0 and plain._drop_cooldown <= plain.DROP_COOLDOWN)
	var count_after: int = plain.live_dumplings().size()
	plain._drop()
	await get_tree().physics_frame
	_c("cooldown içinde ikinci bırakma engellendi (eski kural)",
		plain.live_dumplings().size() == count_after)
	# Torba: tutorial kuyruğu olmadan sıradaki tier üretim havuzundan.
	_c("sıradaki tier üretim havuzundan (1..%d)" % TierConfig.DROP_POOL_MAX_TIER,
		plain._next_tier >= 1 and plain._next_tier <= TierConfig.DROP_POOL_MAX_TIER)
	plain.queue_free()
	await _frames(3)


# --- 4. MATCH_DROP: GERÇEK merge şartı ------------------------------------------

func _test_match_drop_and_merge() -> void:
	print("\n-- MATCH_DROP + gerçek merge --")
	_c("girdi yeniden açıldı", not _board().is_tutorial_input_locked())
	_c("board oynuyor (pause yok)", not _board().is_tutorial_paused())
	_c("hedef vurgusu var", _overlay().target_rect().size != Vector2.ZERO)
	var guide: float = _board().tutorial_guide_screen_x()
	_c("SNAP kılavuzu kuruldu", guide >= 0.0)
	var target: Dumpling = _pieces()[0]
	var target_x: float = target.position.x
	var merges_before: int = GameState.merge_count
	var score_before: int = GameState.score

	# Oyuncu uzağa nişan alsa bile tutorial yardımı ikinci T1'i birincinin
	# üstüne hizalar — merge güvence altında (§6).
	await _player_drop(target_x - 260.0)
	_c("ikinci parça hizalandı (birinci T1'in x'i)",
		absf(_pieces()[_pieces().size() - 1].position.x - target_x) < 1.0)
	_c("üçüncü drop'u önlemek için girdi kapandı", _board().is_tutorial_input_locked())
	await _frames(180)
	_c("GERÇEK merge oldu: T2 board'da", _tiers().has(2))
	_c("merge sayacı production yolundan arttı", GameState.merge_count == merges_before + 1)
	_c("skor production yolundan arttı", GameState.score > score_before)
	_c("tutorial T2'si board'da KALDI (silinmedi)", _pieces().size() == 1)
	_c("merge sonrası MERGE_SUCCESS adımı çalıştı", _saw_step("merge_success"))
	_c("tutorial_first_merge olayı tier 2 ile",
		_events_named(&"tutorial_first_merge").size() == 1
		and int(_events_named(&"tutorial_first_merge")[0].get("tier", 0)) == 2)
	_c("öğretim kuyruğu bitti, normal torba devraldı",
		_board().tutorial_queue_size() == 0 and _board()._next_tier >= 1)


# --- 4b. Rehberli merge KİMLİĞİ (M8.10 kapı 3) ------------------------------------
#
# Adım "herhangi bir merge_performed" ile ilerlemez. İki kanıt:
#   (a) O durumda başka bir merge OLAMAZ — board'da yalnız tutorial kuyruğundan
#       gelen iki T1 var, ikinci bırakmadan sonra girdi kilitli, güçler pasif.
#   (b) Kimlik AÇIKÇA doğrulanıyor — yalnız T1+T1'in ürünü (T2) kabul edilir.

func _test_merge_identity() -> void:
	print("\n-- rehberli merge kimliği --")
	_c("rehberli merge sonucu T2 olarak sabitlenmiş",
		TutorialController.MERGE_RESULT_TIER == 2)
	_c("öğretim kuyruğu yalnız iki T1", TutorialController.DROP_QUEUE.size() == 2
		and TutorialController.DROP_QUEUE[0] == 1 and TutorialController.DROP_QUEUE[1] == 1)

	# Sıfırdan bir oyuncuda MATCH_DROP'a kadar gel ve board'un durumunu ölç:
	# o anda başka bir merge üretebilecek parça YOK.
	await _boot_fresh()
	_tutorial().advance()
	await get_tree().process_frame
	await _player_drop(360.0)
	await _frames(150)
	_c("MATCH_DROP'tayız", _tutorial().current_step() == TutorialController.Step.MATCH_DROP)
	var tiers: Array[int] = _tiers()
	_c("board'da yalnız bir parça ve o bir T1 (başka merge kaynağı yok)",
		tiers.size() == 1 and tiers[0] == 1)
	_c("bekleyen parça da T1 (kuyruktan)", _board()._pending_tier == 1)

	# Yanlış kimlikli bir merge sinyali adımı İLERLETMEZ.
	var step_before: int = _tutorial().current_step()
	GameState.merge_performed.emit(5, Vector2.ZERO)
	await get_tree().process_frame
	_c("T5 merge sinyali adımı ilerletmez (kimlik eşleşmiyor)",
		_tutorial().current_step() == step_before)
	GameState.merge_performed.emit(3, Vector2.ZERO)
	await get_tree().process_frame
	_c("T3 merge sinyali de ilerletmez", _tutorial().current_step() == step_before)

	# Gerçek T2 merge'i ilerletir (üretim yolundan).
	var target: Dumpling = _pieces()[0]
	await _player_drop(target.position.x - 200.0)
	await _frames(180)
	_c("GERÇEK T1+T1 -> T2 merge'i adımı ilerletti", _saw_step("merge_success"))
	_c("board'da T2 var", _tiers().has(2))
	_c("yalnız BİR first_merge olayı (yanlış sinyaller olay üretmedi)",
		_events_named(&"tutorial_first_merge").size() == 1)
	_c("olayın tier'ı 2", int(_events_named(&"tutorial_first_merge")[0].get("tier", 0)) == 2)


# --- 5. Kısa tutorial (owner 2026-11-03): merge'den sonra TEK adım — GOAL + OYNA ----

func _test_explain_steps() -> void:
	print("\n-- kısa tutorial: GOAL son adım --")
	await _frames(30)
	_c("kutlama kendiliğinden GOAL'a geçti",
		_tutorial().current_step() == TutorialController.Step.GOAL)
	_c("GOAL adımında girdi kilitli", _board().is_tutorial_input_locked())
	_c("GOAL adımında board donuk", _board().is_tutorial_paused())
	var target: Rect2 = _overlay().target_rect()
	_c("GOAL adımında spot = HUD hedef plakası", target.size != Vector2.ZERO
		and target.is_equal_approx(_board().tutorial_goal_rect()))
	_c("GOAL adımında coach kartı hedefi ÖRTMÜYOR", not GameplayLayout.overlaps(_overlay().card_rect(), target))
	_c("GOAL kartı: 'Hedefin burada.' + CTA OYNA (son adım, DEVAM değil)", _overlay().title_text() == "Hedefin burada."
		and _overlay().cta_button().visible
		and (_overlay().cta_button().get_meta(&"title_label") as Label).text == Localization.t("UI_PLAY"))
	_c("GOAL'da ATLA gizli (ana CTA zaten bitiriyor)", not _overlay().skip_button().visible)
	_c("eski açıklama kartları YOK: enum'da DANGER / POWERS / READY adımı kalmadı",
		not TutorialController.Step.has("DANGER") and not TutorialController.Step.has("POWERS")
		and not TutorialController.Step.has("READY"))
	var names: Array[String] = []
	for event in _events_named(&"tutorial_step"):
		names.append(String(event.get("step", "")))
	# MATCH_DROP güvenlik ağıyla (MERGE_TIMEOUT, testte hızlandırılmış) yeniden kurulabilir: ardışık tekrarlar tek sayılır.
	var order: Array[String] = []
	for step_name: String in names:
		if order.is_empty() or order[order.size() - 1] != step_name:
			order.append(step_name)
	_c("adım olayları: welcome → first_drop → match_drop → merge_success → goal (%s)" % ", ".join(names),
		", ".join(order) == "welcome, first_drop, match_drop, merge_success, goal")
	_c("tutorial ipuçları henüz KURULMADI (onboarding bitmeden dosya yok)", not TutorialHints.is_armed())


# --- 6. GOAL → OYNA: tamamlanma tam bir kez --------------------------------------

func _test_ready_completion() -> void:
	print("\n-- tamamlanma (GOAL'da OYNA) --")
	var dough_before: int = SaveManager.dough()
	var bomb_before: int = SaveManager.powerup_count(PowerUp.Type.BOMB)
	_tutorial().advance()
	await get_tree().process_frame
	_c("OYNA tutorial'ı bitirdi (COMPLETE)", _tutorial().current_step() == TutorialController.Step.COMPLETE)
	_c("tamamlanma bağlamı son adım = goal", String(_events_named(&"tutorial_completed")[0].get("step", "")) == "goal"
		if not _events_named(&"tutorial_completed").is_empty() else false)
	_c("GOAL / tamamlanma güç stoğunu değiştirmedi", SaveManager.powerup_count(PowerUp.Type.BOMB) == bomb_before)
	_c("owner 2026-11-03: tamamlanma bağlamsal ipuçlarını KURDU (danger + powers bekliyor)", TutorialHints.is_armed()
		and TutorialHints.pending().size() == 2 and TutorialHints.pending().has(TutorialHints.DANGER)
		and TutorialHints.pending().has(TutorialHints.POWERS))
	_c("onboarding_completed = true", SaveManager.onboarding_completed())
	_c("onboarding_completed_day = tutorial günü",
		SaveManager.onboarding_completed_day() == DAY_A)
	_c("iki alan da DİSKE yazıldı (tek transaction)",
		_disk().get("onboarding_completed", false) == true
		and String(_disk().get("onboarding_completed_day", "")) == DAY_A)
	_c("last_seen_day_key aynı transaction'da işlendi",
		SaveManager.daily_last_seen_day_key() == DAY_A)
	_c("tutorial ÖDÜL VERMEDİ (Hamur değişmedi)", SaveManager.dough() == dough_before)
	_c("overlay kapandı", not _overlay().is_open())
	_c("board girdisi normale döndü", not _board().is_tutorial_input_locked()
		and not _board().is_tutorial_paused())
	_c("round devam ediyor (board duruyor, sonuç yok)",
		_board() != null and not _main._result.visible)
	_c("tutorial_completed olayı bir kez", _events_named(&"tutorial_completed").size() == 1)

	# İKİNCİ tamamlanma çağrısı (çift dokunuş / geç callback) zararsız.
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	_tutorial().advance()
	_main._on_tutorial_completed(Onboarding.SOURCE_TUTORIAL)
	Onboarding.complete(Onboarding.SOURCE_TUTORIAL)
	await get_tree().process_frame
	_c("çift tamamlanma kayda İKİNCİ kez yazmadı",
		FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == bytes)
	_c("tutorial_completed hâlâ bir kez", _events_named(&"tutorial_completed").size() == 1)

	# vc10 (owner 2026-12-13): ilk gün kuralı kaldırıldı — tamamlanma günü günlük sistem AÇIK.
	_c("aynı gün günlük ödüller AÇIK (vc10)", Onboarding.daily_rewards_unlocked())
	_c("ilk gün bastırması yok", not Onboarding.is_first_day_suppressed())
	_c("giriş ödülü alınabilir", DailyReward.is_claimable())
	_c("ücretsiz sandık hazır", DailyRewards.free_chest_available())
	var popup_was: bool = DailyRewards.auto_popup_enabled
	DailyRewards.auto_popup_enabled = true
	_c("otomatik pencere due (kabuğa dönünce açılacak)", DailyRewards.popup_due())
	_main._maybe_auto_open_daily_rewards()
	await get_tree().process_frame
	_c("round ortasında (Level 1 board'u açık) otomatik pencere AÇILMAZ", not _main._daily_rewards.visible)
	DailyRewards.auto_popup_enabled = popup_was
	var claim: Dictionary = DailyReward.claim_if_new_day()
	_c("tutorial günü +15 tam bir kez, seri 1", bool(claim["claimed"])
		and SaveManager.dough() == dough_before + DailyReward.DAILY_DOUGH and SaveManager.daily_streak() == 1)

	# Ertesi gün: günlük sistem açık, kotalar yenilenir.
	DailyRewards.clock_override = DAY_B
	DailyRewards.observe_day()
	_c("ertesi gün günlük ödüller açık", Onboarding.daily_rewards_unlocked())
	_c("ertesi gün ücretsiz sandık yenilendi", DailyRewards.free_chest_available())
	DailyRewards.auto_popup_enabled = true
	_c("ertesi gün pencere yeniden due", DailyRewards.popup_due())
	DailyRewards.auto_popup_enabled = popup_was
	_c("aynı gerçek günde ikinci +15 YOK",
		not bool(DailyReward.claim_if_new_day()["claimed"]))
	DailyRewards.clock_override = DAY_A
	_c("saat geri alınsa da günlük yeniden kilitlenmez (efektif gün ileri)",
		Onboarding.daily_rewards_unlocked())
	DailyRewards.clock_override = DAY_A

	# TASK/045 (GAME_DESIGN §5.9): tutorial'ı tamamlamak XP VERMEZ; öğretim round'u
	# normal bir Level 1 round'u — bitince yalnız o round'un XP'si (burada merge'ler)
	# yazılır ve özet coach yüzeyinde değil, sonuç ekranında görünür.
	_c("tutorial tamamlanması XP vermedi", SaveManager.player_xp() == 0
		and int(_disk().get("player_xp", -1)) == 0)
	var merges: int = GameState.merge_count
	_c("öğretim round'unda gerçek merge sayıldı", merges >= 1)
	_board()._finish(false)
	await get_tree().create_timer(_main.RESULT_DELAY + 0.2).timeout
	_c("round bitince XP = merge sayısı (kayıp: bitiş / yıldız XP'si yok)",
		SaveManager.player_xp() == merges and int(_disk().get("player_xp", -1)) == merges)
	_c("özet sonuç ekranında (tutorial overlay kapalı)", _main._result.visible
		and _main._result.progress_strip().visible and not _overlay().is_open())
	_c("sonuç şeridi '+%d XP'" % merges,
		_main._result.progress_strip().gain_text() == "+%d XP" % merges)


# --- 6b. İlk gün KALICILIĞI: diskteki alanlar tek tek (M8.10 kapı 4) --------------
#
# Tamamlanma A gününde YALNIZ iki alanı yazmalı. Giriş tarihi, seri ve üç
# günlük kota DOKUNULMAMIŞ kalmalı; `popup_seen_day` yanlışlıkla bir claim
# üretmemeli. B günü normal döngüyü SIFIRDAN başlatmalı.

func _test_first_day_persistence() -> void:
	print("\n-- ilk gün kalıcılığı (disk alanları) --")
	await _boot_fresh()
	_tutorial().skip()
	await get_tree().process_frame

	var disk: Dictionary = _disk()
	var daily: Dictionary = disk.get("daily_rewards", {}) as Dictionary
	_c("A: onboarding_completed = true (diskte)", disk.get("onboarding_completed", false) == true)
	_c("A: onboarding_completed_day = A (diskte)",
		String(disk.get("onboarding_completed_day", "")) == DAY_A)
	_c("A: last_login_date DEĞİŞMEDİ (boş)", String(disk.get("last_login_date", "x")) == "")
	_c("A: daily_streak 0", int(disk.get("daily_streak", -1)) == 0)
	_c("A: Hamur 0 (giriş ödülü yazılmadı)", int(disk.get("dough", -1)) == 0)
	_c("A: ücretsiz sandık kotası dokunulmamış",
		bool(daily.get("free_chest_claimed", true)) == false)
	_c("A: reklamlı sandık kotası dokunulmamış",
		int(daily.get("ad_chests_claimed", -1)) == 0)
	_c("A: reklamlı +150 kotası dokunulmamış",
		bool(daily.get("dough_ad_claimed", true)) == false)
	_c("A: popup_seen_day BOŞ (pencere gösterilmedi, claim üretmedi)",
		String(daily.get("popup_seen_day", "x")) == "")
	_c("A: day_key BOŞ (hiçbir günlük transaction çalışmadı)",
		String(daily.get("day_key", "x")) == "")
	_c("A: last_seen_day_key = A (saat geri alma koruması aynı transaction'da)",
		String(daily.get("last_seen_day_key", "")) == DAY_A)
	_c("A: başlangıç güç hediyesi tutorial'dan ETKİLENMEDİ (tek sefer bayrağı)",
		bool(disk.get("powerup_starter_granted", false)) == true)

	# B günü: yeni açılış (uygulama yeniden başlatıldı) — normal döngü.
	await _teardown_main()
	DailyRewards.clock_override = DAY_B
	DailyRewards.auto_popup_enabled = true
	SaveManager.load_game()
	# vc12: otomatik pencere ilk 3 level'dan sonra — oyuncu A günü Level 3'ü de bitirmiş sayılır.
	SaveManager.data["highest_level_unlocked"] = 4
	SaveManager.save_game()
	var main_script: GDScript = load("res://scripts/main.gd")
	main_script.set("ads_backend_override", null)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("B: tutorial YOK (onboarding tamam)", not _tutorial().is_active())
	_c("B: +15 tam bir kez", SaveManager.dough() == DailyReward.DAILY_DOUGH)
	_c("B: seri 1. gün", SaveManager.daily_streak() == 1)
	_c("B: otomatik günlük pencere tam bir kez açıldı", _main._daily_rewards.visible)
	_c("B: popup_seen_day = B", SaveManager.daily_popup_seen_day() == DAY_B)
	var state: Dictionary = DailyRewards.state()
	_c("B: ücretsiz sandık hazır", bool(state["free_chest_available"]))
	_c("B: reklamlı sandık 0/2", int(state["ad_chests_remaining"]) == 2)
	_c("B: reklamlı +150 hazır", bool(state["ad_dough_available"]))
	_main._daily_rewards.close_popup()
	await get_tree().process_frame

	# B günü yeniden açılış: ikinci +15 YOK, ikinci pencere YOK.
	await _teardown_main()
	SaveManager.load_game()
	main_script.set("ads_backend_override", null)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("B yeniden açılış: ikinci +15 YOK", SaveManager.dough() == DailyReward.DAILY_DOUGH)
	_c("B yeniden açılış: seri hâlâ 1", SaveManager.daily_streak() == 1)
	_c("B yeniden açılış: otomatik pencere İKİNCİ kez açılmadı",
		not _main._daily_rewards.visible)
	DailyRewards.auto_popup_enabled = false
	DailyRewards.clock_override = DAY_A


# --- 7. ATLA: aynı kanonik tamamlanma yolu --------------------------------------

func _test_skip_path() -> void:
	print("\n-- ATLA --")
	await _boot_fresh()
	_c("yeni kayıt: tutorial WELCOME",
		_tutorial().current_step() == TutorialController.Step.WELCOME)
	_tutorial().advance()
	await get_tree().process_frame
	_tutorial().skip()
	await get_tree().process_frame
	_c("ATLA onboarding'i tamamladı", SaveManager.onboarding_completed())
	_c("ATLA tamamlanma gününü de yazdı", SaveManager.onboarding_completed_day() == DAY_A)
	_c("ATLA sonrası günlük sistem açık (vc10, ilk gün kuralı yok)", Onboarding.daily_rewards_unlocked())
	_c("ATLA'nın kendisi ödül vermedi", SaveManager.dough() == 0 and SaveManager.daily_streak() == 0)
	_c("tutorial_skipped olayı bir kez", _events_named(&"tutorial_skipped").size() == 1)
	_c("overlay kapandı", not _overlay().is_open())
	_c("board oynanabilir (round sürüyor)", _board() != null
		and not _board().is_tutorial_input_locked())
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	_tutorial().skip()
	await get_tree().process_frame
	_c("ikinci ATLA kayda yazmadı",
		FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == bytes)


# --- 8. Android geri: güvenli onay, kabuğa düşmez -------------------------------

func _test_back_prompt() -> void:
	print("\n-- Android geri --")
	await _boot_fresh()
	_tutorial().advance()
	await get_tree().process_frame
	_c("FIRST_DROP'tayız", _tutorial().current_step() == TutorialController.Step.FIRST_DROP)
	await _back()
	_c("geri tuşu tutorial onayını açtı", _tutorial().is_back_prompt_open())
	_c("onay sırasında board donuk + kilitli", _board().is_tutorial_paused()
		and _board().is_tutorial_input_locked())
	_c("mola penceresi AÇILMADI", not _main._pause.visible)
	_c("kabuk ekranına düşülmedi", not _main._screens[0].visible)
	_c("onboarding hâlâ false", not SaveManager.onboarding_completed())
	_c("iki CTA var (DEVAM ET / ATLA)", _overlay().cta_button().visible
		and _overlay().cta_alt_button().visible)
	var hit_a: HitPadButton = _overlay().cta_button() as HitPadButton
	var hit_b: HitPadButton = _overlay().cta_alt_button() as HitPadButton
	_c("TASK/065: iki CTA'nın dokunma alanı ≥ %d, birbirine girmiyor" % UiTokens.TOUCH_TARGET, hit_a != null and hit_b != null
		and hit_a.hit_rect_global().size.y >= UiTokens.TOUCH_TARGET - 0.5
		and hit_b.hit_rect_global().size.y >= UiTokens.TOUCH_TARGET - 0.5
		and not hit_a.hit_rect_global().intersects(hit_b.hit_rect_global()))
	_tutorial().advance()
	await get_tree().process_frame
	_c("DEVAM ET kaldığı adıma döndü",
		not _tutorial().is_back_prompt_open()
		and _tutorial().current_step() == TutorialController.Step.FIRST_DROP)
	_c("board yeniden oynanabilir", not _board().is_tutorial_input_locked())

	# Oyun içi Geri/Çıkış butonu da aynı onayı açar (mola penceresi değil).
	_main.open_pause_menu()
	await get_tree().process_frame
	_c("HUD geri butonu mola yerine tutorial onayını açtı",
		_tutorial().is_back_prompt_open() and not _main._pause.visible)
	await _back()
	_c("ikinci geri onayı kapattı", not _tutorial().is_back_prompt_open())

	# Onaydaki ATLA kanonik tamamlanmadan geçer.
	await _back()
	_tutorial().skip()
	await get_tree().process_frame
	_c("onaydaki ATLA onboarding'i tamamladı", SaveManager.onboarding_completed()
		and SaveManager.onboarding_completed_day() == DAY_A)


# --- 9. Tamamlanmadan kapanma: tutorial baştan başlar ---------------------------

func _test_restart_before_completion() -> void:
	print("\n-- yarıda kapanma --")
	await _boot_fresh()
	_tutorial().advance()
	await get_tree().process_frame
	await _player_drop(360.0)
	await _frames(60)
	_c("ilerleme var (bir parça düştü)", _pieces().size() >= 1)
	var day_before: String = SaveManager.onboarding_completed_day()
	# Uygulama kapandı (Main yok edildi), kayıt diskte ne ise o.
	await _teardown_main()
	SaveManager.load_game()
	_c("onboarding hâlâ false", not SaveManager.onboarding_completed())
	_c("tamamlanma günü yazılmadı", SaveManager.onboarding_completed_day() == day_before)
	_c("günlük mutasyonu olmadı", SaveManager.dough() == 0
		and SaveManager.last_login_date() == "" and SaveManager.daily_streak() == 0)

	# Yeniden açılış: tutorial BAŞTAN.
	var main_script: GDScript = load("res://scripts/main.gd")
	main_script.set("ads_backend_override", null)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("yeniden açılışta tutorial baştan (WELCOME)",
		_tutorial().current_step() == TutorialController.Step.WELCOME)
	_c("board yeni ve boş", _pieces().is_empty())


# --- 10. Onboarded oyuncu Level 1'i tekrar oynuyor -------------------------------

func _test_onboarded_replay() -> void:
	print("\n-- onboarded oyuncu Level 1 tekrarı --")
	await _teardown_main()
	_delete_hints()
	_write_json({"highest_level_unlocked": 5, "onboarding_completed": true,
		"powerup_starter_granted": true, "total_merges": 300, "dough": 120})
	SaveManager.load_game()
	DailyRewards.clock_override = DAY_A
	var main_script: GDScript = load("res://scripts/main.gd")
	main_script.set("ads_backend_override", null)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	_c("eski oyuncu normal kabuğa açıldı (Ana Sayfa)", _main._screens[0].visible)
	_c("tutorial hiç başlamadı", not _tutorial().is_active()
		and _tutorial().current_step() == TutorialController.Step.INACTIVE)
	_c("overlay kapalı", not _overlay().is_open())
	_c("tamamlanma günü yok -> yerleşik oyuncu, bastırma YOK",
		SaveManager.onboarding_completed_day() == "" and Onboarding.daily_rewards_unlocked())

	_main._start_level(_main._first_level())
	await get_tree().process_frame
	await get_tree().physics_frame
	_c("Level 1 tekrarında board kuruldu", _board().level.level_number == 1)
	_c("Level 1 tekrarında tutorial YOK", not _tutorial().is_active())
	_c("Level 1 tekrarında coach overlay YOK", not _overlay().is_open())
	_c("girdi anında normal", not _board().is_tutorial_input_locked()
		and not _board().is_tutorial_paused())
	_c("tutorial kuyruğu boş (normal torba)", _board().tutorial_queue_size() == 0)
	await _player_drop(360.0)
	_c("ilk bırakma anında çalıştı", _pieces().size() == 1)
	# Owner 2026-11-03: eski tutorial'ı görmüş / migration'lı oyuncuda ipucu dosyası yok → bağlamsal ipucu YOK.
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("onboarded oyuncu (ipucu dosyası yok): tehlike anında ipucu açılmaz", not TutorialHints.is_armed()
		and not _main.hints().is_showing() and not _main._hint_overlay.is_open())
	_main.abandon_run()
	await get_tree().process_frame


# --- 11. Monetizasyon: tutorial boyunca kapalı, round ortasında açılmaz ----------

func _test_monetization_defer() -> void:
	print("\n-- monetizasyon ertelemesi --")
	await _boot_fresh(true)
	var ads: MonetizationManager = _main._ads
	_c("reklam yöneticisi kuruldu", ads != null)
	_c("onboarding false: yönetici de false", not ads.onboarding_completed())
	_c("banner yuvası 0", is_equal_approx(UiKit.banner_slot(), 0.0))
	_c("UMP/rıza akışı BAŞLAMADI (tutorial'ın üstüne form gelmez)",
		not ads.consent_started())
	_c("ödüllü yükleme yok", ads.rewarded_state() == MonetizationManager.RewardedState.IDLE)
	_c("geçiş yükleme yok",
		ads.interstitial_state() == MonetizationManager.InterstitialState.IDLE)
	ads._tick_active(120.0)
	_c("aktif süre saati SAYMADI", is_equal_approx(ads.active_elapsed_sec(), 0.0))

	# Tutorial'ı atla: round hâlâ açık -> monetizasyon ERTELENİR.
	_tutorial().advance()
	await get_tree().process_frame
	_tutorial().skip()
	await get_tree().process_frame
	_c("onboarding kaydı true", SaveManager.onboarding_completed())
	_c("round ortası: yönetici HÂLÂ false (banner sıçraması yok)",
		not ads.onboarding_completed())
	_c("round ortası: banner yuvası hâlâ 0", is_equal_approx(UiKit.banner_slot(), 0.0))
	_c("round ortası: rıza akışı hâlâ başlamadı", not ads.consent_started())
	_c("Main erteleme bayrağını taşıyor", _main._monetization_deferred)
	_c("ödüllü devam/refill sunumu hâlâ kapalı", not _main._revive_provider_ready())

	# Güvenli kabuk geçişi: monetizasyon açılır — TASK/043: önce nötr yaş ekranı (vc12: ilk 3 level bittiyse).
	SaveManager.data["highest_level_unlocked"] = 4
	_main.abandon_run()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("kabuk geçişinde yönetici true", ads.onboarding_completed())
	_c("erteleme bayrağı temizlendi", not _main._monetization_deferred)
	_c("TASK/043: ilk güvenli kabukta zorunlu yaş ekranı; yaş çözülmeden rıza BAŞLAMADI",
		_main.age_panel().visible and not ads.consent_started() and not ads.backend_attached())
	# Yaş saati model gününden (AgeGate.MODEL_START_DAY) önce olamaz — öncesi "bozuk saat"
	# sayılır ve tarih sınıflandırılmaz; günlük ödül saati (DAY_A) ayrı.
	AgeGate.clock_override = AgeGate.MODEL_START_DAY
	# TASK/046.1: GÜN / AY / YIL seçicileri (1 Ocak 1990).
	for pick: Array in [[2, 1990], [1, 1], [0, 1]]:
		_main.age_panel().selector_button(pick[0]).pressed.emit()
		_main.age_panel().option_button(pick[1]).pressed.emit()
	_main.age_panel().continue_button().pressed.emit()
	await get_tree().process_frame
	_main.age_panel().confirm_button().pressed.emit()
	await get_tree().process_frame
	AgeGate.clock_override = ""
	_c("yaş çözüldü -> rıza akışı ŞİMDİ başladı (reklamdan ÖNCE)", ads.consent_started()
		and not _main.age_panel().visible)
	_c("aynı gün günlük açık (vc10: ilk gün kuralı yok)",
		Onboarding.daily_rewards_unlocked())
	await _frames(4)
	_c("banner yuvası artık hesaplanıyor", UiKit.banner_slot() >= 0.0)


# --- 12. Board'un GERÇEK tehlike sinyali (owner 2026-11-03 ipucu tetikleyicisi) -------------------------------------
#
# `GameBoard.danger_started` taşma sayacı sıfırdan saymaya başladığında yayılır — `_is_overflowing` ile AYNI kural:
# oturmuş (`has_landed`), birleşmeyen, yavaşlamış parça çizgide. Çizgiden geçerek DÜŞEN parça sayılmaz (a292914).

func _test_danger_signal() -> void:
	print("\n-- board tehlike sinyali (gerçek taşma kuralı) --")
	await _teardown_main()
	var plain: Node2D = load("res://scenes/game/game_board.tscn").instantiate()
	plain.setup(load("res://resources/levels/level_04.tres"))
	add_child(plain)
	await _frames(3)
	var fired: Array[int] = [0]
	plain.danger_started.connect(func() -> void: fired[0] += 1)
	var falling: Dumpling = plain._spawn_dumpling(2, Vector2(plain._center_x(), plain.drop_line_y()))
	var crossed: bool = false
	for i in 90:
		await get_tree().physics_frame
		if is_instance_valid(falling) and falling.global_position.y > plain.overflow_line_y() + 40.0:
			crossed = true
	_c("tek parça çizgiden DÜŞEREK geçti: tehlike sinyali YOK", crossed and fired[0] == 0)
	# Çizgide oturan (yavaş, inmiş) parça: gerçek tehlike.
	var stuck: Dumpling = plain._spawn_dumpling(5, Vector2(plain._center_x(), plain.overflow_line_y()))
	stuck.gravity_scale = 0.0
	stuck.linear_velocity = Vector2.ZERO
	stuck.has_landed = true
	await _frames(6)
	_c("çizgide oturan parça → danger_started tam bir kez (sayaç sürerken yinelenmez)", fired[0] == 1)
	stuck.queue_free()
	await _frames(6)
	var again: Dumpling = plain._spawn_dumpling(5, Vector2(plain._center_x(), plain.overflow_line_y()))
	again.gravity_scale = 0.0
	again.linear_velocity = Vector2.ZERO
	again.has_landed = true
	await _frames(6)
	_c("tehlike bitip yeniden başlayınca sinyal yeniden yayılır", fired[0] == 2)
	again.queue_free()
	plain.queue_free()
	await _frames(3)


# --- 13. Bağlamsal tek seferlik ipuçları (owner 2026-11-03) ----------------------------------------------------------

func _hint_ui_ok(target: Rect2) -> bool:
	var hover: TutorialOverlay = _main._hint_overlay
	return hover.is_open() and hover.target_rect().is_equal_approx(target) \
		and not GameplayLayout.overlaps(hover.card_rect(), target) \
		and not hover.cta_button().visible and not hover.cta_alt_button().visible and not hover.skip_button().visible \
		and hover.card_rect().size.x <= TutorialOverlay.CARD_WIDTH + 0.5


func _start_numbered(number: int) -> void:
	for level: LevelData in LevelLibrary.load_levels():
		if level.level_number == number:
			_main._start_level(level)
	await get_tree().process_frame
	await get_tree().physics_frame


func _tap_screen() -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = Vector2(4.0, 4.0)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _test_contextual_hints() -> void:
	print("\n-- bağlamsal ipuçları (owner 2026-11-03) --")
	TutorialHints.time_scale = 1.0
	await _boot_fresh()
	var hints: TutorialHints = _main.hints()
	var hover: TutorialOverlay = _main._hint_overlay
	_c("ipucu katmanı tutorial katmanından AYRI örnek", hover != null and hover != _overlay())
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("tutorial sürerken (WELCOME) tehlike sinyali ipucu açmaz; ipuçları henüz kurulu değil",
		not hints.is_showing() and not hover.is_open() and not TutorialHints.is_armed())
	_tutorial().skip()
	await get_tree().process_frame
	_c("ATLA da ipuçlarını kurar (atlayan oyuncu tehlike / güçleri hiç görmedi)", TutorialHints.is_armed()
		and TutorialHints.pending().size() == 2)
	_events.clear()

	# İlk gerçek tehlike: DANGER (tutorial'dan doğan Level 1'in kalanında).
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("ilk tehlike anı → DANGER ipucu", hints.active_hint() == TutorialHints.DANGER)
	_c("  metin = M8.10 tehlike kartının metni (TUT_DANGER)", hover.body_text() == Localization.t("TUT_DANGER")
		and hover.title_text() == "")
	_c("  halka taşma çizgisi bandında, kart çizgiyi örtmüyor, buton / ATLA yok, kompakt",
		_hint_ui_ok(_board().tutorial_danger_rect()))
	_c("  GİRDİ KİLİTLENMEDİ, board DONMADI (oyun akıyor)", not _board().is_tutorial_input_locked()
		and not _board().is_tutorial_paused() and not _board().is_play_paused())
	_c("  karartma yok; kart / spot dokunuş almıyor (parmak board'a geçer)", not hover._dim
		and hover._card.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and hover._spot.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and hover._root.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_c("  görüldü GÖSTERİLİRKEN diske yazıldı", TutorialHints.is_seen(TutorialHints.DANGER)
		and FileAccess.get_file_as_string(HINTS_PATH).contains("danger=true"))
	_c("  tutorial_hint {hint: danger} olayı bir kez", _events_named(&"tutorial_hint").size() == 1
		and String(_events_named(&"tutorial_hint")[0].get("hint", "")) == "danger")
	var pieces_before: int = _pieces().size()
	_board()._drop_cooldown = 0.0
	await _player_drop(360.0)
	_c("  ipucu açıkken bırakma çalışıyor", _pieces().size() == pieces_before + 1)
	await get_tree().create_timer(TutorialHints.TOUCH_GRACE_SEC + 0.1).timeout
	await _tap_screen()
	_c("ekrana dokunuş ipucunu kapattı (olay tüketilmez)", not hints.is_showing() and not hover.is_open())

	# Aynı round'da ikinci tehlike: round başına en çok BİR ipucu.
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("aynı round'da ikinci tehlike → ipucu YOK (round başına bir), POWERS bekliyor", not hints.is_showing()
		and not TutorialHints.is_seen(TutorialHints.POWERS))

	# Sonraki round: POWERS.
	await _start_numbered(2)
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("sonraki round'un ilk tehlikesi → POWERS ipucu", hints.active_hint() == TutorialHints.POWERS
		and hover.body_text() == Localization.t("TUT_POWERS_TITLE"))
	_c("  halka dört güç slotunda (iki tepsi), kart onları örtmüyor", _hint_ui_ok(_board().tutorial_powers_rect()))
	TutorialHints.time_scale = 0.05
	await get_tree().create_timer(TutorialHints.SHOW_SEC * 0.05 + 0.2).timeout
	_c("  süre dolunca kendiliğinden kapandı", not hints.is_showing() and not hover.is_open())
	TutorialHints.time_scale = 1.0
	await _start_numbered(3)
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("ikisi de görüldü: sonraki tehlikede ipucu YOK, bekleyen yok", not hints.is_showing()
		and TutorialHints.pending().is_empty() and _events_named(&"tutorial_hint").size() == 2)

	# Pencere / mola açıkken gösterilmez; açılınca kapanır.
	_delete_hints()
	TutorialHints.arm()
	await _start_numbered(2)
	_main.open_pause_menu()
	await get_tree().process_frame
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("mola açıkken tehlike sinyali ipucu AÇMAZ ve hakkı yakmaz", _main._pause.visible and not hints.is_showing()
		and not TutorialHints.is_seen(TutorialHints.DANGER))
	_main.resume_game()
	await get_tree().process_frame
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("mola kapanınca sonraki tehlikede gösterilir", hints.active_hint() == TutorialHints.DANGER)
	_main.open_pause_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("ipucu açıkken mola açılınca ipucu ANINDA kapanır", _main._pause.visible and not hints.is_showing()
		and not hover.is_open())
	_main.resume_game()
	await get_tree().process_frame

	# Oyuncu güçleri kendisi keşfetti: POWERS gösterilmeden görüldü.
	await _start_numbered(3)
	_board()._on_power_pressed(int(PowerUp.Type.BOMB))
	await get_tree().process_frame
	_c("güç slotuna basan oyuncu: POWERS ipucu GÖSTERİLMEDEN görüldü", TutorialHints.is_seen(TutorialHints.POWERS)
		and not hints.is_showing())
	_board()._powerups.cancel()
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("  sonraki tehlikede yine ipucu yok", not hints.is_showing())

	# Board giderse açık ipucu kapanır.
	_delete_hints()
	TutorialHints.arm()
	await _start_numbered(4)
	_board().danger_started.emit()
	await get_tree().process_frame
	_c("(hazırlık) DANGER açık", hints.is_showing())
	_main.abandon_run()
	await get_tree().process_frame
	_c("round terk edilince ipucu kapandı", not hints.is_showing() and not hover.is_open())


# --- 14. Tutorial'dan doğan Level 1 kazancı + SONRAKİ BÖLÜM (owner 2026-11-03) -----------------------------------------
#
# Zorunlu nötr yaş sorusu (TASK/043) ve ardından gelen rıza formu yalnız güvenli kabukta açılır, round'un üstünde ASLA.
# Onboarding sonrası ilk sonuçta yaş henüz sorulmadıysa SONRAKİ BÖLÜM HARİTA yolundan gider (tek seferlik).

func _test_next_after_tutorial() -> void:
	print("\n-- tutorial round'u kazancı + SONRAKİ BÖLÜM (yaş sorusu bekliyor) --")
	await _boot_fresh(true)
	_tutorial().skip()
	await get_tree().process_frame
	GameState.add_score(300)
	_board()._finish(true)
	var waited: int = 0
	while not _main._result.visible and waited < 300:
		await get_tree().process_frame
		waited += 1
	_c("tutorial'dan doğan Level 1 kazanıldı: sonuçta SONRAKİ BÖLÜM 2", _main._result.visible
		and _main._result.next_level() == 2 and _main._result.primary_action() == "next")
	_c("yıldız + Level 2 kilidi diskte", int(_disk().get("highest_level_unlocked", 0)) == 2)
	_c("reklam yöneticisi var ve yaş bilinmiyor ama ilk 3 level kesintisiz (vc12): yaş sorusu SIRADA DEĞİL", _main._ads != null
		and not _main._age_question_due() and not Onboarding.first_levels_done())
	_main._on_next_pressed()
	await _frames(3)
	_c("SONRAKİ BÖLÜM 2'yi doğrudan başlatır: yaş ekranı yok, harita yok, rıza başlamadı", _board() != null
		and _board().level.level_number == 2 and not _main.age_panel().visible and not _main._result.visible
		and not _main._ads.consent_started())
	var popup_before: bool = DailyRewards.auto_popup_enabled
	DailyRewards.auto_popup_enabled = true
	await _win_current()
	_main._on_exit_pressed()
	await _frames(3)
	_c("Level 2 → HARİTA: yaş ekranı da günlük pencere de KENDİLİĞİNDEN açılmaz (pencere due kalır)", _main._active_tab == 1
		and not _main.age_panel().visible and not _main._daily_rewards.visible and DailyRewards.popup_due())
	DailyRewards.auto_popup_enabled = popup_before
	await _start_numbered(3)
	await _win_current()
	_c("Level 3 kazanıldı: kesintisiz bölüm bitti, yaş sorusu bekliyor; Sonsuz açıldı", _main._age_question_due()
		and Onboarding.first_levels_done() and PlayerProfile.is_endless_unlocked() and PlayerProfile.endless_unlock_level() == 3)
	_main._on_next_pressed()
	await get_tree().process_frame
	await get_tree().process_frame
	_c("SONRAKİ BÖLÜM yaş sorusu beklerken HARİTA yolundan: yaş ekranı + Harita, round yok (rıza formu round'un "
		+ "üstüne gelmez)", _main.age_panel().visible and _main._active_tab == 1 and _main._board == null
		and not _main._result.visible)
	_c("monetizasyon ertelemesi kabukta bitti, rıza yaş çözülmeden BAŞLAMADI", not _main._monetization_deferred
		and not _main._ads.consent_started())



## Ekrandaki round'u kazandırır ve sonucu bekler.
func _win_current() -> void:
	GameState.add_score(300)
	_board()._finish(true)
	var waited: int = 0
	while not _main._result.visible and waited < 300:
		await get_tree().process_frame
		waited += 1


# --- 15. vc12: günlük ödüle dokunma yaşı sorar; bildirim izni + değerlendirme SONRAKİ BÖLÜM yolunda ----------------------

class FakePermission:
	extends RefCounted
	var requests: int = 0

	func create_notification_channel(_channel: NotificationChannel) -> Error:
		return OK

	func schedule(_data: NotificationData) -> Error:
		return OK

	func cancel(_id: int) -> Error:
		return OK

	func has_post_notifications_permission() -> bool:
		return false

	func request_post_notifications_permission() -> Error:
		requests += 1
		return OK


class FakeReview:
	extends RefCounted
	signal review_info_generated
	signal review_info_generation_failed
	signal review_flow_launched
	signal review_flow_launch_failed
	var asked: int = 0

	func generate_review_info() -> void:
		asked += 1

	func launch_review_flow() -> void:
		review_flow_launched.emit()


func _test_daily_tap_asks_age() -> void:
	print("\n-- vc12: Level 3'ten önce GÜNLÜK ÖDÜLLER'e dokunma → önce yaş, sonra pencere --")
	await _boot_fresh(true)
	_tutorial().skip()
	await _frames(1)
	_main.abandon_run()
	await _frames(3)
	_c("(hazırlık) kabuk: yaş ekranı da günlük pencere de yok", not _main.age_panel().visible and not _main._daily_rewards.visible)
	_main.open_daily_rewards()
	await _frames(2)
	_c("dokunuş ölü değil: yaş ekranı açıldı, pencere yaş çözülmeden YOK", _main.age_panel().visible
		and not _main._daily_rewards.visible)
	_main._on_age_resolved(AgeGate.Band.ADULT, "")
	await _frames(3)
	_c("yaş cevaplanınca istenen pencere açıldı", _main._daily_rewards.visible and not _main.age_panel().visible)


func _test_next_prompts() -> void:
	print("\n-- vc12: bildirim izni ve değerlendirme istemi SONRAKİ BÖLÜM yolunda --")
	await _boot_fresh(false)
	_tutorial().skip()
	await _frames(1)
	var permission := FakePermission.new()
	var review := FakeReview.new()
	_main._reminder.use_scheduler(permission)
	_main._review_prompt.use_backend(review)
	SaveManager.data["notifications_enabled"] = true
	SaveManager.data["notification_permission_asked"] = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ReviewPrompt.STATE_PATH))
	SaveManager.data["highest_level_unlocked"] = 2
	await _start_numbered(2)
	await _win_current()
	_main._on_next_pressed()
	await _frames(3)
	_c("Level 2: izin de değerlendirme de sorulmadı, 3 başladı", permission.requests == 0 and review.asked == 0
		and _board() != null and _board().level.level_number == 3)
	SaveManager.data["highest_level_unlocked"] = 4
	await _start_numbered(4)
	await _win_current()
	_main._on_next_pressed()
	await _frames(3)
	_c("Level 4: izin penceresi istendi; SONUÇ ekranda bekliyor, bölüm arkada BAŞLAMADI", permission.requests == 1
		and _main._result.visible and _main._current_level.level_number == 4 and review.asked == 0)
	_main._reminder.permission_resolved.emit()
	await _frames(3)
	_c("izin cevaplandı → Level 5 başladı; aynı basışta değerlendirme YOK", _board() != null
		and _board().level.level_number == 5 and not _main._result.visible and review.asked == 0)
	_main._reminder.permission_resolved.emit()
	await _frames(2)
	_c("geç / ikinci cevap round'u değiştirmez", _board().level.level_number == 5)
	await _win_current()
	_main._on_next_pressed()
	for i in 240:
		if review.asked > 0:
			break
		await get_tree().process_frame
	_c("Level 5: değerlendirme sırası → HARİTA yolu, istem bir kez, round yok", review.asked == 1 and _main._active_tab == 1
		and _main._board == null and permission.requests == 1)
	await _start_numbered(5)
	await _win_current()
	_main._on_next_pressed()
	await _frames(3)
	_c("sonraki kazanma: ikisi de sorulmaz, Level 6 doğrudan", _board() != null and _board().level.level_number == 6
		and review.asked == 1 and permission.requests == 1)
	# Cevap sinyali hiç gelmezse ikinci basış başlatır.
	SaveManager.data["notification_permission_asked"] = false
	await _win_current()
	_main._on_next_pressed()
	await _frames(2)
	var waiting: bool = _main._result.visible and permission.requests == 2
	_main._on_next_pressed()
	await _frames(3)
	_c("cevap gelmezse ikinci basış Level 7'yi başlatır (oyuncu takılmaz)", waiting and _board() != null
		and _board().level.level_number == 7 and permission.requests == 2)