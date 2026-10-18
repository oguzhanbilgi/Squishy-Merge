class_name UiToggle
extends Button
## Ayarlar anahtarı (M8.5-10): pill ray + kayan yuvarlak topuz.
##
## Free Casual GUI'nin "Pannel_time" anahtarı biçim referansı; asset
## olarak kullanılmadı (krem/turuncu, paletin dışında). Burada tema
## `ToggleOn` / `ToggleOff` stylebox'larıyla çiziliyor — nane = açık.
##
## `toggle_mode` açık bir Button: dokunma alanı 88x48, durum `button_pressed`.
## Topuz `_knob` (0..1) ile kayıyor, tween ile 0.14 sn.
##
## M8.6-01: ray variation'ları ve topuz dokusu dışarıdan verilebiliyor
## (`UiKit.switch_toggle` → `SwitchOn`/`SwitchOff` + LayerLab topuz);
## varsayılanlar M8.5 ayarlar panelini aynen korur.
##
## TASK/064: `track_size` verilirse ray (+ topuz) o ölçüde, düğmenin ORTASINA çizilir; düğmenin kendisi (dokunma
## alanı) daha büyük olabilir — Ayarlar anahtarı görseli 96×52 kalır, dokunma alanı V3 kart içi kompakt hedefe (64 px
## yükseklik) büyür. Verilmezse (sıfır) ray düğmenin tamamını kaplar (eski davranış birebir).

const TRACK_SIZE: Vector2 = Vector2(88.0, 48.0)
const KNOB_RADIUS: float = 18.0
const KNOB_INSET: float = 6.0
const SLIDE_TIME: float = 0.14

## Ray stylebox'larının tema variation'ları.
var on_variation: StringName = &"ToggleOn"
var off_variation: StringName = &"ToggleOff"
## Verilirse topuz daire yerine bu dokuyla çizilir (9-slice değil; en/boy
## korunarak KNOB_RADIUS*2 yüksekliğe ölçeklenir).
var knob_texture: Texture2D = null
## Görünen ray ölçüsü (TASK/064); sıfır = düğmenin tamamı.
var track_size: Vector2 = Vector2.ZERO

var _knob: float = 0.0
## Süren topuz animasyonu (`set_on` onu durdurur: anında kurulan durum animasyonca ezilmesin).
var _slide: Tween
var _track_on: StyleBox
var _track_off: StyleBox


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = TRACK_SIZE
	# Kendi çizimimiz var; temanın buton yüzeyi görünmesin.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _ready() -> void:
	_track_on = get_theme_stylebox("panel", on_variation)
	_track_off = get_theme_stylebox("panel", off_variation)
	_knob = 1.0 if button_pressed else 0.0
	toggled.connect(_on_toggled)
	# Anahtarin kendi sesi var (ayarlar paneli); evrensel tik'i alma.
	UiMotion.attach_press(self, false)
	queue_redraw()


func set_on(on: bool) -> void:
	set_pressed_no_signal(on)
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_knob = 1.0 if on else 0.0
	queue_redraw()


## ScrollContainer içinde (M8.6-08 Ayarlar, `MOUSE_FILTER_PASS`): kaydırma
## başlayınca BaseButton basışı iptal eder ama `button_up` yaymaz — basış
## ölçeği (0.94) burada bırakılır (Koleksiyon kartı deseni, M8.6-06).
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		UiMotion.release(self)


## Topuz anahtarın ŞU ANKİ durumuna kayar (yayılan değere değil): kendisinden önce bağlı bir işleyici geçersiz bir
## dokunuşu reddedip anahtarı `set_on` ile geri aldıysa (TASK/055 Ayarlar) topuz da yerinde kalır; sonra bağlı bir
## işleyicinin `set_on`'u da bu animasyonu durdurur — geri alma bağlantı sırasından bağımsız.
func _on_toggled(_on: bool) -> void:
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_slide = create_tween()
	_slide.tween_method(_set_knob, _knob, 1.0 if button_pressed else 0.0, SLIDE_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_knob(value: float) -> void:
	_knob = value
	queue_redraw()


func _draw() -> void:
	# Pasif anahtar butunuyle soluk (ray + topuz); yalniz farkliysa yaz,
	# modulate degisimi yeniden cizim tetiklemesin.
	var target_alpha: float = 0.55 if disabled else 1.0
	if not is_equal_approx(modulate.a, target_alpha):
		modulate.a = target_alpha
	var rect: Rect2 = track_rect()
	# Kapalıdan açığa geçerken iki ray üst üste soluyor: renk sıçramasın.
	draw_style_box(_track_off, rect)
	if _knob > 0.0:
		var on_box := _track_on as StyleBoxFlat
		if on_box != null:
			var faded := on_box.duplicate() as StyleBoxFlat
			faded.bg_color.a = on_box.bg_color.a * _knob
			faded.border_color.a = on_box.border_color.a * _knob
			draw_style_box(faded, rect)
		var on_tex := _track_on as StyleBoxTexture
		if on_tex != null:
			var faded_tex := on_tex.duplicate() as StyleBoxTexture
			faded_tex.modulate_color.a = on_tex.modulate_color.a * _knob
			draw_style_box(faded_tex, rect)
	var travel: float = rect.size.x - 2.0 * (KNOB_INSET + KNOB_RADIUS)
	var center := Vector2(rect.position.x + KNOB_INSET + KNOB_RADIUS + travel * _knob, rect.get_center().y)
	if knob_texture != null:
		# Doku golgesini kendi tasiyor; yukseklik = topuz capi + tasma payi.
		var tex_size: Vector2 = knob_texture.get_size()
		var height: float = KNOB_RADIUS * 2.0 + 8.0
		var width: float = height * tex_size.x / tex_size.y
		var top_left := center - Vector2(width * 0.5, KNOB_RADIUS + 3.0)
		draw_texture_rect(knob_texture, Rect2(top_left, Vector2(width, height)), false,
			Color(1, 1, 1, 0.92 if disabled else 1.0))
		return
	draw_circle(center + Vector2(0, 2), KNOB_RADIUS, Color(0, 0, 0, 0.18))
	draw_circle(center, KNOB_RADIUS, Color(1, 1, 1, 0.92 if disabled else 1.0))


## Görünen ray dikdörtgeni (kontrol koordinatı): `track_size` verildiyse düğmenin ortasında, yoksa düğmenin tamamı.
func track_rect() -> Rect2:
	if track_size.x <= 0.0 or track_size.y <= 0.0:
		return Rect2(Vector2.ZERO, size)
	var box: Vector2 = Vector2(minf(track_size.x, size.x), minf(track_size.y, size.y))
	return Rect2((size - box) * 0.5, box)
