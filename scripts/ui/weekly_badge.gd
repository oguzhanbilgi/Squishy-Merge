class_name WeeklyBadge
extends RefCounted
## Haftalık Etkinlik rozeti (pencere + Profil, TEK görünüm): kazanılan tam renk + beyaz halka + kupa, kilitli soluk lavanta + kilit.
## Düz daire: yıldız patlaması sanatı tonlanınca okunmuyordu.

const SIZE: float = 96.0
const TINTS: Dictionary = {
	WeeklyEvent.BRONZE: Color("d98a4e"),
	WeeklyEvent.SILVER: Color("aab7d4"),
	WeeklyEvent.GOLD: Color("ffc93c"),
}
const LOCKED_TINT: Color = Color("e6e0f4")
const LOCKED_RING: Color = Color("cfc6e6")
const LOCKED_ICON: Color = Color("a79bcb")
const TROPHY_ICON: String = "trophy"
const LOCK_ICON: String = "lock"


## `caption`: rozetin altındaki sayı metni (puan eşiği / "×3"). Rozet dairesi `holder` meta'sında (kutlama).
## vc10: `festival` true → Festival tonları (kırmızı / altın fener, ejder).
static func make(id: StringName, name_key: String, earned: bool, caption: String, festival: bool = false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "Badge_%s" % String(id)  # i18n-ok düğüm adı
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(SIZE, SIZE)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(holder)
	box.set_meta(&"holder", holder)
	box.set_meta(&"earned", earned)
	var disc := Panel.new()
	disc.set_anchors_preset(Control.PRESET_FULL_RECT)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = (Festival.tint(id) if festival else TINTS[id]) if earned else LOCKED_TINT
	style.set_corner_radius_all(int(SIZE * 0.5))
	style.set_border_width_all(6)
	style.border_color = Color.WHITE if earned else LOCKED_RING
	style.shadow_color = Color(0.16, 0.1, 0.36, 0.28 if earned else 0.0)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0.0, 3.0)
	disc.add_theme_stylebox_override("panel", style)
	holder.add_child(disc)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(center)
	center.add_child(UiKit.icon(TROPHY_ICON if earned else LOCK_ICON, 48 if earned else 38, Color.WHITE if earned else LOCKED_ICON))
	var name_label := UiKit.label(Localization.t(name_key), &"LabelBadge", HORIZONTAL_ALIGNMENT_CENTER)
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY if earned else UiTokens.TEXT_SECONDARY)
	box.add_child(name_label)
	var count_label := UiKit.label(caption, &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	count_label.name = "Caption"
	count_label.add_theme_font_size_override("font_size", 15)
	count_label.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	box.add_child(count_label)
	return box
