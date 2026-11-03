class_name TutorialHints
extends Node
## Bağlamsal, TEK SEFERLİK oyun içi ipuçları (owner kararı 2026-11-03 — GAME_DESIGN §1.1,
## docs/TUTORIAL_SYSTEM.md §3.1). İlk açılış tutorial'ı kısaldı: tehlike çizgisi ve güçler artık
## art arda kartlarla değil, oyuncu o mekaniğe İLK KEZ rastladığında küçük bir ipucuyla anlatılır.
##
##   DANGER  ilk gerçek tehlike anı (board'un GERÇEK taşma sinyali `GameBoard.danger_started`:
##           oturmuş, birleşmeyen, yavaşlamış bir parça çizginin üstünde — düşen parça SAYILMAZ, a292914)
##           → çizgi halkalanır + "Parçaların bu çizginin üstünde kalmasına izin verme!"
##   POWERS  DANGER görüldükten SONRA, sonraki bir round'daki ilk tehlike anı (güçlerin açık olduğu
##           normal round) → güç tepsileri halkalanır + "Zorlanırsan güçler burada."
##           Oyuncu bir güç slotuna kendisi basarsa güçleri keşfetmiştir: ipucu GÖSTERİLMEDEN "görüldü".
##
## Kurallar: round başına EN ÇOK bir ipucu; ipucu girdiyi ASLA kilitlemez / board'u dondurmaz (kart ve
## halka dokunuş almaz), `SHOW_SEC` sonra ya da ekrana ilk dokunuşta (dokunuşu tüketmeden) kapanır;
## tutorial, mola, Ayarlar, devam / refill, sonuç, reklam ya da herhangi bir pencere açıkken gösterilmez,
## açılırsa anında kapanır. Yalnız normal round (meydan okumada yok).
##
## Kalıcılık: `user://tutorial_hints.cfg` (oyun kaydı DEĞİL — kayıt dosyaları faturalandırma kaydına
## sabitli; ReviewPrompt ile aynı desen). İpuçları yalnız KISA tutorial'ı bitiren (ya da atlayan)
## oyuncuda "kurulu"dur (`arm`): eski 4 kartlık tutorial'ı görmüş / onboarding'i migration'la geçmiş
## oyuncu dosyası olmadığı için hiçbir ipucu görmez. "Görüldü" GÖSTERMEDEN ÖNCE yazılır; yazılamazsa
## ipucu gösterilmez (her round yinelenmesin).

## Bir ipucu ekrana geldi / kapandı (test ve çekim kancası).
signal hint_shown(id: StringName)
signal hint_hidden(id: StringName)

const STATE_PATH: String = "user://tutorial_hints.cfg"
const SECTION: String = "hints"
const ARMED_KEY: String = "armed"
const DANGER: StringName = &"danger"
const POWERS: StringName = &"powers"
const ALL: Array[StringName] = [DANGER, POWERS]
## İpucu metni (core.csv — M8.10 kartlarının metinleri aynen, 7 dil).
const TEXTS: Dictionary = {DANGER: "TUT_DANGER", POWERS: "TUT_POWERS_TITLE"}
## Görünme süresi (sn); dokunuş daha önce kapatır.
const SHOW_SEC: float = 3.2
## İlk bu kadar süre dokunuşla kapanmaz: ipucunu doğuran anın süren parmağı onu hemen silmesin.
const TOUCH_GRACE_SEC: float = 0.6

## Testler zamanlayıcıyı hızlandırır (1.0 = gerçek süre).
static var time_scale: float = 1.0
## Testler: durum dosyası başka yere (boş = STATE_PATH).
static var state_path_override: String = ""

var _overlay: TutorialOverlay = null
## Main: şu an ipucu gösterilemez mi (tutorial / pencere / reklam / round türü).
var _blocked: Callable = Callable()
var _board: Node2D = null
var _active: StringName = &""
var _elapsed: float = 0.0
var _shown_this_round: bool = false


func setup(overlay: TutorialOverlay, blocked: Callable) -> void:
	_overlay = overlay
	_blocked = blocked


func _ready() -> void:
	set_process(false)
	set_process_input(false)


# --- Kalıcılık (statik; dosya yoksa her şey false) ---------------------------------

static func _path() -> String:
	return state_path_override if not state_path_override.is_empty() else STATE_PATH


static func _config() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(_path())
	return cfg


static func is_armed() -> bool:
	return bool(_config().get_value(SECTION, ARMED_KEY, false))


static func is_seen(id: StringName) -> bool:
	return bool(_config().get_value(SECTION, String(id), false))


## Kurulu ve henüz görülmemiş ipuçları.
static func pending() -> Array[StringName]:
	var out: Array[StringName] = []
	if not is_armed():
		return out
	for id: StringName in ALL:
		if not is_seen(id):
			out.append(id)
	return out


## Kısa tutorial bitti / atlandı (Main `_on_tutorial_completed`): ipuçları bu oyuncu için açılır. İdempotent —
## zaten kuruluysa dosyaya yazılmaz. Dönüş: bu çağrı yazdı mı.
static func arm() -> bool:
	var cfg: ConfigFile = _config()
	if bool(cfg.get_value(SECTION, ARMED_KEY, false)):
		return false
	cfg.set_value(SECTION, ARMED_KEY, true)
	return cfg.save(_path()) == OK


## "Görüldü" kalıcı yazılır. Dönüş: diske indi mi (inmediyse ipucu gösterilmez).
static func mark_seen(id: StringName) -> bool:
	var cfg: ConfigFile = _config()
	if bool(cfg.get_value(SECTION, String(id), false)):
		return true
	cfg.set_value(SECTION, String(id), true)
	return cfg.save(_path()) == OK


# --- Round bağlantısı --------------------------------------------------------------

## Main: yeni NORMAL round'un board'u (tutorial'dan doğan Level 1 dahil — koşullar sinyal anında okunur).
func attach(board: Node2D) -> void:
	detach()
	if board == null or not is_instance_valid(board):
		return
	_board = board
	_shown_this_round = false
	_board.danger_started.connect(_on_danger_started)
	_board.power_engaged.connect(_on_power_engaged)


## Board gidiyor (Main `_clear_board`): açık ipucu kapanır, bağlar kopar.
func detach() -> void:
	hide_hint()
	if _board != null and is_instance_valid(_board):
		if _board.danger_started.is_connected(_on_danger_started):
			_board.danger_started.disconnect(_on_danger_started)
		if _board.power_engaged.is_connected(_on_power_engaged):
			_board.power_engaged.disconnect(_on_power_engaged)
	_board = null


func active_hint() -> StringName:
	return _active


func is_showing() -> bool:
	return _active != &""


func hide_hint() -> void:
	if _active == &"":
		return
	var id: StringName = _active
	_active = &""
	set_process(false)
	set_process_input(false)
	if _overlay != null:
		_overlay.hide_overlay()
	hint_hidden.emit(id)


# --- Tetikleyiciler -----------------------------------------------------------------

func _on_danger_started() -> void:
	if _active != &"" or _shown_this_round or not is_armed() or not _can_show():
		return
	if not is_seen(DANGER):
		_show(DANGER)
	elif not is_seen(POWERS) and _board.powers_enabled():
		_show(POWERS)


## Oyuncu bir güç slotuna bastı (stoklu / stok 0 fark etmez): güçleri kendisi keşfetti — ipucu gerekmez.
func _on_power_engaged(_type: int) -> void:
	if not is_armed() or is_seen(POWERS):
		return
	mark_seen(POWERS)
	if _active == POWERS:
		hide_hint()


func _can_show() -> bool:
	if _overlay == null or _board == null or not is_instance_valid(_board):
		return false
	if _board.is_finished() or _board.is_play_paused():
		return false
	if _blocked.is_valid() and bool(_blocked.call()):
		return false
	return true


func _show(id: StringName) -> void:
	if not mark_seen(id):
		return
	var target: Rect2 = _board.tutorial_danger_rect() if id == DANGER else _board.tutorial_powers_rect()
	_active = id
	_elapsed = 0.0
	_shown_this_round = true
	_overlay.show_step({"body": Localization.t(String(TEXTS[id])), "dim": false, "target": target,
		"skip": false, "compact": true, "bounds": _board.tutorial_safe_band()})
	set_process(true)
	set_process_input(true)
	TutorialEvents.emit(&"tutorial_hint", {"hint": String(id)})
	hint_shown.emit(id)


func _process(delta: float) -> void:
	if _active == &"":
		set_process(false)
		return
	_elapsed += delta
	if not _can_show() or _elapsed >= SHOW_SEC * time_scale:
		hide_hint()


## Ekrana ilk dokunuş kapatır — olay TÜKETİLMEZ (aynı dokunuş nişan / bırakma / güç olarak çalışır).
func _input(event: InputEvent) -> void:
	if _active == &"" or _elapsed < TOUCH_GRACE_SEC * time_scale:
		return
	var touch := event as InputEventScreenTouch
	var mouse := event as InputEventMouseButton
	if (touch != null and touch.pressed) or (mouse != null and mouse.pressed):
		hide_hint()
