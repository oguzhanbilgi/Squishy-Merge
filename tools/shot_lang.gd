extends RefCounted
## Çekim araçları için dil seçimi (yerelleştirme, 2026-10-20). Kullanıcı argümanlarında `lang=en` / `lang=tr` varsa o dil
## KAYDEDİLMEDEN uygulanır; yoksa açılış dili (kayıt → yoksa en) kalır. Araçlar `_ready` başında çağırır:
##   preload("res://tools/shot_lang.gd").apply_from_args()
## Diğer argümanların sırasını bozmaz (her araç bilinmeyen argümanı yok sayar).


static func apply_from_args() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("lang="):
			return Localization.apply(arg.substr(5), false)
	return Localization.current()
