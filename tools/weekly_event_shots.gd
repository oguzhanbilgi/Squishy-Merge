extends Node
## Haftalık Etkinlik penceresi çekimleri. Dev aracı; `--headless` İLE ÇALIŞMAZ. Kayda dokunmaz.
## Kullanım: godot --resolution 720x1280 --path . res://tools/weekly_event_shots.tscn -- <çıktı klasörü>

const BG: Color = Color("3a2a7c")
const TUESDAY: String = "2026-11-03"
const SUNDAY: String = "2026-11-08"


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("HATA: --headless ile çalışmaz.")
		get_tree().quit(4)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://weekly_shots")
	DirAccess.make_dir_recursive_absolute(out)
	var saved: String = Localization.current()
	get_window().size = Vector2i(720, 1280)
	var back := ColorRect.new()
	back.color = BG
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cases: Array = [
		["01_start", "tr", TUESDAY, 12, 1, 0, []],
		["02_mid", "tr", TUESDAY, 74, 6, 2, ["2026-11-02", "2026-11-03"]],
		["03_gold", "tr", SUNDAY, 120, 12, 5, ["2026-11-02", "2026-11-03", "2026-11-04", "2026-11-05"]],
		["04_mid_en", "en", TUESDAY, 74, 6, 2, ["2026-11-02", "2026-11-03"]],
		["05_mid_de", "de", TUESDAY, 74, 6, 2, ["2026-11-02", "2026-11-03"]],
		# vc10 §5.13.1: Ay Yeni Yılı Festivali haftası (2027-02-01 – 02-14).
		["06_festival_tr", "tr", "2027-02-03", 120, 9, 3, ["2027-02-01", "2027-02-02"]],
		["07_festival_en", "en", "2027-02-03", 74, 6, 2, ["2027-02-01"]],
	]
	for case: Array in cases:
		Localization.apply(case[1], false)
		var overlay := WeeklyEventOverlay.new()
		add_child(overlay)
		await get_tree().process_frame
		var block: Dictionary = WeeklyEvent.default_block()
		block[WeeklyEvent.KEY_WEEK] = Missions.week_start(case[2])
		block[WeeklyEvent.KEY_DAYS] = case[6]
		var missions: Dictionary = Missions.fresh_state(case[2])
		missions[Missions.KEY_WEEKLY_PROGRESS] = {"weekly_merges": case[3], "weekly_rounds": case[4], "weekly_clears": case[5]}
		overlay.open_event(WeeklyEvent.view(missions, block, case[2]))
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var path: String = "%s/weekly_%s.png" % [out, case[0]]
		print(path, " ", get_viewport().get_texture().get_image().save_png(path), " ", overlay.view()["points"])
		overlay.queue_free()
		await get_tree().process_frame
	Localization.apply(saved, false)
	get_tree().quit(0)
