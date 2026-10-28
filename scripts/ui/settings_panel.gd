extends CanvasLayer
## Ayarlar penceresi — production yeniden kurulum (M8.6-08), bilerek küçük:
##
##   Ses Efektleri   gerçek anahtar: SFX bus'ını susturur, kayda yazar
##   Titreşim        gerçek anahtar (M8.5-15): Haptics'i kapatır, kayda yazar
##   Bildirimler     gerçek anahtar (owner 2026-10-28, GAME_DESIGN §5.4.2): günlük ödül hatırlatıcısı; kapalı → bekleyen
##                   hatırlatıcı iptal, yenisi kurulmaz (Main `notifications_toggled` → DailyReminder.refresh)
##   Language / Dil  (yerelleştirme, 2026-10-20) English | Türkçe: dokununca dil kayda denetimli yazılır
##                   (`Localization.change_language`) ve yeniden başlatmadan uygulanır — açık ekran / pencere
##                   metinleri `Localization.locale_changed` ile tazelenir. Kayıt yazılamazsa dil DEĞİŞMEZ ve satırın
##                   altında hata yazısı çıkar (kalıcıymış gibi davranılmaz). Dil adları çevrilmez (endonym).
##   Gizlilik        kısa, doğru metin (hesap/sunucu/analitik yok; reklam
##                   için Google AdMob — M8.9-01) — Göster/Gizle ile
##                   pencerenin İÇİNDE açılır
##   Gizlilik seçenekleri  (M8.9-01) YALNIZ UMP gerekli diyorsa görünür (M9-01:
##                   `getPrivacyOptionsRequirementStatus() == REQUIRED`): Aç →
##                   SDK'nın kendi gizlilik seçenekleri formu. SDK gerekli
##                   demiyorsa satır GİZLİ (sahte kontrol yok).
##   Gizlilik politikası   (M9-01) Play'in "uygulama içinde de" şartı için
##                   barındırılan politikaya bağlantı; URL owner'da (project.godot
##                   `squishy/privacy/policy_url`) — boşken satır HİÇ görünmez.
##   Yaş bilgisi     (TASK/043) doğum tarihini yeniden girme — Main nötr yaş ekranını
##                   yeniden giriş kipinde açar. Kayıtlı yaş / tarih GÖSTERİLMEZ (doğum
##                   tarihi saklanmıyor). Yalnız reklam yöneticisi varken ve yaş bandı
##                   biliniyorken (TEEN / ADULT) görünür (`set_age_info_visible`).
##   Sürüm           uygulama adı + sürüm (project.godot → config/version)
##   Kapat           altlıkta ikincil buton; X ve karartma da kapatır
##
## MÜZİK ANAHTARI BİLEREK YOK: arka plan müziği v1 non-goal (GAME_DESIGN §6),
## Music bus'ı boş. Hiçbir şey çalmayan bir "Müzik" anahtarı sahte bir
## kontrol olurdu. Müzik gelirse `UiKit.settings_row` ile tek satır eklenir.
##
## Görsel: `UiKit.modal_shell` (shell v2, tepelik + gövde içi AYARLAR
## başlığı + oturmuş X), `UiKit.settings_row` (picto kuyucuk + Baloo başlık +
## `UiKit.switch_toggle`), altlıkta sürüm + Kapat. M8.6-07 denetiminin
## onayladığı taşma kusuru (Gizlilik → Göster metni sabit 600×560
## çerçeveden dışarı itiyordu) burada YAPISAL olarak kapandı: pencere
## içeriği kadar büyür, güvenli yüksekliği aşınca gövde kaydırılır, sürüm
## ve Kapat altlıkta cercevenin içinde kalır.
##
## TASK/064 V3 dokunma kuralı (UI_VISUAL_SYSTEM §27.1): anahtar görseli 96×52 aynen, dokunma alanı 96×64 (kart içi
## kompakt hedef; ray `UiToggle.track_size` ile ortada); satır düğmeleri (Göster / Aç / Güncelle) 64 px; altlıkta V3
## `SquishyButton` SECONDARY NORMAL "KAPAT" (84 px — refill penceresinin KAPAT ailesi). Satırlar arası boşluk 8: komşu
## dokunma alanları arasında ≥ 12 px. Metinler (gizlilik / yaş / politika) bilerek açık kalır (§29: yasal / uyum).
##
## Kayıt sözleşmesi DEĞİŞMEDİ: yalnız `SaveManager.set_sfx_enabled` /
## `set_haptics_enabled` / `set_notifications_enabled` yazar (anahtar dokunuşunda); açılış/kapanış yazmaz.
## Katman 13: Mola (12) üstünde — ikisi de açıksa Ayarlar önde ve Mola'nın
## girdisi karartmanın arkasında kalır (M8.6-07 z-order bulgusu).

signal closed
## TASK/043: "Yaş bilgisi → Güncelle" — Main nötr yaş ekranını yeniden giriş kipinde açar.
signal age_info_requested
## §5.4.2: Bildirimler anahtarı kayda yazıldı — Main hatırlatıcıyı yeniden değerlendirir.
signal notifications_toggled(on: bool)

## Metinler çeviri anahtarı (localization/core.csv, SET_ öneki); görünen metin `Localization.t` / `bind`.
## Gizlilik metni (2026-10-20): eski "Uygulama içi satın alma yok." cümlesi 8 ürünlük owner kararıyla doğru değildi —
## isteğe bağlı satın alma Google Play üzerinden; kart verisi oyunda yok; oyun yalnız ürünü teslim etmek için gerekeni
## saklar. Reklam / rıza / yaş grubu / yerel kayıt bilgileri aynen.
const PRIVACY_TEXT: String = "SET_PRIVACY_TEXT"
const AGE_INFO_TITLE: String = "SET_AGE_INFO"
const AGE_INFO_BUTTON: String = "SET_UPDATE"
const PRIVACY_OPTIONS_TITLE: String = "SET_PRIVACY_OPTIONS"
const PRIVACY_OPTIONS_BUTTON: String = "SET_OPEN"
const PRIVACY_POLICY_TITLE: String = "SET_PRIVACY_POLICY"
## Owner'ın barındırdığı politika (M9-01); boş = satır yok.
const PRIVACY_POLICY_SETTING: String = "squishy/privacy/policy_url"
const MODAL_WIDTH: float = 560.0
## TASK/064: anahtarın görünen rayı (değişmedi) ve dokunma alanı; satır düğmelerinin genişliği.
const TOGGLE_TRACK: Vector2 = Vector2(96, 52)
const TOGGLE_HIT: Vector2 = Vector2(96, UiTokens.TOUCH_COMPACT)
const ROW_BUTTON: Vector2 = Vector2(132, UiTokens.TOUCH_COMPACT)
const CLOSE_TEXT: String = "UI_CLOSE"
## Pencerenin altında en az bu kadar pay (tuval px): masaüstünde güvenli alanın altı 0 ölçülür; uzun gizlilik metni
## (Firebase cümlesi, 2026-10-28) pencereyi alt gezinme bölgesine uzatmasın — gövde kaydırılır.
const BOTTOM_GUARD: float = 120.0
## Dil seçici (owner kararı 2026-10-28, yedi dil): satırda seçili dili yazan tek düğme; dokununca altında dil listesi.
const LANGUAGE_PICKER: Vector2 = Vector2(232, UiTokens.TOUCH_COMPACT)
## Listedeki her dil düğmesi: tam genişlik, satır düğmesi yüksekliği.
const LANGUAGE_BUTTON: Vector2 = Vector2(0, UiTokens.TOUCH_COMPACT)
## Seçici düğmesinde dil adının yanındaki işaret (fontlarda "›" var, "▾" yok).
const LANGUAGE_PICKER_MARK: String = "  ›"  # i18n-ok: sembol

var _frame: Control
var _sfx_toggle: UiToggle
var _haptics_toggle: UiToggle
var _notifications_toggle: UiToggle
var _privacy_button: Button
## Genişleyen gizlilik bloğu (metin plakası). Adı ui_smoke_test ile aynı.
var _privacy: PanelContainer
var _privacy_text: Label
## Reklam rızası giriş noktası (M8.9-01): satır + ayırıcı, varsayılan gizli.
var _privacy_options_row: HBoxContainer
var _privacy_options_divider: Control
var _privacy_options_button: Button
## `privacy_options_required()` / `show_privacy_options()` + sinyal
## `privacy_options_changed(required)` sunan nesne (MonetizationManager);
## null = reklam yöneticisi yok → satır hiç görünmez.
var _privacy_options_source: Object = null
## Gizlilik politikası bağlantısı (M9-01): satır + ayırıcı, URL yoksa gizli.
var _privacy_policy_row: HBoxContainer
var _privacy_policy_divider: Control
var _privacy_policy_button: Button
## Yaş bilgisi (TASK/043): satır + ayırıcı, varsayılan gizli (Main açar).
var _age_info_row: HBoxContainer
var _age_info_divider: Control
var _age_info_button: Button
var _age_info_visible: bool = false
var _about: Label
var _close: SquishyButton
## Dil satırı: seçici düğmesi + açılır liste (dil kodu → düğme); kayıt hatası yazısı (varsayılan gizli).
var _language_row: HBoxContainer
var _language_picker: Button
var _language_list: PanelContainer
var _language_buttons: Dictionary = {}
var _language_status: Label

@onready var _dim: ColorRect = $Center/Dim
@onready var _anchor: CenterContainer = $Center/Anchor


func _ready() -> void:
	visible = false
	_frame = UiKit.modal_shell(Localization.t("SET_TITLE"), MODAL_WIDTH, &"heading", true, true)
	Localization.bind(_frame.get_meta(&"heading"), "SET_TITLE")
	_anchor.add_child(_frame)
	var body: VBoxContainer = _frame.get_meta(&"body")
	body.add_theme_constant_override("separation", UiTokens.SPACE_SM)

	_sfx_toggle = _make_toggle()
	GestureGuard.own(_sfx_toggle)
	_sfx_toggle.toggled.connect(_on_sfx_toggled)
	body.add_child(_row("sound_on", "SET_SFX", _sfx_toggle))
	body.add_child(UiKit.settings_divider())
	_haptics_toggle = _make_toggle()
	GestureGuard.own(_haptics_toggle)
	_haptics_toggle.toggled.connect(_on_haptics_toggled)
	body.add_child(_row("vibration", "SET_VIBRATION", _haptics_toggle))
	body.add_child(UiKit.settings_divider())
	_notifications_toggle = _make_toggle()
	_notifications_toggle.name = "NotificationsToggle"
	GestureGuard.own(_notifications_toggle)
	_notifications_toggle.toggled.connect(_on_notifications_toggled)
	body.add_child(_row("bell", "SET_NOTIFICATIONS", _notifications_toggle))
	body.add_child(UiKit.settings_divider())
	_build_language_row(body)
	body.add_child(UiKit.settings_divider())
	_privacy_button = UiKit.button(Localization.t("SET_SHOW"), &"ButtonSecondary")
	_privacy_button.custom_minimum_size = ROW_BUTTON
	_privacy_button.pressed.connect(_toggle_privacy)
	body.add_child(_row("info", "SET_PRIVACY", _privacy_button))

	# Gizlilik metni: bir ton geri krem plaka, gövde yazısı; yalnız açıkken.
	_privacy = UiKit.flat_plate("frame_round20", UiTokens.CREAM_DEEP)
	_privacy.name = "Privacy"
	_privacy.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_privacy.add_theme_stylebox_override("panel",
		UiKit.style("frame_round20", UiTokens.CREAM_DEEP, Vector4(18, 14, 18, 16)))
	_privacy.visible = false
	var privacy_column := VBoxContainer.new()
	privacy_column.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	privacy_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_privacy.add_child(privacy_column)
	_privacy_text = UiKit.label(Localization.t(PRIVACY_TEXT), &"LabelBody")
	Localization.bind(_privacy_text, PRIVACY_TEXT)
	_privacy_text.add_theme_color_override("font_color", UiTokens.TEXT_SECONDARY)
	_privacy_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_privacy_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	privacy_column.add_child(_privacy_text)
	var privacy_gap := Control.new()
	privacy_gap.name = "PrivacyGap"
	privacy_gap.custom_minimum_size = Vector2(0, UiTokens.SPACE_SM)
	privacy_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	privacy_gap.visible = false
	body.add_child(privacy_gap)
	body.add_child(_privacy)
	_privacy.set_meta(&"gap", privacy_gap)

	# Gizlilik seçenekleri (UMP): yalnız SDK "gerekli" derken görünür.
	_privacy_options_divider = UiKit.settings_divider()
	_privacy_options_divider.name = "PrivacyOptionsDivider"
	_privacy_options_divider.visible = false
	body.add_child(_privacy_options_divider)
	_privacy_options_button = UiKit.button(Localization.t(PRIVACY_OPTIONS_BUTTON), &"ButtonSecondary")
	Localization.bind(_privacy_options_button, PRIVACY_OPTIONS_BUTTON)
	_privacy_options_button.custom_minimum_size = ROW_BUTTON
	GestureGuard.on_pressed(_privacy_options_button, _on_privacy_options_pressed)
	_privacy_options_row = _row("lock", PRIVACY_OPTIONS_TITLE, _privacy_options_button)
	_privacy_options_row.name = "PrivacyOptionsRow"
	_privacy_options_row.visible = false
	body.add_child(_privacy_options_row)
	_apply_privacy_options_visibility()

	# Gizlilik politikası (M9-01): yalnız owner bir https URL'i verdiyse.
	_privacy_policy_divider = UiKit.settings_divider()
	_privacy_policy_divider.name = "PrivacyPolicyDivider"
	body.add_child(_privacy_policy_divider)
	_privacy_policy_button = UiKit.button(Localization.t(PRIVACY_OPTIONS_BUTTON), &"ButtonSecondary")
	Localization.bind(_privacy_policy_button, PRIVACY_OPTIONS_BUTTON)
	_privacy_policy_button.custom_minimum_size = ROW_BUTTON
	GestureGuard.on_pressed(_privacy_policy_button, _on_privacy_policy_pressed)
	_privacy_policy_row = _row("help", PRIVACY_POLICY_TITLE, _privacy_policy_button)
	_privacy_policy_row.name = "PrivacyPolicyRow"
	body.add_child(_privacy_policy_row)
	_apply_privacy_policy_visibility()

	# Yaş bilgisi (TASK/043): yalnız Main görünür yapınca (reklam yöneticisi + bilinen bant).
	_age_info_divider = UiKit.settings_divider()
	_age_info_divider.name = "AgeInfoDivider"
	body.add_child(_age_info_divider)
	_age_info_button = UiKit.button(Localization.t(AGE_INFO_BUTTON), &"ButtonSecondary")
	Localization.bind(_age_info_button, AGE_INFO_BUTTON)
	_age_info_button.custom_minimum_size = ROW_BUTTON
	GestureGuard.on_pressed(_age_info_button, _on_age_info_pressed)
	_age_info_row = _row("calendar", AGE_INFO_TITLE, _age_info_button)
	_age_info_row.name = "AgeInfoRow"
	body.add_child(_age_info_row)
	_apply_age_info_visibility()

	# Altlık: sürüm (düşük vurgu) + Kapat. Hiç kaydırılmaz.
	var footer: VBoxContainer = _frame.get_meta(&"footer")
	var footer_gap := Control.new()
	footer_gap.custom_minimum_size = Vector2(0, UiTokens.SPACE_SM)
	footer_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(footer_gap)
	var version: String = String(ProjectSettings.get_setting("application/config/version", "dev"))
	_about = UiKit.label("", &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	Localization.bind(_about, "SET_VERSION", [version])
	_about.add_theme_color_override("font_color", UiTokens.TEXT_TERTIARY)
	footer.add_child(_about)
	_close = SquishyButton.new(Localization.t(CLOSE_TEXT), SquishyButton.Kind.SECONDARY, SquishyButton.SizeClass.NORMAL)
	Localization.bind(_close, CLOSE_TEXT)
	_close.name = "Close"
	GestureGuard.on_pressed(_close, close_panel)
	footer.add_child(_close)

	GestureGuard.on_pressed(_frame.get_meta(&"close_button") as Button, close_panel)
	UiKit.attach_dim_close(_dim, close_panel)
	UiKit.modal_relayout(_frame)
	Localization.locale_changed.connect(_on_locale_changed)


## Ayar satırı + başlığın çeviri bağı (dil değişince başlık kendiliğinden yeniden yazılır).
func _row(icon_role: String, key: String, control: Control) -> HBoxContainer:
	var row: HBoxContainer = UiKit.settings_row(icon_role, Localization.t(key), control)
	Localization.bind(row.get_meta(&"title_label"), key)
	return row


## Language / Dil satırı: seçili dili yazan tek düğme (her dil kendi adıyla); dokununca altında yedi dilin listesi
## açılır (gizlilik metni gibi pencere içi plaka — iç içe pencere / ayrı geri tuşu yolu yok), seçili olan birincil
## renkte; seçim listeyi kapatır. Picto paketinde dünya / dil ikonu yok: kuyucukta "Aa" yazısı (yer tutucu; owner
## ikonu gelirse `settings_row` rolü).
func _build_language_row(body: VBoxContainer) -> void:
	_language_picker = UiKit.button(Localization.language_name(Localization.current()) + LANGUAGE_PICKER_MARK,
		&"ButtonSecondary")
	_language_picker.name = "LanguagePicker"
	_language_picker.custom_minimum_size = LANGUAGE_PICKER
	GestureGuard.on_pressed(_language_picker, _toggle_language_list)
	_language_row = _row("info", "SET_LANGUAGE", _language_picker)
	_language_row.name = "LanguageRow"
	var picto: Control = _language_row.get_meta(&"icon")
	picto.visible = false
	var glyph: Label = UiKit.label("Aa", &"LabelSection", HORIZONTAL_ALIGNMENT_CENTER)  # i18n-ok: dil simgesi (yer tutucu)
	glyph.name = "LanguageGlyph"
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.add_theme_color_override("font_color", UiTokens.TEXT_PRIMARY)
	glyph.add_theme_font_size_override("font_size", 20)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picto.get_parent().add_child(glyph)
	body.add_child(_language_row)
	_language_list = UiKit.flat_plate("frame_round20", UiTokens.CREAM_DEEP)
	_language_list.name = "LanguageList"
	_language_list.add_theme_stylebox_override("panel",
		UiKit.style("frame_round20", UiTokens.CREAM_DEEP, Vector4(14, 12, 14, 12)))
	_language_list.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", UiTokens.SPACE_SM)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_language_list.add_child(column)
	for code: String in Localization.SUPPORTED:
		var button: Button = UiKit.button(Localization.language_name(code), &"ButtonSecondary")
		button.name = "Language_" + code
		button.custom_minimum_size = LANGUAGE_BUTTON
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Liste kaydırılabilir gövdede: sürükleme kaydırır, basış iptal olur (M8.6-06 dersi).
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		GestureGuard.on_pressed(button, _on_language_pressed.bind(code))
		column.add_child(button)
		_language_buttons[code] = button
	body.add_child(_language_list)
	_language_status = UiKit.label(Localization.t("ERR_LANGUAGE_SAVE"), &"LabelCaption", HORIZONTAL_ALIGNMENT_CENTER)
	Localization.bind(_language_status, "ERR_LANGUAGE_SAVE")
	_language_status.name = "LanguageStatus"
	_language_status.add_theme_color_override("font_color", UiTokens.ROLE_DANGER_DEEP)
	_language_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_language_status.visible = false
	body.add_child(_language_status)
	_apply_language_selection()


func _apply_language_selection() -> void:
	var current: String = Localization.current()
	_language_picker.text = Localization.language_name(current) + LANGUAGE_PICKER_MARK
	for code: String in _language_buttons:
		var button: Button = _language_buttons[code]
		button.theme_type_variation = &"ButtonPrimary" if code == current else &"ButtonSecondary"
		button.set_meta(&"selected", code == current)


## Seçici düğmesi: dil listesini açar / kapar.
func _toggle_language_list() -> void:
	if not visible:
		return
	AudioManager.play(&"ui_tap")
	_set_language_list_open(not _language_list.visible)


func _set_language_list_open(open: bool) -> void:
	_language_list.visible = open
	if visible:
		UiKit.modal_relayout(_frame)
	if open:
		# Kısa ekranda liste gövdenin altında kalabilir: açılınca görünür alana kaydır.
		await get_tree().process_frame
		if is_instance_valid(_language_list) and _language_list.visible:
			(_frame.get_meta(&"scroll") as ScrollContainer).ensure_control_visible(_language_list)


## Dil düğmesi: kayıt denetimli yazılır; FAILED → dil değişmez + hata yazısı (liste açık kalır). Aynı dile dokunuş
## yazmaz. Başarılı seçim listeyi kapatır.
func _on_language_pressed(code: String) -> void:
	if not visible:
		return
	AudioManager.play(&"ui_tap")
	var outcome: int = Localization.change_language(code)
	_language_status.visible = outcome == SaveFile.Outcome.FAILED
	_apply_language_selection()
	_set_language_list_open(outcome == SaveFile.Outcome.FAILED)


## Dil uygulandı (bu pencereden ya da başka yerden): bağlı metinler zaten yeniden yazıldı; burada dinamik olanlar.
func _on_locale_changed(_locale: String) -> void:
	_set_privacy_open(_privacy.visible)
	_apply_language_selection()
	if visible:
		UiKit.modal_relayout(_frame)


## Anahtar: `UiKit.switch_toggle` (nane ray + LayerLab topuz). MOUSE_FILTER_PASS:
## gövde kısa ekranda kaydırılabildiğinde anahtardan başlayan sürükleme de
## kaydırır (Mağaza SATIN AL dersi, M8.6-06.3); BaseButton kaydırma başlayınca
## basışı iptal eder, anahtar yanlışlıkla dönmez. TASK/064: ray 96×52 görünür,
## dokunma alanı 96×64 (satır yüksekliğinin tamamı).
func _make_toggle() -> UiToggle:
	var toggle := UiKit.switch_toggle(true)
	toggle.custom_minimum_size = TOGGLE_HIT
	toggle.track_size = TOGGLE_TRACK
	toggle.mouse_filter = Control.MOUSE_FILTER_PASS
	return toggle


func open_panel() -> void:
	_sfx_toggle.set_on(SaveManager.sfx_enabled())
	_language_status.visible = false
	_language_list.visible = false
	_apply_language_selection()
	_haptics_toggle.set_on(SaveManager.haptics_enabled())
	_notifications_toggle.set_on(SaveManager.notifications_enabled())
	_set_privacy_open(false)
	_apply_privacy_options_visibility()
	_apply_privacy_policy_visibility()
	_apply_age_info_visibility()
	visible = true
	var view: Vector2 = get_viewport().get_visible_rect().size
	UiKit.set_modal_height_cap(_frame, view.y - UiKit.safe_top(view) - maxf(UiKit.bottom_inset(view), BOTTOM_GUARD)
		- 2.0 * UiKit.MODAL_OUTER_MARGIN - float(_frame.get_meta(&"overhang", UiKit.MODAL_RIBBON_OVERHANG)))
	(_frame.get_meta(&"scroll") as ScrollContainer).scroll_vertical = 0
	UiMotion.modal_open(_frame, _dim)
	AudioManager.play(&"ui_modal_open")


func close_panel() -> void:
	if not visible:
		return
	visible = false
	AudioManager.play(&"ui_modal_close")
	closed.emit()


## TASK/053: KAPALI pencere eylem üretmez. Pencere bir kontrol BASILIYKEN gizlenirse (round bitişi Ayarlar'ı kapatır; ya
## da Android geri) Godot gizleme anında o düğmeye sentetik bırakış yollar ve son girdi işlenmemişse BaseButton onu
## tıklama sayar (TASK/049'un Mola dersi) — tercih yazılmaz, yaş / gizlilik penceresi açılmaz, tarayıcı açılmaz.
## Anahtarın durumu (`button_pressed`) bir sonraki `open_panel()`'da kayıttan yeniden kurulur (`set_on`); süren topuz
## animasyonu / basış ölçeği bu kurulumun dışında (kozmetik — Android geri yolunda tabanda da aynı). Gizlilik metni
## (yalnız pencere içi, açılışta kapanır) ve kapanış (`close_panel` zaten görünürlükle korunur) bu kapsamda değil.
func _on_sfx_toggled(on: bool) -> void:
	if not visible:
		return
	# TASK/055: geçersiz dokunuşun (pencere odağı kaybındaki bayat tıklama) anahtarı tercih YAZMAZ; anahtar kayıttaki
	# değere geri döner (iptal / gizleme yolunda motor anahtarı hiç çevirmez — GestureGuard basışı önceden bitirir).
	if not GestureGuard.allows(_sfx_toggle):
		_sfx_toggle.set_on(SaveManager.sfx_enabled())
		return
	SaveManager.set_sfx_enabled(on)
	# Açınca duyulur bir onay; kapatınca zaten sessiz.
	if on:
		AudioManager.play(&"ui_toggle_on")


func _on_haptics_toggled(on: bool) -> void:
	if not visible:
		return
	if not GestureGuard.allows(_haptics_toggle):
		_haptics_toggle.set_on(SaveManager.haptics_enabled())
		return
	SaveManager.set_haptics_enabled(on)
	# Açınca hissedilir bir onay (destekleyen cihazda); kapatınca zaten yok.
	if on:
		Haptics.medium()


func _on_notifications_toggled(on: bool) -> void:
	if not visible:
		return
	if not GestureGuard.allows(_notifications_toggle):
		_notifications_toggle.set_on(SaveManager.notifications_enabled())
		return
	SaveManager.set_notifications_enabled(on)
	notifications_toggled.emit(on)


func _toggle_privacy() -> void:
	_set_privacy_open(not _privacy.visible)


func _set_privacy_open(open: bool) -> void:
	_privacy.visible = open
	(_privacy.get_meta(&"gap") as Control).visible = open
	_privacy_button.text = Localization.t("SET_HIDE") if open else Localization.t("SET_SHOW")


# --- Gizlilik seçenekleri (M8.9-01) ---------------------------------------------

## Main bağlar (yönetici yoksa null). SDK durumu değişince satır güncellenir.
func set_privacy_options_source(source: Object) -> void:
	if _privacy_options_source != null and _privacy_options_source.has_signal("privacy_options_changed"):
		_privacy_options_source.privacy_options_changed.disconnect(_on_privacy_options_changed)
	_privacy_options_source = source
	if source != null and source.has_signal("privacy_options_changed"):
		source.privacy_options_changed.connect(_on_privacy_options_changed)
	_apply_privacy_options_visibility()


func _on_privacy_options_changed(_required: bool) -> void:
	_apply_privacy_options_visibility()


func _privacy_options_required() -> bool:
	return (_privacy_options_source != null and is_instance_valid(_privacy_options_source)
		and _privacy_options_source.has_method("privacy_options_required")
		and _privacy_options_source.privacy_options_required())


func _apply_privacy_options_visibility() -> void:
	if _privacy_options_row == null:
		return
	var required: bool = _privacy_options_required()
	_privacy_options_row.visible = required
	_privacy_options_divider.visible = required
	if visible and _frame != null:
		UiKit.modal_relayout(_frame)


func _on_privacy_options_pressed() -> void:
	if not visible or not _privacy_options_required() or not _privacy_options_source.has_method("show_privacy_options"):
		return
	AudioManager.play(&"ui_tap")
	_privacy_options_source.show_privacy_options()


# --- Gizlilik politikası (M9-01) --------------------------------------------------

## Owner'ın verdiği politika URL'i; yalnız https kabul (boş/başka → "").
static func privacy_policy_url() -> String:
	var url: String = String(ProjectSettings.get_setting(PRIVACY_POLICY_SETTING, "")).strip_edges()
	return url if url.begins_with("https://") else ""


func _apply_privacy_policy_visibility() -> void:
	if _privacy_policy_row == null:
		return
	var shown: bool = not privacy_policy_url().is_empty()
	_privacy_policy_row.visible = shown
	_privacy_policy_divider.visible = shown
	if visible and _frame != null:
		UiKit.modal_relayout(_frame)


func _on_privacy_policy_pressed() -> void:
	var url: String = privacy_policy_url()
	if not visible or url.is_empty():
		return
	AudioManager.play(&"ui_tap")
	OS.shell_open(url)


# --- Yaş bilgisi (TASK/043) --------------------------------------------------------------

## Main: reklam yöneticisi varken ve yaş bandı TEEN / ADULT iken true. Bilinmeyen yaş
## zorunlu yaş ekranıyla (kabukta) çözülür; 13 altı Ayarlar'a hiç ulaşamaz (kısıt ekranı).
func set_age_info_visible(shown: bool) -> void:
	_age_info_visible = shown
	_apply_age_info_visibility()


func _apply_age_info_visibility() -> void:
	if _age_info_row == null:
		return
	_age_info_row.visible = _age_info_visible
	_age_info_divider.visible = _age_info_visible
	if visible and _frame != null:
		UiKit.modal_relayout(_frame)


func _on_age_info_pressed() -> void:
	if not visible or not _age_info_visible:
		return
	AudioManager.play(&"ui_tap")
	age_info_requested.emit()


func age_info_row() -> HBoxContainer:
	return _age_info_row


func age_info_button() -> Button:
	return _age_info_button


## Testler / araçlar için.
func frame() -> Control:
	return _frame


func privacy_policy_row() -> HBoxContainer:
	return _privacy_policy_row


func privacy_options_row() -> HBoxContainer:
	return _privacy_options_row


func privacy_options_button() -> Button:
	return _privacy_options_button


func is_privacy_open() -> bool:
	return _privacy.visible


func notifications_toggle() -> UiToggle:
	return _notifications_toggle


func language_row() -> HBoxContainer:
	return _language_row


## Listedeki dil düğmesi (liste kapalıyken görünmez — önce `language_picker()`).
func language_button(code: String) -> Button:
	return _language_buttons.get(code) as Button


func language_picker() -> Button:
	return _language_picker


func language_list() -> PanelContainer:
	return _language_list


func language_status() -> Label:
	return _language_status
