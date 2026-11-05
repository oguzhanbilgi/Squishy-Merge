class_name DailyShareService
extends Node
## Paylaşım akışı (Main sahibi): kartı ekran dışında çizer, tek PNG'ye yazar, yerel menüyü açar. Kart çizilemezse
## (ör. bellek) yalnız metinle devam eder. Kayda, Hamur'a, görevlere DOKUNMAZ.

signal finished(sent: bool)

## Testler / masaüstü çekimleri: gerçek Android yerine (path, text, title) -> bool.
static var send_override: Callable = Callable()
## Testler / masaüstü çekimleri: düğmeyi Android dışında da göster.
static var force_available: bool = false

var _busy: bool = false


static func available() -> bool:
	return force_available or AndroidShare.is_available()


func is_busy() -> bool:
	return _busy


## Çift dokunuş tek menü açar. Dönüş: menü başlatıldı mı.
func share(outcome: Dictionary) -> bool:
	if _busy or not DailyShare.can_share(outcome):
		return false
	_busy = true
	var view: Dictionary = DailyShare.view_for(outcome)
	var path: String = await render_card(view)
	var sent: bool = _send(path, DailyShare.message(view), Localization.t(DailyShare.CHOOSER))
	_busy = false
	finished.emit(sent)
	return sent


## Kartı `DailyShare.CARD_PATH`'e yazar; dönüş yol ya da "" (çizilemedi / yazılamadı — metinle devam).
func render_card(view: Dictionary) -> String:
	# Headless'ta çizim yok ve frame_post_draw gelmez (testler): metinle devam.
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		return ""
	var viewport := SubViewport.new()
	viewport.size = DailyShare.CARD_SIZE
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var card := ShareCard.new()
	card.present(view)
	viewport.add_child(card)
	add_child(viewport)
	# Kapsayıcılar bir karede yerleşir; çizim sonrası okunur.
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(DailyShare.CARD_DIR)
	if image.save_png(DailyShare.CARD_PATH) != OK:
		return ""
	return DailyShare.CARD_PATH


func _send(path: String, text: String, title: String) -> bool:
	if send_override.is_valid():
		return bool(send_override.call(path, text, title))
	return AndroidShare.send(path, text, title)
