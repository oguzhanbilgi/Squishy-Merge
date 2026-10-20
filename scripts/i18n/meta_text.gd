class_name MetaText
extends RefCounted
## Grup B (meta ekranları: Koleksiyon, Profil, başarımlar, unvanlar, görevler, günlük ödüller, sandıklar, Meydan
## Okuma) yerelleştirme yardımcıları. Metinler `localization/meta.csv` (`keys,en,tr`); API `Localization`
## (t / bind / upper / locale_changed). Burada yalnız ortak, ekran-bağımsız küçük işler var.


## `UiKit.modal_shell` başlığını taşıyan etiket (kurdele ya da gövde içi başlık); yoksa null.
static func modal_title(frame: Control) -> Label:
	if frame == null:
		return null
	var heading: Variant = frame.get_meta(&"heading", null) if frame.has_meta(&"heading") else null
	if heading is Label:
		return heading
	var ribbon: Variant = frame.get_meta(&"ribbon", null) if frame.has_meta(&"ribbon") else null
	if ribbon is Control and (ribbon as Control).has_meta(&"title_label"):
		return (ribbon as Control).get_meta(&"title_label")
	return null


## Pencere başlığını anahtara bağlar (dil değişince kendiliğinden yeniden yazılır). Dönüş: frame.
static func bind_modal_title(frame: Control, key: String, args: Variant = null) -> Control:
	var label: Label = modal_title(frame)
	if label != null:
		Localization.bind(label, key, args)
	return frame


## Rarity alt başlığının (`SectionMarker.rarity`) hap yazısını uygulanan dilde yeniden yazar.
static func refresh_rarity_marker(row: Control, rarity: int) -> void:
	if row == null or not row.has_meta(&"title_label"):
		return
	(row.get_meta(&"title_label") as Label).text = SkinData.rarity_display_upper(rarity as SkinData.Rarity)
