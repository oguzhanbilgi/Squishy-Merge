class_name AndroidShare
extends RefCounted
## Android'in yerel paylaşım menüsü (ACTION_SEND + chooser). Yeni SDK / eklenti YOK: motorun AndroidRuntime eklentisi,
## JavaClassWrapper ve Godot kütüphanesinin kendi FileProvider'ı (`<paket>.fileprovider`, files-path = user://).
## İzin istemez; dosyaya okuma izni yalnız seçilen hedefe, tek seferlik verilir.

const RUNTIME: String = "AndroidRuntime"  # i18n-ok: Android singleton adı
const ACTION_SEND: String = "android.intent.action.SEND"  # i18n-ok: Android sabiti
const EXTRA_STREAM: String = "android.intent.extra.STREAM"  # i18n-ok: Android sabiti
const EXTRA_TEXT: String = "android.intent.extra.TEXT"  # i18n-ok: Android sabiti
const TYPE_PNG: String = "image/png"  # i18n-ok: MIME
const TYPE_TEXT: String = "text/plain"  # i18n-ok: MIME
const FLAG_GRANT_READ_URI: int = 1


static func is_available() -> bool:
	return OS.has_feature("android") and Engine.has_singleton(RUNTIME)


## Paylaşım menüsünü açar. `image_path` boşsa yalnız metin. Dönüş: menü başlatıldı mı (hedef seçildi mi bilinmez).
static func send(image_path: String, text: String, chooser_title: String) -> bool:
	if not is_available():
		return false
	var runtime: Object = Engine.get_singleton(RUNTIME)
	var activity: Variant = runtime.call("getActivity")
	var intent_class: Variant = JavaClassWrapper.wrap("android.content.Intent")  # i18n-ok: Java sınıfı
	if activity == null or intent_class == null:
		return false
	var intent: Variant = intent_class.call("Intent", ACTION_SEND)
	if intent == null:
		return false
	var uri: Variant = _uri_for(activity, image_path) if not image_path.is_empty() else null
	intent.call("putExtra", EXTRA_TEXT, text)
	if uri != null:
		intent.call("setType", TYPE_PNG)
		intent.call("putExtra", EXTRA_STREAM, uri)
		intent.call("addFlags", FLAG_GRANT_READ_URI)
		# Menünün önizlemesi ve izin aktarımı için ClipData (yoksa da paylaşım çalışır).
		var clip_class: Variant = JavaClassWrapper.wrap("android.content.ClipData")  # i18n-ok: Java sınıfı
		if clip_class != null:
			var clip: Variant = clip_class.call("newUri", activity.call("getContentResolver"), DailyShare.GAME_NAME, uri)
			if clip != null:
				intent.call("setClipData", clip)
	else:
		intent.call("setType", TYPE_TEXT)
	var chooser: Variant = intent_class.call("createChooser", intent, chooser_title)
	if chooser == null:
		return false
	var open: Callable = func() -> void:
		activity.call("startActivity", chooser)
	activity.call("runOnUiThread", runtime.call("createRunnableFromGodotCallable", open))
	return true


static func _uri_for(activity: Variant, image_path: String) -> Variant:
	var file_class: Variant = JavaClassWrapper.wrap("java.io.File")  # i18n-ok: Java sınıfı
	var provider: Variant = JavaClassWrapper.wrap("androidx.core.content.FileProvider")  # i18n-ok: Java sınıfı
	if file_class == null or provider == null:
		return null
	var file: Variant = file_class.call("File", ProjectSettings.globalize_path(image_path))
	if file == null:
		return null
	return provider.call("getUriForFile", activity, String(activity.call("getPackageName")) + ".fileprovider", file)
