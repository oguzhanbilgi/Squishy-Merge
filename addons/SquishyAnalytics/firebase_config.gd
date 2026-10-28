@tool
extends RefCounted
## Firebase yapılandırması — YALNIZ export anında (editör), owner'ın makinesindeki `google-services.json`'dan
## (repoya ASLA girmez; varsayılan `%USERPROFILE%/.squishy/google-services.json`, `SQUISHY_GOOGLE_SERVICES_JSON`
## ile değiştirilebilir). Yalnız dört alan okunur: uygulama kimliği, API anahtarı, proje kimliği, gönderici no.
##
## Neden PCK'de bir .cfg değil de üretilmiş, kaynak-yalnız bir AAR: Google Analytics for Firebase (measurement)
## uygulama kimliğini YALNIZ `google_app_id` string kaynağından okur (play-services-measurement 23.2.0
## bytecode'unda doğrulandı: kaynak yoksa "Missing google_app_id. Firebase Analytics disabled"); elle
## `FirebaseOptions` ile kurulan FirebaseApp Analytics'e geçmez. google-services Gradle eklentisi yok — onun
## ürettiği dört standart kaynağı bu betik üretir; `FirebaseInitProvider` uygulama açılışında FirebaseApp'i
## bunlardan kurar. AAR proje içi önbellekte (`res://.godot/`, gitignore'lu) — repoya / şablona yazılmaz.

const PACKAGE_NAME: String = "com.obappstudio.squishymerge"
const ENV_PATH: String = "SQUISHY_GOOGLE_SERVICES_JSON"
const OUT_DIR: String = "res://.godot/squishy_analytics"
const AAR_NAME: String = "SquishyAnalyticsConfig.aar"
## Üretilen kaynaklar (google-services eklentisinin adları).
const KEYS: Array[String] = ["google_app_id", "google_api_key", "project_id", "gcm_defaultSenderId"]


static func json_path() -> String:
	var override: String = OS.get_environment(ENV_PATH)
	if not override.is_empty():
		return override
	var home: String = OS.get_environment("USERPROFILE")
	if home.is_empty():
		home = OS.get_environment("HOME")
	return home.path_join(".squishy/google-services.json")


## google-services.json metni -> {google_app_id, google_api_key, project_id, gcm_defaultSenderId} ya da {}
## (geçersiz / paket yok / alan eksik). Yalnız `package_name` eşleşen istemci kullanılır.
static func parse(json_text: String, package_name: String = PACKAGE_NAME) -> Dictionary:
	var json := JSON.new()
	if json.parse(json_text) != OK:
		return {}
	var data: Variant = json.data
	if not (data is Dictionary):
		return {}
	var project: Variant = data.get("project_info", {})
	var clients: Variant = data.get("client", [])
	if not (project is Dictionary) or not (clients is Array):
		return {}
	for client: Variant in clients:
		if not (client is Dictionary):
			continue
		var info: Variant = client.get("client_info", {})
		if not (info is Dictionary):
			continue
		var android: Variant = info.get("android_client_info", {})
		if not (android is Dictionary) or String(android.get("package_name", "")) != package_name:
			continue
		var api_key: String = ""
		var keys: Variant = client.get("api_key", [])
		if keys is Array and not keys.is_empty() and keys[0] is Dictionary:
			api_key = String(keys[0].get("current_key", ""))
		var out: Dictionary = {
			"google_app_id": String(info.get("mobilesdk_app_id", "")),
			"google_api_key": api_key,
			"project_id": String(project.get("project_id", "")),
			"gcm_defaultSenderId": String(project.get("project_number", "")),
		}
		for key: String in KEYS:
			if String(out[key]).strip_edges().is_empty():
				return {}
		return out
	return {}


static func load_config() -> Dictionary:
	var path: String = json_path()
	if not FileAccess.file_exists(path):
		return {}
	return parse(FileAccess.get_file_as_string(path))


static func values_xml(config: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray(["<?xml version=\"1.0\" encoding=\"utf-8\"?>", "<resources>"])
	for key: String in KEYS:
		lines.append("    <string name=\"%s\" translatable=\"false\">%s</string>" % [key, String(config[key]).xml_escape()])
	lines.append("</resources>")
	return "\n".join(lines) + "\n"


static func r_txt() -> String:
	var sorted: Array[String] = KEYS.duplicate()
	sorted.sort()
	var out: String = ""
	for key: String in sorted:
		out += "int string %s 0x0\n" % key
	return out


## Kaynak-yalnız AAR'ı yazar; mutlak yolunu döner ("" = yazılamadı).
static func write_aar(config: Dictionary, dir: String = OUT_DIR) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var jar_path: String = dir.path_join("empty_classes.jar")
	var jar := ZIPPacker.new()
	if jar.open(jar_path) != OK:
		return ""
	jar.start_file("META-INF/MANIFEST.MF")
	jar.write_file("Manifest-Version: 1.0\r\n\r\n".to_utf8_buffer())
	jar.close_file()
	jar.close()
	var aar_path: String = dir.path_join(AAR_NAME)
	var zip := ZIPPacker.new()
	if zip.open(aar_path) != OK:
		return ""
	var entries: Dictionary = {
		"AndroidManifest.xml": ("<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<manifest xmlns:android="
			+ "\"http://schemas.android.com/apk/res/android\"\n    package=\"com.obappstudio.squishyanalytics.config\">\n"
			+ "    <uses-sdk android:minSdkVersion=\"24\" />\n</manifest>\n").to_utf8_buffer(),
		"classes.jar": FileAccess.get_file_as_bytes(jar_path),
		"R.txt": r_txt().to_utf8_buffer(),
		"res/values/values.xml": values_xml(config).to_utf8_buffer(),
	}
	for name: String in entries:
		zip.start_file(name)
		zip.write_file(entries[name])
		zip.close_file()
	zip.close()
	DirAccess.remove_absolute(jar_path)
	return ProjectSettings.globalize_path(aar_path)


## Önceki export'tan kalan üretilmiş AAR'ı siler (yapılandırma kaldırılınca eski değerler paketlenmesin).
static func remove_aar(dir: String = OUT_DIR) -> void:
	var aar_path: String = dir.path_join(AAR_NAME)
	if FileAccess.file_exists(aar_path):
		DirAccess.remove_absolute(aar_path)
