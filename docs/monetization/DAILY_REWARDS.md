# DAILY_REWARDS.md — Günlük ödüller, geçiş reklamı ve onboarding dikişi (M8.9-02 / 02.1 / 02.2)

> Kanonik doküman (owner kararı, 2026-09-22). Reklam mimarisi
> [ADS_SYSTEM.md](ADS_SYSTEM.md), rıza [PRIVACY_CONSENT.md](PRIVACY_CONSENT.md).
> Kilitli sayılar GAME_DESIGN §5.4.1 / §5.7.3 / §11'de; burada uygulanma biçimi.
>
> **M8.10 GÜNCELLEMESİ (2026-09-22):** §9'daki ilk gün kuralı artık
> **UYGULANDI ve A36'da DOĞRULANDI**; **main'e alındı `3fb2945`** (ff-only,
> 2026-09-22). Cihazda: tamamlanma gününde +15/seri/
> pencere/üç kota/Mağaza bölümü/Ana Sayfa madalyonu kapalı ve kayıtta tek
> alan değişmiyor; ertesi gün +15 tam bir kez, seri 1, tek pencere, tam
> kotalar; saat geri alınınca ikinci ödül yok.
> Kanonik anlatım [../TUTORIAL_SYSTEM.md](../TUTORIAL_SYSTEM.md); bu dosyadaki
> kotalar, loot reçetesi, pencere UX'i ve geçiş reklamı politikası DEĞİŞMEDİ.
>
> **Durum (2026-09-22): KAPANDI.** `M8.9-02` uygulaması + `M8.9-02.1` birleşik
> günlük UX'i tamam; **`M8.9-02.2` Samsung A36 TEST-reklam cihaz kapısı GEÇTİ**
> (ADS_SYSTEM §14), **owner görsel kontrolü PASS** (5/5), main entegrasyonu
> **`9561a4c`** (ff-only, push edildi). TEST-reklam monetizasyon deneyimi
> **DONDURULDU**. **Üretime hazır DEĞİL:** UMP sarmalayıcı boşluğu +
> `debug_geography` #120, COPPA/TFCD/TFUA kitle kararı ve gerçek AdMob
> kimlikleri (App ID + banner + ödüllü + geçiş) hâlâ AÇIK — ADS_SYSTEM §11.
> ~~M8.10 ilk gün kuralı (§9) yalnız dokümante~~ → **M8.10'da UYGULANDI**
> (yukarıdaki nota bakın).

## 1. Dört bağımsız kota ailesi

| aile | kota | tüketen | nerede |
|---|---|---|---|
| **Ücretsiz günlük sandık** | günde **1** | `DailyRewards.claim_free_chest()` (tek transaction) | `SaveManager.daily_rewards.free_chest_claimed` |
| **Reklamlı günlük sandık** | günde **2 BAŞARILI** ödül | `DailyRewards.grant_ad_chest(day_key)` — yalnız "ödül kazanıldı" | `daily_rewards.ad_chests_claimed` (0..2) |
| **Reklamlı +150 Hamur** | günde **3 BAŞARILI** ödül (**owner kararı 2026-10-28**; önce 1) | `DailyRewards.grant_ad_dough(day_key)` — yalnız "ödül kazanıldı" | `daily_rewards.dough_ads_claimed` (0..3); eski bool `dough_ad_claimed` = tavan (eski kayıtta true → o gün 3/3, ek hak açılmaz) |
| **Günlük giriş ödülü** (M5 / GAME_DESIGN §5.4, ekonomi değişmedi) | günde **1** (+15, seri) | `DailyReward.claim_if_new_day` — Main, pencereden ÖNCE; onboarding false iken no-op | `last_login_date` / `daily_streak` |
| Ödüllü güç refill'i (TASK/060: güç başına) | ~~günde 1, DÖRT gücün toplamı~~ → **güç başına günde 2** (dört bağımsız sayaç) | `RewardedPolicy.grant(type)` | `rewarded_power_quota` (eski `rewarded_power_date/grants` yüklemede göç eder) |
| Devam hakkı (M8.5-04, değişmedi) | round başına 2 | `GameBoard.grant_revive` | board sayacı |

Hiçbiri diğerinin kotasını tüketmez (`daily_rewards_test` "bağımsızlık"). 2026-10-28: +150 Hamur kartı aynı pencerede
kalan hakkı sandık kartı gibi "n / 3" rozetiyle gösterir; alt yazı "Reklam izle · Günde 3". Sonuç ekranının "x2"
Hamur'u (GAME_DESIGN §5.1, ADS_SYSTEM §21) bu ailelerden de BAĞIMSIZDIR.
Talep, reklamın açılması, yüklenememesi, ödülsüz kapanması, iptal ve gösterim
hatası hiçbir kotayı tüketmez ve hiçbir ödül vermez.

## 2. Gün anahtarı ve sıfırlama semantiği

- **Gün = cihazın yerel takvim tarihi**, `YYYY-MM-DD` (`Time.get_date_string_from_system`).
  Kayıt `daily_rewards.day_key` + o günün sayaçlarını tutar; başka bir gün
  okunduğunda sayaçlar **yazmadan** sıfır görünür, ilk işlem yeni günü yazar.
- **Geri alma koruması:** `daily_rewards.last_seen_day_key` görülen en yeni
  gün (yalnız ileri gider; `DailyRewards.observe_day()` açılışta ve öne
  dönüşte). Saat geriye alınırsa efektif gün = en yeni görülen gün → yeni
  ödül üretilmez, tarih yetişince normale döner; pencere bunu söyler
  ("Cihaz saati geri alınmış görünüyor…"). Saat dilimi yolculuğu aynı
  yoldan geçer: çökme/sürekli sıfırlama yok.
- **Saati ileri almak engellenemez.** Çevrimdışı yerel kayıt, sunucu yok;
  günlük giriş ödülü ve refill kotasıyla aynı bilinçli kabul. Sunucu
  doğrulaması olmadan yapılacak her "önlem" güvenlik tiyatrosu olurdu.
- Popup işareti `daily_rewards.popup_seen_day` ayrı alandır; ödül tüketmez.

## 3. Reklamlı akış (ödül yalnız callback'le)

```
pencere REKLAM İZLE → Main._request_daily_rewarded(kind)   (token++, gün anahtarı saklanır)
  → MonetizationManager.show_rewarded_daily_chest / _dough(main, day_key, token)
  → SDK rewarded_earned (aynı ad_id, açık talep)
  → Main.grant_daily_chest / grant_daily_dough(day_key, token)   (token + tür + gün eşleşmeli; token ÖNCE tüketilir)
  → DailyRewards.grant_ad_chest / grant_ad_dough(day_key)        (gün hâlâ aynı mı, kota var mı → TEK yazma)
  → pencere reveal / "+150 Hamur eklendi!"
```
Ödül türü **talep bağlamından** gelir (`RewardedKind.DAILY_CHEST` /
`DAILY_DOUGH` + `day_key` + `token`); görünen pencereden ASLA çıkarılmaz.
Çift callback (token sıfır), KAPAT/iptal (talep `cancelled`), gün değişimi
(A talebi, B ödülü → `grant_*` null), kota yarışı → ödül yok.

## 4. Günlük sandık loot reçetesi (DAILY profili — `DailyChestLoot`)

*(vc12, owner 2026-12-24: tutorial gününden sonraki ilk ücretsiz sandıkta yeni parça kesin çıkar, bir kez —
`DailyRewards.gift_*`, `DailyChestLoot.roll(…, true)`. GAME_DESIGN §5.4.1.)*

| adım | değer |
|---|---|
| garanti Hamur | **+15** (`GUARANTEED_DOUGH`) |
| bağımsız skin kurası | **%30** (`SKIN_CHANCE_PERCENT`) |
| kura tuttuysa rarity | Common %60 / Rare %25 / Epic %12 / Legendary %3 (`ChestSystem.RARITY_THRESHOLDS` — aynı kilitli eşikler) |
| skin seçimi | o rarity'de **sahip olunmayan** koleksiyon skinlerinden rastgele biri |
| rarity tükenmişse | skin yok; **+15 BONUS** Hamur (`EXHAUSTED_BONUS_DOUGH`) |

Sonuçlar: skin yok **+15** · yeni skin **+15 + skin** · kura tuttu/tükendi
**+30**. "Varsayılan" görünüm koleksiyon skini değildir ve havuza hiç girmez
(`SkinLibrary` yalnız 20 `.tres`). Level sonu / bonus sandık reçetesi
(`ChestSystem`: ya skin YA Hamur, 10/25/60/150, teselli 5) **DEĞİŞMEDİ**;
kod paylaşılmadı (`chest_system.gd` günlük reçeteyi bilmez — testle).

Kura verilen `RandomNumberGenerator` ile çekilir (`DailyRewards.set_rng`, testler
seed verir; production randomize). Global RNG'ye (drop bag) dokunulmaz.

## 5. Transaction / RNG kuralları

- Sonuç **claim transaction'ında** belirlenir: kura → `SaveManager.claim_daily_free_chest`
  / `grant_daily_ad_chest` / `grant_daily_ad_dough` (kota kontrolü BURADA da;
  kota + Hamur + skin tek `save_game()`); `DailyChestReward` değişmez nesne.
- Pencere yalnız gösterir: animasyon tekrarı, yeniden açılış, ikinci sinyal
  yeniden kura çekmez; ödül reveal'den ÖNCE diskte. Uygulama animasyon
  bitmeden kapansa da ödül tam bir kez verilmiş olur.
- Çift dokunuş: ücretsiz AÇ tek sinyal (pencere kilidi) + model ikinci
  çağrıya null; reklamlı butonlar talep açıkken kilitli.

## 6. GÜNLÜK ÖDÜLLER penceresi, Ana Sayfa ve Mağaza girişi

- **Tek pencere (M8.9-02.1, owner kararı).** Oyuncunun günlük ödüllerle
  ilgili gördüğü tek yüzey `DailyRewardsPopup`; eski `DailyRewardPopup`
  (M8.6-08 giriş ödülü penceresi) üründen ve repodan kaldırıldı (ilgili
  testler/çekimler bu pencereye taşındı; `StreakStrip` yeniden kullanılıyor).
- **Üst bölge (hero, sabit):** "N. GÜN" altın rozet · Hamur ikonu "+15 HAMUR"
  · **ALINDI** çipi · 7 düğümlü seri şeridi. Giriş ödülü pencereden ÖNCE
  `DailyReward.claim_if_new_day` ile (açılış / Günlük madalyonu / Mağaza
  kartı yolunda, `Main._resolve_daily_login`) tek işlemle yazılır; sonuç
  değişmez görünüm (`DailyReward.view()` + `just_claimed` / `streak_broken`)
  olarak pencereye verilir. "Az önce alındı" ilk açılışta bir kez kutlanır
  (`daily_reward` cue'su, bugünkü düğüm yıldız + pop); yeniden açılışta
  yalnız ALINDI. Seri kırıldıysa "Serin kırılmıştı, sayaç sıfırlandı." notu
  (tek sefer). Pencere kayda yazmaz, ödül vermez; kapatıp açmak ikinci +15
  vermez (`claim_if_new_day` aynı gün no-op).
- `scenes/ui/daily_rewards_popup.tscn` (`DailyRewardsPopup`): `UiKit.modal_shell`
  pembe kurdele "GÜNLÜK ÖDÜLLER" + oturmuş X; üç seçenek kartı (Refill kartı
  reçetesi): **ÜCRETSİZ SANDIK** (pembe kuyu, "Günde 1 · reklam yok", nane
  AÇ) · **+150 HAMUR** (altın kuyu, "Reklam izle · Günde 1", cyan REKLAM
  İZLE) · **REKLAMLI SANDIK** (lavanta film kuyusu, "Reklam izle · Günde 2",
  cyan REKLAM İZLE). Durum rozetleri: **HAZIR** (altın) / **ALINDI** /
  **REKLAM HAZIRLANIYOR** / **2 / 2 · 1 / 2** / **BUGÜNLÜK BİTTİ**. Sağlayıcı
  hazır değilken buton PASİF + kartta gerçek sebep ("Reklam hazırlanıyor…" /
  "Reklam şu anda kullanılamıyor." / "henüz bağlı değil"); pencere açıkken
  reklam yüklenince buton kendiliğinden açılır. Altlıkta not + **KAPAT**
  (her zaman; X / karartma / Android geri aynı).
- **Reveal:** kartlar yerine owner sandığı (`RewardGem`, skin rarity'sine
  göre efekt) açılır (0,32 s) → "+15 HAMUR" (0,58 s) → skin varsa
  `ResultRewardCard` (YENİ SQUISHY rozeti — TASK/044, eskiden YENİ SKİN; gerçek
  final sanat, 0,92 s; kart hale/gölge payıyla — 30/26/30/34 px — sarılır, kart
  içi not gizlenip kartın altında tam genişlik yazılır: Legendary altın halesi
  artık kırpılmıyor, M8.9-02.1; not = "keşfedildi!", rozetle birlikte "Yeni
  Squishy keşfedildi!" — TASK/044 A36 kapısı: başlık rozeti tekrarlamaz) →
  **DEVAM** 1,2 s'de açılır;
  X her an kapatır. Ses/titreşim round sonuyla aynı eşleme (`chest_open` →
  `play_reward(rarity)`, Legendary SPECIAL). Üst bölge reveal sırasında
  yerinde kalır.
- **Ana Sayfa Günlük madalyonu:** aynı pencereyi açar (bildirim noktası
  yalnız giriş ödülü alınabilirken; onboarding bitmeden dokunuş hiçbir şey
  yapmaz). **Mağaza:** kaydırılan içeriğin EN ÜSTÜNDE "GÜNLÜK ÖDÜLLER" bölüm
  plakası + tek geniş kart (owner sandığı, başlık, alt satır, durum rozeti
  **HAZIR** / **N ödül kaldı** / **BUGÜNLÜK TAMAMLANDI**, cyan AÇ → aynı
  pencere/durum; Ana Sayfa ile ayrı UI mantığı yok). Kart ScrollContainer
  içinde `MOUSE_FILTER_PASS` (06.3 kuralı). Kaydırma dip payı
  `UiKit.bottom_inset` → banner ile örtüşmez.
- Banner yuvası varken bütün `modal_shell` pencereleri banner'ın **üstündeki**
  alanda ortalanır ve gövde tavanı `bottom_inset` ile hesaplanır (pencere
  altlığı hiçbir zaman AdView'un altına girmez) — `UiKit._seat_modal_above_banner`.

## 7. Otomatik günlük pencere

Günde **en fazla bir kez**: `Main._maybe_auto_open_daily_rewards()` —
`_ready` sonunda (giriş ödülü BİR KEZ çözüldükten sonra), her `_show_tab`'da
ve öne dönüşte (`NOTIFICATION_APPLICATION_RESUMED` → `DailyRewards.observe_day`).
Koşullar: onboarding tamam, `popup_seen_day != day_key`, kabuk ekranında
(oyun / sonuç yok), başka pencere açık değil — Profil'in Başarımlar / Unvanlar
penceresi (TASK/045) ve **Koleksiyon parça detayı (TASK/045.1)** dahil —, tam
ekran reklam yok. Pencere yüzünden atlanan açılış pencereyi TÜKETMEZ (görüldü
işaretlenmez, "due" kalır): pencere kapandıktan sonraki ilk `_show_tab` / öne
dönüşte açılır (kapanışın kendisi tetik değil). Profil vitrini → parça detayı
geçişinde otomatik açılış detay açıldıktan SONRA denenir (eskiden pencere önce
açılıp detay altında kalıyordu); detaydaki MAĞAZAYA GİT (hedef karta kaydıran
Mağaza geçişi) otomatik açılışı hiç denemez — pencerenin kapanış tazelemesi hedef
kartı kaybettirirdi. **Bilinen bağ (TASK/045.1 öncesinden):** öne dönüşte günlük GİRİŞ
ödülü (+15 / seri) pencere açılırken çözülür; pencere herhangi bir kapı (oyun, Ayarlar,
Profil penceresi, Koleksiyon detayı) yüzünden ertelenip oyuncu kabuğa hiç dönmeden
uygulamayı ertesi güne kadar arka planda bırakırsa o günün girişi sayılmaz — çözüm
zamanlaması owner kararı, bu görevde değiştirilmedi. Gösterim
anında `popup_seen_day` yazılır; **kapatmak hiçbir ödül tüketmez**;
Ana Sayfa madalyonu / Mağaza'dan gün boyu yeniden açılır. Oyun içinde gün
değişirse pencere kabuğa dönünce açılır (oyun ortasında asla).

`popup_seen_day` YALNIZ otomatik gösterimi kontrol eder; giriş +15 işlemini,
ücretsiz sandık / reklamlı sandık / +150 kotalarını etkilemez.

**Art arda iki pencere YOK (M8.9-02.1):** günün ilk uygun açılışında giriş
ödülü çözülür → tek pencere (üstte "N. GÜN · +15 HAMUR · ALINDI") açılır.

## 8. Geçiş (interstitial) reklamı

- **Aktif süre saati** (`MonetizationManager._tick_active`, `PROCESS_MODE_ALWAYS`):
  yalnız uygulama ön planda ve kullanılabilirken sayar. SAYILMAZ: arka plan /
  ekran kapalı (`APPLICATION_PAUSED`), UMP/gizlilik formu kaplarken, ödüllü
  reklam ekranda (ödül alındı ama etkinlik hâlâ üstte dahil), geçiş reklamı
  ekranda, onboarding tamamlanmamış. Mola, Ayarlar, Devam, Refill gibi
  oyun içi pencereler SAYILIR. **TASK/052 (owner brifi; önce
  `INTERSTITIAL_INTERVAL_SEC = 900`, round şartı yoktu):** önceki gerçek
  gösterimden bu yana ≥ 300 aktif sn **VE** ≥ 2 kesinleşen NORMAL round
  (`AdPolicy`; Main her normal round'u kesinleşmede bir kez bildirir —
  meydan okuma / tutorial / tutorial'dan doğan round sayılmaz) → `eligible`
  (olay `interstitial_eligible`, `rounds` alanıyla); **hemen gösterilmez**.
- **Doğal mola — tek gösterim noktası:** `Main._on_round_finished` → round
  KESİN bitti, devam kararları tamamlandı, `RESULT_DELAY` (0,8 s) sonra,
  sonuç ekranından ÖNCE `_ads.try_show_interstitial("round_finish", present)`.
  Uygun + READY + bekleme yok + başka tam ekran reklam yok → gösterilir;
  sonuç reklam kapanınca `present` ile **tam bir kez** açılır (`_result_seq`
  sırası: geç/çift callback ikinci sonuç üretemez, sonuç kaybolmaz). Aksi
  hâlde (hazır değil / hata / rıza yok / bekleme) **sonuç HEMEN** açılır ve
  uygunluk korunur; sonuç asla reklam yüklemesi ya da bekleme için bekletilmez.
  Asla: aktif drop/merge, devam teklifi, ödüllü reklam, sandık reveal'i
  (sonuç ekranı), UMP formu, tutorial (onboarding false).
- **Saat sıfırlama:** SDK `interstitial_showed` (gerçek tam ekran gösterim;
  TASK/052: mola kurtarmasından sonra geç gelen dahil, bir kez; gösterim sayılır)
  ve "gösterildi"si gelmemiş reklamın kapanışı (TASK/052: SDK kapanışı ya da
  örtülme kanıtlı kurtarma; gösterim SAYILMAZ) → `active_elapsed = 0`, round
  sayacı 0, `eligible = false`. Yükleme hatası, gösterim hatası, "gösterilmedi"
  kurtarması, hazır olmayan mola sıfırlamaz.
- **Mola kurtarma (TASK/052):** kapanış / hata geri çağrısı gelmezse tam
  ekran kirası molayı yalnız örtülmeme kanıtıyla bitirir (gerçek öne dönüş —
  Android'de onResume'un odağı — + 3 sn, hiç örtülmeden 5 sn, kayıp öne dönüşte
  yeni dokunuş + 5 sn; ödüllüde "gösterildi" sonrası süreye bağlı bırakma yok);
  sonuç tam bir kez, ödül asla bu yolla. Hazır ödüllü reklam da 3300 sn'de
  tazelenir. Ayrıntı ADS_SYSTEM §18.
- **Bekleme:** herhangi bir tam ekran reklam (ödüllü ya da geçiş)
  kapanışından sonra `FULLSCREEN_AD_COOLDOWN_SEC = 60` aktif saniye boyunca
  geçiş reklamı bastırılır (art arda iki tam ekran reklam yok; Google
  "başka bir interstitial'dan hemen sonra" yasağı). Bekleme sırasında biten
  round: mola atlanır (`interstitial_skipped_not_ready` reason=cooldown),
  uygunluk kalır, sonuç hemen.
- **Dışlama:** ödüllü talep/gösterim varken geçiş gösterilmez; geçiş
  gösterilirken `is_rewarded_ready()` false, ödüllü talep "Reklam
  gösteriliyor…" ile reddedilir.
- **Yükleme:** SDK hazır + rıza + onboarding sonrası tek reklam önyüklenir;
  kapanış/hata sonrası sıradaki; no-fill → 15/60/180/600 sn, en çok 6 deneme;
  uygun olunca ve hazırsız molada talep üzerine bir deneme daha (≥ 3 s);
  60 s yükleme zaman aşımı; Google'ın 1 saatlik süresi için yüklü reklam
  55 dk'yı geçince atılıp tazelenir. Eklenti `show` sonrası "gösterildi"
  demezse (yüklenmemiş reklamda sinyalsiz uyarı) 5 s onay zaman aşımı →
  mola sürer, saat sıfırlanmaz; geç gelen gösterim yalnız beklemeyi başlatır.
  Öne dönüşte kapanış gelmezse 3 s pay.
- **Test birimi:** `ca-app-pub-3940256099942544/1033173712` (Google'ın resmi
  Android interstitial test birimi; `android_export.cfg [Debug]`), `[Release]
  interstitial_id=""` — gerçek modda boş/örnek kimlik `AdConfig`'i geçersiz
  kılar (reklam hiç başlamaz).

## 9. Onboarding dikişi (tutorial M8.10)

- Kayıt alanı `onboarding_completed` (`SaveManager`): **yeni kayıt false**;
  **eski kayıt (anahtar yok)** `load_game` migration'ı: `highest_level_unlocked
  > 1` VEYA en az bir level yıldızı VEYA `total_merges > 0` VEYA sonsuz
  rekoru VEYA açılmış skin → **true** (oynanmışlık kanıtı); yalnız Hamur /
  giriş tarihi kanıt DEĞİL (günlük giriş ödülü tek açılışta 15 Hamur verir).
  Karar bellekte, diske sonraki doğal kayıtla iner (okumada yazma yok).
  Anahtar açıkça false ise migration dokunmaz.
- **Sözleşme (M8.10):** tutorial bitince `SaveManager.complete_onboarding()`
  (tek yazma, geri alınmaz) + `MonetizationManager.set_onboarding_completed(true)`
  → yuva hesaplanır, banner/ödüllü/geçiş yüklemeleri başlar, günlük pencere
  ve Mağaza kartı görünür. Tutorial UX'i bu milestone'da YOK.
- **M8.10 ilk gün kuralı — UYGULANDI (owner kararı, KİLİTLİ):** tutorial'ın
  bitirildiği takvim gününde günlük ödül sisteminin TAMAMI kapalıdır: giriş
  +15 yok, seri ilerlemez, otomatik pencere açılmaz, ücretsiz/reklamlı
  sandık ve reklamlı +150 yok, Mağaza bölümü gizli, Ana Sayfa madalyonu
  nokta göstermez ve açmaz. Kaçırılan ödül SONRADAN telafi edilmez. Ertesi
  yerel günde sistem sıfırdan başlar (seri 1. gün, +15, tek otomatik
  pencere, tam kotalar). Kayıt alanı `onboarding_completed_day`;
  `complete_onboarding(day_key)` iki alanı + `last_seen_day_key`'i TEK
  transaction'da yazar. Tek yetkili kapı **`Onboarding.daily_rewards_unlocked()`**
  ve kontrol modeldedir (üç transaction + `popup_due` içinde), UI'da değil.
  Eski kayıtta `onboarding_completed_day` BOŞ kalır = yerleşik oyuncu,
  bastırma YOK. Ayrıntı: [../TUTORIAL_SYSTEM.md](../TUTORIAL_SYSTEM.md).
- **false iken bastırılanlar:** banner (yuva 0 — tam eski düzen, Harita ve
  oyun dahil), geçiş reklamı (yükleme yok, saat durur), **UMP/rıza akışı
  (M8.10: hiç başlamaz — tutorial'ın üstüne form gelmez; rıza şartı
  KALDIRILMADI, ilk reklam talebinden önce mutlaka çalışır)**, otomatik günlük
  pencere, Mağaza GÜNLÜK ÖDÜLLER bölümü (gizli; pencere de açılmaz), Ana
  Sayfa Günlük madalyonu (nokta yok, açmaz), **günlük giriş ödülü işlemi**
  (`DailyReward.claim_if_new_day` / `is_claimable` no-op: Hamur, seri, tarih
  değişmez — gizli/geriye dönük ödül yok; ilk işlem `complete_onboarding`
  sonrası sistemin ilk çalışmasında), ödüllü devam/refill sunumu (CTA pasif
  + "Reklam şu anda kullanılamıyor.", reklam yüklenmez).

## 10. Açık noktalar / owner kararları

1. ~~**İki günlük pencere**~~ → **M8.9-02.1'de birleştirildi** (owner kararı):
   tek pencere, eski giriş ödülü penceresi kaldırıldı (§6-§7).
2. **Ödül callback'i reklam kapanmadan geliyor** (A36 gözlemi, ADS_SYSTEM §12):
   günlük reveal de reklam hâlâ üstteyken başlayabilir; veri doğru.
3. ~~A36 cihaz kapısı~~ → **GEÇTİ (M8.9-02.2, 2026-09-22; ADS_SYSTEM §14):**
   otomatik pencere tam bir kez + giriş +15 tam bir kez, madalyon/Mağaza aynı
   pencere, ücretsiz sandık çift dokunuş tek transaction, gerçek test ödüllü
   reklamla 2 sandık (biri gerçek skin kurası) + +150, kotalar bağımsız, gün
   değişimi ve geri saat, onboarding false bastırması, gerçek test
   interstitial'ı doğal molada. Owner görsel kontrolü PASS. Kanıt
   `build/qa_m8.9-02.2/device/` (yerel).
4. Üretim engelleri: ~~UMP sarmalayıcı boşluğu + #120~~ (M9-01'de kodda
   kapandı; A36 cihaz kapısı M9-01.1'de GEÇTİ), COPPA/TFCD/TFUA (AUDIENCE_DECISION.md),
   gerçek AdMob kimlikleri (interstitial birimi dahil: 3 birim) — tam liste
   ../ANDROID_RELEASE_CHECKLIST.md. Kotalar / loot / pencere / geçiş politikası
   M9-01'de DEĞİŞMEDİ.
5. ~~**M8.10 ilk gün kuralı**~~ → **UYGULANDI + A36 kapısı GEÇTİ**
   (M8.10.1, 2026-09-22; §9, [../TUTORIAL_SYSTEM.md](../TUTORIAL_SYSTEM.md)
   §12.1). Main'e birleştirme kararı owner'da.

## 11. Testler

- `tools/daily_rewards_test.tscn` — **179 kontrol** (M8.10: + ilk gün kuralı
  bölümü — A günü tam bastırma, B günü sıfırdan döngü, saat geri/ileri,
  C günü seri 2, migration'da bastırma yok; M8.9-02.1: + birleşik
  giriş ödülü: yeni gün +15/seri tam bir kez + tek pencere, Ana Sayfa / Mağaza
  yeniden açılış +15 yok, aynı gün yeniden açılış, ertesi gün, kırık seri,
  geri saat, bağımsızlık (giriş ↔ üç kota / refill / devam), onboarding false
  → giriş işlemi no-op + madalyon açmaz, `complete_onboarding` sonrası ilk
  işlem): migration (dosyasız /
  kanıtlı / kanıtsız / açık false / complete tek yazma), gün anahtarı (ileri,
  geri, aynı gün yeniden açılış, observe), kotalar (ücretsiz 1 + ikinci bloke,
  reklamlı 2 + üçüncü bloke, +150 bir kez, eski gün callback'i, bağımsızlık
  refill/devam), loot (4000 kura: ≥ 15, ~%30, rarity dağılımı, yalnız sahip
  olunmayan, Varsayılan asla, tükenmiş +30, yalnız Legendary tükenmiş,
  determinizm, level sandığı değişmedi), Mağaza kartı + pencere (durumlar,
  çift dokunuş tek transaction, reveal öncesi disk, DEVAM ~1,2 s, kura
  tekrarı yok, Android geri, saat notu), Main + sahte SDK (talep bağlamı,
  çift ödül, iptal, gösterim hatası, ödülsüz kapanış, gün değişimi),
  otomatik pencere (giriş ödülünden sonra, günde bir, oyun içinde ertelenir),
  onboarding false (yuva 0, yükleme yok, pencere/kart yok, devam CTA pasif) →
  `complete_onboarding` ile açılış. Kayıt byte-identical.
- `tools/interstitial_test.tscn` — **60 kontrol** *(TASK/052 uyarlaması: 62 —
  2 round + 299/300 sn, kira kurtarması; yeni `fullscreen_break_recovery_test` +
  `ad_policy_test`, ADS_SYSTEM §18)*: önyükleme, 899/900, dışlanan
  anlar (arka plan, ödüllü, form, onboarding), doğal mola (uygun değil / oyun
  ortası / hazır / hazır değil / gösterildi → saat 0 / kapanış → callback bir
  kez / çift callback), bekleme 60 (ödüllü sonrası, 59/60), dışlama, yükleme
  hatası + sınır + talep, gösterim hatası, onay zaman aşımı + geç gösterim,
  süresi dolma, yükleme zaman aşımı, öne dönüş payı; Main: sonuç hemen /
  reklam → sonuç bir kez / geri yok sayılır / bekleme atlar / gösterim hatası.
- `tools/secondary_modal_ui_test.tscn` — **100 kontrol** (Günlük bölümü
  M8.9-02.1'de birleşik pencereye taşındı: claim pencereden önce tam bir kez,
  üst bölge, KAPAT/X/geri/karartma, 540×960, eski pencere yok).
- `tools/monetization_test.tscn` — **207 kontrol** (yeni yüzeyler, interstitial
  kimliği fail-closed, 28 olay, onboarding yuva; M8.10: rıza/SDK/reklam
  açılışının onboarding'e kadar ertelenmesi ve tamamlanınca reklamdan ÖNCE
  çalışması).
- `tools/tutorial_test.tscn` — **149 kontrol** (M8.10 ilk açılış tutorial'ı +
  ilk gün kuralı + monetizasyon ertelemesi; [../TUTORIAL_SYSTEM.md](../TUTORIAL_SYSTEM.md) §12).
- Görsel: `tools/daily_ads_shots.tscn` (§ ADS_SYSTEM §13).
- Cihaz: `tools/ads_device.tscn` (QA paketi) — M8.9-02.2 komutları: `onboarding
  0|1`, `login DAYS_AGO STREAK`, `dailyq FREE ADCHESTS DOUGH [SEEN]`, `dayclock
  YYYY-MM-DD|none`, `fresh`, `relaunch`, `daily_open/close`, `daily_reveal
  none|SKIN_ID` (yalnız sunum), `clock SEC`, `inter_block`, `fake_iload/ishowed/
  ishow_fail/idismiss`; durum satırları `interstitial:` `daily:` `dailypopup:`
  `shop:` `map:` `gameplay:`. Yalnız QA paketinde (üretim export'u `tools/*`
  hariç).
