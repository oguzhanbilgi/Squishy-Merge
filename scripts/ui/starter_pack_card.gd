class_name StarterPackCard
extends Control
## TASK/062 Phase 1B — Başlangıç Paketi teklif kartı (V3 dili: TASK/057 `OfferCard` premium primitifinin ÜSTÜNE kurulur —
## OfferCard'a dokunulmaz). Bu dalda HİÇBİR ekrana BAĞLI DEĞİL (Ana Sayfa `OfferSlot` / Mağaza entegrasyonu lead'in işi —
## INTEGRATION_PLAN.md). Kart hak vermez, satın alma yapmaz: yalnız `buy_pressed` yayar; kararı BillingService verir.
##
##   [⏱ 2G 5S]                               süre cipi (kalan süre `remaining_provider`dan; saat geri alınca artmaz)
##        ★ BAŞLANGIÇ PAKETİ ★                OfferCard altın premium bandı
##   (Bomba 3)(Büyütücü 3)(Sarsıntı 3)(Temizleyici 3)(Hamur 500)    owner sanatı + adet cipi
##            [  ₺xx,xx  ]                    fiyat CTA'sı = Play'in biçimlendirilmiş fiyatı (AYNEN)
##
## KURALLAR: fiyat metni YALNIZ çağıranın verdiği Play ürün ayrıntısından (`set_price_text`) — kodda fiyat / para birimi /
## indirim YOK; fiyat yokken CTA GİZLİ (sahte satın alma düğmesi yok). Değer / indirim etiketi KULLANILMAZ (owner kararı
## bekliyor). TEXT-LIGHT: başlık + ikonlar + adet + süre + fiyat; açıklayıcı alt yazı yok.
## Durumlar: OFFER (CTA etkin) · BUSY (Play sayfası açık — CTA pasif, fiyat görünür) · PAYMENT_PENDING (bekleyen ödeme —
## CTA pasif "BEKLEMEDE", süre cipi yok: ödeme süreden bağımsız tamamlanır).
##
## Store V4 (release sprint, English-first): `set_localized(true)` (Mağaza ÖZEL TEKLİF bölümü; Ana Sayfa yuvası da
## kullanmalı) → başlık / BEKLEMEDE / süre metni `localization/store.csv` anahtarlarından (IAP_STARTER_PACK_NAME,
## IAP_STATE_PENDING, IAP_TIMER_DAYS) ve "TEK SEFERLİK" etiketi (IAP_TAG_ONE_TIME — bir kez alınabilir; değer / indirim
## etiketi DEĞİL). Varsayılan (false) davranış aynen: eski sabit Türkçe metinler (starter_pack_test sözleşmesi).

signal buy_pressed
## Kalan süre OFFER kipinde 0'a indi (bir kez) — çağıran kartı kaldırır.
signal expired

enum Mode { OFFER, BUSY, PAYMENT_PENDING }

const TITLE: String = "BAŞLANGIÇ PAKETİ"  # i18n-ok eski Türkçe sabit (starter_pack_test); üretim set_localized(true)
const PENDING_TEXT: String = "BEKLEMEDE"  # i18n-ok eski Türkçe sabit (starter_pack_test); üretim set_localized(true)
const DOUGH_ART: Texture2D = preload("res://assets/visual/ui/icon_dough.png")
const CLOCK_BOX: float = 24.0
const TICK_SEC: float = 1.0

## Kalan süre kaynağı: () -> int saniye (BillingService.remaining_sec / SaveManager.starter_offer_remaining). Boşsa
## süre cipi gizli.
var remaining_provider: Callable = Callable()
## Owner kararı 2026-10-28: geri sayım METNİ yalnız ADULT bandında (`StarterPack.countdown_allowed`); false → süre cipi
## gizli (TEEN 13–17: aciliyet / FOMO baskısı yok), pencere ve `expired` aynen çalışır.
var show_countdown: bool = true

var _offer: OfferCard
var _chip: PanelContainer
var _chip_label: Label
var _clock: Control
var _tick: Timer
var _price_text: String = ""
var _mode: Mode = Mode.OFFER
var _expired_sent: bool = false
var _localized: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_offer = OfferCard.new(TITLE, "", true)
	_offer.name = "Offer"
	add_child(_offer)
	for type in PowerUp.all():
		var tile: Control = _offer.add_reward(PowerUp.icon(type), str(StarterPack.POWER_COUNT))
		tile.set_meta(&"power", PowerUp.save_key(type))
	var dough_tile: Control = _offer.add_reward(DOUGH_ART, str(StarterPack.DOUGH))
	dough_tile.set_meta(&"dough", true)
	_chip = PanelContainer.new()
	_chip.name = "TimerChip"
	_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.add_theme_stylebox_override("panel", UiKit.v3_chip(UiTokens.NAVY_PURPLE, 2))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	_chip.add_child(row)
	_clock = Control.new()
	_clock.name = "Clock"
	_clock.custom_minimum_size = Vector2(CLOCK_BOX, CLOCK_BOX)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.draw.connect(_draw_clock)
	row.add_child(_clock)
	_chip_label = UiType.v3_label("", UiType.V3_BADGE, true, HORIZONTAL_ALIGNMENT_CENTER)
	_chip_label.name = "Remaining"
	_chip_label.add_theme_color_override("font_color", UiTokens.TEXT_ON_DARK)
	row.add_child(_chip_label)
	_chip.visible = false
	add_child(_chip)
	_tick = Timer.new()
	_tick.name = "Tick"
	_tick.wait_time = TICK_SEC
	_tick.timeout.connect(refresh_timer)
	add_child(_tick)
	_chip.minimum_size_changed.connect(_place)
	_offer.minimum_size_changed.connect(_sync_min)
	resized.connect(_place)
	visibility_changed.connect(_sync_tick)
	GestureGuard.on_pressed(_offer.price_button(), _on_buy)
	_apply()
	_sync_min()


func _ready() -> void:
	# Ağaç dışında (kurulum) hesaplanan en küçük boy önbelleği bayattır (Control ağaç dışında geçersiz kılınmaz): ağaca
	# girince taze sütun ölçüsüyle HEMEN yeniden kurulur — Ana Sayfa yuvası en küçük boyu ertelenmiş yerleşimde okur.
	_sync_min()
	_sync_tick()
	refresh_timer()


# --- API -----------------------------------------------------------------------------------------------------------------

## Play'in biçimlendirilmiş fiyatı (AYNEN); boş = fiyat yok → CTA GİZLİ.
func set_price_text(value: String) -> void:
	_price_text = value.strip_edges()
	_apply()
	_sync_min()


func price_text() -> String:
	return _price_text


## Store V4: metinler translation anahtarlarından + TEK SEFERLİK etiketi (bkz. dosya başı).
func set_localized(value: bool) -> void:
	_localized = value
	_retranslate()


func is_localized() -> bool:
	return _localized


func set_mode(value: Mode) -> void:
	_mode = value
	_apply()
	_sync_min()
	refresh_timer()


## Kartın üst kenarından yukarı taşmayan süre cipi payı (px): OfferCard bu kadar aşağıdan başlar, cip bu payın ortasına
## oturur — kart kendi kutusunun DIŞINA taşmaz (Ana Sayfa yuvası üstteki karolara değmesin).
func top_overhang() -> float:
	return ceilf(_chip.get_combined_minimum_size().y * 0.5) if _chip != null else 0.0


func mode() -> Mode:
	return _mode


## Fiyat CTA'sı görünüyor VE basılabilir mi (yalnız OFFER + fiyat).
func can_buy() -> bool:
	return _offer.price_button().visible and _offer.price_button().is_enabled()


func offer_card() -> OfferCard:
	return _offer


func price_button() -> SquishyButton:
	return _offer.price_button()


func timer_text() -> String:
	return _chip_label.text if _chip.visible else ""


func reward_amounts() -> PackedStringArray:
	var out := PackedStringArray()
	for i in _offer.reward_count():
		var tile: Node = _offer.get_node("Column/Rewards").get_child(i)
		out.append(String(tile.get_meta(&"amount", "")))
	return out


## Kaydırılan içerikte (Mağaza): fiyat CTA'sı PASS (M8.6-06.3).
func set_scrollable(value: bool) -> void:
	_offer.set_scrollable(value)


## Süre cipini sağlayıcıdan tazeler (Tick her saniye — yalnız görünürken). OFFER'da 0'a inince `expired` bir kez.
func refresh_timer() -> void:
	if _mode == Mode.PAYMENT_PENDING or not remaining_provider.is_valid():
		_chip.visible = false
		return
	var left: int = int(remaining_provider.call())
	_chip_label.text = StoreText.remaining(left) if _localized else StarterPack.format_remaining(left)
	_chip.visible = show_countdown
	_place()
	if left <= 0 and _mode == Mode.OFFER and not _expired_sent:
		_expired_sent = true
		expired.emit()


# --- İç ------------------------------------------------------------------------------------------------------------------

func _apply() -> void:
	var cta: SquishyButton = _offer.price_button()
	cta.set_title(_price_text)
	match _mode:
		Mode.OFFER:
			cta.visible = not _price_text.is_empty()
			cta.set_state(SquishyButton.State.NORMAL)
		Mode.BUSY:
			cta.visible = not _price_text.is_empty()
			cta.set_state(SquishyButton.State.DISABLED)
		Mode.PAYMENT_PENDING:
			cta.visible = true
			cta.set_state(SquishyButton.State.DISABLED,
				StoreText.t("IAP_STATE_PENDING") if _localized else PENDING_TEXT)


func _retranslate() -> void:
	_offer.set_title(StoreText.t("IAP_STARTER_PACK_NAME") if _localized else TITLE)
	_offer.set_value_tag(StoreText.t("IAP_TAG_ONE_TIME") if _localized else "")
	_apply()
	_sync_min()
	refresh_timer()


func _on_buy() -> void:
	if _mode == Mode.OFFER and not _price_text.is_empty():
		buy_pressed.emit()


func _sync_tick() -> void:
	if _tick == null or not _tick.is_inside_tree():
		return
	if is_visible_in_tree():
		if _tick.is_stopped():
			_tick.start()
		refresh_timer()
	else:
		_tick.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_sync_tick.call_deferred()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and _localized and _offer != null:
		_retranslate()


## En küçük boy OfferCard'ın kendi formülüyle (sütun + iç pay + dudak), sütunun TAZE ölçüsünden — OfferCard'ın
## `custom_minimum_size`'ı ağaç dışı kurulumdan bayat kalabilir — + süre cipi payı.
func _sync_min() -> void:
	var column: Control = _offer.get_node_or_null("Column") as Control
	var inner: Vector2 = column.get_combined_minimum_size() if column != null else Vector2.ZERO
	var offer_min := Vector2(maxf(OfferCard.WIDTH_MIN, inner.x + OfferCard.PAD * 2.0),
		inner.y + OfferCard.PAD * 2.0 + UiTokens.LIP_CARD)
	custom_minimum_size = offer_min.max(_offer.get_combined_minimum_size()) + Vector2(0.0, top_overhang())
	_place()


func _place() -> void:
	var lift: float = top_overhang()
	_offer.position = Vector2(0.0, lift)
	_offer.size = Vector2(size.x, maxf(size.y - lift, 0.0))
	if _chip != null:
		_chip.size = _chip.get_combined_minimum_size()
		_chip.position = Vector2(18.0, lift - _chip.size.y * 0.5)


## Basit candy saat ikonu (krem kadran + koyu halka + iki akrep) — yazı tipinde saat glifi yok.
func _draw_clock() -> void:
	var c: Vector2 = Vector2(CLOCK_BOX, CLOCK_BOX) * 0.5
	var r: float = CLOCK_BOX * 0.5 - 1.0
	_clock.draw_circle(c, r, UiTokens.GOLD_DEEP)
	_clock.draw_circle(c, r - 2.5, UiTokens.CREAM)
	_clock.draw_line(c, c + Vector2(0.0, -(r - 6.0)), UiTokens.NAVY_PURPLE, 2.5, true)
	_clock.draw_line(c, c + Vector2(r - 7.0, 0.0), UiTokens.NAVY_PURPLE, 2.5, true)
	_clock.draw_circle(c, 2.2, UiTokens.NAVY_PURPLE)
