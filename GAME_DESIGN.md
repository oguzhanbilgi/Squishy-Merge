# GAME_DESIGN.md — Squishy Merge

Bu doküman kilitli tasarım kararlarını içerir. Owner onayı olmadan buradaki
sayılar/kurallar değiştirilmez. Belirsizlik varsa owner'a sorulur, varsayım
uydurulmaz.

---

## 1. Çekirdek mekanik

- Dikey bir kap (rectangle/trapezoid container, cam kavanoz DEĞİL — düz
  duvarlı basit kap, fizik karmaşıklığını azaltmak için).
- Ekranın üstünde yatay bir "drop çizgisi" var; oyuncu parmağını sürükleyerek
  bir sonraki dumpling'in x-konumunu seçiyor, bıraktığında dumpling düşüyor.
- RigidBody2D tabanlı fizik. Aynı tier'daki iki dumpling çarpışınca:
  - İkisi de silinir, çarpışma noktasında bir üst tier dumpling'i spawn olur
  - Küçük bir "pop" parçacık efekti + squash-stretch tween (scale 1.0 →
    0.8/1.2 → 1.0, ~150ms) oynar
  - Ses: her tier için farklı, artan pitch'te tek bir "pop/squish" SFX
- Kap taşma çizgisine (üstten sabit bir Y değeri) bir dumpling X saniye
  (öneri: 1.5 sn) boyunca temas ederse level/round biter (fail state).
- Tier 8 (en üst) oluşunca özel bir efekt (konfeti + büyük ses) tetiklenir
  ama oyun devam eder (o dumpling normal bir parça gibi kalır).

> **Netleştirme (owner, M1):** Tier 8 oluşunca round otomatik bitmez, ama
> board'un taşmaya yaklaşması kasıtlı bir gerilim anıdır — bu, önlenmeye
> çalışılmayacak bir "çelişki" değil, tasarımın parçası. Tek şart:
> kesin/otomatik game-over olmamalı.

### 1.1 İlk açılış tutorial'ı (owner kararı, M8.10 — KİLİTLİ; kısaltma owner 2026-11-03)

> **M8 art turundaki "Level 1'de sürükle • bırak ipucu" KALDIRILDI.** O ipucu
> onboarded bir oyuncu Level 1'i tekrar oynadığında da çıkıyordu ve gerçek
> bir onboarding değildi. Yerini M8.10'un etkileşimli tutorial'ı aldı; iki
> sistem aynı anda YAŞAMAZ.

**Yalnız GERÇEKTEN YENİ oyuncu** (`onboarding_completed == false`) açılışta
doğrudan gerçek Level 1 tutorial'ına girer — Ana Sayfa → OYNA → Harita
yolculuğu yok. Onboarded oyuncu Level 1'i tekrar oynadığında **hiçbir
tutorial öğesi görmez**; sonsuz mod ve Level 2+ hiç görmez.

Adımlar (**owner kararı 2026-11-03 — kısa tutorial**): karşılama (maskot + BAŞLA) → ilk bırakma (gerçek
sürükle/bırak, güvenli banda sınırlı) → eşleştirme (ikinci T1 birinciye hizalanır) → **GERÇEK merge** (T2
production fizikten doğar; sahte merge YOK) → kısa kutlama ("Harika!", ~1,25 sn, kendiliğinden) → **hedef**
(HUD hedef plakası spot + **OYNA** → tutorial biter). Küçük bir **ATLA** kontrolü her an var (ana CTA değil;
son adımda gizli). Rehberli kısım ~15–35 sn.

*(Owner 2026-11-03: merge'den sonraki art arda dört açıklama kartı — hedef / tehlike çizgisi / güçler / hazırsın —
iki kısa adıma indi: kutlama + hedef. "Hazırsın" kartı kaldırıldı.)* **Tehlike çizgisi ve güçler artık oyuncu o
mekaniğe İLK KEZ rastladığında tek seferlik bağlamsal ipucuyla anlatılır** (`TutorialHints`):

- **Tehlike:** ilk gerçek tehlike anında (board'un gerçek taşma sinyali — çizgide oturan, yavaşlamış parça; düşen
  parça sayılmaz) çizgi halkalanır + "Parçaların bu çizginin üstünde kalmasına izin verme!".
- **Güçler:** tehlike ipucu görüldükten sonra, SONRAKİ bir round'daki ilk tehlike anında güç tepsileri halkalanır +
  "Zorlanırsan güçler burada." Oyuncu bir güç slotuna kendisi basarsa güçleri keşfetmiştir — ipucu gösterilmez.
- İpucu küçük ve kompakttır, **girdiyi kilitlemez, oyunu dondurmaz**, ~3 sn sonra ya da ekrana ilk dokunuşta
  kapanır (dokunuş oyuna geçer); round başına en çok bir; mola / Ayarlar / devam / refill / sonuç / reklam / pencere
  açıkken gösterilmez (açılırsa kapanır); meydan okumada yok. Her ipucu bir kez (`user://tutorial_hints.cfg`, oyun
  kaydı değil); yalnız kısa tutorial'ı bitiren ya da atlayan oyuncuda — eski 4 kartlık tutorial'ı görmüş oyuncu
  ipucu görmez.

Tutorial **ÖDÜL VERMEZ** (Hamur, sandık, ekstra güç yok) ve başlangıç güç
stoğuna dokunmaz. Tutorial boyunca reklam, UMP formu ve günlük ödül
mutasyonu YOK. Tam akış, kalıcılık ve ilk gün kuralı:
[docs/TUTORIAL_SYSTEM.md](docs/TUTORIAL_SYSTEM.md).

## 2. Tier listesi (8 tier)

| # | İsim (placeholder) | Yarıçap (px) | Çap (px) | Not |
|---|---|---|---|---|
| 1 | Mini Dumpling | 22 | 44 | En küçük, en sık düşen |
| 2 | Küçük Dumpling | 27 | 54 |  |
| 3 | Dumpling | 34 | 68 |  |
| 4 | Şişkin Dumpling | 42 | 84 |  |
| 5 | Büyük Dumpling | 52 | 104 |  |
| 6 | Dev Dumpling | 65 | 130 |  |
| 7 | Jumbo Dumpling | 81 | 162 |  |
| 8 | Dumpling Kralı | 100 | 200 | Özel efekt tetikler |

> **Yarıçaplar M8'de ölçümle YENİDEN BELİRLENDİ.** Önceki merdiven
> (22/30/40/52/66/84/106/132) level 9-10'u fiilen kazanılamaz kılıyordu:
> owner elle doğruladı, ardından headless bot en dar kapta (370×400 px)
> 20 koşuda tier 8'e **bir kez bile** ulaşamadı.
>
> Kök sebep kap genişliği değil, üst tier'ların kaba göre büyüklüğüydü.
> Yalnızca tier 7-8'i küçültmek yetmedi (0/20 → en iyi 2/20): tepe doluluk
> tier 5-6 artıklarından da besleniyor, o yüzden merdivenin tamamı yeniden
> ölçeklendi. Tier 1 (22 px) korundu, büyüme oranı 1.26'dan **1.241**'e
> düştü — oran her adımda sabit olduğu için boyut farkı hâlâ net okunuyor.
>
> Doğrulama (`tools/bot_runner.gd`, n=40, gerçek fizik): aynı bot L10'u
> **16/40 (%40)**, L9'u **15/30 (%50)** kazanıyor. Ölçüm yöntemi M1/M2'deki ile aynı:
> `tools/tier_geometry.py` alan modeliyle adayları daraltıyor, headless bot
> gerçek fizikle karar veriyor.
>
> **Merge puan tablosuna DOKUNULMADI** — skor modeli geometriden bağımsız,
> dolayısıyla §5.1'deki yıldız eşikleri de geçerliliğini koruyor.

> **Merge puan tablosu (M2'de KİLİTLENDİ):** bir tier'a birleşildiğinde
> kazanılan puan — tier 2: 50, 3: 70, 4: 90, 5: 110, 6: 130, 7: 150, 8: 200.
> M2 balans pasında modellendi: tier 8'e ulaşan oyuncunun skoru medyan ~4740
> (p5 4360 / p95 5150), yani level 10'un "skor ≥ 5000" hedefine 2-3 merge
> kalıyor — hedef anlamlı kalıyor ama ikinci bir yığın kurmayı gerektirmiyor.
> Önceki tablo (30/40/50/60/70/80/100) tier 8'de sadece ~2630 veriyordu ve
> level 10'u pratikte imkânsız kılıyordu.

Sadece tier 1-3 arası düşer (drop pool). Bu, Suika-tarzı oyunların standart
zorluk dengelemesi — üst tier'lar sadece merge ile elde edilir.

> **Çekim bağımsız rastgele DEĞİL — torba (bag randomizer), M8'de değişti.**
> Owner L9/L10'u bitirdi ama "adil hissetmedi" dedi. Kök sebep: her drop
> bağımsız uniform çekiliyordu, bu da oyuncunun elinden bağımsız şanssız
> seriler üretiyordu.
>
> Ölçüm (80 drop'luk bir round, 200.000 deneme) — en uzun aynı-tier serisi:
>
> | model | medyan | p95 | max | 5+ seri içeren round |
> |---|---|---|---|---|
> | bağımsız uniform (eski) | 4 | 7 | 16 | **%48** |
> | torba, tier başına 3 kopya (yeni) | 3 | 4 | 6 | %4.3 |
>
> Kompozisyon adaleti de düzeliyor: 80 drop'ta bir tier'i görme sayısı
> bağımsızda p5-p95 aralığı 20-34 iken torbada 26-27 (ideal 26.7).
>
> Torba 9 parçadan (tier 1/2/3'ten üçer kopya) oluşur, karılır, sırayla
> çekilir, boşalınca yeniden doldurulur. Torba başına 2 kopya 5+ serileri
> tamamen siler ama "iki tane gördüm, üçüncüsü gelmez" diye tahmin
> edilebilir hale gelir; 3 kopya adaletin neredeyse tamamını verirken
> çeşitliliği korur. Uygulama: `scripts/game/drop_bag.gd`, torba round
> başına sıfırlanır.

## 3. Level tablosu (v1 — 10 level; 11–30 owner kararı 2026-10-28, aşağıda)

| Level | Hedef | Kap genişliği |
|---|---|---|
| 1 | Tier 5'e ulaş (vc12; önce tier 4) | Geniş |
| 2 | Tier 5'e ulaş (vc12; önce tier 4) | Geniş |
| 3 | Tier 6'ya ulaş (vc12; önce tier 5) | En geniş (630) |
| 4 | Tier 6'ya ulaş | Orta-geniş |
| 5 | Tier 6'ya ulaş | Orta |
| 6 | Tier 7'ye ulaş | Orta |
| 7 | Tier 7'ye ulaş | Dar |
| 8 | Tier 7 + skor ≥ 6500 (vc12; önce 6750) | Dar (440; önce 420) |
| 9 | Tier 8'e ulaş | Geniş (600, vc12; önce 420) |
| 10 | Tier 8 + skor ≥ 5000 | Orta-geniş (520, vc12; önce 370) |

> **Süre baskısı YOK (owner kararı, M8).** Hiçbir level'da süre veya hamle
> limiti yok; tek başarısızlık koşulu taşma. *(TASK/047: bırakış bütçesi YALNIZ ayrı, isteğe
> bağlı günlük MEYDAN OKUMA modunda — §5.11; sabit level'lar ve sonsuz mod aynen.)* Süre limiti konseptin
> "rahatlatıcı/ASMR" pozisyonuyla çelişiyordu — kasıtlı olarak kaldırıldı,
> tekrar sorulmasına gerek yok. Süre göstergesi de HUD'dan çıkarıldı.
>
> **vc12 (owner 2026-12-22): L1–L3 hedefi +1 tier.** İlk bölümler birkaç birleşmede bitiyordu. Bot, medyan oyun içi
> süre / birleşme: L1 3 sn / 2 → **6 sn / 8**, L2 2 sn / 2 → **6 sn / 7**, L3 5 sn / 7 → **13 sn / 23**; kazanma üçünde de
> **%100** (yeni: L1 ve L2 n=20, L3 n=30; eski: n=6). L3'ün kabı 600 → **630**: 600 / tier 6 L17'nin kopyası olurdu. İnsan botdan yavaş oynar.
>
> **vc12 (owner 2026-12-24): L8–L10 yumuşatıldı.** İlk tier 8 denemesinde her iki round'dan biri kaybediliyordu. Bot,
> eski → yeni kazanma: L8 %70 → **%90** (n=60), L9 %43 → **%83** (n=60), L10 %43 → **%69** (n=90); medyan 38 / 45 / 44 sn.
> Eğri hâlâ yükselir (L7 %97 → L10 %69). Aşağıdaki M8 tablosu ve "zorluk L8–L10'da" notu tarihçedir.
>
> **Zorluk ayarı (M8):** L4 tier 5→6, L6 tier 6→7, L8'e L10 desenindeki gibi
> skor eşiği (6750) eklendi. Headless bot ölçümleri:
>
> | level | kap | hedef | kazanma |
> |---|---|---|---|
> | 4 | 540 | tier 6 | %97 (n=30) |
> | 5 | 480 | tier 6 | %100 (n=30) |
> | 6 | 480 | tier 7 | %100 (n=30) |
> | 7 | 420 | tier 7 | %97 (n=30) |
> | 8 | 420 | tier 7 + 6750 skor | **%70 (n=60)** |
> | 9 | 420 | tier 8 | %43 (n=30) |
> | 10 | 370 | tier 8 + 5000 skor | %43 (n=30) |
>
> **Ölçümün söylediği:** hedef tier'ı artırmak L4/L6'da neredeyse hiçbir şey
> değiştirmedi (%100 → %97/%100). Süre baskısı olmayan geniş kapta bot hedef
> tier 5 de olsa 7 de olsa kazanıyor — zorluğu belirleyen şey **kap genişliği**
> ve **skor eşiği**, hedef tier değil. L8'deki sıçrama (%97 → %70) bunu
> doğruluyor: tek etkili kaldıraç skor eşiği oldu.
>
> **L1-L7 zorluk kaldıracı olarak kap genişliği kullanılmadı — bilinçli,
> giriş/ısınma level'ları.** (owner kararı, M8: kolay kalmaları rahatlatıcı
> konseptle tutarlı; asıl zorluk L8-L10'da.)
>
> Ölçüm notu: süre limitleri zaten pratikte bağlayıcı değildi. Kaldırmadan önce/sonra
> headless bot sonuçları L9'da %50→%43, L10'da %40→%43 (fark gürültü içinde) —
> koşular saat dolmadan çok önce taşmayla bitiyordu. Yani bu değişiklik
> zorluğu değil, oyunun HİSSİNİ değiştiriyor.

### 3.1 Level 11–30 (owner kararı 2026-10-28)

Aynı kurallar (süre / hamle limiti yok, tek başarısızlık taşma; yıldız eşikleri hedef tier'dan, §5.1), aynı
kaldıraçlar: **kap genişliği + skor eşiği** (hedef tier az etkili). Hiçbir level eski L10'dan (%43; vc12'de %69) zor değil; zor
level'ların arkasından nefes level'ı gelir. Sonsuz mod **Level 3** tamamlanınca açılır (§4; vc12'ye kadar Level 10).
Headless bot (`tools/bot_test.tscn`, revive reddedilir), **n=10** — kaba ölçüm, ±15 puan gürültü (aynı 480/tier 8
kurulumu L18'de %50, L27'de %70 ölçtü — L27 2026-11-01'de 500 px oldu, aşağıdaki not):

| level | kap | hedef | bot kazanma |
|---|---|---|---|
| 11 | 600 | tier 7 | %98 (nefes; gap fix 2026-11-01 — eskiden L4 kopyası 540/tier 6) |
| 12 | 450 | tier 7 | %93 (gap fix 2026-11-01 — eskiden L6 kopyası 480) |
| 13 | 480 | tier 7 + 4000 skor | %100 |
| 14 | 420 | tier 6 | %100 (gap fix 2026-11-01 — eskiden L7 kopyası tier 7) |
| 15 | 420 | tier 7 + 6000 skor | %80 |
| 16 | 540 | tier 7 + 6000 skor | %100 |
| 17 | 600 | tier 6 | %100 (nefes) |
| 18 | 480 | tier 8 | %50 |
| 19 | 450 | tier 7 + 6000 skor | %90 (nefes) |
| 20 | 450 | tier 8 | %55 (gap fix 2026-11-01 — eskiden L9 kopyası 420) |
| 21 | 540 | tier 7 | %100 (nefes) |
| 22 | 480 | tier 7 + 6000 skor | %100 |
| 23 | 510 | tier 8 | %80 |
| 24 | 540 | tier 7 + 8000 skor | %100 |
| 25 | 480 | tier 6 + 3000 skor | %100 (nefes) |
| 26 | 480 | tier 7 + 7500 skor | %82 (gap fix 2026-11-01 — eskiden L8 kopyası 420/6750) |
| 27 | 500 | tier 8 | %68 (gap fix 2026-11-01 — eskiden L18 kopyası 480) |
| 28 | 450 | tier 7 + 7000 skor | %60 |
| 29 | 510 | tier 7 | %99 (nefes; gap fix 2026-11-01 — eskiden L14 kopyası 420) |
| 30 | 400 | tier 8 + 5000 skor | %50 (final; L10'dan 30 px geniş) |

> **Kopya level düzeltmesi (owner directive 2026-11-01 — gap fix):** L11 (= L4), L26 (= L8) ve L29 (= L14)
> birebir aynı kurulumlardı; her biri sırasındaki zorluk rolünü koruyarak ayrıştırıldı. Headless bot (aynı araç, revive
> reddedilir), önce (n=30) → sonra (n=80, iki bağımsız 40'lık koşu): L11 %100 (540/tier 6) → **%98** (600/tier 7, nefes); L26 %80
> (420/tier 7 + 6750) → **%82** (480/tier 7 + 7500; L25 %100 ile L27 arasında); L29 %97 (420/tier 7) →
> **%99** (510/tier 7, finalden önce nefes). Aynı ölçümde komşular (n=30): L10 %43, L25 %100, L28 %63, L30 %43.
>
> **İkinci tur (aynı directive):** kalan kopya çiftlerinin SONRAKİ level'ı ayrıştırıldı (L1 = L2 ısınma olarak bilinçli
> kaldı). Önce (n=30, eski kurulum) → sonra (n=80): L12 %100 (= L6, 480/tier 7) → **%93** (450/tier 7); L14 %97
> (= L7, 420/tier 7) → **%100** (420/tier 6; L29'dan da farklı); L20 %40 (= L9, 420/tier 8) → **%55** (450/tier 8; L19 ile
> nefes L21 arasında); L27 %53 (= L18, 480/tier 8) → **%68** (500/tier 8; L26 %82 ile L28 %63 arasında). Artık L1 = L2
> dışında hiçbir iki level (kap, hedef tier, skor hedefi) paylaşmıyor — `tools/daily_challenge_test.gd` bunu kilitliyor.

İlerleme metinleri level sayısından türetilir: yıldız toplamı x/90, profil LEVEL x/30. Başarımlar DEĞİŞMEDİ
(`levels_10`, `stars_30` hedefleri aynen; `stars_30` açıklaması owner onayıyla 2026-10-28'de "30 yıldız kazan." oldu — 90 yıldızın 30'u).

Level datası bir Godot Resource (`.tres`) olarak tanımlanır — kod değişmeden
yeni level eklenebilmeli (data-driven, owner'ın istediği gibi).

> **Kap genişliği px karşılıkları (M2'de ölçümle belirlendi):**
> Geniş 600 · Orta-geniş 540 · Orta 480 · Dar 420 · En dar 370.
> Oynanabilir yükseklik (taban–taşma çizgisi) tüm level'larda 400 px
> (M1'de ölçülerek kilitlendi); GAME_DESIGN yüksekliği level başına
> değiştirmiyor. En dar kap (370 px) tier 8'in 200 px çapına 170 px,
> iki tier-7'nin yan yana 324 px'ine 46 px pay bırakıyor — M8'den önce
> bu paylar sırasıyla 106 px ve **-54 px** (yani sığmıyordu) idi.

### 3.2 Üst üste kaybedene yardım (vc12, owner kararı 2026-12-24)

Aynı sabit level **2 kez üst üste** kaybedilince sonraki denemelerde kap **+120 px** genişler (en çok **660**), level
kazanılınca biter. Hedef, skor eşiği, yıldız kuralı ve ekonomi aynen. Gizli değildir: ikinci kayıp ekranı "Bir dahaki
denemede kabın daha geniş!" der. Sonsuz mod, meydan okuma ve yarıda bırakılan round dışında. Sayaç `user://loss_help.cfg`
(oyun kaydına dokunulmaz; oyunu kapatıp dönen oyuncu yardımı kaybetmez). Kod: `scripts/game/loss_help.gd`. Bot: L10
%69 → **%83** (n=30), L8 %90 → **%93** (n=30).

## 4. Sonsuz mod

**Level 3** tamamlanınca açılır (vc12, owner kararı 2026-12-22; önce Level 10 — 28 günde 36 oyuncudan yalnız 2'si
burada bir tur bitirmişti). Hamle/süre limiti yok. Sadece skor ve kişisel
rekor (local save, bulut yok). Bu, asıl "bir tane daha" döngüsünün yaşadığı
yer.

> **Kap genişliği 720 px — §3'teki level genişliklerinden BAĞIMSIZ (M8).**
> Eskiden 600 idi, yani §3'ün "Geniş" etiketiyle aynı değer. Artık ayrı bir
> değer: level genişlikleri değişirse bu değişmez, bu değişirse onlar
> değişmez. `resources/levels/endless.tres` içinde duruyor.
>
> Neden: annihilation tek başına tipik oturumu uzatmıyordu (bkz. aşağıdaki
> annihilation notu). Kap genişliği medyanı gerçekten hareket ettiren
> kaldıraç çıktı. Ölçüm (annihilation açık, n=20 her genişlik için):
>
> | kap | süre medyan | süre p90 | merge medyan | medyana etki |
> |---|---|---|---|---|
> | 600 (eski) | 72 sn | 109 sn | 153 | — |
> | 680 | 79 sn | 124 sn | 168 | +%10 |
> | **720 (yeni)** | **91 sn** | **123 sn** | **199** | **+%27** |
> | 780 | 91 sn | 134 sn | 192 | +%26 |
> | 800 | 91 sn | 140 sn | 194 | +%27 |
>
> **Etki 720'de doyuyor** — 780 ve 800 medyana hiçbir şey eklemiyor, sadece
> üst dilimi uzatıyorlar. O yüzden daha genişi anlamsız.
>
> **Görsel bedeli:** viewport 720 px geniş ve duvarlar kabın DIŞINA
> çiziliyor, dolayısıyla 720'lik kapta yan duvarlar ekran dışında kalıyor —
> sonsuz modda oyun alanı ekranı kenardan kenara dolduruyor. Taban ve taşma
> çizgisi görünür durumda; danger state'in kırmızı duvarları görünmüyor ama
> çizgi ile çizginin altındaki kırmızı bant görünüyor, yani tehlike hâlâ
> okunuyor. Level modunda duvarlar aynen duruyor.
>
> **KARAR (owner, M8): duvarların görünmemesi KABUL EDİLDİ, kozmetik bir
> durum sayılıyor.** Sonsuz mod bilerek kenardan kenara dolu bir oyun alanı;
> tekrar sorulmasına gerek yok.
>
> Değerlendirilip ELENEN iki alternatif:
> - **680'e düşmek** (duvarlar tam ekran kenarına oturur): kazancın yalnızca
>   üçte birini veriyor, asıl hedef olan medyan uzamasını sağlamıyor.
> - **Sonsuz modda kamerayı ~%5 uzaklaştırmak** (hem 720 hem görünür duvar):
>   dokunmatik nişan alma koordinatlarının da dönüştürülmesini gerektiriyor.
>   Headless bot girdi yolunu hiç kullanmıyor (doğrudan `_set_aim` çağırıyor),
>   dolayısıyla eklenecek nişan düzeltmesi otomatik doğrulanamıyordu.
>   Risk/getiri dengesi olumsuz bulundu.

> **Tier 8 annihilation — YALNIZCA sonsuz modda (owner kararı, M8).**
> Sonsuz modda iki tier 8 çarpışınca **ikisi de yok olur**: büyük bir
> parçacık patlaması, güçlü ekran sarsıntısı, **+600 puan** bonus ve combo
> sayacına normal bir merge gibi katkı.
>
> Neden gerekli: tier 8'ler birikip yer açmıyordu, oturum erken bitiyordu.
> Neden 600: oyundaki en büyük tek seferlik ödül tier 8 oluşması (200) idi;
> annihilation bunun 3 katı olarak açık ara en büyük ödül oluyor ama tipik
> bir oturumun toplam skoru (~13.000) içinde baskın hale gelmiyor.
>
> **Level modunda BU KURAL YOK.** §1'deki "tier 8 oluşunca round otomatik
> bitmez, parça normal bir parça gibi kalır" kararı level'larda aynen
> geçerli; orada tier 8'ler birikmeye devam eder ve taşma riskinin parçası
> olur. Kod tarafında ayrım `LevelData.is_endless` üzerinden yapılıyor
> (`Dumpling.annihilates_at_max`). Doğrudan test edildi: aynı anda iki tier 8
> bırakıldığında sonsuz modda ikisi de yok oluyor (+600), level 10'da ikisi
> de tahtada kalıyor (+0).
>
> **Ölçüm — beklenen etkiyi TAM vermiyor** (headless bot, sonsuz mod, n=24
> her koşul için):
>
> | | kapalı | açık |
> |---|---|---|
> | süre medyan | 68 sn | 65 sn |
> | süre ortalama | 71 sn | 70 sn |
> | süre **p90** | 87 sn | **119 sn** |
> | en uzun oturum | 89 sn | 129 sn |
> | merge p90 | 194 | 265 |
> | skor p90 | 16.760 | 23.540 |
>
> Yani annihilation **tipik oturumu uzatmıyor**, üst dilimi belirgin biçimde
> uzatıyor. Sebep: kural ancak aynı anda İKİ tier 8 varken tetikleniyor, bu
> da zaten uzun süren oturumlarda oluyor. Kısa oturumlar tier 8'e hiç
> ulaşmadan bittiği için etkilenmiyor.
>
> Medyan oturumu da uzatmak istenirse kaldıraç bu kural değil; sonsuz modun
> kap genişliği (şu an 600) veya tek bir tier 8'i bir süre sonra eritmek gibi
> ayrı bir mekanik gerekir. Owner kararı, yapılmadı.

## 5. Ödül / bağımlılık sistemi

### 5.1 Level sonu akışı

> **Yıldız kriteri (M3'te tanımlandı):** Eşikler, o level'ın hedef tier'ına
> *ulaşan* oyuncuların o andaki skor dağılımından okunuyor. Dağılım Monte Carlo
> simülasyonuyla üretiliyor (`tools/star_thresholds.py`, 40.000 örnek): her drop
> tier 1-3'ten uniform gelir, aynı tier'dan iki parça olunca birleşir. Bir
> tier'a ulaşmak için gereken merge sayıları oyuncu becerisinden bağımsız
> olduğu için bu dağılım doğru; beceri sadece hayatta kalıp kalmadığını belirler.
>
> - **1★** — level hedefini tamamla (mevcut kazanma koşulu)
> - **2★** — kazan VE skor ≥ dağılımın **medyanı (p50)**
> - **3★** — kazan VE skor ≥ dağılımın **p85**'i
>
> | hedef tier | 2★ (p50) | 3★ (p85) |
> |---|---|---|
> | 4 | 160 | 210 |
> | 5 | 430 | 530 |
> | 6 | 1040 | 1190 |
> | 7 | 2260 | 2430 |
> | 8 | 4730 | 4990 |
>
> Sonsuz modda yıldız yok; sadece skor ve kişisel rekor.
>
> **Skor hedefli level'lar — devam kuralı (owner kararı 2026-11-01, seçenek b — KİLİTLİ):**
> round iki hedef de tutunca bittiği için, skor hedefi hedef tier'ın **2★ eşiğine (p50) eşit ya da
> üstünde** olan level'da her kazanma zaten ≥ 2★ ve bugünkü tüm bu level'larda skor hedefi p85'in de
> üstünde → eskiden **her kazanma 3★** idi (tier eşikleri ayırt etmiyordu). Bu level'larda:
>
> - **3★** — devam (revive) KULLANMADAN kazan
> - **2★** — en az bir devam kullanarak kazan
> - (kayıp 0★; tier eşikleri yine hesaplanır, devam yalnız üst sınırı 2★'a indirir — bugünkü level'larda
>   sonuç tam olarak 3★ / 2★)
>
> Kapsam level verisinden türer (`LevelData.is_revive_star_gated()`: skor hedefi > 0 VE ≥ hedef tier'ın p50'si;
> kod listesi yok). 2026-11-01 level verisiyle **12 level:** L8, L10, L13, L15, L16, L19, L22, L24, L25, L26,
> L28, L30. Skor hedefi olmayan (tier-only) level'lar ve eşikleri **aynen**; devam onlarda yıldızı
> değiştirmez. "Devam kullanıldı" yalnız o round'un board'undan okunur (`GameBoard.revives_used()`), kayda
> yazılmaz; kayıtlı yıldız yine **en iyi** değerdir (yalnız yükselir — devamlı tekrar 3★'ı düşürmez).
> Sonuç ekranı / harita yalnız yıldız sayısını gösterir; yeni metin / UI yok.
> *(Tarihsel: M3–M8'de bu çakışma yalnız L8 ve L10'da vardı ve "formüle istisna eklenmedi — bitirmek her
> zaman 3★" diye kabul edilmişti; 11–30 eklenince kapsam 12 level'a çıktı ve owner 2026-11-01'de bu kuralı
> seçti.)*
>
> Eşikler `TierConfig.SCORE_P50` / `SCORE_P85` dizilerinde sabit duruyor —
> percentile kapalı formülle çıkmadığı için koddan hesaplanamıyor. **Merge puan
> tablosu değişirse script tekrar çalıştırılıp bu diziler güncellenmeli.**

1. Hedefe ulaşıldı/ulaşılamadı ekranı
2. 1-3 yıldız, TEK TEK gecikmeli reveal (her biri ~400ms arayla, "pat" sesiyle)
3. Sandık açılış animasyonu (aşağıya bakın)
4. Başarısız olunsa bile küçük bir teselli ödülü + hemen "tekrar dene" butonu
4a. **SONRAKİ BÖLÜM (owner kararı 2026-11-03):** kazanılan SABİT level'ın sonucunda büyük birincil
   "▶ SONRAKİ BÖLÜM [N+1]" butonu Level N+1'i doğrudan başlatır; HARİTA ikincil, tekrar oyna yanında küçük ↻.
   Yıldız / level kilidi / XP / sandık / görev sonuç açılmadan önce tek yazmada kaydedilmiştir ve round bitişi
   molası (geçiş reklamı) sonuçtan önce geçer — buton yalnız rotadır. Haritanın kilit açma animasyonu oyuncu
   haritaya bir sonraki girişinde (en yeni açılışla) oynar. Bildirim izni (§5.4.2) ve değerlendirme istemi (§5.4.3)
   vc12'den beri (owner 2026-12-22) bu yolda da sorulur: izin penceresi sonucun üstünde açılır, cevap gelince N+1 başlar;
   değerlendirme sırası geldiyse SONRAKİ BÖLÜM o seferlik HARİTA yolundan gider. İkisi aynı basışta olmaz. **Yok:** son level (30), sonsuz,
   meydan okuma, kayıp (kayıp ekranı değişmedi). Yaş sorusu (TASK/043) bekliyorsa — vc12: Level 3'ün
   sonucunda — SONRAKİ BÖLÜM o seferlik HARİTA yolundan gider (yaş ekranı ve rıza formu round'un üstüne gelmez).
5. **"▶ x2 +N" (owner kararı 2026-10-28):** kazanılan SABİT level'ın sonucunda, round'un sandıklarından gelen Hamur
   (N > 0; parça ödülü sayılmaz) oyuncunun açık seçimiyle bir ödüllü reklamla **bir kez daha** verilir — sonuç başına 1,
   ödül butonda izlemeden önce yazılı, yalnız reklam HAZIRKEN görünür, yalnız SDK "ödül kazanıldı" verir. Sonsuz / kayıp
   / meydan okuma / tutorial'da yok; Reklamları Kaldır sahipleri de görür (ödüllü reklam kalır). Tek yer
   `RewardedPolicy.RESULT_DOUBLE_PER_RESULT` / `result_double_amount`; ayrıntı docs/monetization/ADS_SYSTEM.md §21.

### 5.2 Sandık sistemi

> **TASK/044 dil notu:** bu bölümdeki "skin" = **koleksiyon parçası
> (Squishy)** — oyuncuya "Yeni Squishy keşfedildi!". Oranlar, havuz, geri düşüş
> ve miktarlar **DEĞİŞMEDİ**; yalnız parçanın gameplay'i boyaması kalktı (§5.3).

**Sandık kaynağı:**
- Her level tamamlanışında 1 sandık
- Ayrıca her 75 merge işleminde bir "bonus sandık" (level'dan bağımsız —
  oyuncuyu sürekli oynamaya bağlar)

Sandık açılışı **iki bağımsız ruleden** oluşur. Bu ikisi ayrı kavramdır ve
karıştırılmamalıdır.

**Rule 1 — RARITY (sandığın kalitesi). KİLİTLİ, owner onaylı:**

| rarity | oran |
|---|---|
| Common | %60 |
| Rare | %25 |
| Epic | %12 |
| Legendary | %3 |

**Rule 2 — ÖDÜL TİPİ (o kalitede ne çıkacağı). KİLİTLİ, owner onaylı (M8.5):**

| ödül tipi | oran |
|---|---|
| Skin (koleksiyon parçası / Squishy) | **%30** |
| Hamur | **%70** |

Ödül tipi rarity'den **bağımsızdır**: Legendary bir sandık da %70 olasılıkla
Hamur verir — ama Legendary miktarında (150).

**Bir sandık her zaman TEK bir şey verir** — ya skin ya Hamur, ikisi birden
asla değil.

**Skin sonucu (deterministik kural):**
- O rarity'de oyuncunun **sahip olmadığı** skin varsa, onlardan biri
  rastgele seçilip verilir. Yani skin sonucu çıktıysa **gerçekten yeni bir
  skin açılır**; sahip olunanlar havuzdan baştan elenir.
- O rarity'de açılmamış skin kalmadıysa (bölüm tamamlanmış ya da hiç skin
  tanımlı değilse) aynı rarity'nin Hamur karşılığına düşülür.

**Hamur sonucu — rarity başına miktar:**

| rarity | Hamur |
|---|---|
| Common | 10 |
| Rare | 25 |
| Epic | 60 |
| Legendary | 150 |

Teselli ödülü (kaybedilen round): **5 Hamur** — rarity'den bağımsız.

- **Hamur harcanabilir: §5.6'daki mağaza v1 kapsamında.** (M8'de değişti;
  eski "v1'de harcanacak yer yok, shop v1.1'de" kararı geçersiz.)

> **M8.5 öncesi kural neydi (artık geçersiz):** sandık ödül tipi rulesi
> YOKTU. Sandık o rarity'den rastgele bir skin seçiyor, oyuncu ona zaten
> sahipse Hamur'a çeviriyordu ("duplicate → Hamur"). Bu, koleksiyon
> doldukça skin verme oranının kendiliğinden düşmesi demekti ve mağazayı
> fiilen işlevsiz bırakıyordu (`tools/shop_economy.py` ölçtü).
> Artık skin/Hamur ayrımı açık bir %30/%70 rulesi; "duplicate" kavramı ise
> yalnızca *o rarity'nin tamamı toplanmışsa* devreye giren bir geri düşüş.

### 5.3 Koleksiyon albümü

**OWNER KARARI (TASK/044 — KİLİTLİ): gameplay skinleri EMEKLİ.** Squishy
koleksiyon sanatı değerli kalır ama oyundaki parçaların görünümünü ARTIK
DEĞİŞTİRMEZ: doğan parça, merge sonucu, tier görselleri her zaman tier'ın
kanonik sprite'ı (fizik / skor / RNG zaten dokunulmazdı). Koleksiyon bir
**tamamlama / statü hedefi**; sahip olunan parça sanatı yalnız **Koleksiyon**
ve **Profil avatarı / vitrini**nde görünür — gameplay'de DEĞİL.

- Katalog **20 parça (kilitli)**, rarity 8 Yaygın / 6 Nadir / 4 Epik / 2
  Efsanevi (id'ler ve sanat aynı). Sahiplik korunur — kayıt alanı tarihsel
  adıyla `unlocked_skins` (eski kayıtlar bozulmasın diye yeniden adlandırılmadı).
- **Albüm:** başlıkta KOLEKSİYON N/20 + ilerleme rayı (20/20 altın + yıldız,
  ödül YOK) + altın VİTRİN N/3 çipi + rarity sayaçları (YAYGIN 3/8 …); rarity
  bölümlü 3 sütun kart. "Varsayılan" kartı YOK (takılacak görünüm kalmadı;
  kanonik Squishy bir koleksiyon parçası değil, sayaca girmez).
- **Kart durumları:** KİLİTLİ (gerçek final sanat buzlu + kilit rozeti — M8.5-14 /
  M8.6-06 owner kararı, silüet yok; ad Mağaza'da zaten görünür) · SAHİP ·
  VİTRİNDE (altın yıldız plakası). **"TAKILI" durumu ve takma dili YOK.**
- **Karta dokunmak parça DETAYINI açar** (kayda yazmaz): büyük sanat (rarity
  halesi + candy kaide), KOLEKSİYON PARÇASI · ad · rarity etiketi · durum çipi ·
  kısa not; tek hâkim eylem:
  - sahip, vitrinde değil → **VİTRİNE EKLE**
  - vitrinde → **VİTRİNDEN ÇIKAR** (+ ilk yuvada değilse **AVATAR YAP**)
  - kilitli → **MAĞAZAYA GİT** (not: sandıklardan çıkabilir ya da Mağaza'da N
    Hamur; Koleksiyon satın ALMAZ)
- **Profil vitrini** (kayıt `profile_showcase`, sıralı kararlı id listesi; ilk
  eleman profil avatarı): en fazla **3**; yalnız **sahip olunan + katalogda
  bulunan** id; **tekrar yok**; katalogdan kalkan id okumada güvenle **yok
  sayılır**; **boş vitrin geçerli**. Vitrin doluyken VİTRİNE EKLE **açık bir
  değiştirme adımı** açar ("Hangisinin yerine koyalım?" — üç yuva kutusu;
  seçilen yuvaya girer, diğerleri yerinde kalır; VAZGEÇ / geri hiçbir şey
  yazmaz). **Sessiz / rastgele değiştirme YOK.** Vitrinin gameplay'e HİÇBİR
  etkisi yok. Her geçerli vitrin işlemi tek kayıt yazması.
- **Eski kayıt:** `equipped_skin` (M8.5–M9) yüklemede BİR kez okunur — kayıtta
  vitrin yoksa ve id sahip olunan bir katalog parçasıysa vitrinin ilk (avatar)
  yuvasına taşınır; anahtar bellekten silinir (bir sonraki doğal kayıtta
  dosyadan da). Boş / sahip olunmayan / katalogda olmayan / biçimsiz id → boş
  vitrin. Yüklemede disk yazması yok; gameplay bu anahtarı HİÇ okumaz.
- Parça kaynakları DEĞİŞMEDİ: sandık (§5.2), günlük sandık (§5.4.1), Mağaza (§5.6).

> **Tarihçe (M8.5 – M9, TASK/044 ile GEÇERSİZ — kararların izi için
> korunuyor):** albüm eskiden "gardırop"tu; aşağıdaki "takma" kuralları artık
> uygulanmaz.

- Basit bir grid ekranı: kaç skin'den kaçı açıldı. Toplam skin sayısı:
  **20 (kilitlendi)**
- Açılmamış skin'ler silüet olarak görünür

**Skin seçimi (M8.5).** Albüm pasif bir vitrin değil: sahip olunan bir karta
dokunmak o skin'i **takıyor** ve seçim kayda yazılıyor. Grid'in ilk kartı her
zaman **"Varsayılan"** (orijinal dumpling görünümü) ve o da seçilebilir —
kayıtta boş string olarak tutulur. Kilitli karta dokunmak hiçbir şey yapmaz.
Takılı kart yeşil çerçeve + **"TAKILI"** etiketiyle işaretlenir.

Takılı skin oyunda hem yeni bırakılan parçalara hem merge sonucu oluşan yeni
tier'lara uygulanır.

> **DURUM (M8.5-14): final preview art complete / production gameplay
> render complete.** Kazan → koleksiyonda gör → seç → kaydet → oyunda
> uygulan döngüsü çalışıyor; koleksiyon/mağaza owner'ın 20 final önizleme
> görselini gösteriyor; gameplay'de 8 tier karakteri korunup yalnız hamur
> gövdesi skin'in rengi/deseni/malzemesiyle boyanıyor (gövde maskesi +
> shader, `scripts/game/skin_visual.gd`). Rarity: Common/Rare yalnız
> malzeme, Epic gövde içi sparkle, Legendary sparkle + kompakt aura —
> hepsi kozmetik, fizik/skor/RNG'ye dokunmaz. Ayrıntı: `SKIN_ART_AUDIT.md`.
> Bilinen sınır: Epic/Legendary önizlemelerindeki özel aksesuarlar
> gameplay tier'larında yok (ayrı overlay art turu gerekir).
>
> **M8.5-13 (ekran, kural değişmedi):** albümün üstünde bir **vitrin** var:
> takılı skin'in (ya da dokunulan kilitli kartın) büyük önizlemesi, ad,
> rarity, durum ve tek aksiyon ("Tak" / kilitliyse "Mağazaya Git").
> Kilitli kartlar silüet + kilit + **fiyat** gösteriyor; ad soluk ama
> okunur (mağazada zaten görünüyordu). Vitrin ve mağaza satırı kilitli
> skin'in GERÇEK önizlemesini gösterir (kilit rozetiyle) — grid silüet. Sahip olunan karta dokunmak yine
> doğrudan takıyor. Önizleme oyundaki render'la aynı materyali kullanıyor;
> skin başına hazır görsel için `SkinData.preview_texture` alanı var.
>
> **M8.6-06 (owner brief'i, ekran; kural değişmedi):** production
> gardırop. Grid kartı da kilitli skin'in **gerçek final sanatını** gösterir
> (buzlu gövde + kilit rozeti + fiyat; silüet yok — "arzu uyandırsın").
> Karta dokunmak artık yalnız **seçer** (vitrin güncellenir, kayıt
> değişmez); takma vitrindeki **TAK** ile (tek kanonik `equip_skin`).
> Takılı kart nane **TAKILI** plakası; ilk seçenek yine Varsayılan ve
> takılabilir — **06.1:** galerinin en üstünde YAYGIN plakasının ÜSTÜNDE
> ayrı bir "ORİJİNAL" taban şeridi (20 koleksiyon skininden biri değil,
> 0/20 sayacına girmez, fiyatsız); rarity adı oyuncuya Türkçe (YAYGIN /
> NADİR / EPİK / EFSANEVİ). Kilitli skin Mağaza'ya yönlendirilir; Koleksiyon
> satın almaz. Ayrıntı: `docs/UI_VISUAL_SYSTEM.md` §17.

### 5.4 Günlük döngü
- Günlük giriş ödülü (küçük, sabit) + ardışık gün sayacı (streak)
- Ödül miktarı: **15 Hamur** — §5.2'deki oranlarla aynı gerekçeyle GEÇİCİ
- Seri kırılırsa sayaç sıfırlanır — bu v1.1 reklam/monetizasyon kapısını
  açar ama v1'de sadece görüntülenir, işlevsel bir ödeme yok
- **M8.9-02 / 02.1 (owner kararı, KİLİTLİ):** giriş ödülü ekonomisi
  DEĞİŞMEDİ (+15, seri ilerleme/sıfırlama, geri saat koruması, günde tam bir
  kez). Oyuncuya **TEK günlük ödül penceresi** var: GÜNLÜK ÖDÜLLER (§5.4.1)
  üst bölgesinde "N. GÜN · +15 HAMUR · ALINDI" + seri şeridi olarak
  gösterilir; eski ayrı giriş ödülü penceresi kaldırıldı. Ödül pencereden
  ÖNCE tek işlemle (`DailyReward.claim_if_new_day`) yazılır; pencere yalnız
  gösterir, kapatıp açmak ikinci +15 vermez. **Onboarding tamamlanmadan giriş
  ödülü işlemi HİÇ çalışmaz.** vc10 (owner kararı 2026-12-13): tutorial'ın
  bitirildiği gün de çalışır — ilk +15 ve seri 1. gün tamamlanma gününde (eski
  M8.10 ilk gün kuralı kaldırıldı, §12.3).

### 5.4.1 Günlük ödüller — GÜNLÜK ÖDÜLLER (M8.9-02, owner kararı, KİLİTLİ)

Üç günlük sistem, her biri **AYRI kota**, yerel takvim gününe göre
(`YYYY-MM-DD`; cihaz saati geri alınırsa görülen en yeni gün geçerli kalır —
yeni ödül üretilmez; saati ileri almak çevrimdışı kayıtta engellenemez, bilinçli
kabul):

| sistem | kota | ne verir |
|---|---|---|
| **Ücretsiz sandık** | günde **1**, reklam yok | günlük sandık (aşağıda) |
| **Reklamlı +150 Hamur** | günde **3 BAŞARILI** ödüllü reklam (**owner kararı 2026-10-28**; önce günde **1**) | tam **+150 Hamur** |
| **Reklamlı sandık** | günde **2 BAŞARILI** ödüllü reklam | günlük sandık |

Bunlar mevcut ödüllü güç refill'i (§5.7.3; TASK/060: güç başına günde 2) ve devam
hakkından (§11, round başına 2) **tamamen bağımsızdır**; hiçbiri diğerinin
kotasını tüketmez. Reklamlı ödül YALNIZ "ödül kazanıldı" callback'iyle; talep,
iptal, ödülsüz kapanış, yükleme/gösterim hatası kota tüketmez.

**Günlük sandık içeriği (DAILY profili — level sonu sandığından FARKLI, §5.2
DEĞİŞMEDİ; TASK/044: "skin" = koleksiyon parçası / Squishy, değerler aynı):**

| adım | değer |
|---|---|
| garanti | **+15 Hamur** (`GUARANTEED_DOUGH`, bu milestone için kilitli başlangıç) |
| bağımsız skin kurası | **%30** |
| kura tuttuysa rarity | Common %60 / Rare %25 / Epic %12 / Legendary %3 (§5.2 ile aynı eşikler) |
| skin | o rarity'de **sahip olunmayan** koleksiyon skinlerinden biri; "Varsayılan" asla |
| rarity tükenmişse | skin yerine **+15 bonus Hamur** |

Sonuç: skin yok **+15** · yeni skin **+15 + skin** · kura tuttu/tükendi **+30**.
Ödül claim anında belirlenir ve kayda işlenir (tek transaction); reveal animasyonu
yeniden kura çekmez. Değerler `DailyChestLoot` / `DailyRewards` sabitlerinde,
veri odaklı tek yer.

**Dönüş hediyesi (vc12, owner kararı 2026-12-24):** tutorial gününden SONRAKİ bir günde açılan İLK ücretsiz sandıkta
yeni bir koleksiyon parçası **kesin** çıkar (kura atlanır, rarity oranları aynı; o rarity tükenmişse sahip olunmayan en
yaygın rarity). **Bir kez**; Hamur ve kotalar aynen. Koleksiyonu dolu olana ve tutorial günü bilinmeyen eski kayda söz
verilmez. Oyuncu bunu üç yerde görür: ilk gün Level 3'ten sonraki kazanma sonuçlarında ve pencerenin ücretsiz sandık
kartında "Yarın gel: kesin yeni bir Squishy!", hediye günü kartta "Bugünün hediyesi…". Günlük bildirim de o gün
hediyeyi söyler (§5.4.2). Gerekçe: her gün aynı +15 geliyordu, 2. gün için özel bir neden yoktu. Durum
`user://welcome_gift.cfg`; kod `DailyRewards.gift_*`.

**Pencere ve giriş:** "GÜNLÜK ÖDÜLLER" TEK penceredir: üstte günlük giriş
ödülü (§5.4: "N. GÜN · +15 HAMUR · ALINDI" + seri şeridi; ödül pencereden
önce yazılmış gelir), altında üç kart. Günde bir kez otomatik açılır
(onboarding tamamsa, kabuk ekranında; kapatmak hiçbir ödülü tüketmez, yalnız
"bugün görüldü") ve Ana Sayfa'nın GÜNLÜK karosu (TASK/058 Ana Sayfa V3 — K10 kompakt karo; önce
Günlük madalyonu) ile Mağaza'nın en üstündeki GÜNLÜK ÖDÜLLER kartından gün boyu yeniden
açılır (ikisi AYNI pencere/durum).
Durumlar: HAZIR / ALINDI / REKLAM HAZIRLANIYOR / 2 / 2 · 1 / 2 / BUGÜNLÜK
BİTTİ. (2026-10-28: +150 Hamur kartı da kalan hakkı "3 / 3 · 2 / 3 · 1 / 3" gösterir — aynı kart, aynı pencere.)
Ayrıntı: docs/monetization/DAILY_REWARDS.md.

### 5.4.2 Günlük ödül hatırlatıcısı — yerel bildirim (owner kararı 2026-10-28)

Tek yerel bildirim: **"Günlük ödülün hazır!"** (başlık "Squishy Merge"; metin oyuncunun o anki
oyun dilinde, tek kanal "Günlük ödüller"). Sunucu / push yok — cihazda zamanlanır
(`DailyReminder`, eklenti godot-notification-scheduler v5.2, MIT).

- **En fazla BİR** bekleyen hatırlatıcı: uygulama arka plana giderken kurulur, öne dönüşte
  iptal edilip yeniden kurulur (ücretsiz sandık alınınca da).
- **Saat:** bir sonraki yerel **19:00**. Bugünün ücretsiz sandığı alındıysa (ya da günlük sistem
  bugün kilitliyse — tutorial günü) **yarın 19:00**; değilse bugün 19:00 en az **2 saat** uzaktaysa
  bugün, yoksa yarın 19:00. Onboarding bitmeden hiçbir şey kurulmaz.
- **İzin (Android 13+):** bir kez; ilk açılışta DEĞİL — **ilk 3 level bittikten sonra** (vc12, §12.3; önce ilk
  kazanılan level), sonuç kapanıp kabuğa dönülünce ya da kazanılan sonuçta **SONRAKİ BÖLÜM**'e basılınca (oyun / reklam /
  pencere açıkken sorulmaz; o an uygun değilse bir sonraki fırsatta). "Soruldu" kayıtta; reddedilirse yeniden sorulmaz.
- **Ayarlar → Bildirimler** anahtarı (varsayılan açık): kapalı → bekleyen iptal, yenisi kurulmaz.
- **vc10 — ikinci bildirim (owner kararı 2026-12-13): "Bugünün meydan okuması hazır: herkes aynı parçalarla!"**
  Ayrı kimlik (1908) ve ayrı kanal ("Günlük meydan okuma"); saat yerel **13:00**. Bugünün meydan okuması bittiyse
  yarın 13:00; değilse bugün 13:00 en az 2 saat uzaktaysa bugün, yoksa yarın. Aynı desen: tür başına en fazla BİR
  bekleyen, arka plana geçişte kurulur, öne dönüşte iptal + yeniden kurulur; tekrarlayan bildirim yok (oyuncu hiç
  dönmezse en çok 1 ödül + 1 meydan okuma bildirimi). Aynı Ayarlar anahtarı ve aynı izin akışı. `DailyReminder.challenge_plan()`.
- **vc11 — geri getirme (2026-12-20):** son oturumdan **3 gün** sonra "Dumpling'lerin seni özledi! Ücretsiz sandığın
  bekliyor." (1909) ve **7 gün** sonra "Yeni haftalık etkinlik başladı. Gel bir rozet kazan!" (1910), yerel 19:00, birer kez,
  "Günlük ödüller" kanalında. Her oturumda ileri kayar; hiç dönmeyen oyuncu toplam en çok **4** bildirim alır, sonra sessizlik.
  Gerekçe: 22 Kas – 19 Ara 33 oyuncudan 20'si oyunu kaldırdı, 1. hafta geri dönüş ~%16. `DailyReminder.comeback_plan()`.
- **vc12 — hediye metni (2026-12-24):** günlük bildirimin (1907) düşeceği günde dönüş hediyesi (§5.4.1) varsa metin
  "Hediyen hazır: ücretsiz sandıkta yeni bir Squishy seni bekliyor!" olur; bildirim sayısı ve saati değişmez.
  `DailyReminder.daily_text()`.
- **Play izinleri:** eklenti AAR'ının bildirdiği kısıtlı iki izin **SCHEDULE_EXACT_ALARM** ve
  **REQUEST_IGNORE_BATTERY_OPTIMIZATIONS** birleşik manifest'ten silinir (`addons/squishy_release`,
  `tools:node="remove"`); hatırlatıcı kesin olmayan alarmla gelir (birkaç dakika kayabilir).
  Kalan: POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED (yeniden başlatmada yeniden kurma), WAKE_LOCK.

### 5.4.3 Uygulama içi değerlendirme istemi (owner kararı 2026-11-01 — rakip analizi)

Google Play'in kendi değerlendirme penceresi (In-App Review API; `addons/InappReviewPlugin`, godot-inapp-review v5.2,
MIT; `ReviewPrompt`, Main sahibi). Oyun kendi "bizi puanla" penceresini GÖSTERMEZ, ödül vermez, puana göre yönlendirme
yapmaz. İstem yalnız: **normal bir level KAZANILDIKTAN sonra** sonuç kapanıp kabuğa dönülünce (vc12: sırası geldiyse SONRAKİ BÖLÜM de o seferlik kabuğa döner; bildirim izniyle aynı
güvenli an; oyun / tutorial / sonuç / reklam / pencere yokken), **ilk kez en az 3 level bitince** (`highest_level_unlocked`
≥ 4; owner kararı 2026-12-01 — önce 5 level / ≥ 6), sonra **en erken 60 gün** arayla. Bildirim izni aynı anda sorulduysa beklenir. Durum `user://review_prompt.cfg`
(oyun kaydı değil). Pencerenin gerçekten gösterilmesine Google kendi kotasıyla karar verir.

### 5.5 Level haritası
- Level'lar bir yol üzerinde sıralı düğümler; kilitli level bulanık/gri,
  açılınca kısa bir "unlock" animasyonu
- **Görsel yol haritası M8.5-12'de GELDİ:** düğümler owner'ın harita
  art'ındaki patikayı takip ediyor, programatik candy patika, kısa açılış
  animasyonu, Sonsuz Mod patikanın sonundaki kalede ayrı kapı. Kurallar
  (unlock/yıldız) değişmedi — bkz. PROJECT_STATUS §4.15.
- **Harita sayfaları (owner kararı 2026-10-28):** sayfa başına 10 level, aynı zemin / on düğüm yeri / patika:
  sayfa 1 = 1–10 + Sonsuz kalesi (görünüm aynen), sayfa 2 = 11–20 (zemin ve düğüm yerleri yatay aynalı),
  sayfa 3 = 21–30 (zemin alacakaranlık tonunda). Ekranın iki kenarında ◀ ▶ ok düğmeleri (metin yok; ok yalnız
  gidilebilecek yöne). Harita her girişte sıradaki level'ın sayfasında açılır; her şey bitmişse sayfa 1 (Sonsuz odakta).

### 5.6 Mağaza (M8'de eklendi)

Sahip olunmayan koleksiyon parçaları (Squishy; iç ad "skin") Hamur ile satın
alınır. Tek para birimi oyun içi Hamur. **TASK/044:** satın alınan parça
koleksiyona girer (vitrine otomatik eklenmez; gameplay'i değiştirmez).

> **OWNER KARARI (2026-10-20):** ilk sürüm 8 gerçek para ürünü sunar — Başlangıç Paketi (her güçten ×3 + 500 Hamur,
> bir kez, 72 saat teklif), Mini / Süper / Mega Güç Paketi (her güçten ×3 / ×6 / ×12, tekrar alınabilir), Küçük / Büyük /
> Dev Hamur Paketi (400 / 1.200 / 3.000 Hamur, tekrar alınabilir), Reklamları Kaldır (kalıcı: banner + otomatik geçiş
> reklamı yok, oyuncunun başlattığı ödüllü reklam kalır). Tek kaynak `IapCatalog`; fiyat kodda YOK (Google Play fiyatı).
> Koleksiyon parçaları hâlâ doğrudan gerçek parayla SATILMAZ (satın alınan Hamur ile alınabilir). Mevcut Hamur fiyatları,
> parça fiyatları, günlük / sandık ödülleri ve reklam kotaları DEĞİŞMEDİ (ALT-A / ALT-D owner onayı bekliyor). Aşağıdaki
> §5.7.4 taslağı tarihsel. Dil: İngilizce varsayılan, Türkçe ikinci dil (terim tablosu `docs/monetization/IAP_CONTRACT.md`
> ve yerelleştirme kaynakları).

> **OWNER KARARI (2026-10-28) — Reklamsız paket + Başlangıç zamanlaması + dürüst etiketler:**
> - **Reklamsız + Hamur** (`no_ads_bundle_v1`, tek seferlik, taban fiyat USD 4.99): `no_ads` hakkı + **1.000 Hamur**.
>   Reklamları Kaldır sahibine gösterilmez; paket sahibine düz Reklamları Kaldır kartı gizlenir (hak bir kez satılır).
> - **Başlangıç Paketi penceresi** artık ilk açılışta / onboarding'de DEĞİL, oyuncunun **İLK KAYBEDİLEN sabit level
>   round'unda** başlar (`StarterPack.FIRST_LOSS`; önce: onboarding tamamlanınca). Süre **72 saat** (değişmedi); geri
>   sayım METNİ yalnız ADULT bandında, **TEEN'de (13–17) sayaç yok** (pencere sessizce geçerli).
> - **Avantaj Paketi** (`value_pack_v1`, tek seferlik, USD 2.99): Başlangıç Paketi alınmadan pencere bitince, aynı
>   kuralla **72 saat daha** bir kez: **her güçten ×6 + 1.200 Hamur**.
> - **Dürüst etiketler (Mağaza):** "EN AVANTAJLI" ve "+N%" yalnız Play'in GERÇEK fiyatından hesaplanır
>   (`IapCatalog.value_labels`, aynı para birimi; bilinmiyorsa etiket yok). USD tabanında: Küçük 400/$0.99 = 404,0 Hamur/$
>   taban → **Büyük 1.200/$1.99 = 603,0/$ → +49 %** (istenen "+50 %" matematikte TUTMUYOR: 1,4925; bu yüzden +49 %),
>   **Dev 3.000/$3.99 = 751,9/$ → +86 % + EN AVANTAJLI**; güç: Mini 12/$0.99 taban → Süper 24/**$1.79** (owner 2026-11-01; önce $1.99 = −0,5 %, almak için neden yoktu) → **+10 %** (taban aşağı yuvarlanır),
>   **Mega 48/$2.99 → +32 % + EN AVANTAJLI**. Etiketler %5 altında gösterilmez.
> - Nazik Reklamları Kaldır önerisi §12.4.

> **GÜNCELLEME (owner, M8.5-05):** "Gerçek para / IAP YOK" ifadesi artık
> yalnızca SKİNLER için geçerli — skinler hiçbir zaman gerçek parayla
> satılmayacak. Güçler için gerçek para **Power Pack**'ler PLANLANDI ama
> **HENÜZ KURULMADI** (Google Play Billing yok, product ID yok, fiyat yok).
> Bkz. §5.7.4.

Fiyatlar (`scripts/game/shop.gd` → `PRICES`, tune edilebilir tek yer):

| rarity | fiyat | adet | toplam |
|---|---|---|---|
| Common | 50 | 8 | 400 |
| Rare | 150 | 6 | 900 |
| Epic | 400 | 4 | 1600 |
| Legendary | 900 | 2 | 1800 |
| | | **20** | **4700 Hamur** |

Ekran (**TASK/062 Phase 1A + 1A.1 Mağaza V3 — owner ONAYLADI (görsel + Samsung A36 elle 7/7, 2026-10-18); yerel dalda commit, main entegrasyonu BEKLİYOR**):
KOLEKSİYON bölümü başlıkta gerçek sahiplik "N/20", rarity alt başlıkları (YAYGIN n/8 · NADİR n/6 · EPİK n/4 ·
EFSANEVİ n/2) altında 3 sütun parça kartı. Satılık kart: gerçek sanat TAM renk, kilit rozeti YOK (Phase 1A.1 — Mağaza
ürünü gösterir; Koleksiyon ekranının kilit dili aynen) + fiyat CTA'sı (Hamur yetiyorken küçük "AL" + Hamur ikonu +
rakam; yetmiyorsa yalnız ikon + rakam); sahip olunan kart tek "✓ SAHİPSİN" cipi, CTA yok (listeden çıkarılmıyor — koleksiyonun ne kadarının tamamlandığı görünsün).
Hamur yetmiyorsa fiyat CTA'sı **soluk ama dokunulabilir** (INSUFFICIENT): dokunuş onay açmaz, kısa "HAMUR YETMİYOR ·
N EKSİK" geri bildirimi verir, hiçbir şey satın alınmaz — gerçek pasif (disabled) DEĞİL (M8.6-05'ten beri uygulanan
davranış; refill penceresi §5.7.3.1 ile aynı). Satın alma onay penceresinden geçiyor.
*(Önceki durum — M8.6-05 öncesi metin: "rarity'e göre gruplanmış liste; sahip olunanlar ✓ Sahipsin ile işaretli ve
soluk. Hamur yetmiyorsa Satın Al pasif.")*

> **DENGE ÖLÇÜMÜ (M8.5, `tools/shop_economy.py`, 5000 deneme/senaryo).**
> Simülatör artık production davranışını birebir modelliyor (%30 skin /
> %70 Hamur). Monte Carlo — sonuçlar yaklaşıktır.
>
> **Mağaza artık çalışıyor.** Medyan oyuncu koleksiyonun yaklaşık yarısını
> mağazadan satın alıyor (M8'deki eski kuralla bu sayı **0**'dı):
>
> | oyuncu | 20/20 tamamlanma (p25 / medyan / p75) | 30. günde mağazadan alınan | 30. günde artan Hamur |
> |---|---|---|---|
> | kasual (3 round/gün) | 14 / **17** / 20. gün | 11 / 20 | 2.610 |
> | orta (5 round/gün) | 9 / **11** / 12. gün | 10 / 20 | 6.115 |
> | yoğun (10 round/gün) | 5 / **6** / 6. gün | 9 / 20 | 14.815 |
>
> **Kalan iki sorun (fiyatlar bu turda DEĞİŞTİRİLMEDİ):**
>
> 1. **Koleksiyon hâlâ hızlı doluyor.** Üç senaryoda da 30 gün içinde
>    tamamlanma oranı %100. Yoğun oyuncu 6 günde bitiriyor.
> 2. **Tamamlandıktan sonra Hamur'un hiçbir alıcısı yok.** Tek sink mağaza,
>    mağaza da yalnızca 20 skin satıyor. Koleksiyonun tamamı 4.700 Hamur;
>    yoğun oyuncu 30. günde bunun **üç katından fazlasını** biriktirmiş
>    oluyor (14.815) ve harcayacak yer bulamıyor.
>
> Yani M8'deki "mağaza ölü" sorunu çözüldü, yerine "geç oyun Hamur enflasyonu"
> sorunu geçti. Çözüm alternatifleri (skin sayısını artırmak, fiyatları
> yükseltmek, Hamur gelirini düşürmek, ikinci bir sink eklemek) **owner
> kararı** — bu turda hiçbir fiyat veya gelir kaynağı değiştirilmedi.

> **ÇÖZÜLDÜ (M8.5-05): ikinci sink eklendi.** Güçler Hamur ile satılabilir
> hale geldi (§5.7). Skin fiyatlarına, sandık oranlarına ve Hamur gelir
> kaynaklarına DOKUNULMADI. Enflasyonun ne kadar emildiği §5.7.2'de.

### 5.6.1 Hamur Kavanozu (owner kararı 2026-10-28)

Oyuncu oynadıkça dolan bir kavanoz; gerçek parayla **kırılır** (`dough_jar_v1`, tüketilebilir, taban fiyat USD 1.99).
Kurallar `DoughJar` (tek yer, GEÇİCİ başlangıç değerleri — owner onayı bekliyor):

| kural | değer |
|---|---|
| dolum | her merge **+1**, kazanılan her SABİT level **+20** (kesinleşen normal round, round kaydıyla aynı yazma) |
| tavan | **1.500** (fazlası boşa gider) |
| kırma | yalnız **≥ 500** iken satın alınabilir; altında kart "DOLUYOR" (fiyat görünür, buton pasif) |
| içerik | kavanozdaki Hamur (en az 500), kavanoz AYNI işlemde 0; aynı jeton iki kez vermez; SAVE_FAILED geri alır |

Yalnız ücretli mağaza açıkken dolar ve görünür (bayrak kapalıyken kayıt değişmez). Mağaza: HAMUR bölümünün en üstünde
geniş kart (çizilmiş kavanoz + dolum çubuğu + "320 / 1 500"). **Geri sayım / "taşmak üzere" baskı metni YOK.** Ana Sayfa
rozeti yok (opsiyoneldi). Kayıt: `dough_jar` {version, amount}.

### 5.7 Güç mağazası (M8.5-05)

Dört güç (§10) artık **Hamur ile satın alınabilir**. Bu, oyunun ikinci ve
ilk defa TEKRARLANABİLİR Hamur sink'i: skinler bir kez alınır ve biter,
güçler tükenir.

Güç edinmenin dört yolu:

| yol | durum |
|---|---|
| Başlangıç hediyesi — kayıt başına BİR KEZ her güçten ×1 | ✅ var (§10.1) |
| **Hamur ile satın alma** | ✅ **bu turda eklendi** |
| Ödüllü reklam ile sınırlı refill | ✅ test reklamıyla bağlı (M8.9-01); **TASK/060: güç başına günde 2** (§5.7.3) |
| Gerçek para Power Pack | ⏳ PENDING — billing yok (§5.7.4) |

> **Revive AYRI bir sistemdir (§11).** Revive Hamurla satın alınmaz, güç
> envanteri VERMEZ ve buradaki hiçbir sayıya dahil değildir.

#### 5.7.1 Fiyatlar (KİLİTLİ)

`scripts/game/power_up_economy.gd` → `DOUGH_PRICES`. Tek tanım noktası; UI
hiçbir yerde sayı hardcode etmiyor.

| güç | fiyat | gerekçe |
|---|---|---|
| **Sarsıntı** | **100** | En ucuz: tek başına round kurtarmıyor, faydası kaotik |
| **Bomba** | **120** | Taban: tek parça siler, öngörülebilir |
| **Temizleyici** | **160** | Tüm tier 1-2'yi siler — en güçlü kurtarma aracı |
| **Büyütücü** | **180** | En pahalı: level'ın tier HEDEFİNİ doğrudan karşılayabilen tek güç (§10.3'teki istisna) |

Fiyatın **şekli** gameplay değerinden türetildi, kullanım sıklığından değil.
Fiyatın **seviyesi** simülasyonla tarandı (taban 80→200, `python
tools/shop_economy.py sweep`). Yoğun oyuncu (10 round/gün), 30. gün Hamur
medyanı ve karşılanmayan istek sayısı:

| taban | fiyat seti | gün30 | gün90 | karşılanmayan/30g |
|---|---|---|---|---|
| — | (güç sink'i yok) | 14.745 | 49.975 | — |
| 80 | [80,120,70,110] | 2.895 | 10.045 | 4 |
| 100 | [100,150,80,140] | 950 | 1.925 | 11 |
| **120** | **[120,180,100,160]** | **315** | **330** | **27** |
| 140 | [140,210,120,190] | 235 | 235 | 42 |
| 200 | [200,300,170,270] | 235 | 230 | 71 |

**120 seçildi.** 140 ve üstü DAHA FAZLA Hamur emmiyor — güce giden Hamur
16.200'de doyuyor, artan tek şey oyuncunun karşılanmayan isteği. Yani
pahalıya kaçmanın ekonomik getirisi yok, sadece mahrumiyet üretiyor.

Skin fiyatlarıyla tutarlılık: Sarsıntı 100 = iki Common skin (50), Büyütücü
180 > bir Rare skin (150), hepsi Legendary'nin (900) çok altında.
Tüketilebilir bir güç, kalıcı bir Common ile Rare skin arasında duruyor.

#### 5.7.2 Denge ölçümü

> `tools/shop_economy.py`, 4000 deneme/senaryo, 90 gün. Monte Carlo —
> sonuçlar yaklaşıktır.
>
> ⚠️ **Güç kullanım sıklıkları ÖLÇÜLMÜŞ DEĞİL, VARSAYIM** — gerçek
> telemetry yok. Üç profil modellendi: düşük (~her 5-6 roundda 1), orta
> (~her 3-4 roundda 1), yüksek (~her 2 roundda 1). Gerçek veri gelince
> yeniden kalibre edilmeli.

**Hamur enflasyonu — kalan Hamur medyanı:**

| oyuncu | | gün 30 | gün 60 | gün 90 |
|---|---|---|---|---|
| kasual (3/gün) | sink yok | 2.615 | 8.210 | 13.805 |
| | **sink açık** | **1.515** | **4.865** | **8.200** |
| orta (5/gün) | sink yok | 6.095 | 15.140 | 24.185 |
| | **sink açık** | **1.995** | **5.170** | **8.245** |
| yoğun (10/gün) | sink yok | 14.835 | 32.415 | 50.025 |
| | **sink açık** | **325** | **335** | **335** |

Yoğun oyuncunun 90 günlük fazlası **50.025 → 335 (%99,3 azalma)**; 51.220
Hamur güce gitti. Orta oyuncuda %66, kasualde %41 azalma.

**Koleksiyon tamamlanması (medyan gün):**

| oyuncu | sink yok | sink açık | + önerilen rewarded |
|---|---|---|---|
| kasual | 17 | 21 | 18 |
| orta | 11 | 15 | 12 |
| yoğun | 6 | 9 | 9 |

Koleksiyon hâlâ tamamlanıyor (30 gün içinde %92-99), sadece 1-4 gün
gecikiyor. Mağazadan alınan skin sayısı düşüyor (orta oyuncuda 10 → 4):
oyuncu artık gerçekten **skin mi güç mü** seçiyor.

**Kasual oyuncu fakirleşmiyor:** karşılanmayan istek 0, 7. günde ~335 Hamur
ile geziyor, ilk hafta bütün güç isteklerini karşılıyor.

#### 5.7.3 Ödüllü reklam refill — GÜÇ BAŞINA günde 2 (TASK/060, owner kararı — Product Vision V3 Issue #1 §3)

> **KİLİTLİ (TASK/060, 2026-10-08): her gücün KENDİ günlük ödüllü kotası — günde en çok 2 BAŞARILI ödül; dört
> güç dört BAĞIMSIZ sayaç.** `scripts/game/rewarded_policy.gd` → `DAILY_GRANTS_PER_POWER`. Teorik tavan 4 × 2 = 8
> ödüllü güç reklamı / gün — yalnız hak VE stok-0 refill koşulu her güç için gerçekleşirse (her oyuncunun izleyeceği
> bir sayı DEĞİL; ölçüm aşağıda).

**Kurallar:**

- Kota **güç başınadır**: bir güçte 2/2 olması diğer üç gücü kapatmaz.
- Her doğrulanmış SDK "ödül kazanıldı" geri çağrısı → **yalnız ilgili güçten +1** ve **yalnız o gücün sayacı +1**,
  TEK kayıt yazması (stok + kota aynı transaction).
- Kotayı yalnızca **başarılı reward grant** tüketir. Reklamın istenmesi, yüklenmesi, gösterimi, tıklanması,
  yüklenememesi / gösterilememesi ve **ödülsüz kapanması TÜKETMEZ** (§11.2: `ad closed != reward earned`).
- Gün = kabul edilen yerel gün (Günlük ödüller / Görevler / Meydan Okuma ile aynı gün anahtarı; cihaz saati geri
  alınırsa görülen en yeni gün geçerli kalır — yeni hak üretmez). Yeni gün dört sayacı sıfırlar (okumada; kalıcı
  sıfırlama bir sonraki başarılı grant'te). **Round değişimi ve uygulama yeniden başlatması sıfırlamaz.**
- **Revive hakları (§11) ve günlük reklamlı sandık / +150 Hamur (§5.4.1) bu kotadan TAMAMEN BAĞIMSIZDIR.**
- Yalnızca **gameplay'de ve stok 0 iken** sunulur (DEĞİŞMEDİ). Mağazada / dolu stokta "bedava stok biriktir" yolu
  YOKTUR. Günlük meydan okumada (§5.11) güç / refill / ödüllü güç isteği yoktur.
- Sağlayıcı yok, SDK hazır değil, yaş UNKNOWN / 13 altı, rıza yok, reklam yüklenemedi → **kapalı** (İZLE pasif +
  kısa, anlaşılır sebep); TEEN / ADULT mevcut SDK yaş yönlendirmesinden geçer (bypass yok).
- **Kayıt:** sürümlü blok `rewarded_power_quota` = {`version`, `day_key`, `grants` {`bomb`, `upgrade`, `shake`,
  `clear_small`}}. Bozuk / eksik / negatif / çok büyük sayaç ya da geçersiz gün / sürüm → **o gün için kapalı**
  (fail-closed; ertesi gün kendiliğinden 0/2), diğer kayıt alanlarına dokunulmaz.
- **Eski kayıt göçü** (yüklemede, YALNIZ bellekte — açılışta disk yazması yok): eski `rewarded_power_date` bugünse
  eski TOPLAM kullanım (`rewarded_power_grants`) 0..1'e normalleşir ve DÖRT sayaca da aynı başlangıç verilir (geçiş
  gününde fazladan hak üretmemek için kota hesabı — "dört reklam izlendi" anlamına gelmez); değilse dördü 0/2. Eski
  iki anahtar düşer; stok / Hamur / level / yıldız aynen. V3 bloğu varsa o önceliklidir.

**Ekonomi etkisi (ölçüldü — kuralı SEÇMEZ, owner kararını ölçer; `python tools/shop_economy.py quota`,
deterministik tohum 60060, 1000 deneme, 90 gün; ödül YALNIZ stok 0 iken istenen güç için; güç kullanım sıklıkları
ve reklam kabul oranları VARSAYIM — telemetry yok):**

| oyuncu | kural | reklam/gün | bedava güç % | gün 90 Hamur (medyan) | koleksiyon (medyan) |
|---|---|---|---|---|---|
| kasual (3 round) | eski 1/gün toplam | 0,41 | %84 | 13.040 | 18. gün |
| | **yeni 2/güç, hep izler** | **0,50** | **%100** | **14.015** | 18. gün |
| | yeni 2/güç, %50 izler | 0,24 | %50 | 11.055 | 19. gün |
| orta (5 round) | eski 1/gün toplam | 0,80 | %58 | 17.275 | 12. gün |
| | **yeni 2/güç, hep izler** | **1,37** | **%99** | **24.145** | 11. gün |
| | yeni 2/güç, %50 izler | 0,69 | %50 | 16.120 | 12. gün |
| yoğun (10 round) | eski 1/gün toplam | 1,00 | %21 | 3.730 | 9. gün |
| | **yeni 2/güç, hep izler** | **4,34** | **%88** | **43.070** | 6. gün |
| | yeni 2/güç, %50 izler | 2,38 | %48 | 19.445 | 8. gün |

Okuma: yeni kural güç mağazasının Hamur sink'ini yoğun oyuncuda büyük ölçüde kaldırır (her fırsatta izleyen
oyuncuda gün-90 Hamur 3.730 → 43.070; sink'siz referans ~50.000) ve günlük güç reklamını ~1 → ~4,3'e çıkarır.
Fiyatlar, sandık oranları, revive, level zorluğu ve diğer sayılar BU TURDA DEĞİŞTİRİLMEDİ — dengeleme ihtiyacı
owner kararıdır (TASK/060 owner kararları).

**Callback güvenliği (token, DEĞİŞMEDİ):** her talep artan bir token üretir; grant yalnızca açık talebin token'ı VE
tipi eşleşirse kabul edilir ve kabul edilir edilmez token sıfırlanır (grant'ten ÖNCE). Böylece duplicate callback
ikinci kez grant etmez, stale / iptal edilmiş talebin (pencere kapandı, round değişti) callback'i grant etmez, yanlış
güç için gelen callback başka bir güce stok vermez. Başarısız reklam da token'ı geçersiz kılar. Yönetici tarafında
ödül YALNIZ açık talebin aynı reklam kimliğinden ve ilk "kazanıldı" olayından geçer. Akış: `rewarded_refill_requested(type)`
→ `MonetizationManager` (M8.9-01; QA'da yalnız Google TEST reklamları) → **reward earned** →
`Main.grant_rewarded_power(type, token)`; ödül gelmezse `Main.notify_power_rewarded_unavailable(mesaj)`.

> **TARİHSEL — M8.5-06: "günde 1, dört gücün TOPLAMI" (TASK/060 ile owner kararıyla DEĞİŞTİ).** Aşağıdaki kural ve
> gerekçesi o turun kaydıdır, güncel kural DEĞİLDİR; ölçüm yeni kuralın etkisini okumak için korunuyor.
>
> **Eski kilit:** günde 1 ödüllü güç refill'i, dört gücün TOPLAMI için (`DAILY_POWER_REFILLS`; kayıtta
> `rewarded_power_date` / `rewarded_power_grants`). Kota yalnız başarılı grant ile tüketilir, yeni gün sıfırlar,
> round / yeniden açılış sıfırlamaz, revive bağımsız, yalnız gameplay + stok 0.
>
> **Neden 1 (ölçüldü, `python tools/shop_economy.py caps`, 3000 deneme/senaryo, 90 gün).** Yoğun oyuncu
> (10 round/gün, yüksek kullanım) — kararın verildiği senaryo:
>
> | cap | reklam/gün | bedava | Hamurla | bedava% | karşılanmayan | gün90 Hamur |
> |---|---|---|---|---|---|---|
> | yok | 0,00 | 0 | 379 | %0 | 67 | 330 |
> | **1** | **1,00** | **90** | **348** | **%20,5** | **8** | **3.735** |
> | 2 | 1,99 | 179 | 265 | %40,3 | 1 | 14.685 |
> | 3 | 2,92 | 263 | 182 | %59,1 | 0 | 25.610 |
> | cap yok (1/round) | 4,96 | 446 | 0 | %100 | 0 | 50.220 |
>
> 1, "mağazayı en çok koruyan" olduğu için değil, marjinal fayda / maliyet için seçilmişti: 1/gün karşılanmayan
> isteği 67 → 8 (%88) düşürüyordu; 2/gün (toplam) 90 günde yalnızca 7 istek daha karşılayıp 90. gün Hamur
> fazlasını 3.735 → 14.685'e (4 kat) çıkarıyordu; 3/gün gün-90 Hamur'u 25.610 ile güç sink'siz referansın (50.025)
> yarısına geri dönüyordu ve güçlerin %59'u bedava geliyordu. Kasual oyuncuda 1/gün isteklerin %84'ünü zaten
> bedava karşılıyordu. Reklam yükü: yoğun oyuncuda revive'ın teorik tavanı 20 reklam/gün (10 round × 2).
>
> *Eski durum notu (tarihsel):* "cap KİLİTLİ, gerçek reklam PENDING — AdMob SDK kurulmadı" — M8.9-01'den beri
> ödüllü refill Google TEST reklamıyla bağlı (ADS_SYSTEM); gerçek üretim reklam kimlikleri ayrı release işi.

#### 5.7.3.1 Refill penceresi (stok 0 UX)

Stok 0 bir güce basınca **oyun DURUR** ve pencere açılır. Durdurma kozmetik
değil: ödüllü reklam 20–40 sn açık kalabiliyor ve board arka planda oynasaydı
oyuncu reklam izlerken taşıp round'u kaybederdi. Revive'ın (§11.3) dondurma
makinesinin aynısı kullanılıyor ama **round BİTMİYOR** — pencere kapanınca
oyun tam kaldığı yerden devam ediyor.

Pencerede hangi gücün istendiği açıkça görünür (TASK/060 V3: kurdele = gücün adı, büyük güç ikonu, stok YALNIZ
rakam — "STOK ×0" yok) ve iki çalışan yol var:

| CTA | durum |
|---|---|
| **İZLE → +1** (güç başına bugünkü BAŞARILI kullanım `0/2 → 1/2 → 2/2`) | bu gücün kotası 2/2 ise ya da sağlayıcı / SDK / yaş / rıza izin vermiyorsa **pasif**, kısa sebep yazıyla |
| **Hamur → +1 · §5.7.1 fiyatı** | Hamur yetmiyorsa soluk (yetersiz) + "Hamur yetersiz"; basış hiçbir şey almaz (uyarı sesi); ödüllü talep açıkken kilitli |
| KAPAT / X / karartma / Android geri | hiçbir şey alınmaz, oyun devam eder |

Açılış, satın alma ve kapanış mevcut 300 ms parmak yatışmasını kurar (Ayarlar / Günlük / GÖREVLER ile aynı): hızlı
çift dokunuşun ikincisi yeni pencereyi kapatmaz, kapanan pencerenin altındaki board'a bırakış ya da yeniden açılan
hedeflemeyle (Bomba / Büyütücü) gücün istemeden kullanımı olarak düşmez.

Fiyat UI'da hardcode DEĞİL — mağazayla aynı `PowerUpEconomy` kaynağı.
Hamur satın alması M8.5-05'teki tek mutasyon + tek save yolundan geçiyor.

**Niyet geri dönüşü:** refill başarılı olduğunda oyuncunun ilk niyetine
dönülür. **Hedefli** güçlerde (Bomba / Büyütücü) hedefleme yeniden açılır —
bu tamamen geri alınabilir, stok tüketmez. **Anında çalışan** güçlerde
(Sarsıntı / Temizleyici) bilerek **OTOMATİK ÇALIŞTIRILMIYOR**: pencereden
çıkar çıkmaz gücün kendiliğinden harcanması "yanlışlıkla harcama" olurdu.
Stok gelir, çubuk güncellenir, oyuncu bir kez daha basar.

> ⚠️ **Saat manipülasyonu:** günlük kota cihazın yerel tarihine bakıyor.
> Backend yok, doğrulanabilir sunucu saati yok; saatini ileri alan bir oyuncu
> kotayı tazeleyebilir. Bu, günlük giriş ödülünün (§5.4) zaten taşıdığı aynı
> açık ve **bilinçli kabul ediliyor**: v1'de backend bir non-goal ve
> kazanılabilecek şey tüketilebilir bir güç. Sunucu doğrulaması olmadan
> yapılacak her "önlem" güvenlik tiyatrosu olurdu.

> *(Tarihsel: "pencerenin final art'ı YOK". Sonra — M8.6-10 production penceresi, TASK/060 V3 kompozisyonu:
> UI_VISUAL_SYSTEM §31.)*

> **Gerçek para Güç Paketi** üçüncü bir CTA olarak buraya eklenecek. Seam
> `power_pack_requested` sinyali olarak duruyor ama **hiçbir yere bağlı
> değil ve buton gösterilmiyor** — çalışmayan sahte bir satın alma butonu
> göstermek yanlış olurdu (§5.7.4).

#### 5.7.4 Gerçek para Power Pack — PENDING, sadece taslak *(tarihsel — 2026-10-20 owner kararıyla 8 ürünlük katalog, §5.6 notu)*

**Google Play Billing KURULMADI. Product ID YOK. TL/USD fiyat YOK.**
Aşağıdaki yalnızca içerik taslağı ve Hamur cinsinden değer ölçümü.

| pack | içerik | toplam güç | Hamur değeri | yoğun oyuncunun kaç günlük geliri | kaç round'a yeter |
|---|---|---|---|---|---|
| Mini Pack | her güçten ×3 | 12 | 1.680 | 3,1 gün | ~24 round |
| Power Pack | her güçten ×6 | 24 | 3.360 | 6,2 gün | ~48 round |
| Mega Pack | her güçten ×12 | 48 | 6.720 | 12,3 gün | ~96 round |

İlk taslak ×2/×5/×12 idi; ölçüm sonrası ×3/×6/×12'ye çekildi: ×2 Mini yoğun
oyuncunun yalnızca **2,1 günlük** gelirine denk geliyordu, yani satın alma
işlemine değmeyecek kadar küçüktü. Yeni ladder temiz bir 1:2:4 (3 / 6 / 12
günlük gelir).

**Spam riski:** Mega ×12, yoğun oyuncuda ~10 gün boyunca stok bitmemesi
demek — günlük rewarded cap'i o süre boyunca fiilen atlıyor. Sınırlı ve
ücretli olduğu için kabul edilebilir, ama ×12'nin üstüne çıkmak gating'i
tamamen anlamsızlaştırır.

#### 5.7.5 Mağaza ekranı

**TASK/062 Phase 1A + 1A.1 — Mağaza V3 (owner ONAYLADI — görsel + Samsung A36 elle 7/7, 2026-10-18; yerel dalda commit, main entegrasyonu BEKLİYOR).** Yalnız
gerçek ürünler; Başlangıç Paketi / gerçek para ürünü / reklam ürünü YOK (Phase 1B ayrı). Üstte Hamur bakiyesi ve sabit
kategori çubuğu **ÜCRETSİZ · GÜÇLER · KOLEKSİYON** (dokununca bölüme kaydırır, seçili cip kaydırmayı izler). Bölümler:
**ÜCRETSİZ** (tek GÜNLÜK kartı → aynı GÜNLÜK ÖDÜLLER penceresi, §5.4.1; onboarding bitmeden gizli) · **GÜÇLER** (üstte,
tekrar alınabilir; 2×2) · **KOLEKSİYON** (kalıcı; TASK/044'e kadar adı "SKİNLER"; §5.6) — içerikte hafif bölüm işaretleriyle
ayrılır (Phase 1A.1: kategori adı büyük plaka olarak tekrarlanmaz). Güç kartı: büyük owner sanatı, ad, stok YALNIZ rakam
(§10.7 / TASK/060 dili; stok 0 da aynı lacivert kabarcık — stok 0 "satın alınamaz" demek DEĞİL), fiyat CTA'sı (Hamur
yetiyorken küçük "AL" + Hamur ikonu + §5.7.1 fiyatı); gücün ne yaptığı onay penceresinde tek satır. Hamur yetmiyorsa CTA soluk ama dokunulabilir (kısa "HAMUR YETMİYOR · N EKSİK", satın alma yok —
§5.6). Satın alma onay penceresinden geçiyor (ad · mekanik · STOK n → n+1 · fiyat · BAKİYE önce → sonra · SATIN AL /
VAZGEÇ); sonrasında bakiye, stok ve geri bildirim kalıcılık sonucuna göre (§5.7.6). Ödüllü güç refill'i Mağaza'da YOK
(yalnız oyunda, stok 0 — §5.7.3). Fiyat, ödül, kota DEĞİŞMEDİ. Ayrıntı: docs/UI_VISUAL_SYSTEM.md §33.

*(Önceki durum — M8.6-05 / M8.5-05 metni: "İki bölüm GÜÇLER / KOLEKSİYON. Güç kartı: isim, `Stok: ×N`, fiyat, Satın
Al. Hamur yetmiyorsa buton pasif." ve "⚠️ Güç ikonları hâlâ geçici metin işaretleri — final power-up art'ı YOK" —
M8.5-08'den beri owner güç sanatı bağlı, §10.7.)*

#### 5.7.6 Transaction kuralı

**INVARIANT: başarılı satın alma = para düşmesi + ödül verilmesi AYNI
logical transaction.**

Eski skin satın alma `spend_dough()` + `grant_skin()` şeklinde İKİ ayrı kayıt
yazması yapıyordu; aradaki bir çökme Hamur'u yakıp skin'i vermeyebilirdi.
Artık hem güç hem skin satın alma `SaveManager` içinde tek mutasyon + tek
kayıt yazması ile yapılıyor (`purchase_powerup_checked` / `purchase_skin_checked`; eski bool sarmalayıcılar
`purchase_powerup_with_dough` / `purchase_skin_with_dough` onları çağırır).

*(Önceki durum — tarihsel: "Bu tam bir atomic-file/journaling sistemi DEĞİL — dosyanın kendisi hâlâ tek
`store_string` ile yazılıyor." TASK/045.1'den beri kayıt `SaveFile` ile geçici dosya + doğrulama + yedekli taşıma
olarak yazılıyor; TASK/061 sonucu SAVED / PENDING / FAILED olarak sınıflandırıyor. "Tek mutasyon + tek kayıt"
kuralı aynen geçerli — yalnız o tek kayıt artık `save_game_checked()`, aşağıda.)*

Başarısız satın alma (yetersiz Hamur, geçersiz tip, adet ≤ 0) **hiçbir alanı
değiştirmez ve diske yazmaz.** Envanter ve Hamur asla negatife inmez.

**Kalıcılık sonucu (TASK/062 Phase 1A — onaylı, yerel dalda; main'de değil; TASK/061 kayıt güvenliği sözleşmesi):** tek
yazma kontrollüdür (`SaveFile.write_checked`) ve satın alma sonucu SINIFLANDIRILIR (`purchase_powerup_checked` /
`purchase_skin_checked` → `SaveManager.PurchaseResult`):
- **PURCHASED** — kanonik kayıt doğrulandı: başarı gösterilir.
- **PENDING** — doğrulanmış yeni kayıt kurtarma kopyasında (`.tmp`): bellek satın almayı TAŞIR (geri alınmaz — kurtarılacak
  satın almayı silerdi), açılış / sonraki kayıt onu kanonik ada taşır; kutlama YOK, "KAYIT BEKLİYOR".
- **SAVE_FAILED** — bir sonraki okuma işlemi getirmez: YALNIZ işlemin değiştirdiği alanlar (güç: stok + Hamur; parça:
  sahiplik + Hamur + aynı işlemde açılan başarımlar) işlem öncesine döner; ürün verilmez, sahte başarı yok,
  "KAYDEDİLEMEDİ"; yeniden deneme TEK ücret.
`save_game() == false` tek başına geri alma sebebi değildir. Eski bool API (`purchase_*_with_dough`,
`PowerUpEconomy.purchase`, `Shop.purchase`) korunur: true = işlem geçerli (PURCHASED / PENDING). Oyun içi refill
penceresi de SAVE_FAILED'i "Hamur yetersiz" değil "KAYDEDİLEMEDİ" olarak gösterir, pencere açık kalır; PENDING'de güç
verilir ve pencere kapanır ama satın alma sesi / titreşimi (kutlama) yalnız PURCHASED'da — PENDING'de oyunun mevcut durum
plakasında kısa "KAYIT BEKLİYOR" (~2 s; Phase 1A.1, owner P6; oyun / hedefleme akışı PURCHASED ile aynı).

### 5.8 Profil (TASK/044 — owner kararı)

Oyuncunun uzun vadeli kimliği / vitrini / istatistikleri. Candy dünyada dikey
bir oyun profili — ayar tablosu ya da dashboard DEĞİL. **Kayda yazmaz**, satın
almaz; reklam yüzeyi değil (§12.1). *(TASK/045: tek istisna unvan seçimi — açık ve
farklı bir unvan seçilince TEK kayıt yazması, §5.9. Açılış başarımları yalnız
bellekte uzlaştırır, pencereler yazmaz.)*

- **Giriş:** ~~Ana Sayfa üst-sol avatar~~ → küresel gezinme kabuğunun **PROFİL** öğesi
  (TASK/057 / 058 — Ana Sayfa'da avatar kısayolu yok; öğenin yüzü aynı avatar). **Avatar =
  vitrinin İLK parçası**, vitrin boşsa kanonik Squishy. Kamera / galeri / yükleme / sunucu YOK.
- **KİMLİK:** ad **"Oyuncu"** (nötr, yerel; hesap / kimlik iddiası yok).
  ~~Oyuncu Seviyesi, XP, başarımlar, unvanlar YOK — TASK/045'e bırakıldı~~ →
  **TASK/045 ile geldi (§5.9):** adın altında seçili **unvan** (dokununca unvan
  seçici), kartın tam genişliğinde **LV. N** rozeti + bir sonraki seviyeye XP rayı
  ("84 / 180 XP"). Düzenlenebilir takma ad **YOK** (TASK/045 owner brief'i: "Oyuncu"
  kalır; takma ad / hesap / giriş / bulut profil yok).
- **VİTRİN:** 3 yuva (ilki AVATAR). Dolu yuva → Koleksiyon'da o parçanın
  detayı; boş yuva → Koleksiyon. Kurallar §5.3.
- **BAŞARIMLAR (TASK/045, §5.9):** "N / 12" + ray, sıradaki en fazla 3 hedef,
  **TÜM BAŞARIMLAR** → Profil'e ait pencere (yeni alt sekme yok).
- **İSTATİSTİKLER** (kanonik alanlardan TÜRETİLİR, kopyalanmaz; değer yoksa "—"):

| istatistik | kaynak | not |
|---|---|---|
| Sonsuz rekor | `endless_high_score` | 0 → "—" + "Sonsuz mod kilitli" |
| Birleştirme | `total_merges` | kanonik sayaç |
| Yıldız | `level_stars` toplamı (level başına 0–3, yalnız gerçek level'lar) / level × 3 | ikinci toplam SAKLANMAZ |
| Tamamlanan level | `highest_level_unlocked − 1` (0–10) | 10/10'da "Sonsuz mod açık" |
| Oynanan tur | `total_rounds_played` (**YENİ**) | aşağıda |
| En yüksek tier | max(`highest_tier_created` (**YENİ**), tamamlanan level'ların hedef tier'ı) | 0 → "—"; değer yalnız level'lardan türeyen alt sınırsa "Tier N · en az" |

- **Yeni sayaçlar (yalnız geri üretilemeyen iki istatistik; tek yazan
  `SaveManager.record_round_finished`, `Main._on_round_finished`'dan):**
  - `total_rounds_played` — round **KESİN BİTİNCE** tam +1 (kazanma ya da
    kaybetme; level ya da sonsuz; tutorial'ın gerçek Level 1 round'u biterse o
    da bir kez). Terk edilen (Mola → Ana Menüye Dön), yeniden başlatılan, uygulama
    kapanırken yarım kalan round SAYILMAZ — `total_merges` / yıldız / rekorla
    aynı an, aynı kural. `GameBoard._finish` korumalı → çift sayım yok.
  - `highest_tier_created` — bitmiş round'larda merge (sonsuzda tier 8 yok oluşu
    dahil) ya da **Büyütücü** ile OLUŞTURULAN en yüksek tier; düşen parçalar
    sayılmaz. Büyütücü yine skor / merge / sandık üretmez (§10.3) — yalnız bu
    istatistiğe girer.
  - **Eski kayıt:** geçmiş bilinmiyor, **UYDURULMAZ** — sayaçlar 0'dan başlar;
    oynanmışlık kanıtı varsa `profile_counters_partial = true` → profil
    "güncellemeden beri" der. En yüksek tier gösterimi tamamlanan level'ların
    hedef tier'ını kanıtlanmış alt sınır olarak kullanır (level kazanmak hedef
    tier'ı merge / Büyütücü ile oluşturmayı ŞART koşar).
- **GÜÇLER:** Bomba / Büyütücü / Sarsıntı / Temizleyici canlı stoğu
  (`SaveManager`), **salt okunur** — satın alma butonu YOK.
- **KOLEKSİYON:** N/20 + ray + rarity sayaçları + **KOLEKSİYONA GİT**.
- **Ayarlar:** Profil'in dişli çarkı Main'in TEK `SettingsPanel`'ini açar (ses,
  titreşim, gizlilik seçenekleri, yaş bilgisi, gizlilik politikası, sürüm) —
  mantık kopyalanmadı; TASK/043 yaş / oturum kilidi davranışı aynı. Oyun içi
  HUD ayarları (board donar) ve mola penceresi AYNEN — round ortasında Profil'e
  gitmek gerekmez.

**Gelecek görevler (YAPILMADI — bu sürümde hiçbir kodu yok):**
- ~~**TASK/045** — Oyuncu Seviyesi + XP + Başarımlar + Unvanlar (+ düzenlenebilir
  takma ad)~~ → **YAPILDI (§5.9)**; takma ad owner brief'iyle kapsam DIŞI.
- ~~**TASK/046** — Günlük / Haftalık Görevler (sıradaki)~~ → **YAPILDI (§5.10), main'de**
  (Samsung A36 kapısı GEÇTİ; 2026-09-30'da TASK/046.1 yaş ekranı yeniden tasarımıyla birlikte owner
  onayıyla ff-only main'e alındı).
- ~~**TASK/047** — Günlük Merge Challenge (sıradaki planlı ürün görevi; sözleşme henüz
  tasarlanmamıştı)~~ → owner onaylı kilitli brifle **sözleşme §5.11** → **YAPILDI (§5.11), main'de**
  (Samsung A36 kapısı + hedefli monoton gün kapısı GEÇTİ; 2026-10-02'de owner onayıyla ff-only
  main'e alındı, `6d3dbca → aa6f867`).

### 5.9 Oyuncu Seviyesi + XP + Başarımlar + Unvanlar (TASK/045 — owner kararı, KİLİTLİ)

Yerel ilerleme katmanı — hesap / giriş / backend / bulut profil / sosyal / skor
tablosu / arkadaş YOK. Kimlik "Oyuncu" kalır. **Ekonomiye hiçbir etkisi yok:**
başarım ve seviye Hamur, güç, sandık, reklam ya da gerçek para ödülü VERMEZ; XP
reklamla / satın almayla kazanılmaz, XP güçlendirici yok. Gameplay / fizik / skor /
yıldız / level kuralları değişmedi.

**Oyuncu Seviyesi ve XP**
- Tek gerçek **`player_xp`** — kümülatif XP. **Seviye SAKLANMAZ**, her okumada
  XP'den türetilir (kayıt ile seviye ayrışamaz). Başlangıç: seviye 1, 0 XP.
- Seviye L → L+1 gereksinimi: **`min(400, 60 + 20 × (L − 1))`** — 60, 80, 100 … 380,
  sonra her seviye 400. Tavan GEREKSİNİMDE; **seviyenin tavanı yok**. Kümülatif
  eşik kapalı formla (L ≤ 18: 60·(L−1) + 10·(L−1)(L−2); sonra 3740 + 400·(L−18)).
- Bozukluk sınırı `PlayerProgression.MAX_XP = 1 000 000 000` (tasarım tavanı değil —
  saniyede bir merge ile 30+ yıl): üstü / negatif / metin / NaN XP geçersizdir.

**XP kaynakları (KİLİTLİ) — yalnız round KESİN bitince, round başına TAM bir kez**

| kaynak | XP |
|---|---|
| o round'daki her gerçek merge (`GameState.merge_count`) | **+1** |
| sabit level BAŞARIYLA bitti (tekrar oynanış da alır; kayıp / sonsuz almaz) | **+20** |
| önceki en iyiye göre her YENİ kalıcı yıldız (0 → 2: +20 · 2 → 3: +10 · 3 → 3: 0) | **+10** |

Başka hiçbir şey XP vermez: skor, güç / Büyütücü, sandık, koleksiyon, Mağaza,
Hamur, ödüllü / geçiş reklamı, günlük ödül, ekran açmak. (Ödüllü Devam ya da güç
refill'inden SONRA round'da yapılan merge'ler sıradan merge'dir: +1, toplam merge ve bonus
sandık sayacıyla aynı kural — reklamın kendisi XP vermez.) XP, TASK/044'ün mevcut round
kaydına (`SaveManager.record_round_finished`) katlanır — ek disk yazması yok; aynı round'un
level açılışı / yeni yıldızları / sonsuz rekoru da bu TEK yazmada diske iner (XP, dayandığı
yıldız farkından ayrı bir yazmaya bölünmez — araya giren bir çökme XP'yi kaybettiremez).
`Main._on_round_finished` korumalıdır: yinelenen bir round_finished sinyali / çağrısı
XP'yi, turu, merge'leri, sandıkları ikinci kez yazamaz; yeni round korumayı sıfırlar.
Terk edilen / yeniden başlatılan round XP almaz. **Tutorial:** tutorial'dan doğan
gerçek Level 1 round'u gerçek oyundur — round bitince NORMAL kurallarla XP alır;
tutorial sırasında ilerleme penceresi / kutlama YOK, geri bildirim yalnız sonuç
ekranında (güvenli an). Tutorial'ın tamamlanması / atlanması XP vermez.

**Eski kayıt göçü (tek seferlik, deterministik)** — ilerleme alanları yoksa XP
kayıtta ZATEN duran gerçeklerden, round ödülüyle aynı ağırlıklarla türetilir:
**`bootstrap = toplam merge + 10 × kalıcı yıldız + 20 × tamamlanan sabit level`**
(örn. 812 + 6×10 + 3×20 = 932). Geçmiş round / skor / güç kullanımı uydurulmaz.
Yalnız bellekte, yüklemede disk yazması yok (sonraki doğal kayıt kalıcılaştırır),
idempotent. Göç / geriye dönük açılış için "SEVİYE ATLADIN!", başarım kutlaması ya
da XP animasyonu GÖSTERİLMEZ — oyuncu Profil'i doğru seviyede açar. Yeni kurulum:
0 XP / seviye 1. Kayıttaki XP bozuksa (negatif / metin / NaN / saçma büyük) aynı
bootstrap'la kurtarılır.

**Kayıt alanları:** `player_xp` (int) · `unlocked_achievements` (id dizisi, açılma
sırası, yalnız sona eklenir) · `selected_title_id` · `player_meta_version` (1).
`player_level` ve unvan açıkları SAKLANMAZ (türetilir). Okuma her zaman doğrulanır:
tekrar / biçimsiz / **bilinmeyen başarım id'si yok sayılır** ve bir sonraki kayıtta
düşer (V1'in her başarımı kanonik istatistikten yeniden türetilebildiği için gerçek
bir açılış kaybolamaz; Play sürüm düşürmeye izin vermediğinden ileri uyumluluk için
saklamanın güçlü sebebi yok). Bozuk / kilitli unvan seçimi varsayılana düşer ve kayda
geri yazılmaz.

**Başarımlar (12, KİLİTLİ; id'ler kalıcı)** — ödül yalnız rozet / açık durum +
(varsa) unvan:

| id | ad | açıklama | hedef | unvan |
|---|---|---|---|---|
| `first_merge` | İlk Squish | İlk birleşmeni yap. | 1 merge | — |
| `merge_100` | Hamur Isınıyor | Toplam 100 birleşme yap. | 100 merge | Hamur Ustası |
| `merge_500` | Birleşme Ustası | Toplam 500 birleşme yap. | 500 merge | Birleşme Ustası |
| `merge_1000` | Bin Bir Squish | Toplam 1000 birleşme yap. | 1000 merge | Efsane Birleştirici |
| `stars_5` | İlk Parıltılar | Toplam 5 yıldız kazan. | 5 yıldız | — |
| `stars_15` | Yıldız Avcısı | Toplam 15 yıldız kazan. | 15 yıldız | Yıldız Avcısı |
| `stars_30` | Gökyüzü Tamam | 30 yıldız kazan. (owner 2026-10-28: artık 90 yıldız var; önce "30 yıldızın tamamını kazan.") | 30 yıldız | Yıldız Ustası |
| `levels_3` | Yolculuk Başlıyor | 3 bölümü tamamla. | 3 level | — |
| `levels_10` | Harita Ustası | 10 bölüm tamamla. (2026-11-02: 30 level var; önce "10 bölümün tamamını tamamla.") | 10 level | Harita Ustası |
| `collection_5` | İlk Raf | 5 Squishy keşfet. | 5 parça | — |
| `collection_10` | Koleksiyoncu | 10 Squishy keşfet. | 10 parça | Koleksiyoncu |
| `collection_20` | Squishy Arşivcisi | 20 Squishy'nin tamamını keşfet. | 20 parça | Squishy Arşivcisi |

- Kanonik girdiler (kopya sayaç yok): `total_merges`; 10 level'daki kalıcı yıldız
  toplamı (level başına 0–3); tamamlanan sabit level (`highest_level_unlocked − 1`,
  0–10); sahip olunan KATALOG Squishy'si.
- **Monoton:** açılan başarım asla kilitlenmez. Eski kayıtta gerçeklerin desteklediği
  başarımlar ve unvanları SESSİZCE açılır (kutlama / bildirim fırtınası yok).
- Açılış, kanonik istatistiği değiştiren işlemin KENDİ kayıt yazmasında olur: merge
  (`add_merges`), yıldız (`record_stars`), level (`complete_level`), koleksiyon
  (sandık `grant_skin`, Mağaza satın alma, günlük ücretsiz + reklamlı sandık). Profil
  açılışı ve round kesinleşmesi öncesi bellekte güvenli uzlaştırma yapar.
- V1'de gizli başarım yok: 12'si de ilerlemesiyle görünür.

**Unvanlar (9)** — varsayılan **Birleştirici** (`birlestirici`) her zaman açık;
diğer 8'i (Hamur Ustası · Birleşme Ustası · Efsane Birleştirici · Yıldız Avcısı ·
Yıldız Ustası · Harita Ustası · Koleksiyoncu · Squishy Arşivcisi) YALNIZ yukarıdaki
başarımlarıyla açılır. Yeni açılan unvan otomatik SEÇİLMEZ; seçim oyuncu değiştirene
kadar kalır. Açık ve farklı unvan seçmek TEK kayıt yazması; aynı unvan yazmaz; kilitli
unvan seçilemez.

**Arayüz:** Profil KİMLİK (unvan + LV rozeti + XP rayı) ve BAŞARIMLAR bölümü, TÜM
BAŞARIMLAR penceresi, UNVANLAR seçicisi — hepsi Profil'e ait, banner'sız, Android geri
pencereyi kapatır. Sonuç ekranında KOMPAKT, bloklamayan ilerleme şeridi: "+42 XP" +
LV rozeti + ray, seviye atlanırsa "SEVİYE ATLADIN! · LV. N" (çok seviyede son seviye),
başarım açıldıysa "Başarım açıldı: X" / "N başarım açıldı" — ayrı sonuç sayfası yok,
geçiş reklamı zamanlaması / sıklığı değişmedi. Ayrıntı: docs/UI_VISUAL_SYSTEM.md §23.

### 5.10 Günlük / Haftalık Görevler (TASK/046 — owner kararı, KİLİTLİ; TASK/061 elle talep — owner kararı)

Yerel / çevrimdışı görev katmanı — hesap / backend / bulut / skor tablosu / sosyal / analitik
SDK YOK. Görev ilerlemesi YALNIZ kanonik oyun gerçeklerinden, round KESİN bitince.

**Katalog (6 görev, KİLİTLİ; iç id'ler kalıcı — metin ayrı tabloda, `scripts/game/missions.gd`)**

| id | dönem | görev | hedef | ödül |
|---|---|---|---|---|
| `daily_merges` | günlük | 15 birleşme yap | 15 gerçek merge | +10 Hamur |
| `daily_rounds` | günlük | 2 tur tamamla | 2 kesin biten round | +10 Hamur |
| `daily_clear` | günlük | 1 level tamamla | 1 sabit level başarıyla | +10 Hamur |
| `weekly_merges` | haftalık | 120 birleşme yap | 120 gerçek merge | +40 Hamur |
| `weekly_rounds` | haftalık | 12 tur tamamla | 12 kesin biten round | +40 Hamur |
| `weekly_clears` | haftalık | 5 level tamamla | 5 sabit level başarıyla | +40 Hamur |

Tavan: günde 30 Hamur + haftalık görevlerden 120 Hamur = **haftada en fazla 330 Hamur**.
Sayılar owner onayı olmadan ayarlanmaz.

**Ne sayılır** — yalnız `Main._on_round_finished` (round başına tam bir kez, TASK/045
kesinleştirme koruması; görev durumu aynı round kaydına katlanır):
- **merge** = TASK/045 XP'siyle AYNI gerçek merge sayısı (`GameState.merge_count`; sonsuzdaki
  tier 8 yok oluşu dahil). Büyütücü sayılmaz. Normal biten KAYIP da merge'lerini sayar.
- **tur** = +1: sabit level kazanma ya da kayıp, sonsuz round, tutorial'ın gerçek Level 1
  round'u (biterse).
- **level** = sabit level BAŞARIYLA bitti (tekrar oynanış da sayılır). Kayıp ve sonsuz SAYILMAZ.
- Terk edilen (Mola → Ana Menüye Dön), bitmeden yeniden başlatılan, süreç ölümüyle yarım kalan
  round, yinelenen kesinleştirme ve giden board'un geç sinyali HİÇBİR görev etkisi üretmez.
  Tutorial'ın tamamlanması / atlanması görev ilerletmez ve ödül vermez.

**Ödül — ELLE TALEP (ÖDÜLÜ AL) + dönem sonu teslimi (TASK/061, owner kararı — Product Vision V3 Issue #1 §5;
TASK/046'nın otomatik ödülünün YERİNE):** durum makinesi **AKTİF → TAMAMLANDI (ALINABİLİR) → ÖDÜLÜ AL → ALINDI**.
- **Tamamlanma Hamur VERMEZ:** görev hedefine dönemi içinde ulaşınca ilerleme hedefte sabitlenir ve görev ALINABİLİR
  olur (ilerleme round kaydının TEK yazmasında, XP / yıldız / level ile aynı yazma — değişmedi).
- **ÖDÜLÜ AL:** oyuncunun GÖREVLER penceresindeki geçerli dokunuşu — görev kimliği + gösterilen dönem + tamamlanma +
  daha önce alınmamış olma doğrulanır; tam katalog ödülü (UI'dan miktar alınmaz) ve ödül işareti TEK işlemde, aynı
  yazmada (`SaveManager.claim_mission_reward`); ilerleme değişmez. Bir görev bir dönemde en fazla bir kez ödül verir;
  tekrar / gecikmiş / yinelenen talep ödül vermez.
- **Kayıt güvenliği (TASK/061 son sertleştirme, owner):** talep / dönem teslimi ancak kalıcı kayıt doğrulanınca kesin
  başarı gösterir. Yazma başarısız ve yeni kayıt kurtarılacak kopyada da yoksa işlem geri alınır: Hamur verilmez, görev
  ALINABİLİR kalır, kısa "KAYDEDİLEMEDİ" notu; yeniden ÖDÜLÜ AL aynı tek ödülü yeniden dener. Yazma başarısız ama
  doğrulanmış yeni kayıt kurtarma kopyasında (`.tmp`) bekliyorsa ödül KALIR (ALINDI), kutlama yerine "KAYIT BEKLİYOR";
  açılış ya da sonraki kayıt onu tamamlar. Her yolda ödül TAM BİR KEZ.
- **Dönem sonu teslimi:** gün (ya da pazartesi haftası) kapanırken TAMAMLANMIŞ ama ALINMAMIŞ görevin ödülü kaybolmaz —
  yeni dönem açılmadan önce TAM BİR KEZ otomatik teslim edilir; eski hakların teslimi + yeni dönem + Hamur TEK yazma
  (çökmede ya hiç ya tamamı). Teslim, dönem geçişinin açık noktalarında olur: açılış, öne dönüş, kabuk sekmesi, GÖREVLER
  açılışı, round bitişi (o round'un yazmasına katlanır) ve ÖDÜLÜ AL (pencere gece yarısını açık geçtiyse dokunulan ödül
  bu teslimle tam bir kez verilir). Round sürerken teslim yapılmaz. Tamamlanmamış görevin ilerlemesi ödüle DÖNÜŞMEZ;
  alınmış görev yeniden teslim edilmez; aynı geçişin tekrar çalışması no-op; normal bir günde pencereyi açmak /
  kapatmak / kaydırmak / rozet okumak kayda yazmaz.
- Görev ödülü **XP, sandık, koleksiyon parçası, güç, başarım, unvan ya da reklam VERMEZ** (değişmedi).
- *(Tarihsel — TASK/046, TASK/061 ile değiştirildi:)* "Ödül — OTOMATİK, talep butonu YOK: görev hedefine dönemi içinde
  İLK kez ulaşınca ödül işareti + tam Hamur ödülü, round kaydının TEK yazmasında; aynı round'da birden çok görev
  tamamlanabilir ve Hamur toplanır (örn. +10 + +40 = +50)."

**Gün / hafta:** görev günü GÜNLÜK ÖDÜLLER'in kabul edilen günüdür (`DailyRewards.day_key()`:
cihaz saati geri alınırsa görülen en yeni gün) — ayrı saat gerçeği YOK; dönem ayrıca kayıttaki
dönemin gerisine hiç düşmez. Geri alınan saat eski bir dönemi geri getirmez, yeni ödül seti
üretmez, tamamlanmış görevi yeniden ödüllendirmez. Saati İLERİ almak çevrimdışı oyunda
engellenemez (günlük ödüllerle aynı bilinçli kabul; yeni anti-hile yok). **Yeni gün:** önce kapanan günün alınmamış
tamamlanmış ödülleri teslim edilir (yukarıda), sonra günlük ilerleme + ödül işaretleri sıfır, haftalık aynı haftada
aynen (alınabilir haftalık görev ALINABİLİR kalır). **Hafta PAZARTESİ başlar** (`week_start_day_key` = o haftanın
pazartesi tarihi); yeni pazartesi haftası: kapanan günün ve haftanın alınmamış ödülleri teslim, ikisi de sıfır.
Devreden ilerleme yoktur. *(Tarihsel — TASK/046: "Ödüller otomatik olduğu için dönem sonunda bekleyen / devreden ödül
yoktur.")*

**Seri YOK:** görev serisi, haftalık seri, "mükemmel hafta", çarpan ya da yeni seri ödülü yok;
giriş serisi (§5.4) aynen.

**Kayıt:** TEK sürümlü `missions` durumu — `version` (**2**, TASK/061; sürüm 1 = TASK/046), `day_key`,
`week_start_day_key`, `daily_progress` / `weekly_progress` (görev id → 0..hedef; hedef = tamamlandı), `daily_rewarded` /
`weekly_rewarded` (ödülü VERİLMİŞ id'ler — ÖDÜLÜ AL ya da dönem sonu teslimi; katalog sırası). Tamamlanma ilerlemeden
TÜRER; tamamlanmış + işaretsiz = ALINABİLİR (ayrı "alınabilir" alanı yok). Okuma her zaman doğrulanır
(deterministik, sınırlı): sözlük değil / bilinmeyen sürüm / geçersiz gün → kabul edilen günün
taze dönemi; bilinmeyen / öteki dönemin id'si düşer; tekrar eden ödül işareti tekilleşir; ödüllü = hedef; ham dizi
okuma tavanlı. **Sürüm 1 → 2 göçü (yüklemede, yalnız bellekte):** sürüm 1'in kuralıyla okunur (ödüllü = hedef = ALINDI —
ikinci ödül YOK; ödülsüz ≤ hedef − 1 = AKTİF, kısmi ilerleme aynen) → sürüm 1 kaydı alınabilir görev ÜRETEMEZ, eski
kazanılmış ödül yeniden verilmez; Hamur / güç / level / yıldız / koleksiyon / başarım dokunulmaz. **Sürüm 2 ödülsüz
ilerleme fail-closed:** yalnız 0..hedef aralığındaki sonlu sayı (JSON float aşağı yuvarlanır); negatif / hedeften büyük
/ NaN / ±sonsuz / metin → 0 — bozuk veri alınabilir görev üretemez. UI durumu
saklanmaz, ayrı görev dosyası yok. **Göç:** eski kayıtta görev yok → kabul edilen günün taze
dönemi (ilerleme 0, ödül işareti yok, **Hamur verilmez, geçmiş round'lardan geriye dönük ilerleme
UYDURULMAZ**, kutlama yok) — yalnız bellekte, sonraki doğal kayıt kalıcılaştırır; ikinci
yükleme aynı sonuç. Kayıt işlemi (TASK/045.1 `.tmp` / `.bak` / kurtarma önceliği / yaş
fail-closed) DEĞİŞMEDİ: görev durumu normal yükün parçası, kanonik / `.tmp` / `.bak`
kurtarmasıyla birlikte gelir.

**Arayüz:** Ana Sayfa'da TEK kompakt giriş **GÖREVLER** + "N/6" (içinde bulunulan dönemlerde
tamamlanan görev — TASK/061: alınabilir + alınmış; 6/6 VE hepsi alınmışsa nane rozet) + TASK/061 ayrı dikkat
rozeti (madalyonun sol üst köşesinde ÖDÜLÜ AL bekleyen görev SAYISI; 0 → yok) — ~~üst madalyon sırasında Günlük ile
Mağaza ARASINDA;
2+2 madalyon düzeni, maskot, OYNA, alt gezinme / beş ekran DEĞİŞMEDİ~~ → **TASK/058 Ana Sayfa V3:**
hero'nun sol üst köşesinde ikincil madalyon (karşısında SANDIK — bonus sandık); N/6 anlamı aynen. **GÖREVLER penceresi**
(Main'e ait, GÜNLÜK ÖDÜLLER ile aynı iskelet): GÜNLÜK + HAFTALIK bölümleri, bölüm başına 3 kart
(görev metni, "x / y", ilerleme rayı, Hamur ödülü; TASK/061: AKTİF'te pasif ödül kutusu, ALINABİLİR'de "ÖDÜLÜ AL" CTA
(dokunma alanı ≥ 48 dp), ALINDI'da "✓ ALINDI"; başlıkta "N / 6 GÖREV" + alınabilir sayısı), sabit ipuçları
"Yarın yenilenir" / "Pazartesi yenilenir" (canlı sayaç yok). Android geri / X / karartma
kapatır; açılış ve kapanış 300 ms parmak yatışmasını başlatır (TASK/045.2 dizi kuralı aynen).
Tutorial koçluğu sırasında açılmaz. **Sonuç ekranı:** kompakt, bloklamayan rozet — TASK/061: "GÖREV TAMAMLANDI" /
"2 GÖREV TAMAMLANDI" + "ÖDÜLÜ AL" yönlendirme etiketi (Hamur miktarı YOK — ödül round'da verilmez; etiket buton değil,
talep GÖREVLER penceresinde) — TASK/045 XP / seviye / başarım şeridinde; ayrı sonuç sayfası, tam ekran ödül penceresi,
ikinci pencere, banner YOK. *(Tarihsel — TASK/046: "GÖREV TAMAMLANDI · +10 HAMUR" / "2 GÖREV TAMAMLANDI · +50
HAMUR".)* Ayrıntı: docs/UI_VISUAL_SYSTEM.md §24 (TASK/061 hâli §32).

**Reklam / yaş:** görevler monetizasyon yüzeyi DEĞİL — reklamla yeniden çekme / tamamlama /
ikiye katlama yok, görev açılışında ya da tamamlanmasında geçiş reklamı yok, görev tamamlanması
reklam çağırmaz, yeni banner yüzeyi yok (pencere Ana Sayfa'nın mevcut banner'ının yuvası üstüne
oturur). Görevler rıza, reklam derecesi ya da Play Age Signals okumaz; 13 yaş altı mevcut kısıt
akışıyla yönetilir.

**Ekonomi — eklemeli analiz** (`python tools/missions_economy.py`; deterministik beklenti,
`tools/shop_economy.py` bot varsayımları: level başına merge medyanı + kazanma oranı, sonsuz
round'u 179 merge; profil = günde 3 / 5 / 10 round; mevcut gelir = giriş +15 + günlük sandık +
round sandıkları / teselli, isteğe bağlı günlük ödüllü reklamlar). Görev Hamur'unun mevcut
haftalık Hamur gelirine eki:

| koleksiyon | reklamsız | günlük ödüllü reklamlarla |
|---|---|---|
| eksik (sandık parça verebilir) | **+%7** (yoğun, yalnız sonsuz) … **+%46** (kasual, L4-L7) | **+%5 … +%17** |
| tamam (parça yerine Hamur) | **+%5 … +%34** | **+%4 … +%14** |

Yalnız sonsuz oynayan oyuncu level görevlerini almaz (haftada en fazla 220); level oynayan
profillerin çoğu 330 tavanına ulaşır. **TASK/061:** elle talep + dönem sonu teslimi bu tavanları DEĞİŞTİRMEZ — her
tamamlanan görev ödülünü tam bir kez alır (elle ya da dönem sonunda), haftalık toplam en fazla 330 (testle ölçüldü:
elle + otomatik karışık bir hafta tam 330). Karşılığı: haftada en fazla 1-3 güç (fiyatı 100-180) ya da
iki Nadir parça (150) kadar Hamur. **Hiçbir fiyat, sandık oranı, günlük ödül (+15 / ücretsiz sandık
/ reklamlı +150 / reklamlı sandık kotası), refill / devam kotası DEĞİŞMEDİ; yeniden ayar
yapılmadı.**

### 5.11 Günlük Merge Challenge — MEYDAN OKUMA (TASK/047 — owner kararı, KİLİTLİ)

İsteğe bağlı (opt-in) günlük mod; oyuncuya adı **MEYDAN OKUMA** (başka ad owner onayı ister). Günde
bir meydan okuma: **yapılandırılmış hedef tier'ı, sınırlı sayıda GERÇEK bırakışla oluştur.** Süre
YOK. Yerel / çevrimdışı — backend, skor tablosu, hesap, bildirim, dünya sıralaması YOK.
~~"herkes aynı meydan okumada" iddiası YOK~~ → **owner kararı 2026-11-05:** aynı takvim gününde herkese aynı preset ve
aynı parça dizisi denebilir ("aynı parçalar"); fizik cihaz ve denemeye göre değiştiği için aynı sonuç vaat edilmez.

**Paylaşım (owner kararı 2026-11-05, MVP):** sonuç ekranında (başarı ve kayıp, skor > 0, yalnız Android) PAYLAŞ → ekran
dışında çizilen 1080×1350 kart (`ShareCard`: logo, başlık, tarih, durum, skor, hamle, hedef, davet) + metin + mağaza
bağlantısı, Android'in yerel paylaşım menüsüyle (`AndroidShare`; yeni SDK yok, motorun AndroidRuntime'ı ve FileProvider'ı).
Kişisel bilgi taşımaz. Kayda, Hamur'a, görevlere dokunmaz; `user://share/daily_card.png` tek dosyadır, üstüne yazılır.
Sonuç ekranında SKOR çipi de görünür (kartla aynı sayı); round skoru yine hiçbir yere kaydedilmez. V1'de sonuç ekranı
kapanınca paylaşım da kapanır (en iyi sonuç saklanmaz).

**Haftalık preset tablosu (KİLİTLİ — prosedürel üretilmez, otomatik ayarlanmaz; oynanabilir
yükseklik her gün 400):**

| Gün | Hedef | Kap genişliği | Bırakış bütçesi |
|---|---|---|---|
| Pazartesi | T5 (Büyük Dumpling) | 600 | 18 |
| Salı | T5 | 480 | 16 |
| Çarşamba | T6 (Dev Dumpling) | 600 | 38 |
| Perşembe | T5 | 420 | 15 |
| Cuma | T6 | 540 | 36 |
| Cumartesi | T6 | 480 | 32 |
| Pazar | T6 | 420 | 30 |

Zorluk yalnız bu tablodan gelir. Test sonuçlarından sessizce değiştirilmez; A36 owner playtest'i
yeniden ayar önerirse ayrı owner kararıdır.

**Gün — tek saat gerçeği:** görevlerin kabul edilen günü (`Missions.accepted_day()` →
`DailyRewards.day_key()`: saat geri alınırsa görülen en yeni gün) — ayrı bir saat / gün kabul
sistemi YOK. Ayrıca kayıttaki tamamlanma günü bir taban: geri alınan saat tamamlanmış günü
yeniden açmaz. Saati ileri almak yeni günü açar (günlük sistemlerle aynı bilinçli kabul). Gün
gerçeği yoksa (geçersiz) meydan okuma gizli ve başlatılamaz. Hafta günü takvim tarihinden (UTC
gece yarısı — saat dilimi / yaz saati kayması yok).

**Parça dizisi (KİLİTLİ, önek `sm-dc-v1`):** her 9'luk torba `[1,1,1,2,2,2,3,3,3]` ile başlar;
`b`. torba (0'dan) SHA-256(`"sm-dc-v1|" + gün + "|" + b`) baytlarıyla Fisher–Yates karılır —
j = 8 … 1 için k = bayt[8 − j] mod (j + 1), torba[j] ↔ torba[k]; torbalar gerektiği kadar art arda.
Her 9 parça tam 3 × T1 + 3 × T2 + 3 × T3. Dizi yalnız gün + torba indeksi + önekin SAF fonksiyonu:
`seed()` YOK, global RNG'ye dokunulmaz, seed saklanmaz — normal `DropBag` ve sandık kuraları taze
rastgelelikle aynen. **Test vektörü:** 2026-10-01 → `1,3,1,1,3,2,2,3,2 | 1,3,3,1,2,1,2,3,2`.

**Mod:** production fizik, TierConfig, merge kuralları, T1–T3 havuzu, önizleme ve taşma aynen.
YOK: güçler (dördü de; refill, stok tüketimi, ödüllü güç isteği, hedefleme), devam (revive),
meydan okumaya özgü reklam, XP, görevler, başarımlar, bonus sandık merge sayacı, yıldız, level
tamamlanması, sonsuz rekoru, normal round istatistikleri (tur sayısı / en yüksek tier dahil). Level
verisi kodda kurulur (`resources/levels/`'e dosya EKLENMEZ, LevelLibrary sabit level kütüphanesi
kalır); level numarası nöbetçi 0 ama yönlendirme açık round türünden (`RoundKind`) yapılır.

**Bırakış bütçesi:** her başarılı bırakış tam −1. İptal edilen dokunuş (Android ACTION_CANCEL —
TASK/046.2) ve bekleme süresinde (`DROP_COOLDOWN` 0,4 aynen) reddedilen bırakış saymaz. Son izinli
bırakıştan sonra yeni bırakış kabul edilmez; tahta fiziksel olarak yaşamaya devam eder (zaten
bırakılmış parçaların merge zinciri biter, bu sırada hedef oluşursa kazanılır). Bırakılamayacak
parça önizlemede gösterilmez (SIRADAKİ kartı son bırakışta, bırakış çizgisi parçası bütçe bitince
gizli); durum yazısı **"Hamle bitti"**.

**Yatışma (KİLİTLİ — yalnız bitiş algılayıcı, oyuncu süresi DEĞİL):** son izinli bırakıştan sonra
**1,5 sn gerçek merge olmazsa** ya da **mutlak 5,0 sn** dolarsa ve hedef oluşmadıysa kayıp
(`moves_exhausted`). Sabitler aynen; "tahta mevcut hareketini çözsün" kuralının uygulaması: 1,5 sn'lik
sessiz pencere son bırakılan parçanın İLK temasından (`has_landed` — zemin, duvar ya da başka bir
parçayla ilk temas; taşma sayımıyla aynı "indi" tanımı) itibaren sayılır, düşüş süresi (~1,2 sn)
pencereden yemez; 5,0 sn mutlak tavan son
bırakıştan sayılır (parça hiç inmese de). Her gerçek merge sessiz pencereyi yeniler; karar aynı
karenin kuyruktaki merge'leri çözüldükten sonra verilir. Mola / ayarlar açıkken süre işlemez. Mevcut
merge ↔ taşma aynı-adım sırası DEĞİŞMEDİ.

**Kazanma:** hedef tier gerçek bir merge ile oluştuğu an (son bırakıştan önce, son bırakışta ya
da yatışmada). Güç olmadığı için Büyütücü hedefi karşılayamaz. **Kayıp:** taşma (`overflow`;
mevcut taşma kuralı, devam teklifi YOK) ya da hamle bitti (`moves_exhausted`).

**Ödül (KİLİTLİ):** kabul edilen günün İLK başarısı **+20 Hamur** — otomatik, talep butonu yok, günde
tam bir kez (yedi farklı günde en fazla +140). İkiye katlama, sandık, koleksiyon parçası, güç, XP,
görev ilerlemesi, reklam bonusu, yeniden çekme YOK. Başarıdan önce sınırsız tekrar: her deneme
aynı gün, aynı dizi baştan, tam bütçe; terk / yeniden başlatma ödül vermez. Başarıdan sonra o gün
**tekrar oynanmaz** (V1 — pratik / tekrar modu yok): "✓ TAMAMLANDI · Yarın yenilenir".

**Kayıt (KİLİTLİ, en küçük biçim):** sürümlü blok `daily_challenge { version: 1,
completed_day_key: "" }`. Preset, hedef, genişlik, bütçe, dizi, deneme sayısı, en iyi sonuç,
görüldü / UI durumu ve seed SAKLANMAZ (türetilir ya da geçicidir). İlk başarı TEK, idempotent
işlem: gün geçerli ve kayıttaki tamamlanma gününden YENİ → `completed_day_key` + 20 Hamur AYNI kayıt
yazmasında (ayrı "ödül verildi" bayrağı yok; ayrı kayıt dosyası yok); aynı / eski / geçersiz gün
+0 ve yazma yok. Eski kayıt: bellekte varsayılan blok — geriye dönük tamamlanma / ödül yok, yalnız
bu yüzden disk yazması yok; bozuk blok (sözlük değil / bilinmeyen sürüm) varsayılana iner, geçersiz
gün boş tamamlanmaya iner, fazla alanlar atılır (geçerli `completed_day_key` korunur). SaveFile işlemi
(`.tmp` / `.bak` / kurtarma önceliği) DEĞİŞMEDİ — blok normal yükün parçası olarak kurtarılır.

**Gece yarısı (KİLİTLİ):** deneme BAŞLADIĞI kabul edilen güne aittir — D'de 23:59'da başlayıp D+1'de
00:01'de kazanılan deneme D'yi tamamlar / ödüllendirir (D henüz ödüllenmediyse +20); Ana Sayfa
D+1'i ayrı gösterir. Tekrar her zaman GÜNCEL günün meydan okumasını başlatır. Açık kalan pencerenin
BAŞLA'sı günü yeniden okur: gün değiştiyse pencere bugünün preset'ine tazelenir ve eski günün
meydan okuması başlamaz. Gün değişmiş kayıp: "Gün değişti · yeni meydan okuma hazır." + YENİ
MEYDAN OKUMA + ANA SAYFA — gün, sonuç GÖSTERİLİRKEN okunur (sonuç gecikmesi gece yarısını geçebilir);
açık kalan kayıp sonucu gece yarısını geçerse TEKRAR DENE (ve öne dönüş) önce sonucu bu kopyaya
yeniler, yeni günün meydan okumasını ikinci basış başlatır (açık pencerenin BAŞLA'sı gibi). Mola
"Yeniden Başlat" kopya taşımadığı için doğrudan güncel günü başlatır.

**Monoton gün (KİLİTLİ):** meydan okuma bir günü kabul ettikten sonra (Ana Sayfa girişi / pencere /
BAŞLA / tekrar / sonuç o günü gösterdi ya da başlattı) saat geri alınırsa daha eski bir meydan okumayı
ASLA göstermez ve başlatmaz — Ana Sayfa, pencere, BAŞLA, tekrar, tamamlanmış gün, ödül, dizi / preset en
yeni kabul edilen günde kalır; saati ileri almak yeni günü açmaya devam eder. Uygulama: meydan okumanın
tek gün okuması (`DailyChallenge.current_day()`) kabul ettiği günü GÜNLÜK ÖDÜLLER'in MEVCUT gözlem
API'siyle kayda işler (`DailyRewards.observe_day()` — yalnız ileri, yalnız `last_seen_day_key`;
açılış / öne dönüşün yaptığı yazmanın aynısı; geçersiz saat kaydedilmez). Ayrı saat, yeni kayıt alanı,
şema değişikliği YOK. Ortak etki: aynı gün gerçeğini okuyan sistemler (GÜNLÜK ÖDÜLLER günü / pencere
"due", görev dönemi, ilk gün kilidi) geri alınmış saatte de en yeni gözlenen günde kalır — öne dönüş o
günü gözlemlediğinde olanın birebir aynısı (bayt-aynı kayıt, aynı okumalar — testle kanıtlı); giriş
ödülü / seri (sistem tarihiyle çalışır), görev ilerlemesi / ödülü, onboarding alanları ve Hamur'a
dokunulmaz. (2026-10-02'ye kadar bu uç durum — ön planda gece yarısı + saat geri → bir önceki gün —
açık kayıttaydı; owner kararıyla kapatıldı.)

**Görünürlük:** onboarding / tutorial bitmeden giriş gizli; otomatik pencere, meydan okuma
tutorial'ı, kayıt mutasyonu YOK. İlk normal Ana Sayfa'dan itibaren açık — GÜNLÜK ÖDÜLLER'in
"tutorial gününde kapalı" kuralı UYGULANMAZ.

**Arayüz:** Ana Sayfa'da ~~GÖREVLER pill'inin HEMEN altında kompakt pill (bugünün hedef portresi +
"MEYDAN OKUMA" + "+20" rozeti / tamamlanınca tik)~~ → **TASK/058 (K10 TEXT-LIGHT):** kompakt **MEYDAN**
karosu, GÜNLÜK karosunun yanında (bugünün hedef portresi + "MEYDAN" + "N HAMLE" + Hamur ikonu "+20" / tamamlanınca
"TAMAM"; cümle yok — ayrıntı pencerede) → GÖREVLER ailesinden MEYDAN OKUMA penceresi
("Büyük Dumpling yap · 18 hamlede", "+20 HAMUR · İlk tamamlayışta", ipucu, **"Görev, XP ve sandık
ilerlemesine sayılmaz."**, BAŞLA). Oyunda level rozeti "BUGÜN", skor plakası "HAMLE" (kalan
bırakış), güç tepsileri gizli, hedef kartı aynen. Sonuç: "MEYDAN OKUMA TAMAM!" · "+20 HAMUR" ·
"HAMLE 17 / 18" · "Yarın yenilenir" · ANA SAYFA; "OLMADI" + taşma / hamle bitti kopyası + TEKRAR
DENE + ANA SAYFA. ~~Harita'da yok~~ → **TASK/059 (owner D1, yalnız ifade):** Harita'da sol pembe köprüde tek **MEYDAN**
portalı (bugünün hedef portresi + "+20" / ✓) AYNI pencereyi açar; pencere onu açan ekranındır (kapanınca Harita'da kalınır).
Kural, günlük sınır, ödül, tamamlanma ve round çıkışı (ANA SAYFA) aynen. GÖREVLER "N/6" anlamı aynen. Ayrıntı:
docs/UI_VISUAL_SYSTEM.md §26, §30.

**Reklam (owner kararı, KİLİTLİ):** yeni reklam yerleşimi YOK. Meydan okuma bitişi (başarı / kayıp)
mevcut round-sonu geçiş reklamı denemesini ÇAĞIRMAZ (`try_show_interstitial("round_finish")` yok) —
temiz tekrar döngüsü. Ödüllü istek yok (ekstra hamle, tekrar, devam, ikiye katlama, yeniden çekme,
güç refill'i). Oyun banner'ı mevcut oyun yüzeyi sözleşmesiyle (yaş / rıza / SDK izin veriyorsa);
sonuç ekranında gizli (mevcut kural). Yaş UNKNOWN: normal oyunla aynı — SDK / UMP açılmaz, meydan
okuma reklam yoluna dokunmaz (üretimde UNKNOWN önce zorunlu yaş ekranını gösterir; meydan okuma
penceresi o ekran açıkken açılmaz). Normal round geçiş reklamı davranışı DEĞİŞMEDİ.

**Ekonomi:** tek yeni kaynak ilk başarının +20 Hamur'u (günde ≤ 20, haftada ≤ 140) — görev
ekonomisinin (§5.10) parçası DEĞİL, ayrı kaynak. Fiyatlar, sandık oranları / ödülleri, teselli,
75 merge bonus sandığı, görev ödülleri, günlük ödüller, ödüllü reklam ekonomisi DEĞİŞMEDİ.

### 5.12 Analitik (owner kararı 2026-10-28)

Firebase Analytics (Google Analytics for Firebase) — birinci taraf küçük Android eklentisi
`addons/SquishyAnalytics` (kaynak `android_plugins/squishy_analytics/`), oyun tarafı `Analytics`
(Main sahibi, autoload değil; masaüstü / headless / yapılandırmasız build'de no-op). Firebase
projesi `squishy-merge-game`, paket `com.obappstudio.squishymerge`; `google-services.json` yalnız
owner makinesinde (`%USERPROFILE%/.squishy/`), repoya girmez — export anında okunur.

**Rıza kuralı (KİLİTLİ):**
- Toplama yalnız yaş bandı **TEEN / ADULT** iken (UNKNOWN / UNDER_13 → asla; oturum ortasında
  13 altı → kapanır) **VE** UMP akışı bu oturumda reklama izinle bittiyse (`canRequestAds`).
- **EEA:** `analytics_storage` UMP / TCF sonucuna bağlı — TCF Purpose 1 (cihazda saklama /
  erişim) rızası yoksa toplama **KAPALI**. **EEA dışı:** izinli.
- `ad_storage` / `ad_user_data` / `ad_personalization` **her zaman reddedilmiş**; reklam kimliği
  (AAID) ve SSAID toplanmaz; kullanıcı kimliği / kullanıcı özelliği yok. Manifest: toplama
  açılışta kapalı, rıza varsayılanları reddedilmiş, otomatik ekran raporu kapalı.
- Karar verilmeden (yaş sorulmadı / UMP sürüyor) olaylar yalnız bellekte (en çok 16, bu oturum);
  izin gelince gönderilir, ret / 13 altıda silinir.

**Olaylar** (başka ad / anahtar gönderilmez; doğum tarihi, yaş bandı, gün, skor değeri,
reklam kimliği ASLA):

| olay | parametreler |
|---|---|
| `tutorial_complete` | — |
| `level_start` | `level_name` (`level_N`), `level` |
| `level_end` | `level_name`, `level`, `success`, `score_bucket` |
| `endless_end` | `score_bucket` |
| `daily_challenge_end` | `success` |
| `daily_reward_claim` | `reward_type` (`free_chest` / `ad_chest` / `ad_dough`) |
| `ad_impression_rewarded` | `placement` (`revive` / `refill` / `daily_chest` / `daily_dough`) |
| `ad_impression_interstitial` | `placement` (`round_finish`) |

`score_bucket`: 0-99 · 100-249 · 250-499 · 500-999 · 1000-2499 · 2500-4999 · 5000-9999 · 10000+.
Bildirim açılışı olayı yok (hatırlatıcı bunu yayımlamıyor). Play "Data safety" formu ve gizlilik
politikası güncellemesi OWNER işi (docs/DATA_SAFETY_INVENTORY.md §3a).

### 5.13 Haftalık Etkinlik (owner kararı 2026-11-05, KİLİTLİ)

Yeni sunucu ve yeni oyun modu yok; mevcut görev ve meydan okuma ilerlemesini haftalık bir hedefe bağlar. Kod: `scripts/game/weekly_event.gd`.

- **Hafta:** görevlerle aynı; pazartesi başlar, pazar biter, yerel takvim. Saat geri alınırsa kayıtlı haftanın gerisine düşmez.
- **Puan:** ayrı sayaç yok, HAFTALIK görev ilerlemesinden türer: birleşme ×1 (en çok 120), tur ×10 (en çok 12), bölüm ×20 (en çok 5). Haftanın farklı günlerinde KAZANILAN meydan okuma ×20 (en çok 7). Üst sınır 480. Paylaşım puan vermez.
- **Rozet:** 100 Bronz, 250 Gümüş, 400 Altın. Alma düğmesi yok, eşik geçilince kazanılır; hafta başına her eşik bir kez. Altın en az 3 meydan okuma ister.
- **Ödül:** YALNIZ kozmetik rozet. Hamur, güç, XP, sandık, yıldız ve satın alma ürünlerine dokunmaz. Profil ömür boyu kazanımı `xN` olarak gösterir; hafta değişiminde silinmez.
- **Giriş:** Ana Sayfa'da SANDIK'ın altında ETKİNLİK madalyonu (`N/400` + halka, görülmemiş rozet sayısı). Onboarding bitmeden gizli.
- **Hafta sonu:** `settle` önce kayıtlı görev haftasının puanını işler, sonra haftayı ilerletir; uygulama kapalıyken hafta geçse de kazanılmış rozet kaybolmaz.
- **Kayıt:** `user://weekly_event.cfg` + `.bak`; oyun kaydından ayrı. Bozuk dosya yedekten onarılır, oyun kaydını etkilemez.
- **§5.13.1 Ay Yeni Yılı Festivali (vc10, owner kararı 2026-12-13 — mevcut görsellerle):** pencere **2027-02-01 – 2027-02-14**
  (yerel takvim; tam iki görev haftası, `Festival` sabitleri tek yer). Bu iki haftada Haftalık Etkinlik festival kılığına girer:
  başlık "AY YENİ YILI", Ana Sayfa madalyonu "FESTİVAL" + kırmızı halka, rozet adları **Kırmızı Fener / Altın Fener / Ejder Feneri**
  (100 / 250 / 400 — eşikler, puan kuralları ve tavan AYNEN), rozet tonları kırmızı-altın. Festival haftasında kazanılan rozetler
  `weekly_event.cfg` içinde ayrıca sayılır (`festival` → `lny2027`, geriye uyumlu) ve Profil'de festival tonuyla `xN` görünür.
  **Ödül yine YALNIZ kozmetik** — Hamur, güç, XP, sandık, yıldız ve satın alma ürünlerine dokunmaz. Yeni sanat yok. Festival bitince
  normal haftalık etkinliğe döner; kazanılan fenerler kalır. Play promosyon içeriği bu etkinliğe bağlanır (Play yazımı, owner onayı).
- **Ulaşılabilirlik (2026-11-05, bot + oyuncu tipi tahmini, insan verisi değil):** yeni oyuncu tek oturumda Bronz; 3 gün 2'şer tur + 2 meydan okuma Gümüş; 5 gün 2'şer tur + 4 meydan okuma tam 400 ile Altın. Kapalı test verisi gelince yeniden bakılır.

## 6. Ses tasarımı

> **Ses dosyaları (M8.5-15 → M8.8-02 production):** merkezi olay tablosu
> `AudioManager.EVENTS` (`scripts/autoload/audio_manager.gd`), dosyalar
> `assets/audio/sfx/<ui|gameplay|powers|rewards>/` — M8.8-02'den itibaren 35
> **owner onaylı production** WAV (Kenney CC0 + Sonniss GDC 2026, offline bir kez
> üretildi; `tools/audio_production_build.py`). Kanonik dokümanlar:
> `docs/audio/AUDIO_SYSTEM.md` (olay haritası), `docs/audio/MERGE_SOUND_FAMILY.md`
> (owner onaylı A merge ailesi), `docs/audio/HAPTIC_MAPPING.md`; kaynaklar
> `assets/audio/CREDITS.md`. `docs/AUDIO_AUDIT.md` / `AUDIO_ASSET_REQUIREMENTS.md`
> tarihsel. Bus yapısı: Master → SFX (HardLimiter) / Music (`default_bus_layout.tres`).
> Tier başına pitch escalation POP katmanında (`TierConfig.merge_pitch`, 0.85 → 1.48,
> kilitli), üstüne tier bandına göre gövde havuzu (T1–3 hafif / T4–6 dolu / T7–8
> büyük), tier ≥ 3 cam parıltısı, tier ≥ 5 çan; tier 8 = bell bloom + müzik kutusu
> notası + kısa parıltı kuyruğu (daha geniş/uzun, daha gürültülü değil).
> Titreşim (owner kararı, M8.5-15; eşleme M8.8-02): `scripts/haptics.gd`, Ayarlar →
> Titreşim; normal merge T1–T3 yok / T4–T5 LIGHT / T6–T7 MEDIUM / T8 SPECIAL —
> `docs/audio/HAPTIC_MAPPING.md`.

- Her tier'ın merge sesi bir öncekinden hafifçe yüksek pitch'te (escalation)
- Combo yapılırsa (kısa süre içinde art arda merge) ekstra "combo" sesi +
  ekranda büyüyen "xN" yazısı
- Danger state (taşmaya yakın): kap kenarında kırmızı titreşen highlight +
  gerilim hissi veren düşük bir drone/tık sesi

> **Arka plan müziği v1 non-goal** — bilinçli olarak eklenmedi, tekrar
> sorulmasına gerek yok. (Music bus'ı yapıda duruyor ama boş.)

> **Not:** combo şu an sadece görsel/işitsel, skora dahil değil. İleride
> combo'ya gerçek bir skor çarpanı eklenirse, `star_thresholds.py`'nin
> "beceriden bağımsız merge sayısı" varsayımı geçersiz kalır — yıldız
> eşikleri o noktada bot ölçümünden yeniden üretilmeli.

## 7. UI / HUD

> **Kalite sprinti (owner 2026-11-03 / 04; kural / ekonomi değişikliği YOK):** nişan çizgisi (yalnız nişan alırken; kesikli,
> düşeceği yere kadar), sessiz çizgi-yaklaşma uyarısı (oturmuş yığın çizgiye 120 px kala şerit ısınır), kaybetme anı (taşmada
> 0,5 sn: board donuk, taşan parçalar kırmızı, sonra devam penceresi), sonsuz YENİ REKOR anı + "henüz rekor yok" durumu, alt
> şeritte hedef hücresi (altın çerçeve + yıldız), combo rozeti tepe ölçeği 1,55×. **Sonsuz rekoru** artık yalnız round sonunda
> değil terk / yeniden başlat / arka planda da kayda iner (XP ve sayaçlar yine round sonunda). Android çizimi 60 FPS ile
> sınırlı (fizik 60 adım/sn).

> **Güncel gezinme (TASK/044):** Ana Sayfa hub'ı (M8.6) — OYNA / Harita /
> Mağaza / Koleksiyon / Günlük / Bonus sandık aynen; üst-sol **profil avatarı**
> (vitrinin ilk parçası, boşsa kanonik Squishy) → **Profil** (§5.8). Ana
> Sayfa'daki ayrı ayarlar butonu kalktı: **Ayarlar = Profil'in dişli çarkı**
> (aynı tek pencere); oyun içi HUD ayarları ve mola aynen. Yeni alt gezinme
> çubuğu YOK. *(TASK/046: Ana Sayfa'ya tek kompakt GÖREVLER girişi — Günlük ile Mağaza
> arasında, GÖREVLER penceresini açar; yeni ekran / alt gezinme YOK, §5.10.)* Aşağıdaki M8
> notu tarihseldir.
> *(Sonra — TASK/057 / 058: küresel alt gezinme kabuğu ANA SAYFA / MAĞAZA / HARİTA / KOLEKSİYON /
> PROFİL beş hub ekranında. **Ana Sayfa V3:** durum satırı ("SV. N" oyuncu seviyesi + unvan + XP ·
> Hamur — dokunma almaz) · logo + maskot (köşelerde GÖREVLER / SANDIK madalyonları) · dokunma
> almayan "SIRADAKİ BÖLÜM N" · tek OYNA (→ Harita) · yan yana kompakt GÜNLÜK | MEYDAN karoları (K10
> TEXT-LIGHT / ICON-FIRST: ikon + tek kelime + sayı / rozet; Ana Sayfa'da açıklayıcı cümle yok).
> Ana Sayfa'daki Mağaza / Koleksiyon madalyonları, Hamur "+", profil avatarı ve Harita'ya giden level
> hapı kısayolları kaldırıldı — o hedefler kabukta. Ayrıntı UI_VISUAL_SYSTEM §27–§29.)*

> **Navigasyon: alt sekme çubuğu (M8).** Ana Sayfa / Harita / Koleksiyon /
> Mağaza. Oyun sırasında ve round sonucu ekranında gizleniyor.
> - **Ana Sayfa**: minimal — hoşgeldin, günlük seri, Hamur/koleksiyon
>   sayacı, "Oyna" butonu (haritaya götürür).
> - **Harita**: mevcut level seçim grid'i (§5.5'teki görsel yol haritası
>   henüz yok).
> - **Koleksiyon**: §5.3'teki albüm. Eski "Geri" butonu kaldırıldı.
> - **Mağaza**: §5.6.
>
> Koleksiyon'a eskiden level seçim ekranındaki bir butondan giriliyordu;
> o buton sekme çubuğuna taşındı.
Referans: owner'ın ürettiği moodboard görseli (skor, para, "next" önizleme,
taşma çizgisi, kap, alt sırada mevcut/gelecek dumpling sırası). Görsel stil
owner'ın kendi asset'leriyle uygulanacak; Claude Code için önemli olan
LAYOUT ve state binding — hangi UI elemanı hangi veriye bağlı.

## 8. Milestone / saat bütçesi (toplam ~20 saat)

| # | Milestone | Süre |
|---|---|---|
| 0 | Ortam doğrulama + proje iskeleti | dahil (M1'e) |
| 1 | Core fizik + merge mantığı (placeholder şekillerle) | 5 sa |
| 2 | Level sistemi (10 level, data-driven) + sonsuz mod | 3 sa |
| 3 | Sandık + rarity + reveal animasyonu | 2.5 sa |
| 4 | Koleksiyon albümü ekranı | 1.5 sa |
| 5 | Currency (Hamur) + günlük giriş/streak | 1.5 sa |
| 6 | Ses tasarımı entegrasyonu | 1.5 sa |
| 7 | Owner asset'lerini entegre etme | 1.5 sa |
| 8 | Polish / bug-fix | 1.5 sa |
| 9 | Android export + signing | 1 sa |
| 10 | Store listing + kapalı test track'e submit | 2 sa |

Her milestone sonunda: kısa playtest checklist + owner onayı beklenir,
bir sonraki milestone'a öyle geçilir.

## 9. Manuel playtest checklist (her milestone sonunda)
- [ ] Oyun crash vermeden açılıyor mu?
- [ ] O milestone'a ait yeni davranış beklendiği gibi çalışıyor mu?
- [ ] Önceki milestone'ların davranışı bozulmadı mı (hızlı regresyon kontrolü)?
- [ ] Mobil ekran oranında (dar/uzun) UI taşması var mı?

## 10. Güçler (consumable power-ups, M8.5-03)

Dört tüketilebilir güç. **Oranlar ve kurallar owner tarafından kilitlendi.**

| güç | ne yapar | hedefli mi |
|---|---|---|
| **Bomba** | Seçilen tek dumpling'i yok eder | evet |
| **Büyütücü** | Seçilen dumpling'i bir üst tier'a çıkarır | evet |
| **Sarsıntı** | Board'a kontrollü impulse uygular, parçalar karışır | hayır |
| **Temizleyici** | Tüm tier 1 ve tier 2 parçaları kaldırır | hayır |

### 10.1 Envanter

- Kayıt başına **başlangıç stoğu: her güçten 1 adet.**
- Bu **tek seferliktir** — her round'da veya her açılışta tekrar verilmez.
  Eski kayıtlar migration'da hediyeyi bir kez alır (`powerup_starter_granted`
  bayrağı tekrarı engeller).
- Stoklar **round'lar arasında kalıcıdır** (`SaveManager.data["powerups"]`).
- Envanter **asla negatife inmez.**

### 10.2 Tüketim kuralı (KRİTİK)

**Butona basmak güç tüketmez. Stok yalnızca efekt gerçekten gerçekleştiği
anda düşer.** Tüketmeyen durumlar:

- hedefleme açıldı, oyuncu vazgeçti (boşluğa dokundu / başka butona bastı)
- hedef geçersiz (Büyütücü ile tier 8 seçilmeye çalışıldı)
- Temizleyici basıldı ama board'da hiç tier 1/2 yok
- Sarsıntı basıldı ama board boş
- stok zaten 0

### 10.3 Puan ve sayaç etkisi

**Güçle yapılan silmeler ve dönüşümler skor, merge sayacı veya bonus-sandık
ilerlemesi ÜRETMEZ.** Yani güçlerle sandık farm'lanamaz.

Tek istisna **hedef takibi**: Büyütücü ile elde edilen tier, level'ın
"Tier X'e ulaş" hedefini karşılar ve tier 8'in normal görsel kutlaması
çalışır. (Skor hedefi olan L8/L10'da skor yine merge ile kazanılmalıdır.)

### 10.4 Hedefleme (Bomba ve Büyütücü)

Ortak, tekrar kullanılabilir bir durum makinesi
(`scripts/game/power_up_controller.gd`):

- hedefleme açıkken **normal sürükle-bırak devre dışı**
- hedefleme açıkken BASILAN dokunuşun tamamı hedeflemenindir (TASK/045.1): güç
  basışta çözülür (ya da iptal olur); aynı parmağın sürüklemesi ve **bırakışı
  bekleyen parçayı düşürmez**, nişanı kaydırmaz; sonraki bağımsız dokunuş —
  sunum penceresinin içinde de — normal düşürür, ikinci bir GÜÇ işlemi üretmez
  (zamanlayıcı yok — dizi o parmağın bırakışında biter)
- geçerli hedefler nabız atarak vurgulanır; **geçersiz hedefler hiç
  vurgulanmaz**
- boş alana dokunmak iptal eder (stok tüketmez)
- başka bir güç butonuna basmak önceki hedeflemeyi temizler;
  **iki güç aynı anda aktif olamaz**
- round bittiyse hiçbir güç silahlanamaz

Geçerli hedef: canlı, board'da ve merge işleminde OLMAYAN dumpling.
Büyütücü için ek koşul: `tier < 8`.

> **Sunum zamanlaması (M8.5-07 Bomba, M8.7-02 Büyütücü):** hedef onaylandığı
> dokunuşta stok düşer ve hedef kilitlenir (başka merge / güç onu göremez);
> etki kısa bir sunum vuruşundan sonra uygulanır — Bomba'da merminin 0.28 s
> uçuşu, Büyütücü'de 0.15 s'lik kilitlenme halkası + yükleme sütunu
> ("anticipation"). Kural değişmedi: iptal ve geçersiz hedef yine stok
> tüketmez; pencere içinde ikinci bir dokunuş ikinci bir işlem üretmez.
> Büyütücü ile elde edilen tier 8, normal T7+T7 merge ile aynı kutlamayı
> (kral parıltısı + özel titreşim) alır — skor yine vermez (§10.3).

### 10.5 Sarsıntı — taşma koruması

Kap yeniden inşa edilmez, duvarlar oynamaz, hiçbir parça teleport edilmez.
Yalnızca canlı gövdelere impulse uygulanır; parçalar birbirine yaklaşırsa
merge **normal çarpışma yolundan** olur — kodda "eşleşenleri bul" mantığı
yoktur.

Güç uygulanırken taşma sayacı sıfırlanır ve **1.2 saniyelik bir koruma
penceresi** açılır. Pencere bitince normal 1.5 sn taşma kuralı aynen döner.
Pencere **stack etmez**: arka arkaya sarsıntı süreyi uzatmaz, aynı süreye
yeniden kurar.

> **Ölçüm (n=24, 15 parçalık oturmuş yığın, 3 sn gözlem):** sarsıntısız
> ortalama **0.00** merge, sarsıntılı **4.88** merge; yığın tepesi ortalama
> 56 px alçalıyor. Yani sarsıntı kaotik değil, gerçekten iş yapıyor.

### 10.6 Refill — henüz YOK

Stok 0 iken butona basmak `refill_requested(type)` sinyali yayar. Bu, ileride
**ödüllü reklam / Hamur ile satın alma / gerçek para Power Pack** akışlarının
bağlanacağı tek noktadır.

> **GÜNCELLENDİ (M8.5-05):** Hamurla satın alma artık BAĞLANDI ve güç
> fiyatları BELİRLENDİ — bkz. §5.7. Bu maddede hâlâ bağlı OLMAYAN iki yol
> kaldı: ödüllü reklam refill (§5.7.3) ve gerçek para Güç Paketi (§5.7.4).
> Sahte reklam yok, sahte satın alma yok, bedava stok yok.
>
> *(Sonra — M8.9-01: ödüllü reklam refill'i Google TEST reklamıyla bağlandı; TASK/060: kota güç başına günde 2,
> §5.7.3. Gerçek para Güç Paketi hâlâ YOK.)*

### 10.7 Görsel durum

> **STATUS (M8.5-08): final power-up art BAĞLANDI.**
> Dört gücün de gerçek ikonu var (`PowerUp.ICON_PATHS`); geçici metin
> işaretleri (`PowerUp.GLYPHS`) UI'dan kalktı, sabit yalnızca son çare
> olarak duruyor. Güç çubuğu butonları owner'ın candy pill asset'lerini
> kullanıyor (normal / seçili / stok-0). Bombanın uçan mermisi ve
> patlaması AYRI asset'ler — `fx_dot` yeniden kullanımı kalktı.
> Güç çubuğu bilerek ekranın en altına sabitlenmedi — alt safe-area ileride
> AdMob banner'ına ayrılacak.
>
> *(Sonra — TASK/060 Gameplay HUD V3: her güç tek candy madalyon (gücün vurgu renginde gövde, büyük owner ikonu,
> stok YALNIZ rakam — "x1" / "×1" yok), dokunma alanı ≥ 84 px; yerleşim ve kurallar aynen. UI_VISUAL_SYSTEM §31.)*

## 11. Devam etme — ödüllü reklamla revive (M8.5-04)

**Owner tarafından kilitlendi.** Taşma (overflow) artık round'u doğrudan
bitirmez; oyuncuya reklam izleyerek devam etme fırsatı sunulur.

Nihai akış:

```
FAIL → Devam #1 → FAIL → Devam #2 → FAIL → KESİN KAYIP
```

### 11.1 Devam hakkı

- **Round başına en fazla 2 devam.** (`GameBoard.MAX_REVIVES_PER_ROUND`)
- Sayaç **round-local**: kayda YAZILMAZ. Yeni round ve "tekrar dene" 0/2 ile
  başlar.
- Devam **Hamur, güç veya skorla ilişkili değildir**. Tek kaynağı ödüllü
  reklamdır.

### 11.2 Hak ne zaman düşer (KRİTİK)

**Yalnızca `grant_revive()` başarılı olduğunda +1.** Bu metodu YALNIZCA
"ödül kazanıldı" callback'i çağırabilir.

> **INVARIANT: "reklam kapandı" callback'i devam DEĞİLDİR.** Reklam ödülsüz
> de kapanabilir; devam hakkını yalnızca *reward earned* verir.

Hak TÜKETMEYEN durumlar:

- devam penceresinin açılması
- "DEVAM ET" (ödüllü CTA) butonuna basılması
- reklamın yüklenememesi / gösterilememesi
- reklamın kapatılması ama ödülün kazanılmaması
- oyuncunun "Bitir" demesi

Bu ayrım gelecekte reklam hatalarında kritik: yüklenmeyen bir reklam
oyuncunun hakkını yakmamalı.

### 11.3 Fail-pending: teklif açıkken ne olmaz

Grace dolduğunda ve hak varsa **`round_finished` YAYILMAZ.** Dolayısıyla
teklif açıkken şunların HİÇBİRİ çalışmaz:

- teselli ödülü / sandık
- round merge muhasebesi (`SaveManager.add_merges`)
- sonuç ekranı
- endless rekor kaydı

Ayrıca oyun tamamen durur: yeni drop yok, nişan/sürükleme kapalı, güç
butonları `disabled`, açık hedefleme iptal, taşma sayacı ilerlemiyor, combo
penceresi duruyor. Canlı `RigidBody2D` parçalar `FREEZE_MODE_STATIC` ile
dondurulur; hız ve açısal hız saklanıp devam edilince geri verilir. Reklam
ekranı 20–40 sn açık kalsa bile board arka planda oynamaz.

`round_finished(false)` **tam bir kez**, yalnızca şu iki durumda yayılır:
oyuncu devam istemedi, ya da devam hakkı kalmadı.

### 11.4 Devam edilince board'a ne olur

1. **Taşma temizliği.** Üst kenarı taşma çizgisinin **120 px altına** kadar
   uzanan, yerleşmiş (`has_landed`) ve merge işleminde olmayan parçalar kısa
   bir pop efektiyle kaldırılır. Board'un geri kalanı korunur — **tüm board
   temizlenmez.**
   - 120 px = oyun alanı yüksekliğinin (400) %30'u. Ölçüm ve elenen
     alternatifler `GameBoard.REVIVE_RESCUE_DEPTH` yorumunda.
   - Kaldırılan parçalar **skor, merge sayacı ve bonus sandık ilerlemesi
     ÜRETMEZ** (§10.3'teki kuralın aynısı) ve güç envanteriyle ilgisizdir.
     Kurtarma temizliği Bomba/Temizleyici kullanımı SAYILMAZ.
2. **Taşma sıfırlanır**: sayaç, danger durumu ve fail-pending temizlenir.
3. **1.5 saniyelik koruma penceresi** açılır; bu süre boyunca taşma
   birikmez. **STACK ETMEZ.** Bitince normal 1.5 sn `OVERFLOW_GRACE` kuralı
   aynen geri döner.
4. **Fizik ve girdi geri gelir**; güç çubuğu tekrar açılır, stoklar kaldığı
   yerden devam eder.

> **Ölçüm (level 10, rastgele oynayan bot, n=10):** devam olmadan bir round
> medyan **34 sn**. Devam sonrası median **12 sn** daha oynanıyor ve board'un
> %42'si kalkıyor — yani devam gerçek bir ikinci şans, ama round'u yeniden
> başlatmıyor.

### 11.5 Kazanma ve sonsuz mod

Devam kullanıldıktan sonra level kazanılırsa **normal kazanma**: normal
yıldız, normal sandık, normal merge ödülleri. **Devam cezası YOK** — tek
istisna (owner kararı 2026-11-01, seçenek b, §5.1): skor hedefi ≥ 2★ eşiği
olan level'larda (bugün 12 level) devamlı kazanma **2★**, 3★ devamsız kazanma
ister. Tier-only level'larda yıldız devamdan etkilenmez.

Sonsuz modda revive aynen çalışır (kodda `is_endless` dalı yoktur); rekor
kaydı yine tek `round_finished` sinyaline bağlı olduğu için mevcut endless
kuralları değişmez.

### 11.6 Durum: gerçek reklam BEKLİYOR

> *(Tarihsel başlık ve not — sonra, M8.9-01: ödüllü devam Google TEST reklamıyla bağlandı (MonetizationManager →
> `Main.grant_revive`); gerçek üretim reklam kimlikleri ayrı release işi. Devam kuralları ve sayıları DEĞİŞMEDİ.)*
>
> **STATUS: revive foundation complete / real rewarded ad pending.**
>
> AdMob SDK **kurulmadı.** "DEVAM ET" butonu yalnızca
> `rewarded_revive_requested` sinyalini yayar; sağlayıcı bağlanana kadar
> pencerede "Ödüllü reklam henüz bağlı değil." yazar ve teklif açık kalır.
> **Sahte reklam ve otomatik bedava devam YOKTUR.**
>
> Sağlayıcı `main.gd` üzerinden bağlanacak (`set_rewarded_provider`); beklenen
> akış: `rewarded_revive_requested` → rewarded ad göster → *reward earned* →
> `Main.grant_revive()`. Ödül gelmezse `Main.notify_rewarded_unavailable()`.
>
> Devam penceresinin **final art'ı YOK**: mevcut kawaii UI temasının panel ve
> buton stilini kullanıyor, kendi asset'i yok.

---

## 12. Geçiş (interstitial) reklamı, banner yüzeyleri ve onboarding dikişi (M8.9-02, owner kararı)

> **STATUS:** test reklamıyla bağlı, deterministik testli; A36 cihaz kapısı
> GEÇTİ (M8.9-02.2). M9-01: UMP sarmalayıcı boşluğu kodda kapandı; üretim
> engelleri (kitle/COPPA kararı, gerçek kimlikler, paket kimliği, upload
> anahtarı, gizlilik politikası) açık — docs/ANDROID_RELEASE_CHECKLIST.md.
> Bu bölümdeki kilitli kurallar M9-01'de DEĞİŞMEDİ.

### 12.1 Banner yüzeyleri (KİLİTLİ)
GÖSTER: Ana Sayfa, Harita, Mağaza, Koleksiyon, oyun ekranı. *(TASK/044: yeni
**Profil** ekranı banner yüzeyi DEĞİL — listeye eklemek owner kararı ister;
Profil'de ve üstünde açılan Ayarlar'da banner gizli, yuva korunur. TASK/045: Profil'in
Başarımlar / Unvanlar pencereleri de banner'sız; sonuç ekranının XP şeridi yeni yüzey
değil. TASK/046: GÖREVLER penceresi yeni yüzey DEĞİL — Ana Sayfa'nın mevcut banner'ı aynen,
pencere yuvanın üstüne oturur; sonuç ekranının görev rozeti de yeni yüzey değil.)* GİZLE: sonuç ekranı,
tam ekran reklam anları, onboarding tamamlanmamış (yuva da yok). Banner gerçek
ayrılmış alandır (yuva): oyun kabı, güç butonları, nişan/bırakma kontrolleri,
Harita düğümleri ve OYNA plakasının üstüne ASLA binmez. Oyun: **fizik, kap
ölçüleri, FLOOR_Y, taşma çizgisi, yarıçaplar, güç davranışı DEĞİŞMEZ** —
yalnız kamera/yerleşim (16:9'da kompakt aralıklar + kap ölçeği −%10; A36'da
L1–L3 değişmez, L4+ ≤ −%6). Harita: dünya yuvanın üstünde biter (16:9'da zemin
dikeyde ≤ %4 sıkıştırılır, düğümler aynı dönüşümle).

### 12.2 Geçiş reklamı politikası (KİLİTLİ)
- **Uygunluk (TASK/052 owner brifi, 2026-10-04 — önce 900 sn, round şartı yoktu):**
  önceki gerçek geçiş gösteriminden (SDK "gösterildi") bu yana **en az 2
  KESİNLEŞEN NORMAL round** (sabit level / Sonsuz; meydan okuma, tutorial ve
  tutorial'dan doğan round SAYILMAZ; oturumun ilk geçişi için de) **VE en az
  300 saniye AKTİF ön plan süresi**. Sayılar tek yerde:
  `AdPolicy.FORCED_INTERSTITIAL_MIN_ROUNDS = 2` /
  `AdPolicy.FORCED_INTERSTITIAL_MIN_INTERVAL_SEC = 300` — **bu değerlerin altına
  inilmez**, uzak yapılandırma yok. Aktif süre sayılmaz: arka plan / ekran
  kapalı, UMP formu, ödüllü ya da geçiş reklamı ekranda, onboarding
  tamamlanmamış, reklamsız yaş bandı. Oyun içi normal pencereler sayılır.
- **İlk gün yok (vc12, owner 2026-12-24):** tutorial'ın bitirildiği takvim gününde geçiş reklamı hiç gösterilmez
  (`Onboarding.is_first_day()`, Main'in tek çağrı noktası); sayaçlar işler. Banner ve oyuncunun seçtiği ödüllü
  reklamlar aynen. Sıklık değerleri değişmedi. Bedeli: yeni oyuncu başına ilk günün birkaç gösterimi.
- **Gösterim yeri — yalnız doğal mola:** round KESİN bitti + devam kararları
  tamamlandı + sonuç ekranından ÖNCE. Aktif oyunun ortasında, devam teklifinde,
  ödüllü reklamda, sandık reveal'inde, UMP formunda, tutorial'da ASLA.
  **Mola round'a aittir (TASK/048):** sonuç gecikmesi (RESULT_DELAY) içinde round
  değiştirilirse (yeniden başlatma / Ana Menüye Dön / yeni level / Sonsuz / meydan
  okuma) o round'un geçiş reklamı ve sonucu DÜŞER — yeni durumun üstünde açılmaz;
  round'un kesinleşen ilerlemesi geçerli kalır, uygunluk korunur.
- **Hazır değilse sonuç HEMEN açılır**; sonuç asla reklam yüklemesi ya da
  bekleme için bekletilmez; uygunluk korunur, sonraki molada denenir.
- **Sayaç sıfırlama:** aktif süre VE round sayacı gerçek tam ekran gösterim
  başlayınca (SDK "gösterildi" — mola kurtarmasından sonra geç gelen dahil, bir
  kez; gösterim sayılır) ve "gösterildi"si gelmemiş reklamın kapanışında (SDK
  kapanışı ya da örtülme kanıtlı mola kurtarması; gösterim SAYILMAZ — art arda
  zorunlu geçiş olmasın) sıfırlanır; uygunluk, yükleme / gösterim hatası, hazır
  olmayan mola, "gösterilmedi" kurtarması sıfırlamaz.
- **Gelir odaklı ilk varsayılan (owner brifi):** 2 round + 300 sn geri alınabilir
  bir başlangıç ayarıdır (tek sabit çifti, önceki 900 sn); elde tutma etkisi
  kapalı / açık testte Play Console + AdMob raporlarıyla değerlendirilir
  (ADS_SYSTEM §18.5). Bu değerlerin altına inilmez.
- **Mola her zaman biter (TASK/052):** SDK kapanış / gösterim hatası geri
  çağrısı gelmezse uygulama KENDİ molasını yalnız örtülmediğine dair kanıtla
  bitirir (gerçek öne dönüşten 3 sn sonra — Android'de onResume'un odağı; Godot
  Vulkan'ın onStart'taki RESUMED'ı, reklam hâlâ üstteyken, öne dönüş sayılmaz;
  hiç örtülmeden 5 sn — ödüllüde SDK "gösterildi" dedikten sonra süreye bağlı
  bitirme yok, yalnız yeni dokunuş kanıtı; öne dönüş kaybolduysa yeni bir
  dokunuştan 5 sn sonra; uygulama örtülüyken süreye bağlı bitirme yok).
  Sonuç tam bir kez açılır; ödül asla bu yolla verilmez (yalnız SDK "ödül
  kazanıldı"); SDK reklamı uygulama tarafından kapatılmaz.
- **Bekleme:** `FULLSCREEN_AD_COOLDOWN_SEC = 60` aktif saniye — herhangi bir
  tam ekran reklam (ödüllü ya da geçiş) kapanışından sonra geçiş reklamı
  bastırılır; art arda iki tam ekran reklam yok. Ödüllü ile geçiş aynı anda
  olamaz (tek tam ekran reklam).
- Test birimi Google'ın resmi interstitial test kimliği; gerçek kimlik YOK.

### 12.4 Nazik Reklamları Kaldır önerisi (owner kararı 2026-10-28)
Oyuncunun o günkü **3. gerçek geçiş reklamından** (SDK "gösterildi"; `AdPolicy.REMOVE_ADS_NUDGE_AFTER_INTERSTITIALS`)
sonra, bir sonraki **sakin kabuk anında** (oyun / sonuç / tutorial / başka pencere / tam ekran reklam yok) küçük,
kapatılabilir bir kart: Reklamları Kaldır + Reklamsız + Hamur, Play fiyatıyla. **Günde en çok 1**
(`REMOVE_ADS_NUDGE_PER_DAY`), reklamsız sahibine asla, **geri sayım / "son şans" yok**, yalnız ücretli mağaza açıkken.
Ürüne dokunmak Mağaza'nın AYNI onay penceresini açar (onaysız satın alma yok). Kayıt: `remove_ads_nudge`
{day_key, interstitials, offered_day}.

### 12.3 Onboarding dikişi ve ilk gün kuralı (M8.10 — UYGULANDI)
Kayıt alanları `onboarding_completed` + `onboarding_completed_day`: yeni kayıt
**false / ""**, eski kayıt ilerleme kanıtıyla (level > 1 / yıldız / merge /
sonsuz rekoru / açılmış skin) **true**, tamamlanma günü **UYDURULMAZ** (boş
kalır = yerleşik oyuncu, bastırma yok).

`onboarding_completed == false` iken: banner yok (tam düzen), geçiş reklamı
yok (saat durur), **UMP/rıza akışı hiç başlamaz** (tutorial'ın üstüne form
gelmesin; rıza şartı kaldırılmadı, yalnız ertelendi — ilk reklam talebinden
ÖNCE mutlaka çalışır), otomatik günlük pencere ve Mağaza günlük kartı yok,
Ana Sayfa GÜNLÜK karosu (TASK/058; önce madalyon) pencere açmaz, **günlük giriş ödülü işlemi
çalışmaz (kayıt mutasyonu yok)**, ödüllü devam/refill sunumu yok.

Tutorial bitince (ya da ATLA ile) **tek transaction**:
`onboarding_completed = true` + `onboarding_completed_day = <yerel gün>`
(+ `last_seen_day_key` ileriye). Ardından
`MonetizationManager.set_onboarding_completed(true)` — ama **tutorial'dan
doğan Level 1 round'unun ORTASINDA DEĞİL**: banner yuvası o anda açılıp kabı
yeniden yerleştirmez, monetizasyon bir sonraki güvenli geçişte (kabuk ekranı
ya da yeni round) açılır. Bu erteleme GEÇİCİ bir sunum bayrağıdır, kayda
yazılmaz.

**vc12 — İLK 3 LEVEL KESİNTİSİZ (owner kararı 2026-12-22):** nötr yaş ekranı (ve ardından gelen UMP formu),
otomatik günlük pencere, bildirim izni ve değerlendirme istemi Level 3 bitmeden KENDİLİĞİNDEN açılmaz
(`Onboarding.first_levels_done()`). Yaş bilinmediği için o ana kadar reklam, banner ve analitik gönderimi de yoktur.
Oyuncu günlük ödüllere kendisi dokunursa önce yaş sorulur, cevaptan sonra istediği pencere açılır. **Sonucu:** Level 3'e
varmadan bırakan oyuncu Firebase'de görünmez — geri dönüş oranı vc11 ile doğrudan karşılaştırılamaz.

**vc10 — İLK GÜN KURALI KALDIRILDI (owner kararı 2026-12-13):** günlük ödül
sistemi onboarding biter bitmez açılır; tutorial günü de giriş ödülü, seri,
otomatik pencere (ilk güvenli kabukta; yaş ekranı ve diğer pencereler önce),
sandıklar ve +150 vardır. Gerekçe: yeni oyuncu 1. gün hiçbir günlük ödül
görmüyordu (13 Ara değerlendirmesi: 7 gün aktif çok düşük). Kapı yine
`Onboarding.daily_rewards_unlocked()`; tamamlanma günü efektif günden ilerideyse
(gelecek tarihli kayıt) kapalı kalır. Aşağıdaki eski kural yalnız tarihçedir.

~~İlk gün kuralı (owner kararı, M8.10):~~ tutorial'ın bitirildiği takvim
gününde GÜNLÜK ÖDÜL SİSTEMİNİN TAMAMI kapalıdır — +15 giriş ödülü yok, seri
ilerlemez, otomatik pencere açılmaz, ücretsiz/reklamlı sandık ve reklamlı
+150 yok, Mağaza bölümü gizli, Ana Sayfa GÜNLÜK karosu (TASK/058; önce madalyon) görünür ama
PASİF — kilit pictosu + "YARIN" (K10; önce "Yarın açılır"), rozet göstermez ve açmaz (sessiz ölü giriş değil).
Kaçırılan ödül SONRADAN telafi edilmez. Ertesi yerel günde sistem sıfırdan
başlar: seri 1. gün, +15, tek otomatik pencere, tam kotalar. Tek yetkili
kapı `Onboarding.daily_rewards_unlocked()`; kontrol modeldedir, UI'da değil.
**Monetizasyonun açılması ≠ günlük ödüllerin açılması** — aynı gün reklamlar
çalışabilir, günlük sistem ertesi güne kadar kapalı kalır.
**A36 cihaz kapısı GEÇTİ (M8.10.1, 2026-09-22):** gerçek dokunuşla ilk
açılış, gerçek T1+T1 → T2 merge'i, aynı gün bastırması, ertesi gün
aktivasyonu, round ortasında banner/UMP yok, güvenli kabuk geçişinde
aktivasyon; owner görsel kontrolü PASS (5/5).
Ayrıntı: [docs/TUTORIAL_SYSTEM.md](docs/TUTORIAL_SYSTEM.md) §12.1.
