extends Node
## İkincil pencere iskeleti v2 + Ayarlar + Günlük + Mola/Bonus Sandık cilası
## (M8.6-08) regresyon testi. Headless, kaydı byte olarak geri koyar.
##
##   godot --headless --audio-driver Dummy --path . res://tools/secondary_modal_ui_test.tscn
##
## Kontroller:
##   İSKELET   `UiKit.modal_shell`: kurdele / başlık+tepelik modları, oturmuş X
##             (kurdele kuyruğuyla kesişmez, krem halka), gövde içeriği panelin
##             içinde, altlık çerçevenin içinde, doğal yükseklik / tavan,
##             kısa tavanda gövde KAYDIRILIR (altlık yerinde), karartma arka
##             plana tıklamayı geçirmez, taşınan ekranlarda gerilmiş
##             `panel_candy` / `ModalPanel` / `CandyButton` bağımlılığı yok,
##             `modal_frame` (Mağaza onayı) değişmedi.
##   AYARLAR   tek örnek, X / Kapat / Android geri kapatır, SFX ve Titreşim
##             anahtarları kanonik SaveManager yolundan yazar, açıp kapamak
##             kayda YAZMAZ, ilgisiz alan/ekonomi değişmez; Gizlilik kapalı /
##             açık: metin, sürüm ve Kapat panelin içinde (eski taşma kusuru
##             regresyonu) — 720×1280 / 1560 / 540×960 / 1080×2340 / A36;
##             kısa tavanda (640) gövde kaydırılır, Kapat ve sürüm görünür
##             (canvas_items + expand tuvali hiçbir pencerede 1280'in altına
##             indirmez; gerçek en kısa durum 1280 ve ona sığar).
##   GÜNLÜK    gerçek claim yolu: +15 Hamur ve seri TAM BİR KEZ; AL ikinci
##             mutasyon yapmaz, kutlama sonrası kapanır ve Ana Sayfa yenilenir;
##             ikinci claim engellenir (durum modu, TAMAM); 7 düğüm ve
##             durumları; uzun seri "+N"; kırık seri notu; X / geri / karartma
##             kapatır; otomatik açılış çift pencere üretmez; 540×960'ta 7
##             düğüm görünür.
##   MOLA      oturmuş X, kahraman / ikincil / tehlike hiyerarşisi, kontroller
##             çerçevede, karartma tam ekran STOP, board donuk; Ayarlar üstte
##             (katman 13 > 12), Ayarlar açıkken mola açılmaz.
##   SANDIK    oturmuş X, ilerleme kaynağı, OYNA rotası, ödül/kayıt yazımı yok,
##             gövde çerçevede.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const VIEWS: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1560), Vector2i(540, 960), Vector2i(1080, 2340)]
const A36_SAFE_TOP: float = 61.0
const RUNTIME_FILES: Array[String] = [
	"res://scripts/ui/ui_kit.gd", "res://scripts/ui/streak_strip.gd",
	"res://scripts/ui/settings_panel.gd", "res://scripts/ui/daily_rewards_popup.gd",
	"res://scripts/ui/pause_menu.gd", "res://scripts/ui/bonus_chest_info.gd",
	"res://scenes/ui/settings_panel.tscn", "res://scenes/ui/daily_rewards_popup.tscn",
	"res://scenes/ui/pause_menu.tscn", "res://scenes/ui/bonus_chest_info.tscn",
]
const FORBIDDEN: Array[String] = ["_visual_source", "layerlab_spike", "layerlab_casual_game", "unitypackage"]
const LEGACY: Array[String] = ["panel_candy.png", "ModalPanel", "CandyButton", "UiPalette", "cta_button_normal"]
const MIGRATED_SOURCES: Array[String] = [
	"res://scripts/ui/settings_panel.gd", "res://scripts/ui/daily_rewards_popup.gd",
	"res://scenes/ui/settings_panel.tscn", "res://scenes/ui/daily_rewards_popup.tscn",
	"res://scripts/ui/pause_menu.gd", "res://scripts/ui/bonus_chest_info.gd",
	# M8.6-10: Devam + Refill de tasindi.
	"res://scripts/ui/revive_offer.gd", "res://scenes/ui/revive_offer.tscn",
	"res://scripts/ui/power_refill.gd", "res://scenes/ui/power_refill.tscn",
]

var _fails: int = 0
var _checks: int = 0
var _saved: Dictionary = {}
var _save_bytes: PackedByteArray = PackedByteArray()
var _had_save: bool = false
var _main: Node2D


func _c(name: String, ok: bool) -> void:
	_checks += 1
	print(("  [OK]   " if ok else "  [FAIL] ") + name)
	if not ok:
		_fails += 1


func _ready() -> void:
	# Yerelleştirme (2026-10-20): oyun EN varsayılan; bu suite Türkçe kopyayı doğrular → dil açıkça tr (kaydedilmez).
	Localization.apply("tr", false)
	# Otomatik GÜNLÜK ÖDÜLLER penceresi (M8.9-02) bu harness'in konusu değil.
	DailyRewards.auto_popup_enabled = false
	await get_tree().process_frame
	_saved = SaveManager.data.duplicate(true)
	_had_save = FileAccess.file_exists(SaveManager.SAVE_PATH)
	if _had_save:
		_save_bytes = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	# main._ready günlük ödülü bugün alınmış saysın (kayda yazmasın).
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()
	# M8.10: bu harness KABUGU olcuyor — onboarding tamamlanmis olmali,
	# yoksa Main dogrudan ilk acilis tutorial'ina girer. Kayit dosyasini
	# geri koymayan baska bir suite diske `false` birakmis olabilir.
	SaveManager.data["onboarding_completed"] = true
	_apply_showcase()
	get_window().size = Vector2i(720, 1000)
	await get_tree().process_frame
	await _resize(VIEWS[0])

	await _test_shell()

	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame

	await _test_settings()
	await _test_settings_sizes()
	await _test_settings_about()
	await _test_daily()
	await _test_pause()
	await _test_chest()
	_test_sources()

	_main.queue_free()
	await get_tree().process_frame
	SaveManager.data = _saved
	_restore_save_file()
	var restored: bool = not _had_save or FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == _save_bytes
	_c("kayıt dosyası test sonunda byte-identical geri kondu", restored)
	print("=== SONUC: %d/%d kontrol, %d kaldi ===" % [_checks - _fails, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# --- İskelet -------------------------------------------------------------------

func _test_shell() -> void:
	print("-- iskelet v2 (modal_shell)")
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(center)

	# Kurdele modu (Mola / Bonus Sandık).
	var ribbon_shell: Control = UiKit.modal_shell("Mola", 560.0, &"ribbon", false, true)
	center.add_child(ribbon_shell)
	var body: VBoxContainer = ribbon_shell.get_meta(&"body")
	var footer: VBoxContainer = ribbon_shell.get_meta(&"footer")
	for i in 3:
		body.add_child(UiKit.label("Satır %d" % i, &"LabelBody"))
	var cta := UiKit.cta("DEVAM ET", "", &"ButtonCTA")
	footer.add_child(cta)
	UiKit.modal_relayout(ribbon_shell)
	await _settle(2)
	var close: Button = ribbon_shell.get_meta(&"close_button")
	var ribbon: Control = ribbon_shell.get_meta(&"ribbon")
	_c("kurdele modu: gövde + altlık + kurdele + kapat, başlık/tepelik yok",
		body != null and footer != null and ribbon != null and close != null
		and not ribbon_shell.has_meta(&"heading") and not ribbon_shell.has_meta(&"topper"))
	_c("kapat ButtonRoundIcon + oturak halkası (05.1 reçetesi)", close.theme_type_variation == &"ButtonRoundIcon"
		and close.has_meta(&"seat_ring") and close.get_child_count() >= 2)
	_c("kurdele iki yandan 60 px içeride (varsayılan modal_frame 24)", is_equal_approx(ribbon.offset_left, 60.0)
		and is_equal_approx(ribbon.offset_right, -60.0)
		and is_equal_approx((UiKit.modal_frame("x").get_meta(&"ribbon") as Control).offset_left, 24.0))
	_c("kapat dairesi kurdele kuyruğuyla KESİŞMİYOR", not close.get_global_rect().intersects(ribbon.get_global_rect()))
	_c("kapat dokunma hedefi ≥ 56", close.size.x >= 56.0 and close.size.y >= 56.0)
	var panel: Control = ribbon_shell.get_meta(&"panel")
	_c("gövde içeriği panelin içinde", _children_inside(body, panel.get_global_rect()))
	_c("altlık CTA çerçevenin içinde ve gövdenin altında", panel.get_global_rect().encloses(cta.get_global_rect())
		and cta.get_global_rect().position.y >= (ribbon_shell.get_meta(&"body_host") as Control).get_global_rect().end.y)
	var natural_h: float = ribbon_shell.size.y
	_c("doğal yükseklik: gövde kaydırılmıyor, solma bandı gizli", not bool(ribbon_shell.get_meta(&"body_scrolls"))
		and not (ribbon_shell.get_meta(&"fade") as Control).visible and natural_h > 200.0)

	# Başlık + tepelik modu (Ayarlar / Günlük) + kaydırma tavanı.
	var topper_shell: Control = UiKit.modal_shell("GÜNLÜK ÖDÜL", 560.0, &"heading", true, true)
	center.add_child(topper_shell)
	ribbon_shell.visible = false
	var t_body: VBoxContainer = topper_shell.get_meta(&"body")
	var t_footer: VBoxContainer = topper_shell.get_meta(&"footer")
	var rows: Array[Control] = []
	# 26 × 48 + aralar ≈ 1560 px doğal gövde: 1280 tuvalinde tavanı aşar.
	for i in 26:
		var row := UiKit.label("Uzun içerik satırı %d" % i, &"LabelBody")
		row.custom_minimum_size = Vector2(0, 48)
		t_body.add_child(row)
		rows.append(row)
	var t_cta := UiKit.button("Kapat", &"ButtonSecondary")
	t_footer.add_child(t_cta)
	UiKit.modal_relayout(topper_shell)
	await _settle(2)
	var heading: Label = topper_shell.get_meta(&"heading")
	var topper: TextureRect = topper_shell.get_meta(&"topper")
	_c("başlık modu: gövde içi Baloo başlık (LabelTitle), kurdele yok", heading != null
		and heading.text == "GÜNLÜK ÖDÜL" and heading.theme_type_variation == &"LabelTitle"
		and not topper_shell.has_meta(&"ribbon"))
	_c("tepelik owner kanatlı-kalp, 300×96 kutu, oran korunur (1024×328 → 3.12)",
		topper != null and topper.texture == UiKit.MODAL_TOPPER_ART
		and is_equal_approx(topper.size.x, 300.0) and is_equal_approx(topper.size.y, 96.0)
		and topper.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		and absf(topper.size.x / topper.size.y - 1024.0 / 328.0) < 0.02)
	_c("tepelik gövdenin üstünden 62 px taşar, X kapat tepelikle kesişmez",
		is_equal_approx(topper.offset_top, -UiKit.MODAL_TOPPER_OVERHANG)
		and not (topper_shell.get_meta(&"close_button") as Control).get_global_rect().intersects(topper.get_global_rect()))
	var t_panel: Control = topper_shell.get_meta(&"panel")
	var view_h: float = get_viewport().get_visible_rect().size.y
	_c("uzun içerik: gövde tavanla KAYDIRILIYOR, pencere ekrana sığıyor (%.0f ≤ %.0f)"
		% [topper_shell.size.y, view_h], bool(topper_shell.get_meta(&"body_scrolls"))
		and topper_shell.size.y + UiKit.MODAL_TOPPER_OVERHANG <= view_h - 2.0 * UiKit.MODAL_OUTER_MARGIN + 1.0
		and (topper_shell.get_meta(&"fade") as Control).visible)
	_c("kaydırmalı gövdede altlık çerçevenin içinde ve görünür", t_panel.get_global_rect().encloses(t_cta.get_global_rect())
		and t_cta.is_visible_in_tree())
	var host_rect: Rect2 = (topper_shell.get_meta(&"body_host") as Control).get_global_rect()
	_c("gövde yuvası MODAL_BODY_MIN'in altına inmiyor", host_rect.size.y >= UiKit.MODAL_BODY_MIN - 0.5)
	_c("ilk satır görünür, son satır yuvanın dışında (kaydırılacak)", host_rect.encloses(rows[0].get_global_rect())
		and not host_rect.encloses(rows[25].get_global_rect()))
	# Dışarıdan tavan: min/max sistemi.
	UiKit.set_modal_height_cap(topper_shell, 640.0)
	await _settle(2)
	_c("dış tavan 640: pencere ≤ 640, gövde kaydırılıyor, altlık içeride", topper_shell.size.y <= 640.5
		and bool(topper_shell.get_meta(&"body_scrolls"))
		and t_panel.get_global_rect().encloses(t_cta.get_global_rect()))
	UiKit.set_modal_height_cap(topper_shell, 4000.0)
	await _settle(2)
	_c("tavan kalkınca gövde doğal yüksekliğe büyür, kaydırma kapanır", not bool(topper_shell.get_meta(&"body_scrolls"))
		and (topper_shell.get_meta(&"body_host") as Control).size.y >= 26.0 * 48.0)
	UiKit.set_modal_height_cap(topper_shell, 0.0)
	# Boş gövde: yuva gizlenir, altlık tek başına.
	var empty_shell: Control = UiKit.modal_shell("Boş", 560.0, &"ribbon", false, true)
	center.add_child(empty_shell)
	(empty_shell.get_meta(&"footer") as VBoxContainer).add_child(UiKit.button("Tamam"))
	UiKit.modal_relayout(empty_shell)
	await _settle(2)
	_c("boş gövde: yuva gizli, altlık görünür", not (empty_shell.get_meta(&"body_host") as Control).visible
		and (empty_shell.get_meta(&"footer") as Control).visible)
	# Kapatılamaz pencere.
	var no_close: Control = UiKit.modal_shell("Karar", 560.0, &"ribbon", false, false)
	_c("closable=false: kapat yok", not no_close.has_meta(&"close_button"))
	no_close.free()
	host.queue_free()
	await get_tree().process_frame


# --- Ayarlar -------------------------------------------------------------------

func _test_settings() -> void:
	print("-- Ayarlar")
	_main._show_tab(0)
	await _settle(2)
	var settings: CanvasLayer = _main._settings
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	var data_before: Dictionary = SaveManager.data.duplicate(true)
	var closed_count: Array = []
	settings.closed.connect(func() -> void: closed_count.append(true))

	_main.open_settings()
	_main.open_settings()
	await _settle(2)
	_c("ayarlar açıldı; tek örnek, tek iskelet", settings.visible and _count_class(_main, "CanvasLayer", "SettingsPanel") == 1
		and _count_named(settings, "ModalShell") == 1)
	_c("katman 13 (Mola 12'nin üstünde)", settings.layer == 13 and _main._pause.layer == 12)
	var frame: Control = settings.frame()
	_c("iskelet: başlık AYARLAR + tepelik + oturmuş X", (frame.get_meta(&"heading") as Label).text == "AYARLAR"
		and frame.has_meta(&"topper") and (frame.get_meta(&"close_button") as Button).has_meta(&"seat_ring"))
	_c("anahtarlar UiKit.switch_toggle (SwitchOn/Off + LayerLab topuz), ≥ 48 px, PASS",
		settings._sfx_toggle.on_variation == &"SwitchOn" and settings._sfx_toggle.knob_texture != null
		and settings._sfx_toggle.size.y >= 48.0 and settings._sfx_toggle.size.x >= 48.0
		and settings._sfx_toggle.mouse_filter == Control.MOUSE_FILTER_PASS)
	_c("anahtarlar kayıttaki değerle açılıyor (ikisi de açık)", settings._sfx_toggle.button_pressed
		and settings._haptics_toggle.button_pressed)
	# TASK/064 V3 dokunma kuralı: anahtar rayı 96×52 aynen, dokunma alanı ≥ 64 (kompakt) ve komşusundan ≥ 12 px; satır
	# düğmeleri ≥ 64; altlık KAPAT = V3 SquishyButton SECONDARY NORMAL (≥ 84).
	var sfx_rect: Rect2 = settings._sfx_toggle.get_global_rect()
	var haptics_rect: Rect2 = settings._haptics_toggle.get_global_rect()
	_c("TASK/064: anahtar dokunma alanı ≥ %d, ray 96×52 ortada, iki anahtar arası ≥ 12 px (%d)" % [UiTokens.TOUCH_COMPACT,
		int(haptics_rect.position.y - sfx_rect.end.y)], sfx_rect.size.y >= UiTokens.TOUCH_COMPACT
		and settings._sfx_toggle.track_rect().size == Vector2(96, 52)
		and Rect2(Vector2.ZERO, sfx_rect.size).encloses(settings._sfx_toggle.track_rect())
		and haptics_rect.position.y - sfx_rect.end.y >= 12.0)
	var row_buttons_ok: bool = true
	for button: Button in [settings._privacy_button, settings._privacy_options_button, settings._privacy_policy_button,
			settings._age_info_button]:
		row_buttons_ok = row_buttons_ok and button.custom_minimum_size.y >= UiTokens.TOUCH_COMPACT
	_c("TASK/064: satır düğmeleri (Göster / Aç / Güncelle) ≥ %d px" % UiTokens.TOUCH_COMPACT, row_buttons_ok
		and settings._privacy_button.size.y >= UiTokens.TOUCH_COMPACT)
	_c("TASK/064: altlık KAPAT = SquishyButton SECONDARY NORMAL, ≥ %d px" % UiTokens.TOUCH_TARGET,
		settings._close is SquishyButton and settings._close.kind() == SquishyButton.Kind.SECONDARY
		and settings._close.size_class() == SquishyButton.SizeClass.NORMAL and settings._close.title() == "KAPAT"
		and settings._close.size.y >= UiTokens.TOUCH_TARGET)
	_c("açmak kayda yazmadı", FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_before)

	# SFX: kanonik yol.
	settings._sfx_toggle.button_pressed = false
	await get_tree().process_frame
	_c("SFX kapalı → SaveManager.set_sfx_enabled: kayıt false + bus mute",
		SaveManager.data["sfx_enabled"] == false and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	settings._sfx_toggle.button_pressed = true
	await get_tree().process_frame
	_c("SFX açık → kayıt true + bus açık", SaveManager.data["sfx_enabled"] == true
		and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
	settings._haptics_toggle.button_pressed = false
	await get_tree().process_frame
	_c("Titreşim kapalı → set_haptics_enabled: kayıt false + Haptics kapalı",
		SaveManager.data["haptics_enabled"] == false and not Haptics.is_enabled())
	settings._haptics_toggle.button_pressed = true
	await get_tree().process_frame
	_c("Titreşim açık → kayıt true + Haptics açık", SaveManager.data["haptics_enabled"] == true and Haptics.is_enabled())
	# Anahtarlar (tasarım gereği) yazdı; bundan sonraki açma/kapama yazmamalı.
	var file_mid: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	var data_after: Dictionary = SaveManager.data.duplicate(true)
	data_after.erase("sfx_enabled")
	data_after.erase("haptics_enabled")
	data_before.erase("sfx_enabled")
	data_before.erase("haptics_enabled")
	_c("ilgisiz alan / ekonomi değişmedi (Hamur 335, skin, seri)", data_after == data_before and SaveManager.dough() == 335)

	# Gizlilik: kapalı → açık → kapalı, metin/sürüm/Kapat panelin içinde.
	var panel: Control = frame.get_meta(&"panel")
	_c("gizlilik kapalı başlıyor (Göster)", not settings.is_privacy_open() and settings._privacy_button.text == "Göster")
	var collapsed_h: float = frame.size.y
	settings._privacy_button.pressed.emit()
	await _settle(3)
	_c("Göster → metin açık (Gizle), pencere büyüdü", settings.is_privacy_open()
		and settings._privacy_button.text == "Gizle" and frame.size.y > collapsed_h + 60.0)
	_c("gizlilik metni kanonik kopya, panelin içinde (kaydırılıyorsa kaydırma alanı panelde)",
		settings._privacy_text.text == Localization.t(settings.PRIVACY_TEXT) and _settings_body_fits(settings, frame, panel))
	_c("ESKİ TAŞMA REGRESYONU: sürüm satırı ve Kapat panelin İÇİNDE (720×1280)",
		panel.get_global_rect().encloses(settings._about.get_global_rect())
		and panel.get_global_rect().encloses(settings._close.get_global_rect()))
	_c("sürüm satırı LabelCaption düşük vurgu, metni project.godot sürümü",
		settings._about.theme_type_variation == &"LabelCaption"
		and settings._about.text.contains(String(ProjectSettings.get_setting("application/config/version", "dev"))))
	settings._privacy_button.pressed.emit()
	await _settle(2)
	_c("Gizle → kapandı, pencere eski yüksekliğine döndü", not settings.is_privacy_open()
		and absf(frame.size.y - collapsed_h) < 1.0)

	# Kapanış yolları.
	settings._close.pressed.emit()
	await get_tree().process_frame
	_c("Kapat → kapandı, closed 1 kez", not settings.visible and closed_count.size() == 1)
	_main.open_settings()
	await _settle(2)
	(frame.get_meta(&"close_button") as Button).pressed.emit()
	await get_tree().process_frame
	_c("X → kapandı, closed 2", not settings.visible and closed_count.size() == 2)
	_main.open_settings()
	await _settle(2)
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_c("Android geri → kapandı, Ana Sayfa aynı (sekme 0), uygulama açık", not settings.visible
		and _main._active_tab == 0 and closed_count.size() == 3)
	# Karartma arka plana tıklamayı geçirmez: Ana Sayfa OYNA'nın üstüne tık.
	await _settle(20)
	_main.open_settings()
	await _settle(4)
	var home: CanvasLayer = _main._screens[0]
	# TASK/058: Ana Sayfa V3'te OYNA pencere gövdesinin altında kalabiliyor — sınama, KARARTMANIN altındaki (pencere
	# gövdesinin dışında) ilk Ana Sayfa kontrolüyle yapılır (niyet aynı: karartma arka plana dokunuş geçirmez).
	var frame_rect: Rect2 = settings.frame().get_global_rect()
	var target: Button = null
	for candidate: Button in [home.play_button(), home.daily_card(), home.challenge_card(), home.missions_button(),
			home.chest_button()]:
		if target == null and not frame_rect.has_point(candidate.get_global_rect().get_center()):
			target = candidate
	_c("ön koşul: karartmanın altında bir Ana Sayfa kontrolü var (%s)" % (String(target.name) if target != null else "-"),
		target != null)
	var at: Vector2 = target.get_global_rect().get_center() if target != null else Vector2.ZERO
	_pointer(at, true)
	await get_tree().process_frame
	_pointer(at, false)
	await _settle(3)
	_c("karartma: altındaki Ana Sayfa kontrolüne (%s) tık geçmedi (Harita / pencere yok), karartma dokunuşu pencereyi kapattı"
		% (String(target.name) if target != null else "-"), _main._active_tab == 0 and not settings.visible
		and not _main._daily_rewards.visible and not _main._challenge_sheet.visible and not _main._missions.visible
		and not _main._chest_info.visible)
	_c("açıp kapamak (anahtar dokunuşu yok) kaydı yazmadı", FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_mid)


func _test_settings_sizes() -> void:
	print("-- Ayarlar: pencere boyutları (gizlilik açık)")
	var settings: CanvasLayer = _main._settings
	var frame: Control = settings.frame()
	var panel: Control = frame.get_meta(&"panel")
	for view in VIEWS:
		await _resize(view)
		_main.open_settings()
		await _settle(2)
		settings._privacy_button.pressed.emit()
		await _settle(4)
		var canvas: Vector2 = get_viewport().get_visible_rect().size
		var frame_rect: Rect2 = frame.get_global_rect()
		var screen: Rect2 = Rect2(Vector2.ZERO, canvas)
		var inside: bool = _settings_body_fits(settings, frame, panel) \
			and panel.get_global_rect().encloses(settings._about.get_global_rect()) \
			and panel.get_global_rect().encloses(settings._close.get_global_rect())
		# Bildirimler satırı (owner 2026-10-28, §5.4.2): 1280 px tuvalde (720×1280 / 540×960) gizlilik metni AÇIKKEN
		# gövde artık güvenli yüksekliği aşıp KAYDIRILIR (tasarlanmış davranış) — metin, sürüm, Kapat yine panelde.
		# Uzun tuvallerde (1560+) hâlâ kaydırma yok.
		_c("%dx%d: gizlilik açık — metin, sürüm, Kapat panelde; pencere ekranda; %s"
			% [view.x, view.y, "gövde gerekirse kaydırılır (Firebase metni, 2026-10-28)"], inside
			and screen.encloses(frame_rect) and frame_rect.position.y - UiKit.MODAL_TOPPER_OVERHANG >= 0.0
			)
		_c("%dx%d: metin ≥ 19 px gövde yazısı (küçültülmedi), satırlar ≥ 48 px"
			% [view.x, view.y], settings._privacy_text.get_theme_font_size("font_size") >= 19
			and settings._sfx_toggle.size.y >= 48.0)
		_main.close_settings()
		await get_tree().process_frame
	# A36 simülasyonu (720×1560 + 61 px üst pay): pencere payın altında.
	await _resize(Vector2i(720, 1560))
	_main.open_settings()
	await _settle(2)
	settings._privacy_button.pressed.emit()
	await _settle(4)
	_c("A36 (1560 + 61): pencere tepelikle birlikte payın altında, alt gezinme bölgesinden uzak",
		frame.get_global_rect().position.y - UiKit.MODAL_TOPPER_OVERHANG >= A36_SAFE_TOP
		and frame.get_global_rect().end.y <= 1560.0 - 120.0)
	_main.close_settings()
	# Kısa ekran provası: canvas_items + expand tuvali hiçbir pencerede 1280
	# px'in altına indirmez (540×960 = 720×1280'in 0.75'i), gerçek en kısa
	# durum 1280'dir ve gizlilik açık Ayarlar ona sığar (yukarıdaki kontroller).
	# Tavan sistemi daha kısa bir tuvali dışarıdan sınırlayarak kanıtlanır.
	await _resize(VIEWS[0])
	_main.open_settings()
	await _settle(2)
	settings._privacy_button.pressed.emit()
	UiKit.set_modal_height_cap(frame, 640.0)
	await _settle(4)
	var canvas_short: Vector2 = get_viewport().get_visible_rect().size
	_c("kısa tavan (640): gövde KAYDIRILIYOR, Kapat ve sürüm görünür, pencere ≤ 640 ve ekranda, metin küçülmedi",
		bool(frame.get_meta(&"body_scrolls")) and settings._close.is_visible_in_tree()
		and frame.size.y <= 640.5 and Rect2(Vector2.ZERO, canvas_short).encloses(frame.get_global_rect())
		and panel.get_global_rect().encloses(settings._close.get_global_rect())
		and panel.get_global_rect().encloses(settings._about.get_global_rect())
		and settings._privacy_text.get_theme_font_size("font_size") >= 19)
	var host_rect: Rect2 = (frame.get_meta(&"body_host") as Control).get_global_rect()
	var scroll: ScrollContainer = frame.get_meta(&"scroll")
	scroll.scroll_vertical = 10000
	await _settle(2)
	# Yerelleştirme (2026-10-20): metin satın alma cümlesiyle uzadı — yuvadan uzunsa SONU yuvada görünmeli.
	var privacy_rect: Rect2 = settings._privacy_text.get_global_rect().grow(-0.5)
	_c("kısa tavanda gövde sonuna kaydırılınca gizlilik metni yuvada tam görünür (yuvadan uzunsa sonu yuvada)",
		host_rect.encloses(privacy_rect) or (privacy_rect.size.y > host_rect.size.y
			and privacy_rect.end.y <= host_rect.end.y and privacy_rect.end.y > host_rect.position.y))
	UiKit.set_modal_height_cap(frame, 0.0)
	await _settle(2)
	_c("tavan kalkınca pencere 640'ın üstüne büyür (güvenli yüksekliğe kadar)", frame.size.y > 640.5)
	_main.close_settings()
	await _resize(VIEWS[0])


## Owner 2026-11-01 (lansman öncesi denetim): Bize ulaşın (mailto + sürüm) ve Lisanslar penceresi (Godot MIT, motorun
## üçüncü taraf bildirimleri, font OFL'leri, görsel / ses emeği). `shell_open` yakalanır: gerçek e-posta açılmaz.
func _test_settings_about() -> void:
	print("-- Ayarlar: Bize ulaşın + Lisanslar")
	var settings: CanvasLayer = _main._settings
	var frame: Control = settings.frame()
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	var closed_count: Array = []
	var on_closed: Callable = func() -> void: closed_count.append(true)
	settings.closed.connect(on_closed)
	var opened: Array[String] = []
	var open_result: Array[int] = [OK]
	var original_open: Callable = settings.shell_open
	settings.shell_open = func(url: String) -> int:
		opened.append(url)
		return open_result[0]
	await _resize(VIEWS[0])
	_main.open_settings()
	await _settle(4)

	# Bize ulaşın.
	var contact_row: HBoxContainer = settings.contact_row()
	var contact: Button = settings.contact_button()
	var version: String = String(ProjectSettings.get_setting("application/config/version", "dev"))
	var code: int = int(ProjectSettings.get_setting("squishy/release/android_version_code", 0))
	_c("Bize ulaşın satırı görünür: başlık 'Bize ulaşın', düğme 'Aç' ≥ 64 px, satır stili (picto + başlık + düğme)",
		contact_row.is_visible_in_tree() and (contact_row.get_meta(&"title_label") as Label).text == "Bize ulaşın"
		and contact.text == "Aç" and contact.size.y >= UiTokens.TOUCH_COMPACT
		and contact_row.get_meta(&"icon") is Control and contact.theme_type_variation == &"ButtonSecondary")
	var url: String = settings.contact_url()
	_c("mailto: gizlilik politikasındaki adres + sürümlü konu (%s)" % url,
		url.begins_with("mailto:oguzhanbilgidev@gmail.com?subject=")
		and url.contains(("Squishy Merge %s (%d) - Destek" % [version, code]).uri_encode()) and not url.contains(" "))
	contact.pressed.emit()
	await _settle(2)
	_c("Aç → shell_open bir kez, aynı mailto; adres yazısı gizli", opened.size() == 1 and opened[0] == url
		and not settings.contact_fallback().visible)
	open_result[0] = ERR_CANT_OPEN
	contact.pressed.emit()
	await _settle(2)
	_c("e-posta uygulaması açılamazsa adres satırın altında yazılı", settings.contact_fallback().visible
		and settings.contact_fallback().text == "oguzhanbilgidev@gmail.com")
	open_result[0] = OK

	# Lisanslar: aç.
	var licenses_row: HBoxContainer = settings.licenses_row()
	var licenses_button: Button = settings.licenses_button()
	_c("Lisanslar satırı görünür: başlık 'Lisanslar', düğme 'Aç' ≥ 64 px",
		licenses_row.is_visible_in_tree() and (licenses_row.get_meta(&"title_label") as Label).text == "Lisanslar"
		and licenses_button.text == "Aç" and licenses_button.size.y >= UiTokens.TOUCH_COMPACT)
	var scroll: ScrollContainer = frame.get_meta(&"scroll")
	scroll.scroll_vertical = 10000
	await _settle(2)
	var host_rect: Rect2 = (frame.get_meta(&"body_host") as Control).get_global_rect()
	_c("Ayarlar sonuna kaydırılınca Bize ulaşın + Lisanslar yuvada görünür",
		host_rect.encloses(licenses_row.get_global_rect().grow(-0.5))
		and host_rect.encloses(contact_row.get_global_rect().grow(-0.5)))
	licenses_button.pressed.emit()
	await _settle(4)
	var lic: Control = settings.licenses_frame()
	var lic_panel: Control = lic.get_meta(&"panel")
	var canvas: Vector2 = get_viewport().get_visible_rect().size
	_c("Lisanslar açık: Ayarlar çerçevesi gizli, aynı katman, başlık 'LİSANSLAR', tepelik + oturmuş X",
		settings.visible and settings.is_licenses_open() and not frame.visible and lic.visible
		and (lic.get_meta(&"heading") as Label).text == "LİSANSLAR" and lic.get_meta(&"topper") != null
		and (lic.get_meta(&"close_button") as Button).has_meta(&"seat_ring"))
	_c("Lisanslar gövdesi kaydırılır; KAPAT panelde; pencere ekranda ve alt paydan (%d) uzak" % int(settings.BOTTOM_GUARD),
		bool(lic.get_meta(&"body_scrolls")) and lic_panel.get_global_rect().encloses(
			settings.licenses_close_button().get_global_rect()) and settings.licenses_close_button().title() == "KAPAT"
		and Rect2(Vector2.ZERO, canvas).encloses(lic.get_global_rect())
		and lic.get_global_rect().end.y <= canvas.y - settings.BOTTOM_GUARD + 0.5)
	var all_text: String = _labels_text(lic.get_meta(&"body"))
	var _notices: GDScript = load("res://scripts/ui/license_notices.gd")
	var godot_text: String = Engine.get_license_text()
	_c("reflow: yalnız boşluk değişir (kelime dizisi aynı), paragraflar ve maddeler korunur",
		_words(_notices.reflow(godot_text)) == _words(godot_text)
		and _notices.reflow("a\nb\n\nc\n- d") == "a b\n\nc\n- d")
	_c("içerik: Godot telif + MIT metni (Engine.get_license_text)", all_text.contains(_notices.reflow(Engine.get_license_text()))
		and all_text.contains("Permission is hereby granted"))
	_c("içerik: motorun üçüncü taraf bileşenleri (FreeType, Mbed TLS, HarfBuzz) + lisans metinleri (Apache-2.0, FTL)",
		all_text.contains("The FreeType Project") and all_text.contains("Mbed TLS") and all_text.contains("HarfBuzz")
		and all_text.contains(_notices.reflow(String(Engine.get_license_info()["FTL"])).substr(0, 200))
		and all_text.contains(_notices.reflow(String(Engine.get_license_info()["Apache-2.0"])).substr(0, 200)))
	_c("içerik: fontlar (Baloo 2 / Nunito telifi, OFL-1.1 tam metni) + eklentiler + görsel / ses (Kenney CC0)",
		all_text.contains("© 2019 The Baloo 2 Project Authors") and all_text.contains("© 2014 The Nunito Project Authors")
		and all_text.contains("Lisans: OFL-1.1") and all_text.contains("The goals of the Open Font License (OFL)")
		and all_text.contains("Godot AdMob Plugin") and all_text.contains("Godot Google Play Billing")
		and all_text.contains("Kenney (www.kenney.nl)") and all_text.contains("Lisans: CC0-1.0")
		and all_text.contains("Yazı tipleri") and all_text.contains("Üçüncü taraf bileşenler"))
	_c("Lisanslar gövdesinde dokunuş yutan kontrol yok (sürükleme her yerden kaydırır)",
		_no_stop_filter(lic.get_meta(&"body")))
	var lic_scroll: ScrollContainer = lic.get_meta(&"scroll")
	lic_scroll.scroll_vertical = 5000
	await _settle(2)
	_c("Lisanslar kaydırılabiliyor (%d px)" % lic_scroll.scroll_vertical, lic_scroll.scroll_vertical > 0)

	# Kapanış yolları: her biri Ayarlar'a döner (Ayarlar açık kalır, closed yayılmaz).
	(lic.get_meta(&"close_button") as Button).pressed.emit()
	await _settle(2)
	_c("X → Lisanslar kapandı, Ayarlar açık", settings.visible and frame.visible and not settings.is_licenses_open()
		and closed_count.is_empty())
	licenses_button.pressed.emit()
	await _settle(4)
	_c("yeniden açılış en baştan (kaydırma 0)", settings.is_licenses_open() and lic_scroll.scroll_vertical == 0)
	settings.licenses_close_button().pressed.emit()
	await _settle(2)
	_c("KAPAT → Lisanslar kapandı, Ayarlar açık", settings.visible and frame.visible and not settings.is_licenses_open()
		and closed_count.is_empty())
	licenses_button.pressed.emit()
	await _settle(4)
	var outside: Vector2 = Vector2(canvas.x * 0.5, canvas.y - 8.0)
	_c("ön koşul: karartma noktası pencerenin dışında", not lic.get_global_rect().has_point(outside))
	_pointer(outside, true)
	await get_tree().process_frame
	_pointer(outside, false)
	await _settle(3)
	_c("karartma → Lisanslar kapandı, Ayarlar açık", settings.visible and frame.visible
		and not settings.is_licenses_open() and closed_count.is_empty())
	licenses_button.pressed.emit()
	await _settle(4)
	await get_tree().create_timer(0.3).timeout
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle(2)
	_c("Android geri → Lisanslar kapandı, Ayarlar AÇIK (ana ekran aynı)", settings.visible and frame.visible
		and not settings.is_licenses_open() and closed_count.is_empty() and _main._active_tab == 0)
	await get_tree().create_timer(0.3).timeout
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle(2)
	_c("ikinci geri → Ayarlar kapandı (closed 1)", not settings.visible and closed_count.size() == 1)

	# Ayarlar Lisanslar açıkken kapanırsa (round bitişi vb.) bir sonraki açılış Ayarlar'dan başlar.
	_main.open_settings()
	await _settle(4)
	licenses_button.pressed.emit()
	await _settle(4)
	_main.close_settings()
	await get_tree().process_frame
	_c("Lisanslar açıkken Ayarlar kapandı: ikisi de gizli", not settings.visible)
	_main.open_settings()
	await _settle(4)
	_c("yeniden açılış: Ayarlar çerçevesi görünür, Lisanslar kapalı, adres yazısı gizli", settings.visible
		and frame.visible and not settings.is_licenses_open() and not settings.contact_fallback().visible)

	# Dil değişimi: içerik bir sonraki açılışta yeni dilde kurulur.
	Localization.apply("en")
	await _settle(2)
	licenses_button.pressed.emit()
	await _settle(4)
	var en_text: String = _labels_text(lic.get_meta(&"body"))
	_c("İngilizce: başlık 'LICENCES', 'Licence: Expat', 'Third-party components', satır 'Contact Us' / 'Licences'",
		(lic.get_meta(&"heading") as Label).text == "LICENCES" and en_text.contains("Licence: Expat")
		and en_text.contains("Third-party components") and not en_text.contains("Lisans: ")
		and (contact_row.get_meta(&"title_label") as Label).text == "Contact Us"
		and (licenses_row.get_meta(&"title_label") as Label).text == "Licences")
	settings.close_licenses()
	_main.close_settings()
	Localization.apply("tr")
	await _settle(2)
	settings.shell_open = original_open
	settings.closed.disconnect(on_closed)
	_c("Bize ulaşın / Lisanslar kaydı yazmadı", FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_before)


func _labels_text(root: Node) -> String:
	var parts: PackedStringArray = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_front()
		if node is Label:
			parts.append((node as Label).text)
		for child in node.get_children():
			stack.append(child)
	return "\n".join(parts)


func _words(text: String) -> PackedStringArray:
	return text.replace("\n", " ").replace("\t", " ").split(" ", false)


func _no_stop_filter(root: Node) -> bool:
	for node: Node in root.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			print("    STOP: ", node.get_path())
			return false
	return true


# --- Günlük ---------------------------------------------------------------------

func _test_daily() -> void:
	print("-- Günlük ödül (M8.9-02.1: tek pencere GÜNLÜK ÖDÜLLER, giriş ödülü üstte)")
	await _resize(VIEWS[0])
	_apply_showcase()
	_main._show_tab(0)
	await _settle(2)
	var daily: CanvasLayer = _main._daily_rewards
	var home: CanvasLayer = _main._screens[0]
	var closed_count: Array = []
	daily.closed.connect(func() -> void: closed_count.append(true))
	_c("kapalı başlıyor, tek örnek; eski DailyRewardPopup ağaçta YOK", not daily.visible
		and _count_class(_main, "CanvasLayer", "DailyRewardsPopup") == 1
		and _count_class(_main, "CanvasLayer", "DailyRewardPopup") == 0)

	# Gerçek claim yolu: dün giriş yapılmış → Günlük madalyonu.
	SaveManager.data["last_login_date"] = _yesterday()
	SaveManager.data["daily_streak"] = 2
	home.refresh()
	var dough_before: int = SaveManager.dough()
	_main._on_daily_requested()
	await _settle(4)
	_c("claim: +%d Hamur ve seri 3 TAM BİR KEZ (DailyReward.claim_if_new_day), pencereden ÖNCE" % DailyReward.DAILY_DOUGH,
		SaveManager.dough() == dough_before + DailyReward.DAILY_DOUGH and SaveManager.daily_streak() == 3
		and SaveManager.last_login_date() == Time.get_date_string_from_system())
	_c("pencere açık: '3. GÜN', '+15 HAMUR', ALINDI çipi", daily.visible and daily.login_day_text() == "3. GÜN"
		and daily.login_reward_text() == "+%d HAMUR" % DailyReward.DAILY_DOUGH and daily.login_chip_text() == Localization.t(daily.LOGIN_CLAIMED))
	var strip: StreakStrip = daily.strip()
	_c("seri şeridi: 7 düğüm; 1-2 alınmış, 3 bugün (az önce alındı → kutlandı), 4-7 gelecek", strip.node_count() == 7
		and strip.node_state(0) == StreakStrip.State.CLAIMED and strip.node_state(1) == StreakStrip.State.CLAIMED
		and strip.node_state(2) == StreakStrip.State.TODAY and strip.node_state(3) == StreakStrip.State.FUTURE
		and strip.node_state(6) == StreakStrip.State.FUTURE and strip.is_today_marked()
		and strip.plus_badge_text() == "")
	_c("seri kırılmadı: giriş notu yok", daily.login_note_text() == "")
	var frame: Control = daily.frame()
	var panel: Control = frame.get_meta(&"panel")
	var hero: Control = frame.get_meta(&"hero")
	_c("giriş bölgesi hero'da (sabit), şerit ve gövde kartları panelin içinde; KAPAT çerçevede",
		hero.visible and hero.is_ancestor_of(strip) and _children_inside(hero, panel.get_global_rect())
		and _children_inside(frame.get_meta(&"body"), panel.get_global_rect())
		and panel.get_global_rect().encloses(daily.close_button().get_global_rect()))
	_c("iskelet: kurdele GÜNLÜK ÖDÜLLER + oturmuş X", frame.get_meta(&"ribbon") != null
		and ((frame.get_meta(&"ribbon") as PanelContainer).get_meta(&"title_label") as Label).text == "GÜNLÜK ÖDÜLLER"
		and (frame.get_meta(&"close_button") as Button).has_meta(&"seat_ring"))
	# TASK/065: altlık KAPAT V3 (Ayarlar / Meydan Okuma merkezi ile aynı), kart içi AÇ / REKLAM İZLE ≥ TOUCH_COMPACT.
	var daily_close: Button = daily.close_button()
	_c("TASK/065: Günlük altlık KAPAT = SquishyButton SECONDARY NORMAL, ≥ %d px" % UiTokens.TOUCH_TARGET,
		daily_close is SquishyButton and (daily_close as SquishyButton).kind() == SquishyButton.Kind.SECONDARY
		and (daily_close as SquishyButton).size_class() == SquishyButton.SizeClass.NORMAL
		and (daily_close as SquishyButton).title() == "KAPAT" and daily_close.size.y >= UiTokens.TOUCH_TARGET)
	_c("TASK/065: kart içi AÇ / REKLAM İZLE ≥ %d px" % UiTokens.TOUCH_COMPACT,
		daily.free_button().size.y >= UiTokens.TOUCH_COMPACT and daily.dough_button().size.y >= UiTokens.TOUCH_COMPACT
		and daily.chest_button().size.y >= UiTokens.TOUCH_COMPACT)
	# Kapat + yeniden aç: ikinci +15 YOK, kutlama tekrarlanmaz.
	var file_after_claim: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	daily.close_button().pressed.emit()
	await _settle(1)
	_c("KAPAT → kapandı, closed 1 kez, Ana Sayfa yenilendi (Hamur pill'i güncel, giriş ödülü artık bekleniyor değil)",
		not daily.visible and closed_count.size() == 1
		and _pill_text(home.dough_pill()) == str(dough_before + DailyReward.DAILY_DOUGH)
		and not home.is_daily_claimable() and home.daily_state() != &"login")
	_main._on_daily_requested()
	await _settle(2)
	_c("madalyondan yeniden açılış: ikinci +15 YOK, dosya aynı, ALINDI + bugün yıldızlı, seri 3", daily.visible
		and SaveManager.dough() == dough_before + DailyReward.DAILY_DOUGH and SaveManager.daily_streak() == 3
		and FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_after_claim
		and daily.login_chip_text() == Localization.t(daily.LOGIN_CLAIMED) and strip.is_today_marked() and daily.login_day_text() == "3. GÜN")
	daily.close_popup()
	await _settle(1)
	_c("KAPAT → hemen kapandı", not daily.visible and closed_count.size() == 2)
	# Otomatik açılış yolu çift pencere üretmez / ikinci ödül vermez.
	_main._check_daily_reward()
	await get_tree().process_frame
	_c("bugün alınmışken _check_daily_reward pencere AÇMAZ, ödül vermez", not daily.visible
		and SaveManager.dough() == dough_before + DailyReward.DAILY_DOUGH)
	# Vitrin durumları (kayda yazmaz): uzun seri, kırık seri.
	daily.open_popup(false, "", false, {"streak": 12, "reward": DailyReward.DAILY_DOUGH, "claimed_today": true,
		"just_claimed": false, "streak_broken": false})
	await _settle(2)
	_c("uzun seri 12: 7. düğüm bugün, '+5' rozeti, '12. GÜN'", strip.node_state(6) == StreakStrip.State.TODAY
		and strip.node_state(5) == StreakStrip.State.CLAIMED and strip.plus_badge_text() == "+5"
		and daily.login_day_text() == "12. GÜN")
	_c("'+5' rozeti panelin içinde (kırpılmıyor)", panel.get_global_rect().encloses(
		strip.get_node("PlusBadge").get_global_rect()))
	daily.close_popup()
	daily.open_popup(false, "", false, {"streak": 1, "reward": DailyReward.DAILY_DOUGH, "claimed_today": true,
		"just_claimed": true, "streak_broken": true})
	await _settle(2)
	_c("kırık seri: 1. düğüm bugün (kutlandı), 2 gelecek, giriş notu 'Serin kırılmıştı…'",
		strip.node_state(0) == StreakStrip.State.TODAY and strip.node_state(1) == StreakStrip.State.FUTURE
		and strip.is_today_marked() and daily.login_note_text().begins_with("Serin"))
	_c("vitrin açılışları kayda yazmadı", FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_after_claim)
	# Kapanış yolları: X, geri, karartma.
	(frame.get_meta(&"close_button") as Button).pressed.emit()
	await get_tree().process_frame
	_c("X → kapandı", not daily.visible)
	_main._on_daily_requested()
	await _settle(2)
	await _settle(18)
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_c("Android geri → kapandı, Ana Sayfa (sekme 0)", not daily.visible and _main._active_tab == 0)
	_main._on_daily_requested()
	await _settle(4)
	var dim_at := Vector2(360.0, 60.0)
	_pointer(dim_at, true)
	await get_tree().process_frame
	_pointer(dim_at, false)
	await _settle(2)
	_c("karartma dokunuşu → kapandı; arkadaki üst satır ayarlar butonu AÇILMADI", not daily.visible
		and not _main._settings.visible and _main._active_tab == 0)
	# 540×960: yedi düğüm görünür ve panelde, KAPAT çerçevede ve ekranda.
	await _resize(Vector2i(540, 960))
	daily.open_popup(false, "", false, {"streak": 4, "reward": DailyReward.DAILY_DOUGH, "claimed_today": true,
		"just_claimed": false, "streak_broken": false})
	await _settle(4)
	var all_visible: bool = true
	for i in 7:
		var node: Control = strip.node(i)
		if not panel.get_global_rect().encloses(node.get_global_rect()) or node.size.x < 40.0:
			all_visible = false
	_c("540×960: 7 düğüm panelin içinde, her biri ≥ 40 tuval px (≥ 30 px fiziksel)", all_visible)
	_c("540×960: KAPAT çerçevede ve ekranda", panel.get_global_rect().encloses(daily.close_button().get_global_rect())
		and Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).encloses(frame.get_global_rect()))
	daily.close_popup()
	await _resize(VIEWS[0])
	_apply_showcase()
	home.refresh()


# --- Mola -----------------------------------------------------------------------

func _test_pause() -> void:
	print("-- Mola")
	_main._start_level(load("res://resources/levels/level_04.tres"))
	await get_tree().process_frame
	await get_tree().process_frame
	await _settle(2)
	_main.open_pause_menu()
	await _settle(4)
	var pause: CanvasLayer = _main._pause
	var frame: Control = pause.frame()
	var close: Button = frame.get_meta(&"close_button")
	var ribbon: Control = frame.get_meta(&"ribbon")
	_c("mola açık, board donuk", pause.visible and _main._board._is_menu_paused)
	_c("oturmuş X: halka var, kurdele kuyruğuyla kesişmiyor", close.has_meta(&"seat_ring")
		and not close.get_global_rect().intersects(ribbon.get_global_rect()))
	var buttons: Array[Button] = pause.buttons()
	_c("TASK/065: kurdele 'MOLA', altlık BÜYÜK HARF (DEVAM ET · YENİDEN BAŞLAT · ANA MENÜYE DÖN)",
		((ribbon as PanelContainer).get_meta(&"title_label") as Label).text == "MOLA"
		and buttons[1].text == "YENİDEN BAŞLAT" and buttons[2].text == "ANA MENÜYE DÖN")
	_c("hiyerarşi: DEVAM ET ButtonCTA (88) > Yeniden Başlat ButtonSecondary (58) = Ana Menüye Dön ButtonDanger (58)",
		buttons[0].theme_type_variation == &"ButtonCTA" and buttons[1].theme_type_variation == &"ButtonSecondary"
		and buttons[2].theme_type_variation == &"ButtonDanger" and buttons[0].size.y > buttons[1].size.y
		and buttons[2].size.y <= buttons[1].size.y + 0.5)
	var panel: Control = frame.get_meta(&"panel")
	var inside: bool = true
	for b in buttons:
		if not panel.get_global_rect().encloses(b.get_global_rect()):
			inside = false
	_c("üç eylem çerçevenin içinde, altlıkta (kaydırılmaz)", inside and buttons[0].get_parent() == frame.get_meta(&"footer"))
	var dim: ColorRect = pause.get_node("Center/Dim")
	_c("karartma tam ekran ve STOP (gameplay girdisi sızmaz)", dim.mouse_filter == Control.MOUSE_FILTER_STOP
		and dim.get_global_rect().encloses(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)))
	# Z-order: Ayarlar Mola'nın üstünde; Ayarlar açıkken mola açılmaz.
	_main.open_settings()
	await _settle(2)
	_c("Ayarlar mola üstünde (katman 13 > 12) ve görünür", _main._settings.visible and _main._settings.layer > pause.layer)
	_main.close_settings()
	await get_tree().process_frame
	_c("Ayarlar kapanınca mola açık kaldı, board hâlâ donuk", pause.visible and _main._board._is_menu_paused)
	_main.resume_game()
	await get_tree().process_frame
	_c("devam: mola kapandı, board çözüldü", not pause.visible and not _main._board._is_menu_paused)
	_main._on_board_settings_requested()
	await _settle(2)
	_main.open_pause_menu()
	await get_tree().process_frame
	_c("Ayarlar açıkken open_pause_menu mola AÇMAZ (tek odak kuralı)", _main._settings.visible and not pause.visible)
	_main.close_settings()
	await get_tree().process_frame
	_c("oyun içi Ayarlar kapanınca board çözüldü", not _main._board._is_menu_paused)
	_main.abandon_run()
	await _settle(2)
	_c("terk: Harita (sekme 1), board yok", _main._active_tab == 1 and _main._board == null)
	_main._show_tab(0)
	await _settle(2)


# --- Bonus Sandık ---------------------------------------------------------------

func _test_chest() -> void:
	print("-- Bonus Sandık bilgisi")
	_apply_showcase()
	var chest: CanvasLayer = _main._chest_info
	var file_before: PackedByteArray = FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH)
	var dough_before: int = SaveManager.dough()
	_main._on_chest_requested()
	await _settle(4)
	var frame: Control = chest.frame()
	var close: Button = frame.get_meta(&"close_button")
	var ribbon: Control = frame.get_meta(&"ribbon")
	_c("açık: 49/75, çubuk 49/75, 'Sandığa 26 birleşme kaldı'", chest.visible and chest.count_text() == "49/75"
		and absf(chest._bar.value - 49.0 / 75.0) < 0.011 and chest._remaining.text == "Sandığa 26 birleşme kaldı")
	_c("oturmuş X, kurdele kuyruğuyla kesişmiyor", close.has_meta(&"seat_ring")
		and not close.get_global_rect().intersects(ribbon.get_global_rect()))
	_c("TASK/065: kurdele 'BONUS SANDIK' (diğer kurdelelerle aynı büyük harf)",
		((ribbon as PanelContainer).get_meta(&"title_label") as Label).text == "BONUS SANDIK")
	var panel: Control = frame.get_meta(&"panel")
	_c("gövde (kuyu, kural, çubuk, not) panelde; OYNA altlıkta çerçevede",
		_children_inside(frame.get_meta(&"body"), panel.get_global_rect())
		and panel.get_global_rect().encloses(chest.play_button().get_global_rect())
		and chest.play_button().get_parent() == frame.get_meta(&"footer"))
	_c("sandık sanatı altın candy kuyuda (ödül rengi)", chest._well != null and chest._well.has_meta(&"art")
		and (chest._well.get_meta(&"art") as TextureRect).texture == chest.CHEST_ART)
	chest.close_info()
	SaveManager.data["merges_since_bonus_chest"] = 74
	_main._on_chest_requested()
	await _settle(2)
	_c("ilerleme kaynağı merges_since_bonus_chest: 74/75, 1 kaldı", chest.count_text() == "74/75"
		and chest._remaining.text == "Sandığa 1 birleşme kaldı")
	chest.play_button().pressed.emit()
	await _settle(2)
	_c("OYNA → kapandı, Harita (sekme 1)", not chest.visible and _main._active_tab == 1)
	_c("bilgi penceresi ödül VERMEDİ, kayda YAZMADI", SaveManager.dough() == dough_before
		and FileAccess.get_file_as_bytes(SaveManager.SAVE_PATH) == file_before)
	_main._show_tab(0)
	await _settle(2)
	_main._on_chest_requested()
	await _settle(2)
	await _settle(18)
	_main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_c("Android geri → sandık kapandı, Ana Sayfa", not chest.visible and _main._active_tab == 0)
	_apply_showcase()


# --- Kaynak hijyeni --------------------------------------------------------------

func _test_sources() -> void:
	print("-- kaynak hijyeni")
	var clean: bool = true
	for path in RUNTIME_FILES:
		var text: String = FileAccess.get_file_as_string(path)
		for word in FORBIDDEN:
			if text.contains(word):
				clean = false
				print("    yasak referans: ", path, " -> ", word)
	_c("runtime dosyalarında _visual_source / spike referansı yok", clean)
	var legacy_free: bool = true
	for path in MIGRATED_SOURCES:
		var text: String = FileAccess.get_file_as_string(path)
		for word in LEGACY:
			if text.contains(word):
				legacy_free = false
				print("    eski bağımlılık: ", path, " -> ", word)
	_c("taşınan ekranlarda panel_candy / ModalPanel / CandyButton / UiPalette yok", legacy_free)
	var shop_src: String = FileAccess.get_file_as_string("res://scripts/ui/shop_screen.gd")
	_c("Mağaza onayı TASK/062 V3: UiKit.confirm_shell (modal_shell v2 iskeleti; eski modal_frame yok)",
		shop_src.contains("UiKit.confirm_shell(") and not shop_src.contains("UiKit.modal_frame("))
	var daily_src: String = FileAccess.get_file_as_string("res://scripts/ui/daily_rewards_popup.gd")
	var settings_src: String = FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	_c("Günlük penceresi kayda yazmıyor (add_dough / record_daily_login / claim_if_new_day / save_game yok)",
		not daily_src.contains("add_dough(") and not daily_src.contains("record_daily_login(")
		and not daily_src.contains("claim_if_new_day(") and not daily_src.contains("save_game("))
	_c("eski günlük penceresi (daily_reward_popup) repoda ve Main'de yok",
		not FileAccess.file_exists("res://scripts/ui/daily_reward_popup.gd")
		and not FileAccess.file_exists("res://scenes/ui/daily_reward_popup.tscn")
		and not FileAccess.get_file_as_string("res://scripts/main.gd").contains("daily_reward_popup"))
	_c("Ayarlar yalnız set_sfx_enabled / set_haptics_enabled yazıyor", settings_src.contains("SaveManager.set_sfx_enabled(")
		and settings_src.contains("SaveManager.set_haptics_enabled(") and not settings_src.contains("save_game(")
		and not settings_src.contains("add_dough("))
	_c("Günlük / Ayarlar / Mola / Sandık _process kullanmıyor (dinlenmede işlem yok)",
		not daily_src.contains("func _process") and not settings_src.contains("func _process")
		and not FileAccess.get_file_as_string("res://scripts/ui/streak_strip.gd").contains("func _process")
		and not FileAccess.get_file_as_string("res://scripts/ui/pause_menu.gd").contains("func _process")
		and not FileAccess.get_file_as_string("res://scripts/ui/bonus_chest_info.gd").contains("func _process"))


# --- Yardımcılar -----------------------------------------------------------------

func _restore_save_file() -> void:
	if not _had_save:
		if FileAccess.file_exists(SaveManager.SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.SAVE_PATH))
		return
	var file := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_buffer(_save_bytes)
		file.close()


## Yerel takvimde "dün" (DailyReward yerel günü okur).
func _yesterday() -> String:
	var local_unix: int = Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())
	return Time.get_date_string_from_unix_time(local_unix - 86400)


func _resize(view: Vector2i) -> void:
	get_window().size = view
	await get_tree().process_frame
	await get_tree().process_frame


## N kare bekler (açılış tween'i 0.2 sn; 12+ kare = yerleşim + tween biter).
func _settle(frames: int) -> void:
	for i in maxi(frames, 1):
		await get_tree().process_frame
	if frames >= 4:
		await get_tree().create_timer(0.25).timeout
		await get_tree().process_frame


func _pointer(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	if pressed:
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(ev)


func _pill_text(pill: Control) -> String:
	return (pill.get_meta(&"value_label") as Label).text


## Görünür çocukların (ve alt ağaçtaki etiket/butonların) global dikdörtgeni
## `rect`'in içinde mi.
## Ayarlar gövdesi: kaydırılıyorsa satırlar kaydırma alanının dışına taşabilir (kırpılır) — o zaman kaydırma alanı
## panelde olmalı; kaydırılmıyorsa gizlilik metni ve her satır panelde.
func _settings_body_fits(settings: CanvasLayer, frame: Control, panel: Control) -> bool:
	if bool(frame.get_meta(&"body_scrolls")):
		return panel.get_global_rect().encloses((frame.get_meta(&"scroll") as Control).get_global_rect().grow(-0.5))
	return panel.get_global_rect().encloses(settings._privacy_text.get_global_rect()) \
		and _children_inside(frame.get_meta(&"body"), panel.get_global_rect())


func _children_inside(container: Control, rect: Rect2) -> bool:
	for child in container.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		if not rect.encloses(control.get_global_rect().grow(-0.5)):
			print("    dışarıda: ", control.name, " ", control.get_global_rect(), " panel ", rect)
			return false
	return true


func _count_class(root: Node, klass: String, name_part: String) -> int:
	var n: int = 0
	for node in root.get_children():
		if node.is_class(klass) and String(node.name).contains(name_part):
			n += 1
	return n


func _count_named(root: Node, name_part: String) -> int:
	var n: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if String(node.name).contains(name_part):
			n += 1
		for child in node.get_children():
			stack.append(child)
	return n


func _apply_showcase() -> void:
	SaveManager.data["highest_level_unlocked"] = 4
	SaveManager.data["level_stars"] = {"1": 2, "2": 3, "3": 3}
	SaveManager.data["dough"] = 335
	SaveManager.data["daily_streak"] = 2
	SaveManager.data["last_login_date"] = Time.get_date_string_from_system()
	SaveManager.data["unlocked_skins"] = ["common_01", "common_02", "rare_02", "common_04", "rare_05", "epic_01"]
	SaveManager.data["merges_since_bonus_chest"] = 49
	SaveManager.data["endless_high_score"] = 0
	SaveManager.data["powerups"] = {"bomb": 4, "upgrade": 1, "shake": 0, "clear_small": 0}
	SaveManager.data["rewarded_power_quota"] = RewardedPolicy.empty_block()
	SaveManager.data["sfx_enabled"] = true
	SaveManager.data["haptics_enabled"] = true
