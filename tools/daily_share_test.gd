extends Node
## Günlük meydan okuma paylaşımı (GAME_DESIGN §5.11) — model, 7 dil, kart kutuları, sonuç düğmesi, çift dokunuş, kayıt güvenliği.
## SAHİBİN KAYDINA DOKUNMAZ: SaveManager `user://qa_daily_share/` altına yönlendirilir.
##
##   godot --headless --audio-driver Dummy --path . res://tools/daily_share_test.tscn
##
## Gerçek PNG + Android menüsü burada koşmaz (headless çizim yok): `share_card_shots` ve A36.

const RESULT_SCENE: PackedScene = preload("res://scenes/ui/round_result.tscn")
const DIR: String = "user://qa_daily_share"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-11-04"
const OUTCOME: Dictionary = {"won": true, "day_key": DAY, "rewarded": true, "reward": 20, "score": 12480,
	"fail_reason": 0, "drops_used": 12, "drop_budget": 18, "target_tier": 5, "reached_tier": 5, "day_changed": false}

var _fails: int = 0
var _checks: int = 0
var _saved_data: Dictionary = {}
var _saved_locale: String = "en"
var _owner_state: Dictionary = {}
var _sent: Array = []


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	_saved_locale = Localization.current()
	Localization.apply("en", false)
	await get_tree().process_frame
	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	SaveManager.save_path = PATH
	get_window().size = Vector2i(720, 1280)
	_model()
	_seed_is_pinned()
	_languages()
	await _result_button()
	await _service()
	_teardown()
	_c("sahibin gerçek kaydı DEĞİŞMEDİ", _owner_snapshot() == _owner_state)
	print("\nSONUC: %d kontrol, %d hata" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _teardown() -> void:
	DailyShareService.send_override = Callable()
	DailyShareService.force_available = false
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	Localization.apply(_saved_locale, false)
	for path in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _model() -> void:
	print("-- model: içerik ve kişisel bilgi")
	var view: Dictionary = DailyShare.view_for(OUTCOME)
	var keys: Array = view.keys()
	keys.sort()
	_c("kart yalnız sonuç alanlarını taşır (kişisel bilgi girişi yok)", keys == ["date_text", "day_key", "drop_budget",
		"drops_used", "score", "score_text", "target_tier", "won"])
	_c("0 puan paylaşılmaz", not DailyShare.can_share({"day_key": DAY, "score": 0}))
	_c("geçersiz gün paylaşılmaz", not DailyShare.can_share({"day_key": "bugün", "score": 50}))
	_c("geçerli sonuç paylaşılır", DailyShare.can_share(OUTCOME))
	var extra: Dictionary = OUTCOME.duplicate()
	extra["nickname"] = "GIZLI_AD"
	_c("sonuca sızan fazla alan metne geçmez", not DailyShare.message(DailyShare.view_for(extra)).contains("GIZLI_AD"))
	_c("en tarih", DailyShare.date_text(DAY) == "November 4, 2026")
	Localization.apply("es", false)
	_c("es tarih", DailyShare.date_text(DAY) == "4 de noviembre de 2026")
	Localization.apply("en", false)
	_c("kirli skor negatife düşmez", int(DailyShare.view_for({"score": -5})["score"]) == 0)


func _seed_is_pinned() -> void:
	print("-- gün / sürüm: dizi kilitli, saat dilimi ve dilden bağımsız")
	var first: Array[int] = DailyChallenge.sequence("2026-10-01", 18)
	_c("test vektörü (sürümler arası aynı)", first == [1, 3, 1, 1, 3, 2, 2, 3, 2, 1, 3, 3, 1, 2, 1, 2, 3, 2])
	_c("önek değişmedi", DailyChallenge.SEQUENCE_PREFIX == "sm-dc-v1")
	Localization.apply("tr", false)
	_c("dil diziyi değiştirmez", DailyChallenge.sequence("2026-10-01", 18) == first)
	Localization.apply("en", false)
	_c("başka gün başka dizi", DailyChallenge.sequence("2026-10-02", 18) != first)
	_c("preset yalnız takvim gününden", DailyChallenge.preset_for(DAY) == DailyChallenge.preset_for(DAY)
		and DailyChallenge.weekday_index(DAY) == 2)


func _languages() -> void:
	print("-- 7 dil: metin, tarih, kart kutuları")
	for locale: String in Localization.SUPPORTED:
		Localization.apply(locale, false)
		var outcome: Dictionary = OUTCOME.duplicate()
		outcome["score"] = 9999999
		var view: Dictionary = DailyShare.view_for(outcome)
		var message: String = DailyShare.message(view)
		_c("%s: metin skor + tarih + oyun adı + bağlantı" % locale, message.contains(view["score_text"])
			and message.contains(view["date_text"]) and message.contains(DailyShare.GAME_NAME)
			and message.contains(DailyShare.STORE_URL) and not message.contains("%"))
		for key: String in [DailyShare.BUTTON, DailyShare.CHOOSER, DailyShare.INVITE, DailyShare.MESSAGE]:
			_c("%s: %s çevrili" % [locale, key], Localization.t(key) != key)
		for won: bool in [true, false]:
			outcome["won"] = won
			var card := ShareCard.new()
			card.present(DailyShare.view_for(outcome))
			var font: Font = UiKit.theme().get_font("font", &"LabelTitle")
			var ok: bool = true
			for id: StringName in card.labels:
				var label: Label = card.labels[id]
				if id == &"invite":
					continue
				var width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
					label.get_theme_font_size("font_size")).x
				if width > label.size.x + 0.5:
					ok = false
					print("    taşan: %s %s %.0f > %.0f" % [locale, id, width, label.size.x])
			_c("%s: kart satırları kutuda (%s)" % [locale, "won" if won else "fail"], ok)
			card.free()
	Localization.apply("en", false)


func _result_button() -> void:
	print("-- sonuç ekranı: PAYLAŞ")
	var result: Node = RESULT_SCENE.instantiate()
	add_child(result)
	await get_tree().process_frame
	var share_host: Control = result._share_host
	result.show_challenge_result(OUTCOME)
	await get_tree().process_frame
	_c("Android dışı (eklenti yok): düğme gizli", not share_host.visible)
	DailyShareService.force_available = true
	result.show_challenge_result(OUTCOME)
	await get_tree().process_frame
	_c("başarı: düğme görünür, metin çevrili", share_host.visible and result._share.text == "SHARE")
	_c("skor çipi kartla aynı", result._score_chip.visible and _chip_text(result._score_chip) == GameplayHud._thousands(12480))
	var got: Array = []
	result.challenge_share_requested.connect(func(outcome: Dictionary) -> void: got.append(outcome))
	result._on_share_pressed()
	_c("basış sonucu olduğu gibi taşır", got.size() == 1 and int(got[0]["score"]) == 12480 and got[0]["day_key"] == DAY)
	var failed: Dictionary = OUTCOME.duplicate()
	failed["won"] = false
	failed["rewarded"] = false
	failed["reward"] = 0
	failed["fail_reason"] = DailyChallenge.FailReason.OVERFLOW
	result.show_challenge_result(failed)
	await get_tree().process_frame
	_c("kayıp: düğme görünür, tekrar dene korunur", share_host.visible and result._secondary.visible)
	failed["score"] = 0
	result.show_challenge_result(failed)
	await get_tree().process_frame
	_c("0 puan: düğme gizli", not share_host.visible)
	result.show_result(load("res://resources/levels/level_05.tres"), true, 900, 3, [] as Array[ChestReward], false, false, 5)
	await get_tree().process_frame
	_c("normal level sonucunda düğme yok", not share_host.visible)
	result.queue_free()
	await get_tree().process_frame
	DailyShareService.force_available = false


func _service() -> void:
	print("-- akış: tek menü, kayda dokunmaz")
	SaveManager.data = SaveManager.DEFAULT_DATA.duplicate(true)
	SaveManager.save_game()
	var before: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	var dough: int = SaveManager.dough()
	var missions: Variant = SaveManager.data.get("missions")
	var service := DailyShareService.new()
	add_child(service)
	DailyShareService.send_override = func(path: String, text: String, title: String) -> bool:
		_sent.append([path, text, title])
		return true
	service.call("share", OUTCOME)
	var second: bool = await service.share(OUTCOME)
	_c("çift dokunuş reddedilir", service.is_busy() and not second)
	while service.is_busy():
		await get_tree().process_frame
	_c("tek menü açıldı", _sent.size() == 1)
	_c("menü metni skorlu", _sent.size() == 1 and String(_sent[0][1]).contains(GameplayHud._thousands(12480)))
	_c("menü başlığı çevrili", _sent.size() == 1 and _sent[0][2] == Localization.t(DailyShare.CHOOSER))
	_c("kayıt baytları aynı", FileAccess.get_file_as_bytes(PATH) == before)
	_c("Hamur ve görevler aynı", SaveManager.dough() == dough and SaveManager.data.get("missions") == missions)
	_sent.clear()
	var rejected: bool = await service.share({"day_key": DAY, "score": 0})
	_c("paylaşılamaz sonuç menü açmaz", not rejected and _sent.is_empty())
	service.queue_free()
	await get_tree().process_frame


func _chip_text(chip: Control) -> String:
	return (chip.get_meta(&"value_label") as Label).text


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for path in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	return out
