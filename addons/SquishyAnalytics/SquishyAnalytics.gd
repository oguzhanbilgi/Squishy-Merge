@tool
extends EditorPlugin
## SquishyAnalytics — birinci taraf Firebase Analytics Android eklentisi (owner kararı 2026-10-28; GAME_DESIGN §5.12).
## Kaynak: android_plugins/squishy_analytics/ (Gradle kütüphanesi, .gdignore'lu); AAR'lar bin/{debug,release}/.
## Export (yalnız Android):
##   - eklenti AAR'ı + firebase-analytics bağımlılığı (Firebase Android BoM 35.1.0 sürümü; Godot'un bağımlılık
##     kancası `platform()` BoM'u uygulayamadığından sürüm açıkça yazılı)
##   - owner'ın google-services.json'ından üretilen kaynak-yalnız yapılandırma AAR'ı (firebase_config.gd) —
##     dosya yoksa analitik o build'de KAPALI kalır (bir kez uyarı), build yine başarılı
##   - manifest: toplama başlangıçta KAPALI, reklam kimliği (AAID) / SSAID toplanmaz, rıza varsayılanları DENIED,
##     otomatik ekran raporu kapalı. Toplamayı oyun açar (scripts/game/analytics.gd: 13+ bant + UMP).

const PLUGIN_NAME: String = "SquishyAnalytics"
const FIREBASE_ANALYTICS: String = "com.google.firebase:firebase-analytics:24.0.0"
const FirebaseConfig = preload("res://addons/SquishyAnalytics/firebase_config.gd")
## Firebase Analytics manifest ayarları (hepsi "false").
const MANIFEST_FLAGS: Array[String] = [
	"firebase_analytics_collection_enabled",
	"google_analytics_adid_collection_enabled",
	"google_analytics_ssaid_collection_enabled",
	"google_analytics_default_allow_analytics_storage",
	"google_analytics_default_allow_ad_storage",
	"google_analytics_default_allow_ad_user_data",
	"google_analytics_default_allow_ad_personalization_signals",
	"google_analytics_automatic_screen_reporting_enabled",
]

var _export_plugin: AnalyticsExportPlugin


func _enter_tree() -> void:
	_export_plugin = AnalyticsExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class AnalyticsExportPlugin extends EditorExportPlugin:
	## Bu export için üretilen yapılandırma AAR'ı (mutlak yol; "" = yapılandırma yok).
	var _config_aar: String = ""
	var _prepared: bool = false

	func _get_name() -> String:
		return PLUGIN_NAME

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		_prepare()

	func _export_end() -> void:
		_prepared = false
		_config_aar = ""

	func _prepare() -> void:
		if _prepared:
			return
		_prepared = true
		FirebaseConfig.remove_aar()
		var config: Dictionary = FirebaseConfig.load_config()
		if config.is_empty():
			push_warning("SquishyAnalytics: Firebase yapılandırması yok (%s) — bu build'de analitik KAPALI." % FirebaseConfig.json_path())
			return
		_config_aar = FirebaseConfig.write_aar(config)
		if _config_aar.is_empty():
			push_warning("SquishyAnalytics: yapılandırma AAR'ı yazılamadı — bu build'de analitik KAPALI.")
		else:
			print("SquishyAnalytics: Firebase yapılandırması paketlendi (proje %s)." % config["project_id"])

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		_prepare()
		var variant: String = "debug" if debug else "release"
		var libs := PackedStringArray(["%s/bin/%s/%s-%s.aar" % [PLUGIN_NAME, variant, PLUGIN_NAME, variant]])
		if not _config_aar.is_empty():
			libs.append(_config_aar)
		return libs

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([FIREBASE_ANALYTICS])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		var out: String = ""
		for flag: String in MANIFEST_FLAGS:
			out += "<meta-data android:name=\"%s\" android:value=\"false\" />\n" % flag
		return out
