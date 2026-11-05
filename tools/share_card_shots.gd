extends Node
## Paylaşım kartı çekimleri (`DailyShareService.render_card` — üretimle aynı çizim yolu). Dev aracı; `--headless` İLE ÇALIŞMAZ.
## Kayda dokunmaz. Kullanım: godot --path . res://tools/share_card_shots.tscn -- <çıktı klasörü>

const DAY: String = "2026-11-04"


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("HATA: --headless ile çalışmaz.")
		get_tree().quit(4)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() >= 1 else ProjectSettings.globalize_path("user://share_shots")
	DirAccess.make_dir_recursive_absolute(out)
	var saved: String = Localization.current()
	var service := DailyShareService.new()
	add_child(service)
	var code: int = 0
	for locale: String in Localization.SUPPORTED:
		for won: bool in [true, false]:
			Localization.apply(locale, false)
			var view: Dictionary = DailyShare.view_for({"won": won, "day_key": DAY, "score": 12480 if won else 3260,
				"drops_used": 12 if won else 18, "drop_budget": 18, "target_tier": 5})
			var path: String = await service.render_card(view)
			var name: String = "%s/card_%s_%s.png" % [out, locale, "win" if won else "fail"]
			if path.is_empty() or DirAccess.copy_absolute(ProjectSettings.globalize_path(path), name) != OK:
				print("HATA: ", name)
				code = 5
			else:
				print("ok ", name, " | ", DailyShare.message(view).replace("\n", " "))
	Localization.apply(saved, false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DailyShare.CARD_PATH))
	get_tree().quit(code)
