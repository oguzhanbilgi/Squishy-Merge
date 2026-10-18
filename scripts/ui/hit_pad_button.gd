class_name HitPadButton
extends Button
## TASK/064 — görseli DEĞİŞMEDEN dokunma alanı büyüyen düğme (V3 dokunma kuralı, UI_VISUAL_SYSTEM §27.1: ana kontrol
## 84 px = A36'da 48 dp, kart içi kompakt 64 px). Düğmenin çizimi ve yerleşim dikdörtgeni aynen kalır; yalnız
## `_has_point` (Viewport'un dokunuş seçimi + BaseButton'ın "parmak hâlâ içeride mi" kontrolü) `hit_pad` kadar dışarı
## taşar. Güç madalyonunun (TASK/060: 86×92 dokunma alanı, içinde daha küçük madalyon) aynı fikri; burada dokunma alanı
## görselden büyük olduğu için düğmenin kendisi değil, sınaması genişler.
##
## Kullanım: düğmeyi kuran kod bu sınıfı doğrudan kurar (`HitPadButton.new()`), ya da paylaşılan bir kurucunun
## (`UiKit.hud_icon_button`, `ScreenTopBar` eylemi) döndürdüğü SCRIPTSİZ düğmeye `extend_to` ile takılır — görünüm,
## tema, sinyal bağlantıları ve GestureGuard sahipliği aynen kalır. Çağıran, büyüyen alanın komşu dokunma alanlarına
## girmediğini kendi yerleşiminde garanti eder (HUD: `GameplayLayout.corner_hit_rects`).

## Görsel dikdörtgenin dışına taşan dokunma payı: (sol, üst, sağ, alt) — kontrol pikseli.
var hit_pad: Vector4 = Vector4.ZERO


## Düğmenin dokunma alanını görsel kutusu `visual` çevresinde en az `target` × `target` kareye (ortalı) büyütür.
## Scriptsiz düz bir Button'a bu sınıf takılır (başka bir script taşıyan düğmeye dokunulmaz → null).
static func extend_to(button: Button, visual: Vector2, target: float) -> HitPadButton:
	var px: float = maxf((target - visual.x) * 0.5, 0.0)
	var py: float = maxf((target - visual.y) * 0.5, 0.0)
	return extend(button, Vector4(px, py, px, py))


static func extend(button: Button, pad: Vector4) -> HitPadButton:
	if button == null:
		return null
	if button.get_script() == null:
		button.set_script(HitPadButton)
	var padded := button as HitPadButton
	if padded == null:
		push_error("HitPadButton.extend: %s başka bir script taşıyor — dokunma alanı büyütülmedi" % button.name)
		return null
	padded.hit_pad = pad
	return padded


func _has_point(point: Vector2) -> bool:
	return hit_rect_local().has_point(point)


## Dokunma alanı (kontrol koordinatı).
func hit_rect_local() -> Rect2:
	return Rect2(-hit_pad.x, -hit_pad.y, size.x + hit_pad.x + hit_pad.z, size.y + hit_pad.y + hit_pad.w)


## Dokunma alanı (tuval / ekran koordinatı; basış ölçeği dahil).
func hit_rect_global() -> Rect2:
	return get_global_transform() * hit_rect_local()
