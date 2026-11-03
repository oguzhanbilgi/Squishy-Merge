class_name EvolutionStrip
extends PanelContainer
## Evrim şeridi (M8.6-02): 8 gerçek gameplay tier'ı sırayla, küçük bir koyu
## tepside. Envanter DEĞİL — "neyi hedefliyorum?" sorusunu tek bakışta
## cevaplar. Metin yok.
##
## Okuma: erik bevel raf (`PanelStrip` + üst ışık); ulaşılmış tier'lar tam
## opak, ulaşılmamışlar hafif soluk (görünür kalır — motivasyon); bu
## round'da ulaşılan en yüksek tier yumuşak krem hale + %15 büyütme. Tier
## dokuları `DumplingVisual.TEXTURES` (owner sanatı) — başka bir kaynak yok.
## Neon seçim çerçevesi YOK.
##
## Level hedefi (quality/feel 2026-11-03, owner isteği — eskiden yalnız 16 px altın halka, okunmuyordu): hedef hücre
## metinsiz okunur — yuvarlak ALTIN çerçeve + arkada altın hale + köşede altın yıldız; hedef ulaşılmamışken sanat tam
## opak ve birkaç saniyede bir küçük bir zıplama ("burası"). Ulaşılınca zıplama durur, çerçeve / hale parlar, yıldız
## dolar — hedefin tamamlandığı da metinsiz okunur. Sonsuz modda hedef yok (hiçbiri görünmez).

## Tier dokuları: gameplay sprite'larının kendisi (owner sanatı).
const DUMPLING_VISUAL: GDScript = preload("res://scripts/game/dumpling_visual.gd")
const STAR_FILLED: Texture2D = preload("res://assets/visual/ui/icon_star_filled.png")
const STAR_EMPTY: Texture2D = preload("res://assets/visual/ui/icon_star_empty_soft.png")
## Ulaşılmamış tier'ın opaklığı.
const UNREACHED_ALPHA: float = 0.72
## Kutu ölçüleri: tier 1 küçük, tier 8 büyük — ilerleme hissi.
const ART_MIN: float = 34.0
const ART_MAX: float = 50.0
## Ulaşılan tier'ın büyütmesi ve hale rengi.
const REACHED_SCALE: float = 1.15
const HALO_COLOR: Color = Color(UiTokens.CREAM, 0.42)
## Hedef hücre: çerçeve ve hale (ulaşılmamış / ulaşılmış), köşe yıldızı, zıplama.
const GOAL_FRAME_PAD: Vector2 = Vector2(9.0, 5.0)
const GOAL_FRAME_RADIUS: float = 16.0
const GOAL_GLOW_COLOR: Color = Color(UiTokens.GOLD, 0.30)
const GOAL_GLOW_DONE_COLOR: Color = Color(UiTokens.GOLD_BRIGHT, 0.50)
const GOAL_STAR_SIZE: float = 20.0
const GOAL_HOP: float = 5.0
const GOAL_HOP_UP: float = 0.14
const GOAL_HOP_DOWN: float = 0.22
const GOAL_HOP_REST: float = 1.4

var _cells: Array[Control] = []
var _arts: Array[TextureRect] = []
var _glows: Array[Control] = []
## Hedef köşe yıldızı (eski küçük altın halkanın yerinde) — yalnız hedef hücrede görünür.
var _targets: Array[Control] = []
var _goal_frames: Array[Control] = []
var _goal_glows: Array[Control] = []
## Sanatların merkez-çapalı dinlenme ofsetleri (zıplama buradan, buraya).
var _art_rest: Array[float] = []
var _reached: int = 0
var _target: int = 0
var _hop: Tween
var _hop_index: int = -1
var _motion_paused: bool = false
## Hedef çerçevesinin iki hâli (V3 düz kutu: ince altın kenar + çok hafif altın iç): ulaşılmamış / ulaşılmış.
var _frame_open: StyleBoxFlat
var _frame_done: StyleBoxFlat


func _ready() -> void:
	theme_type_variation = &"PanelStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Raf üst ışığı (UiKit.plate ile aynı katman).
	var light := UiKit.patch("panel_bevel_light", Color(1, 1, 1, 0.14))
	light.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	light.offset_bottom = 28.0
	add_child(light)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_frame_open = UiKit.v3_box(Color(UiTokens.GOLD, 0.12), GOAL_FRAME_RADIUS, Color(UiTokens.GOLD, 0.95), 3)
	_frame_done = UiKit.v3_box(Color(UiTokens.GOLD_BRIGHT, 0.24), GOAL_FRAME_RADIUS, UiTokens.GOLD_BRIGHT, 4)
	for i in TierConfig.MAX_TIER:
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size = Vector2(ART_MAX + 12.0, ART_MAX + 4.0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cell)
		var art_size: float = lerpf(ART_MIN, ART_MAX, float(i) / float(TierConfig.MAX_TIER - 1))
		var half: float = art_size * 0.5
		# Hedef halesi (en arkada) ve yuvarlak altın çerçeve — yalnız hedef hücrede.
		var goal_glow := UiKit.patch("popup_glow", GOAL_GLOW_COLOR)
		_center_box(goal_glow, half + 16.0, half + 12.0)
		goal_glow.visible = false
		cell.add_child(goal_glow)
		var glow := UiKit.patch("btn_circle_flat", HALO_COLOR)
		_center_box(glow, half + 6.0, half + 6.0)
		glow.visible = false
		cell.add_child(glow)
		var frame := Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _frame_open)
		_center_box(frame, half + GOAL_FRAME_PAD.x, half + GOAL_FRAME_PAD.y)
		frame.visible = false
		cell.add_child(frame)
		var art := UiKit.art(DUMPLING_VISUAL.TEXTURES[i], art_size)
		_center_box(art, half, half)
		art.pivot_offset = Vector2(art_size, art_size) * 0.5
		cell.add_child(art)
		# Hedef yıldızı: çerçevenin sağ üst köşesinde (eski 16 px halkanın yerinde, daha büyük ve dolabilen).
		var mark := UiKit.art(STAR_EMPTY, GOAL_STAR_SIZE)
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var sx: float = half + GOAL_FRAME_PAD.x - GOAL_STAR_SIZE * 0.55
		var sy: float = -half - GOAL_FRAME_PAD.y - GOAL_STAR_SIZE * 0.35
		mark.offset_left = sx
		mark.offset_top = sy
		mark.offset_right = sx + GOAL_STAR_SIZE
		mark.offset_bottom = sy + GOAL_STAR_SIZE
		mark.pivot_offset = Vector2(GOAL_STAR_SIZE, GOAL_STAR_SIZE) * 0.5
		mark.visible = false
		cell.add_child(mark)
		_cells.append(cell)
		_arts.append(art)
		_glows.append(glow)
		_targets.append(mark)
		_goal_frames.append(frame)
		_goal_glows.append(goal_glow)
		_art_rest.append(-half)
	_refresh()


## Merkez çapalı kutu: `hx` / `hy` yarı genişlik / yükseklik.
static func _center_box(node: Control, hx: float, hy: float) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	node.offset_left = -hx
	node.offset_top = -hy
	node.offset_right = hx
	node.offset_bottom = hy


## Bu round'da ulaşılan en yüksek tier (1..8). Yükselince kısa pop.
func set_reached(tier: int) -> void:
	tier = clampi(tier, 0, TierConfig.MAX_TIER)
	if tier == _reached:
		return
	var rose: bool = tier > _reached
	var was_goal_done: bool = goal_reached()
	_reached = tier
	_refresh()
	if rose and _reached >= 1:
		UiMotion.pop(_cells[_reached - 1], 1.25)
	if not was_goal_done and goal_reached():
		# Hedef ulaşıldı: yıldız dolar ve kısa bir pop (metin yok).
		UiMotion.pop(_targets[_target - 1], 1.5)


## Level hedefi (0 = hedef yok, sonsuz mod).
func set_target(tier: int) -> void:
	_target = clampi(tier, 0, TierConfig.MAX_TIER)
	_refresh()


func reached() -> int:
	return _reached


func target() -> int:
	return _target


## Hedef tier bu round'da ulaşıldı mı (hedef yoksa false).
func goal_reached() -> bool:
	return _target > 0 and _reached >= _target


## Hedef hücre şu an zıplıyor mu (ulaşılmamış hedefin "burası" işareti).
func goal_hopping() -> bool:
	return _hop != null and _hop.is_valid() and _hop.is_running()


func entry_count() -> int:
	return _arts.size()


func entry_texture(index: int) -> Texture2D:
	return _arts[index].texture


## Testler: hedef hücrenin çerçevesi / halesi / yıldızı.
func goal_frame(index: int) -> Control:
	return _goal_frames[index]


func goal_glow(index: int) -> Control:
	return _goal_glows[index]


func goal_star(index: int) -> TextureRect:
	return _targets[index] as TextureRect


func _refresh() -> void:
	var done: bool = goal_reached()
	for i in _arts.size():
		var tier: int = i + 1
		var is_goal: bool = tier == _target
		var reached_tier: bool = tier <= _reached
		# Hedef ulaşılmamışken de tam opak: hedef soluk kalmaz.
		_arts[i].self_modulate.a = 1.0 if reached_tier or is_goal else UNREACHED_ALPHA
		var current: bool = tier == _reached and _reached > 0
		_glows[i].visible = current and not is_goal
		_arts[i].scale = Vector2.ONE * (REACHED_SCALE if current else 1.0)
		_targets[i].visible = is_goal
		_goal_frames[i].visible = is_goal
		_goal_glows[i].visible = is_goal
		if is_goal:
			var star := _targets[i] as TextureRect
			star.texture = STAR_FILLED if done else STAR_EMPTY
			star.self_modulate = Color.WHITE if done else Color(UiTokens.GOLD, 0.95)
			_goal_frames[i].add_theme_stylebox_override("panel", _frame_done if done else _frame_open)
			_goal_glows[i].self_modulate = GOAL_GLOW_DONE_COLOR if done else GOAL_GLOW_COLOR
	_sync_hop(_hop_target())


## Zıplayacak hücre: ulaşılmamış hedef, hareket duraklatılmamışsa; yoksa -1.
func _hop_target() -> int:
	return _target - 1 if _target > 0 and not goal_reached() and not _motion_paused else -1


## Board her kare bildirir: pencere / mola / tutorial açıklaması / round bitişi sırasında hedef zıplaması durur ve
## sanat dinlenme yerine döner (donmuş board'un HUD'u da durur; dinlenmede süren tween yok — revive_refill_ui_test).
func set_motion_paused(paused: bool) -> void:
	if paused == _motion_paused:
		return
	_motion_paused = paused
	_sync_hop(_hop_target())


func motion_paused() -> bool:
	return _motion_paused


## Ulaşılmamış hedefin periyodik küçük zıplaması (tek döngülü tween; sanatın ofsetleri, ölçeğe dokunmaz — pop'larla
## çakışmaz). Hedef değişince / ulaşılınca durur ve sanat dinlenme yerine döner.
func _sync_hop(index: int) -> void:
	if index == _hop_index and (index < 0 or goal_hopping()):
		return
	if _hop != null and _hop.is_valid():
		_hop.kill()
	_hop = null
	if _hop_index >= 0 and _hop_index < _arts.size():
		_set_art_lift(_hop_index, 0.0)
	_hop_index = index
	if index < 0 or not is_inside_tree():
		return
	var art: TextureRect = _arts[index]
	var rest_top: float = _art_rest[index]
	var size_y: float = art.offset_bottom - art.offset_top
	_hop = create_tween().set_loops()
	_hop.tween_interval(GOAL_HOP_REST * 0.5)
	_hop.tween_method(func(v: float) -> void: _set_art_lift_raw(art, rest_top, size_y, v), 0.0, GOAL_HOP, GOAL_HOP_UP) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop.tween_method(func(v: float) -> void: _set_art_lift_raw(art, rest_top, size_y, v), GOAL_HOP, 0.0, GOAL_HOP_DOWN) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_hop.tween_interval(GOAL_HOP_REST * 0.5)


func _set_art_lift(index: int, lift: float) -> void:
	var art: TextureRect = _arts[index]
	_set_art_lift_raw(art, _art_rest[index], art.offset_bottom - art.offset_top, lift)


static func _set_art_lift_raw(art: TextureRect, rest_top: float, size_y: float, lift: float) -> void:
	if not is_instance_valid(art):
		return
	art.offset_top = rest_top - lift
	art.offset_bottom = rest_top - lift + size_y


func _enter_tree() -> void:
	if _hop_index >= 0 and not goal_hopping():
		var index: int = _hop_index
		_hop_index = -1
		_sync_hop(index)
