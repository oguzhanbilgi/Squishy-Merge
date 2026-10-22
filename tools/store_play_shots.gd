extends Node
## Release factory — Google Play gameplay screenshots from GENUINE play: the real `main.tscn`, the real level start, the
## production HUD and physics; the project's own bot (`tools/bot_brain.gd`) chooses every drop from the real drop bag.
## Nothing is staged — frames are taken when something happens (tier >= 6 merge, x3+ combo, periodic board).
## Dev tool, cannot run `--headless`. The save is redirected to `user://qa_store_play_shots/` (showcase progress: endless
## unlocked, a few powers), the owner's save family is compared byte-for-byte at the end.
##   godot --resolution 1080x1920 --path . res://tools/store_play_shots.tscn -- <out_dir> [lang=en|tr] [seconds=170] [seed=7707]
## Output: <out_dir>/play_<NN>_<reason>_t<sec>s[_fK].png (RGB) · exit 0 ok · 3 owner save changed · 4 headless · 5 size

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const BOT_BRAIN := preload("res://tools/bot_brain.gd")
const SIZE := Vector2i(1080, 1920)
const DIR: String = "user://qa_store_play_shots"
const PATH: String = DIR + "/save.json"
const DAY: String = "2026-10-01"
const LEVEL: String = "res://resources/levels/endless.tres"
## A drop every 54 physics frames (~0.9 s) — a calm human pace that still builds combos.
const DROP_EVERY: int = 54

var _out: String = ""
var _seconds: float = 170.0
var _seed: int = 7707
var _main: Node2D
var _saved_data: Dictionary = {}
var _owner_state: Dictionary = {}
var _merge_log: Array = []
var _shots: int = 0
var _bad_size: int = 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("STORE-PLAY ERROR: cannot run --headless")
		get_tree().quit(4)
		return
	preload("res://tools/shot_lang.gd").apply_from_args()
	DailyRewards.auto_popup_enabled = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://store_play_shots")
	for arg in args:
		if arg.begins_with("seconds="):
			_seconds = float(arg.trim_prefix("seconds="))
		elif arg.begins_with("seed="):
			_seed = int(arg.trim_prefix("seed="))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(SIZE)
	Engine.max_fps = 60
	await get_tree().process_frame
	await get_tree().process_frame

	_owner_state = _owner_snapshot()
	_saved_data = SaveManager.data.duplicate(true)
	DirAccess.make_dir_recursive_absolute(DIR)
	_clean()
	SaveManager.save_path = PATH
	DailyRewards.clock_override = DAY
	_showcase()
	SaveManager.save_game()
	GameState.merge_performed.connect(func(tier: int, _p: Vector2) -> void: _merge_log.append(tier))

	_main = MAIN_SCENE.instantiate()
	_main.set("quit_suppressed", true)
	add_child(_main)
	await get_tree().create_timer(0.6).timeout
	_main._start_level(load(LEVEL))
	await get_tree().process_frame
	await get_tree().process_frame
	_main._board.round_finished.disconnect(_main._on_round_finished)
	await get_tree().create_timer(0.5).timeout
	await _play()

	_main.queue_free()
	await get_tree().process_frame
	DailyRewards.clock_override = ""
	SaveManager.save_path = SaveManager.SAVE_PATH
	SaveManager.data = _saved_data.duplicate(true)
	_clean()
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)
	var intact: bool = _owner_snapshot() == _owner_state
	print("STORE-PLAY-DONE %d shots -> %s  owner save byte-identical: %s" % [_shots, _out, intact])
	get_tree().quit(3 if not intact else (5 if _bad_size > 0 else 0))


func _play() -> void:
	var board: Node2D = _main._board
	seed(_seed)
	var frames: int = int(_seconds * 60.0)
	var last_shot: int = -9999
	var combo_shots: int = 0
	var seen: int = 0
	for f in frames:
		await get_tree().physics_frame
		if board.is_finished() or board.is_fail_pending():
			break
		if board._drop_cooldown <= 0.0 and not board._is_paused() and f % DROP_EVERY == 0:
			board._set_aim(BOT_BRAIN.pick_x(board, board._pending_tier))
			board._drop()
		var reason: String = ""
		var big: bool = false
		for k in range(seen, _merge_log.size()):
			if int(_merge_log[k]) >= 6:
				reason = "merge_t%d" % int(_merge_log[k])
				big = true
		seen = _merge_log.size()
		# combos only once the container has filled up a bit (an empty board is not a representative store frame)
		if reason.is_empty() and f >= 1800 and board._combo_count >= 3 and combo_shots < 8:
			reason = "combo_x%d" % board._combo_count
		if reason.is_empty() and f >= 2400 and f % 900 == 0:
			reason = "board"
		if reason.is_empty() or (not big and f - last_shot < 40) or _shots >= 60:
			continue
		last_shot = f
		if reason.begins_with("combo"):
			combo_shots += 1
		var tag: String = "play_%02d_%s_t%03ds" % [_shots, reason, int(float(f) / 60.0)]
		if big:
			# burst: 3, 8 and 14 physics frames after the merge (pop, squash, settle)
			var at: int = 0
			for off in [3, 8, 14]:
				await _wait_physics(off - at)
				at = off
				await _shot("%s_f%02d" % [tag, off])
		else:
			await _wait_physics(3)
			await _shot(tag)
	print("STORE-PLAY score %d, max tier %d" % [GameState.score, board.max_tier_reached()])


func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != SIZE:
		_bad_size += 1
		print("STORE-PLAY SIZE ERROR %s %s" % [name, img.get_size()])
		return
	img.convert(Image.FORMAT_RGB8)
	var err: int = img.save_png(_out.path_join(name + ".png"))
	_shots += 1
	print("SHOT %s %s.png" % ["OK" if err == OK else "ERR", name])


func _showcase() -> void:
	var data: Dictionary = SaveManager.DEFAULT_DATA.duplicate(true)
	data["highest_level_unlocked"] = 11
	data["level_stars"] = {"1": 3, "2": 3, "3": 2, "4": 3, "5": 2, "6": 3, "7": 2, "8": 2, "9": 3, "10": 2}
	data["dough"] = 335
	data["onboarding_completed"] = true
	data["onboarding_completed_day"] = ""
	data["powerup_starter_granted"] = true
	data["age_ad_band"] = "ADULT"
	data["last_login_date"] = DAY
	data["endless_high_score"] = 12480
	data["powerups"] = {"bomb": 3, "upgrade": 2, "shake": 2, "clear_small": 2}
	data["daily_rewards"] = {"day_key": DAY, "free_chest_claimed": true, "ad_chests_claimed": 2,
		"dough_ad_claimed": true, "popup_seen_day": DAY, "last_seen_day_key": DAY}
	SaveManager.data = data


func _clean() -> void:
	for p: String in [PATH, PATH + SaveFile.TEMP_SUFFIX, PATH + SaveFile.BACKUP_SUFFIX]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _owner_snapshot() -> Dictionary:
	var out: Dictionary = {}
	for p: String in [SaveManager.SAVE_PATH, SaveManager.SAVE_PATH + SaveFile.TEMP_SUFFIX,
			SaveManager.SAVE_PATH + SaveFile.BACKUP_SUFFIX]:
		out[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return out
