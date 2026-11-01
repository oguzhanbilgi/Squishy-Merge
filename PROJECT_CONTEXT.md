# PROJECT_CONTEXT.md — Squishy Merge

> Bu dosya **kısa ve güncel durumu** tutar. Tarihçe, kararların gerekçeleri,
> asset envanteri ve ayrıntılı kalan iş listesi için:
> **[PROJECT_STATUS.md](PROJECT_STATUS.md)** — bu dosya oraya dönüşmesin.
>
> **Bugünün kanonik durumu yalnız şu üç bölümdedir:**
> [Current state](#current-state) · [Current release blockers](#current-release-blockers)
> · [Next action](#next-action). **Milestone tarihçesi**, **Blokaj notları
> (TARİHSEL)** ve **Eski Next action notları (TARİHSEL)** her maddeyi yazıldığı
> anın durumuyla korur — oradaki "pending / YOK / bekliyor" ifadeleri bugünün
> durumu değildir. Tarihçeden sonra gelen **Quality gates**, **Project-specific
> invariants** ve **Repo notes** güncel ve geçerlidir.

## Product
Fizik tabanlı (Suika Game / watermelon-game tarzı) squishy dumpling
birleştirme mobil oyunu. Üstten kaba düşen dumpling'ler aynı tier'da
çarpışınca birleşip bir üst tier'a evriliyor. 30 sabit level (harita sayfaları 1–10 / 11–20 / 21–30) + level 10
sonrası açılan sonsuz mod. Tema: sevimli/kawaii squishy dumpling
karakterleri, ASMR/rahatlatıcı his.

## User
Casual mobil oyun oynayan geniş kitle; özellikle merge/idle/ASMR-cozy oyun
sevenler. Kısa oturumlarla (30–90 sn round) oynamayı tercih eden kullanıcı.
**Hedef kitle (owner kararı, 2026-09-25 — FİNAL): 13+ genel kitle; 13 yaş altı
çocuklar için tasarlanmadı ve onlara pazarlanmaz** (Play hedef yaş grupları
13–15 / 16–17 / 18+ — [AUDIENCE_DECISION.md](docs/monetization/AUDIENCE_DECISION.md) §0).

## Business model
- **Soft-launch öncesi monetizasyon planı (owner kararı, M8.9):** ödüllü
  devam (revive) + ödüllü güç refill'i + banner (Ana Sayfa / Harita / Mağaza /
  Koleksiyon / oyun) + **geçiş reklamı** (TASK/052'den beri main'de, owner
  kabulüyle ilk üretim varsayılanı: önceki gerçek gösterimden bu yana 2
  kesinleşen normal round + 300 sn aktif süre — önce 15 dk; yalnız round bitişi
  molasında, 60 sn tam ekran beklemesi) + **günlük ödüller** (ücretsiz
  sandık 1/gün, reklamlı sandık 2/gün, reklamlı +150 Hamur ~~1/gün~~ → **3/gün** (owner kararı 2026-10-28; + sonuç ekranı
  "▶ x2" Hamur, sonuç başına 1 — GAME_DESIGN §5.1), otomatik
  GÜNLÜK ÖDÜLLER penceresi + Mağaza kartı) **v1'DE VAR** — Google AdMob,
  `M8.9-01` temeli A36'da doğrulanıp main'e alındı, `M8.9-02` genişletmesi test
  reklamıyla entegre edildi (docs/monetization/ADS_SYSTEM.md,
  DAILY_REWARDS.md). Üretim kimlikleri (3 birim) ve AdMob hesabı kurulumu ayrı
  adım. **App-open / rewarded interstitial / mediation YOK.**
- **OWNER KARARI (2026-10-20) — gerçek para mağazası + iki dil:** ilk Google Play sürümü 8 ücretli ürün sunar
  (Başlangıç Paketi, Mini / Süper / Mega Güç Paketi, Küçük / Büyük / Dev Hamur Paketi, Reklamları Kaldır — tek kaynak
  `scripts/game/billing/iap_catalog.gd`, sözleşme `docs/monetization/IAP_CONTRACT.md`); fiyat kodda YOK (Google Play'in
  yerelleştirilmiş fiyatı), Play Console'da ürün oluşturma / fiyat / canlı billing ayrı owner onayı + gerçek test satın alma
  kanıtı ister. Koleksiyon parçaları doğrudan ücretli SKU olarak satılmaz (satın alınan Hamur ile alınabilir). **Owner kararı
  2026-10-28:** +Reklamsız + Hamur paketi, Avantaj Paketi (Başlangıç teklifinin takibi), Hamur Kavanozu (§5.6.1); Başlangıç
  penceresi ilk kaybedilen round'da başlar; dürüst değer etiketleri; nazik Reklamları Kaldır önerisi (GAME_DESIGN §5.6,
  §12.4; ücretli mağaza bayrağı vc5'ten beri AÇIK — owner 2026-10-31, A36 lisans-test kanıtı). Oyun
  **7 dil** (en, tr, es, de, fr, it, id; owner 2026-10-28): ilk açılış telefonun dili, desteklenmiyorsa `en`; Ayarlar → Language / Dil
  (yeniden başlatmadan; tercih kalıcı). *(2026-10-20 kaydı: İngilizce varsayılan + Türkçe — tarihsel.)* Aşağıdaki "Güç Paketi HENÜZ KURULMADI" ve Türkçe-öncelikli varsayımlar bu kararla
  geçersiz; tarihsel olarak korunur.
- *(Tarihsel, 2026-10-20 öncesi:)* Gerçek para **Güç Paketi** planlanıyor ama **HENÜZ KURULMADI** — Play
  Billing yok, fiyat/product ID yok. Koleksiyon parçaları (eski "skin") hiçbir
  zaman gerçek parayla satılmayacak. Bkz. GAME_DESIGN §5.7.
- v1'de **oyun içi mağaza VAR**: Hamur ile koleksiyon parçası (Squishy) satın
  alınıyor — TASK/044'ten beri gameplay'i değiştirmez, Koleksiyon + Profil
  vitrini içindir. Gerçek para geçmiyor — soft-currency sink'i, IAP değil. Bkz.
  GAME_DESIGN §5.6.
- Ticari/growth kararları (interstitial dahil) gerçek veriyle alınacak.

## Success metric
v1 için "başarı" = Play Console kapalı test track'inde canlı, crash'siz, tam
oynanabilir bir build. Ticari/growth kararları v1.1'de gerçek veriyle
alınacak — şimdi tahmin/vaat yok.

## Non-goals (v1 — bilinçli olarak YAPILMIYOR)
- Çoklu kavanoz/tema seçeneği (tek sabit tema)
- ~~IAP / Play Billing **kurulumu** (tasarımı yapıldı, kod YOK — GAME_DESIGN
  §5.7.4).~~ → **owner kararıyla 2026-10-20'de v1'e alındı** (8 ürün; canlıya alma gerçek Play test satın alma
  kanıtına bağlı). ~~Reklam~~ → **M8.9'da v1'e alındı** (ödüllü devam + ödüllü
  refill + günlük ödüllü sandık/Hamur + banner + geçiş reklamı, AdMob);
  **rewarded interstitial / app-open / mediation non-goal**; ~~analitik SDK~~ → **owner kararıyla
  2026-10-28'de v1'e alındı** (Firebase Analytics, birinci taraf eklenti; GAME_DESIGN §5.12)
- ~~Haptic feedback (v1.1'e bırakıldı)~~ → **owner kararıyla M8.5-15'te
  v1'e alındı** (yerleşik `Input.vibrate_handheld`, Ayarlar'da anahtar;
  native haptik plugin hâlâ non-goal)
- Leaderboard, bulut kayıt, hesap sistemi, backend/sunucu
- Otomatik test framework'ü (GUT vb.) — bu ölçekte disproportionate
  overhead; manuel playtest checklist + headless bot kullanılıyor
- iOS build

## Stack
- Godot **4.6.3** (stable), GDScript — **başka sürümle açma**, bkz. CLAUDE.md
- Android export → Google Play (Play App Signing, AAB format)
- Yerel repo: makineye göre değişir (ev: `C:\dev\squishy-merge`, iş:
  `D:\dev\squishy-merge`) — sabit yol varsayma
- GitHub: https://github.com/oguzhanbilgi/Squishy-Merge

## Current state

**Kanonik durum — 2026-10-18.** Bugünün gerçeği bu bölüm +
[Current release blockers](#current-release-blockers) +
[Next action](#next-action); aşağıdaki "Milestone tarihçesi" değil.

- **2026-11-01 — vc5 kapalı testte + rakip / boşluk analizi düzeltmeleri (`sprint/integration-wave4`, yerel, main'de DEĞİL):**
  vc5 (10e94da, ücretli mağaza AÇIK, A36 lisans-test kanıtı) owner onayıyla Play API'den **alpha (kapalı test)**
  kanalına yüklendi, `completed`; production / açık test boş. Analiz sonrası: mağaza metni 7 dilde oyunla eşleşti
  (30 level, 11 ürün, tam ekran reklam tur ortasında yok), mağaza araçları 7 dil + 7 dilde 56 ekran görüntüsü
  (`build/factory/store/play`, Play'e henüz SENKRON EDİLMEDİ — owner onayı), 7 tekrar eden level farklılaştırıldı
  (GAME_DESIGN §3.1) + tekrar koruması, Ayarlar'a **Bize ulaşın** (mailto) + **Lisanslar** (Godot MIT, motor üçüncü
  taraf bildirimleri, font OFL, varlık kredileri), Endonezce `in_ID` → `id`. Skor hedefli 12 level'da yıldız kuralı
  owner kararıyla (2026-11-01, seçenek b) uygulandı: 3★ = devamsız kazanma, devamlı 2★ (GAME_DESIGN §5.1).
  **Owner kararı bekleyen:** Süper Güç Paketi değeri, uygulama içi değerlendirme istemi (eklenti), skor
  tablosu / bulut kayıt (non-goal), başlık ASO'su, Data safety (AdMob / Firebase), lisans-test listesi.

- **Analitik — owner kararı 2026-10-28 (non-goal kaldırıldı; `sprint/integration-wave4`):** Firebase Analytics,
  birinci taraf Godot Android eklentisi `addons/SquishyAnalytics` (Java kaynağı `android_plugins/squishy_analytics/`,
  firebase-analytics 24.0.0 = BoM 35.1.0) + `Analytics` (Main sahibi). Toplama yalnız 13+ bant + UMP izniyle; EEA'da
  `analytics_storage` UMP / TCF Purpose 1'e bağlı; reklam rıza türleri hep reddedilmiş, AAID / SSAID yok. Olaylar ve
  kural: GAME_DESIGN §5.12. `google-services.json` yalnız owner makinesinde (export'ta okunur). **OWNER:** Play Data
  safety formu + gizlilik politikası (docs/DATA_SAFETY_INVENTORY.md §3a); cihazda (DebugView) doğrulama yapılmadı.
- **RC1 release-doc eşitlemesi (2026-10-21; yalnız doküman, `task/rc-release-docs`, taban `0b4131e` =
  `sprint/integration-wave4`, main'de DEĞİL — main hâlâ `b48899b`):** owner kararı (2026-10-20) uygulandı ve
  entegrasyon dalında: **8 uygulama içi ürün** (`starter_pack_v1`, `power_mini_v1`, `power_super_v1`, `power_mega_v1`,
  `dough_small_v1`, `dough_large_v1`, `dough_giant_v1`, `remove_ads_lifetime_v1`; `IapCatalog`, sözleşme
  [IAP_CONTRACT.md](docs/monetization/IAP_CONTRACT.md)) + `BillingService` + Mağaza V4 + `no_ads`, **ücretli mağaza
  bayrağı KAPALI** (gerçek Play lisans-test kanıtına kadar); fiyatlar yalnız Google Play'den; Reklamları Kaldır = banner
  yok + otomatik geçiş yok, isteğe bağlı ödüllü reklamlar kalır; resmî Play Billing eklentisi 3.3.0 repoda ve kapıda
  SHA-sabitli ama `project.godot`'ta etkin değil (owner onayı). Oyun **İngilizce varsayılan + Türkçe**. GAME_DESIGN kilitli
  ekonomi sayıları DEĞİŞMEDİ (ALT-A / ALT-D / ALT-A+D onaylı DEĞİL). Bu bölümdeki daha eski "Phase 1B / Billing
  UYGULANMADI", "ürün dili Türkçe" ifadeleri yazıldıkları anın kaydıdır (tarihsel). Release denetimi: repo dışı
  `build/release_sprint/rcdoc/RELEASE_AUDIT.md`; IAP release maddeleri
  [ANDROID_RELEASE_CHECKLIST.md](docs/ANDROID_RELEASE_CHECKLIST.md) #30–#35.

- **Product Vision V3 — AKTİF** ([GitHub Issue #1](https://github.com/oguzhanbilgi/Squishy-Merge/issues/1) — UI/UX
  yenileme, ödüllü güçler, görevler, başlangıç paketi, harita ve meydan okuma yol haritası; ürün planının kalıcı
  kaydı). İlerleme: **TASK/057 TAMAM + MAIN** · **TASK/058 Ana Sayfa V3 TAMAM + MAIN** (owner görsel onayı APPROVED — yalnız Ana Sayfa V3) · **TASK/059 Harita V3 TAMAM + MAIN** (owner görsel onayı APPROVED — yalnız Harita V3) · **TASK/060 Gameplay HUD V3 + Ödüllü Güçler TAMAM + MAIN** (owner görsel + elle Samsung A36 onayı APPROVED — yalnız TASK/060) · **TASK/061 Günlük & Görevler V3 TAMAM + MAIN** (owner görsel onayı APPROVED + elle Samsung A36 testi PASS + kayıt güvenliği sertleştirmesi — yalnız TASK/061) · **TASK/062 Phase 1A Mağaza V3 + satın alma kayıt güvenliği APPROVED / COMPLETE** (owner görsel onayı + Samsung A36 elle 7 / 7 PASS; yerel dalda commit, push YOK, **main entegrasyonu PENDING**; Phase 1B Başlangıç Paketi / Billing UYGULANMADI) · sonraki
  Product Vision görevleri gelecek iş. **Release Readiness PAUSED / YELLOW** (Product Vision V3 turu bitmeden release'e
  dönülmez; release hazır DEĞİL). **Metin ilkesi (owner, 2026-10-07): TEXT-LIGHT / ICON-FIRST** — normal gezinme /
  özellik girişlerinde ikon + tek kelime + sayı / rozet / ilerleme, açıklayıcı alt yazı yok; güvenlik / yasal / satın alma /
  geri alınamaz eylem metni açık kalır; uygulandı ve owner onaylı: Ana Sayfa (TASK/058) + Harita (TASK/059) + oyun HUD'u ve
  refill penceresi (TASK/060) + GÖREVLER penceresi (TASK/061); TASK/062–064 yeniden tasarımlarının varsayılan YÖNÜ
  (UI_VISUAL_SYSTEM §29) — o ekranlar henüz bu ilkeyle uygulanmadı ve owner onaylı DEĞİL. Ürün geneli metin yeniden
  yazımı YAPILMADI (yalnız Ana Sayfa, TASK/058, Harita, TASK/059, oyun HUD'u / refill, TASK/060, ve GÖREVLER, TASK/061).
- **TASK/057 — Squishy UI System V3 + küresel gezinme kabuğu — TAMAM, main'de (COMPLETE + MAIN)** (owner / ChatGPT
  görsel onayı **APPROVED**, 2026-10-07; owner onayıyla ff-only `d5237bf → 84964af`; merge commit / rebase / squash /
  cherry-pick / force push yok; masaüstü kapılarından ve gerçek Samsung A36 görsel kapısından geçen son üretim / test
  adayı `a126ace`, entegre edilen tepe `84964af` bunun üstünde yalnız doküman; doğrulamanın ve cihaz kapılarının
  tamamı entegrasyondan ÖNCE tamamlandı; entegrasyon ve bu doküman eşitlemesi sırasında hiçbir odak test / tam
  masaüstü kapısı / A36 / Godot / derleme / mutasyon yeniden koşulmadı). **Mimari:** mevcut kanonik UI katmanı
  `UiTokens` / `UiType` / `UiKit` EVRİLDİ — paralel tema / tasarım sistemi YOK; merkezi tipografi hiyerarşisi, boşluk /
  yarıçap / derinlik / renk rolleri, casual-oyun basış durumları, ölçülmüş dokunma kuralı (ana hedef 84 px = A36'da 48
  dp, kart içi kompakt 64 px), daha az çerçeve-içinde-çerçeve. Yeniden kullanılabilir V3 aileleri: `SquishyButton`
  (CTA ailesi), `AttentionBadge`, `FeatureCard`, `OfferCard`, `PowerCard`, `GlobalNav`, `NavItem`, onay penceresi
  (`UiKit.confirm_shell`) — `FeatureCard` / `OfferCard` / `PowerCard` / `SquishyButton` bugün TEMEL / vitrin
  primitifleri (üretim içeriğine TASK/058–064'te bağlanacak; TASK/057 anında Ana Sayfa OYNA `UiKit.hero_cta` idi — TASK/058'den
  beri `SquishyButton` HERO, Ana Sayfa karoları yeni `FeatureTile`). **Küresel gezinme
  sözleşmesi:** sıra `ANA SAYFA / MAĞAZA / HARİTA / KOLEKSİYON / PROFİL`, vurgulu merkez HARİTA; yalnız uygun hub
  ekranlarında görünür, oyun / engelleyici / pencere / detay yüzeylerinde gizli; gezinme / rota sahibi Main; TASK/055
  `GestureGuard` koruması etkin; Harita / Mağaza / Koleksiyon / Profil sol üst Ana Sayfa'ya dönüş okları KALDIRILDI
  (Ana Sayfa'ya dönüş kabuk ANA SAYFA + Android sistem GERİ — değişmedi); pencere / detay / oyun kapatma ve geri
  davranışı aynen. **Son görsel dil:** tek candy-madalyon simge ailesi (Ana Sayfa pembe · Mağaza altın · Harita cyan ·
  Koleksiyon nane · Profil'de aynı aile içinde oyuncu avatarı); seçili hedef — madalyon büyür ve tepsiden yükselir +
  krem kaide + altın hale + krem etiket hapı; merkez Harita yalnız ek ince premium halka; tepsi tek nesne (kontrollü
  dış halka + ön derinlik dudağı); etiketler 19 px, Türkçe okunur. **Harita kısıtlı yerleşim geçmişi:** ilk adayın
  ~%18 dikey sıkıştırması REDDEDİLDİ; Tur 2 kısa ekran + simüle banner'da ~%7.4'e indirdi (geçici hafifletme — final
  Harita tasarımı DEĞİL); gerçek A36'da Harita `sy/sx = 1.000`. Kalıcı kaydırılabilir yolculuk + Meydan Okuma rotası
  **TASK/059** (KAPANDI — TASK/059 main'de; sıkıştırma kalktı, tek tip ölçek + kaydırma). **Son kanıt (aday `a126ace`):** `ui_system_v3_test` 100 / 100 · `global_nav_shell_test` 211 / 211;
  kontrollü tam masaüstü 55 / 55 temiz, 7122 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı bayt-aynı; son
  görsel durum için 2 hafif negatif kontrol açık FAIL ile öldü, bayt-aynı geri kondu (Tur 2'nin 20 koşulan varyantı
  tarihsel; M20–M24 owner kapsam kararıyla bilerek koşulmadı). **Gerçek Samsung A36: GEÇTİ** (QA paketi
  `com.obappstudio.squishymerge.qa`, QA APK `a126ace`'den): Ana Sayfa / Harita / Mağaza / Koleksiyon / Profil, seçili yan
  hedef, seçili merkez Harita, basılı gezinme durumu, oyunda ve pencerede kabuk yok; gezinme duman testi — her taze hub
  dokunuşu tam bir kez, aynı sekme 0 yinelenen gezinme, ACTION_CANCEL 0, basılı tut / sürükle / bırak iptali 0, Android
  GERİ Mağaza → Ana Sayfa, pencere ve oyun kabuğu gizler, Mağaza alt içeriği kabuğun üstünde erişilebilir; 0 SCRIPT
  ERROR / 0 çökme / 0 ANR; üretim paketi hiç kurulmadı, owner `com.example.squishymerge` dokunulmadı, QA paketi owner
  incelemesi için bilerek kurulu bırakıldı, gezinme / saat / saat dilimi değişmedi, oturumun adb daemon'u durduruldu.
  **Gerçek Google TEST banner (fiziksel yerleşim kanıtı, politika sertifikası DEĞİL):** fiziksel 168 px = tuval 112 px
  (masaüstü 112 px varsayımı doğrulandı), kabuk / banner çakışması yok, dokunuş içeriğe sızmıyor, ~28 tuval px koyu
  kaide aralığı dock'un parçası okunuyor. **AdMob politika / uyum: HARİCİ RELEASE KONTROLÜ.** **Engellemeyen takip
  işleri:** Ana Sayfa yinelenen girişleri (OYNA + merkez HARİTA, Ana Sayfa Mağaza / Koleksiyon kısayolları + kabuk,
  avatar + kabuk Profil) → TASK/058 (KAPANDI — TASK/058 main'de); kaydırılabilir Harita + Meydan Okuma rotası → TASK/059 (KAPANDI — TASK/059 main'de); Profil ürün kararıyla
  banner göstermez, kabuk sabit konumda kaldığı için altında koyu ayrılmış footer alanı — DÜŞÜK, engellemeyen görsel
  konu (sonraki cila); fiziksel A36'da ~2 s'yi aşan basılı tutuşta basış önizlemesi düşebiliyor — gözlem, normal
  etkileşim ve iptal doğru. Ayrıntı: PROJECT_STATUS §4.37, UI_VISUAL_SYSTEM §27.
- **TASK/058 — Ana Sayfa V3 — TAMAM, main'de (COMPLETE + MAIN)** (owner görsel onayı **APPROVED**, 2026-10-08 — owner son
  fiziksel Samsung A36 Ana Sayfa'sını inceledi; onay YALNIZ Ana Sayfa V3 içindir, Harita / Mağaza / Koleksiyon / Profil /
  Meydan Okuma V3 için değil; owner onayıyla ff-only `28a5bf1 → 7025bd4` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/058-home-v3` = `7025bd4` duruyor)). Kabul edilen Ana Sayfa: tek baskın
  OYNA (→ Harita) · logo + büyük maskot · dokunma almayan üst durum ("SV. N" + unvan + XP · Hamur) · GÖREVLER / SANDIK ikincil
  madalyonları · "SIRADAKİ BÖLÜM N" · OYNA'nın altında yan yana kompakt **GÜNLÜK | MEYDAN** `FeatureTile` karoları (ikon + tek
  kelime + kısa sayı cipleri: seri alevi + sayı, HAZIR + "!" + hale, ✓ TAMAM; hedef portresi + "N HAMLE" + Hamur ikonu "+20")
  · ilk gün GÜNLÜK karosu pasif + kilit + **YARIN** (GAME_DESIGN §12.3 aynen) · mevcut Günlük / Meydan Okuma rotaları ·
  TASK/057 kabuğu. Kabukla yinelenen Ana Sayfa kısayolları kaldırıldı; ekonomi DEĞİŞMEDİ; GAME_DESIGN'da yalnız Ana Sayfa'yı
  anlatan ifadeler güncellendi (kural / sayı değişmedi). **Owner bulgusu "Günlük'e basınca bir şey gelmiyor":** kök neden ilk
  gün kapısı (kanıtlı); düzeltildi. **Son kanıt (son üretim / test adayı `9b4e2ed`, entegrasyondan ÖNCE; entegrasyon ve bu
  doküman eşitlemesi sırasında hiçbir test / Godot / derleme / cihaz kapısı yeniden koşulmadı):** `home_v3_test` 229 / 229;
  kontrollü tam masaüstü kapısı 56 / 56 temiz, 7286 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı bayt-aynı; 4 / 4
  hafif negatif kontrol öldü, bayt-aynı geri kondu. **Gerçek Samsung A36: GEÇTİ** (QA paketi `com.obappstudio.squishymerge.qa`,
  QA APK `9b4e2ed`'den, yalnız Google TEST reklamları; üretim paketi hiç kurulmadı, `com.example.squishymerge` dokunulmadı):
  giriş dokunuşları tam bir kez, çift dokunuş tek, iptal 0, ilk gün kilidi 0; 0 SCRIPT ERROR / 0 çökme / 0 ANR. Log notu
  (engellemeyen, araç): 2 Godot hata düzeyi satırı yalnız QA koşum sahnesinin (`tools/qa058_device.tscn`, QA paketine özel)
  eski UID uyarısıydı — üretim kodu değil; log "tamamen hatasız" sayılmaz. **Gerçek Google TEST banner:** fiziksel yerleşim
  kanıtı (karolar tepsiden 81 px yukarıda, tepsi–banner ~42 px, çakışma yok) — **AdMob politika / uyum: HARİCİ RELEASE
  KONTROLÜ.** Engellemeyen not: banner yuvası hiç yokken kabuk tepsisi ekran altına ~12 fiziksel px yakın (TASK/057 kabuk kodu
  — TASK/064). Dal-aşaması inceleme turları (görsel aday `6e88368`, K9 adayı `6de0410` — gate3 + A36 GEÇTİ, K10 text-light)
  TARİHSEL: PROJECT_STATUS §4.38, UI_VISUAL_SYSTEM §28 / §29.
- **TASK/059 — Harita V3 — TAMAM, main'de (COMPLETE + MAIN)** (owner görsel onayı **APPROVED**, 2026-10-08 — onay
  YALNIZ Harita V3 içindir; Mağaza / Koleksiyon / Profil / Meydan Okuma merkezi / oyun HUD V3 için değil; owner onayıyla ff-only `f6dcf29 → f13fa9c` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/059-map-v3` = `f13fa9c` duruyor)).
  Kabul edilen Harita: aynı owner zemini ~1.3× TEK TİP büyütme (dikey sıkıştırma YOK) + sabit kabuğun arkasında dikey
  kaydırma · 10 düğüm + Sonsuz kalesi · her girişte odak kamerası (sıradaki level; her şey bitmişse Sonsuz) · görünür
  **MEYDAN** yan portalı (sol pembe köprü; bugünün hedef portresi + "+20" / ✓ → mevcut MEYDAN OKUMA penceresi, pencere açan
  ekranın; round çıkışı aynen Ana Sayfa) · kilitli kale **"10'U BİTİR"** · TEXT-LIGHT / ICON-FIRST ("HARİTA" kurdelesi gizli,
  ⭐ toplam yıldız pill'i). Unlock / yıldız / ekonomi / ödül / reklam kuralları DEĞİŞMEDİ (GAME_DESIGN §5.11 yalnız ifade —
  owner D1, `c1c58a9`; bu eşitlemede yeniden değişmedi). **Son kanıt (son üretim / test adayı `c1c58a9`, entegrasyondan ÖNCE;
  entegrasyon ve bu doküman eşitlemesi sırasında hiçbir test / Godot / derleme / mutasyon / cihaz kapısı yeniden koşulmadı):** `map_v3_test` 171 / 171; kontrollü tam masaüstü kapısı 57 / 57 temiz, 7451 kontrol,
  0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı bayt-aynı (*tarihsel:* ilk tam kapı `b609054` 56 / 57, 9 FAIL — yalnız
  TASK/051 suite'inin harita ön koşulu, `8c77985`'te test kurulumu uyarlandı; ikinci kapı `8c77985` 57 / 57 temiz). **Gerçek
  Samsung A36 Harita kapısı: GEÇTİ** (QA paketi `com.obappstudio.squishymerge.qa`, QA APK `c1c58a9`'den, yalnız Google TEST
  reklamları; üretim paketi hiç kurulmadı, `com.example.squishymerge` dokunulmadı; QA kaydı bayt-aynı geri kondu): kaydırma /
  savurma yakalama / uçlar / örtülü dokunuş 0 istenmeyen oyun, düğüm / OYNA / portal tam bir kez, GERİ / X / karartma
  Harita'ya, kabuk 5 hedef; 0 SCRIPT ERROR / 0 çökme / 0 ANR. Gerçek Google TEST banner: yerleşim kanıtı, çakışma yok —
  **AdMob politika / uyum: HARİCİ RELEASE KONTROLÜ.** **Owner QA kilit gözlemi ("5–10 da girilebilir"):** QA sürücüsünün
  (`tools/ads_device.gd`, M8.9'dan beri) her QA soğuk açılışında QA kaydına yazdığı eski vitrin ön ayarı
  (`highest_level_unlocked = 11`, yalnız ilk 3 level'a yıldız) — üretim kilidi ihlali kanıtı DEĞİL; ayrı masaüstü kilit
  teşhisi (test kaydı: en yüksek 4 → 1–3 TAMAM, 4 açık, 5–10 + Sonsuz kilitli, 0 level) 40 / 40 GEÇTİ. Bu kilit durumu
  telefonda normal ilerlemeyle YENİDEN test edilmedi. Engellemeyen notlar: en üst kamera konumunda gök şeridinde soluk
  çizgiler (önceden var); `scripts/ui/map_level_node.gd` doküman yorumunda eski "BÖLÜM 10" ifadesi (gözlem, kod
  değiştirilmedi). **Açık doküman takibi:** GAME_DESIGN §12.1'deki eski "16:9'da zemin dikeyde ≤ %4 sıkıştırılır" ifadesi
  artık güncel değil — kilitli belge, ayrı owner izni olmadan dokunulmadı. Dal-aşaması turları (ilk aday `3260989`, son aday
  `060cdcb`, kilit teşhisi `f13fa9c`) TARİHSEL: PROJECT_STATUS §4.39, UI_VISUAL_SYSTEM §30.
- *(Tarihsel — TASK/059 dal aşaması, 2026-10-08; owner son onayından ve main entegrasyonundan ÖNCE:)* **TASK/059 — Harita V3
  — DAL AŞAMASI** — owner
  görsel tasarımı ONAYLADI (merge onayı değil); owner'ın QA uygulamasındaki "5–10 da girilebilir" gözlemi masaüstünde
  AÇIKLANDI: QA sürücüsünün (`tools/ads_device.gd`) her soğuk açılışta QA kaydına yazdığı vitrin ön ayarı (en yüksek 11,
  yıldız yalnız 1–3); üretim kilidi sağlam (en yüksek 4 → 5–10 + kale 0 level; PROJECT_STATUS §4.39). Son tur
  (2026-10-08): owner D1–D7 yanıtı uygulandı (D3 kilitli kale "10'U BİTİR"; D1 GAME_DESIGN §5.11 yalnız ifade, kural değişmedi;
  D2 / D4 / D5 / D6 kabul; D7 kapsam dışı); son tam masaüstü kapısı (`c1c58a9`) 57 / 57 temiz, 7451 kontrol, 0 FAIL, 0 SCRIPT
  ERROR, bot 2/2; **gerçek Samsung A36 Harita kapısı GEÇTİ** (QA paketi `.qa`, APK `c1c58a9`'den; sürükleme / savurma yakalama /
  uçlar / örtülü dokunuş 0 istenmeyen oyun, düğüm / OYNA / portal tam bir kez, GERİ / X / karartma Harita'ya, kabuk 5 hedef, gerçek
  TEST banner'ı çakışmasız; SCRIPT ERROR / çökme / ANR 0; QA kaydı bayt-aynı geri kondu). İlk tur (tarihsel):
  (dal `task/059-map-v3`, taban
  `f6dcf29`; main / origin/main DEĞİŞMEDİ, PR / merge YOK). Mevcut production haritası (aynı owner zemini, on düğüm konumu,
  Catmull-Rom patika, `MapLevelNode` durumları, animasyonlar, `level_chosen` yolu) **kaydırılabilir candy yolculuğa** evrildi:
  zemin TEK TİP ölçekle (1.3; eski dikey sıkıştırma YOK) sabit kabuğun arkasında dikeyde kayar (16:9 484 px … A36 benzeri +
  banner 397 px), her girişte kamera sıradaki level'a (her şey bitmişse Sonsuz'a) odaklanır, sürükleme level başlatmaz,
  savurma / yakalama / iptal / GERİ / sekme güvenli; düğüm dokunma alanı gövde + plaka (OYNA kelimesi dahil), en küçük ≥ 84 px.
  **MEYDAN portalı** sol pembe köprüde (owner yıldız halkası + bugünün gerçek hedef dumpling'i + "MEYDAN" + gerçek "+20" / ✓,
  ayrı pembe yan yol) → Main'in MEVCUT MEYDAN OKUMA penceresi (pencere açan ekranın; round çıkışı aynen Ana Sayfa; Meydan Okuma
  merkezi TASK/063). TEXT-LIGHT: "HARİTA" kurdelesi gizli, ⭐ toplam yıldız pill'i, kilitli Sonsuz kilit + "10'U BİTİR" (owner D3).
  Kural / level / ekonomi / kayıt / reklam / Ana Sayfa V3 / küresel kabuk DEĞİŞMEDİ. **Kanıt (üretim `b609054`, test `8c77985`):** `map_v3_test`
  165 / 165; kontrollü tam masaüstü kapısı 57 / 57 temiz, 7445 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2/2, sahibin kaydı bayt-aynı (ilk kapıdaki 9 FAIL yalnız TASK/051 suite'inin harita ön koşuluydu — uyarlandı, `8c77985`); 4 / 4 hafif negatif kontrol öldü (bayt-aynı geri kondu); salt-okur
  inceleme 10 mercek, BLOCKER 0. **Owner kararları** (ZIP `02_OWNER_DECISIONS.md`): GAME_DESIGN §5.11 "Harita'da yok" ifadesinin
  güncellenmesi (bu dalda DEĞİŞTİRİLMEDİ), dünya ölçeği 1.3 ↔ maskot kırpması, kilitli Sonsuz metni, kurdele / ⭐ pill'i.
  Ayrıntı: PROJECT_STATUS §4.39, UI_VISUAL_SYSTEM §30.
- **TASK/060 — Gameplay HUD V3 + Ödüllü Güçler V3 — TAMAM, main'de (COMPLETE + MAIN)** (owner görsel onayı + owner'ın
  gerçek Samsung A36 elle oynanış testi **APPROVED / PASS**, 2026-10-09 — onay YALNIZ TASK/060 içindir; owner onayıyla ff-only
  `75fe3f3 → 27b60e5` (2026-10-09; merge commit / rebase / squash / cherry-pick / force push YOK; dal
  `task/060-gameplay-hud-v3-rewarded-powers` = `27b60e5` duruyor)). **Kural:** her gücün KENDİ günlük ödüllü kotası 2 başarılı
  ödül, dört bağımsız sayaç (teorik tavan 8 — yalnız hak VE stok 0 koşuluyla); her doğrulanmış SDK "ödül kazanıldı" → yalnız
  o güç +1 + yalnız o gücün sayacı +1, TEK kayıt yazması; sürümlü `rewarded_power_quota`, bozuk veride fail-closed, eski ortak
  sayaçtan bellekte muhafazakâr göç. Eski ortak "günde 1, dört gücün toplamı" kuralı (M8.5-06) YALNIZ tarihsel kayıt. Ödül
  zinciri, yaş / rıza kapanışı, meydan okuma yalıtımı ve diğer reklam kotaları DEĞİŞMEDİ. **HUD V3:** dört candy madalyon,
  stok YALNIZ rakam, dokunma alanı 86×92, board / kamera / hedef kartı TABANLA birebir; **refill V3:** kurdele = güç adı, iki
  "+1" karosu (İZLE `0/2 → 1/2 → 2/2` · gerçek Hamur fiyatı), tek kısa sebep, 300 ms çift dokunuş yatışması; küçük uyarı
  yazıları gerçek A36 ölçümüyle koyulaştırıldı (2.34:1 → 4.82:1, `8924974`). **Ekonomi (owner kararı, 2026-10-09):** güç başına
  2/gün KORUNUYOR; dört bağımsız sayaç, güç fiyatları, Hamur ödülleri ve oyun dengesi DEĞİŞMEDİ; reklam kaynaklı Hamur
  enflasyonu değerlendirmesi **TASK/062 Mağaza V3'e ERTELENDİ (PENDING)** — TASK/060'ı engellemiyor. **Son kanıt
  (entegrasyondan ÖNCE; entegrasyon ve bu doküman eşitlemesi sırasında hiçbir test / Godot / derleme / cihaz kapısı yeniden
  koşulmadı):** kontrollü tam masaüstü kapısı (`27b60e5`) **59 / 59 temiz, 7601 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2**,
  sahibin kaydı bayt-aynı (`27b60e5` yalnız test kodu — `revive_test` senaryo 1 ulaşılamaz hedefli level kopyası; üretim kodu
  cihazda doğrulanan `8924974` ile aynı); **gerçek Samsung A36 otomatik cihaz kapısı GEÇTİ** (QA paketi `.qa`, APK
  `8924974`'ten, yalnız Google TEST kimlikleri: dört gerçek ödüllü reklam, güç başına bağımsız kota, yeniden açılış
  kalıcılığı, Hamur satın alma, çift dokunuş / ACTION_CANCEL, meydan okuma güç kilidi, QA kaydı bayt-aynı geri kondu; ödülsüz
  kapanış / bekleyen talep / sağlayıcı yok durumları yalnız QA-only sahte arka uçla — gerçek SDK kanıtı DEĞİL); **owner elle
  A36 testi PASS** (ayrı owner uygulaması `com.obappstudio.squishymerge.qa060` "Squishy Merge HUD QA" — normal oyun akışı,
  yalnız TEST reklamları; owner kullanmaya devam edebilir). Dal-aşaması turu (tek kapı 58 / 59) TARİHSEL — aşağıda.
  Ayrıntı: PROJECT_STATUS §4.40, UI_VISUAL_SYSTEM §31, ADS_SYSTEM §20.
- **TASK/061 — Günlük & Görevler V3 — TAMAM, main'de (COMPLETE + MAIN)** (owner görsel onayı APPROVED + elle Samsung A36
  testi PASS + kayıt güvenliği sertleştirmesi COMPLETE; owner onayıyla ff-only `60f6202 → fab7095`, 2026-10-12; merge
  commit / rebase / squash / cherry-pick / force push YOK; dal `task/061-daily-missions-v3` = `fab7095` duruyor;
  doğrulamanın tamamı entegrasyondan ÖNCE — entegrasyon ve bu doküman eşitlemesi sırasında hiçbir test / tam kapı /
  Godot / A36 / APK yeniden koşulmadı). *(Aşağıdaki dal-aşaması metni, 2026-10-12, entegrasyondan ÖNCE yazıldı.)*
  **Owner kabulü (2026-10-12, yalnız TASK/061 — main merge onayı DEĞİL):** GÖREVLER V3 tasarımı APPROVED; ayrı QA paketi
  `com.obappstudio.squishymerge.qa061` ("Squishy Merge Missions QA", TEST reklam, normal başlangıç) owner'ın Samsung
  A36'sında gerçek parmakla ÖDÜLÜ AL PASS, Hamur ödülü PASS, kapat-aç sonrası ödül + ALINDI kalıcı PASS; geçici
  `…qa061smoke` sandbox'ında 12 / 12 duman testi PASS (sandbox kaldırıldı). **Kayıt güvenliği sertleştirmesi
  (`b26e63a`):** `save_game() == false` her zaman "ödül diskte yok" demek değil (çift hatada doğrulanmış yeni kayıt
  `.tmp`'de bekler) — yazma sonucu yan etkisiz sınıflandırılır (`SaveFile.write_checked`: SAVED / PENDING / FAILED,
  `read_save` seçim kuralının aynısı); FAILED → yalnız görev bloğu + Hamur işlem öncesine döner (talep SAVE_FAILED,
  "KAYDEDİLEMEDİ", görev ALINABİLİR kalır; dönem teslimi sonraki noktada tam bir kez), PENDING → bellek kalır (ALINDI,
  "KAYIT BEKLİYOR", kutlama yok); kutlama ve Ana Sayfa hap pop'u yalnız doğrulanmış kayıtta; `.tmp` / `.bak` algoritması
  DEĞİŞMEDİ, koşulsuz geri alma YOK. Kanıt: `missions_claim_test` 119 → 314 (16 hata durumu × talep / teslim × 2 geçiş,
  sınıflandırıcı birim tablosu, gerçek Main parmak akışları); 12 / 12 negatif kontrol öldü; tam masaüstü kapısı
  `b26e63a` **60 / 60 temiz, 7906 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2**, sahibin kaydı bayt-aynı
  (`build/qa_061/tests/gate3/`); bağımsız salt-okur inceleme BLOCKER / HIGH / MEDIUM 0 → takip `a46c42c` (yalnız test +
  yorum): `missions_claim_test` 314, odak yeniden koşu 5 / 5 suite, 989 kontrol, 0 FAIL. **Kural (owner, Issue #1 §5 +
  TASK/061 brief'i — GAME_DESIGN §5.10):** AKTİF → TAMAMLANDI → ÖDÜLÜ AL → ALINDI; görev tamamlanınca Hamur OTOMATİK
  VERİLMEZ, ÖDÜLÜ AL tam katalog ödülünü tek işlemde verir (`SaveManager.claim_mission_reward`); gün / pazartesi haftası
  kapanırken tamamlanmış ama alınmamış ödül yeni dönemden ÖNCE tam bir kez teslim edilir (teslim + yeni dönem + Hamur
  tek yazma; teslim yoksa yazma yok; round sürerken yok). Altı görev, hedefler, +10 / +40, 30 / 120 / 330 tavanları, XP,
  günlük ödüller, reklam, ödüllü güç kotası DEĞİŞMEDİ. **Kayıt sürüm 2** (anahtarlar aynı; sürüm 1 bellekte göç eder:
  ödenmiş = ALINDI, kısmi = AKTİF, sürüm 1 alınabilir görev ÜRETEMEZ; bozuk veri fail-closed). **UI:** kart AKTİF /
  ÖDÜLÜ AL (dokunma alanı 48 dp) / ALINDI, başlıkta alınabilir sayısı + "Tamamla, ödülünü al!", Ana Sayfa "N/6" + ayrı
  dikkat sayısı, sonuç "GÖREV TAMAMLANDI · ÖDÜLÜ AL" (UI_VISUAL_SYSTEM §32). **Kanıt (dal, `a0b6bcf`):** tam masaüstü
  kapısı **60 / 60 temiz, 7744 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2**, sahibin kaydı bayt-aynı; yeni
  `missions_claim_test` (talep / göç / dönem sonu / 8 hatalı çökme matrisi / gerçek parmak girdisi / ekonomi tam 330); 8
  / 8 hafif negatif kontrol öldü; iki bağımsız salt-okur inceleme 12 mercek: BLOCKER 0, HIGH 0, MEDIUM 0 (LOW / NIT
  düzeltildi ya da owner kararına bırakıldı). ~~Gerçek Samsung A36 kapısı KOŞULMADI~~ → owner'ın elle A36 testi PASS
  (yukarıda; otomatik cihaz otomasyonu yalnız geçici sandbox'ta). Owner paketi
  `build/qa_061_owner_review/TASK061_OWNER_REVIEW.zip` (git dışı). Ayrıntı: PROJECT_STATUS §4.41.
- **TASK/062 Phase 1A — APPROVED / COMPLETE, yerel dalda commit (main'de DEĞİL; main entegrasyonu PENDING)** —
  2026-10-18: owner Mağaza V3 görsel tasarımını onayladı; gerçek Samsung A36'da (ayrı QA paketi `…qa062`) owner'ın 7 elle
  kontrolü 7 / 7 PASS. Ara aşamalar: 1A.2 gerçek A36 kapısı (2026-10-14); 1A.3 / 1A.4 Android export zemin düzeltmesi
  (Godot export'u `Root/Backdrop` çapalarını sıfırlıyordu → cihazda Mağaza / Koleksiyon / Profil düz gri; üç ekranın
  `_ready()`'sinde tam ekran çapa); son tam masaüstü kapısı 61 / 61 temiz, 8 163 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2;
  QA062 veri korunarak güncellendi, gerçek A36'da üç ekran gece kasabası. Push YOK; Phase 1B (Başlangıç Paketi + Billing)
  UYGULANMADI; Release PAUSED. *(Sonra, 2026-10-21: Phase 1B + 8 ürünlük billing entegrasyon dalında, bayrak KAPALI —
  yukarıdaki RC1 maddesi.)* Ayrıntı: PROJECT_STATUS §4.42, UI_VISUAL_SYSTEM §33.10–33.11. *(Aşağısı dal aşaması metni,
  tarihsel.)* **TASK/062 Phase 1A + 1A.1 — Mağaza V3 + satın alma kayıt güvenliği — IMPLEMENTED, OWNER REVIEW PENDING
  (dalda, main'de DEĞİL)** (Phase 1A 2026-10-13; owner incelemesi sonrası Phase 1A.1 cila 2026-10-14 — hafif bölüm işaretleri,
  satılık parçada kilit yok, fiyat CTA'sında küçük "AL", stok 0 lacivert, oyun içi refill PENDING'de "KAYIT BEKLİYOR";
  tam masaüstü kapısı (son kod) 61 / 61 temiz, 8 157 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2; paket `build/qa_062_phase1a1/TASK062_PHASE1A1_VISUAL_REVIEW_SMALL.zip`; yerel dal
  `task/062-shop-v3-starter-pack`, taban `b48899b`; **commit YOK, push YOK, main DEĞİŞMEDİ**; owner görsel onayı
  VERİLMEDİ; gerçek A36 kapısı KOŞULMADI). *(Aşağısı Phase 1A metni, 2026-10-13.)* Mağaza: sabit kategori çubuğu (ÜCRETSİZ ·
  GÜÇLER · KOLEKSİYON) · tek GÜNLÜK kartı (mevcut GÜNLÜK ÖDÜLLER penceresini açar) · 2×2 güç kartı (stok yalnız rakam,
  84 px Hamur fiyat CTA'sı) · rarity alt başlıklı 3 sütun koleksiyon (gerçek n/m, tek "✓ SAHİPSİN") · V3 onay penceresi
  (`UiKit.confirm_shell`: sanat, kısa mekanik, STOK n → n+1, fiyat, BAKİYE önce → sonra; 300 ms yatışma, çift dokunuş
  tek satın alma, GERİ önce onayı kapatır). **Kayıt güvenliği düzeltmesi:** Hamur satın alması kalıcılığı TASK/061
  sözleşmesiyle sınıflandırır (`PurchaseResult`: PURCHASED → başarı; PENDING → bellek kalır, kutlama yok, "KAYIT
  BEKLİYOR"; SAVE_FAILED → yalnız işlemin alanları geri, "KAYDEDİLEMEDİ", yeniden deneme tek ücret); oyun içi refill de.
  Fiyat / ödül / kota DEĞİŞMEDİ; Başlangıç Paketi / Play Billing UYGULANMADI (Phase 1B, owner kararları). Kanıt:
  `shop_purchase_safety_test` 217 / 217 (güç + parça × 16 hata durumu), `shop_ui_test` 198 / 198, 16 / 16 negatif
  kontrol öldü; tam masaüstü kapısı (son kod, gate2) **61 / 61 temiz, 8 138 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2**; sahibin kaydı bayt-aynı. Owner paketi
  `build/qa_062_phase1a/TASK062_PHASE1A_OWNER_REVIEW.zip` (git dışı). Ayrıntı: PROJECT_STATUS §4.42, UI_VISUAL_SYSTEM §33,
  GAME_DESIGN §5.6 / §5.7.5 / §5.7.6 (dal aşaması metni — owner onayı P4).
- *(Tarihsel — TASK/060 dal aşaması, 2026-10-08; owner onayından, gerçek A36 kapısından ve main entegrasyonundan ÖNCE:)*
  **TASK/060 — Gameplay HUD V3 + Ödüllü Güçler — DAL AŞAMASI (READY FOR OWNER VISUAL REVIEW, main'de DEĞİL)** (dal
  `task/060-gameplay-hud-v3-rewarded-powers`, taban `75fe3f3`; main / origin/main DEĞİŞMEDİ, PR / merge YOK). **Owner kuralı
  (Issue #1 §3) uygulandı:** her gücün KENDİ günlük ödüllü kotası 2 başarılı ödül (dört bağımsız sayaç, teorik tavan 8 — yalnız
  hak VE stok-0 koşuluyla); her doğrulanmış SDK "ödül kazanıldı" → yalnız o güç +1 + yalnız o gücün sayacı +1, TEK kayıt yazması;
  sürümlü `rewarded_power_quota` bloğu, bozuk veride fail-closed, eski ortak sayaçtan bellekte muhafazakâr göç (açılışta yazma
  yok); ödül zinciri (token + tip + yönetici kapıları), yaş / rıza kapanışı, meydan okuma yalıtımı ve diğer reklam kotaları
  DEĞİŞMEDİ. **HUD V3:** her güç tek candy madalyon (vurgu renginde gövde, büyük owner ikonu, stok YALNIZ rakam — "×N" yok),
  dokunma alanı 86×92 (≥ 84), board / kamera / hedef kartı TABANLA birebir; **refill V3:** kurdele = güç adı, stok rakam, iki "+1"
  karosu (İZLE `0/2 → 1/2 → 2/2` BAŞARILI kullanım · gerçek Hamur fiyatı), tek kısa sebep; açılış / satın alma / kapanış 300 ms
  parmak yatışması (çift dokunuş güvenliği). GAME_DESIGN §5.7.3 güncellendi (eski kural tarihsel). **Kanıt:** `rewarded_powers_test` 97 / 97 · `hud_v3_test` 38 / 38 · `refill_test` 121 · `revive_refill_ui_test` 267 · `monetization_test` 259 · `target_card_text_fit_test` 328; TEK kontrollü tam masaüstü kapısı (`20f1b27`) **58 / 59 temiz, 7695 kontrol, 1 FAIL**, 0 SCRIPT ERROR, bot 2/2, sahibin kaydı bayt-aynı — tek FAIL `revive_test` senaryo 1 "tam döngü 4 denemede tamamlanamadı" (dört denemede de devamdan sonra ikinci taşma yakalanmadı — testin 'bot devam sonrası kazandı' dalı; ilk taşma durumu bile önceki kapılardan farklıydı: testin kendi başlığında belgelenmiş zamanlamaya bağlı RNG kararsızlığı, M8.5-03 teknik borcu — kamera sarsıntısı global RNG'yi `_process`'te tüketir; devam / board / fizik kodu bu görevde DEĞİŞMEDİ); aynı HEAD'de ayrı 3 yeniden koşu `revive_test` 120 / 120 PASS (2'si TASK/059 kapılarıyla birebir aynı tohum durumu, 1'i bir yeniden denemeyle) — kapı tam yeşil SAYILMAZ, kararsızlık açık takip; 4 / 4
  hafif negatif kontrol öldü (bayt-aynı geri kondu); salt-okur inceleme 10 mercek, BLOCKER 0 / HIGH 0 (MEDIUM + LOW
  düzeltildi). **Ekonomi (owner kararı bekliyor):** yoğun oyuncu her fırsatta izlerse güç reklamı ~1 → ~4,3 / gün, gün-90 Hamur
  3.730 → 43.070 (`tools/shop_economy.py quota`); fiyat / sandık / diğer sayılar DEĞİŞTİRİLMEDİ. Gerçek Samsung A36 TEST-reklam
  kapısı owner görsel onayından SONRA. Ayrıntı: PROJECT_STATUS §4.40, UI_VISUAL_SYSTEM §31, ADS_SYSTEM §20; owner paketi
  `build/qa_060_owner_review/TASK060_OWNER_REVIEW.zip`. *(Sonra — 2026-10-09: A36 kapısı GEÇTİ, `revive_test` kararsızlığı
  yalnız test kodunda düzeltildi (`27b60e5`) ve tam kapı 59 / 59; owner onayı + ekonomi kararı verildi; TAMAM + MAIN — yukarıda.)*
- **Repo (2026-10-12):** main TASK/061'i `fab7095`'te içerir — owner onayıyla ff-only `60f6202 → fab7095` (2026-10-12;
  merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/061-daily-missions-v3` = `fab7095` duruyor);
  doğrulanmış doğrusal zincir, 10 commit: `dc4a923` model + işlemler · `9e625cc` kart / pencere · `24829a9` Ana Sayfa
  rozeti + sonuç · `2025b68` Main · `3549e77` test + çekim aracı · `a0b6bcf` inceleme düzeltmeleri · `5a69699`
  dal-aşaması doküman · `b26e63a` kayıt güvenliği sertleştirmesi (kod + test) · `a46c42c` inceleme takibi (yalnız test +
  yorum) · `fab7095` owner kabulü / sertleştirme dokümanı; ardından bu doküman eşitlemesi (yalnız doküman, doğrudan
  main'de). Entegrasyondan ÖNCE: tam masaüstü kapısı `b26e63a` 60 / 60 temiz, 7906 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot
  2 / 2; takip odak koşusu 5 / 5 suite, 989 kontrol; 12 / 12 negatif kontrol; owner'ın elle A36 kabulü. Entegrasyonda
  hiçbiri yeniden koşulmadı.
- **Repo (2026-10-09):** main TASK/060'ı `27b60e5`'te içerir — owner onayıyla ff-only `75fe3f3 → 27b60e5` (2026-10-09; merge
  commit / rebase / squash / cherry-pick / force push YOK; dal `task/060-gameplay-hud-v3-rewarded-powers` = `27b60e5` duruyor);
  doğrulanmış doğrusal zincir, 9 commit: `5a4bca2` güç başına kota · `334f199` HUD V3 + refill V3 · `4baf209` test · `99af2d8`
  inceleme düzeltmesi · `20f1b27` GAME_DESIGN §5.7.3 · `9564dd1` dal-aşaması doküman · `cb0b878` cihaz sürücüsü (test) ·
  `8924974` A36 kontrast düzeltmesi (cihazda doğrulanan son üretim kodu) · `27b60e5` `revive_test` kararlılığı (yalnız test;
  tam kapı adayı) — + bu doküman eşitlemesi (`docs/060-main-sync`, ff-only). Önce: main TASK/059'u `f13fa9c`'te içerir — owner onayıyla ff-only `f6dcf29 → f13fa9c` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/059-map-v3` = `f13fa9c` duruyor); doğrulanmış doğrusal zincir, 11 commit:
  `1308b44` Harita V3 · `d11d820` test · `5af4aa2` inceleme sertleştirmesi · `b609054` / `8c77985` test · `3260989`
  dal-aşaması doküman · `8f7473a` kilitli kale "10'U BİTİR" (D3) · `c9feaa8` test · `c1c58a9` GAME_DESIGN §5.11 ifadesi (D1;
  son üretim / test adayı) · `060cdcb` son tur + A36 dokümanı · `f13fa9c` kilit teşhisi dokümanı (son ikisi yalnız doküman) —
  + bu doküman eşitlemesi (`docs/059-main-sync`, ff-only). Önce: main TASK/058'i `7025bd4`'te içerir — owner onayıyla ff-only `28a5bf1 → 7025bd4` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/058-home-v3` = `7025bd4` duruyor); doğrulanmış
  doğrusal zincir, 15 commit: `c5d3bbc` düzeltme (günlük pencere yatışması + madalyon etiketi) · `029eced` Ana Sayfa V3 ·
  `9080a85` / `fd59d69` / `749080b` / `6e88368` test · `8b070e8` doküman · `e060cd0` K9 terimleri · `91c74b2` test · `6de0410`
  GAME_DESIGN ifadesi · `01f167e` araç `.uid` · `14c80b5` doküman · `0b49b3f` K10 kompakt karolar · `9b4e2ed` test (son
  üretim / test adayı) · `7025bd4` dal-aşaması doküman (yalnız doküman) — + doküman eşitlemesi `docs/058-main-sync`
  (ff-only `7025bd4 → f6dcf29`). Önce: `main == origin/main == 28a5bf1` (TASK/057 doküman eşitlemesi, ff-only `84964af → 28a5bf1`). Önce: `main == origin/main == 84964af6fee3a030d85b777e3ad6ee3076c8b978` — **TASK/057 owner onayıyla
  ff-only main'e alındı** (`d5237bf → 84964af`; merge commit / rebase / squash / cherry-pick / force push YOK).
  Doğrulanmış doğrusal zincir, 12 commit: `86bde6c` UI System V3 temeli · `d571555` küresel gezinme kabuğu · `3592889`
  testler · `c614e02` görsel inceleme cilası · `5033707` doküman · `4f53332` Tur 2 üretim · `f6ece0f` Tur 2 test ·
  `05978c5` Tur 2 doküman · `26e0323` son gezinme görsel dili · `a8bb297` son test · `a126ace` basılı durum cilası (son
  üretim / test adayı — masaüstü kapılarından ve gerçek A36'dan geçti) · `84964af` son doküman (yalnız doküman). Dal
  referans için duruyor (`task/057-ui-system-v3-global-nav` = son incelenen HEAD `84964af`, yerelde ve origin'de).
  Doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı; entegrasyon sırasında hiçbir odak test / mutasyon / inceleme /
  masaüstü / A36 / Godot / derleme kapısı yeniden koşulmadı.
  Önce (2026-10-06): TASK/056 doküman eşitlemesi `docs/056-main-sync` owner onayıyla ff-only `ee2778a → d5237bf` (merge
  commit yok, dal duruyor).
  Önce (2026-10-06): **TASK/056 owner onayıyla
  ff-only main'e alındı** (`a8bf454 → ee2778a`; merge commit / rebase / squash / cherry-pick / force push YOK).
  Doğrulanmış doğrusal zincir, 4 commit: `721b97a` düzeltme · `c17fa4c` test · `0c0dc09` inceleme sertleştirmesi
  (masaüstü kapısından ve Samsung A36'dan geçen son üretim / test adayı) · `ee2778a` doküman / A36 kaydı (yalnız
  doküman). Dal referans için duruyor (`task/056-t5-target-card-truncation` = son incelenen HEAD `ee2778a`, yerelde ve
  origin'de). Doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı; entegrasyon sırasında hiçbir odak test / mutasyon /
  inceleme / masaüstü / A36 / Godot / derleme kapısı yeniden koşulmadı.
  Önce (2026-10-06): TASK/055 doküman eşitlemesi `docs/055-main-sync` owner onayıyla ff-only `e0c1a71 → a8bf454` (merge
  commit yok, dal duruyor).
  Önce (2026-10-06): **TASK/055 owner onayıyla ff-only main'e alındı** (`60f8b71 → e0c1a71`; merge commit / rebase /
  squash / cherry-pick / force push YOK).
  Doğrulanmış doğrusal zincir, 5 commit: `1db02b6` düzeltme · `855d49a` test · `287781f` inceleme sertleştirmesi ·
  `7671882` gereksiz dal temizliği (masaüstü kapılarından ve Samsung A36'dan geçen son üretim / test adayı) · `e0c1a71`
  doküman / A36 kaydı (yalnız doküman). Dal referans için duruyor (`task/055-gui-action-cancel` = son incelenen HEAD
  `e0c1a71`, yerelde ve origin'de). Doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı; entegrasyon sırasında hiçbir
  odak test / mutasyon / inceleme / masaüstü / A36 / Godot / derleme kapısı yeniden koşulmadı.
  Önce (2026-10-05): TASK/054 doküman eşitlemesi `docs/054-main-sync` owner onayıyla ff-only `88c8570 → 60f8b71` (merge
  commit yok, dal duruyor).
  Önce (2026-10-05): **TASK/054 owner onayıyla ff-only main'e alındı** (`6a4a2b2 → 88c8570`; merge commit / rebase /
  squash / cherry-pick / force push YOK).
  Doğrulanmış doğrusal zincir, 9 commit: `e49293e` düzeltme · `ef08df1` + `6322101` test · `84770b3` inceleme
  sertleştirmesi · `3d4cb4a` + `158022e` test (A36 ve mutasyondan geçen üretim adayı `158022e`) · `a5b3e35` doküman /
  A36 kaydı · `db5542f` yalnız test (`age_gate_test` tarih fikstürü deterministik; son tam masaüstü kapısından geçen
  test adayı — üretim kodu `158022e` ile bayt-aynı) · `88c8570` doküman (son kapı; yalnız doküman). Dal referans için
  duruyor (`task/054-collection-hold-android-back` = son incelenen HEAD `88c8570`, yerelde ve origin'de).
  Önce (2026-10-05): TASK/053 doküman eşitlemesi `docs/053-main-sync` owner onayıyla ff-only `275c537 → 6a4a2b2` (merge
  commit yok, dal duruyor).
  Önce (2026-10-05): **TASK/053 owner
  onayıyla ff-only main'e alındı** (`5b7a727 → 275c537`; merge commit / rebase / squash / cherry-pick / force push
  YOK). Doğrulanmış doğrusal zincir, 5 commit: `796e1e7` düzeltme · `4b29c26` test (yeni suite + TASK/049 / 050 suite
  uyarlaması) · `fd4f6e6` inceleme sertleştirmesi · `be44ca4` test (kapılardan geçen üretim / test adayı) · `275c537`
  doküman / A36 kaydı (yalnız doküman). Dal referans için duruyor (`task/053-settings-terminal-ownership` = son
  incelenen HEAD `275c537`, yerelde ve origin'de).
  Önce (2026-10-04): TASK/052 doküman eşitlemesi `docs/052-main-sync` owner onayıyla ff-only `c7e3ccc → 5b7a727`
  (merge commit yok, dal duruyor).
  Önce (2026-10-04): **TASK/052 owner
  onayıyla ff-only main'e alındı** (`1d2fb28 → c7e3ccc`; merge commit / rebase / squash / cherry-pick / force push
  YOK). Doğrulanmış doğrusal zincir, 10 commit: `635917b` düzeltme (kira) · `4649af1` politika (`AdPolicy`) ·
  `5e3f707` + `6ec4f93` + `5de685d` testler · `334422c` inceleme sertleştirmesi · `050ddac` testler · `41b194d`
  sertleştirme takibi · `e16da5a` testler (kapılardan geçen üretim / test adayı) · `c7e3ccc` doküman / A36 kaydı
  (yalnız doküman). Dal referans için duruyor (`task/052-fullscreen-break-recovery-monetization` = son incelenen HEAD
  `c7e3ccc`, yerelde ve origin'de).
  Önce (2026-10-04): TASK/051 doküman eşitlemesi `docs/051-main-sync` owner onayıyla ff-only `4bae821 → 1d2fb28`
  (merge commit yok, dal duruyor).
  Önce (2026-10-04): **TASK/051 owner
  onayıyla ff-only main'e alındı** (`1293eb2 → 4bae821`; merge commit / rebase / squash / cherry-pick / force push
  YOK). Doğrulanmış doğrusal zincir, 6 commit: `abe05c1` düzeltme · `5b76a68` yeni suite · `aa14b4b` TASK/048 suite
  uyarlaması · `ec8d14c` + `12ca7ba` suite sağlamlaştırması (yalnız test; `12ca7ba` kapılardan geçen üretim / test
  adayı) · `4bae821` doküman / A36 kaydı (yalnız doküman). Dal referans için duruyor
  (`task/051-start-level-touch-settle` = son incelenen HEAD `4bae821`, yerelde ve origin'de).
  Önce (2026-10-03): TASK/050 doküman eşitlemesi `docs/050-main-sync` owner onayıyla ff-only `8f9e259 → 1293eb2`
  (merge commit yok, dal duruyor).
  Önce (2026-10-03): **TASK/050 owner
  onayıyla ff-only main'e alındı** (`c543cd1 → 8f9e259`; merge commit / rebase / squash / cherry-pick / force push
  YOK). Doğrulanmış doğrusal zincir, 4 commit: `43a528d` düzeltme · `9a02bd7` test · `537e8d8` inceleme
  sağlamlaştırması (yalnız test; kapılardan geçen üretim adayı) · `8f9e259` doküman / A36 kaydı (yalnız doküman). Dal
  referans için duruyor (`task/050-daily-challenge-terminal-modal-ownership` = son incelenen HEAD `8f9e259`, yerelde ve
  origin'de).
  Önce (2026-10-03): TASK/049 doküman eşitlemesi `docs/049-main-sync` owner onayıyla ff-only `f6cd072 → c543cd1`
  (merge commit yok, dal duruyor).
  Önce (2026-10-03): **TASK/049 owner onayıyla ff-only main'e alındı** (`25860df → f6cd072`; merge commit / rebase /
  squash / cherry-pick / force push YOK). Doğrulanmış doğrusal zincir, 8 commit: `8a204bd` düzeltme · `acfb28e` test ·
  `6a17162` TASK/048 suite uyarlaması · `7f46272` sağlamlaştırma · `4649ae7` + `6d247c7` test · `db4564f` doküman / A36
  kaydı (kapılardan geçen üretim adayı) · `f6cd072` final kabul kaydı (yalnız doküman). Dal referans için duruyor
  (`task/049-round-finish-modal-ownership` = son incelenen HEAD `f6cd072`, yerelde ve origin'de).
  Önce (2026-10-03): TASK/048 doküman eşitlemesi `docs/048-main-sync` owner onayıyla ff-only `b9ae345 → 25860df`
  (merge commit yok, dal duruyor).
  Önce (2026-10-02): **TASK/048 owner onayıyla ff-only main'e alındı** (`848797a → b9ae345`; merge commit / rebase /
  squash / cherry-pick / force push YOK). Doğrulanmış doğrusal zincir, 11 commit: `c58c88d` düzeltme · `9ab9917`
  test · `83dc208` nesil sırası (inceleme) · `2592a1b` test sağlamlaştırma · `0f6996d` doküman / A36 kaydı · son
  engel "geçiş reklamı fırlatma aralığı": `3633d6a` düzeltme · `8157b56` + `f5d005a` + `1b5b300` test · `441a114`
  yorum · `b9ae345` doküman / hedefli A36 kaydı. Dal referans için duruyor (`task/048-result-delay-race-guard` = son
  incelenen HEAD `b9ae345`, yerelde ve origin'de).
  Önce (2026-10-02): TASK/047 doküman eşitlemesi `docs/047-main-sync` owner onayıyla ff-only `aa6f867 → 848797a`
  (merge commit yok, dal duruyor).
  Önce (2026-10-02): **TASK/047 owner onayıyla ff-only main'e alındı** (`6d3dbca → aa6f867`; merge commit / rebase /
  squash / cherry-pick / force push YOK). Doğrulanmış doğrusal zincir, 10 commit: `befbbbd` model +
  kayıt · `bf553e0` board · `201764d` akış + yalıtım · `e805736` arayüz + sonuçlar · `54e8411` +
  `e002dff` çekişmeli inceleme düzeltmeleri · `743e5d7` regresyon / görsel kapı + doküman · `7395280`
  A36 kapısı kaydı · `f8c8ffb` monoton gün (son engel) · `aa6f867` monoton gün doküman / hedefli A36
  kaydı. Dal referans için duruyor (`task/047-daily-merge-challenge` = son incelenen HEAD `aa6f867`,
  yerelde ve origin'de).
  Önce (2026-10-01): **TASK/046.2 owner onayıyla ff-only main'e alındı** (`afc10be → 6d3dbca`:
  `471a2ab` · `2149fc3` · `b364a0c` · `6d3dbca` doküman / A36 kapısı kaydı; merge commit yok, dal
  duruyor).
  Önce (2026-09-30):
  **TASK/046 + TASK/046.1 owner onayıyla BİRLİKTE ff-only main'e alındı** — doğrulanmış doğrusal
  zincir `56106ef` → TASK/046 (`efb9763` · `6543492` · `137c219` · `5092dad`) → TASK/046.1
  (`bc40da1` · `ed08b07` · `1ff0ba1` · `98d209e` · `b90bc3c`); merge commit / rebase / squash /
  cherry-pick YOK. Dallar referans için duruyor (`task/046-daily-weekly-missions` = `5092dad`,
  `task/046-1-age-gate-13plus-redesign` = `b90bc3c`).
- **TASK/056 — HUD hedef kartı T5 kırpması `Büyük Dumpl…` — TAMAM, main'de (COMPLETE + MAIN)** (owner onayıyla ff-only
  `a8bf454 → ee2778a`, 2026-10-06; merge commit / rebase / squash / cherry-pick / force push yok; masaüstü kapısından
  ve Samsung A36'dan geçen son üretim / test adayı `0c0dc09`, entegre edilen tepe `ee2778a` bunun üstünde yalnız
  doküman; doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi sırasında
  hiçbir odak test / mutasyon / inceleme / masaüstü / A36 / Godot / derleme kapısı yeniden koşulmadı). **Hata
  (önceden var olan — eski açık madde (6); T5 hedef kartı kırpması KAPANDI — FIXED + MAIN by TASK/056):** kusur T5'ten
  genişti — HUD hedef kartının ad etiketi (Baloo2-Bold 20 px, kırpma + üç nokta) her desteklenen kompozisyonda yalnız
  141 px alıyordu (tuval `canvas_items` + `expand` ile hiçbir telefonda 720'nin altına inmez — kart her telefonda 300
  px); 8 kanonik adın 4'ü 20 px'te daha geniş (T2 147 · T4 145 · T5 148 · T7 151 px). Kanonik `a8bf454`'te gerçek
  GameBoard + production HUD ile yeniden üretildi (çekimle doğrulandı): Level 3 T5 `Büyük Dumpli…`, meydan okuma T5
  `Büyük Dumpl…` (izlenen belirti), T4 `Şişkin Dumpli…`, T7 `Jumbo Dumpli…`; skor hedefli L08 / L10 daha da sert
  kırpıyordu (`Jumbo` / `Dumpli`, üç noktasız sessiz kırpma). T5 izlenen belirtiydi, etkilenen tek ad değil. **Kök
  neden (bileşen düzeyinde yerleşim; kopya / yerelleştirme sorunu DEĞİL):** (1) `+N skor` skor hedefi ad satırını
  paylaşıp genişlik tüketiyordu (boşken 7 px, doluyken 73 px); (2) ad sabit 20 px'te kalıyordu, sınırlı sığdırma
  yoktu. **Düzeltme (üretim kodu yalnız `scripts/ui/gameplay_hud.gd`):** skor hedefi HEDEF başlık satırının sağ ucuna
  taşındı; ad satırı portre + ada ayrıldı; ad sığdığında 20 px kalır, sığmazsa 1 px adımlarla 16 px okunur tabana
  iner; ölçüm Label'ın gerçekten çizdiği metinle yapılır; metin, genişlik ya da dil değişince yeniden sığdırılır; üç
  nokta yalnız tabanın altında son çare güvenlik sınırı olarak kalır; T5'e özel dal YOK, sevkiyat kopyası
  kısaltılmadı, girdi davranışı değişmedi. Gözlenen son sevkiyat puntoları: T2 / T5 / T7 19 px, diğer hedef adları 20
  px — tüm adlar tam. **Ürün dili gerçeği:** hedef kartının gerçek ürün dili Türkçe ve cihazda doğrulandı; EN metin
  sığdırma yalnız-test vekili (Godot çeviri hattından test kataloğu), RTL yalnız-test yerleşim vekili — bunlar
  yerleşim sağlamlığını gösterir, sevkiyat dili desteği iddiası DEĞİL (üründe EN / AR kopya yok). *(Sonra: owner kararı
  2026-10-20 — ürün İngilizce varsayılan + Türkçe; EN kopya artık sevkiyat dili, AR / RTL hâlâ yok.)* **Doğrulama
  (entegrasyondan ÖNCE):** `target_card_text_fit_test` 328 / 328, 0 SCRIPT ERROR; taban farkı: kanonik `a8bf454` 141
  açık FAIL → son aday 0 FAIL; mutasyon 20 varyant — 19 / 19 uygulanabilir mutant açık FAIL ile öldü, 1 eşdeğer
  (satır yüksekliği yuvarlaması — Baloo2-Bold 16–20 px yükseklikleri tam sayı), her geri koyma bayt-aynı; inceleme 4
  salt-okunur inceleyici / 8 mercek — 0 BLOCKER / 0 HIGH (test geçerliliği MEDIUM'u `0c0dc09`'da düzeltildi); **son
  (kabul edilen) tam masaüstü kapısı — üretim / test adayı `0c0dc09`: 53 / 53 temiz, 6800 kontrol, 0 FAIL, 0 SCRIPT
  ERROR, bot 2 / 2, sahibin kaydı bayt-aynı**; entegre edilen tepe `ee2778a` bu adayın üstünde yalnız doküman.
  **Samsung A36: GEÇTİ** (2026-10-06; QA APK `0c0dc09`'dan; yalnız QA paketi): Türkçe T5 Level 3'te ve meydan okumada
  tam görünür, üç nokta / kırpma / çakışma yok; T4, T6 ve T7 (`+6 750 skor` ile) sağlam; EN vekili yeniden sığdırması
  geçti; RTL vekili doğru aynalandı; HUD Ayarlar / GERİ / mola ve hedef kartı dokunuşunun board'a düşmesi korundu; 0
  SCRIPT ERROR / çökme / ANR; 11 / 11 cihaz dokunuşu hesaplandı; QA kaldırıldı, üretim paketi hiç kurulmadı, owner
  uygulaması dokunulmadı, gezinme kipi / saat / saat dilimi değişmedi, oturumun adb daemon'u durduruldu. A36
  entegrasyondan sonra yeniden KOŞULMADI. **İnceleme notu (açık ürün maddesi DEĞİL):** L8 / L10'da taşınan `+N skor`
  küçük altın pırıltının ~4,5 px altında, çakışma yok; skor hedefi tasarımdaki 12 px'te. Ayrıntı: PROJECT_STATUS
  §4.36. TASK/057 OLUŞTURULMADI *(o günkü durum — sonra TASK/057 oluşturuldu, owner onayıyla main'e alındı: yukarıda)*.
- **TASK/055 — genel GUI ACTION_CANCEL — TAMAM, main'de (COMPLETE + MAIN)** (owner onayıyla ff-only `60f8b71 → e0c1a71`,
  2026-10-06; merge commit / rebase / squash / cherry-pick / force push yok; masaüstü kapılarından ve Samsung A36'dan
  geçen son üretim / test adayı `7671882`, entegre edilen tepe `e0c1a71` bunun üstünde yalnız doküman; doğrulamanın
  tamamı entegrasyondan ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi sırasında hiçbir odak test /
  mutasyon / inceleme / masaüstü / A36 / Godot / derleme kapısı yeniden koşulmadı). **Denetim gerçeği:** denetlenen
  Godot 4.6.3 dokunma yollarında `BaseButton.pressed` tek başına geçerli, iptal edilmemiş bir kullanıcı eyleminin kanıtı
  sayılamaz; kontroller her Button körlemesine sarılarak değil, EYLEM SONUCUNA göre sınıflandırıldı. **Hata (önceden var
  olan — eski açık madde (5); genel GUI ACTION_CANCEL sorunu KAPANDI — FIXED + MAIN by TASK/055):** Godot 4.6.3 GUI
  yolları basılı bir kontrolü bırakış benzeri geçişlerle bitirebilir — ACTION_CANCEL bırakışı (BaseButton `canceled`'a
  bakmaz), gizleme ve pencere odağı kaybındaki iç sentetik bırakış (son girdi işlenmemişse — cihazda GERİ tuşunun kendi
  olayı — tıklama sayılır), GERİ / gezinme sınırını aşan basılı basış (sonradan eyleme dönüşebiliyordu), fare / dokunma
  öykünmesi (Mağaza onay karartması öykünülen fare BASIŞINDA kapanıyordu); uygulama işleyicilerinde pozitif dokunuş
  sahipliği garantisi yoktu. Düzeltmesiz `60f8b71`'de deterministik yeniden üretildi (32 vakanın 29'unda geçersiz
  dokunuş eylem üretti): Mağaza onay SATIN AL iptali Hamur harcadı ve stoğu değiştirdi (900 → 720, Büyütücü 2 → 3);
  refill iptali Hamur harcadı; güç yuvası iptali stok tüketti (Sarsıntı 1 → 0); ücretsiz sandık talep edildi; ödüllü
  reklam isteği gitti; yaş bandı istenmeyen değer yazdı (ADULT → TEEN); Harita düğümü level başlattı; basılı düğüm +
  GERİ sırası gezinmeye yeniden girdi (başlatma `_show_tab(0)`'ın görünürlük yayılımı içinde); tutorial tamamlandı;
  iptal + GERİ uygulamadan çıkardı (final suite tabanda 100 FAIL, 0 SCRIPT ERROR). **Düzeltme — `GestureGuard`**
  (`on_pressed` / `own` / `allows` / `invalidate`), sonuç doğuran kontrollere tek tek bağlandı: ekonomi, ödül / reklam
  isteği, seviye / round, kalıcı yazma, gezinme / pencere, HUD / güç, karartma / kapatma — iptal edilen / geçersiz basış
  eylemden önce biter; gizleme / odak kaybı / GERİ sahipliği geçersizleştirir; bayat bırakış eyleme dönüşmez; klavye /
  erişilebilirlik / kodla etkinleştirme uygun yerde serbest kalır; karartmalar iptali yok sayar; Ayarlar anahtarları
  reddedilen dokunuşta kayıttaki değere döner. Bilinçli dokunulmayan: TASK/054 Koleksiyon kendi korumasını korur;
  ScreenTopBar, Main ve GameBoard değişmedi; sonuçsuz / doğal yollar yerinde bırakıldı. **Owner'ın kabul ettiği bilinçli
  davranış değişiklikleri (açık madde / hata / takip DEĞİL):** (1) GERİ / gezinme geçersizleştirmesi, o GERİ mevcut
  ekranı kapatmasa bile süren korunan basışı iptal edebilir; (2) Mağaza onay karartması dokunuş başında değil geçerli
  BIRAKIŞTA kapanır — ACTION_CANCEL jesti iptal edebilsin diye. **Doğrulama (entegrasyondan ÖNCE):**
  `gui_action_cancel_test` 148 / 148, 0 SCRIPT ERROR; taban farkı: taban `60f8b71` 100 FAIL → tam aday 0 FAIL; üretim
  mutasyonu 45 / 45 uygulanabilir mutant açık FAIL ile öldü (M39 eşdeğer çıktı, hedeflediği gereksiz kod son adaydan
  önce kaldırıldı); inceleme 5 salt-okunur inceleyici / 10 mercek — 0 BLOCKER / 0 HIGH; **son (kabul edilen) tam
  masaüstü kapısı — üretim / test adayı `7671882`: 52 / 52 temiz, 6472 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2,
  sahibin kaydı bayt-aynı**; entegre edilen tepe `e0c1a71` bu adayın üstünde yalnız doküman. **Samsung A36: GEÇTİ**
  (2026-10-06; QA APK `7671882`'den; yalnız QA paketi): zorunlu Mağaza iptali — önce Hamur 335 / Büyütücü 1; gerçek
  DOWN + gerçek ACTION_CANCEL → Hamur / stok değişimi 0, alım yok; bayat UP → eylem yok; basılı + gerçek GERİ → alım
  yok; karartmada iptal → onay açık kaldı; taze geçerli SATIN AL → Hamur 335 → 155 (−180), Büyütücü 1 → 2, tam bir alım,
  çift harcama yok. Profil vitrini basılı + GERİ ve gerçek iptal → 0 eylem; dişli basılı + GERİ → Ayarlar açılmadı; taze
  dokunuş tam 1 eylem. Harita düğümü iptal / basılı + GERİ → level başlamadı; "+" basılı + GERİ → güvenli gezinme, boş
  ekran yok; taze düğüm dokunuşu tam 1 Level 1 başlangıcı. Normal kontroller (dişli, OYNA, Göster/Gizle, Kapat)
  çalışıyor; TASK/054 (Koleksiyon basılı + GERİ 0 bayat eylem, yeniden açılış + taze dokunuş tam 1 detay) ve TASK/053
  (Ayarlar gerçek GERİ ile normal kapanır, sonraki normal etkileşim korunur) korunuyor; fiziksel klavye /
  erişilebilirlik ve fiziksel odak kaybı N/A — masaüstü deterministik testleri kapsıyor. 0 SCRIPT ERROR / çökme / ANR /
  beklenmeyen Godot hatası; girdi hesabı 25 / 25, yabancı girdi yok; QA kaldırıldı, üretim paketi hiç kurulmadı, owner
  uygulaması dokunulmadı, gezinme kipi / otomatik saat / saat dilimi değişmedi, yalnız bu oturumun başlattığı adb
  daemon'u durduruldu. A36 entegrasyondan sonra yeniden KOŞULMADI. Ayrıntı: PROJECT_STATUS §4.35. TASK/056 o tarihte
  başlamamıştı (sonra TAMAM, main'de — `ee2778a`, yukarıda).
- **TASK/054 — Koleksiyon basılı dokunuş + Android GERİ — TAMAM, main'de (COMPLETE + MAIN)** (owner onayıyla ff-only
  `6a4a2b2 → 88c8570`, 2026-10-05; merge commit / rebase / squash / cherry-pick / force push yok; A36 ve mutasyondan
  geçen üretim adayı `158022e`, son tam masaüstü kapısından geçen test adayı `db5542f` — üretim kodu `158022e` ile
  bayt-aynı —, entegre edilen tepe `88c8570` bunun üstünde yalnız doküman; doğrulamanın tamamı entegrasyondan ÖNCE
  tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi sırasında hiçbir test / mutasyon / A36 / Godot / derleme
  kapısı yeniden koşulmadı). **Hata (önceden var olan — eski açık madde (4); Koleksiyon basılı dokunuş + Android GERİ
  bayat bırakış sorunu KAPANDI — FIXED + MAIN by TASK/054):** Godot 4.6.3 basılı bir GUI düğmesini sentetik bırakış /
  gizleme / odak kaybı / iptal sırasıyla bitirebilir — düğme gizlenince (Android GERİ, sekme değişimi, detay kapanışı)
  ya da pencere odağı gidince motor ona sentetik bir bırakış yollar ve son girdi işlenmemişse (cihazda GERİ tuşunun
  kendisi) BaseButton bunu tıklama sayar; ACTION_CANCEL bırakışını da sayar, paylaşılan karartma kapanışı iptali ayırt
  etmez. Koleksiyon işleyicileri eylemin hâlâ geçerli, görünür Koleksiyon yüzeyinden ve sahip düğmenin gerçek, iptal
  edilmemiş bırakışından geldiğinin pozitif kanıtını istemiyordu. Düzeltmesiz `6a4a2b2`'de gerçek etkileşimler: basılı
  kart + GERİ → bayat detay eylemi; bayat VİTRİNE EKLE / VİTRİNDEN ÇIKAR → kayıt yazması; bayat MAĞAZAYA GİT / "+" →
  Mağaza'ya gezinme; bayat üst çubuk geri → çift gezinme; ACTION_CANCEL eylem üretebiliyor; bazı iptal edilen basışlar
  asılı kalıyordu (final suite tabanda 59 / 95 açık FAIL, 0 SCRIPT ERROR). **Düzeltme (üretim değişikliği yalnız
  `scripts/ui/collection_screen.gd`):** eylem, sahip düğmenin gördüğü gerçek, iptal edilmemiş bir bırakış ister;
  gizlenen / odağı kaybolan basılı kontrolün basışı güvenle biter; X / karartma ACTION_CANCEL'da eylem üretmez; GERİ /
  gizleme / gezinme sonrası bayat bırakış → 0 eylem; global girdi yutma, global GERİ engeli, keyfi zaman aşımı, ilgisiz
  Main / GameBoard / UI mimarisi yeniden yazımı YOK. **Doğrulama (entegrasyondan ÖNCE):** `collection_hold_back_test` 95
  / 95, 0 SCRIPT ERROR; koruma grubu 13 suite 1553 kontrol, hepsi yeşil, sahibin kaydı bayt-aynı; taban farkı: taban
  `6a4a2b2` 59 · ilk aday 16 · koruma yok 21 · gerçek-bırakış şartı yok 16 · gizlenmede basış bitirme yok 5 · karartma
  süzgeci yok 5 · odak kaybında basış bitirme yok 3 · tam düzeltme 0 FAIL; üretim mutasyonu 25 / 25 (açık FAIL, sha
  doğrulamalı geri koyma); inceleme: ilk adayda 4 salt-okunur ajan / 8 mercek + sertleştirilmiş adayda ek inceleme —
  BLOCKER 0, HIGH 0, ilgili MEDIUM'lar giderildi. **Önceden var olan `age_gate_test` tarih fikstürü hatası (yalnız test;
  TASK/054'ten BAĞIMSIZ):** ilk tam masaüstü kapısı (`158022e`) 207 / 209 ile açığa çıkardı; aynı 2 FAIL main `6a4a2b2`
  üretim koduyla yeniden üretildi. Kök neden: `_test_save_format()` sabit bir tarih kullanıyor; fikstürde görev bloğu
  olmadığı için `_migrate_missions()` gerçek takvimden görev dönemi açıyor, `missions.day_key` /
  `missions.week_start_day_key` yokluğu doğrulanan tarihle çakışabiliyordu — çakışma tek gün değil, 2026-10-05'i içeren
  hafta. Yalnız-test düzeltmesi `db5542f` (`tools/age_gate_test.gd`): mevcut `DailyRewards.clock_override` kancası;
  üretim yaş / GÜNLÜK ÖDÜLLER davranışı DEĞİŞMEDİ; negatif kontrol enjekte günün gerçekten kullanıldığını kanıtlar;
  hedefli 6 suite 768 kontrol, 0 FAIL, 0 SCRIPT ERROR, `age_gate_test` 210 / 210. **Son (kabul edilen) tam masaüstü
  kapısı — test adayı `db5542f`: 51 / 51 temiz, 6324 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı
  bayt-aynı**; entegre edilen tepe `88c8570` bu adayın üstünde yalnız doküman, üretim baytları aynı. **Samsung A36:
  GEÇTİ** (üretim adayı `158022e`; yalnız QA paketi): basılı kart + gerçek GERİ 5 / 5 → 0 bayat eylem; yeniden açılış +
  taze dokunuş tam 1 eylem; bayat vitrin / Mağaza eylemleri engellendi; hızlı GERİ korunuyor; gerçek ACTION_CANCEL
  engellendi; X / karartma iptali doğru, normal X / karartma dokunuşu korunuyor; 0 SCRIPT ERROR / çökme / ANR; QA
  kaldırıldı, üretim paketi hiç kurulmadı, owner uygulaması dokunulmadı, gezinme kipi / saat değişmedi. A36 tarih
  fikstürü sertleştirmesinden sonra yeniden KOŞULMADI — üretim baytları `158022e` ile aynı kaldı. Ayrıntı:
  PROJECT_STATUS §4.34. TASK/055 o tarihte başlamamıştı (sonra TAMAM, main'de — `e0c1a71`, yukarıda).
- **TASK/053 — Ayarlar / terminal sonuç sahipliği — TAMAM, main'de** (owner onayıyla ff-only `5b7a727 → 275c537`,
  2026-10-05; kapılardan geçen üretim / test adayı `be44ca4`, üstünde yalnız doküman; doğrulamanın tamamı entegrasyondan
  ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı). **Hata
  (önceden var olan — eski açık madde (3), FIXED + MAIN):** Ayarlar katman 13, sonuç katman 10 — ikisi
  birden görünürse Ayarlar üstte, karartması sonucun girdisini tutar. TASK/049'un terminal temizliği Ayarlar'ı bilerek
  dışarıda bırakıyordu (bitişte açık Ayarlar sonucun üstünde kalıyordu — Büyütücü dönüşümü / aynı karede merge menü
  dondurmasında da round'u bitirir) ve HUD dişlisi kesinleşen round'a bakmıyordu (RESULT_DELAY / geçiş reklamı molası
  içinde Ayarlar açılıyor, sonuç — ya da TASK/048'in ertelenen yeniden başlatmasının yeni round'u — onun altında
  açılıyordu); düzeltmesiz `5b7a727`'de deterministik yeniden üretildi (yeni suite'in o sürümü 57 / 116 FAIL, 0 SCRIPT
  ERROR). **Düzeltme (en küçük sahiplik düzeltmesi):** kabul edilen bitiş ön planın sahibi — TASK/049 / 050 terminal
  temizliği (normal + meydan okuma, gecikmeden ÖNCE) açık Ayarlar'ı da kendi kapanış yoluyla kapatır; `open_settings()`
  kesinleşen round'un board'u ekrandayken açmaz ve açılışı raporlar (bool); HUD dişlisi board'u yalnız pencere gerçekten
  açıldıysa dondurur; gizlenen Ayarlar'ın işleyicileri (ses / titreşim / Yaş bilgisi / gizlilik seçenekleri / politika)
  eylem üretmez — gizleme anındaki sentetik tıklama tercih yazmaz, pencere açmaz. Bitiş dışında Ayarlar, Profil dişlisi,
  Android GERİ ve kalıcılık AYNEN; RESULT_DELAY 0,8 sn, 300 ms yatışma ve TASK/048 nesil koruması değişmedi; Ayarlar
  global olarak kapatılmadı. **Kabul edilen kozmetik not (owner; engel değil, görev değil):** bitmiş board'da
  reddedilen dişli dokunuşu olağan dokunma geri bildirimini (ses / squish) yine verebilir — bitmiş board'daki diğer
  reddedilen kontrollerle (HUD geri) aynı. **Doğrulama (entegrasyondan ÖNCE):** yeni
  `settings_terminal_ownership_test` 129 / 129 (uyarlanan
  `round_finish_modal_test` 163 · `daily_challenge_terminal_modal_test` 178 — ikisi de eskiden "Ayarlar sonucun üstünde
  kalır"ı mevcut davranış olarak kilitliyordu); taban farkı (suite'in 116 kontrollü sürümü): taban 57 · yalnız temizlik
  27 · yalnız kapı 36 · pencere korumaları olmadan 7 · tam düzeltme 0 FAIL — her parça gerekli; odak grubu 4 / 4
  suite (672 kontrol, 0 FAIL, 0 SCRIPT ERROR); mutasyon 19 / 19 (açık FAIL, yalnız SCRIPT ERROR ile öldürme yok,
  bayt-aynı geri koyma); 4 salt-okunur inceleyici (8 mercek) BLOCKER / HIGH / MEDIUM 0 (LOW / NIT sertleştirmesi
  uygulandı); kontrollü tam masaüstü kapısı (`be44ca4`) 50 / 50 temiz — 6228 kontrol, 0 FAIL, 0 SCRIPT
  ERROR, bot 2 / 2, sahibin kaydı bayt-aynı; **Samsung A36:** GEÇTİ (2026-10-05; yalnız QA paketi, `be44ca4`
  APK'sı): round bitişinde açık Ayarlar kapandı ve sonuç tek başına açıldı (GUI ve gerçek adb dişli); terminal
  beklemede dişli — gerçek adb dokunuşu dahil — reddedildi; normal Ayarlar + GERİ + sonraki tahta dokunuşu aynen;
  meydan okuma terminal sahipliği (+20, iki QA günü), TASK/049 ve TASK/050 korunuyor; 0 SCRIPT ERROR / çökme / ANR,
  yabancı girdi yok; QA kaldırıldı, üretim paketi hiç kurulmadı, owner uygulaması (`com.example`) dokunulmadı,
  gezinme kipi ve saat değişmedi). Ayrıntı: PROJECT_STATUS §4.33.
- **TASK/052 — tam ekran mola kurtarma + gelir odaklı geçiş politikası — TAMAM, main'de** (owner onayıyla ff-only
  `1d2fb28 → c7e3ccc`, 2026-10-04; doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman
  eşitlemesi sırasında hiçbir kapı yeniden koşulmadı). **Hata (önceden var olan — eski açık madde (2)):** SDK'nın
  kapanış / hata geri çağrısı kaybolursa uygulamanın kendi tam ekran molası (geçiş molası / ödüllü talep) hiç
  bitmeyebiliyordu — sonuç açılmıyor, mola / GERİ açılmıyor, ertelenen değişim ve sonraki tüm reklamlar süreç boyunca
  ölüyordu; düzeltmesiz `1d2fb28`'de bayat tam ekran kilidi deterministik yeniden üretildi. **Düzeltme:** uygulamanın
  tam ekran molası token'lı bir kiraya bağlı — SDK kapanış / hata geri çağrıları yetkili kalır; gelmezse bayat uygulama
  molası yalnız örtülmeme kanıtıyla güvenle biter (gerçek öne dönüş + 3 sn, hiç örtülmeden 5 sn, kayıp öne dönüşte yeni
  dokunuş + 5 sn; örtülüyken süre işlemez; ödüllüde "gösterildi" sonrası süreye bağlı bırakma yok); geç / yinelenen geri
  çağrılar eski sayılır, ikinci kez işlenmez (tek sonuç, tek mola geri çağrısı, tek ödül); ödüllü kurtarma asla ödül
  uydurmaz (ödül yalnız SDK "ödül kazanıldı" ile), SDK reklamı uygulama tarafından kapatılmaz; Godot 4.6.3 Vulkan'ın
  sahte RESUMED'ı (Activity.onStart, reklam hâlâ üstteyken) öne dönüş sayılmaz — yalnız onResume'un FOCUS_IN kanıtı.
  **Zorunlu geçiş politikası (`AdPolicy`, ilk üretim varsayılanı):** yalnız kesinleşen NORMAL round'lar; önceki gerçek
  gösterimden bu yana en az 2 kesinleşen normal round VE en az 300 aktif sn; 60 sn genel tam ekran beklemesi; reklam
  zaten HAZIR olmalı — reklam beklenmez, hazır değilse sonuç hemen; meydan okumada geçiş reklamı yok; tutorial koruması
  aynen; tam ekran reklamlar üst üste binmez. Önceki politika: yalnız 900 aktif sn. **Ödüllü kotalar DEĞİŞMEDİ** (devam,
  refill, ödüllü sandık, +150 Hamur — mevcut sözleşmeler; ödüllü envanter artırılmadı). **App-open ERTELENDİ /
  uygulanmadı** (Ana Sayfa etkileşimli olmadan önce uygun bir yükleme / bekleme yüzeyi yok; onboarding / tutorial / rıza
  sırası aynen). **Banner / önyükleme:** uygulama duraklatılınca banner gizlenir / duraklatılır (aynı tek banner
  görünümü; uygulama tarafında hızlı yenileme döngüsü yok); yüklü tam ekran / ödüllü reklam 3300 sn'de tazelenir;
  kurtarılan bayat tam ekran nesnesi önbellekten düşer; atlanan uygun molalardan sonra önyükleme yeniden başlayabilir;
  yinelenen / eski geri çağrılar ve hatalar token'la süzülür. **Envanter farkı (deterministik sentetik koşu, 46 doğal
  mola):** uygun zorunlu geçiş fırsatı temel 4 → TASK/052 19 — toplam fırsat 4,75 kat, +15 mutlak, %375 göreli artış;
  yalnız UYGUN ENVANTER — gösterim, gelir, ARPDAU ya da para garantisi DEĞİL (ADS_SYSTEM §18.3). **Doğrulama
  (entegrasyondan ÖNCE):** odak — son aday `e16da5a`, hepsi 0 FAIL / 0 SCRIPT ERROR: fullscreen_break_recovery 117 ·
  ad_policy 54 · interstitial 62 · monetization 258 · daily_rewards 179 · result_delay_race 197 · round_finish_modal 164 ·
  start_level_touch_settle 126 · daily_challenge_flow 76 · daily_challenge_terminal_modal 178 · age_ad_routing 122 ·
  tutorial 205 · refill 119 · revive_refill_ui 266 · revive 120; mutasyon 47 / 47 uygulanabilir mutant açık FAIL
  kontrolleriyle öldü (yalnız SCRIPT ERROR ile öldürme yok, geri koymalar bayt-aynı); 8 inceleme merceği + sertleştirme
  takip incelemesi (tüm BLOCKER / HIGH giderildi; Vulkan sahte RESUMED HIGH'ı düzeltildi ve A36'da doğrulandı); kontrollü
  tam masaüstü kapısı (`e16da5a`) 49 / 49 temiz, 6100 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı
  bayt-aynı; **Samsung A36 kapısı GEÇTİ** (yalnız QA paketi, Google TEST / örnek kimlikler; telefonun gezinme kipi ve
  saati değişmedi): normal TEST geçiş reklamı; 2 round / 300 sn sıklık davranışı; meydan okumada geçiş reklamı yok;
  tutorial koruması; sahte ve gerçek TEST reklamıyla kayıp kapanış kurtarması; HOME / arka plan / FOCUS_IN kurtarması;
  kayıp öne dönüş + dokunuş kanıtı; FOCUS_IN'siz Vulkan RESUMED'da kira korundu; normal ödüllü; kazanılan ödül + kayıp
  kapanış; kayıp ödül + kayıp kapanış → sahte ödül sıfır; TASK/049 / TASK/050 / TASK/051 korunması; SCRIPT ERROR /
  çökme / ANR 0; QA kaldırıldı, üretim paketi hiç kurulmadı, owner uygulaması (`com.example`) dokunulmadı. Ayrıntı:
  docs/monetization/ADS_SYSTEM.md §18 / §19, PROJECT_STATUS §4.32.
- **TASK/051 — round başlangıcında dokunuş sahipliği (`_start_level` yatışması / çift dokunuş / basılı parmak) — TAMAM,
  main'de** (owner onayıyla ff-only `1293eb2 → 4bae821`, 2026-10-04; doğrulamanın tamamı entegrasyondan ÖNCE
  tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı). **Hata (önceden
  var olan — eski açık madde (1)):** "Yeniden Başlat" / TEKRAR / Harita düğümü / Sonsuz düğümüne hızlı ikinci dokunuş
  (basılı tutulsa da) yeni board'a parça bırakıyordu, yeni board'un HUD geri'sine düşerse mola açıyordu (`_start_level`
  mevcut 300 ms parmak yatışmasını kurmuyordu — meydan okuma başlangıcı kuruyor); ayrıca değişimden ÖNCE basılmış,
  canlı bir arayüz kontrolünün tutmadığı parmak (iki parmakla eski board'da / Harita arka planında / serbest bırakılan
  eski HUD düğmesinde; TASK/048 ertelenen yeniden başlatmada bitmiş board'da) yeni board'da kalkınca parça bırakıyordu
  (`GameBoard` bırakışın basışının kendisine ulaşıp ulaşmadığına bakmıyordu). Düzeltmesiz `1293eb2`'de gerçek üretim
  yollarıyla yeniden üretildi. **Düzeltme (`abe05c1`):** `Main._start_level()` mevcut kanonik `settle_touch_input()`'u
  yeni board ağaca eklendikten hemen sonra BİR kez kurar (meydan okuma başlangıcıyla aynı geçiş sahipliği sınırı);
  `GameBoard` dokunuş sahipliği board başına açıktır — sürükleme / bırakış yalnız basışı O board'a ulaşmış dizide
  işlenir, önceki board'dan / geçişten kalan dizi yok sayılır, sahiplik bırakış / iptal ya da aynı parmağın yeni
  basışıyla kapanır; yeni zamanlayıcı yok. Genel bir girdi debounce sistemi DEĞİL. **Kabul edilen davranış:**
  TOUCH_SETTLE_MSEC = 300 aynen (ikinci bir keyfî süre yok, ~600 ms'lik eklemeli pencere yok); bayat geçiş jesti → 0
  bırakış; pencere içinde başlayan ikinci dokunuş → board sahipliği / bırakış 0; board değişimini atlatan basılı parmak →
  0 bırakış; yatışmadan sonraki ilk geçerli bağımsız dokunuş → tam 1 bırakış; Yeniden Başlat → tam bir yeniden
  başlatma / bir yeni board; mola DEVAM ET `_start_level` yatışması KURMAZ; ACTION_CANCEL → 0 bırakış, iptalden sonraki
  geçerli dokunuş → 1. **Doğrulama (entegrasyondan ÖNCE):** yeni `start_level_touch_settle_test` (18 bölüm) 126/126,
  0 SCRIPT ERROR; düzeltmesiz `1293eb2`'de 90 OK / 36 FAIL (0 SCRIPT ERROR) — yalnız yatışmayla 10, yalnız sahiplikle
  27 FAIL kalıyor, iki parça da gerekli; TASK/048 korunması 197/197 (3/3 temiz); mutasyon 19/19 (hepsi açık FAIL
  kontrolleriyle; son mutasyon kaydında 0 SCRIPT ERROR; geri koymalar bayt-aynı); 6 mercekli inceleme BLOCKER / HIGH /
  MEDIUM 0; kontrollü kanonik tam masaüstü kapısı (üretim / test adayı `12ca7ba`) 46 / 46 temiz, 5926 kontrol, 0 hata,
  0 SCRIPT ERROR, bot 2/2, sahibin kaydı bayt-aynı; **Samsung A36 kapısı GEÇTİ** (yalnız QA paketi, Google TEST /
  örnek kimlikler; telefonun gezinme kipi ve saati değişmedi): Yeniden Başlat'ta basılı parmak, pencere içinde ikinci
  basış, board'lar arası ikinci parmak ve eski Büyütücü yuvası üstünde atlatan parmak → 0 bırakış; Yeniden Başlat çift
  dokunuşu ×3 → 0; pencereden sonraki 0,35 sn sınır dokunuşu tam 1 normal bırakış; sonuç TEKRAR (WIN / FAIL)
  korundu; Harita level düğümü ve Sonsuz çift dokunuşu → 0; Ana Sayfa OYNA korundu; soğuk açılış zamanlaması;
  ACTION_CANCEL; mola DEVAM ET; TASK/049 ve TASK/050 korunması; SCRIPT ERROR / çökme / ANR 0; QA kaldırıldı, üretim
  paketi hiç kurulmadı, `com.example` dokunulmadı. Ayrıntı: PROJECT_STATUS §4.31.
- **TASK/050 — meydan okuma bitişi pencere sahipliği — TAMAM, main'de** (owner onayıyla ff-only `c543cd1 → 8f9e259`,
  2026-10-03; doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi
  sırasında hiçbir kapı yeniden koşulmadı). **Hata (ÖNCEDEN VAR OLAN — TASK/049'un açık madde (7) gözlemi; TASK/049
  getirmedi):** fizik adımı iki aynı tier parçanın temasını kaydeder, raporu bir sonraki adımın başında gelir; arada
  girdi molayı açarsa (özel board dondurması) rapor donmuş parçalara yine ulaşır → ertelenmiş `_resolve_merge` hedef
  tier'ı yapar → `_finish(true)` → meydan okuma kendi işleyicisinde meşru biçimde kesinleşir; işleyici molayı
  kapatmadığından mola meydan okuma sonucunun üstünde kalıyor, girdisini tutuyordu (Android GERİ sonuç dalında
  yutuluyor, sonucun ANA SAYFA dokunuşu eski molaya gidiyordu). Düzeltmesiz `c543cd1`'de GERÇEK fizikle (dikiş yok)
  yeniden üretildi. **Kök neden:** TASK/049'un `Main._dismiss_terminal_gameplay_overlays()` temizliği yalnız normal
  `_on_round_finished`'daydı; `_on_challenge_round_finished` (TASK/047) yalnız devam teklifini kapatıyordu.
  **Düzeltme (tek çağrı + yorum, `43a528d`):** meydan okuma bitiş işleyicisi aynı paylaşılan temizliği çağırır —
  `_round_finalized` korumasından ve ödül / tamamlanma işleminden (`complete_daily_challenge`) SONRA, mevcut RESULT_DELAY
  beklemesine girmeden ÖNCE, eşzamanlı ve tek kez; ortak pencere temizliği, AYRI iş mantığı (genel bir pencere sistemi
  değil; temizlik gövdesi değişmedi). **Kabul edilen davranış:** o anki meydan okuma denemesinin kimliği belirleyici
  kalır (TASK/047 deneme jetonu); kabul edilen meydan okuma bitişi oyunun engelleyici pencerelerini kapatır — mola
  kapanır, menü duraklaması sahipliği bırakılır; temizlik Devam / Yeniden Başlat / Ana Sayfa tetiklemez, basılı /
  sentetik mola bırakışı eylem üretmez, bırakış sızdırmaz; sonuç zamanlaması (RESULT_DELAY 0,8 sn), ilk başarıda tam
  +20 Hamur, tamamlanan gün tam bir kez, başarıdan sonra yeniden oynama yok, deterministik parça dizisi, tekrar deneme
  kuralları, monoton kabul edilen gün ve bozuk saat davranışı aynen; XP / görev / başarım / yıldız / normal istatistik
  / bonus sandık merge payı / Sonsuz yalıtımı aynen; meydan okuma round bitişi geçiş reklamı SIFIR; TASK/048 savunması
  ve TASK/049 normal bitiş sahipliği aynen. Kayıp yolları açık molada kesinleşemez (taşma sayacı / hamle bitti kararı
  molayı denetler) — uydurulmadı, korunması sınandı. Ayarlar kapsam dışı (açık madde (3) *(→ TASK/053 ile düzeltildi —
  main'de `275c537`)*). **Doğrulama (entegrasyondan ÖNCE):** yeni `daily_challenge_terminal_modal_test` (19 bölüm;
  aynı kare penceresi GERÇEK fizikle) düzeltmesiz
  `c543cd1`'de 178 kontrolün 53'ü DÜŞTÜ; düzeltmeyle odak TASK/050 suite'i 178/178, TASK/048 suite'i 197/197, TASK/049
  suite'i 164/164 (kaynak sınırı "tam iki round bitiş işleyicisi" olarak güncellendi), etkilenen suite'ler 1082
  kontrol / 0 hata; mutasyon 16/16 (betik hatasıyla öldürme yok, bayt-aynı geri konuldu); 6 mercekli inceleme BLOCKER /
  HIGH 0 (tek MEDIUM test boşluğu — Ayarlar regresyonu — son kapılardan önce giderildi); kontrollü kanonik tam masaüstü
  kapısı (üretim adayı `537e8d8`) 45 / 45 temiz, 5800 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2, sahibin kaydı
  bayt-aynı; **Samsung A36 kapısı GEÇTİ** (yalnız QA paketi, Google TEST / örnek kimlikler; telefonun gezinme kipi ve
  saati değişmedi): HUD geri ve üretim Android GERİ yollarında meydan okuma bitiş işleyicisi temizliği RESULT_DELAY
  beklemesinden önce eşzamanlı çağırdı — Main'in işleyicisinden sonra aynı `round_finished` yayımına bağlı dinleyicinin
  bitiş anı görüntüsü mola=false, menü duraklaması=false, mola eylemi 0 gördü (harness'ın sonraki "PAUSE closed" satırı
  kare bazında yoklandığından FINISH satırından birkaç ms sonra görünür); eski mola sonucun gösterimine / girdi
  sahipliğine taşınmadı, sonuç ~0,8 sn sonra tek başına, gerçek ANA SAYFA çalıştı; +20 Hamur tam bir kez, tamamlanma
  kalıcı, yalıtım korundu; TEST geçiş reklamı hazır + uygunken meydan okumada sıfır geçiş reklamı denemesi; TASK/049
  normal bitiş davranışı ve uygun normal TEST geçiş reklamı yolu korundu; ACTION_CANCEL regresyonu geçti, gizli mola
  katmanı kalmadı; SCRIPT ERROR / çökme / ANR 0; QA kaldırıldı, üretim paketi hiç kurulmadı, `com.example`
  dokunulmadı. Ayrıntı: PROJECT_STATUS §4.30.
- **TASK/049 — round bitişi pencere sahipliği — TAMAM, main'de** (owner onayıyla ff-only `25860df → f6cd072`,
  2026-10-03; doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı — aşağıda; entegrasyon ve doküman eşitlemesi
  sırasında hiçbir kapı yeniden koşulmadı). **Hata:** Büyütücü dönüşümü (0,15 sn, board'a bağlı tween)
  molanın / stok 0 refill penceresinin özel board dondurmasında da tamamlandığından normal level round'u açık molanın
  (ya da refill'in) ALTINDA meşru biçimde bitiyor; RESULT_DELAY (0,8 sn) sonra sonuç — ya da geçerli geçiş reklamı,
  ardından sonuç — eski pencerenin ALTINA açılıyordu: Android GERİ yutuluyor, sonuç düğmelerine dokunuş eski molaya
  gidiyor, board menü duraklamasında kalıyordu. **Kök neden:** `GameBoard._finish` menü duraklamasını bırakmıyor,
  `Main._on_round_finished` kesinleşmede yalnız devam teklifini kapatıyordu. **Değişmez:** kabul edilen bitişte o
  round'un oyun içi engelleyici pencereleri sonuç / geçiş reklamı akışının üstünde kalmaz, girdi tutmaz (z-sırası
  değil, kapanış). **Düzeltme:** `Main._dismiss_terminal_gameplay_overlays()` — kesinleşmede, round'un ilerlemesi
  yazıldıktan sonra, 0,8 sn beklemeden önce eşzamanlı: mola `close_menu()` + refill `hide_refill()`, eylemsiz (Devam /
  Yeniden Başlat / Ana Menü / bırakış / güç / refill ödülü / satın alma YOK; açık bir ödüllü refill talebi iptal
  edilmez); `GameBoard._finish` menü duraklamasını da bırakır; kapalı `PauseMenu` hiçbir eylem yaymaz (üç düğme, X,
  karartma tek görünürlük kapısında — Godot'un gizlemede basılı düğmeye yolladığı sentetik bırakış tıklama
  sayılmasın). **Dahil:** mola + stok 0 refill penceresi. **Hariç:** Ayarlar (açık madde, bilinçli), TASK/047 meydan
  okuma işleyicisi (donuk), kayıp / Sonsuz (mola altında bitiş yolu yok). **TASK/048:** kodu aynen — mola artık
  kesinleşmeden sağ çıkmadığından gecikme / fırlatma aralığında round'u değiştiren dokunuş yolu kalmadı, nesil +
  erteleme savunma olarak duruyor; suite'i aynı üretim işleyicileri üzerinden uyarlandı (197/197). RESULT_DELAY 0,8 sn,
  ilerleme (bir kez), kayıt şeması, reklam politikası, tutorial, Sonsuz, TOUCH_SETTLE_MSEC aynen. **Doğrulama
  (entegrasyondan ÖNCE):** düzeltmesiz `25860df`'de yeni suite 121 kontrolün 48'i DÜŞTÜ; düzeltmeyle
  `round_finish_modal_test` 164/164, `result_delay_race_test` 197/197; mutasyon 37/37 (20 TASK/049 + 17 TASK/048);
  5 mercekli inceleme BLOCKER / HIGH / MEDIUM 0 (LOW'lar giderildi);
  tam masaüstü kapısı: aday `6d247c7` üç koşu × 44'te yalnız zamanlama hassas denetimler düştü (FAIL 5 / 2 / 1 —
  settings_input, gameplay_shell, progression_ui; yeniden koşuda geçti); **final kabul (2026-10-03, `db4564f`, kod
  değişmedi):** bu üç suite'in fark testi (aynı korumalı koşucu, ABBA sırası) aday 5 / 5 ve düzeltmesiz `25860df`
  5 / 5 temiz — aday tabandan kötü değil, yeni hata imzası yok; ardından kontrollü TEK kanonik koşu **44 / 44 temiz,
  5622 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2**, sahibin kaydı bayt-aynı → tam masaüstü kapısı TEMİZ; **Samsung
  A36 kapısı GEÇTİ** (yalnız QA paketi, Google TEST reklamları: mola bitişte kapandı, sonuç ~0,8 sn sonra tek başına;
  geçerli geçiş reklamı aynen, kapanışın ardından sonuç tam bir kez, mola geri gelmedi; TASK/048 savunması üretim
  işleyicisiyle; canlı round girdileri; refill; logcat SCRIPT ERROR / çökme / ANR 0; QA kaldırıldı, üretim paketi hiç
  kurulmadı, `com.example` dokunulmadı). Ayrı gözlem (ÖNCEDEN VAR OLAN / AYRI — düzeltmesiz `25860df` dosyalarıyla
  sondayla yeniden üretildi; TASK/049 getirmedi, düzeltmedi; TASK/047 donuk, değişmedi): aynı karede merge meydan
  okumayı molada bitirebilir, mola meydan okuma sonucunun üstünde kalır — açık madde (7) *(→ TASK/050 ile
  DÜZELTİLDİ — main'de `8f9e259`; yukarıda)*. Ayrıntı: PROJECT_STATUS §4.29.
- **TASK/048 — normal RESULT_DELAY eski sonuç yarışı koruması + geçiş reklamı fırlatma sahipliği — TAMAM,
  main'de** (owner onayıyla ff-only `848797a → b9ae345`, 2026-10-02). Entegrasyondan ÖNCE tamamlanan doğrulama: odak
  suite 196/196, mutasyon 17/17, tam masaüstü kapısı (43 / 43 suite, 5457 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2)
  ve hedefli Samsung A36 kapısı GEÇTİ (yalnız QA paketi; QA kaldırıldı, üretim paketi kurulmadı, `com.example`
  dokunulmadı); entegrasyon ve doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. Eski yarış: normal round
  kesinleşince sonuç ve doğal mola geçiş reklamı RESULT_DELAY (0,8 sn) sonra açılır; Büyütücü dönüşümü mola
  dondurmasında da tamamlandığından round açık molanın altında bitebiliyor, 0,8 sn içinde molanın "Yeniden
  Başlat" / "Ana Menüye Dön"ü (→ başka level / Sonsuz / meydan okuma) round'u değiştirince ESKİ sonuç ve geçiş
  reklamı yeni round'un, Ana Sayfa'nın ya da meydan okumanın üstüne açılıyordu (kök neden: gecikmeden sonra round
  sahipliği hiç denetlenmiyordu; `_present_result` yalnız "bir board var mı"ya bakıyordu). Düzeltme: Main'de
  yalnız bellekte `_round_generation` — her board değişiminin geçtiği `_clear_board`'da +1; normal kesinleşme
  nesli gecikmeden ÖNCE yakalar, gecikmeden sonra (geçiş reklamı denemesinden ÖNCE) ve `_present_result`'ta
  doğrular; eski devamlar sessizce düşer. RESULT_DELAY 0,8 sn, mola / GERİ / 300 ms yatışma, ACTION_CANCEL
  koruması, reklam politikası, kayıt şeması ve TASK/047 meydan okuma akışı AYNEN; meşru kesinleşen ilerleme
  (XP, görev, yıldız, sandık, teselli) bir kez yazılır, geri alınmaz / yinelenmez. **Son engel — geçiş reklamı
  fırlatma aralığı — KAPATILDI (2026-10-02):** sahiplik `try_show_interstitial`'dan önce yalnız BİR KEZ
  doğrulanıyordu; reklam SDK'ya verildikten sonra geri alınamaz (Google SDK'da iptal yok) — açılış aralığında molanın
  "Yeniden Başlat" / "Ana Menüye Dön"ü round'u hemen değiştirip eski reklamı yeni round'un / Harita'nın üstünde
  bırakıyordu. Düzeltme: reklamı isteyen round, yönetici molayı bitirene dek (kapanış / gösterim hatası; SDK susarsa
  mevcut onay zaman aşımı / öne dönüş payı) ekranın sahibi kalır — molanın round değiştiren eylemleri ertelenir, mola
  bitince eski sonucun YERİNE çalışır. Önce yeniden üretildi (8 hata), düzeltmeyle 196/196, mutasyon 17/17, tam
  masaüstü kapısı 43 koşu / 5457 kontrol / 0 hata / 0 SCRIPT ERROR / bot 2/2, hedefli A36 kapısı GEÇTİ (yalnız QA
  paketi; açılış aralığında mola dokunuşu: reklam isteyen round'un üstünde açıldı, değişim yalnız kapanıştan sonra,
  eski sonuç yok; meydan okuma denemesi sıfır). **Garanti sınırı:** SDK tam ekran gösterimi geri dönülmez
  biçimde kabul ettikten sonra Google Mobile Ads iptal / kapatma API'si sunmaz — uygulama round sahipliğini son
  uygulama-denetimli (gösterim öncesi) sınıra dek ve mola boyunca korur, bir SDK sözleşme ihlalinin ötesini değil
  (SDK yönetici vazgeçtikten SONRA reklamı yine açarsa geç reklam o anki durumu örtebilir); eski uygulama tarafı
  sonuç / geri çağrılar yine bastırılır. Ayrıntı: PROJECT_STATUS §4.28.
- **TASK/047 — Günlük Merge Challenge V1 (oyuncuya "MEYDAN OKUMA") — TAMAM, main'de** (owner onayıyla
  ff-only `6d3dbca → aa6f867`, 2026-10-02). Entegrasyondan ÖNCE tamamlanan doğrulama: masaüstü doğrulama +
  çekişmeli inceleme + mutasyon + görsel kapı; monoton gün düzeltmesinden sonra tam masaüstü kapısı (42
  koşu, 5261 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2); Samsung A36 yerel kapısı GEÇTİ (yalnız QA paketi,
  bulgu yok); son engel (monoton kabul edilen gün) KAPATILDI — main'de — ve hedefli monoton gün A36 kapısı
  13/13 GEÇTİ (2026-10-02). İsteğe bağlı günlük mod: hedef tier'ı sınırlı GERÇEK bırakışla
  oluştur, süre yok. KİLİTLİ haftalık tablo (Pzt T5·600·18 · Sal T5·480·16 · Çar T6·600·38 · Per
  T5·420·15 · Cum T6·540·36 · Cmt T6·480·32 · Paz T6·420·30; yükseklik 400); gün = görevlerin kabul
  edilen günü (ayrı saat yok, tamamlanma günü taban) ve **monoton** — meydan okuma kabul ettiği günü
  mevcut `DailyRewards.observe_day()` ile kayda işler, saat geri alınınca eski bir meydan okuma
  gösterilmez / başlatılmaz (son engel 2026-10-02'de kapatıldı, `f8c8ffb`); parça dizisi SHA-256 `sm-dc-v1` torbası
  (global RNG'ye dokunmaz; 2026-10-01 vektörü kilitli); bütçe yalnız gerçek bırakış (iptal 0), son
  bırakıştan sonra yatışma (son parça indikten 1,5 sn merge'siz / son bırakıştan 5,0 sn tavan); güç /
  devam / XP / görev / başarım / bonus sandık / yıldız / level / istatistik / sonsuz / geçiş reklamı
  denemesi YOK (ayrı round-sonu
  işleyicisi — P1 yalıtım); ilk başarı **+20 Hamur** tek kayıt yazmasında (`daily_challenge
  {version, completed_day_key}`), günde bir kez, tekrar oynanmaz; deneme başladığı güne aittir.
  Ana Sayfa'da GÖREVLER'in altında MEYDAN OKUMA pill'i + pencere; HUD BUGÜN / HAMLE; kendi sonuç
  kopyası. Ayrıntı: GAME_DESIGN §5.11, UI_VISUAL_SYSTEM §26, PROJECT_STATUS §4.27.
- **TASK/046.2 — ACTION_CANCEL bırakma koruması — TAMAM, main'de** (masaüstü + Samsung A36 yerel
  kapısı GEÇTİ 2026-10-01; owner onayıyla ff-only `afc10be → 6d3dbca`). Önceki davranış: Android ACTION_CANCEL
  (ör. bir sistem hareketi dokunuşu devralınca) Godot'a `pressed == false` + `canceled == true`
  dokunuş olarak gelir; GameBoard'un normal dokunuş yolu bunu geçerli bırakış sayıp bekleyen parçayı
  düşürüyordu. Düzeltme yalnız `GameBoard._unhandled_input`: iptal edilen bırakış `_drop()`'a ulaşmaz
  (`elif not touch.canceled`) — parça / tier / torba / ses / bekleme / kayıt etkisi yok, sonraki
  bağımsız dokunuş hemen normal; zamanlayıcı / ek yatışma yok; `_drop()`, `DROP_COOLDOWN`, Main'in
  300 ms yatışması ve hedefli güçler aynen. Yeni `gameplay_input_cancel_test` (53 kontrol; temelde 18
  hata, düzeltmeyle 53/53, mutasyonlar yakalandı); tam masaüstü kapısı 37 koşu 4863 kontrol 0 hata /
  0 SCRIPT ERROR; A36'da gerçek ACTION_CANCEL 0 drop (seviye /
  sonsuz / tutorial), sentetik iptal, sürükle + iptal, Bomba / Büyütücü, Ayarlar GERİ 3/3. TASK/047'nin
  önkoşulu. Ayrıntı: PROJECT_STATUS §4.26.
- **TASK/046.1 — yaş ekranı 13+ UX yeniden tasarımı — TAMAM, main'de** (2026-09-30; masaüstü
  doğrulama + Samsung A36 yerel kapısı GEÇTİ — tek gerçek bulgu yalnız Android'de: dışa aktarılmış
  derlemede yaş panelinin opak zemini boyut 0'dı (Ana Sayfa görünüyordu), `98d209e` tam ekran
  zemini açıkça kuruyor; son A36 sonucu GEÇTİ). Güncel yaş davranışı: kullanıcıya görünen doğum
  tarihi seçicisi (GÜN / AY / YIL + seçim ızgarası) yalnız geçerli **13+** tarihleri sunar; eski tuş
  takımı ve 13 altı kısıt / ÇIKIŞ ekranı **emekli**; zorunlu kipte Android geri uygulamadan çıkmaz;
  eski `UNDER_13` kaydı → UNKNOWN + yeniden sorma (asla kendiliğinden UNDER_13 → TEEN yok,
  ilerleme durur); TEEN → TFAT TEEN + T; ADULT → UNSPECIFIED + MA; UNKNOWN → UMP / SDK / reklam
  YOK; ham doğum tarihi yine saklanmaz; 18 yaşında soğuk açılışta TEEN → ADULT geçişi aynen;
  Ayarlar → Yaş bilgisi aynı yeniden giriş arayüzünü kullanır; yaş arayüzü açıkken banner gizli;
  Play Age Signals reklam yönlendirmesinde KULLANILMAZ. **AÇIK uyum riski:** yalnız 13+
  seçilebilen tarih, Play nötr yaş ekranı rehberiyle çelişebilir — owner açıkça "Build as
  specified" seçti; uyumlu / onaylı / hukuken güvenli DENMEZ, owner / hukuk / release kalemi
  olarak AÇIK ([AGE_BAND_ROUTING §0.1 / §9.10](docs/monetization/AGE_BAND_ROUTING.md); aşağıda
  release engeli 3c). Ayrıntı: PROJECT_STATUS §4.25.
- **Önceki entegrasyonlar:** 2026-09-29: **TASK/045.2 owner onayıyla ff-only main'e
  alındı** (`task/045-2-settings-back-input-focus`: `c990b63` + `a32ee2d`; `e474fb3 → a32ee2d`,
  merge commit yok, ağaç eşit — Samsung A36'da doğrulanmış ağaç); üstünde yalnız bu durum
  doküman commit'i. Aynı gün önce **TASK/045.1** ff-only (`task/045-1-persistence-input-hardening`:
  `aac0895` + `8957f6f` + `427c18c` + `2cf0dfc` + `947dda5` + `9c2b56e` + `b6c17dd` +
  `5b1f952` A36 kapısı düzeltmesi; `017f2dc → 5b1f952`, durum commit'i `e474fb3`).
  2026-09-28: **TASK/045** ff-only
  (`115252c → d4c8548`, durum commit'i `017f2dc`), önce **TASK/044** ff-only
  (`327dd60 → 239f2e7`, durum commit'i `115252c`); 2026-09-27: **TASK/043** ff-only
  (`249a6e1 → 753503a`, durum commit'i `327dd60`), `task/042-gma25-production` (`83b86a9`
  kod + `3d15402` doküman / A36 kapısı kaydı; `cbdcb8f → 3d15402`),
  `task/041-fix-request-configuration` (`7e1e378` + `d32a4d3`, durum commit'i `cbdcb8f`) ve
  `task/040-global-teen-compliance` (`025214a` + `e152986`, durum commit'i `ee01841`) — hepsi
  owner onayıyla, merge commit yok. `task/014`…`task/046-1` dallarının hepsi main'de
  (referans için duruyor).
  Main'e bilerek girmeyen iki dal: `task/m8.6-03-home` (reddedildi, asla
  birleştirilmez) ve `task/ui-layerlab-style-spike` (seçilen parçaları
  M8.6-01'de promote edildi).
- **TASK/044 Player Meta V1 — TAMAM, main'de** (`task/044-player-meta-v1`, başlangıç main
  `327dd60`; **Samsung A36 yerel kapısı GEÇTİ 2026-09-28** — iki bulgu giderildi: ekran /
  pencere geçişinde hızlı çift dokunuş sıçraması ve günlük reveal'de "Yeni Squishy"
  tekrarı; owner onayıyla ff-only main'e alındı `327dd60 → 239f2e7`, 2026-09-28). Owner kararı:
  **gameplay skinleri EMEKLİ** — parçalar her zaman kanonik tier sprite'ı; eski
  `equipped_skin` yalnız göçte okunur (sahip olunan katalog parçasıysa vitrinin ilk
  yuvasına), sahiplik (`unlocked_skins`) aynen. **Koleksiyon V1** (albüm + parça
  detayı: VİTRİNE EKLE / VİTRİNDEN ÇIKAR / AVATAR YAP / MAĞAZAYA GİT; dolu vitrinde
  açık değiştirme adımı), **Profil** (Ana Sayfa üst-sol avatar; "Oyuncu" adı; 3 yuva
  vitrin; kanonik istatistikler + iki yeni sayaç `total_rounds_played` /
  `highest_tier_created`; salt okunur güç stoğu; koleksiyon ilerlemesi), **Ayarlar
  Profil'in dişli çarkında** (tek SettingsPanel; oyun içi HUD ayarları aynen). Profil
  banner yüzeyi değil. Ekonomi, sandık oranları, fiyatlar, reklam sözleşmesi, TASK/043
  yaş yönlendirmesi, fizik / merge DEĞİŞMEDİ. ~~XP / seviye / başarım / görev YOK
  (TASK/045–047)~~ → XP / seviye / başarım / unvan TASK/045 ile geldi (aşağıda); görev YOK
  (TASK/046–047) *(TASK/046 günlük / haftalık görevler main'de — aşağıda; TASK/047 günlük meydan okuma main'de)*. Ayrıntı: GAME_DESIGN §5.3 / §5.8, UI_VISUAL_SYSTEM §17 / §22.
- **TASK/045 Player Progression V1 — TAMAM, main'de** (`task/045-player-level-achievements`,
  başlangıç main `115252c`; **Samsung A36 yerel kapısı GEÇTİ 2026-09-28** — yalnız QA paketi,
  bulgu yok, düzeltme commit'i yok; owner onayıyla ff-only main'e alındı `115252c → d4c8548`,
  2026-09-28). Yerel
  Oyuncu Seviyesi: tek gerçek kümülatif `player_xp`, seviye türetilir (gereksinim
  `min(400, 60 + 20·(L−1))`, seviye tavanı yok); XP yalnız round kesin bitince (+1 /
  merge, +20 sabit level bitişi, +10 / YENİ yıldız), mevcut round kaydında, round başına
  tek sefer (yinelenen kesinleştirme korumalı). Eski kayıt: bootstrap = merge + 10·yıldız
  + 20·tamamlanan level (bellekte, bir kez, kutlamasız). 12 başarım (merge / yıldız /
  level / koleksiyon; monoton, geriye dönük sessiz) + 9 unvan (varsayılan Birleştirici;
  otomatik seçim yok). Profil: unvan + LV rozeti + XP rayı, BAŞARIMLAR özeti, Profil'e ait
  Başarımlar / Unvanlar pencereleri (banner yok, Android geri kapatır); sonuç ekranında
  kompakt "+XP / SEVİYE ATLADIN! / Başarım açıldı" şeridi. Ekonomi, reklam sözleşmesi,
  TASK/043, gameplay DEĞİŞMEDİ; başarım ekonomik ödül VERMEZ. Hesap / takma ad / backend /
  skor tablosu YOK. Ayrıntı: GAME_DESIGN §5.9, UI_VISUAL_SYSTEM §23, PROJECT_STATUS §4.21.
- **TASK/045.1 Kalıcılık ve girdi sağlamlaştırması — TAMAM, main'de**
  (`task/045-1-persistence-input-hardening`, başlangıç main `017f2dc`; **Samsung A36 yerel
  kapısı GEÇTİ 2026-09-29** — yalnız QA paketi, iki kurtarma bulgusu `5b1f952` ile giderildi;
  owner onayıyla ff-only main'e alındı `017f2dc → 5b1f952`, 2026-09-29; TASK/045'in üç
  kararlılık takibi). (A) **Çökmeye dayanıklı kayıt:**
  `save_game()` kanonik dosyayı artık yerinde kesip yazmıyor — `SaveFile` işlemi (yük bellekte
  doğrulanır → aynı klasörde `.tmp` + bayt bayt geri okuma → eski kayıt `.bak`'a taşınır ve
  **bir önceki kayıt olarak kalır** → `.tmp` kanonik ada taşınır; hiçbir adım
  üzerine-atomik-yeniden-adlandırmaya güvenmez); başarısız kayıt `false` döner, önceki kayıt
  korunur, içerik loglanmaz. Açılışta deterministik kurtarma: geçerli kanonik kazanır; kanonik
  yok / bozuksa geçerli `.tmp`, sonra (kanonik ad doluyken ya da `.tmp` izi varken) `.bak`;
  bilerek silinmiş kayıt temiz başlangıçtır. Yol, JSON şeması ve biçim aynı; göç yok. `.bak`'tan
  kurtarılan kayıtta yaş bandı `UNKNOWN`'a düşer (TASK/043 fail-closed; kanonik ad kopyayla geri
  kurulduysa hemen kalıcılaşır — A36 kapısı), ADULT olunca `.bak` da atılır. (B) **Güç hedefleme bırakışı:** Bomba / Büyütücü hedef dokunuşunun bırakışı artık
  bekleyen parçayı düşürmüyor (hedefleme modunda basılan dokunuşun tamamı hedeflemenin; durum
  tabanlı, zamanlayıcı yok). (C) **Koleksiyon detayı günlük pencere kapısında:** otomatik
  günlük pencere detayın üstüne açılmaz, "due" kalır, sonraki güvenli fırsatta açılır.
  Gameplay / ekonomi / XP / reklam sözleşmesi / yaş yönlendirmesi DEĞİŞMEDİ. Ayrıntı:
  PROJECT_STATUS §4.22.
- **TASK/045.2 Ayarlar geri girdi odağı — TAMAM, main'de**
  (`task/045-2-settings-back-input-focus`, başlangıç main `e474fb3`; bulut kapısı geçti;
  **Samsung A36 yerel kapısı GEÇTİ 2026-09-29** — yalnız QA paketi, bulgu yok, düzeltme
  commit'i yok: dişli → GERİ → ilk tahta dokunuşu 5/5 (+2) tek drop, düzeltmesiz temel APK aynı
  sürücüyle 2/2 eski hatayı gösterdi; owner onayıyla ff-only main'e alındı `e474fb3 → a32ee2d`,
  2026-09-29). Hata: oyun içi dişli →
  Ayarlar → Android geri ile kapatınca ilk tahta dokunuşunun bırakışı kayboluyordu (A36 3/3;
  KAPAT / karartma sorunsuz). **Kök neden (bulutta deterministik yeniden üretildi, Godot 4.6.3
  kaynağıyla doğrulandı):** dişlinin `pressed`'i dokunuştan öykünen fare bırakışında gelip 300 ms
  yatışmayı başlatıyor; Godot aynı dokunuşun ScreenTouch bırakışını hemen ARDINDAN dağıtıyor ve
  eski `Main._input` onu da yutuyordu → Viewport'un parmak odağı (`touch_focus[0]`) dişlide
  kalıyordu; dokunuşsuz geri kapanışından sonra ilk tahta basışı hiçbir kontrole değmediği için
  odağı ezmiyor, aynı parmağın sürüklemesi + bırakışı dişliye gidiyordu (KAPAT / karartma
  dokunuşu odağı yeni basışla eziyordu). **Düzeltme (yalnız `Main._input`):** yatışma DİZİ
  bazında — pencerede BAŞLAYAN parmak dizisi (basış + sürükleme + bırakış, bırakış pencereden
  sonra gelse de) tamamen yutulur, pencereden ÖNCE başlamış dizi hiç bölünmez; aynı parmağın
  yeni basışı yutulan eski diziyi kapatır (takılı bastırma yok). **300 ms aynen**, yeni
  zamanlayıcı / bekleme yok; TASK/044–045 çift dokunuş korumaları aynen. Gameplay / ekonomi /
  ilerleme / kayıt / reklam / yaş yönlendirmesi DEĞİŞMEDİ. Ayrıntı: PROJECT_STATUS §4.23.
- **TASK/046 Günlük / Haftalık Görevler V1 — TAMAM, main'de**
  (`task/046-daily-weekly-missions`, başlangıç main `56106ef`; masaüstü doğrulama + inceleme /
  mutasyon / görsel kapı + Samsung A36 yerel kapısı GEÇTİ; TASK/046.1 ile birlikte owner onayıyla
  ff-only main'e alındı `56106ef → b90bc3c`, 2026-09-30). Yerel / çevrimdışı 6 KİLİTLİ görev: günlük `daily_merges`
  15 merge · `daily_rounds` 2 tur · `daily_clear` 1 level (+10 Hamur her biri), haftalık
  `weekly_merges` 120 · `weekly_rounds` 12 · `weekly_clears` 5 (+40 her biri) — **haftada en
  fazla 330 Hamur**. İlerleme YALNIZ kesin biten round'dan (TASK/045 XP'siyle aynı gerçek merge
  sayısı; kayıp merge + tur sayar; level yalnız sabit level başarıyla — tekrar dahil, sonsuz /
  kayıp değil; terk / yeniden başlatma / yarım round / Büyütücü / tutorial tamamlanması 0). Ödül
  OTOMATİK (talep butonu yok), dönem başına görev başına bir kez, round kaydının TEK yazmasında;
  XP / sandık / parça / güç / başarım / unvan / reklam YOK. Gün = GÜNLÜK ÖDÜLLER'in kabul
  edilen günü (ayrı saat yok), dönem asla geri gitmez; hafta pazartesi başlar. Yeni seri YOK.
  Kayıt: tek sürümlü `missions` (göç = taze dönem, geriye dönük ilerleme / Hamur yok); SaveFile
  işlemi aynen. Ana Sayfa'da tek GÖREVLER girişi (N/6, Günlük ile Mağaza arası), Main'e ait
  GÖREVLER penceresi (GÜNLÜK / HAFTALIK, 3'er kart), sonuç ekranında kompakt "GÖREV TAMAMLANDI ·
  +10 HAMUR" rozeti. Gameplay / XP eğrisi / başarımlar / fiyatlar / günlük ödüller / reklam
  sözleşmesi / TASK/043 DEĞİŞMEDİ. Ayrıntı: GAME_DESIGN §5.10, UI_VISUAL_SYSTEM §24,
  PROJECT_STATUS §4.24.
- **M0–M8 tamamlandı.** Oyun uçtan uca oynanabilir: 10 level + sonsuz mod,
  sandık/koleksiyon/mağaza, günlük ödül, Home hub + `ScreenTopBar` gezinmesi
  (M8.5'in 4 sekmeli alt çubuğu M8.6-06'da kalktı), owner'ın görsel
  asset'leri entegre.
- **M8.5–M8.10 tamamlandı** — release/product stabilization (production UI
  yeniden inşası, final skin sanatı, gameplay cilası, production ses +
  titreşim, AdMob TEST-reklam monetizasyonu + günlük ödüller) ve ilk açılış
  onboarding'i (M8.10 tutorial + ilk gün kuralı). Cihaz kapısı gerektiren her
  iş Samsung A36'da geçti; hepsi main'de.
- **M9-01 production release hazırlığı (kod tarafı) tamamlandı** — yamalı
  godot-admob v6.0 AAR (UMP `canRequestAds` / gizlilik seçenekleri / #120),
  reklam kimliğini build türü seçer (debug = yalnız Google test; release =
  gerçek kimlikler, eksikse fail-closed), `[Audience]` dikişi, release kapısı +
  pipeline (`tools/release/`), tek sürüm kaynağı (project.godot `[squishy]`).
- **M9-01.1 Samsung A36 UMP / gizlilik cihaz kapısı GEÇTİ** (2026-09-23,
  runtime değişmedi): EEA / NOT_EEA / gizlilik seçenekleri formu gerçek
  cihazda (PRIVACY_CONSENT §7). M9-01 + M9-01.1 main'e ff-only alındı
  (2026-09-24, A36 doğrulanmış ağaç `2fd8a72`).
- **`task/037` shell_shots bakım düzeltmesi tamamlandı** — `ef1053f`, yalnız
  dev harness (`tools/shell_shots.gd`), main'e ff-only (2026-09-24).
- **Runtime DONDURULDU:** gameplay (M8.7-02), ses/titreşim (M8.8-02),
  TEST-reklam monetizasyonu (M8.9-01/02), ilk açılış (M8.10), rıza/release
  kodu (M9-01/01.1). Gerçek bir blokaj çıkmadıkça açılmaz; cila için açılmaz.
  *(TASK/042, main'de: yalnız SDK başlatma sırası / istek yapılandırması doğrulaması +
  `sdk_refused` + yaş işlemi kilidi değişti; kullanıcıya görünen reklam sözleşmesi aynı.)*
  *(TASK/043, main'de: monetizasyonun AÇILMA koşulu değişti — yaş bandı; reklam
  yüzeyleri, kotalar, geçiş reklamı zamanlaması, ekonomi ve reklamsız tutorial AYNI.)*
  *(TASK/052, main'de 2026-10-04: TEST-reklam monetizasyonu gerçek bir blokaj — hiç bitmeyen
  tam ekran molası — ve owner brifiyle açıldı: token'lı tam ekran kirası + geçiş reklamı
  zamanlaması `AdPolicy` 2 kesinleşen normal round + 300 aktif sn (önce 900 sn); reklam
  yüzeyleri, ödüllü kotalar, ekonomi ve reklamsız tutorial AYNI; app-open eklenmedi.)*
  *(TASK/044, main'de: meta / kabuk UI — Koleksiyon, Profil, Ana Sayfa avatarı — ve
  gameplay skin katmanının kaldırılması; fizik, merge, skor, ekonomi, reklam
  sözleşmesi AYNI.)*
  *(TASK/045, main'de: yerel oyuncu ilerlemesi — XP / seviye / başarım / unvan, Profil
  pencereleri, sonuç ekranı XP şeridi; fizik, merge, skor, ekonomi, reklam sözleşmesi,
  TASK/043 yaş yönlendirmesi AYNI.)*
  *(TASK/045.1, main'de: kayıt dosyası işlemi — çökmeye dayanıklı `SaveFile` + deterministik
  kurtarma —, güç hedefleme dokunuşunun bırakışı, Koleksiyon detayı günlük pencere kapısı;
  fizik, merge, skor, ekonomi, XP, reklam sözleşmesi, TASK/043 yaş yönlendirmesi AYNI.)*
  *(TASK/045.2, main'de: yalnız `Main._input` — geçiş sonrası 300 ms parmak yatışması dizi
  bazında (oyun içi Ayarlar → GERİ sonrası ilk tahta dokunuşu); süre aynen, yeni zamanlayıcı
  yok; fizik, merge, skor, ekonomi, XP, kayıt, reklam sözleşmesi, TASK/043 yaş yönlendirmesi
  AYNI.)*
  *(TASK/046, main'de: günlük / haftalık görevler — tek yeni ekonomi kaynağı otomatik görev
  Hamur'u (haftada ≤ 330); kayıt şemasına sürümlü `missions` eklendi (kayıt işlemi aynı); Ana
  Sayfa'ya tek GÖREVLER girişi + pencere, sonuç ekranında görev rozeti. Fizik, merge, skor, XP,
  başarımlar, fiyatlar, sandık oranları, günlük ödüller, reklam sözleşmesi, TASK/043 AYNI.)*
  *(TASK/046.1, main'de: yaş ekranı arayüzü — yalnız 13+ seçici, kısıt ekranı emekli, eski
  UNDER_13 yeniden sorulur, yaş arayüzü açıkken banner gizli; TEEN / ADULT yönlendirmesi, TFCD /
  TFUA, GMA / UMP, ekonomi, görevler, XP AYNI.)*
  *(TASK/046.2, main'de: yalnız `GameBoard._unhandled_input` — iptal edilen dokunuş parça düşürmez.)*
  *(TASK/047, main'de: ayrı isteğe bağlı MEYDAN OKUMA modu — GameBoard'a varsayılan KAPALI dikiş
  (bütçe / yatışma / güç ve devam kapalı), Main'e açık round türü + ayrı round-sonu işleyicisi,
  kayda sürümlü `daily_challenge` bloğu (tek ekonomi etkisi ilk başarının +20 Hamur'u). Normal
  level / sonsuz / tutorial, fizik, merge, skor, DropBag, XP, görevler, başarımlar, fiyatlar,
  sandıklar, günlük ödüller, reklam sözleşmesi, TASK/043 / 046.1 AYNI.)*
- **Kalıcı paket kimliği KİLİTLENDİ (owner kararı, 2026-09-24):** üretim / Play
  = `com.obappstudio.squishymerge` (project.godot `squishy/release/android_package_id`
  + yerel release presetleri); QA / test = `com.obappstudio.squishymerge.qa` (debug
  TEST-reklam APK'sı + cihaz harness'ları) — üretimle çakışmaz. Release kapısı
  `.qa` kimliğini release'te reddeder; eski geçici `com.example.squishymerge`
  kaldırıldı. Runtime'da paket kimliği okunmaz (gameplay değişmedi).
- **Ürün kitlesi KARARI (owner, 2026-09-25 — FİNAL, KAPALI):** 13+ genel kitle,
  13 yaş altı için tasarlanmadı ve pazarlanmaz. Play hedef yaş grupları
  **13–15 · 16–17 · 18+** (5 ve altı / 6–8 / 9–12 SEÇİLMEZ); `android_export.cfg
  [Audience] decision = general_13_plus`. TFCD / TFUA (`unspecified`) ve en
  yüksek reklam derecesi (G) DEĞİŞMEDİ — reklam istekleri aynı; yaş ekranı,
  çocuğa yönelik reklam mantığı, Families yeniden tasarımı YOK; runtime kodu
  değişmedi. *(TASK/043, main'de — nötr doğum tarihi ekranı + yaş bandı reklam
  yönlendirmesi; en yüksek derece artık yaş bandından (TEEN T, yetişkin MA), sabit
  `max_ad_content_rating` anahtarı kaldırıldı; TFCD / TFUA `unspecified` kaldı. Families
  yeniden tasarımı yine YOK.)* Bu "Families hiçbir yerde uygulanmaz" demek DEĞİL: Google'a göre
  13–15 / 16–17 bazı yerlerde çocuk sayılabilir; dağıtılan bölgelere göre
  Families / çocuk gizliliği / reklam yükümlülükleri değerlendirilir. Karar
  yerel rıza / reklam kurallarını geçersiz kılmaz
  ([AUDIENCE_DECISION §0](docs/monetization/AUDIENCE_DECISION.md)).
- **13–17 genç reklam işlemi stratejisi: KAPALI; yargı bölgesi / içerik derecesi uyumu: AÇIK** (üretim yayınından
  önce; ürün kitlesinden AYRI; kapıda OWNER `UYUM:` satırı,
  `teen_ad_treatment_resolved=true`). TFAT `TEEN` artık TASK/042 ile üretim
  eklentisinde **teknik olarak mevcut** (GMA 25.3.0; main'de), ama üretim herkes için
  `UNSPECIFIED` gönderir — `unspecified` TEEN demek değil — ve **TASK/043 ile yaş bandı
  yönlendirmesi UYGULANDI**. Stratejiler belgelendi
  ([GLOBAL_TEEN_AD_TREATMENT §D–§G](docs/monetization/GLOBAL_TEEN_AD_TREATMENT.md)).
  **Owner yönü (2026-09-27, TASK/042 görev tanımı):** TASK/043 owner onaylı, gelir odaklı
  yaş bandı yönlendirmesini uygulayacak — 13–17 → TEEN; 18+ → olağan rıza denetimli
  yetişkin yolu (UNSPECIFIED). **TASK/043 UYGULANDI ve main'de**
  (aşağıda); bu yön OWNER `UYUM:` engelini kendiliğinden KAPATMAZ (uyum / hukuki
  belirleme owner'da).
  **Dağıtım: dünya geneli (owner kararı).**
- **TASK/043 nötr yaş ekranı + yaş bandı reklam yönlendirmesi: TAMAM, main'de**
  (`task/043-age-band-routing`, 2026-09-27; **Samsung A36 kapısı GEÇTİ — vakalar A–F**, owner
  stratejisi kaydedildi; owner onayıyla main'e ff-only alındı). Tutorial ve tutorial kaynaklı Level 1 reklamsız bittikten sonra İLK güvenli
  kabukta (eski kayıtta açılıştaki Ana Sayfa) nötr doğum tarihi ekranı (gün / ay / yıl,
  ön seçim yok, eşik / reklam ipucu yok, Türkçe, oyun stili); tarih yalnız cihazda
  doğrulanıp sınıflandırılır, **ham doğum tarihi saklanmaz / gönderilmez / loglanmaz**
  — kayıtta yalnız `age_ad_band` + `next_age_transition_date`. Yönlendirme: **13–17 →
  TFAT TEEN + en yüksek derece T; 18+ → UNSPECIFIED + MA; 13 altı → reklam SDK'sı / UMP /
  reklam YOK + nötr kısıt ekranı (ilerleme silinmez); bilinmeyen / bozuk → reklam SDK'sı /
  UMP / reklam YOK (fail-closed)**. Sıra: yaş → bant → TFAT → derece → istek
  yapılandırması + geri okuma → UMP → `MobileAds.initialize` → yüklemeler (TASK/042
  kilidi korunur). Ayarlar'da "Yaş bilgisi"; SDK başka rotayla yapılandırıldıysa oturumun
  geri kalanı reklamsız, yeni bant sonraki soğuk açılışta. 18. yaş günü (ve 13 altı →
  TEEN) soğuk açılışta SDK'dan önce otomatik. **Play Age Signals reklamda KULLANILMAZ**
  (bağımlılık yok). Resmî araştırma iki somut açık madde buldu → kapıda ayrı OWNER / UYUM
  satırları: Play "Uygunsuz reklamlar" (uygulamanın içerik derecesi T / MA'ya uygun
  olmalı) ve yargı bölgesi yaş yükümlülükleri
  ([AGE_BAND_ROUTING.md](docs/monetization/AGE_BAND_ROUTING.md)). *(Sonra: TASK/046.1 — main'de
  2026-09-30 — tuş takımı yerine yalnız 13+ tarih sunan GÜN / AY / YIL seçicisi; 13 altı kısıt
  ekranı EMEKLİ, eski UNDER_13 kaydı UNKNOWN + yeniden sorma, 13 altı → TEEN otomatik geçişi YOK;
  TEEN / ADULT yönlendirmesi ve 18. yaş günü geçişi aynen — yukarıda.)*
- **TASK/040 fizibilitesi (2026-09-25; main'de 2026-09-27):** Godot 4.6.3 + vendored
  godot-admob v6.0 + GMA **25.3.0** (UMP 4.0.0) üzerinde `AgeRestrictedTreatment.TEEN`
  **Samsung A36'da kanıtlandı** — MobileAds başlatmadan önce ve her reklam
  yüklemesinde; UMP EEA / NOT_EEA / gizlilik seçenekleri, banner, ödüllü, geçiş,
  yaşam döngüsü temiz. Yalnız spike (`tools/admob_plugin` `spike` modu + QA
  paketi); üretim eklentisi GMA 24.9.0 / UMP 3.2.0 kaldı. *(Sonra: TASK/042 — spike
  araçları kaldırıldı; güvenli kısmı üretim yaması `0003` olarak main'de, aşağıda.)*
  **Play Age Signals reklam kararında KULLANILMAZ** (Age Signals şartları reklam /
  pazarlama / profilleme / analitiği yasaklıyor).
- **RequestConfiguration kusuru: KAPANDI (TASK/041, A36 kanıtı 2026-09-27; main'de).**
  TASK/040 bulgusu: üretim eklentisi RequestConfiguration'ı hiç uygulamıyordu (Godot
  4.6 Long / Object[] → v6.0 `(int)` / `(String[])` dönüşümü ClassCastException,
  sessizce yutuluyordu) → derece G, TFCD / TFUA, test cihazları etkin değildi.
  TASK/041: üretim yaması `0002` (Number / Object[]-güvenli okuma + hata logu + SDK
  geri okuması) + yeni AAR'lar (iki temiz derleme bayt-aynı); A36'da her süreçte
  `applied max_ad_content_rating=G tag_for_child_directed_treatment=-1
  tag_for_under_age_of_consent=-1 … test_device_ids=3` İLK reklam yüklemesinden
  ÖNCE; UMP EEA / NOT_EEA / gizlilik seçenekleri, banner / ödüllü / geçiş, yaşam
  döngüsü, logcat temiz. **TASK/041 üretim yığınını değiştirmedi: GMA 24.9.0 / UMP
  3.2.0** (TFAT / TEEN yok). *(Sonra: TASK/042 yığını GMA 25.3.0 / UMP 4.0.0'a
  taşıdı — main'de 2026-09-27, aşağıda; düzeltme `0002` aynen korundu, kusur kapalı
  kalıyor.)*
- **TASK/042 üretim GMA 25.3 geçişi: TAMAM (Samsung A36 kapısı GEÇTİ 2026-09-27;
  main'de).** `task/042-gma25-production` (`83b86a9` kod + `3d15402` doküman / A36
  kapısı kaydı) owner onayıyla main'e ff-only alındı (2026-09-27; ağaç eşit, A36 kanıtı
  geçerli). Üretim yığını: godot-admob v6.0 + `0001` + `0002` (TASK/041,
  aynen) + yeni `0003` → **GMA 25.3.0**, **UMP 4.0.0** (`play-services-ads-api:25.3.0`
  üzerinden geçişli); onaylı AAR'lar debug `a78acb22…`, release `f5a563a7…` (iki temiz
  derleme bayt-aynı). **TFAT** (`AgeRestrictedTreatment` UNSPECIFIED / CHILD / TEEN)
  üretim eklentisinde teknik olarak hazır; **üretim varsayılanı herkes için
  UNSPECIFIED**, SDK yapılandırılınca yaş işlemi kilitli. İstek yapılandırması
  `MobileAds.initialize()` ÖNCESİ BİR kez uygulanır, geri okunup doğrulanır;
  uyuşmazsa SDK başlatılmaz (fail-closed, oturum reklamsız, yeniden deneme yok).
  Derece G, TFCD / TFUA değişmedi; yaş bilgisi, Play Age Signals ve yaş bandı
  yönlendirmesi YOK (TASK/043). Kullanıcıya görünen monetizasyon sözleşmesi
  değişmedi. Spike araçları (`spike` modu, spike yaması, `spike_qa_*`) kaldırıldı.
  Testler yeşil (release_config 182, monetization 256, interstitial 60,
  daily_rewards 179, tutorial 199). A36 (yalnız QA paketi): EEA / NOT_EEA / gizlilik
  seçenekleri, init öncesi UNSPECIFIED geri okuma, banner / ödüllü / geçiş, yaşam
  döngüsü, logcat temiz; QA-only TEEN init öncesi uygulandı + geri okundu, reklamlar
  yüklendi, sonraki değişiklik reddedildi (kilit).
- **Release kapısı — TASK/043 main (A36 kapısı sonrası, 2026-09-27): BLOCKED — CODE 0 ·
  OWNER 10 · CONFIG 0** (13–17 strateji `UYUM:` satırı owner kaydıyla — `teen_ad_treatment =
  "age_band_routing"` — KALKTI, rapor "hukuki garanti DEĞİL" notuyla gösterir; AÇIK: içerik
  derecesi ↔ reklam derecesi + yargı bölgesi değerlendirmesi; A36 öncesi OWNER 11). **Bu artık main'in güncel kapı durumudur.**
- **Önceki TASK/042 release kapısı (tarihsel)** (`tools/release/release_android.sh check`,
  TASK/042 main'e alındıktan sonra 2026-09-27):
  **BLOCKED — CODE 0 · OWNER 9 · CONFIG 0** (OWNER'lardan biri ayrı 13–17 `UYUM:`
  satırı, `teen_ad_treatment_resolved=false`). Onaylı AAR = GMA 25.3.0 derlemesi
  (release `f5a563a7…`), kapı GMA 25.3.0 + cephe TFAT API'sini ister; TASK/041 AAR'ı
  (`14c745e9…`) artık onaylı değil (geri gelirse CODE), kusurlu M9 AAR'ı (`90d35992…`)
  ve tanınmayan her SHA yine CODE. İmzalı / Play'e yüklenebilir AAB üretilmedi
  (`aab` reddediyor).

## Current release blockers

Bugün açık olan maddelerin tamamı — adımlar ve ayrıntı:
[docs/ANDROID_RELEASE_CHECKLIST.md](docs/ANDROID_RELEASE_CHECKLIST.md).

**OWNER / ACCOUNT / CONFIG**
1. ~~**Kalıcı Android paket kimliği**~~ ✅ **KARAR (2026-09-24):
   `com.obappstudio.squishymerge`** (QA / test: `com.obappstudio.squishymerge.qa`).
   Play'de ilk yüklemeden sonra değişmez; diğer makinelerde yerel preset'ler elle
   güncellenir (checklist §3).
2. ~~**Kitle / hedef yaş grupları kararı**~~ ✅ **KARAR (2026-09-25): 13+ genel
   kitle** (ürün kitlesi KAPALI) — Play hedef yaş grupları 13–15 · 16–17 · 18+
   (13 altı seçilmez); `android_export.cfg [Audience] decision = general_13_plus`
   (docs/monetization/AUDIENCE_DECISION.md §0). Konsoldaki "Hedef kitle ve
   içerik" formu hesap açılınca bu kararla doldurulur (madde 10).
3. **13–17 genç reklam işlemi / yargı bölgesi uyum stratejisi** — AÇIK, üretim
   yayınından önce çözülmeli; ürün kitlesinden AYRI OWNER / uyum kararı (kapıda
   `UYUM:` satırı, `teen_ad_treatment_resolved=false`). TASK/040: TEEN teknik olarak
   kanıtlandı; TASK/042: TFAT `TEEN` üretim eklentisinde teknik olarak hazır (GMA
   25.3.0; main'de), ama üretim herkes için `UNSPECIFIED` gönderir — `unspecified`
   TEEN değil — ve yaş bandı yönlendirmesi yok. Stratejiler (A herkes için TEEN ·
   B uygulamanın yaş bandı · C UNSPECIFIED + hukuki belirleme) + karar tablosu
   [GLOBAL_TEEN_AD_TREATMENT §D–§G](docs/monetization/GLOBAL_TEEN_AD_TREATMENT.md)
   (checklist #26). Owner yönü (2026-09-27): TASK/043 gelir odaklı yaş bandı
   yönlendirmesi (13–17 → TEEN; 18+ → olağan rıza denetimli yetişkin yolu,
   UNSPECIFIED) — ~~BAŞLAMADI~~ **dalda uygulandı (TASK/043), A36 kapısı GEÇTİ**; kapıdaki
   `UYUM:` satırı yönlendirme kodu owner tablosuyla birebirken owner kaydıyla
   (`[Audience] teen_ad_treatment = "age_band_routing"`, 2026-09-27 yazıldı) **dalda KALKTI**
   (main'e alınınca main'de de) — hukuki garanti değildir; uyum / hukuki belirleme owner'da
   (3a / 3b açık).
   **3a. Play "Uygunsuz reklamlar" — uygulama içerik derecesi ↔ reklam derecesi**
   (TASK/043 araştırması; checklist #28) — AÇIK: yönlendirme en yüksek MA gönderiyor →
   uygulamanın Play derecesi en az 16+ olmalı; IARC sonucu `[Audience] app_content_rating`'e
   yazılır, yetmezse yönlendirme dereceleri owner kararıyla düşürülür.
   **3b. Yargı bölgesi yaş yükümlülükleri** (TASK/043 araştırması; checklist #29) — AÇIK:
   Brezilya Digital ECA, ABD eyalet yasaları, AB / BK / İsviçre dijital rıza yaşı,
   Families "bazı yerlerde çocuk"; owner / hukuk kararı → `[Audience]
   jurisdiction_age_review = "recorded"`.
   **3c. Yalnız 13+ seçilebilen yaş ekranı ↔ Play nötr yaş ekranı rehberi** (TASK/046.1;
   AGE_BAND_ROUTING §0.1 / §9.10) — AÇIK: owner "Build as specified" seçti; uyumlu / onaylı /
   hukuken güvenli DENMEZ — owner / hukuk kararı. Release kapısı bunu uyum kararı olarak
   denetlemez (yalnız kod sözleşmesi olarak 13+ seçim kuralını denetler).
   *(TASK/052 sonrası — owner kararı 2026-10-04: zorunlu geçiş sıklığı main'de değişti (2 round +
   300 sn, önce 900 sn); TEEN / rıza / gizlilik yönlendirmesi herkese açık yayından ÖNCE yeniden
   incelenir — hukuki / uyum onayı tamamlanmadı; ADS_SYSTEM §18.5 / §18.7.)*
4. **Gizlilik politikası metni + herkese açık HTTPS URL'i** — project.godot
   `squishy/privacy/policy_url` + Play Console alanı.
5. **Upload anahtarı** — owner oluşturur (checklist §4); yalnız ortam
   değişkeniyle verilir, dosyaya/commit'e yazılmaz.
6. **Gerçek AdMob App ID**
7. **Gerçek Banner kimliği**
8. **Gerçek Rewarded kimliği**
9. **Gerçek Interstitial kimliği** — 6–9: AdMob hesabı + uygulama kaydı (GDPR
   mesajı dahil, PRIVACY_CONSENT §6) → `android_export.cfg [Release]` +
   `[General] is_real=true`.
10. **Play / mağaza varlıkları ve Play Console kurulumu** — geliştirici hesabı +
    kimlik doğrulaması (son bilinen durum: açılmadı / bekliyor), uygulama kaydı,
    512×512 ikon, 1024×500 feature graphic, ekran görüntüleri, mağaza metinleri,
    Data safety, IARC, hedef kitle formu (karar: madde 2) + reklam beyanı,
    kapalı test kanalı. *(RC1: varsayılan mağaza dili İngilizce (en-US) + Türkçe; IARC'ta dijital satın alma
    sorusu ücretli ürünler yayına girecekse "Evet".)*
11. **Uygulama içi satın alma (RC1, owner kararı 2026-10-20)** — ilk kapalı test için ENGEL DEĞİL (bayrak KAPALI
    yüklenebilir). Ücretli mağazayı açmak için sırayla: payments profili → billing eklentisinin `project.godot`'ta
    etkinleştirilmesi (owner onaylı tek satır) → BILLING izinli build iç teste → Play Console'da 8 ürün + fiyat → lisans
    test kullanıcıları → Samsung A36'da gerçek test satın almaları → `scripts/game/billing/billing_release.cfg`
    `verified=true` + kanıt → bayrak AÇIK build (versionCode +1). Bayrak koddan açılıp kayıt eksikse kapı OWNER engeli
    verir. Data safety "Satın alma geçmişi" cevabı OPEN (DATA_SAFETY_INVENTORY §5a). Checklist #30–#35.

Release kapısı 1–9'u denetler (bugün OWNER 10 · CONFIG 0 — madde 1 ve 2
kapandı, madde 3 ayrı `UYUM:` satırı; TASK/040'ın CODE satırı TASK/041'de kapandı,
aşağıda); 10 kodla denetlenemez. *(RC1, 2026-10-21: madde 11'in yalnız iki kod tarafı kapıda — billing
eklentisi dosyalarının SHA-256 sabitlemesi (fark → CODE) ve bayrak AÇIK + eksik `billing_release.cfg` (→ OWNER); bayrak
KAPALI'yken satır yok. Son tam kapı çıktısı `ac4b533`'te CODE 0 · CONFIG 0 · OWNER 10; `0b4131e` worktree'sinde kapı
yerel `export_presets.cfg` olmadığı için preset okuyamadı — RC kapısı presetli checkout'ta yeniden koşulmalı.)* *(TASK/043 dalında: 3a ve 3b de denetlenir; madde 3
owner kaydıyla kalktı → OWNER 10.)*

**CODE blockers: 0** (TASK/041, main'de 2026-09-27; TASK/042 main'e alındıktan sonra da 0).
TASK/040'ın **eklenti RequestConfiguration kusuru** (onaylı M9 release
AAR'ı yapılandırmayı hiç uygulamıyordu — checklist #27, GLOBAL_TEEN_AD_TREATMENT §C4)
**KAPANDI**: düzeltilmiş eklenti derlemesi (v6.0 + 0001 + 0002, GMA 24.9.0 / UMP
3.2.0) + Samsung A36 M9 cihaz/gizlilik regresyonu geçti. Kapı artık düzeltilmiş AAR'ın
SHA'sını onaylar; eski kusurlu SHA bilinen-kusur kaydında kalır (geri gelirse CODE),
tanınmayan her SHA da CODE — fail-closed. *(Sonra: TASK/042 — main'de 2026-09-27 — onaylı AAR GMA
25.3.0 derlemesi — v6.0 + 0001 + 0002 + 0003, debug `a78acb22…` / release
`f5a563a7…`; TASK/041 AAR'ı `14c745e9…` artık onaylı değil, geri gelirse CODE;
kusurlu `90d35992…` yine CODE; düzeltme `0002` aynen korunuyor, kusur kapalı.)*
Ürün kitlesi için ek kod yok (13+ = AUDIENCE_DECISION seçenek A);
karma / yalnız çocuk kararları hâlâ CODE ile reddedilir, boş karar OWNER.
13–17 genç reklam işlemi (madde 3) CODE değil OWNER / uyum engeli: owner onaylı yaş
bandı yönlendirmesi TASK/043 ile kodlandı ve main'e alındı; uyum / hukuki belirleme
owner'da (A/B kod ister, C hukuki kayıt). *(Sonra: TASK/043 — kod main'de; kapı yaş bandı
kod tablosunu owner tablosuyla karşılaştırır, her sapma CODE; TASK/046.1'den beri 13+ seçim
kuralı da bu sözleşmede.)*

**Technical debt** — engel DEĞİL, kapalı test hazırlığını durdurmaz:
- Google Mobile Ads **24.9.0** (legacy) ve eski yaş işleme yolu (TFCD/TFUA);
  24.x desteği 2027-06-30'a kadar. *(Sonra: TASK/042 — üretim GMA 25.3.0 /
  UMP 4.0.0, main'de 2026-09-27. TFCD / TFUA `unspecified`
  olarak uygulanmaya devam eder; GMA 25.3.0'a karşı `javac` 11 kullanımdan kalkma
  uyarısı — TFCD / TFUA getter/setter'ları, sabit uyarlanabilir banner boyutu
  yardımcıları — kaldırılmadılar, derleme hatasız.)*
- **TFAT** (`setAgeRestrictedTreatment`, GMA 25.3.0+) / GMA Next-Gen geçişi
  sonraya belgelendi — eklenti güncellemesine bağlı ayrı iş
  (AUDIENCE_DECISION §2.1, checklist #25); task/039'da yapılmadı. **Düzeltme
  (2026-09-25):** SDK geçişinin kendisi teknik borç olarak kalır, ama 13–17
  genç reklam işlemi artık yalnız teknik borç DEĞİL — yukarıda madde 3 (OWNER /
  uyum, AÇIK); SDK geçişi ancak seçilen strateji gerektirirse iş olur. TASK/040:
  GMA 25.3.0 yolu Godot 4.6.3'te kanıtlandı (spike; üretim geçişi ayrı görev).
  *(Sonra: TASK/042 — TFAT üretim eklentisinde teknik olarak hazır, main'de; varsayılan
  UNSPECIFIED, yönlendirme TASK/043. GMA Next-Gen geçişi hâlâ yapılmadı.)*

## Next action

**OWNER RELEASE DECISIONS — ilk gerçek imzalı üretim AAB'sinden ÖNCE.** Sıra:

1. ~~Kalıcı paket kimliği~~ ✅ `com.obappstudio.squishymerge` (2026-09-24)
2. ~~Kitle / hedef yaş grupları~~ ✅ 13+ genel kitle — 13–15 / 16–17 / 18+ (2026-09-25)
3. **13–17 genç reklam işlemi / yargı bölgesi uyum stratejisi** — OWNER `UYUM:`
   engeli AÇIK; A / B / C karar tablosu
   [GLOBAL_TEEN_AD_TREATMENT §F](docs/monetization/GLOBAL_TEEN_AD_TREATMENT.md)
   (TASK/040 fizibilitesi tamam; hukuki belirleme + iş dengesi owner'da)
   - ~~Kod tarafında her stratejiden bağımsız: eklenti RequestConfiguration
     düzeltmesi~~ ✅ TASK/041 (A36 kanıtı; main'de 2026-09-27).
   - ~~GMA 25.3+ üretim geçişi (TFAT)~~ ✅ TASK/042 (A36 kapısı GEÇTİ; owner onayıyla
     main'e ff-only alındı 2026-09-27). Üretim varsayılanı herkes için UNSPECIFIED; kapı
     CODE 0 · OWNER 9 · CONFIG 0.
   - ~~**TASK/043 — yaş bandı yönlendirmesi**~~ ✅ **TAMAM, main'de**
     (`task/043-age-band-routing`; 13–17 → TEEN + T; 18+ → UNSPECIFIED + MA; 13 altı /
     bilinmeyen → reklam SDK'sı yok). **Samsung A36 kapısı GEÇTİ** (A–F, yalnız QA paketi);
     owner stratejisi kaydedildi. Sıradaki: **Play içerik derecesi (#28) + yargı bölgesi yaş yükümlülükleri (#29)**
     owner / uyum kararlarını kapatmak. Play Age Signals reklamda ASLA kullanılmaz.
   - **3a.** Play içerik derecesi (IARC) sonucu → `[Audience] app_content_rating`; T / MA
     için yetmezse yönlendirme dereceleri owner kararıyla düşürülür (checklist #28).
   - **3b.** Yargı bölgesi yaş yükümlülükleri değerlendirmesi (owner / hukuk) →
     `[Audience] jurisdiction_age_review = "recorded"` (checklist #29).
   - **3c.** Yalnız 13+ seçilebilen yaş ekranı ↔ Play nötr yaş ekranı rehberi — AÇIK uyum
     riski (owner "Build as specified"; AGE_BAND_ROUTING §9.10) — owner / hukuk kararı.
4. Gizlilik politikası (metnin son incelemesi + herkese açık HTTPS URL)
5. Upload anahtarı
6. Gerçek AdMob kimlikleri (App ID + Banner + Rewarded + Interstitial)
7. Play Store varlıkları / Play Console alanları (IARC, Data safety, hedef kitle, reklam beyanı)
8. İlk gerçek imzalı üretim AAB'si (yalnız `tools/release/release_android.sh check` UPLOAD_CANDIDATE dedikten
   sonra)
9. **RC1 (2026-10-21) — uygulama içi satın alma, ilk kapalı testten SONRA da olabilir:** payments profili → billing
   eklentisini `project.godot`'ta etkinleştirme onayı → Play Console'da 8 ürün + fiyat (yalnız Play) → lisans test
   kullanıcıları → Samsung A36 gerçek test satın almaları → `billing_release.cfg` kaydı → bayrak AÇIK build. Ayrıca:
   mağaza girişi varsayılan dili İngilizce (en-US) + Türkçe; IARC / Data safety / gizlilik politikasında IAP farkı
   (checklist #30–#35). Owner Play / AdMob adım sırası: repo dışı `build/release_sprint/rcdoc/RELEASE_AUDIT.md`.
   Ekonomi önerisi ALT-A+D onaylı DEĞİL — kilitli sayılar aynen.

**Paralel ürün işi — TASK/044 Player Meta V1:** ✅ **TAMAM, main'de** (owner onayıyla
ff-only `327dd60 → 239f2e7`, 2026-09-28). **Samsung A36 yerel kapısı GEÇTİ (2026-09-28,
yalnız QA paketi)**:
Koleksiyon albümü + parça detayı + vitrin değiştirme adımı, Profil (boş / 1 / 3 yuva,
kaydırma, dişli → Ayarlar), Ana Sayfa avatarı, eski `equipped_skin` göçü (sentetik QA
kayıtları; owner'ın masaüstü kaydı salt okunur — telefondaki `com.example` owner kaydı
owner talimatıyla açılmadı), gameplay kanonik, sayaçlar, oyun içi ayarlar / mola, TASK/043
Profil yolu, reklam yüzeyleri. Giderilen: geçiş sonrası 300 ms parmak yatışması (hızlı
çift dokunuş), günlük reveal başlığı. Ayrıntı: PROJECT_STATUS §4.20. ~~TASK/045
(Oyuncu Seviyesi + XP + Başarımlar + Unvanlar) BAŞLAMADI~~ → **TASK/045 Player Progression
V1: ✅ TAMAM, main'de** (bulut kapısı + Samsung A36 yerel kapısı GEÇTİ 2026-09-28, yalnız QA
paketi, bulgu yok; owner onayıyla ff-only `115252c → d4c8548`). Ayrıntı: PROJECT_STATUS
§4.21. ~~TASK/046 (Günlük/Haftalık Görevler) ve TASK/047 (Günlük Merge Challenge)
**BAŞLAMADI** — sıradaki ürün görevi TASK/046 (owner başlatır).~~ → TASK/046 ✅ main'de (aşağıda);
TASK/047 (Günlük Merge Challenge) ~~**BAŞLAMADI**~~ → ✅ main'de (aşağıda).

~~**Kararlılık takibi (öneri, BAŞLAMADI — TASK/045 engeli değil):** (A) `save_game()` kaydı
yerinde kesip yeniden yazıyor — çökmeye dayanıklı atomik kayıt yok (geçici dosya + yedekten
kurtarma önerisi); (B) güç hedefleme bırakış-düşürme: Büyütücü ve Bomba hedef dokunuşunun
bırakışı bekleyen parçayı da düşürebilir (TASK/044'te Büyütücü, TASK/045 A36 kapısında
Bomba ile de görüldü); (C) Koleksiyon detayı otomatik günlük pencere kapısında yok (TASK/044
artığı).~~ → **TASK/045.1: ✅ TAMAM, main'de** (A + B + C; Samsung A36 yerel kapısı GEÇTİ
2026-09-29, QA paketi, iki kurtarma bulgusu giderildi; owner onayıyla ff-only `017f2dc →
5b1f952`). Ayrıntı: PROJECT_STATUS §4.22. ~~**TASK/046 BAŞLAMADI** — sıradaki ürün görevi
(owner başlatır).~~ → TASK/046 ✅ main'de (aşağıda).

~~**Önerilen TASK/045.2 — girdi odağı cilası (öneri, BAŞLAMADI; TASK/045.1 engeli değildi):**
oyun içi Ayarlar dişlisiyle açılıp Android geri tuşuyla kapatılınca ilk tahta dokunuşunun
bırakışı kayboluyor (parça düşmez; ikinci dokunuş normal). Samsung A36'da 3/3; KAPAT ve
karartma dokunuşuyla kapatınca yok. TASK/045.1 öncesinden: TASK/044'ün 300 ms parmak
yatışması dişlinin kendi dokunuş bırakışını yutuyor, GUI dokunuş odağı dişlide kalıyor.~~
→ **TASK/045.2: ✅ TAMAM, main'de** (kök neden kanıtlandı, yatışma dizi bazında, 300 ms aynen;
bulut kapısı + Samsung A36 yerel kapısı GEÇTİ 2026-09-29, yalnız QA paketi, bulgu yok: oyun içi
dişli → GERİ → ilk dokunuş 5/5 (+2) tek drop; KAPAT / karartma; Profil dişlisi; hızlı çift
dokunuşlar; Bomba / Büyütücü; Mola / Refill / Devam; owner onayıyla ff-only `e474fb3 →
a32ee2d`). Ayrıntı: PROJECT_STATUS §4.23. Kapsam dışı, önceden var olan gözlemler (owner kararı
bekler, düzeltilmedi): (1) *(→ tahta tarafı TASK/046.2'de giderildi — main'de, aşağıda)* iptal edilen
dokunuş (Android ACTION_CANCEL — hareketle gezinmede
kenardan geri kaydırmanınki) tahtada parça düşürür — A36'da gerçek ACTION_CANCEL ile 2/2
(telefon 3 tuşlu gezinmede; hareketle gezinme denenmedi); düzeltmesi gameplay girdisini
değiştirir, ayrı görev; (2) Koleksiyon kartı basılıyken GERİ → detay Godot'un gizleme anındaki
sentetik bırakışında açılır — A36'da 5/5 gizleme anında, 0/5 fiziksel bırakışta; `Main._input`
ile ilgisiz. ~~**TASK/046 BAŞLAMADI** — sıradaki ürün görevi (owner başlatır).~~ → aşağıda.

**Ürün işi — TASK/046 Günlük / Haftalık Görevler V1 + TASK/046.1 yaş ekranı 13+ UX: ✅ TAMAM,
main'de** (masaüstü + Samsung A36 yerel kapıları GEÇTİ; owner onayıyla birlikte ff-only
`56106ef → b90bc3c`, 2026-09-30). Ayrıntı: PROJECT_STATUS §4.24 / §4.25. TASK/046.1'in açık uyum
riski (13+ seçim ↔ nötr yaş ekranı rehberi) release izinde **3c** olarak AÇIK.

**Stabilizasyon — TASK/046.2 ACTION_CANCEL bırakma koruması: ✅ TAMAM, main'de** (masaüstü + Samsung
A36 yerel kapısı GEÇTİ; owner onayıyla ff-only `afc10be → 6d3dbca`, 2026-10-01). Ayrıntı:
PROJECT_STATUS §4.26.

**Ürün işi — TASK/047 Günlük Merge Challenge (MEYDAN OKUMA) V1: ✅ TAMAM, main'de** (owner onayıyla
ff-only `6d3dbca → aa6f867`, 2026-10-02; merge commit / rebase / squash / cherry-pick / force push yok;
dal `task/047-daily-merge-challenge` duruyor, son incelenen HEAD `aa6f867`; owner onaylı kilitli brif —
GAME_DESIGN §5.11). Entegrasyondan ÖNCE tamamlanan doğrulama: masaüstü doğrulama (4 yeni suite
356 kontrol), 5 mercekli çekişmeli inceleme (BLOCKER / HIGH 0; MEDIUM'lar giderildi), mutasyon kanıtı
(35/35), 6 boyut × 15 = 90 kare görsel kapı ve tam masaüstü kapısı (41 koşu, 5262 kontrol, 0 hata, 0
SCRIPT ERROR; aday `e002dff`) ve **Samsung A36 yerel kapısı GEÇTİ (2026-10-02; yalnız QA paketi, Google
TEST reklamları, telefon saati değişmedi — kabul edilen gün QA kancasıyla; cihaz bulgusu yok, düzeltme
commit'i yok; QA paketi kaldırıldı, `com.example` dokunulmadı)**. **Son engel — monoton kabul edilen
gün: KAPATILDI (2026-10-02, `f8c8ffb`, main'de)** — saat geri alınınca eski bir meydan okuma artık gösterilmez /
başlatılmaz: meydan okuma kabul ettiği günü mevcut `DailyRewards.observe_day()` ile kayda işler (yeni
alan / şema / saat yok; Günlük Ödüller ve görev kuralları aynen). Önce düzeltmesiz `7395280`'de yeniden
üretildi (yeni gün suite'i 10 hata); düzeltmeyle 38/38, mutasyon M35 / M36 öldü, tam masaüstü kapısı (42
koşu, 5261 kontrol, 0 hata, 0 SCRIPT ERROR) ve **hedefli Samsung A36 kapısı GEÇTİ** (1–13: D → D+1 → geri D;
Ana Sayfa / pencere / BAŞLA / TEKRAR DENE / soğuk açılış D+1'de kaldı, eski gün açılmadı, +20 tekrar
kazanılmadı, yan etki yok, logcat temiz; QA paketi kaldırıldı, üretim paketi kurulmadı, `com.example`
dokunulmadı) — PROJECT_STATUS §4.27. Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı
yeniden koşulmadı.
Preset tablosu kilitli; A36 playtest'i yeniden ayar önerirse ayrı owner kararı. Ürün işi yukarıdaki
release izini (3a–8) kapatmaz.

**Stabilizasyon — TASK/048 normal RESULT_DELAY eski sonuç yarışı koruması + geçiş reklamı fırlatma sahipliği:
✅ TAMAM, main'de** (owner onayıyla ff-only `848797a → b9ae345`, 2026-10-02; merge commit / rebase / squash /
cherry-pick / force push yok; dal `task/048-result-delay-race-guard` duruyor, son incelenen HEAD `b9ae345`).
Entegrasyondan ÖNCE tamamlanan doğrulama: önce düzeltmesiz kodda yeniden üretildi (yeni
`result_delay_race_test`: 105 kontrolün 29'u düştü — eski sonuç yeniden başlatılan / başka level / Sonsuz / kayıp
round'un, eski geçiş reklamı Ana Sayfa'nın ve meydan okumanın üstünde); düzeltmeyle 127/127, mutasyon 9/9, 5 mercekli
inceleme (düzeltmede BLOCKER / HIGH / MEDIUM 0), tam masaüstü kapısı (43 koşu, 5431 kontrol, 0 hata, 0 SCRIPT ERROR,
bot 2/2) ve **Samsung A36 yerel kapısı GEÇTİ (2026-10-02; yalnız QA paketi, Google TEST reklamları; gerçek
"Yeniden Başlat" / "Ana Menüye Dön" dokunuşları gecikme içinde; cihaz bulgusu yok; QA paketi kaldırıldı, üretim
paketi kurulmadı, `com.example` dokunulmadı)** — PROJECT_STATUS §4.28. **Son engel (geçiş reklamı fırlatma aralığı)
de kapatıldı:** önce yeniden üretildi, düzeltme + 196/196, mutasyon 17/17, tam masaüstü kapısı 43 koşu / 5457
kontrol / 0 hata / 0 SCRIPT ERROR / bot 2/2, hedefli A36 kapısı GEÇTİ (yalnız QA paketi; açılış aralığında mola
dokunuşu: reklam isteyen round'un üstünde açıldı, değişim yalnız kapanıştan sonra, eski sonuç yok; meydan okuma
denemesi sıfır). Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı.

**Stabilizasyon — TASK/049 round bitişi pencere sahipliği: ✅ TAMAM, main'de** (owner onayıyla ff-only `25860df →
f6cd072`, 2026-10-03; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/049-round-finish-modal-ownership` duruyor, son incelenen HEAD `f6cd072`). Normal round mola / stok 0 refill
penceresi açıkken meşru biçimde bitince o pencere artık sonuç / geçiş reklamı akışının üstünde kalmaz: kabul edilen
bitiş oyun içi arayüzün sahibi olur, mola (ve varsa refill penceresi) bitişte kapanır, menü duraklaması bırakılır;
temizlik Devam / Yeniden Başlat / Ana Menü / satın alma / ödüllü eylem / fazladan bırakış üretmez; ilerleme tam bir
kez, RESULT_DELAY 0,8 sn, normal geçiş reklamı politikası ve TASK/048 round nesli / reklam sahipliği savunması aynen
(Ayarlar bu kapsamda DEĞİL — açık madde (3) *(→ TASK/053 ile düzeltildi — main'de `275c537`)*). Entegrasyondan
ÖNCE tamamlanan doğrulama: odak 164/164 (TASK/049) +
197/197 (TASK/048); mutasyon 37/37 (20 TASK/049 + 17 TASK/048); fark testi settings_input / gameplay_shell /
progression_ui aday 5/5 = taban 5/5 temiz; kontrollü kanonik tam masaüstü kapısı (üretim adayı `db4564f`) 44 / 44
temiz, 5622 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2; **Samsung A36 kapısı GEÇTİ** (mola üstünde sonuç düzeldi,
geçerli Google TEST geçiş reklamı aynen, TASK/048 savunması korundu, girdi regresyonları ve refill durumu geçti,
SCRIPT ERROR / çökme / ANR 0; QA kaldırıldı, üretim paketi hiç kurulmadı, `com.example` dokunulmadı) — PROJECT_STATUS
§4.29. Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. *(Sonra: TASK/050 owner brifiyle
tanımlandı — aşağıda.)*

**Stabilizasyon — TASK/050 meydan okuma bitişi pencere sahipliği: ✅ TAMAM, main'de** (owner onayıyla ff-only
`c543cd1 → 8f9e259`, 2026-10-03; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/050-daily-challenge-terminal-modal-ownership` duruyor, son incelenen HEAD `8f9e259`; kapılardan geçen üretim adayı
`537e8d8`, üstünde yalnız doküman). Aynı karede merge meydan okumayı açık molada meşru biçimde bitirince mola artık
meydan okuma sonucunun üstünde kalmaz, girdisini tutmaz: meydan okuma bitiş işleyicisi TASK/049'un paylaşılan
temizliğini ödül / tamamlanma işleminden sonra, 0,8 sn beklemeye girmeden önce eşzamanlı çağırır (ayrı iş mantığı;
TASK/047 sözleşmesi, TASK/048 savunması ve TASK/049 normal bitiş sahipliği aynen). Entegrasyondan ÖNCE tamamlanan
doğrulama: odak 178/178 (TASK/050) + 197/197 (TASK/048) + 164/164 (TASK/049), etkilenen suite'ler 1082 kontrol / 0
hata; mutasyon 16/16; 6 mercekli inceleme BLOCKER / HIGH 0; kontrollü kanonik tam masaüstü kapısı (`537e8d8`) 45 / 45
temiz (5800 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2); **Samsung A36 kapısı GEÇTİ** (2026-10-03; yalnız QA paketi,
Google TEST reklamları; QA kaldırıldı, üretim paketi hiç kurulmadı, `com.example` dokunulmadı) — PROJECT_STATUS §4.30.
Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. *(Sonra: TASK/051 owner brifiyle
tanımlandı — aşağıda.)*

**Stabilizasyon — TASK/051 round başlangıcında dokunuş sahipliği: ✅ TAMAM, main'de** (owner onayıyla ff-only
`1293eb2 → 4bae821`, 2026-10-04; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/051-start-level-touch-settle` duruyor, son incelenen HEAD `4bae821`; kapılardan geçen üretim / test adayı
`12ca7ba`, üstünde yalnız doküman). Eski açık madde (1) kapandı: "Yeniden Başlat" / TEKRAR / Harita / Sonsuz düğümüne
hızlı ikinci dokunuş (basılı tutulsa da) ve değişimden önce basılmış, canlı bir kontrolün tutmadığı parmak artık yeni
board'da parça bırakmaz, HUD eylemi üretmez; değişimden sonraki ilk bağımsız dokunuş tam bir parça bırakır. İki parça:
`_start_level` mevcut 300 ms yatışmayı yeni board ağaca eklendikten hemen sonra bir kez kurar + `GameBoard` basışı
kendisine ulaşmamış dizinin sürüklemesini / bırakışını işlemez. **Yollar — TASK/051 ile düzeltilen:** mola Yeniden
Başlat; aynı kök nedenli sonuç TEKRAR / tekrar oynama; Harita level seçimi; Sonsuz seçimi; board'lar arası atlatan
dokunuş sahipliği; tutorial başlangıcı (artık kanonik round başlangıcı yatışmasını alır); meydan okumada atlatan
dokunuş (bayat sahiplikle artık hamle harcamaz); TASK/048 ertelenen yeniden başlatmada atlatan dokunuş (sahiplikle
engellenir). **Korunan / doğrudan etkilenmeyen:** Ana Sayfa OYNA (level başlatmaz; mevcut sekme geçişi yatışması
fazladan dokunuşu zaten yutar); mola DEVAM ET (aynı board, `_start_level` yatışması kurulmaz). Entegrasyondan ÖNCE
tamamlanan doğrulama: odak 126/126 (TASK/051; düzeltmesiz `1293eb2`'de 90 OK / 36 FAIL, yalnız yatışmayla 10, yalnız
sahiplikle 27) + 197/197 (TASK/048, 3/3); mutasyon 19/19; 6 mercekli inceleme BLOCKER / HIGH / MEDIUM 0; kontrollü
kanonik tam masaüstü kapısı (`12ca7ba`) 46 / 46 temiz (5926 kontrol, 0 hata, 0 SCRIPT ERROR, bot 2/2); **Samsung A36
kapısı GEÇTİ** (2026-10-04; yalnız QA paketi; QA kaldırıldı, üretim paketi hiç kurulmadı, `com.example` dokunulmadı)
— PROJECT_STATUS §4.31. Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. **Kalan zamanlama
notu (inceleme notu — düzeltilmedi, görev DEĞİL):** yatışma penceresi olay dağıtımı anında ölçülür; level
başlangıcından sonraki ilk karesi hızlı ikinci dokunuşu 300 ms penceresinin sonrasına itecek kadar uzun takılan
patolojik bir cihazda zamanlama engeli kuramsal olarak aşılabilir. 300 ms kanonik ve kilitli; A36'da ilk kare ~10 ms,
ilk çizim ~16 ms; gerçek ikinci dokunuşlar ~110–118 ms'de yutuldu; pencereden sonraki 0,35 sn sınır dokunuşu tam 1
normal bırakış verdi. *(Sonra: TASK/052 owner brifiyle tanımlandı — aşağıda.)*

**Stabilizasyon + gelir — TASK/052 tam ekran mola kurtarma + gelir odaklı geçiş politikası: ✅ TAMAM, main'de** (owner
onayıyla ff-only `1d2fb28 → c7e3ccc`, 2026-10-04; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/052-fullscreen-break-recovery-monetization` duruyor, son incelenen HEAD `c7e3ccc`; kapılardan geçen üretim / test
adayı `e16da5a`, üstünde yalnız doküman). Eski açık madde (2) kapandı — **hiç bitmeyen tam ekran reklam molası / çıkış
yok: FIXED + MAIN (TASK/052)**. Zorunlu geçiş politikası main'de: 2 kesinleşen normal round + 300 aktif sn (önce 900
sn); ödüllü kotalar DEĞİŞMEDİ; app-open ERTELENDİ. Entegrasyondan ÖNCE tamamlanan doğrulama: odak 15 suite (`e16da5a`)
0 FAIL / 0 SCRIPT ERROR; mutasyon 47 / 47; 8 mercekli inceleme + sertleştirme takibi (BLOCKER / HIGH giderildi);
kontrollü tam masaüstü kapısı (`e16da5a`) 49 / 49 temiz (6100 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2); **Samsung
A36 kapısı GEÇTİ** (2026-10-04; yalnız QA paketi; QA kaldırıldı, üretim paketi hiç kurulmadı, `com.example`
dokunulmadı) — PROJECT_STATUS §4.32. Entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı.

**Monetizasyon owner kararları — güncel (2026-10-04, TASK/052 main entegrasyonu; ADS_SYSTEM §18.7):**
- **Zorunlu geçiş:** kabul edilen ilk üretim varsayılanı **2 kesinleşen normal round + 300 aktif sn** + mevcut 60 sn
  genel tam ekran beklemesi. Matematiksel olarak sonsuza dek en iyi ilan EDİLMEDİ; ileride ayar ancak canlı metrikle.
- **İlk gün koruması:** ayrı bir tam gün zorunlu reklam yasağı şimdi EKLENMEDİ. Mevcut yeni oyuncu koruması: tutorial
  reklamsız, tutorial sayılmaz, ilk normal round uygun olamaz, 2 round ve 300 sn kapılarının ikisi de gerekir. Daha
  güçlü bir ilk gün politikası ileride A/B testiyle denenebilir.
- **Ödüllü:** kotalar / ödüller DEĞİŞMEDİ; daha çok izletmek için ödül azaltılmaz.
- **App-open:** ERTELENDİ — ancak ürün ileride gerçek bir yükleme / bekleme yüzeyi edinirse yeniden düşünülür.
- **Native eklenti takipleri — not, aktif görev DEĞİL:** yetim yeniden yükleme temizliği; banner iş parçacığı yarışı
  incelemesi (ADS_SYSTEM §18.5).
- **Uyum — yayın şartı:** monetizasyon sıklığı değiştiği için TEEN / rıza / gizlilik yönlendirmesi herkese açık
  yayından ÖNCE yeniden incelenir; hukuki / uyum onayı TAMAMLANMADI (release izi madde 3 / 3a–3c).
- **AdMob hesap tarafı — yalnız doküman (ADS_SYSTEM §19):** owner bu repo görevinde AdMob hesap ayarlarını DEĞİŞTİRMEDİ;
  aşağıdakiler uygulanmış değil, önerilen işler: (1) tahmini agresif elle taban yerine Google optimize eCPM tabanıyla
  başla; (2) uygun ağ ve bölgeler için bidding / mediation değerlendir; (3) üçüncü taraf ağları yalnız hesap eşlemesi,
  SDK / adaptör ve gizlilik / rıza ortak kurulumundan sonra ekle; (4) banner yenilemeyi AdMob konsolunda doğrula; (5)
  QA / test ve üretim kimliklerini ayrı tut; (6) app-open uygulanmadıkça app-open birimi gerekmez; (7) yeterli gerçek
  trafikten sonra izle: match rate, show rate, eCPM, gösterim / DAU, ödüllü katılım oranı, ARPDAU, oturum süresi, D1 / D7
  elde tutma, çökme / ANR, reklamla ilgili olumsuz yorumlar.

**Stabilizasyon — TASK/053 Ayarlar / terminal sonuç sahipliği: ✅ TAMAM, main'de** (owner onayıyla ff-only `5b7a727 →
275c537`, 2026-10-05; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/053-settings-terminal-ownership` duruyor, son incelenen HEAD `275c537`). Kabul edilen terminal bitiş ön planın
sahibidir: bitişte açık Ayarlar kapanır, kesinleşen round'da Ayarlar açılmaz, gizlenen / bayat Ayarlar dokunuşu tercih
yazmaz ve yaş / gizlilik yüzeyi açmaz, `open_settings()` Ayarlar'ın gerçekten açılıp açılmadığını raporlar, HUD dişlisi
board'u yalnız Ayarlar gerçekten açılınca dondurur; normal Ayarlar / GERİ / tercih kalıcılığı ve RESULT_DELAY aynen.
Doğrulamanın tamamı entegrasyondan ÖNCE tamamlandı (yukarıda; PROJECT_STATUS §4.33); entegrasyon ve bu doküman
eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. Eski açık madde (3) **FIXED + MAIN by TASK/053**. Kabul edilen
kozmetik not (owner; engel değil, görev değil): reddedilen dişli dokunuşu olağan dokunma geri bildirimini yine
verebilir.

**Stabilizasyon — TASK/054 Koleksiyon basılı dokunuş + Android GERİ: ✅ TAMAM, main'de (COMPLETE + MAIN)** (owner
onayıyla ff-only `6a4a2b2 → 88c8570`, 2026-10-05; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/054-collection-hold-android-back` duruyor, son incelenen HEAD `88c8570`). Bir Koleksiyon dokunuşu yalnız basışın
başladığı, hâlâ geçerli ve görünür yüzeye aittir: eylem sahip düğmenin gerçek, iptal edilmemiş bırakışını ister; GERİ /
gizleme / gezinme / odak kaybı / ACTION_CANCEL sonrası bayat bırakış 0 eylem üretir, asılı basış kalmaz, sonraki taze
dokunuş tam bir kez çalışır; X / karartma iptalde kapatmaz; normal dokunuşlar ve GERİ aynen. Doğrulamanın tamamı
entegrasyondan ÖNCE tamamlandı (yukarıda; PROJECT_STATUS §4.34) — son kabul edilen tam masaüstü kapısı `db5542f`'te 51 /
51 temiz (6324 kontrol, 0 FAIL, 0 SCRIPT ERROR), Samsung A36 `158022e`'de GEÇTİ; entegrasyon ve bu doküman eşitlemesi
sırasında hiçbir kapı yeniden koşulmadı. Eski açık madde (4) **FIXED + MAIN by TASK/054** — Koleksiyon basılı dokunuş +
Android GERİ bayat bırakış sorunu KAPANDI.

**Stabilizasyon — TASK/055 genel GUI ACTION_CANCEL: ✅ TAMAM, main'de (COMPLETE + MAIN)** (owner onayıyla ff-only
`60f8b71 → e0c1a71`, 2026-10-06; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/055-gui-action-cancel` duruyor, son incelenen HEAD `e0c1a71`). Sonuç doğuran GUI kontrolleri iptal edilen, bayat
ya da geçersiz kılınan dokunuşta eylem üretmez (`GestureGuard`, kontrol başına sonuç sınıfına göre); iptal edilen Mağaza
SATIN AL Hamur harcamaz — A36'da gerçek ACTION_CANCEL ile Hamur / stok değişimi 0, ardından taze geçerli alım tam bir
kez −180 Hamur / +1 stok; normal dokunuşlar, GERİ, TASK/054 Koleksiyon ve TASK/053 Ayarlar sahipliği aynen. Owner'ın
kabul ettiği bilinçli davranış değişiklikleri (açık madde değil): GERİ / gezinme geçersizleştirmesi ekranı kapatmasa
bile süren korunan basışı iptal edebilir; Mağaza onay karartması geçerli bırakışta kapanır. Doğrulamanın tamamı
entegrasyondan ÖNCE tamamlandı (yukarıda; PROJECT_STATUS §4.35) — odak suite 148 / 148, taban farkı 100 → 0 FAIL,
mutasyon 45 / 45 uygulanabilir, inceleme 0 BLOCKER / 0 HIGH, son kabul edilen tam masaüstü kapısı `7671882`'de 52 / 52
temiz (6472 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2), Samsung A36 `7671882`'de GEÇTİ; entegrasyon ve bu doküman
eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. Eski açık madde (5) **FIXED + MAIN by TASK/055** — genel GUI
ACTION_CANCEL sorunu KAPANDI.

**Stabilizasyon — TASK/056 HUD hedef kartı T5 kırpması: ✅ TAMAM, main'de (COMPLETE + MAIN)** (owner onayıyla ff-only
`a8bf454 → ee2778a`, 2026-10-06; merge commit / rebase / squash / cherry-pick / force push yok; dal
`task/056-t5-target-card-truncation` duruyor, son incelenen HEAD `ee2778a`). Hedef adları artık bileşen düzeyindeki
sınırlı sığdırma stratejisiyle tam çizilir: skor hedefi başlık satırında, ad 20 px'te sığmazsa 1 px adımlarla 16 px
okunur tabana iner (T2 / T5 / T7 19 px, diğerleri 20 px); kopya kısaltılmadı, T5'e özel dal yok. Ürün dili Türkçe
(cihazda doğrulandı); EN / RTL yalnız-test vekilleri — sevkiyat dili desteği iddiası değil. Doğrulamanın tamamı
entegrasyondan ÖNCE tamamlandı (yukarıda; PROJECT_STATUS §4.36) — odak suite 328 / 328, taban farkı 141 → 0 FAIL,
mutasyon 19 / 19 uygulanabilir ve 1 eşdeğer, inceleme 0 BLOCKER / 0 HIGH, son kabul edilen tam masaüstü kapısı
`0c0dc09`'da 53 / 53 temiz (6800 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2), Samsung A36 `0c0dc09`'da GEÇTİ;
entegrasyon ve bu doküman eşitlemesi sırasında hiçbir kapı yeniden koşulmadı. Eski açık madde (6) **FIXED + MAIN by
TASK/056** — T5 hedef kartı kırpması `Büyük Dumpl…` KAPANDI.

**Product Vision V3 — AKTİF (owner, 2026-10-06; [GitHub Issue #1](https://github.com/oguzhanbilgi/Squishy-Merge/issues/1)).**
Release Readiness **PAUSED / YELLOW**: aşağıdaki release adımları Product Vision V3 turu (TASK/057–065) bitene kadar
bekler. Yol haritası: TASK/057 UI System V3 + küresel gezinme → 058 Ana Sayfa V3 → 059 Harita V3 → 060 Gameplay
HUD V3 + ödüllü güçler → 061 Günlük & Görevler V3 → 062 Mağaza V3 + Başlangıç Paketi → 063 Meydan Okuma merkezi → 064
Koleksiyon / Profil / Ayarlar cilası → 065 tam UX tutarlılığı + Samsung A36 kabulü → release yeniden. Her büyük UI
görevi üretim ekran görüntüsü + owner görsel onayı olmadan main'e alınmaz.
**TASK/057 — TAMAM + MAIN** (`84964af`; owner / ChatGPT görsel onayı APPROVED; ff-only `d5237bf → 84964af`) — §4.37.
~~**Şimdiki adım:** bu doküman eşitlemesinin (`docs/057-main-sync`) owner onayıyla main'e alınması~~ → main'de `28a5bf1`.
~~**Şimdiki adım:** owner TASK/058 görsel incelemesi~~ → görsel yön ONAYLANDI; K1–K9 kilitli; K9 adayı (`6de0410`) A36
GEÇTİ; owner A36 elle denemesi → **K10 TEXT-LIGHT / ICON-FIRST** uygulandı, masaüstü + gerçek A36 kapısı GEÇTİ.
~~**Şimdiki adım:** owner TASK/058 text-light görsel incelemesi~~ → **APPROVED** (yalnız Ana Sayfa V3); **TASK/058 — TAMAM +
MAIN** (`7025bd4` + bu doküman eşitlemesi) — §4.38.
~~**Şimdiki adım:** **TASK/059 Harita V3** — YENİ bir Claude oturumunda, owner başlatınca (BAŞLAMADI).~~ → başladı.
~~**Şimdiki adım:** owner TASK/059 görsel incelemesi~~ → görsel yön güçlü bulundu (ChatGPT), D1–D7 yanıtlandı ve uygulandı,
gerçek A36 kapısı GEÇTİ; owner görsel tasarımı onayladı, QA kilit gözlemi açıklandı (QA-only vitrin ön ayarı, §4.39).
~~**Şimdiki adım:** owner **TASK/059 son onayı**~~ → **APPROVED** (yalnız Harita V3); **TASK/059 — TAMAM + MAIN**
(ff-only `f6dcf29 → f13fa9c` + bu doküman eşitlemesi) — §4.39.
~~**Şimdiki adım:** **TASK/060** (ödüllü güçler + oyun HUD V3) — owner başlatınca (BAŞLAMADI).~~ → başladı.
~~**Şimdiki adım:** owner **TASK/060 görsel incelemesi + ekonomi kararı**~~ → owner görsel onayı + elle A36 testi
**APPROVED / PASS**, gerçek A36 cihaz kapısı GEÇTİ, tam masaüstü kapısı 59 / 59; ekonomi: güç başına 2/gün korunuyor, reklam
kaynaklı Hamur enflasyonu değerlendirmesi TASK/062'ye ertelendi; **TASK/060 — TAMAM + MAIN** (ff-only `75fe3f3 → 27b60e5` +
bu doküman eşitlemesi) — PROJECT_STATUS §4.40.
~~**Şimdiki adım:** **TASK/061** (Görevler ödül alma / devir) — owner başlatınca (BAŞLAMADI).~~ → başladı (2026-10-12).
~~**Şimdiki adım:** owner **TASK/061 görsel incelemesi** (`build/qa_061_owner_review/TASK061_OWNER_REVIEW.zip`; kararlar
D1–D6 — PROJECT_STATUS §4.41) → onaydan sonra ayrı onayla gerçek Samsung A36 kapısı (yalnız QA paketi) → main
entegrasyonu (ayrı adım).~~ → owner görsel onayı APPROVED + elle A36 testi PASS (2026-10-12); kayıt güvenliği
sertleştirmesi dalda (`b26e63a`, VERIFIED).
~~**Şimdiki adım:** owner'ın **TASK/061 main entegrasyonu** kararı (ff-only, ayrı onay — GO/NO-GO raporu).~~ → owner
onayıyla ff-only `60f6202 → fab7095` + bu doküman eşitlemesi; **TASK/061 — TAMAM + MAIN** (PROJECT_STATUS §4.41).
~~**Şimdiki adım:** **TASK/062** (Mağaza V3 + Başlangıç Paketi + ertelenen ekonomi değerlendirmesi) — owner başlatınca
(BAŞLAMADI).~~ → başladı (2026-10-13): Phase 0 denetimi (`build/qa_062_phase0/`) + Phase 1A Mağaza V3 + satın alma kayıt
güvenliği dalda UYGULANDI (commit / main YOK).
~~**Şimdiki adım:** owner **TASK/062 Phase 1A görsel incelemesi**~~ → owner inceledi (2026-10-14): yön korunur, dört
küçük düzeltme + P6 → Phase 1A.1 uygulandı (dalda, commit YOK).
~~**Şimdiki adım:** owner **TASK/062 Phase 1A.1 görsel incelemesi**
(`build/qa_062_phase1a1/TASK062_PHASE1A1_VISUAL_REVIEW_SMALL.zip`; kararlar P1–P7 — PROJECT_STATUS §4.42) → onaydan sonra ayrı onaylarla commit, gerçek Samsung A36 kapısı (yalnız QA paketi),
main entegrasyonu; Phase 1B (Başlangıç Paketi + Billing) owner kararlarıyla.~~ → owner Phase 1A.1 görsellerini onayladı,
gerçek A36 kapısı (1A.2) + Android export zemin düzeltmesi (1A.3 / 1A.4) tamamlandı, owner elle A36 7 / 7 PASS
(2026-10-18); Phase 1A yerel dalda commit edildi (push YOK, main DEĞİŞMEDİ).
**Şimdiki adım:** owner kararı — TASK/062 Phase 1A **main entegrasyonu** (ayrı onay; push / merge yapılmadı) ve
**Phase 1B** (Başlangıç Paketi + Play Billing; UYGULANMADI, owner kararları gerekli). *(Sonra, 2026-10-21:
Phase 1B, 8 ürünlük billing ve EN / TR yerelleştirme `sprint/integration-wave4`'te (`0b4131e`), bayrak KAPALI; main
entegrasyonu ayrı owner onayı — yukarıdaki madde 9 ve Current state RC1 maddesi.)* Sonraki sahiplik:
TASK/062 Mağaza / Başlangıç Paketi (+ ertelenen ekonomi değerlendirmesi: reklam kaynaklı
Hamur enflasyonu — PENDING) · TASK/063
Meydan Okuma · TASK/064 kalan cila (Koleksiyon / Profil / Ayarlar; banner'sız kabuk payı notu dahil). Açık doküman takibi
(owner izni gerekir): GAME_DESIGN §12.1'deki eski "16:9'da zemin dikeyde ≤ %4 sıkıştırılır" ifadesi (TASK/059'dan beri harita
sıkıştırılmaz). TEXT-LIGHT / ICON-FIRST bu görevlerin varsayılan yönüdür; her ekran yine kendi owner görsel onayını ister.
Release PAUSED.

**Sıradaki ürün / stabilizasyon görevi owner seçimi** — bilinen, izlenen açık ürün maddesi kalmadı (0; ürünün hatasız
olduğu iddia edilmez); otomatik bir sonraki ürün düzeltme görevi tanımlı değil, TASK/057 OLUŞTURULMADI. *(Sonra
(2026-10-06): owner Product Vision V3'ü başlattı — TASK/057 tamamlandı ve main'de `84964af`, yukarıda.)* TASK/052 takip
gözlemleri yalnız NOT (görev değil): trafik sonrası canlı elde tutma / ARPDAU
incelemesi; isteğe bağlı daha güçlü ilk gün koruması A/B testi; native yetim yeniden yükleme temizliği; native banner iş
parçacığı yarışı incelemesi; yayından önce üretim TEEN / uyum yeniden incelemesi; mediation / bidding / hesap tarafı
iyileştirme; App Open yalnız ileride gerçek bir yükleme / bekleme yüzeyi olursa.

Açık, owner kararı bekleyen ayrı maddeler — **şu an 0 AÇIK ürün maddesi** (bilinen, izlenen; ürünün hatasız olduğu
iddia edilmez; (1) TASK/051, (2) TASK/052, (3) TASK/053, (4) TASK/054, (5) TASK/055, (6) TASK/056 ile kapandı —
aşağıda). TASK/054
incelemesinin kayda geçirdiği önceden var olan gözlemler *(→ TASK/055 ile düzeltildi — main'de `e0c1a71`, §4.35; Android
13+ çok parmaklı tek-işaretçi iptali motor sınırı olarak kalır)*: aynı motor sınıfı başka ekranlarda — Profil vitrin
yuvası (basılı + GERİ → gizlemedeki bayat tıklama Koleksiyon detayını açabilir; statik çıkarım), Profil dişlisi /
KOLEKSİYONA GİT ve benzer GUI kontrolleri, Harita kontrolü / düğümü (aşağıda); Mağaza SATIN AL ACTION_CANCEL bırakışında
Hamur harcar ((5)'in parçası); diğer genel GUI ACTION_CANCEL yolları ((5)); Android 13+ tek parmak iptali (POINTER_UP +
FLAG_CANCELED) Godot'ya düz bırakış olarak gelir (motor sınırı). TASK/054 kapısının açığa çıkardığı önceden var olan
`age_gate_test` tarih fikstürü hatası (2026-10-05 haftası) yalnız-test düzeltmesiyle giderildi — main'de (`db5542f`,
§4.34). Meydan okuma güç düğmelerini gizleyip kilitlediği için (5)'teki Sarsıntı iptal hatası meydan okumayı etkilemez
*(→ (5) TASK/055 ile kapandı)*; meydan okumanın KENDİ gecikmeli sonucu deneme kimliğiyle korunur (TASK/047). TASK/051
incelemesinin kayda geçirdiği önceden var olan, kapsam dışı gözlemler (yalnız inceleme notu; owner kararı; düzeltilmedi,
görev açılmadı): Harita / Sonsuz düğümü işleyicisinde kapalı-ekran kapısı yok — basılı düğüm + Android GERİ, gizleme
anındaki sentetik tıklamayla level başlatabilir (statik çıkarım, yeniden üretilmedi; eski (4) ile aynı motor sınıfı —
TASK/054 onu yalnız Koleksiyon'da kapattı; TASK/051 sonrası bırakış düşmez) *(→ TASK/055 ile yeniden üretildi ve
düzeltildi — main'de `e0c1a71`, §4.35)*; Yeniden Başlat sırasında mola karartmasında basılı kalan parmak, mola o parmak
kalkmadan yeniden açılırsa kalkışında onu kapatır (gizli karartmanın parmak odağı; parça düşmez).
**Kapanan — main'de:** ~~(6) HUD hedef kartı T5 adını `Büyük Dumpl…` diye kırpar (önceden var olan kart, normal
Level 3'te de; T4 / T7 ve skor hedefli L8 / L10 da kırpılıyordu)~~ → **TASK/056** (`ee2778a`, §4.36 — FIXED + MAIN;
bileşen düzeyinde sınırlı ad sığdırma);
~~(5) genel GUI ACTION_CANCEL — modal / karartma iptal davranışı ve güç düğmesinin iptal edilen
dokunuşta çalışması (TASK/046.2 A36 kapısı gözlemi: Sarsıntı düğmesinde gerçek ACTION_CANCEL stoğu 1 → 0 tüketti;
§4.26), Mağaza SATIN AL iptal harcaması, Profil / Harita ve diğer sonuç doğuran GUI kontrollerinde bayat / iptal edilen
dokunuş eylemleri~~ → **TASK/055** (`e0c1a71`, §4.35 — FIXED + MAIN; sonuç doğuran kontrollerde `GestureGuard` pozitif
dokunuş sahipliği);
~~(4) basılı Koleksiyon kartı + Android GERİ sentetik bırakışı — basılı kart / detay düğmesi /
üst çubuk + GERİ, gizleme ya da ACTION_CANCEL sonrası bayat eylem (gizli albümde detay, kayıt yazması, Mağaza'ya / çift
gezinme), asılı basış (TASK/045.2)~~ → **TASK/054** (`88c8570`, §4.34 — FIXED + MAIN; Koleksiyon-yerel pozitif dokunuş
sahipliği);
~~(3) erteleme sürerken HUD Ayarlar açılırsa yeni round Ayarlar'ın altında başlar;
RESULT_DELAY / reklam beklemesinde açılan ya da bitişte açık Ayarlar sonucun üstünde kalır (görsel; TASK/049 Ayarlar'ı
bilinçli olarak kapatmazdı)~~ → **TASK/053** (`275c537`, §4.33 — FIXED + MAIN; terminal temizlik açık Ayarlar'ı
kapatır, kesinleşen round'da Ayarlar açılmaz);
~~(2) geçiş reklamı molası HİÇ bitmezse (çift SDK / yaşam döngüsü arızası) yöneticinin onay
zaman aşımı / öne dönüş payı molayı bitirene dek çıkış kapısı yoktur — hiç bitmeyen tam ekran reklam molası / çıkış
yok~~ → **TASK/052** (`c7e3ccc`, §4.32 — FIXED + MAIN; token'lı tam ekran kirası);
~~(1) `_start_level` 300 ms parmak yatışması kurmaz — "Yeniden Başlat" / TEKRAR / Harita
kartına hızlı çift dokunuşun ikincisi, ya da ertelenen yeniden başlatmada mola bittiği anda bitmiş board'da basılı
kalan parmağın bırakışı yeni round'a parça düşürebilir (önceden var olan)~~ ve ~~öneri: `_start_level`'da yatışma~~
→ **TASK/051** (`4bae821`, §4.31 — FIXED + MAIN);
~~(7) meydan okuma molada biter — aynı karede merge (fizik raporu bir sonraki adımda) meydan
okumayı açık molada meşru biçimde bitirebilir, mola meydan okuma sonucunun üstünde kalır (ÖNCEDEN VAR OLAN)~~ →
**TASK/050** (`8f9e259`, §4.30);
~~mola açıkken biten normal round'un sonucu açık molanın (ya da refill penceresinin) ALTINDA açılır, Android GERİ
yutulur~~ → **TASK/049** (`f6cd072`, §4.29); ~~normal RESULT_DELAY eski sonuç yarışı~~ (§4.24; çapraz kip —
gecikmedeki normal sonuç → meydan okuma — dahil) ve ~~geçiş reklamı açılış aralığı~~ → **TASK/048** (`b9ae345`,
§4.28; garanti sınırı yukarıda).

Her madde owner girdisi ister; hiçbiri tahmin edilmez ya da uydurulmaz.
Gizlilik politikası, upload anahtarı ve AdMob kimliklerinde repoda yalnız
yapılandırma değişir (checklist §3); 13–17 yaş bandı yönlendirmesi kod ister
(TASK/043). İmzalı AAB yalnız
`tools/release/release_android.sh check` **UPLOAD_CANDIDATE** dedikten sonra
üretilir → Play dahili test → **M10 — Play kapalı test.**

## Milestone tarihçesi (TARİHSEL)

> **Tarihçe — güncel durum DEĞİL.** Her madde yazıldığı anın durumunu anlatır
> ve öyle korunuyor. "pending", "YOK", "bekliyor", "merge izni bekliyor",
> "main'e birleştirilmedi", "telefon/ADB yok" gibi ifadeler o an doğruydu;
> buradaki milestone'ların HEPSİ sonradan kapandı ve main'de (bilinçli
> istisna: reddedilen `M8.6-03`). Bugün için yukarıdaki üç bölüme bak.

- **M8.5 → M9-01.1 — release/product stabilization, onboarding ve release
  hazırlığı** *(eski başlık: "Şimdi: M8.5 — release/product stabilization";
  zincirin tamamı tamamlandı)*
  - `M8.5-01` ✅ sandık ödül modeli %30 skin / %70 Hamur olarak kilitlendi,
    simulator production ile eşitlendi.
  - `M8.5-02` ✅ skin equip altyapısı: kazan → koleksiyonda seç → kaydet →
    oyunda uygulan döngüsü çalışıyor. **functional equip complete / final
    skin art pending** — skin renkleri hâlâ placeholder, bkz.
    `SKIN_ART_AUDIT.md`. *(Sonra kapandı: final skin sanatı M8.5-14.)*
  - `M8.5-03` ✅ dört tüketilebilir güç (Bomba / Büyütücü / Sarsıntı /
    Temizleyici), kalıcı envanter, hedefleme modu, stok-0 refill kancası.
    **functional power-ups complete / final power-up art pending** —
    ikonlar geçici, bkz. GAME_DESIGN §10. *(Sonra kapandı: gerçek güç
    ikonları + efektleri M8.5-08.)*
  - `M8.5-04` ✅ iki aşamalı devam (revive) altyapısı: taşma artık round'u
    doğrudan bitirmiyor, round başına 2 devam hakkı sunuluyor
    (FAIL → Devam #1 → FAIL → Devam #2 → FAIL → kesin kayıp). Board
    donduruluyor, devam edilince taşma bandı temizlenip 1.5 sn koruma
    açılıyor. **revive foundation complete / real rewarded ad pending** —
    AdMob YOK, buton yalnızca sinyal yayıyor, bkz. GAME_DESIGN §11.
    *(Sonra kapandı: AdMob ödüllü devam M8.9-01, A36'da TEST reklamıyla
    doğrulandı.)*
  - `M8.5-05` ✅ güç mağazası: dört güç Hamur ile alınabiliyor, fiyatlar
    simülasyonla seçildi (Sarsıntı 100 / Bomba 120 / Temizleyici 160 /
    Büyütücü 180). Yoğun oyuncunun 90 günlük Hamur fazlası 50.025 → 335.
    Satın almalar tek transaction. **Hamur mağazası tamam / rewarded refill
    ve IAP pending** — bkz. GAME_DESIGN §5.7. *(Sonra: ödüllü refill
    M8.9-01'de bağlandı; IAP v1'de yok — non-goal.)*
  - `M8.5-06` ✅ stok 0 refill akışı: oyun içi refill penceresi (reklam / Hamur),
    board refill sırasında donuyor, günlük ödüllü kota **1/gün (dört gücün
    toplamı)** olarak kilitlendi ve token'lı callback güvenliği eklendi.
    **UX + kota hazır / AdMob SDK pending** — bkz. GAME_DESIGN §5.7.3.
    *(Sonra kapandı: M8.9-01.)*
  - `M8.5-07` ✅ oyun ekranı görsel pası: owner'ın kullanılmayan candy
    zemini oyun arkasına (karartılmış) ve candy paneli iki oyun içi
    pencereye bağlandı, kap duvarları pastel oldu, dört gücün efektleri
    (kilitlenme halkası / yükselme parıltısı / toz / süpürme) ayrıştırıldı.
    Ayrıntı: PROJECT_STATUS §4.10.
  - `M8.5-08` ✅ final asset entegrasyonu: owner'ın ikinci ChatGPT partisi
    bağlandı — dört gücün gerçek ikonu, candy buton durumları (normal /
    seçili / pasif), gerçek gece zemini, bambu duvar + taban, kanatlı kalp
    pencere tepeliği ve dört gücün efekt asset'leri (uçan bomba, patlama,
    yükselme sütunu, toz, yıldız girdabı). Geçici metin işaretleri
    (`PowerUp.GLYPHS`) UI'dan kalktı. **Mekanik, ekonomi, fizik ve reklam
    kuralları DEĞİŞMEDİ.** Ayrıntı: PROJECT_STATUS §4.11.
  - `M8.5-09` ✅ tipografi ve görsel bütünlük pası: Baloo 2 (başlık/CTA)
    + Nunito (gövde/veri), OFL 1.1, resmi Google Fonts statik TTF'leri.
    Merkezi rol sistemi (`ui_theme.tres` type variation'ları +
    `scripts/ui/ui_type.gd`), tema proje geneli varsayılan oldu. Fontlarda
    olmayan Unicode işaretler (★☆ ✓ ●○ ve mağazada unutulmuş güç
    işaretleri) mevcut asset/metinle değiştirildi. **Mekanik, ekonomi,
    fizik ve reklam kuralları DEĞİŞMEDİ.** Ayrıntı: PROJECT_STATUS §4.12.
  - `M8.5-10` ✅ production UI kabuğu: tek tasarım sistemi
    (`ui_palette.gd` + `ui_theme.tres` StyleBoxFlat katmanları, candy-night
    zemin), commercial home (hero + cipler + büyük OYNA), ikonlu alt sekme
    çubuğu, kart tabanlı mağaza, albüm hissi veren koleksiyon, harita
    başlık/düğüm/cip pası, **Ayarlar** (gerçek ses efekti anahtarı,
    gizlilik, sürüm), mikro-etkileşimler (basış/pop/pencere/sekme geçişi),
    Android geri tuşu. Free Casual GUI paketinden yalnız 14 beyaz ikon
    alındı; butonlar/paneller reddedildi. **Gameplay, ekonomi, fizik,
    reklam kuralları DEĞİŞMEDİ.** Skin art hâlâ placeholder. Ayrıntı:
    PROJECT_STATUS §4.13.
  - `M8.5-11` ✅ dumpling teması + game feel: "fizik değiyor, sprite
    değmiyor" boşluğu ölçüldü (kök sebep: 1.3–1.4 en/boy sprite'ların
    geometrik-ortalama ölçeği dikeyde çapın %70–79'unu dolduruyordu;
    padding değil) ve **yalnızca görsel** tier başına scale/offset
    kalibrasyonuyla kapatıldı (yan yana −2 px, taban +1 px). **Collider,
    yarıçap, fizik, level, bag DEĞİŞMEDİ** — rig metrikleri before/after
    birebir. Düşüş gerilmesi, alt kenardan iniş squash + toz, merge
    çekim/parlama/açılış, "+N", tier 8 parıltısı, combo ısınması, tier ≤ 3
    sarsıntısız kamera, pembe rim-glow tehlike, hedef kutlaması. Kamera
    sarsıntısı global RNG'den ayrıldı (§7 #14 kapandı). Ayrıntı:
    PROJECT_STATUS §4.14.
  - `M8.5-12` ✅ level haritası patika yerleşimi: düz 5×2 grid kalktı, on
    düğüm harita art'ındaki yolu takip ediyor (aşağıdan yukarı zig-zag),
    programatik candy patika (tamamlanmış sıcak / gelecek soluk), dört
    düğüm durumu (kilitli / açık / sıradaki altın hale / tamamlanmış
    yıldızlı), açılış animasyonu (~0.7 s), Sonsuz Mod kalede altın kapı.
    **Level verisi, hedefler, yıldızlar, unlock kuralı DEĞİŞMEDİ.**
    Ayrıntı: PROJECT_STATUS §4.15.
  - `M8.5-13` ✅ skin sistemi temeli + koleksiyon vitrini: `SkinEntry`
    view model (owned/equipped/locked/price tek kaynak), `SaveManager`
    `skin_granted`/`skin_equipped` sinyalleri, `SkinData.preview_texture`
    (sanat için hazır kanca), önizleme artık gameplay materyaliyle gerçek
    dumpling (renkli daire placeholder'ı kalktı), koleksiyonda vitrin
    (büyük önizleme + Tak / Mağazaya Git), rarity parıltılı kartlar,
    kilitli kartta fiyat, mağazada "Sahipsin · Takılı". **Ekonomi, kayıt
    formatı, sandık, gameplay DEĞİŞMEDİ.** Tint verisi hâlâ placeholder ve
    önizlemede skinler birbirinden ayırt edilmiyor — owner kararı
    (SKIN_ART_AUDIT). Ayrıntı: PROJECT_STATUS §4.16.
  - `M8.5-14` ✅ final skin sanatı + production gameplay render: owner'ın
    20 önizleme PNG'si koleksiyon/vitrin/mağazaya bağlandı (512 px import,
    mipmap); gameplay'de tier sprite'ı korunup yalnız hamur gövdesi
    boyanıyor (8 üretilmiş gövde maskesi + `skin_body.gdshader`: luminans
    tabanlı recolor, 11 deterministik desen ailesi, gloss/pearl/sparkle,
    Legendary aura). 20 render profili `.tres` verisinde
    (`tools/make_skin_resources.py`). Eski hue-shift + `tint` silindi.
    QA: `tools/skin_gallery.gd`, `tools/skin_test.gd` 25/25. **Fizik,
    ekonomi, kayıt, id'ler DEĞİŞMEDİ.** Ayrıntı: PROJECT_STATUS §4.17,
    SKIN_ART_AUDIT.md.
  - `M8.5-15` ✅ final SFX + titreşim + ses game-feel: merkezi
    `AudioManager` olay tablosu (36 olay, gain/pitch/jitter/soğuma/kanal
    tavanı/öncelik/katman), 12 kanal + öncelikli kanal çalma (CRITICAL
    kesilmez), yerel ses RNG'si (global RNG'ye dokunmuyor — testle), SFX
    bus'ında HardLimiter, evrensel UI dokunuş ailesi, bırakma/iniş/merge
    gövde/tier 8/dört güç/ödül rarity'leri/pencereler için olaylar,
    `Haptics` statik servisi (LIGHT/MEDIUM/STRONG/SPECIAL, 70 ms spam
    penceresi, editor'de güvenli), Ayarlar → **Titreşim** anahtarı
    (kayıtta `haptics_enabled`), `tools/audio_test.gd` 45/45,
    `tools/audio_qa.tscn` dev sahnesi, `tools/audio_probe.gd` tepe ölçümü.
    **Ses SİSTEMİ production-ready; ÖRNEKLER DEĞİL:** 5 Kenney CC0 + 22
    sentez (`tools/make_sfx.gd`) GEÇİCİ, kulakla doğrulanmadı — şartname
    `docs/AUDIO_ASSET_REQUIREMENTS.md`. Android titreşimi cihazda
    doğrulanmadı (M9). **Fizik, ekonomi, skin, harita, kayıt semantiği
    DEĞİŞMEDİ** (yalnız `haptics_enabled` alanı eklendi). Ayrıntı:
    `docs/AUDIO_AUDIT.md`, PROJECT_STATUS §4.18. *(Sonra kapandı: geçici
    örnekler M8.8-02'de production seslerle değişti, owner hoparlör PASS;
    titreşim A36'da doğrulandı — M8.8-02.1.)*
  - `M8.5-16` ✅ ertelenmiş merge / round bitişi yarışı: aynı fizik
    adımında istenen merge (`_resolve_merge` call_deferred) round kesin
    bittikten ve `main._on_round_finished` merge_count'u örnekledikten
    SONRA çözülebiliyordu (kayıt ile GameState 1 farklı; revive_test
    aralıklı 102/103) — skor/yeni parça/efekt de üretiyordu. Düzeltme:
    `_resolve_merge` `_is_finished` iken çıkıyor; fail-pending (devam
    teklifi) bitiş DEĞİL, o yoldaki merge'ler aynen çözülüyor. revive_test
    +17 deterministik yarış kontrolü (**120/120**, 20 ardışık koşu).
    **Fizik, skor, ekonomi, kayıt formatı DEĞİŞMEDİ.**
  - `M8.5-17` ✅ skin render'ında tier kimliği: M8.5-14 shader'ı gövde
    rengini tamamen skin'den alıyordu (sprite yalnız luminans veriyordu)
    → skin takılıyken 8 tier tek renge dönüyordu (turuncu skin = turuncu
    kap). Düzeltme: **skin tier'ı değiştirir, yerine geçmez** — tier'ın
    kendi rengi çapa, skin `tint_strength` kadar karışır (Common 0.30 /
    Rare 0.35 / Epic 0.40 / Legendary 0.50; Gökkuşağı 0.40), ton kayması
    ≤ ~32°, uzak tonlarda ton çekimi söner (mavi tier altın skinde mavi
    kalır), doygunluk kısmen tier'a geri çekilir; desen/gloss/pearl/
    sparkle/aura skin kimliğini taşır. Gökkuşağı = tier tonu etrafında ince
    film salınımı (tek gradyan değil). **Sade = taban: materyal takılmaz,
    varsayılanla birebir.** `tools/skin_gallery.gd` 8 tier yan yana
    sayfaları + `tools/skin_tier_contrast.py` (ΔE ölçümü, 0 uyarı),
    skin_test 30/30. **İlk gerçek cihaz kapısı:** debug APK Samsung A36'ya
    kuruldu, Sade/Havuçlu/Ispanak/Altın/Gökkuşağı yığınları cihazda
    doğrulandı (build/qa_m8.5-17/). Bunun için
    `rendering/textures/vram_compression/import_etc2_astc=true` açıldı
    (Godot bu ayar kapalıyken Android export'u mesajsız reddediyor) ve
    yerel (gitignore'lu) `export_presets.cfg` yazıldı (paket adı geçici
    `com.example.squishymerge`, arm64, VIBRATE açık). **Fizik, ekonomi,
    kayıt, önizleme sanatı DEĞİŞMEDİ.** Ayrıntı: SKIN_ART_AUDIT §2.2,
    PROJECT_STATUS §4.19.
  - `M8.6-01` ✅ production UI temeli (Visual Cohesion Rebuild'in ilk
    işi): tek token kaynağı `scripts/ui/ui_tokens.gd`, LayerLab yapısal
    katmanı spike'tan **seçici** promote (`assets/visual/ui/core/`, 56 beyaz
    9-slice + 32 picto; renkli/RPG/brawler REJECT), `tools/make_ui_theme.gd`
    → `ui_theme.tres`'e 55 variation (M8.5 rolleri ve tipografi aynen),
    `UiKit` bileşen fabrikası, `tools/ui_system_gallery.tscn` (dev-only, 5
    sayfa), `tools/ui_foundation_test` 126/126, masaüstü 4 boyut + A36
    cihaz çekimleri. **Production ekranlar henüz sisteme geçmedi** — sırada
    M8.6-02 Gameplay Shell. Kaynak doküman: `docs/UI_VISUAL_SYSTEM.md`.
  - `M8.6-02` ✅ production gameplay shell: `GameplayLayout` bölge
    sözleşmesi (HUD 178 / BOARD esnek / STRIP 64 / BANNER seam v1'de 0) +
    fizik referans penceresinin Camera2D ile BOARD'a sığdırılması (zoom ≤
    1.2, **FLOOR_Y/fizik/kap ölçüleri DEĞİŞMEDİ**, girdi `screen_to_world`);
    tek parça HUD (`GameplayHud`: skor plakası, taç-level rozeti + hedef
    tier dokusu + nane ilerleme, krem Sıradaki plakası, ayarlar → board
    donar), `UiKit.power_slot` (bevel + owner güç sanatı + altın stok
    rozeti + cyan silahlı parıltı + stok 0'da nane "+"), iki sol + iki sağ
    slot, evrim şeridi (8 gerçek tier dokusu, ulaşılan/hedef işaretli),
    kap kabuğu (dış gölge, iç derinlik, 30 px görsel duvar, taban dudağı),
    danger rim aynı mekanikle kabuğa entegre; güç slotları `btn_circle`
    madalyon, evrim şeridi erik raf, sakin danger eşiği ince hat, "Taştı!"
    pembe candy plaka; cihaz üst güvenli payı (punch-hole) HUD'u aşağı
    iter. Eski serbest metin HUD /
    candy pill güç butonları gameplay'den kalktı (`CandyButton` diğer
    ekranlarda duruyor). `tools/gameplay_shell_test` 146/146,
    `tools/shell_shots` 10 durum × 4 boyut (build/qa_m8.6-02/). §7 #9
    (uzun ekran ölü alan / A36 örtüşmesi) kapandı. Samsung A36 cihaz
    kapısı geçti (build/qa_m8.6-02/device, logcat temiz). **Mekanik,
    ekonomi, fizik, skin render, ses DEĞİŞMEDİ.** Ayrıntı: UI_VISUAL_SYSTEM §13.
  - `M8.6-03` ✗ (dal `task/m8.6-03-home`, 7fbbb7b — **birleştirilmedi**):
    kart yığını + oyun-tarzı sekme çubuğu; owner "cilalı uygulama/dashboard,
    oyun hub'ı değil" dedi. Test/çekim altyapısı ve `hero_cta`/`card_button`/
    `safe_top` parçaları 03B'ye taşındı; görsel yön değişti.
  - `M8.6-03B` ✅ production Home **hub** (dal `task/021-home-hub-redesign`,
    A36 cihaz kapısı geçti, main 6f9db44): rakip referansın hub mimarisi, Squishy
    Merge'in kendi dünyası/karakterleri — **Home'da harita YOK**, sekme
    çubuğu Home'da GİZLİ. Üst: glossy ayarlar + seri pill'i · Hamur pill'i +
    nane "+". Logo. Sol/sağ yüzen candy madalyonlar (`HomeFeatureButton`,
    tek bileşen): Günlük (bildirim noktası → günlük penceresi; alınmışsa
    durum), Koleksiyon (takılı skin + 6/20 rozet + nane halka), Mağaza,
    Bonus sandık (owner sandığı + 49/75 rozet + altın halka → kural/ilerleme
    penceresi → OYNA). Büyük yüksek çözünürlüklü maskot (`hero_mascot.png`
    türevi) + hale/sahne ışığı/yer gölgesi + iki tier dumpling + pırıltılar;
    zemin Home'da daha az karartılır. Alt: kompakt level plakası (taç rozeti,
    Level N / 8/30 ★; sonsuzda rekor) + tek cyan OYNA → Harita. Uzun ekran:
    gök payı / sütun aralığı / maskot büyür. Para/reklam ürünü YOK (billing
    yok). **03B.1 final polish (2026-09-16):** ayarlar butonu "oturmadı"
    → kök neden HUD v5 köşe reçetesinin pişmiş gölge/halka kayıt hatası
    (UI_VISUAL_SYSTEM §14.5), Home'a düz plakalı `home_icon_button`; üst
    pill'ler koyu cipten HUD v5 lavanta glossy `home_pill`'e (56 px tek
    satır, ortak merkez); level plakası → OYNA'ya bağlı lavanta pill + altın
    taç madalyonu; uzun ekranda sütunlar hero yanına yayılır, OYNA yukarı,
    bantta pırıltılar; yeni oyuncuda "Seri başlasın"; HUD "SIRADAKİ".
    **03B.2:** OYNA altta ORTADA ve büyük (480×96), hemen üstünde ortalanmış
    kompakt level pill'i (owner: yan yana düzen OYNA'yı ikincil gösteriyordu).
    `tools/home_ui_test` 207/207 (6 pencere + A36), ui_foundation 147/147,
    ui_smoke 72, shell 147; `tools/home_shots` 10 durum × 4 boyut + A36
    simülasyonu (build/qa_m8.6-03b-final/, play_cta/). **Ekonomi, ilerleme, günlük ödül kuralı,
    kayıt şeması, gameplay HUD v5 yerleşimi DEĞİŞMEDİ** (HUD'da yalnız
    "SIRADAKİ" yazımı). **A36 cihaz kapısı geçti, owner onayladı, main'e
    alındı (6f9db44).** Ayrıntı: UI_VISUAL_SYSTEM §14.
  - `M8.6-04` ✅ production **journey map** (dal `task/022-map-production-ui`,
    A36 cihaz kapısı geçti, owner onayladı, main'e alındı af3af5c): Home'daki OYNA'nın ilk durağı, owner'ın
    candy dünyası kahraman. Üst satır `ScreenTopBar` (yeniden kullanılabilir:
    oturmuş geri → Ana Sayfa · pembe "HARİTA" kurdelesi · Hamur pill'i + nane
    "+" → Mağaza); sekme çubuğu Harita'da da GİZLİ (`_tabs.visible = tab >= 2`),
    dünya tabana kadar. Eski tam ekran karartma yerine kenar vignette + üst
    haze; punch-hole'da dünya güvenli payın altından başlar (bant = zeminin
    üst satırları). On level + Sonsuz tek bileşenden (`MapLevelNode`, 5 durum:
    tamamlanmış cyan + yıldız / sıradaki ×1.14 altın halka + nefes alan hale +
    "OYNA" plakası / kilitli lavanta + owner kilit, dokununca sallanır ve
    ASLA başlamaz / Sonsuz açık altın taç madalyonu + "Rekor N" / Sonsuz
    kilitli + "Level 10'u bitir"); perspektif çap 84→72, uzun ekranda büyür;
    patika 10 px candy + erik gölge + inci noktalar (tamamlanmış şeftali-altın).
    Konumlar 2/4/5 yola alındı, 8/9/10 aralığı açıldı. `tools/map_ui_test`
    127/127 (4 pencere + A36), `tools/map_shots` 10 durum × 4 boyut + A36;
    ui_foundation 154/154 (+4 variation), home_ui 207/207 (çubuk Harita'da
    gizli), ui_smoke 72, shell 147, skin 30, audio 45, economy 100, refill 119,
    revive 120, bot L3 2/2 (build/qa_m8.6-04/). **Level verisi, unlock/yıldız
    kuralı, Sonsuz şartı, level başlatma yolu, ekonomi, kayıt şeması, fizik,
    Home, gameplay DEĞİŞMEDİ.** **A36 cihaz kapısı geçti (75f0e49):** tek
    kusur — punch-hole bandı dikişi — `flip_v` ile kapatıldı; rotalar,
    kilitli/sıradaki/tamamlanmış/Sonsuz durumları, açılış animasyonu ve
    logcat cihazda temiz (build/qa_m8.6-04/device/). Ayrıntı: UI_VISUAL_SYSTEM §15.
  - `M8.6-05` 🔶 → ✅ *(sonra: A36 kapısı geçti, main'e alındı `589377b`)*
    production **Mağaza** (PRE-DEVICE VISUAL REVIEW, dal
    `task/023-shop-production-ui`, main af3af5c üzerine): eski koyu satır
    listesi / neon pill / alt sekme çubuğu kalktı; dikey casual-game dükkânı:
    `ScreenTopBar` (geri → Ana Sayfa · pembe "MAĞAZA" · Hamur pill'i **"+"
    YOK** — Mağaza zaten "+"ın hedefi), gerçek ScrollContainer (üst satırın
    altından kayar, düz koyu bant + solma), `UiKit.section_header` plakaları
    (GÜÇLER / SKİNLER), 2 sütun grid (kart 328×372): 4 × `ShopPowerCard`
    (lavanta-krem gövde = HUD güç tepsisi tonu; candy kuyu + vurgu halesi
    içinde owner güç sanatı 88 px, ad, gerçek mekanik amaç, Hamur fiyatı,
    cyan candy SATIN AL 64 px, altın "Stok ×N" rozeti) + 20 × `ShopSkinCard`
    (krem gövde; canlı `SkinSwatch` önizleme, rarity halkası/hale/pırıltı —
    Common/Rare/Epic/Legendary, Legendary sıcak altın-krem —, rarity etiketi,
    fiyat veya "Koleksiyon'da tak" ipucu + SAHİPSİN (açık nane) / TAKILI
    (nane) plakası). Durumlar: normal / basılı / **Hamur yetmiyor** (soluk
    cyan `CYAN_MUTED` buton, koyu pembe fiyat, dokununca sallanma + kartın
    altında pembe plaka — sessiz değil, bedava para yok) / başarı (pop +
    pırıltı + nane plaka + bakiye). Onay penceresi `UiKit.modal_frame`
    (ürün sunumu + "Bakiye 335 → 215").
    Satın alma yalnız kanonik tek transaction (`PowerUpEconomy.purchase` /
    `Shop.purchase`); Mağaza skin TAKMAZ. Sekme çubuğu artık yalnız
    Koleksiyon'da (`_tabs.visible = tab == 2`). `tools/shop_ui_test` 174/174
    (4 pencere + A36), ui_foundation 162/162 (+7 variation), ui_smoke 72,
    economy 100 (mağaza kontrolleri yeni karta uyarlandı); `tools/shop_shots`
    17 durum × 4 boyut + A36 (build/qa_m8.6-05/). **Fiyatlar (100/120/160/180,
    50/150/400/900), ödüller, kayıt şeması, skin equip kuralı, gameplay, Home,
    Harita DEĞİŞMEDİ.** Sahte monetizasyon YOK. **Telefon/ADB kullanılmadı;
    owner görsel onayı + cihaz kapısı bekliyor.** Ayrıntı: UI_VISUAL_SYSTEM §16.
    **05.1 görsel cila (2026-09-17, aynı dal, PRE-DEVICE):** yeniden tasarım
    değil, tek malzeme/odak pası — skin önizlemesi 164 (+%17), güç sanatı 96
    (+%9), kart 328×384, SATIN AL 60; kart yüzü (`UiKit.card_face`: kırpılmış
    beyaz radyal ışık + `popup_light` gloss bandı, gövde tonu korunur),
    karakterin arkasında rarity renginde düşük-alfa hale, Rare/Epic halkası
    daha okunur, Legendary aynen; stok rozeti kuyunun sağ üst omzuna (gameplay
    madalyonuyla aynı yer); bölüm plakası dudak + parlama; onay sunumu 190,
    X kurdele kuyruğundan ayrıldı ve krem halkayla oturdu (yalnız Mağaza).
    Ekonomi/kayıt/equip/rotalar DEĞİŞMEDİ. `tools/shop_ui_test` 212/212
    (06.3: SATIN AL üstünden sürükleme dizileri); QA `build/qa_m8.6-05.1/`.
    **06.3 (dbf9127, dal task/024):** SATIN AL butonundan başlayan dikey
    sürükleme cihazda 0 px kaydırıyordu (Button varsayılanı STOP →
    ScrollContainer basışı görmüyor) → iki kartın butonu `MOUSE_FILTER_PASS`
    + kaydırma başlayınca basış görseli bırakılır; sürükleme onay açamaz
    (BaseButton basışı iptal eder), temiz dokunuş tek onay. Satın alma yolu,
    fiyat, onay, yerleşim değişmedi; A36'da hedefli yeniden doğrulandı. **A36 cihaz kapısı geçti (6baafbd,
    2026-09-17):** debug APK 45.5 MB sızıntısız, native 1080×2340'ta üst
    satır punch-hole altında, kartlar/rarity/TAKILI okunur, kaydırma ve
    fling kararlı, onay X'i kurdeleye binmiyor; geçici kayıtlarla güç (335→215
    →35, stok 0 → 1 dahil), skin (1500→1350, auto-equip yok) satın alma ve
    Hamur yetmiyor yolu doğrulandı; owner kaydı byte-identical geri kondu;
    logcat 0 SCRIPT ERROR / 0 E godot / 0 FATAL. Cihaza özel kusur YOK.
    Owner manuel onayı + merge izni bekliyor (`build/qa_m8.6-05.1/device/`).
  - `M8.6-06` ✅ production **Koleksiyon** (DEVICE VERIFIED, dal
    `task/024-collection-production-ui`, main 589377b üzerine): eski M8.5-13
    albüm (lacivert plakalar, gri "?" silüet kartlar, 4 sütun, alt sekme
    çubuğu, ~141 px vitrin) kalktı; **premium karakter gardırobu**: sabit
    `ScreenTopBar` (geri → Ana Sayfa · pembe "KOLEKSİYON" · Hamur pill'i +
    nane "+" → Mağaza) → **sabit vitrin** (rarity halesi + candy kaide
    üstünde 296–320 px GERÇEK skin sanatı, nefes alır; ad; Türkçe rarity
    etiketi YAYGIN/NADİR/EPİK/EFSANEVİ + tek durum çipi; tek eylem yuvası:
    cyan **TAK** / **MAĞAZAYA GİT** ya da nane **TAKILI** plakası; KOLEKSİYON
    N/20 pill'i, 20/20 altın) → **kaydırılan galeri** (rarity bölüm plakaları,
    3 sütun ortalı sıralar, `CollectionSkinCard` 216×220 = `MOUSE_FILTER_PASS`
    Button: 20 skin katalog sırasında — **Varsayılan** (06.1, owner onayı
    sonrası) YAYGIN'ın üstünde ayrı 672×116 **ORİJİNAL taban şeridi** (koleksiyon
    skini değil, sayılmaz, fiyatsız; seçilir/takılır), kilitli kart da final
    sanat — buzlu gövde + kilit, fiyat kartta değil vitrinde; takılı kartta
    nane TAKILI, seçili kartta cyan halka). Kart dokunuşu yalnız SEÇER (kayıt
    değişmez); TAK → `SaveManager.equip_skin` (tek yazma); kilitli MAĞAZAYA
    GİT → Mağaza hedef karta kaydırır (`ShopScreen.focus_skin`). Koleksiyon
    satın ALMAZ. Alt sekme çubuğu (`tab_bar.*`) tamamen SİLİNDİ.
    `SkinData.rarity_display_name/upper` (iç ad değişmedi; Mağaza etiketi ve
    onay metni de Türkçe). Tema +2 variation. `tools/collection_ui_test`
    164/164 (4 pencere + A36), ui_smoke 74, shop_ui 199, home_ui 207, map_ui
    127, ui_foundation 164, shell 147, skin 30, audio 45, economy 100, refill
    119, revive 120, bot L3 2/2; `tools/collection_shots` 20 durum × 4 boyut
    + A36 (build/qa_m8.6-06/). **Ekonomi, fiyatlar, sandık, kayıt şeması,
    gameplay, Home, Harita, Mağaza kompozisyonu DEĞİŞMEDİ.** **A36 cihaz
    kapısı geçti (06.2, 2026-09-17):** debug APK 45.6 MB sızıntısız, native
    1080×2340'ta üst satır cutout altında ve kaydırmada 0 px, ORİJİNAL şeridi /
    rarity dili / 3 sütun / TAKILI okunur, karttan-sanattan-şeritten başlayan
    sürüklemeler kaydırır ve seçmez; geçici kayıtlarla seçim (yazma yok), TAK
    (tek yazma: yalnız `equipped_skin`), TAKILI dokunuşu (yazma yok), kilitli →
    MAĞAZAYA GİT (satın alma yok, Mağaza hedef karta kaydı), Varsayılan TAK
    (sayaç 4/20 sabit), 20/20 ödülsüz; owner cihaz kaydı byte-identical geri
    kondu; logcat 0 SCRIPT ERROR / 0 E godot / 0 FATAL / 0 ANR. Tek cihaz
    kusuru: aynı karede basış+bırakış üst satır geri butonunu kalıcı 0.94'te
    bırakıyordu (paylaşılan `UiMotion`) → dar düzeltme `1c82f94`, cihazda
    yeniden doğrulandı. Gözlem (değişmedi): Mağaza SATIN AL'dan başlayan
    sürükleme kaydırmıyor → 06.3 `dbf9127` ile kapatıldı (Mağaza maddesi).
    Push edildi; **merge izni bekliyor** (`build/qa_m8.6-06/device/`).
    *(Sonra main'e alındı: `0d248f4`.)*
    Ayrıntı: UI_VISUAL_SYSTEM §17.
  - `M8.6-07` ✅ **ikincil UI denetimi** (dal `task/025-secondary-ui-audit`,
    main 0d248f4 üzerine, yalnız araç + doküman; yeniden tasarım YOK, telefon/ADB
    YOK): kalan yedi runtime yüzeyi (Günlük, Bonus Sandık, Ayarlar, Mola, Round
    sonu, Devam, Refill) + Mağaza onayı (referans) envanterlendi;
    `tools/secondary_ui_shots.tscn` 48 durum × 4 pencere + A36 simülasyonu
    (`build/qa_m8.6-07/`: SECONDARY_UI_INVENTORY / AUDIT / DEPENDENCIES /
    ROADMAP + contact sheet'ler). Bulgu: üç pencere iskeleti (A `modal_frame`
    / B M8.5-08 candy panel + `CandyButton` / C koyu M8.5-10 panel); Ayarlar
    Gizlilik metni sabit çerçeveden taşıyor (shipped kusur); Round sonu
    İngilizce rarity + koyu panel + sınırsız aşağı büyüme; Devam/Refill'de
    birincil-ikincil CTA aynı. Sonuç: 1 production (Mağaza onayı), 2 cila
    (Mola, Bonus Sandık), 5 yeniden kurulum. Sıra: **M8.6-08** shell v2 +
    Ayarlar + Günlük + kapat oturması → **M8.6-09** Round sonu + sandık reveal
    → **M8.6-10** Devam + Refill + M8.5 kalıntılarının emekliliği (her biri
    A36 kapılı). Ayrıntı: UI_VISUAL_SYSTEM §18. ui_foundation 164, ui_smoke 74.
  - `M8.6-08` ✅ **pencere iskeleti v2 + Ayarlar + Günlük + Mola/Bonus
    Sandık cilası** (DEVICE VERIFIED, dal
    `task/026-production-secondary-shell`, denetim 2470231 üzerine):
    `UiKit.modal_shell` (aynı krem gövde/gloss/parıltı malzemesi; kurdele YA
    DA gövde içi Baloo başlık + owner tepeliği; X **her zaman oturmuş** —
    05.1 halkası + gölge, kurdele kuyruğuna binmez; gövde ScrollContainer'da,
    altlık sabit; pencere içeriği kadar büyür, güvenli tavanı aşınca gövde
    kaydırılır, metin küçülmez; `attach_dim_close` tek karartma anlamı =
    bırakışta, emülasyon olayı filtreli; `settings_row` + `settings_divider`),
    `StreakStrip` (7 gerçek düğüm: nane tik / altın odak + yıldız / lavanta,
    "+N" rozeti). **Ayarlar** yeniden kuruldu (tepelik + AYARLAR, 3 satır +
    nane anahtar 96×52 PASS, Gizlilik krem plakada açılır, sürüm + Kapat
    altlıkta) — **shipped taşma kusuru yapısal olarak kapandı** (5 pencere
    yapılandırmasında metin/sürüm/Kapat panelde; regresyon kontrolü). **Günlük**
    yeniden kuruldu (pembe candy kuyuda Hamur + altın pırıltılar, "+15 HAMUR",
    "N. GÜN", seri şeridi, AL kahraman CTA = kutlama → kapanır → Ana Sayfa
    yenilenir; alınmış durum "Bugünkü ödülünü aldın" + TAMAM; karartma
    dokunuşu artık kapatır). Mola/Bonus Sandık: oturmuş X, eylemler altlıkta,
    sandık altın kuyuda. Ayarlar katman 13 + `open_pause_menu` Ayarlar
    açıkken mola açmaz (tek odak). `modal_frame` ve Mağaza onayı DEĞİŞMEDİ
    (10 karede piksel piksel aynı). `tools/secondary_modal_ui_test` 102/102;
    tam kapı: ui_foundation 164, ui_smoke 74, home_ui 207, map_ui 127, shop_ui
    212, collection_ui 164, shell 147, skin 30, audio 45, economy 100, refill
    119, revive 120, bot L3 2/2; owner kaydı byte-identical; `build/qa_m8.6-08/`
    21 durum × 4 pencere + A36 + 11 contact sheet. **Ödül kuralı, seri/tarih
    mantığı, kayıt şeması, ayar yazma yolu, mola eylemleri, sandık kuralı,
    ekonomi DEĞİŞMEDİ.** Round sonu / Devam / Refill dokunulmadı; CandyButton /
    panel_candy / UiPalette / eski ikon klasörü onlar için duruyor (M8.6-10).
    **Owner masaüstü görsel onayı verildi; A36 cihaz kapısı geçti (M8.6-08.1,
    2026-09-18, 3d682e6):** debug APK sızıntısız, native 1080×2340'ta dört
    pencere keskin ve oturmuş X'li, Gizlilik taşması cihazda da yok, anahtarlar
    yalnız kendi alanını yazdı, Günlük claim yalnız kanonik açılış yolunda tam
    bir kez (AL yazmıyor, ikinci claim yok, otomatik açılış çift değil), Mola /
    Sandık / Mağaza onayı rotaları aynı, tek odak kuralı dokunmayla aşılamıyor,
    logcat 0 SCRIPT ERROR / 0 E godot / 0 FATAL / 0 ANR, owner cihaz kaydı
    byte-identical geri kondu; cihaza özel kusur YOK, runtime değişmedi.
    Dal push edildi — **merge izni bekliyor** (`build/qa_m8.6-08/device/`).
    *(Sonra main'e alındı: `2f74a3d`.)*
    Ayrıntı: UI_VISUAL_SYSTEM §19.
  - `M8.6-09` ✅ **production Round sonu / level tamam / kayıp / ödül reveal**
    (DEVICE VERIFIED, dal `task/027-production-round-result`, main
    2f74a3d üzerine): oyundaki son koyu M8.5-10 sayfası (yarı saydam lacivert
    panel — HUD plakası içinden okunuyordu —, 80 px sandık satırları, İngilizce
    rarity, gerilmiş banner, neon buton + "Level listesi", yalnız aşağı büyüyen
    kutu) kalktı. Tek bileşen üç mod (`UiKit.modal_shell` 600, X yok, **sabit
    `hero`** + kaydırılan `body` + sabit altlık): **WIN** tepelik ×1.18 + altın
    kontur + gövde içi altın kurdele "LEVEL 4 TAMAM!" + yay üstünde üç owner
    yıldızı (0.2 s arayla pop + pırıltı) + yeni kilit rozeti (yalnız bu round
    açtıysa; L10'da "SONSUZ MOD AÇILDI") + **HARİTA** kahraman CTA / TEKRAR OYNA;
    **FAIL** lavanta kurdele "OLMADI", üç yumuşak lavanta kontur yıldız (türev
    `icon_star_empty_soft`), teşvik satırı (ulaşılan tier'a göre), **TEKRAR
    DENE** kahraman / HARİTA; **ENDLESS** "YENİ REKOR!" (altın) / "TUR BİTTİ",
    skor kahraman çipi, REKOR çipi, TEKRAR OYNA / HARİTA. `ResultRewardCard`
    (528×128; skin 176): owner sandığı kapalı→açık (`RewardGem` kalibre
    katmanları), Türkçe rarity etiketi, "+25 HAMUR"; **skin kartında** sandık
    söner ve GERÇEK final sanat 140 px krem kaidede pop'lar + pembe "YENİ SKİN"
    + "Koleksiyon'a eklendi"; geri düşüş "+60 HAMUR" + "Epik skinlerin tamamı
    sende" (skin verildi denmez, iç terim yok); teselli sandıksız lavanta kuyu.
    Altlık çipleri SKOR · HEDEF (+skor satırı) · HAMUR (kanonik bakiyeye sayarak
    varır). 5+ ödülde gövde kaydırılır, altlık/CTA sabit, kartlar dokunma hedefi
    değil (sürükleme kaydırır). Karartma α .74. Main: `show_result`'a salt-okunur
    `newly_unlocked` / `reached_tier`; RESULT_DELAY aralığında mola kilidi
    (eskiden açılan mola sonucu haritanın üstünde bırakabiliyordu). **Yazım
    yolu, sandık kuralı, teselli, yıldız formülü, rotalar, Android geri (yok
    sayılır), devam/refill DEĞİŞMEDİ**; sonuç ağacı kayda yazmaz (kaynak
    taraması + byte kontrolü). `tools/result_ui_test` 226/226 (yapı, kazanma,
    kayıp, ödüller, 6 ödül taşma + sürükleme, kayıt güvenliği + gerçek kayıp
    yolu, rotalar, L10/Sonsuz, devam sırası, 5 yapılandırma, performans);
    `tools/result_shots` 31 kare × 4 boyut + A36 (build/qa_m8.6-09/ before/after
    + 11 contact sheet). Owner masaüstü görsel incelemesini onayladı; **A36
    cihaz kapısı (M8.6-09.1) GEÇTİ, runtime değişmedi**: SM-A366B / Android 16
    / 1080×2340, APK c3c6a0d ağacından (45 620 684 B, 787 girdi, sızıntı 0),
    kabuk cutout'un 167+ px altında ve nav bölgesinin üstünde, HUD karartmada
    %31 (krem gövdeden yazı okunmuyor), yıldız arası ölçülen 207 ms, dört
    rarity + dört skin kartı net, 3/4/5/6 ödül (5 = gerçekçi tavan, cihazda
    kaydırma bile gerekmiyor), kart üstünden sürükleme/fling kaydırıyor,
    gerçek kanonik kazanma yolu tam bir kez yazdı (Hamur 100→110, kilit 1→2,
    yıldız {1:3}), teselli +5 bir kez, ikinci `_finish`/`show_result` kopya
    üretmedi, Android geri yok sayıldı (0 px fark), RESULT_DELAY mola yarışı
    ve Devam→Sonuç sırası doğrulandı, reveal profili ort. 8.8–12.2 ms,
    15 s boşta düğüm/PSS sabit, logcat 0/0/0/0; owner kaydı byte-identical
    geri kondu. İki izleme maddesi (kaydırmada üst kenar kırpması, reveal
    öncesi boş krem gövde) cihazda ölçüldü, dikkat dağıtıcı bulunmadı →
    değişiklik YAPILMADI (zaman çizelgesi kanıtı `build/qa_m8.6-09/device/`).
    Ayrıntı: UI_VISUAL_SYSTEM §20, cihaz notları
    `build/qa_m8.6-09/device/DEVICE_GATE_NOTES.md`.
  - `M8.6-10` ✅ **production Devam (revive) + stok 0 Refill + M8.5 kabuğu
    emekliliği** (DEVICE VERIFIED, dal
    `task/028-production-revive-refill`, main 306dea5 üzerine): son iki M8.5-08
    candy paneli (`panel_candy` gerilmiş + mavi yıldızlı `CandyButton` pill'leri,
    birincil = ikincil) kalktı. **Devam:** `modal_shell` 560 + owner kanatlı-kalp
    tepeliği + "DEVAM ETMEK İSTER MİSİN?", DEVAM HAKKI plakası (owner
    tepeliğinden türetilen `icon_heart_revive` × 2: kalan renkli / kullanılmış
    soluk + "2 / 2", sahte yuva yok), cyan DEVAM ET kahraman (film pictosu,
    "Reklam izle") / lavanta BİTİR; **sağlayıcı yokken DEVAM ET PASİF + "Ödüllü
    reklam henüz bağlı değil."** (aktif görünüp reddeden buton yok), talep
    açıkken kilitli ("Reklam isteniyor…"), X yok / karartma kapatmaz / Android
    geri yok sayılır (değişmedi). **Refill:** pembe kurdele "STOK BİTTİ" +
    oturmuş X, gücün GERÇEK sanatı 112 px candy kuyuda (gücün vurgu rengi) +
    ad + "STOK ×0", iki ayrı kimlikli kart: ÖDÜLLÜ REKLAM (lavanta film kuyusu,
    "Bugünkü hakkın: 1/1", cyan REKLAM İZLE) · HAMURLA AL (altın Hamur kuyusu,
    "120 Hamur" + "Bakiyen: 335", nane SATIN AL); pasif seçenek = pasif buton +
    kartta sebep; KAPAT; **Android geri artık Kapat** (M8.6-07'nin tek boşluğu,
    regresyon testli). **Politika DEĞİŞMEDİ:** 2 devam/round (board sayacı),
    devam yalnız ödül callback'i ile; ödüllü refill 1/gün DÖRT gücün toplamı,
    yalnız `RewardedPolicy.grant` tüketir; fiyatlar `PowerUpEconomy` 100/120/
    160/180 (UI'da sayı yok); tek transaction; pencereler kayda yazmaz; sahte
    reklam / AdMob / billing YOK. **Emeklilik:** `CandyButton`, `UiPalette`,
    `panel_candy.png`, `cta_button_*` / `power_button_*`, `assets/visual/ui/
    icons/` (14 Free Casual GUI türevi — EULA endişesi kapandı) ve
    `make_pack_icons.gd` silindi (production `scripts/`+`scenes/` taraması 0
    referans, testle); `UiType` (game_board "+N"), `UiIcons`, tepelik ve
    temadaki M8.5 rolleri kaldı (UI_VISUAL_SYSTEM §21.6). `UiKit.set_cta_enabled`
    (pasif kahraman CTA'nın yazı/pictosu). `tools/revive_refill_ui_test`
    266/266 (kaynak, devam durumları + işlem sınırı + geri + BİTİR→sonuç sırası,
    dört güç + fiyat + Hamur, ödüllü + paylaşılan kota, satın alma tek
    transaction + çift basış, kapanış yolları, 5 yapılandırma, performans);
    refill 119, revive 120, secondary_modal 102, ui_foundation 165;
    `tools/revive_refill_shots` 17 durum × 4 boyut + A36 (build/qa_m8.6-10/
    before/after + contact sheet'ler). Owner masaüstü görsel incelemesini onayladı;
    **A36 cihaz kapısı (M8.6-10.1, 2026-09-19) GEÇTİ, runtime değişmedi:** SM-A366B /
    Android 16 / 1080×2340, APK 40bab45 ağacından (44 800 970 B, 743 girdi, sızıntı 0,
    emekli asset'ler APK'da YOK), Devam paneli cutout'un 557 px altında / Refill kurdelesi
    376 px altında ve altlık nav bölgesinin 374 px üstünde (kaydırma yok), 2/2 ↔ 1/2 net,
    sağlayıcısız pasif CTA'lar okunur ve dokunuşa/karartmaya/geri ×3'e kapalı (0 talep),
    test sağlayıcısıyla talep tam bir kez / callback tam bir kez / 3. devam yok, gerçek
    taşma → BİTİR → 836 ms boşluk → sonuç (teselli bir kez), Hamur satın alma 500 → 380 /
    stok +1 tek işlem (üçlü dokunuş dahil, güç başına fiyat, yanlış güç yok), ödüllü kota
    Bomba'ya verilince diğer üçünde 0/1 (dört gücün toplamı), sağlayıcı hatası / bekleyen
    talep + geri kota tüketmez ve geç callback reddedilir, geri / X / KAPAT / karartma yazma
    yok, gerçek build'de geçici kayıtla stok 0 tetik + satın alma (380 / bomb 1) + gerçek
    taşma → Devam → BİTİR (405 → 410) doğrulandı; 15 s dinlenmede düğüm/tween/PSS sabit;
    logcat 0/0/0/0; owner kaydı gate boyunca hiç yüklenmedi ve byte-identical geri kondu.
    Cihaza özel kusur YOK. Dal push edildi — **merge izni bekliyor**
    (`build/qa_m8.6-10/device/DEVICE_GATE_NOTES.md`). Ayrıntı: UI_VISUAL_SYSTEM §21.
    *(Sonra main'e alındı: `fd5dfab`.)*
  - `M8.7-01` ✅ **final gameplay experience denetimi** (dal
    `task/029-final-gameplay-audit`, main fd5dfab üzerine; YALNIZ araç +
    doküman, runtime/fizik/ekonomi/UI DEĞİŞMEDİ, telefon/ADB YOK):
    `tools/gameplay_audit_shots.tscn` (yeni dev harness) §25'teki 29 durumu
    fizik-karesi indeksli kare dizileri olarak çekti — 241 kare × {720×1280,
    1080×2340, 540×960, A36 simülasyonu} = 964 PNG, 0 SCRIPT ERROR, owner kaydı
    her koşuda byte-identical; senaryo başına ses/titreşim olayları, zamanlama
    (kare) ve masaüstü perf (fps tavansız duvar saati) `build/qa_m8.7-01/`
    (GAMEPLAY_FINAL_AUDIT / VFX_INVENTORY / AUDIO_HAPTIC_INVENTORY /
    POLISH_ROADMAP + 19 contact sheet + zoom'lar). **P0 yok:** taşma 90 kare
    = 1.5 s, sarsıntı koruması 72 kare = 1.2 s ve stack etmiyor, devam koruması
    ≈ 1.5 s, merge temas +1 kare, güçler skor vermiyor, tünelleme yok, yerleşince
    mikro hareket 0. **Tek kök-neden sunum kusuru:** `fx_ring.png` yumuşak DOLU
    parıltı, `fx_dot.png` İÇİ BOŞ halka (alfa profiliyle ölçüldü) — gameplay
    tüketicilerinin tamamı tersini varsayıyor → Sarsıntı 500–700 px sis
    lekesi, merge parlaması ince kontur, pop noktaları kabarcık, bokeh "○".
    Diğer P1: dünya "+N" etiketi yeni parçanın yüzünün içinde doğuyor
    (`radius(2)` sabit ofset) ve zincirde üst üste biniyor; Büyütücü'de
    anticipation yok, sütun parçanın arkasında, T7→T8 yükseltmede kral parıltısı
    ve SPECIAL titreşim yok (merge yolundan sapma); kazanma parıltısı kap
    ağzında, kazandıran merge'den 400–600 px yukarıda; T8 parıltısı GAME_DESIGN
    §1 "konfeti"sinin gerisinde. KEEP: düşüş/fizik, temas/gölge, tehlike
    mekaniği, güç sonrası koruma, HUD okunurluğu, kamera. Perf (masaüstü):
    en fazla tek kare 16.7 ms üstü (T8 merge + bomba + büyütücü + sarsıntı
    aynı karede: 19 ms), `_resolve_merge` 2.4–3.6 ms,
    board `_ready` 24–33 ms (level açılışında tek kare) — A36'da doğrulanacak
    liste raporda. Kapı: shell 147, ui_smoke 74, economy 100, refill 119,
    revive 120, audio 45, skin 30, contact_rig, bot L3 2/2. **Öneri: tek
    cila milestone'u M8.7-02 (efekt dili + etiket + Büyütücü + kazanma
    çapası) + A36 kapısı;** P2 listesi planlanmadı. Ayrıntı:
    `build/qa_m8.7-01/GAMEPLAY_FINAL_AUDIT.md`.
  - `M8.7-02` ✅ **final gameplay cilası — merge + güç efekt dili** (dal
    `task/030-final-gameplay-polish`, denetim 623717b üzerine; PRE-DEVICE
    VISUAL REVIEW; fizik/ekonomi/HUD/sonuç/Devam/Refill/RewardGem DEĞİŞMEDİ,
    P2 listesi dokunulmadı, telefon/ADB YOK). Yalnız beş P1: **(A) fx rolü:**
    `GameBoard.GLOW_TEXTURE`=fx_ring.png (dolu parıltı: merge parlaması, bokeh,
    toz), `RING_TEXTURE`=fx_dot.png (içi boş halka: güç halkaları),
    `PopEffect.DOT_TEXTURE`=fx_ring.png; ölçek yardımcıları görünür çapla
    (`_ring_scale`/`_glow_scale`, GLOW_VISIBLE 0.40 / RING_VISIBLE 0.72);
    Kenney ışık dokuları (parıltı/halka/yıldız/patlama) yalnız gameplay'de
    toplamsal `fx_light_additive.tres` materyalinde (siyah saçak → gri duman
    sorunu bitti); halkalar hedef çapına / kap genişliğine göre (Sarsıntı
    0.30→1.0 kap genişliği, eskiden 1.4–2.1 dolu sis); PNG'ler ve RewardGem
    aynen. **(B) dünya "+N":** doğan tier'ın yarıçapı + %25 + 14 px pay
    (T4 28 px, T8 43 px tacın üstünde), gerçek Label boyutuyla deterministik
    kısa ömürlü çakışma önleme (dikey kat, yan yana ise yana kayma, en fazla
    3 adım, canlı etiket listesi spawn'da budanır — yönetici/process yok).
    **(C) Büyütücü:** 0.15 s anticipation (kilitlenme halkası + hedefe bağlı
    yükleme sütunu, `upgrade` sesi dokunuşta) → dönüşüm; stok dokunuşta
    (kanonik), hedef pencerede `is_merging` kilitli, erteleme board tween'i;
    sütun önde (z 5) ve parçanın 1.7 r üstünde (yüz açık); T7→T8 kral
    parıltısı + SPECIAL (parite). **(D) kazanma çapası:** `_check_objective(
    anchor)` → patlama kazandıran merge/Büyütücü noktasında (eskiden kap ağzı,
    580–710 px yukarıda), çapasız tetik yığın tepesi. **(E) T8:** 4.0 r altın
    yıldız (%55 tam opak, 0.62 s) + fx_burst 8 kollu yıldız + çapraz beyaz
    yıldız + 120 ms sonra 14 kıvılcım; T8 pop noktaları altına kayar (bloom
    denendi, 1080'de T8 merge karesini 14→23 ms'ye çıkardığı için ÇIKARILDI). `tools/gameplay_feedback_test` 129/129; `gameplay_audit_shots`
    `polish` grubu (16 senaryo × 4 boyut, before/after) + 3 perf satırı;
    `build/qa_m8.7-02/` 9 contact sheet + rapor. **Owner masaüstü görsel
    onayı GEÇTİ (2026-09-20, T8 ~3 kare/50 ms parlaması "etki" olarak kabul;
    azaltılmadı).**
    **A36 cihaz kapısı (M8.7-02.1, 2026-09-20) GEÇTİ, runtime değişmedi:**
    SM-A366B / Android 16 / 1080×2340 / 120 Hz, üretim APK a3edb40 ağacından
    (44 801 208 B, 745 girdi, sızıntı 0, `fx_light_additive.tres` + tüm yeni
    semboller bytecode'da, harness yok), ayrı QA paketi
    (`tools/gameplay_device.tscn`, kendi veri dizini, sonda kaldırıldı).
    Merge T1/T3/T5/T7 fizik masaüstüyle aynı (temas→çözüm 3 kare), toplamsal
    parıltı Adreno'da temiz (saçak yok), +N 28/33/47 px üstte, etiket çakışması
    0 px², Sarsıntı halkası 144→480 px sis yok, Büyütücü dokunuş→dönüşüm 9–10
    kare, T7→T8 kral parıltısı + SPECIAL (OS `dumpsys vibrator_manager`:
    35+60 ms çiftleri hem merge hem Büyütücü'de, 32 ms MEDIUM, 18 ms LIGHT),
    yarış durumları (aynı hedef / başka hedef / mola / taşma / board silme)
    tek düşüş tek dönüşüm, koruma 72/91 kare, kazanma patlaması merge
    noktasında (d=0) üç rotada, gerçek Main kazanma → sonuç 0.82 s sonra tek
    kez; üretim paketinde gerçek dokunuşla iki L1 kazanma (patlama T4'te,
    sonuç, harita L2 açık, kayıt bir kez). Perf (aynı telefonda 623717b ile
    a3edb40 art arda, 3'er geçiş): ortalama 8.4 ms (vsync 120 Hz); merge
    karesi T3 23–24 → 17–23 ms, T8 26 → 19–24 ms, Büyütücü dokunuş karesi
    22–24 → 15–17 ms, many-effects 31–32 → 25–29 ms; >25 ms yalnız açılıştan
    sonraki İLK merge (her iki build'de 45–67 ms) ve level açılışı `_ready`
    (57–120 ms); 10× T8 / 10× Sarsıntı / 10× Büyütücü / 10× merge sonrası
    geçici düğüm 0, tween 0, statik bellek sabit, PSS 359→268 MB. Logcat
    0/0/0/0/0/0 (tek AdrenoVK satırı Android framework'ün kendi Vulkan
    örneği). Owner cihaz kaydı byte-identical geri kondu (md5 942aa5c3,
    sha256 9af78146, cmp), uygulama force-stop. Cihaza özel kusur YOK. Not:
    merge karesi ~23 ms (120 Hz'de 2–3 vsync) her iki build'de var — polish
    değil, ileride optimizasyon adayı. Dal push edildi — **merge izni
    bekliyor** (`build/qa_m8.7-02/device/DEVICE_GATE_NOTES.md`).
    *(Sonra main'e alındı: `0abd22b`.)*
  - `M8.8-01` ✅ **production ses kaynak denetimi + aday paleti** (dal
    `task/031-production-audio-audit`, main 0abd22b üzerine; YALNIZ Python
    araç + doküman, runtime/`AudioManager`/`Haptics`/GameBoard/`project.godot`
    DEĞİŞMEDİ, repoya ses import edilmedi, telefon/ADB YOK). Owner'ın indirdiği
    Kenney Impact / Interface / UI / Music Jingles (CC0) + Sonniss GDC 2026
    Part 9 (royalty-free, atıf yok, **AI eğitimi yasak**) paketleri
    `D:\dev\squishy-audio-source` altında (repo dışı, gitignore'lu
    `_audio_source/` DEĞİL) indekslendi: 715 dosya (368 OGG + 347 WAV, 8.0 GB),
    lisanslar paketlerdeki dosyalardan okundu, her dosyaya seçim ölçümleri
    (tepe/RMS/centroid/flatness/transient/bant payları/pitch yönü).
    `tools/audio_source_audit.py` (envanter) + `tools/audio_audition_export.py`
    (kısa liste → `build/qa_m8.8-01/auditions/<kategori>/` orijinal kopya +
    `auditions_normalized/` yalnız dinleme için −20 dBFS RMS eşitlenmiş kopya)
    izole venv ile (`squishy-audio-source\.venv`, numpy + soundfile; ffmpeg yok).
    Sonuç: 13 kategoride 164 aday (123 tekil dosya; STRONG/ALT/REF gerekçeli),
    `FINAL_AUDIO_PALETTE.md` (her olay için birincil + 2 alternatif + işleme),
    `MERGE_SOUND_FAMILY_BLUEPRINT.md` (4 kaynaktan tek merge ailesi: bubble pop +
    Kenney generic/plate gövde + tiny glass + bell chime, T8 = bell bloom + music
    box + arp kuyruğu; tier başına pitch/gain/katman/ofset), `HAPTIC_ALIGNMENT.md`
    (runtime eşlemesi olduğu gibi raporlandı — **fark:** T1–3 merge LIGHT,
    brief "yok ya da mevcut minimal" diyor; değiştirilmedi),
    `AUDIO_SOURCE_PROVENANCE.md`, `LISTENING_ORDER.md`, owner dinleme paketi
    `M8.8-01_audio_review_bundle.zip` (73.7 MB). Kritik ölçüm: mevcut
    `kenney_impact_soft_01.ogg` (iniş + merge gövdesi) enerjisinin %100'ü
    200 Hz altında → telefon hoparlöründe duyulmuyor; öneri Kenney
    `impactPunch_medium_001` / `impactPlate_*`. Müzik: kütüphanelerde uygun loop
    YOK (v1 non-goal zaten). Hiçbir ses kulakla doğrulanmadı — owner dinleme
    onayı sonrası M8.8-02 entegrasyon. Kapı: audio_test 45/45, ui_smoke 74/74
    (ui_smoke kaydı yazdı, owner kaydı byte-identical geri kondu).
    **01.1 owner dinleme kısa listesi (2026-09-20, aynı dal):** 164 aday owner
    için çok fazlaydı → `tools/audio_owner_shortlist.py` ile **43 dosya**
    (`build/qa_m8.8-01/owner_shortlist/NNN_ROL__orijinal-ad.wav`, yalnız gain
    eşitleme, kompresyon/EQ yok; 250 Hz–3 kHz telefon bandı payı ölçülüp
    raporlandı, seçim için kullanılmadı — metrik yalnız bariz sorunu eler,
    zevk gerektiren yerde gerçek alternatif kaldı). Merge ailesi BODY A/B/C ·
    SPARKLE A/B · LARGE BODY A/B · T8 BLOOM A/B · T8 TAIL A/B etiketli;
    gövde kaynakları telefon bandı ölçümüyle `impactPlate_light_003` /
    `impactPlate_medium_001` kardeşlerine kaydı (ince/parlak DEĞİL, aynı aile,
    daha çok orta bant). **STILL WEAK:** Sarsıntı ve sandık açılışı — sonra
    hedefli tek ses kaynaklanacak. `OWNER_LISTENING_GUIDE.md` (4 soru:
    yumuşak mı / 100 kez bıkar mı / dumpling'e yakışır mı / premium mi) +
    puanlama tablosu; paket `M8.8-01_OWNER_AUDIO_SHORTLIST.zip` (6.2 MB, 43
    ses + 4 doküman, 164'lük havuz yok). Runtime yine DEĞİŞMEDİ.
  - `M8.8-02` ✅ **production ses entegrasyonu + final SFX/titreşim hizası**
    (dal `task/032-production-audio-integration`, `task/031` 1dd9c1e üzerine =
    main 0abd22b → denetim → entegrasyon; PRE-DEVICE: masaüstü kapı geçti,
    telefon/ADB YOK, push/merge YOK). Owner'ın dinleme kararları uygulandı:
    **merge A (premium)** — POP (`Cartoon Bubbles Short`, iki kabarcık = iki
    varyant, kilitli 0.85→1.48 pitch) + tier bandı gövde havuzları (T1–3
    `impactGeneric_light`, T4–6 `impactPlate`, T7–8 `impactPunch_medium_001`) +
    T3+ cam parıltısı (+30 ms) + T5+ çan (+45 ms) + T8 bloom (+20) / müzik kutusu
    (+70) / kuyruk (+120 ms), T8 ilk 50 ms −14 dBFS = T5–6 ile aynı, 0.9 s uzun
    (gürültülü değil geniş); **Büyütücü C** dokunuşta yükseliş, dönüşümde ölçülü hava
    + merge ailesi (150 ms değişmedi); **drop C** (`impactGeneric_light_001`, iniş +
    −18 dB bırakma tik'i); **Bomba A** fırlatma/vuruş/+15 ms puf; **Temizleyici B**
    3 dilimlenmiş pop + altta süpürme; **win/fail B/B** (STEEL09 / PIZZI00); **sandık
    A** (mandal, owner kararı); Hamur `Ting Coins`; **UI** tek Kenney Interface
    ailesi (TAP/CONFIRM/BACK/ERROR); owner'ın reddettiği kategorilerde Claude seçimi:
    Sarsıntı = `Accept Boing Crunch` warble (375–1100 Hz, 0.45 s), tehlike =
    `impactWood_light_001/003` yumuşak ahşap tok, Legendary = onaylı katman
    kompozisyonu (bloom + kutu + yükselen kutu + kuyruk). 35 WAV 44.1 kHz/16-bit/mono
    (`tools/audio_production_build.py`, deterministik, `docs/audio/PRODUCTION_FILES.md`;
    22 sentez + 5 Kenney OGG + `make_sfx.gd` silindi; `.import` PCM). Runtime:
    `delay_ms` gecikmeli katmanlar (SceneTreeTimer, process yok, `stop_all`
    iptal), iç içe katman ağacı, fallback zinciri, `MERGE_RECIPE` tier tablosu.
    **Titreşim owner kararı:** normal merge T1–T3 YOK / T4–5 LIGHT / T6–7 MEDIUM /
    T8 SPECIAL (`Haptics.merge_tier`), güçler aynen; ses/titreşim hizası gövdede.
    Kanonik doküman: `docs/audio/AUDIO_SYSTEM.md` + `MERGE_SOUND_FAMILY.md` +
    `HAPTIC_MAPPING.md`; `AUDIO_AUDIT` / `AUDIO_ASSET_REQUIREMENTS` tarihsel işaretli;
    `CREDITS.md` + `docs/licenses/audio/`. `tools/audio_test` 116/116 (yeni suite),
    `tools/audio_event_render` 30 senaryolu entegre dinleme paketi
    (`build/qa_m8.8-02/audition/`). Kapı: gameplay_feedback 129, shell 147, ui_smoke
    74, result_ui 226, revive_refill_ui 266, economy 100, refill 119, revive 120,
    skin 30, bot L3 2/2; owner kaydı byte-identical. **Fizik, skor, ekonomi, güç
    mekaniği, kayıt şeması, görsel DEĞİŞMEDİ** (game_board.gd'de yalnız 3 ses/titreşim
    satırı). Sıradaki: owner masaüstü dinleme incelemesi → A36 cihaz kapısı.
    **A36 cihaz kapısı (M8.8-02.1, 2026-09-21) GEÇTİ — bir dar ses-only düzeltmeyle
    (`a60f501`):** SM-A366B / Android 16 (BP4A…CCZH1) / 1080×2340 / oyunda 120 Hz,
    üretim APK `de5be7b` ağacından (44 901 473 B, 761 girdi, sızıntı 0, tam 35 PCM
    örnek, SFX bus + limiter, yeni semboller bytecode'da, eski yok), ayrı QA paketi
    (`tools/audio_device.tscn`: gameplay_device üstüne komut başına SFX bus yakalama →
    WAV + tepe/kırpma, olay sayaçları + ilk-son çalma anı, kanal/bekleyen tavanı,
    titreşim zaman çizelgesi, ekranda 6 düğmeli owner dinleme paneli; sonda kaldırıldı).
    54 + 7 cihaz yakalamasında **0 kırpılmış örnek**; hoparlör merdiveni en gür 50 ms
    T1 −13.0 · T3 −12.8 · T4 −12.9 · T6 −13.7 · T8 −13.2 dBFS (T8 daha uzun, daha gür
    değil; bloom/kutu/kuyruk cihazda +20/+50/+99 ms). Titreşim merdiveni sink + OS
    `dumpsys vibrator_manager` ile kanıtlandı: T1–T3 hiç, T4/T5 18 ms, T6/T7 32 ms, T8
    35+60 ms (OS 34/35/51/48/51/74 ms, aynı anlar); 24 merge/0.4 s spam'de 12 kanal
    tavanı, limiter devrede, kırpma 0, 12 darbe bastırıldı. Gerçek yollar: Bomba
    (fırlatma → +290 ms vuruş + +22 ms puf, tek STRONG), Sarsıntı (tek MEDIUM),
    Temizleyici (süpürme + parça başına pop, tek LIGHT), Büyütücü T4→T5 +154 ms tek
    MEDIUM / T7→T8 +174 ms tam T8 yığını + tek SPECIAL, tehlike → fail + revive.
    Mute / titreşim kapalı / mola / board silme / stop_all / arka plan: yetim katman 0,
    pending 0, çökme 0. Perf 120 Hz ort 8.4 ms, T8 merge karesi 17.6–22 ms (M8.7-02.1 ile
    aynı bant). **Owner hoparlör dinleme kontrolü: 5 senaryoda PASS** (merge dizisi, T8,
    Sarsıntı, tehlike, Legendary). Bulgu → düzeltme: 0.3–1.1 s arayla iki T8 (zincir /
    Büyütücü / sonsuz yok oluşu) ikincinin bloom'unu düşürüyordu (`max_voices` 1, bloom
    1.1 s) → üç T8 katmanında `max_voices` 2 (soğuma aynı), audio_test 117/117, cihazda
    yeniden doğrulandı (2/2/2). Üretim paketinde gerçek dokunuşlarla L1: T3+T3 LIGHT →
    kazanma → Common sandık LIGHT (tur boyunca 2 titreşim), tekrar oyunda T2+T2 merge 0
    titreşim, Sarsıntı MEDIUM / Bomba STRONG (stok 3→2, skor değişmedi). Logcat 57 550
    satır: 0/0/0/0/0/0. Owner cihaz kaydı (671 B, md5 942aa5c3, sha256 9af78146) byte-identical
    geri kondu, uygulama force-stop. Post-device masaüstü kapı yeşil (audio 117, feedback
    129, shell 147, ui_smoke 74, result_ui 226, revive_refill_ui 266, economy 100, refill 119,
    revive 120, skin 30, bot L3 2/2; masaüstü kaydı byte-identical). Kanıt
    `build/qa_m8.8-02/device/DEVICE_GATE_NOTES.md`. Dal push edildi — **main'e merge
    edilmedi** (owner kararı bekliyor). *(Sonra main'e alındı: `93aa25b`.)*
  - `M8.9-01` ✅ **AdMob monetizasyon temeli — ödüllü devam + ödüllü refill +
    banner + UMP rıza** (dal `task/033-admob-monetization-foundation`, main
    93aa25b üzerine; TEST REKLAMI, telefon/ADB YOK, push/merge YOK). Araştırma:
    `godot-sdk-integrations/godot-admob` **v6.0** (2026-02-01, MIT, godot-lib
    4.6.stable; v7.0 Godot 4.7 beta1 hedefli, bakımcı "4.6.x → v6.0" diyor),
    play-services-ads **24.9.0** (Supported, deprecation 2027-06-30), UMP
    **3.2.0**; Google'ın "Next-Gen SDK"sı eklentiye bağlı, v1 için gerekmez.
    Eklenti release zip'i olduğu gibi `addons/AdmobPlugin/` (kaynak
    değişmedi, VERSION.md + LICENSE), `android_export.cfg` = is_real=false +
    Google örnek kimlikleri ([Release] boş; `AdConfig` gerçek modda boş/örnek
    kimlikte reklamı başlatmaz). Mimari: `MonetizationManager` (Main'in çocuğu,
    4. autoload YOK; eklentisiz platformda yaratılmaz → eski sağlayıcısız
    davranış) → `AdBackend` (soyut) → `AdmobBackend` (eklenti) / `FakeAdBackend`
    (tools, test). Rıza: her açılışta UMP update → gerekirse form → SDK
    başlatma; durumlar CONSENT_CHECKING / CONSENT_FORM / ADS_ALLOWED /
    ADS_NOT_ALLOWED / ERROR_WITH_PREVIOUS_STATE; SDK tek gerçek, önbellek yok,
    spinner yok. Ödüllü: IDLE→LOADING→READY→SHOWING→REWARD_EARNED→DISMISSED /
    FAILED, tek reklam aynı anda, talep bağlamı (tür/güç/token/ad_id) ile çift/
    geç/eski/iptal callback'leri elenir; ödül YALNIZ `Main.grant_revive` /
    `grant_rewarded_power` (kilitli 2/round ve 1/gün toplam DEĞİŞMEDİ); önyükleme
    + 5/15/45/120/300 sn geri çekilme (8 deneme, pencere açılışı yeniler), 60 s
    zaman aşımı, öne dönüş payı. Pencereler: CTA yalnız yüklüyken aktif;
    "Reklam hazırlanıyor…" / "Reklam şu anda kullanılamıyor." / "Ödül için
    reklamın tamamını izlemen gerekiyor."; pencere açıkken yüklenince CTA
    açılır. Banner: uyarlanabilir sabit, alt, güvenli alan içinde; yalnız Ana
    Sayfa / Mağaza / Koleksiyon; oyun + sonuç + **Harita banner dışı** (level 1
    düğümü alt %12'de); yuva (`UiKit.bottom_inset`) açılışta bir kez, oturum
    boyunca sabit (zıplama yok). Ayarlar: gizlilik metni AdMob'u anlatıyor;
    "Gizlilik seçenekleri" satırı yalnız SDK form sunuyorsa. `AdEvents` olay
    dikişi (12 olay, sağlayıcı yok). Android: Gradle build'e geçildi (yerel
    preset), `--install-android-build-template` ile 4.6.3 şablonu; export OK
    (minSdk 24 / target 36, test APPLICATION_ID manifest'te, sızıntı 0); debug
    APK 102 MB (Gradle debug .so strip'siz — release'te küçülür).
    `tools/monetization_test` **181/181**; tam gate yeşil (audio 117, feedback
    129, shell 147, ui_smoke 74, result_ui 226, revive_refill_ui 266, economy
    100, refill 119, revive 120, skin 30, home_ui 207, shop_ui 212,
    collection_ui 164, secondary_modal 102, ui_foundation 165, map_ui 127, bot
    L3 2/2). **Fizik, ekonomi, kota, kayıt şeması, gameplay/ses DEĞİŞMEDİ.**
    **A36 test-reklam cihaz kapısı (M8.9-01.1, 2026-09-21) GEÇTİ — bir dar
    düzeltmeyle:** SM-A366B / Android 16 / 1080×2340 / yoğunluk 450; ayrı QA
    paketi (`tools/ads_device.tscn`, komut/durum dosyası, gerçek dokunuşlar) +
    üretim paketi (geçici kayıt). TR coğrafyasında UMP NOT_REQUIRED → SDK init
    → 6 s içinde gerçek Google test banner'ı (Ana Sayfa / Mağaza / Koleksiyon,
    1080×168 px, yuva 169,5 px, OYNA/son satır üstte) ve hazır test ödüllü
    reklam; Harita / oyun / sonuç ekranında banner yok, gezinme döngüsü ×3 tek
    AdView, sızıntı yok. Gerçek test ödüllü reklamla devam ×2 (çift dokunuş → tek
    gösterim; reklam sırasında HOME → dönüş tek kapanış; ödül callback'i reklam
    hâlâ üstteyken geliyor → grant tam bir kez), üçüncü teklif pasif; üretim
    paketinde gerçek taşma → gerçek teklif → test reklamı → devam. Refill: Bomba
    gerçek reklamla +1, kota 1→0, Sarsıntı'da CTA pasif (kota dört gücün toplamı),
    Hamur yolu bağımsız. Gerçek no-fill (geçersiz kimlik, SDK kod 3) → dürüst
    "kullanılamıyor" + sınırlı geri çekilme; sahte arka uçla gösterim hatası /
    round terki / KAPAT yarışları ödül vermedi. Logcat 0 SCRIPT ERROR / 0 FATAL /
    0 ANR; tek E/godot kusuru = yönetici sökülürken eklentinin zaten kaldırdığı
    banner'a `hide` → `AdmobBackend` kimliği önbellekte yoksa atlar (dar düzeltme).
    Owner görsel kontrolü (Ana Sayfa / Mağaza / Koleksiyon banner + bir ödüllü
    geçiş): **PASS**. Owner kaydı byte-identical geri kondu, QA paketi kaldırıldı.
    **ÜRETİM ENGELLERİ (kapı geçse de açık):** (a) eklenti v6.0 UMP
    `canRequestAds` / `getPrivacyOptionsRequirementStatus` /
    `showPrivacyOptionsForm`'u sarmıyor VE `debug_geography` cihazda uygulanamıyor
    (upstream #120: Java `Integer` bekliyor, Godot `Long` gönderiyor) → EEA rıza
    formu cihazda gösterilemedi; üretim öncesi küçük eklenti yaması (AAR) ya da
    upstream PR kararı gerek; (b) COPPA/TFCD/TFUA + kitle kararı; (c) AdMob hesabı
    (App ID, 2 reklam birimi, Privacy & messaging mesajı) — üretim kimliği yok.
    Kanonik: `docs/monetization/ADS_SYSTEM.md` §12, `PRIVACY_CONSENT.md` §4/§7.
    *(Sonra: (a) M9-01'de kodda kapandı, M9-01.1'de A36'da doğrulandı; (b)–(c)
    bugün [Current release blockers](#current-release-blockers) içinde.)*
    **Main'e alındı (33b6382, 2026-09-21, ff-only, push edildi) — M8.9-01 KAPANDI,
    test-reklam temeli DONDURULDU.**
  - `M8.9-02` ✅ **monetizasyon genişletmesi + günlük ödüller** (dal
    `task/034-monetization-daily-rewards`, main 33b6382 üzerine; TEST REKLAMI,
    telefon/ADB YOK, push/merge YOK; owner ürün kararları). Araştırma: Google
    interstitial belgeleri (2026-09-21) + eklenti v6.0 `Interstitial.java`
    (`InterstitialAd` / `InterstitialAdLoadCallback` / `FullScreenContentCallback`
    sarılı) → özel köprü gerekmedi. **Banner:** Harita + oyun ekranı da yüzey
    (`BANNER_SURFACES` 5; sonuçta gizli); oyun `GameplayLayout` seam'i canlı
    yuvayla dolar (kompakt aralık modu 16:9; **fizik/kap/FLOOR_Y/yarıçap
    DEĞİŞMEDİ**, 720×1280 zoom 0,971→0,874, A36 L1–L3 aynı), Harita dünyası
    yuvanın üstünde biter (`_fit_world`; 16:9'da zemin dikeyde %3,4
    sıkıştırma, A36'da birebir cover). **Geçiş reklamı:** `MonetizationManager`
    interstitial durum makinesi (IDLE/LOADING/READY/SHOWING/DISMISSED/FAILED,
    tek önbellek, 55 dk tazeleme, 15/60/180/600 sn geri çekilme), aktif süre
    saati (900 sn; arka plan / UMP formu / tam ekran reklam / onboarding
    sayılmaz), YALNIZ `Main._on_round_finished` doğal molasında
    `try_show_interstitial` → sonuç reklam kapanınca tam bir kez (`_result_seq`),
    hazır değilse sonuç hemen, saat yalnız gerçek gösterimde sıfırlanır, 60 sn
    tam ekran beklemesi, ödüllü ↔ geçiş dışlaması, 5 s gösterim onay zaman
    aşımı. Test birimi `…/1033173712`, `[Release] interstitial_id=""` (fail-closed).
    **Günlük ödüller:** `DailyRewards` (tek yetkili model: yerel gün anahtarı +
    geri alma koruması `last_seen_day_key`, üç AYRI kota, tek transaction'lar),
    `DailyChestLoot` (+15 garanti, %30 skin, 60/25/12/3, sahip olunmayan skin,
    tükenmişse +15 bonus = +30; level sandığı reçetesi DEĞİŞMEDİ),
    `DailyChestReward` (değişmez sonuç), `SaveManager.daily_rewards` +
    `claim/grant_daily_*` (kota + Hamur + skin tek yazma). Reklamlı yollar
    `RewardedKind.DAILY_CHEST / DAILY_DOUGH` + gün anahtarı + token; ödül yalnız
    `Main.grant_daily_chest / grant_daily_dough`. **UI:** `DailyRewardsPopup`
    (pembe kurdele, üç seçenek kartı, HAZIR/ALINDI/REKLAM HAZIRLANIYOR/2 / 2/
    BUGÜNLÜK BİTTİ, KAPAT; reveal: owner sandığı → +15 HAMUR → YENİ SKİN kartı,
    DEVAM ~1,2 s), Mağaza en üstte GÜNLÜK ÖDÜLLER kartı (HAZIR / N ödül kaldı /
    BUGÜNLÜK TAMAMLANDI), otomatik pencere günde bir (giriş ödülü penceresinden
    SONRA; kapatmak ödül tüketmez), pencereler banner'ın üstünde ortalanır.
    **Onboarding dikişi:** `onboarding_completed` (yeni kayıt false; eski kayıt
    ilerleme kanıtıyla true — level > 1 / yıldız / merge / rekor / skin; Hamur
    kanıt değil; karar bellekte, disk sonraki kayıtta); false iken banner/yuva,
    geçiş, günlük pencere/kart, ödüllü sunum yok; `complete_onboarding()` +
    `set_onboarding_completed(true)` M8.10 sözleşmesi. Olay dikişi 28 olay.
    Testler: `daily_rewards_test` **111**, `interstitial_test` **60**,
    `monetization_test` **191**; tam gate yeşil (audio 117, feedback 129, shell
    147, ui_smoke 74, result_ui 226, revive_refill_ui 266, economy 100, refill
    119, revive 120, skin 30, home_ui 207, shop_ui 213, collection_ui 164,
    secondary_modal 102, ui_foundation 165, map_ui 127, bot L3 2/2). Görsel:
    `tools/daily_ads_shots` 3 boyut (build/qa_m8.9-02/). **Fizik, ekonomi,
    level sandığı, ses/titreşim, kayıt anlamı DEĞİŞMEDİ.**
    **02.1 (owner kararı, aynı dal):** giriş ödülü + GÜNLÜK ÖDÜLLER **tek
    pencere** — eski `DailyRewardPopup` üründen/repodan kaldırıldı; giriş
    ödülü (+15/seri, ekonomi aynı) pencereden ÖNCE tek işlemle çözülüp üst
    bölgede "N. GÜN · +15 HAMUR · ALINDI" + seri şeridi olarak gösteriliyor
    (kapat/aç ikinci +15 yok); Ana Sayfa madalyonu ve Mağaza kartı aynı
    pencere; onboarding false iken `DailyReward.claim_if_new_day` kaydı HİÇ
    değiştirmiyor (Hamur/seri/tarih); Legendary reveal halesi kırpılmıyor.
    daily_rewards_test 134, secondary_modal 100, home_ui 208; tam gate yeşil.
    **A36 cihaz kapısı (M8.9-02.2, 2026-09-22) GEÇTİ, runtime değişmedi:**
    SM-A366B / Android 16 / 1080×2340 / 120 Hz, resmî Google TEST kimlikleri,
    üretim APK'sı 6bfa97f ağacından byte-identical (`356b0501…`), ayrı QA
    paketi (`tools/ads_device` + M8.9-02.2 QA komutları; üretimde yok).
    Doğrulanan: otomatik GÜNLÜK ÖDÜLLER penceresi açılışta TAM BİR KEZ + giriş
    +15 tam bir kez (madalyon/Mağaza aynı pencere, ikinci +15 yok), ücretsiz
    sandık çift dokunuş tek transaction, gerçek test ödüllü reklamla 2 sandık
    (biri gerçek skin kurası) + +150 tam, kotalar ALINDI/BUGÜNLÜK BİTTİ ve
    refill/devam'dan bağımsız, Efsanevi reveal halesi pencerede, Harita banner'ı
    (Level 1 OYNA plakası banner'ın 146 px üstünde) ve oyun banner'ı (hiçbir
    etkileşimli öğeyi örtmüyor, dokunuşlar Godot'a ulaştı), banner yaşam
    döngüsü tek AdView / sonuçta gizli, **gerçek test interstitial'ı doğal
    molada** (900 sn → uygun; BİTİR → reklam → kapanış → Sonuç bir kez; saat
    yalnız SDK gösteriminde sıfırlandı; 60 sn bekleme; uygun değil / bekleme /
    hazır değil / gösterim hatası yollarında Sonuç hemen, uygunluk korundu),
    ödüllü reklam ve arka planda saat durdu, yeni kayıtta tam bastırma, gün
    değişimi/geri saat, logcat temiz (E/godot 0), PSS 431–501 MB ilerleyen
    büyüme yok; owner görsel kontrolü 5/5 PASS; owner kaydı byte-identical.
    Kanıt `build/qa_m8.9-02.2/` (yerel). **Main'e alındı (9561a4c, 2026-09-22,
    ff-only, push edildi) — M8.9-02 KAPANDI, TEST-reklam monetizasyon deneyimi
    DONDURULDU;** dal `task/034` duruyor. Entegrasyon kapısı ilk koşuda yeşil
    (20 suite, `build/qa_m8.9-02_integration/`), main'den export edilen
    TEST-reklam APK'sı cihaz kapısındakiyle birebir (`356b0501…`).
    M8.10 ilk gün kuralı yalnız dokümante (DAILY_REWARDS §9), UYGULANMADI.
  - `M8.10` ⏳ → ✅ **İlk açılış tutorial'ı + ilk gün günlük kuralı** (dal
    `task/035-first-run-tutorial`, base `d72fde5`). **Gerçekten yeni oyuncu**
    (`onboarding_completed == false`) açılışta doğrudan GERÇEK Level 1
    tutorial'ına giriyor — Ana Sayfa/Harita yolculuğu yok, reklam yok, UMP
    formu yok, günlük ödül mutasyonu yok. Adımlar: karşılama (maskot + BAŞLA)
    → ilk bırakma (gerçek sürükle/bırak, güvenli banda clamp) → eşleştirme
    (ikinci T1 birinciye SNAP) → **GERÇEK merge** (production `_resolve_merge`
    T2'yi doğuruyor; sahte fizik/sahte T2 YOK, tutorial T2'si board'da kalıyor)
    → kısa kutlama → hedef / tehlike çizgisi / güçler spot'ları → hazırsın.
    Öğretim kuyruğu `[T1, T1]` tutorial'a özel; **normal DropBag RNG'sine
    DOKUNULMUYOR**. Küçük **ATLA** her an var (ana CTA değil) ve aynı kanonik
    tamamlanma yolundan geçiyor; Android geri "DEVAM ET / ATLA" onayı açıyor,
    monetize Ana Sayfa'ya düşülmüyor. Yeni `Onboarding` servisi + kayıt alanı
    `onboarding_completed_day`: tamamlanma **tek transaction** (iki alan +
    `last_seen_day_key`), idempotent. **İlk gün kuralı:** tutorial'ın
    bitirildiği takvim gününde günlük sistemin TAMAMI kapalı (+15/seri/pencere/
    üç kota/Mağaza bölümü/madalyon), telafi yok; ertesi yerel günde sıfırdan.
    Kapı modelde (`Onboarding.daily_rewards_unlocked`), UI'da değil. Eski
    kayıtta tamamlanma günü BOŞ = yerleşik oyuncu, bastırma YOK. **UMP/rıza
    akışı onboarding'e kadar hiç başlamıyor** (şart kaldırılmadı, ertelendi);
    tutorial'dan doğan round'un ORTASINDA banner yuvası açılmıyor — bir
    sonraki güvenli kabuk/round geçişinde. Eski "Level 1 sürükle • bırak"
    ipucu KALDIRILDI (iki tutorial yarışmıyor). Yeni: `tutorial_controller`,
    `tutorial_overlay` (katman 8), `onboarding`, `tutorial_events`,
    `tools/tutorial_test` (199), `tools/tutorial_shots`. **Durum: masaüstü
    kapısı + görsel QA tamam, A36 cihaz kapısı GEÇTİ (M8.10.1), main'e
    alındı `3fb2945` (ff-only, push edildi).** Doküman:
    `docs/TUTORIAL_SYSTEM.md`.
  - `M8.10.1` ✅ **A36 ilk açılış tutorial'ı cihaz kapısı GEÇTİ**
    (2026-09-22; TUTORIAL_SYSTEM §12.1). SM-A366B / Android 16 / 1080×2340,
    aynı ağaçtan iki APK (üretim biçimli TEST-reklam + ayrı QA paketi).
    **Gerçek dokunuşla:** silinmiş kayıtla açılış doğrudan Level 1
    tutorial'ına girdi (Ana Sayfa/Harita/günlük/banner/UMP yok, log'da rıza
    satırı SIFIR); uçtan sürüklemede CLAMP çalıştı; parça doğduğunda adım
    gözlem penceresi boyunca bekledi (doğuş karesinde "oturdu" saymadı);
    hedeften uzağa bırakılan ikinci T1 hizalandı ve **gerçek T1+T1 → T2**
    (skor 50, merge 1) oldu; üç coach mark hedefi örtmeden vurguladı.
    Tamamlanmada diske YALNIZ iki alan + `last_seen_day_key` yazıldı
    (giriş tarihi/seri/Hamur/üç kota/`popup_seen_day` dokunulmadı). Round
    ortasında dört drop daha: **banner yuvası 0, geometri aynı, UMP 0**;
    kabuğa dönüşte UMP **0 → 16** (TR/EEA dışı → NOT_REQUIRED), SDK açıldı,
    test banner'ı doğru yuvayla geldi; üç Ana Sayfa↔Harita turu + arka
    plan/öne dönüş ikinci rıza güncellemesi üretmedi. Aynı gün günlük tam
    bastırma (madalyon noktasız ve yanıtsız, Mağaza bölümü gizli, kayıt
    değişmedi); ertesi gün +15 bir kez + seri 1 + tek pencere + tam kotalar;
    saat geri alınınca ikinci ödül/bastırma/tutorial yok. Yarıda force-stop
    → WELCOME'dan baştan, onboarding false. ATLA ve Android geri kanonik
    yoldan; geri onayı monetize Ana Sayfa'ya düşürmedi. Mevcut oyuncu ve
    eski kayıt migration'ı tutorial görmedi (tamamlanma günü BOŞ kaldı);
    onboarded Level 1 tekrarında hiçbir tutorial öğesi yok. Logcat temiz
    (0 SCRIPT ERROR / E-godot / FATAL / ANR / tombstone / sızıntı), PSS
    475 MB, düğüm 3175 → 3179, orphan 0. **Owner görsel kontrolü PASS
    (5/5).** Owner telefon kaydı byte-identical geri kondu (916 B, md5
    `53df9bee…`); QA paketi kaldırıldı. Cihazda runtime defekti YOK —
    üretim kodu değişmedi. Cihazdan sonra masaüstü kapısı yeniden yeşil
    (20 suite + 2 bot). **Dal push edildi; main'e BİRLEŞTİRİLMEDİ.**
    *(Sonra main'e alındı: `3fb2945`.)*
    Kanıt: `build/qa_m8.10.1/` (yerel).
  - `M9-01` ✅ **Android production release hazırlığı — kod tarafı** (dal
    `task/036-production-release-readiness`, base `5a3a0f0`; **M9-01.1 ile
    birlikte 2026-09-24'te main'e ff-only alındı**; M9-01 oturumunda
    telefon/ADB YOK; oyun/UI/tutorial/ekonomi DEĞİŞMEDİ). (1)
    **AdMob eklentisi UMP yaması:** upstream v6.0/v7.0/main UMP
    `canRequestAds` / `getPrivacyOptionsRequirementStatus` /
    `showPrivacyOptionsForm`'u sunmuyor; v6.0'a 3 dosyalık yama (+ #120
    `debug_geography` Long düzeltmesi), AAR'lar deterministik yeniden
    derlendi (`tools/admob_plugin/`: yamasız derleme upstream AAR'larıyla
    sınıf sınıf aynı, yamalı derleme 3 kez BYTE-IDENTICAL). (2) **Rıza:** izin
    kapısı resmî `canRequestAds()` (SDK başlatma + her yükleme öncesi),
    güncelleme hatasında önceki oturumun rızası korunur, gizlilik seçenekleri
    resmî durum + resmî form, yamasız eklentiye uyarılı geri düşüş. (3)
    **Kimlikleri build türü seçer:** debug = yalnız Google test (canlı birim
    imkânsız), release = dört gerçek kimlik + `is_real=true`, aksi hâlde
    fail-closed; debug coğrafyası yalnız debug build (EEA / NOT_EEA QA
    kancaları). (4) `[Audience]` dikişi (TFCD/TFUA/derece — owner kararı
    bekliyor, değerler M8.9'daki gibi). (5) **Release kapısı** (`tools/release/`:
    tek doğrulayıcı `ReleaseReadiness`, `release_android.sh check|aab|
    non-publishable-aab|debug-apk`, `addons/squishy_release` export'u Gradle'da
    bilerek düşürür) + tek sürüm kaynağı (project.godot `[squishy]`) + Ayarlar
    "Gizlilik politikası" satırı (URL verilene kadar gizli). Testler:
    `release_config_test` 106 (yeni), `monetization_test` 222 → 248, tam
    regresyon yeşil (21 suite + bot L3 2/2, 0 SCRIPT ERROR, owner kaydı
    byte-identical). Çıktılar: TEST-reklam debug APK (Google test kimlikleri,
    sızıntı 0) + İMZASIZ `NOT_FOR_UPLOAD` release biçimli AAB (hat doğrulaması,
    Play'e yüklenemez). **Upload-ready AAB YOK — kapı BLOCKED:** paket kimliği,
    gerçek AdMob kimlikleri, kitle kararı, gizlilik politikası URL'i, upload
    anahtarı owner'da. Dokümanlar: `docs/ANDROID_RELEASE_CHECKLIST.md`,
    `docs/DATA_SAFETY_INVENTORY.md`, `docs/monetization/AUDIENCE_DECISION.md`.
  - `M9-01.1` ✅ **UMP / gizlilik cihaz kapısı — Samsung A36 GEÇTİ, runtime
    değişmedi** (2026-09-23, aynı dal; 2026-09-24'te main'e ff-only alındı;
    PRIVACY_CONSENT §7). SM-A366B / Android 16,
    `368c60d` çalışma zamanıyla ayrı QA paketi, Google test kimlikleri, gerçek
    dokunuş, her coğrafya yolu yeni süreçte: yamalı AAR + üç JNI çağrısı çalıştı;
    #120 (`Setting debug geography to: 4` / `1`, geçersiz 0); NOT_EEA → NOT_REQUIRED
    + `canRequestAds` true + SDK + test reklamları; EEA → Google formu, form açıkken
    `canRequestAds` false + SDK init 0 + reklam yüklemesi 0, "Consent" → OBTAINED /
    true / REQUIRED → ancak sonra SDK; Ayarlar → "Gizlilik seçenekleri — Aç" →
    yerel `showPrivacyOptionsForm` → "Do not consent" → callback tam bir kez, SDK
    OBTAINED + true → yönetici SDK'yı izledi; "Gizlilik politikası" satırı gizli
    (URL yok); soğuk açılışta yeni oyuncu + EEA: tutorial ve tutorial'dan doğan
    Level 1 boyunca 0 rıza çağrısı / yuva 0 / geometri aynı, ilk güvenli kabukta
    (Harita) tam bir başlatma, sonra 4 kabuk geçişi + arka plan/öne dönüşte ikinci
    başlatma yok, tek AdView; logcat temiz (6 süreç). Tek değişiklik QA harness'ı
    (`tools/ads_device.gd` soğuk açılış seçeneği). Masaüstü regresyon yeşil,
    release kapısı yalnız OWNER/CONFIG. Kanıt: `build/qa_m9-01.1/A36_DEVICE_GATE.md`.
    İlk deneme (aynı gün, telefon adb'de görünmedi → BLOCKED): politika doküman düzeltmeleri (TFCD/TFUA
    kullanımdan kalktı → TFAT / `setAgeRestrictedTreatment`, GMA 25.3.0+; proje
    24.9.0'da, destek 2027-06-30 — kapalı test için engel değil, teknik borç;
    12 test kullanıcısı / 14 gün şartı yalnız 13 Kasım 2023 sonrası kişisel
    hesaplar için; 30 Eylül 2026 Android geliştirici doğrulaması yalnız ilk
    bölgesel dalga), QA harness `ump_raw` + gizlilik callback sayacı, QA paketi
    `48c9672` çalışma zamanıyla, **ek kanıt olarak emülatörde** (Android 16) yamalı
    AAR + üç JNI çağrısı + #120 + NOT_EEA + EEA formu + gizlilik seçenekleri formu
    + onboarding ertelemesi doğrulandı (logcat temiz; ek tarihçe — emülatör A36'nın
    yerine geçmedi). Notlar: `build/qa_m9-01.1/DEVICE_GATE_NOTES.md`.
- **Yol haritası izi** *(eski başlık: "Sırada: M8.6 — Visual Cohesion
  Rebuild"; zincirin tamamı tamamlandı)* (ekranlar `UiKit`/`UiTokens`
  sistemine geçirilecek: ~~gameplay shell~~ ✅ → ~~home~~ ✅ → ~~map~~ ✅ →
  ~~shop~~ ✅ → ~~collection~~ ✅ main'de → ~~ikincil UI denetimi~~ ✅ →
  ~~M8.6-08 shell v2 + Ayarlar + Günlük~~ ✅ main'de → ~~M8.6-09 Round
  sonu~~ ✅ main'de → ~~M8.6-10 Devam/Refill~~ ✅ main'de (fd5dfab) →
  ~~M8.7-01 gameplay denetimi~~ ✅ dal `task/029` → ~~M8.7-02 gameplay
  cilası~~ ✅ dal `task/030`, A36 kapısı GEÇTİ, main'e merge izni
  bekliyor → *sonra main'de (0abd22b)*) → ~~M8.8-01 ses kaynak denetimi~~ ✅ dal `task/031` → ~~M8.8-02
  onaylı seslerin entegrasyonu~~ ✅ dal `task/032` → ~~M8.8-02.1 A36 cihaz
  kapısı~~ ✅ main'de (93aa25b) → ~~M8.9-01 AdMob temeli~~ ✅ → ~~M8.9-01.1 A36
  test-reklam kapısı~~ ✅ main'de (33b6382) → ~~M8.9-02 monetizasyon
  genişletmesi + günlük ödüller~~ ✅ + ~~02.1 birleşik günlük pencere~~ ✅ +
  ~~02.2 A36 cihaz kapısı~~ ✅ main'de (9561a4c) →
  ~~M8.10 ilk açılış tutorial'ı + ilk gün kuralı~~ ✅ + ~~M8.10.1 A36 cihaz
  kapısı~~ ✅ main'de (5a3a0f0) →
  ~~**M9-01** production release hazırlığı (kod)~~ ✅ + ~~M9-01.1 EEA/NOT_EEA
  A36 cihaz kapısı~~ ✅ main'de (A36 doğrulanmış ağaç `2fd8a72`, ff-only,
  2026-09-24) → owner kararları (paket kimliği, kitle, AdMob hesabı + kimlikler, upload
  anahtarı, gizlilik politikası) → yüklenebilir AAB → **M10 — Play kapalı test.** Analitik sağlayıcı
  (`AdEvents` / `TutorialEvents`) hâlâ ayrı karar.
  Ortam hazır (export template'leri, SDK,
  NDK, JDK 17, debug keystore mevcut, ETC2/ASTC import açık, iş
  makinesinde debug `export_presets.cfg` var — gitignore'lu, her makinede
  ayrı); eksik olan kalıcı paket adı ve release/upload keystore (uzun
  ekran HUD düzeni M8.6-02'de çözüldü). Paralel owner işi: `tools/audio_qa.tscn` ile sesleri dinleyip
  final örnekleri sağlamak. *(Sonra kapandı: owner dinleme seçimleri M8.8-01/02.)*
- **Sonra: M10 — Play Store submission / kapalı test.**

## Quality gates
- Her milestone sonunda GAME_DESIGN §9 manuel playtest checklist'i geçmeli
- Export alınan APK/AAB gerçek cihaz veya emulator'de crash vermeden açılmalı
- `git add .` kullanılmayacak — dosyalar açıkça isimlendirilerek stage edilecek
- Force push yok, local iş üzerine yazılmayacak

## Project-specific invariants
- Tier sayısı sabit: 8 · Level sayısı v1: 10 + sonsuz mod
- Sandık **rarity** oranları: Common %60 / Rare %25 / Epic %12 / Legendary %3
- Sandık **ödül tipi** oranı: %30 koleksiyon parçası (skin) / %70 Hamur *(ayrı
  bir rule — rarity ile karıştırma, bkz. GAME_DESIGN §5.2)*
- Shop fiyatları — koleksiyon parçası: 50 / 150 / 400 / 900
- Shop fiyatları — güç: Sarsıntı 100 / Bomba 120 / Temizleyici 160 /
  Büyütücü 180 (`power_up_economy.gd`; simülatördeki `POWER_PRICES` ile
  aynı tutulmalı)
- Satın alma invariant'ı: para düşmesi + ödül verilmesi TEK transaction
- Ödüllü güç kotası: **güç BAŞINA 2/gün** (dört bağımsız sayaç), yalnızca doğrulanmış
  reward-earned tüketir (`rewarded_policy.gd` `DAILY_GRANTS_PER_POWER`; kayıt `rewarded_power_quota`; TASK/060,
  GAME_DESIGN §5.7.3). Eski "1/gün, dört gücün toplamı" (M8.5-06) yalnız tarihsel. Revive hakları bundan BAĞIMSIZ
- Güç başlangıç stoğu: **kayıt başına 1'er adet, tek seferlik**. Stok
  yalnızca efekt gerçekleşince düşer; güçle yapılan silmeler skor/merge
  üretmez (GAME_DESIGN §10)
- **fx doku adları içeriğin tersi (M8.7-01 ölçümü):** `fx_ring.png` DOLU
  parıltı, `fx_dot.png` İÇİ BOŞ halka. Gameplay yalnızca ROL sabitlerini
  kullanır (`GameBoard.GLOW_TEXTURE` / `RING_TEXTURE`, `PopEffect.DOT_TEXTURE`)
  ve bu dört Kenney ışık dokusunu toplamsal `fx_light_additive.tres` ile
  çizer; onaylı RewardGem/round_result dosyaları olduğu gibi (normal
  karışım) kullanır. PNG'leri yeniden adlandırma/düzenleme YOK
- **Hedef kitle 13+ (owner kararı, 2026-09-25):** mağaza girişi, açıklamalar,
  grafikler ve pazarlama Squishy Merge'i "çocuklar için" / "çocuk oyunu" /
  "yürümeye başlayan çocuklar için" / "okul öncesi" (*for kids / children's
  game / for toddlers / preschool*) diye anlatmaz, 13 yaş altına bilerek
  pazarlamaz. Kawaii / şeker / sevimli sanat kalır — yalnız sevimli olduğu
  için yeniden tasarlanmaz. Yaş ekranı ve çocuğa yönelik reklam mantığı bugün
  YOK; 13–17 genç reklam işlemi stratejisi AÇIK (GLOBAL_TEEN_AD_TREATMENT §D) —
  hiçbir seçenek owner kararı olmadan uygulanmaz
- **Play Age Signals reklam kararında KULLANILMAZ (TASK/040, kalıcı mimari kısıt):**
  Age Signals verisi `MonetizationManager` / `AdBackend` / `AdmobBackend` /
  RequestConfiguration / kişiselleştirme / reklam birimi / sıklık / gelir analitiğine
  girmez ve reklam için saklanmaz (Age Signals şartları reklam, pazarlama,
  profilleme ve analitiği yasaklıyor). `release_config_test` `scripts/` + `addons/` +
  `project.godot`'ta Age Signals olmadığını denetler
- Görsel asset üretimi owner'da — Claude Code final art üretmez.
  Owner kaynakları `_visual_source/` altında ARŞİV; runtime yalnızca
  `assets/visual/` altındaki türevleri okur. Türetme betiği:
  `tools/make_gameplay_art.py`
- **Gameplay skinleri EMEKLİ (TASK/044, owner kararı):** oyundaki parça HER ZAMAN
  tier'ın kanonik sprite'ı (materyal / aura / tint YOK). Gameplay kodu koleksiyonu,
  vitrini ya da eski `equipped_skin` anahtarını OKUMAZ (`collection_rework_test`
  kaynak taraması + 8 tier × 20 parça görsel kontrolü). `SkinVisual`, skin
  shader'ları ve gövde maskeleri silindi; `SkinData`'daki render alanları inert
  veri (okunmaz). Katalog verisi `resources/skins/*.tres` =
  `tools/make_skin_resources.py` çıktısı — elle düzenleme yok
- **Koleksiyon / vitrin kaydı (TASK/044):** sahiplik `unlocked_skins` (tarihsel ad,
  yalnız sona eklenir); vitrin `profile_showcase` (≤ 3, yalnız sahip + katalogda
  bulunan, tekrarsız, ilk = avatar; okuma her zaman doğrulanır, yazmaz); eski
  `equipped_skin` yalnız `SaveManager._migrate_legacy_equip`'te okunur. Dolu
  vitrinde sessiz değiştirme YOK. Profil sayaçları (`total_rounds_played`,
  `highest_tier_created`) YALNIZ `record_round_finished` ile, round kesin bitince;
  eski kayıtta uydurulmaz (`profile_counters_partial`)
- **Profil salt okunur ve reklam yüzeyi değil (TASK/044):** Profil kayda yazmaz,
  satın almaz; Ayarlar tek `SettingsPanel` (Profil dişlisi + oyun içi HUD).
  *(TASK/045: tek istisna unvan seçimi — `TitleSelector` → `SaveManager.select_title`,
  açık + farklı unvanda TEK yazma; Başarımlar / Unvanlar pencereleri de banner'sız.)*
- **Oyuncu ilerlemesi (TASK/045, GAME_DESIGN §5.9):** tek gerçek `player_xp`; seviye
  SAKLANMAZ. XP yalnız `record_round_finished`'da (round başına tek sefer; +1 / merge ·
  +20 sabit level bitişi · +10 / yeni yıldız; round'un level açılışı / yıldızı / sonsuz
  rekoru da `save=false` ile bu TEK yazmaya katlanır) — reklam / satın alma / sandık / Hamur /
  güç / günlük ödül XP vermez. Başarımlar monoton, kanonik istatistikten; açılış
  istatistiği değiştiren işlemin kendi yazmasında (ek disk yazması yok). Başarım / seviye
  ekonomik ödül VERMEZ (yalnız rozet + unvan). Unvan açıkları saklanmaz (türetilir), yeni
  unvan otomatik seçilmez, geçersiz seçim varsayılana düşer ve geri yazılmaz
- **Kayıt kalıcılığı (TASK/045.1, `scripts/autoload/save_file.gd`):** kanonik kayıt
  (`user://squishy_merge_save.json`) YALNIZ `SaveFile.write_save` işlemiyle yazılır — yük
  bellekte geri okunabilir bir sözlük olmalı; kurtarılacak tek kopya olan bir `.tmp` önce
  kanonik ada taşınır; yeni kayıt `.tmp`'ye yazılıp bayt bayt doğrulanır; eski kayıt `.bak`'a
  taşınır (bir önceki kayıt olarak KALIR; duran `.bak`'ı yalnız geçerli bir kanonik ezer),
  `.tmp` kanonik ada taşınır. Başarıda: kanonik + `.bak`, `.tmp` yok; başarısız kayıt `false`
  döner, önceki kayıt korunur, içerik loglanmaz, bellek değişmez. Okuma: geçerli kanonik HER
  ZAMAN kazanır (bayat `.tmp` silinir); kanonik yok / bozuksa geçerli `.tmp`, sonra geçerli
  `.bak` — `.bak` yalnız kanonik ad doluyken ya da `.tmp` izi varken (ad boşsa kanonik
  `.bak`'tan kopyalanarak geri kurulur); kanonik ad boş ve `.tmp` yoksa kayıt bilerek
  silinmiştir → temiz başlangıç (artık `.bak` silinir; kendi yollarımız bu duruma düşmez); hiçbiri yoksa eski
  davranış (dosya yok → yeni oyuncu, bozuk → varsayılanlar, yazma yok). Yol / şema / biçim
  değişmez. Godot 4.6 fsync sunmaz: süreç çökmesi / öldürülmesi / yazma hatası güvenli; ani güç
  kaybında en kötü bir kayıt geri (`.bak`). `.bak`'tan kurtarılan kayıtta yaş bandı bellekte
  `UNKNOWN`'a düşer (TASK/043 fail-closed, yaş yeniden sorulur); yaş geçiş günü silinince (ADULT)
  `.bak` da atılır. `SaveManager.save_path` ve `SaveFile.fault` YALNIZ test dikişleri. Masaüstü
  test notu: gerçek kaydı yazan eski suite'ler yalnız kanonik baytları geri koyar — kayıt
  AİLESİNİ (kanonik + `.tmp` + `.bak`) yedekleyip geri koyan koşucu kullanın
  (`build/qa_045-1/tests/run_suites.sh` deseni)
- **Güç hedefleme dokunuşu (TASK/045.1):** hedefleme modunda BASILAN dokunuşun sürüklemesi
  ve bırakışı hedeflemenindir (bekleyen parçayı düşürmez, nişanı kaydırmaz); dizi o parmağın
  bırakışında biter, aynı parmağın yeni basışı da kapatır — zamanlayıcı YOK; Main'in 300 ms
  parmak yatışmasından ayrı bir sistem
- **Geçiş sonrası parmak yatışması (TASK/044; dizi kuralı TASK/045.2 — `Main._input`):** ekran /
  pencere geçişinden sonra 300 ms, yalnız PARMAK dizileri (gerçek ScreenTouch / ScreenDrag +
  dokunuştan öykünen fare; masaüstü fare / kod yolu muaf). DİZİ bazında: basışı pencerede gelen
  dizi tamamen yutulur (sürüklemesi ve bırakışı da, pencere bitse bile); pencereden önce başlamış
  dizinin olayı ASLA yutulmaz — Godot Viewport ScreenTouch bırakışını basışın kontrolüne
  (`touch_focus`) yönlendirir, bırakışı yutulan dizi odağı asılı bırakıp sonraki dokunuşun
  sürükleme / bırakışını çalar (TASK/045.2 kök nedeni). Süreyi büyütmek çözüm değildir
- **Otomatik günlük pencere kapısı:** pencere / sonuç / oyun / Profil Başarımlar–Unvanlar
  (TASK/045) / Koleksiyon parça detayı (TASK/045.1) / GÖREVLER penceresi (TASK/046) açıkken
  açılmaz; atlanan açılış pencereyi tüketmez ("due" kalır)
- **Günlük / haftalık görevler (TASK/046, GAME_DESIGN §5.10):** 6 kilitli görev, haftada ≤ 330
  Hamur. Görev durumunu YALNIZ `SaveManager.record_mission_round` değiştirir *(TASK/061'den beri ayrıca
  `claim_mission_reward` ve `settle_missions`; round kaydı artık ilerleme + kapanan dönemin teslimini yazar, görev
  Hamur'u vermez)* — yalnız
  `Main._on_round_finished`'da, kesinleştirme korumasından sonra, `save=false` ile round kaydına
  katlanır (ilerleme + ödül işareti + Hamur tek yazmada); yüklemedeki göç (`_migrate_missions`)
  yalnız bellekte doğrular / taze dönem kurar, ilerleme ya da Hamur üretmez. Kural katmanı saf `Missions`; gün =
  `DailyRewards.day_key()` (ayrı saat yok), dönem kayıttakinin gerisine düşmez, hafta pazartesi.
  ~~Ödül otomatik~~ → **TASK/061 (main'de, owner görsel + elle A36 onaylı):** ödül ELLE alınır (ÖDÜLÜ AL
  → TEK yetkili `SaveManager.claim_mission_reward`, miktar katalogdan, ödül işareti + Hamur tek yazma; yazma başarısızsa
  sonuç yan etkisiz sınıflandırılır — FAILED'de yalnız görev bloğu + Hamur geri alınır, PENDING'de bellek kalır, kutlama
  yalnız doğrulanmış kayıtta); kapanan dönemin
  tamamlanmış ama alınmamış ödülü yeni dönemden önce TAM BİR KEZ teslim (`SaveManager.settle_missions` / round kaydı —
  teslim + yeni dönem + Hamur tek yazma; teslim yoksa yazma yok; round sürerken yok); kayıt sürüm 2 (sürüm 1
  bellekte göç eder, alınabilir görev üretemez). Dönem başına görev başına bir kez; XP / başarım / unvan / sandık / güç / reklam
  yok; görev kodu reklam / rıza / yaş / Age Signals okumaz. GÖREVLER penceresi Main'e ait, açmak / kapatmak / kaydırmak
  kayda yazmaz (talep ve dönem teslimi dışında), yeni banner yüzeyi değil; açılış / kapanış 300 ms parmak yatışması
- **Büyük iş akışı kapısı (M8.5-17'den itibaren):** gameplay/render/skin/
  UI/ses/güç/Android işleri → otomatik testler → masaüstü QA → Android
  debug APK → USB'deki telefona kur → başlat → cihaz QA → rapor → commit.
  Yalnız doküman/ufak test temizliği bundan muaf

## Repo notes
- `_visual_source/` **repoda takip ediliyor** (owner kararı): owner'ın
  ChatGPT ile ürettiği ve başka yedeği olmayan orijinaller burada.
  Godot'un ürettiği `.import` dosyaları hariç tutuluyor.
- `_audio_source/` gitignore'lu — Kenney'den yeniden indirilebilir.
- `export_presets.cfg` gitignore'lu; her makinede ayrı kurulur.

## Blokaj notları (TARİHSEL)

> Eski "Current blockers" bölümü — maddeler yazıldıkları anın durumudur;
> bazıları sonra kapandı. **Güncel liste:
> [Current release blockers](#current-release-blockers).**

- **Google Play Developer hesabı** henüz açılmadı / kimlik doğrulaması
  bekliyor (owner tarafından paralel yürütülmeli — bu repo işiyle ilgisiz).
  M10'u bloke ediyor, M9'u etmiyor. *(Güncel: Current release blockers,
  madde 9.)*
- **Geç oyun Hamur enflasyonu ÇÖZÜLDÜ (M8.5-05):** güç mağazası ikinci ve
  tekrarlanabilir sink oldu. Skin fiyatlarına, sandık oranlarına ve Hamur
  gelir kaynaklarına dokunulmadı — hâlâ owner kararına açıklar.
- **Güç ekonomisi kısmen bağlandı (M8.5-05/06):** güçler Hamur ile satın
  alınabiliyor (100/120/160/180) ve stok 0 refill penceresi çalışıyor.
  Ödüllü kota **1/gün** olarak kilitli ama **AdMob SDK yok** — reklam CTA'sı
  sağlayıcı bağlanana kadar pasif. Gerçek para Güç Paketi hâlâ YOK.
  *(Sonra: AdMob M8.9-01'de bağlandı — sonraki madde. Gerçek para Güç Paketi /
  IAP v1'de yok.)*
- **Ödüllü reklam sağlayıcısı BAĞLI (M8.9-01 ve M8.9-02 genişletmesi A36'da
  TEST reklamıyla doğrulandı):** `MonetizationManager`
  Main'e `set_rewarded_provider` ile takılıyor; Devam/Refill/GÜNLÜK ÖDÜLLER
  CTA'ları yalnız yüklü reklam varken aktif. **ÜRETİM ENGELLERİ:** ~~(A)
  eklenti UMP sarmalayıcı boşluğu~~ ve ~~(B) `debug_geography` #120~~ →
  **M9-01'de kodda kapandı** (yamalı AAR; EEA/NOT_EEA cihaz kapısı M9-01.1'de
  A36'da GEÇTİ, PRIVACY_CONSENT §7); (C) COPPA/TFCD/TFUA + kitle kararı (AUDIENCE_DECISION);
  (D) gerçek AdMob kimlikleri yok (App ID + rewarded + banner + interstitial);
  (E) kalıcı paket kimliği, upload anahtarı, gizlilik politikası URL'i. Release
  kapısı bunlar kapanmadan yüklenebilir AAB üretmez —
  docs/ANDROID_RELEASE_CHECKLIST.md.
- **Tipografi TAMAM (M8.5-09), production UI kabuğu TAMAM (M8.5-10):**
  bütün production ekranlar aynı font ailesinde ve aynı tasarım
  sisteminde (zemin/yüzey/kart/CTA/seçili/pasif katmanları, candy modal,
  ikonlu sekme çubuğu, ayarlar). Harita patikası M8.5-12'de geldi. Kalan
  görsel borç: skin renkleri (aşağıda).
- **Unity Asset Store paketi repoda DEĞİL:** `_visual_source/
  unity_free_casual_gui/` owner'ın makinesinde; EULA ham paketin yeniden
  dağıtımına izin vermeyebilir. Türetilmiş 14 ikon (`assets/visual/ui/icons/`)
  **M8.6-10'da üründen ve repodan kaldırıldı** (tek tüketici `UiPalette` idi);
  runtime yalnız LayerLab picto setini okuyor. Paketten türeyen dosya kalmadı.
- **Oyun ekranı asset'leri TAMAM (M8.5-08):** dört güç ikonu, buton
  durumları, gece zemini, bambu duvar/taban ve güç efektleri bağlandı.
  Oyun ekranında görünür placeholder kalmadı.
- **Ses örnekleri GEÇİCİ (M8.5-15):** sistem hazır, 22 sentez + 5 Kenney
  örnek kulakla doğrulanmadı; final örnekler owner'dan bekleniyor
  (`docs/AUDIO_ASSET_REQUIREMENTS.md`). Titreşim Android'de cihazda
  doğrulanmadı. *(Sonra kapandı: M8.8-02 production sesler + owner hoparlör
  PASS; titreşim A36'da doğrulandı — M8.8-02.1.)*
- **Skin sanatı TAMAM (M8.5-14):** 20 final önizleme bağlı, gameplay
  render production. Kalan tek sanat borcu opsiyonel: Epic/Legendary
  önizlemelerindeki özel aksesuar/ifadeler gameplay tier'larında yok
  (tier başına overlay art gerekir, bkz. SKIN_ART_AUDIT §4). Android'de
  shader/aura performans ölçümü M9'da.

## Eski Next action notları (TARİHSEL)

> Önceki "Next action" metinleri — yazıldıkları anın durumu. **Güncel sıradaki
> adım: [Next action](#next-action).**

**M9-01 / M9-01.1 main'e alındı (2026-09-24, ff-only; A36 doğrulanmış ağaç
`2fd8a72`) — M9-01 production release hazırlığı ve M9-01.1 UMP / gizlilik cihaz
kapısı KAPANDI.** Entegre main'de kapı yeniden yeşil, release kapısı yalnız
OWNER/CONFIG engelli (CODE 0). Ayrı iş: `task/037` (shell_shots düzeltmesi) bu
entegrasyondan sonra ele alınacak *(→ yapıldı: `ef1053f`, main'e ff-only,
2026-09-24)*. Kalan yalnız owner/hesap kararları —
~~(a) `task/036` main kararı~~ ✅; (b) kalıcı paket kimliği; (c) kitle kararı
(AUDIENCE_DECISION §5); (d) Play Developer + AdMob hesapları, 3 reklam birimi,
GDPR mesajı → `[Release]` kimlikleri; (e) upload anahtarı (owner oluşturur,
checklist §4); (f) gizlilik politikası metni + barındırma → URL;
~~(g) EEA / NOT_EEA cihaz kapısı (PRIVACY_CONSENT §8)~~ ✅ M9-01.1; (h) mağaza
varlıkları. Tam liste: docs/ANDROID_RELEASE_CHECKLIST.md. Aşağıdaki eski liste
tarihseldir.

Owner/ChatGPT: (1) ~~`task/034` merge kararı~~ → **main'de (9561a4c)**;
M8.9-02 kapandı, kanıt `build/qa_m8.9-02.2/device/` (38 kare, notlar) +
`build/qa_m8.9-02_integration/`. Sıradaki karar başlıkları:
(2) eklenti UMP boşluğu kararı — küçük AAR yaması (3
sarmalayıcı + #120 `Number` düzeltmesi) mi, upstream PR mi (PRIVACY_CONSENT §4)
— üretim öncesi şart; (3) COPPA / hedef kitle kararı (PRIVACY_CONSENT §6); (4)
AdMob hesabı: uygulama kaydı, rewarded + banner + interstitial reklam birimi,
Privacy & messaging GDPR mesajı → `android_export.cfg [Release]`. (5)
~~M8.10 A36 cihaz kapısı + main entegrasyonu~~ → **GEÇTİ ve MAIN'E ALINDI**
(`3fb2945`, ff-only, 2026-09-22), owner görsel kontrolü PASS; **M8.10 KAPANDI,
ilk açılış deneyimi DONDURULDU** (`docs/TUTORIAL_SYSTEM.md` §12.1, kanıt
`build/qa_m8.10.1/`). Sonra analitik sağlayıcı
(`AdEvents` / `TutorialEvents` dikişine), ardından M9 Android export (adaptive icon,
`config/icon`, release keystore, Gradle preset her makinede).
Ayrıntılı liste: PROJECT_STATUS.md §8.
