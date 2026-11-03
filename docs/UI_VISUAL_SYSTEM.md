# UI_VISUAL_SYSTEM.md — Squishy Merge production UI sistemi

**Durum:** M8.6-01 ile kuruldu, **kaynak dokümandır** — M8.6-02+ ekran işleri buna uyar.
**Kod kaynağı:** `scripts/ui/ui_tokens.gd` (sayılar) → `tools/make_ui_theme.gd`
(`assets/visual/ui_theme.tres` üretir) → `scripts/ui/ui_kit.gd` (bileşenler).
**Asset kaynağı:** `tools/make_ui_core.py` → `assets/visual/ui/core/**` +
`scripts/ui/ui_core_assets.gd` (üretilir, elle düzenlenmez).
**Galeri:** `tools/ui_system_gallery.tscn` (dev-only, 5 sayfa).
**Test:** `tools/ui_foundation_test.tscn` (164 kontrol), `tools/gameplay_shell_test.tscn` (147, §13), `tools/home_ui_test.tscn` (207, §14), `tools/map_ui_test.tscn` (127, §15), `tools/shop_ui_test.tscn` (212, §16), `tools/collection_ui_test.tscn` (164, §17), `tools/secondary_modal_ui_test.tscn` (102, §19), `tools/result_ui_test.tscn` (226, §20), `tools/revive_refill_ui_test.tscn` (266, §21), `tools/ui_system_v3_test.tscn` + `tools/global_nav_shell_test.tscn` (§27, TASK/057 — dalda).

Çakışma kuralı: owner'ın son talimatı > GAME_DESIGN.md > bu doküman > kod.
Bir sayı burada ve `ui_tokens.gd`'de farklıysa **doküman güncellenir, token
kazanır** (token tema üretimine girer, doküman girmez).

---

## 1. Formül (kilitli)

**LayerLab = YAPI, Squishy Merge = KİMLİK.**

| Katman | Kim veriyor | Ne |
|---|---|---|
| Yapı | LayerLab "GUI Pro – Casual Game" (beyaz, 9-slice) | panel/popup gövdesi, kart, liste satırı, buton geometrisi, kaynak pill'i, etiket/rozet gövdeleri, ilerleme rayı, anahtar, generic beyaz picto ikonlar |
| Kimlik | Owner sanatı (`assets/visual/`) | dumpling'ler, skin önizlemeleri, güç ikonları, Hamur, sandık, taç/yıldız/bayrak, kanatlı-kalp tepelik, candy-night zemin, gloss/candy hissi, VFX |
| Ses/ton | Palet + tipografi (§2, §3) | beyaz gövdeler `modulate` ile boyanır; kitte hiçbir renk kullanılmaz |

LayerLab bir temeldir, oyunun kimliği değildir. Bir bileşen "başka bir
paketten gelmiş", "fantezi RPG", "masaüstü", "web dashboard" ya da "ucuz neon
şablon" gibi okunuyorsa reddedilir.

---

## 2. Palet (`UiTokens`)

Tonlar owner asset'lerinden ölçüldü; `UiPalette` (M8.5 kabuğu) ile aynı sayılar.

| Rol | Token | Hex | Kullanım |
|---|---|---|---|
| Dünya | `WORLD_INDIGO` / `WORLD_INDIGO_MID` | `#0d153f` / `#2d2a6c` | zemin, karartma |
| Koyu plaka | `NAVY_PURPLE` / `NAVY_PURPLE_DEEP` | `#2a1f5c` / `#1a1440` | PanelBase, ResourcePill, PanelDark, ilerleme rayı |
| İkincil yüzey | `PLUM` | `#453885` | PanelPurple (HUD plakaları) |
| İçerik yüzeyi | `CREAM` / `CREAM_DEEP` | `#fcf7ec` / `#f1e9dc` | kart, modal, liste satırı |
| Lavanta | `LAVENDER` / `LAVENDER_SURFACE` | `#c694fa` / `#dccbe8` | ikon butonu, ikon kuyusu / ikincil buton |
| Gameplay HUD | `LAVENDER_DEEP` / `LAVENDER_LIGHT` / `TRAY_CREAM` / `GLASS_BLUE` / `GLASS_MUTED` | `#8b72dc` / `#ece3fb` / `#f3e9f9` / `#bfe6ff` / `#d9d4e8` | HUD v3 gövde / açık halka / güç tepsisi / madalyon cam disk / pasif disk (hud_target'tan ölçüldü) |
| Birincil CTA | `CYAN` / `CYAN_DEEP` / `CYAN_MUTED` | `#5eddf9` / `#2f8fd0` / `#8fbfd2` | ButtonPrimary, ButtonCTA, SectionTag; `CYAN_MUTED` = Mağaza "Hamur yetmiyor" SATIN AL'i (ButtonBuyLocked — dokunulabilir, pasif DISABLED'dan ayrık) |
| Satın alma / pozitif | `MINT` / `MINT_DEEP` | `#6ddc8b` / `#2f9e57` | ButtonPurchase, EquippedBadge, ilerleme dolgusu, anahtar açık |
| Vurgu | `PINK` / `PINK_DEEP` | `#f06aa8` / `#c94a86` | HeaderRibbon, ButtonRoundIcon (kapat), NewBadge, ButtonDanger |
| Premium | `GOLD` / `GOLD_BRIGHT` / `GOLD_DEEP` | `#ffd166` / `#fee85f` / `#b8731f` | **yalnız** Legendary, ödül anları, Badge (stok/level), fiyat metni (deep) |
| Pasif | `DISABLED` / `DISABLED_DEEP` | `#a19dba` / `#5c5878` | pasif buton gövdesi (açık, üstündeki koyu yazı ~4.8:1), LockBadge / LabelDisabled |
| Metin (krem üstü) | `TEXT_PRIMARY` / `TEXT_SECONDARY` / `TEXT_TERTIARY` | `#5c2952` / `#7a4a69` / `#a07f95` | başlık / gövde / not |
| Metin (koyu üstü) | `TEXT_ON_DARK` / `TEXT_ON_DARK_MUTED` | beyaz / beyaz %62 | HUD, kurdele |
| Metin (vurgu üstü) | `TEXT_ON_ACCENT` | `#0f2e4d` | cyan/nane/altın buton ve etiket yazısı |
| Fiyat / pozitif / uyarı | `TEXT_PRICE` / `TEXT_POSITIVE` / `TEXT_WARNING` | `#b8731f` / `#2f9e57` / `#d4762b` | LabelPrice / LabelPositive / LabelWarning |
| Rarity | `RARITY_COMMON/RARE/EPIC/LEGENDARY` | `#9aa0a6` / `#4c9be8` / `#a55cd6` / `#f0a92e` | `SkinData.rarity_color` ile aynı (testle kilitli) |

**Altın kuralı:** her şeyi altına boyama. Altın = Legendary, sandık/ödül anı,
level/stok rozeti, fiyat rakamı. Birincil CTA **cyan**, satın alma **nane**.

Gölge: `SHADOW_SOFT` (4 px, α .22) / `SHADOW_NORMAL` (8, .35) / `SHADOW_ELEVATED`
(16, .45) — StyleBoxFlat çizimlerinde; 9-slice gövdeler gölgeyi dokudan taşır.
Parıltı: `GLOW_SUBTLE` (pembe α .35, pencere) / `GLOW_PREMIUM` (altın α .6,
Legendary ödül).

---

## 3. Tipografi (değişmedi — M8.5-09)

| Rol | Font | Boyut | Variation (krem / koyu) |
|---|---|---|---|
| Display | Baloo 2 ExtraBold | 42 | `LabelDisplay` / `LabelDisplayOnDark` |
| Title | Baloo 2 ExtraBold | 32 | `LabelTitle` / `LabelTitleOnDark` |
| Section | Baloo 2 Bold | 24 | `LabelSection` / `LabelSectionOnDark` |
| Section (vurgu üstü) | Baloo 2 Bold | 20 | `LabelSectionOnAccent` (SectionTag içi) |
| Stat | Nunito Bold | 20 / 22 | `LabelStat` / `LabelStatOnDark` (gölgeli) |
| Body | Nunito SemiBold | 19 | `LabelBody` / `LabelBodyOnDark` |
| Caption | Nunito SemiBold | 15 | `LabelCaption` / `LabelCaptionOnDark` |
| Price | Nunito Bold | 21 | `LabelPrice` (koyu altın) |
| Positive / Warning | Nunito Bold | 18 | `LabelPositive` / `LabelWarning` |
| Disabled | Nunito SemiBold | 18 | `LabelDisabled` |
| Badge | Baloo 2 Bold | 16 / 14 | `LabelBadge` / `LabelBadgeOnDark` |
| HUD skor / HUD başlık | Nunito Bold | 30 / 13 / 13 | `LabelHudScore` (gölgeli) / `LabelHudCaption` (beyaz %62) / `LabelHudCaptionDark` (krem üstü ikincil erik) — M8.6-02 |
| Buton | Baloo 2 Bold | 22 | ButtonPrimary/Secondary/Purchase/Danger |
| Kahraman CTA | Baloo 2 ExtraBold | 28 | ButtonCTA |

Kural: **başlık ve CTA Baloo, veri ve gövde Nunito.** M8.5 rolleri (`Display`,
`ScreenTitle`, `Stat`, `HudPrimary`, `SecondaryButton`, `TabButton` …) temada
aynen duruyor; production ekranlar onları kullanmaya devam ediyor.

---

## 4. Boşluk ve ölçü

| Token | Değer |
|---|---|
| `SPACE_XS/SM/MD/LG/XL` | 4 / 8 / 12 / 20 / 32 |
| `RADIUS_SMALL/MEDIUM/LARGE` | 12 / 20 / 28 (StyleBoxFlat için; 9-slice kendi köşesini taşır) |
| `HEIGHT_COMPACT/NORMAL/LARGE/HERO` | 44 / 56 / 72 / 88 — Button01 gövdesi sırasıyla 44 / 58 / 72 / 88 px sabit yükseklik |
| `TOUCH_MIN` | 48 (ikon butonu ≥ 56 önerilir) |
| `ICON_SMALL/MEDIUM/LARGE/HERO` | 24 / 32 / 48 / 72 |

Tasarım tuvali 720 px genişlik (`canvas_items` + `expand`); 540×960 aynı
kompozisyonun 0.75'i, 1080×2340 ise 720×1560'ın 1.5'i. Tüm dokular 720 tuvali
için önceden ölçeklendi (§8).

---

## 5. Panel rolleri

| Variation | Gövde | Renk | Rol |
|---|---|---|---|
| `PanelBase` | `panel_round` | lacivert α .94 | koyu dünyada sade plaka (ayar satırı, liste zemini) |
| `PanelPurple` | `panel_bevel` (+ `UiKit.plate` üst ışığı) | erik | HUD skor/hedef plakası |
| `PanelDark` | `panel_bevel` | koyu lacivert | HUD ikincil plaka, alt sekme zemini adayı |
| `PanelCream` | `popup_body` | krem | geniş içerik yüzeyi (ödül bloğu) |
| `PanelModal` | `popup_body` | krem, üst 56 px boş | pencere gövdesi — `UiKit.modal_frame` kurdele + kapat + parıltı ekler |
| `PanelCard` | `card_large` | krem | mağaza/koleksiyon kartı |
| `PanelElevated` | `card_bevel` | krem | küçük yükseltilmiş kart ("Sıradaki") |
| `PanelListRow` | `list_row` | `CREAM_DEEP` opak | sahip olunan skin satırı, ayar satırı — kartla aynı vanilya ailesi, bir ton geri (alfa ile gri kaçmaz) |
| `PanelHud` | `panel_bevel` (+ `UiKit.plate` üst ışığı) | erik, dar dikey pay (4/10) | gameplay skor / hedef plakası (M8.6-02) |
| `PanelStrip` | `panel_bevel` (+ üst ışık) | erik α .94 | evrim şeridi rafı (M8.6-02) |
| `PanelHudScore` / `PanelTray` / `PanelHudFrame` / `PanelHudCard` | `label_round` ×4 | `LAVENDER_DEEP` / `TRAY_CREAM` / `LAVENDER_DEEP` / krem | HUD v3: skor kapsülü, güç tepsisi, kart çerçevesi, kart gövdesi (§13.3) |
| `PanelMapPlaque` | `badge_round` | krem | Harita düğüm plakası (OYNA / Rekor N / Level 10'u bitir) — §15.2 *(TASK/059'dan beri, main: kilit + "10'U BİTİR", "Rekor bekliyor" yok — §30.2)* |
| `PanelShopCard` / `PanelShopCardPower` / `PanelShopCardOwned` | `card_bevel_soft` | krem / `TRAY_CREAM` / `CREAM_DEEP` | Mağaza ürün kartı gövdesi (satılık skin / güç — gameplay güç tepsisinin tonu / sahip olunan skin, bir ton geri) — §16.2, §16.3 |
| `PanelShopSection` | `title_oval` | `LAVENDER_DEEP` | Mağaza bölüm plakası (GÜÇLER / SKİNLER) — `UiKit.section_header`, §16.1 |
| `PanelShopToast` | `title_oval` | pembe (başarıda `MINT` + lacivert yazı override) | Mağaza geri bildirim plakası — §16.4 |
| `PanelCollectionCard` / `PanelCollectionCardLocked` | `card_bevel_soft` | krem / buzlu lavanta-krem (`CREAM_DEEP`→`LAVENDER_SURFACE` %38) | Koleksiyon galeri kartı gövdesi (sahip olunan / kilitli) — `CollectionSkinCard`, §17.3 |

Owner'ın candy paneli (`panel_candy` + kanatlı-kalp tepelik) kimlik katmanıdır:
pencerelerde `modal_frame` iskeletinin **üstüne** tepelik olarak eklenir ya da
iskeletin yerine kullanılır — kitin düz krem gövdesi tek başına kimlik taşımaz.

---

## 6. Buton hiyerarşisi

| Variation | Gövde | Renk / yazı | Ne zaman |
|---|---|---|---|
| `ButtonCTA` | `btn_cta` (88) | cyan / lacivert Baloo EB 28 | ekranda **bir** kahraman eylem: OYNA, DEVAM ET, HARİKA. `UiKit.cta(title, subtitle, icon)` iki satır + picto |
| `ButtonPrimary` | `btn_normal` (58) | cyan / lacivert | kart/satır birincil eylemi (skin SATIN AL, Haritaya Git) |
| `ButtonPurchase` | `btn_normal` | nane / lacivert | Hamur harcayan satın alma, ödül alma |
| `ButtonSecondary` | `btn_normal` | lavanta yüzey / erik | Kapat, Bitir, Vazgeç |
| `ButtonDanger` | `btn_normal` | pembe / beyaz | geri alınamaz (sıfırla, sil) — nadir |
| `ButtonIcon` | `btn_square` | lavanta / beyaz picto | ayarlar, geri, ses |
| `ButtonRoundIcon` | `btn_circle` | pembe / beyaz picto | pencere kapat |
| `ButtonResourceAdd` | `resource_btn` | nane | pill'deki "+" (mağaza kısayolu) |
| `PowerSlot` / `PowerSlotArmed` / `PowerSlotEmpty` | `btn_circle` (80×84 madalyon) | krem / cyan / açık lavanta | gameplay güç slotu — `UiKit.power_slot`, §13.4 |
| `ButtonHud` / `ButtonHudExit` | `btn_square` (56) | `LAVENDER_DEEP` / pembe, picto 34 | gameplay köşe butonları — `UiKit.hud_icon_button`, §13.3 |
| `ButtonFeature` / `ButtonFeatureLocked` | `btn_circle` (96×100 madalyon) | krem / açık lavanta | Ana Sayfa hub madalyonu — `HomeFeatureButton`, §14.2 |
| `ButtonHomeIcon` | `frame_round20` (56, düz plaka = alt dudak) | koyu lavanta | Home "oturmuş" ikon butonu — `UiKit.home_icon_button`, §14.5 |
| `ButtonHomePill` | `label_round` | `LAVENDER_DEEP` | Home level pill'i (altın taç rozeti + SIRADAKİ / Level N) — §14.1 |
| `ButtonHomeAdd` | `btn_circle_flat` (48) | nane | Home pill'inin yuvarlak "+" (koyu nane taban + gloss + picto) — `UiKit.home_pill` |
| `ButtonMapNode` / `ButtonMapNodeLocked` / `ButtonMapEndless` | `btn_circle` (72–116 madalyon) | cyan / açık lavanta / altın | Harita yolculuk düğümü — `MapLevelNode`, §15.2 |
| `ButtonBuyLocked` | `btn_normal` (58; mağazada 64'e gerilir) | soluk cyan `CYAN_MUTED` / lacivert-mor `NAVY_PURPLE` yazı | Mağaza "Hamur yetmiyor" SATIN AL'i — hâlâ satın alma butonu okunur, `disabled` DEĞİL, dokununca geri bildirim (`UiKit.candy_button` + `set_candy_button_variation`), §16.4 |
| *(kaydırılabilir candy buton)* | `UiKit.candy_button` + `make_candy_button_scrollable` (**`MOUSE_FILTER_PASS`**) | — | Mağaza SATIN AL (06.3): basış ScrollContainer'a da ulaşır, butondan başlayan sürükleme kaydırır; kart `NOTIFICATION_SCROLL_BEGIN`'de `release_candy_button` (yazı dudağı + 0.94) — Koleksiyon kartı deseni, §16 |
| *(Koleksiyon kartı)* | `CollectionSkinCard` = stilsiz `Button` (StyleBoxEmpty, **`MOUSE_FILTER_PASS`**) + çocuk katmanlar | — | galeri kartının tamamı dokunma hedefi; PASS: olay ScrollContainer'a da ulaşır (STOP olsa parmak kartın üstündeyken kaydırma hiç başlamazdı); kaydırma başlayınca BaseButton basışı iptal eder (`NOTIFICATION_SCROLL_BEGIN`) ve kart `UiMotion.release` ile 0.94'ten döner, §17.3 |

Durumlar (hepsi temada): **normal**, **hover** (%6 açık), **pressed** (%12
koyu + içerik 3 px aşağı), **disabled** (açık lavanta-gri gövde `#a19dba` +
koyu yazı/ikon `TEXT_DISABLED #33304d`, ≈ 4.8:1 — testle kilitli; cyan/nane
ile karışmaz).

**Dikey hizalama (ölçüldü):** Baloo 2'nin büyük harf mürekkebi Godot'un
satır kutusu merkezinin üstüne düşer ve pill'in görsel merkezi (gölge hariç)
dikdörtgen merkezinin üstündedir. İçerik margin'leri ekran görüntüsünden
piksel sayarak seçildi: 58 px gövde **10/10** (mürekkep merkezi 26.5, pill
26), 88 px CTA **14/16** (42 / 41.5). Yeni bir buton yüksekliği eklenirken
aynı ölçüm tekrarlanır; gözle offset verilmez. Basış hissi `UiMotion.attach_press` (0.94 ölçek + `ui_tap` sesi) —
`UiKit.button/icon_button/cta` bunu otomatik bağlar; ikinci bir animasyon
sistemi YOK. **Aynı-kare koruması (M8.6-06.2 A36 kapısı):** basış ve bırakış
aynı karede işlenirse press-in tween'i henüz adım atmamıştır (scale 1.0 ama
tween canlı); `_press_out` yalnız scale'e bakıp erken dönerse buton 0.94'te
asılı kalırdı (cihazda geri butonu ilk basıştan sonra kalıcı küçük kaldı).
`_press_in` `ui_motion_pressed` meta'sını koyar, `_press_out` bu işaret
varken her zaman yeniden başlatır (`collection_ui_test` aynı-kare tıklama
kontrolü).

Eski dev neon-mavi pill (`Button` varsayılanı) ve M8.5-08 candy pill CTA'sı
(`CandyButton`) **M8.6-10 ile runtime'dan tamamen kalktı** (son kullanıcıları
Devam + Refill idi); her yerde aynı `ButtonCTA`/`ButtonPrimary`/
`ButtonPurchase`/`ButtonSecondary` ailesi. Pasif kahraman CTA:
`UiKit.set_cta_enabled(button, false)` — gövde temadan (DISABLED), iki satır
+ picto `TEXT_DISABLED` (Godot `font_disabled_color` çocuk etiketlere
uygulanmaz; sebep yazısıyla birlikte okunur kalır, basılabilir görünmez).

---

## 7. İkon kuralları

**Generic picto (LayerLab, beyaz, 128 px, `UiKit.icon(role)`):** back, close,
settings, sound_on/off, vibration, info, help, home, shop, collection, map,
check, lock, unlock, plus, minus, arrow_next/prev/up/down, gift, trophy, play,
pause, movie (reklam), refresh, target, goal, calendar, confirm, bell.
Renk `tint` ile; koyu yüzeyde beyaz, cyan/nane üstünde `TEXT_ON_ACCENT`.

**Owner sanatı (asla picto ile değiştirilmez):** Hamur (`icon_dough`), dört güç
ikonu, skin önizlemeleri, dumpling tier'ları, sandık, taç/yıldız/bayrak HUD
rozetleri, kanatlı kalp, logo. `UiKit.art(texture, box)` ile kutulanır.

M8.5-10'daki 14 Free Casual GUI ikonu (`assets/visual/ui/icons/`, `UiPalette.ICON_*`)
**M8.6-10'da repodan kaldırıldı** (tek tüketicisi `UiPalette` idi, o da emekli);
bütün roller LayerLab picto setinden. Unity Asset Store EULA endişesi böylece
kapandı (`assets/visual/CREDITS.md`).

---

## 8. Kaynak pill'i, rozetler, rarity

**ResourcePill** (`UiKit.resource_pill(icon, value, with_add)`): `resource_bar`
koyu lacivert gövde + oyun ikonu 40 px + `LabelStatOnDark` + isteğe bağlı nane
`+`. Değer `UiKit.set_pill_value` ile güncellenir (pop). Dört sekmede aynı pill.

**Rozetler** (`UiKit.badge(text, variation, icon_role)`):

| Variation | Gövde | Renk | Örnek |
|---|---|---|---|
| `Badge` | `badge_round` | altın | stok ×4, level 4 |
| `CountBadge` | `badge_round` | altın, dar | 12/20 |
| `NewBadge` | `badge_round` | pembe | YENİ |
| `LockBadge` | `badge_round` | koyu gri | kilit + "Kilitli" |
| `EquippedBadge` | `frame_round20` | nane | tik + TAKILI |
| `OwnedBadge` | `frame_round20` | açık nane (`MINT`→beyaz %55) | nane tik + SAHİPSİN (mağaza, sahip olunan ama takılı olmayan skin; nane ailesi = "senin") — §16.3 |

**Etiketler:** `HeaderRibbon` (`header_ribbon`, pembe; lavanta/altın `tint`
ile — beyaza indirgenmiş LayerLab kurdelesi), `SectionTag` (`label_trapezoid`,
cyan varsayılan; pembe/nane/altın).

**Rarity:** `RarityCommon/Rare/Epic/Legendary` = trapez etiket (Common %12
koyulaştırılır ki kremde okunsun), `RarityFrameCommon/…/Legendary` = `item_frame`
rarity renginde skin önizleme çerçevesi. Legendary ödülde ek `GLOW_PREMIUM`
(`item_focus`). Tonlar `SkinData.rarity_color` ile birebir (test).
**Oyuncuya görünen rarity adı Türkçe (M8.6-06):** `SkinData.rarity_display_name`
(Yaygın / Nadir / Epik / Efsanevi) ve `rarity_display_upper` (YAYGIN / NADİR /
EPİK / EFSANEVİ — Godot `to_upper` Türkçe İ'yi bilmez, elle); `UiKit.rarity_tag`
bunu yazar (Koleksiyon + Mağaza kartı + Mağaza onayı + Round sonu ödül kartı, M8.6-09).
İç ad `rarity_name` (Common…) variation kimliği ve id öneki olarak
DEĞİŞMEDİ. `ChestReward.title()` de Türkçe büyük harf (TESELLİ / YAYGIN …).

**İlerleme:** `ProgressBarMint` (hedef, koleksiyon), `ProgressBarGold` (premium).
**Anahtar:** `UiKit.switch_toggle(on)` → `UiToggle` + `SwitchOn/SwitchOff`
rayı + LayerLab topuzu; pasifken bütünüyle %55 soluk.

---

## 9. LayerLab USE / MAYBE / REJECT politikası

Ham paket `_visual_source/layerlab_casual_game/` (owner lisanslı, **repoda
değil**, `.gdignore`'lu). Production **hiçbir zaman** `_visual_source/`'a ya da
`unitypackage`'a referans vermez (`ui_foundation_test` tarar). Türetme:
`python tools/make_ui_core.py` (Pillow; Unity `.meta` `spriteBorder` → Godot
9-slice; 1440p parçalar 720 tuvali için 0.5/0.4/0.3 ölçekli).

**USE (promote edildi → `assets/visual/ui/core/`):**
`panels/` popup_body/light/topline/glow, panel_round, panel_bevel(+light),
card_large (CardFrame08), card_bevel (CardFrame03; `card_bevel_soft` = SOFTEN
türevi, HUD v5), card_flat/border
(CardFrame01), list_row, item_frame(+inner), item_circle(+inner), item_focus,
border_round(+thin), frame_round12/20 ·
`buttons/` btn_cta/large/normal/compact (Button01 175/145), btn_bevel(+light,
+soft: SOFTEN türevi — siyah çizgi tint×0.44),
btn_square/sm/flat, btn_circle/flat ·
`labels/` label_round, badge_round, label_trapezoid, label_bubble,
label_ribbon(+light), title_oval ·
`resources/` resource_bar, resource_btn(+light), resource_add ·
`progress/` slider_bg/fill, slider_thin_bg/fill, slider_fill_sm ·
`badges/` alert_dot(+ring) ·
`icons/` 32 beyaz picto.

**MAYBE → kontrollü kabul:** `header_ribbon` (Title_Ribbon renkli → parlaklık
tabanlı beyaza indirgeme, γ 3, modulate ile boyanır), `switch_track/knob`
(beyaz tabanlar), `checkbox_*` (beyaz tabanlar; henüz bir bileşen kullanmıyor).
**MAYBE → alınmadı:** StarGrade (owner yıldızı var), renkli Lock (owner kilidi
var), Level slider rozetleri, bottom-sheet popup'lar (v1'de yok).

**REJECT (asla):** renkli Button01/02/03 varyantları, RPG item/rün/klan/bayrak
ikonları, sandık/coin/gem/pouch ikonları, pass/IAP/ADRemove rozetleri,
altıgen buton/kalkan, Title_Flag, brawler HUD (kill banner, minimap, joystick,
roulette), demo karakterler, Lilita One fontu, Unity prefab/shader/material/
script/anim.

Spike (`task/ui-layerlab-style-spike`, `assets/visual/ui/layerlab_spike/`)
production'a taşınmadı; asset yollarında "spike" kelimesi yok.

---

## 10. Squishy Merge özel geçersiz kılmaları

- **Pencere tepeliği:** kanatlı kalp / karakter tepeliği `modal_frame` üstüne
  ekran tarafında eklenir (`panel_candy_crown`).
- **Candy CTA dokusu:** owner'ın `cta_button_normal` pill'i yalnız M8.5
  ekranlarında; M8.6'da `ButtonCTA` tek CTA'dır. Owner yeni CTA sanatı verirse
  `btn_cta` ile aynı 9-slice geometrisine türetilir, variation adı değişmez.
- **Güç butonu (HUD):** `UiKit.power_slot` — `btn_bevel` + `btn_bevel_light` +
  owner güç ikonu + `Badge` stok rozeti + seçili slotta cyan `item_focus`
  (M8.6-02, bkz. §13.4).
- **Ödül/VFX:** `GLOW_PREMIUM` yalnız Legendary; sandık açılışı owner sanatı.

---

## 11. Responsive ilkeler

- Tüm ölçüler 720 px tuvale göre; `canvas_items` + `expand` yüksekliği serbest
  bırakır. **Dikey kompozisyon iki referansta doğrulanır:** 720×1280 (16:9) ve
  720×1560 (19.5:9, A36).
- 9-slice gövdeler yalnız orta bölgede esner; köşe/bevel piksel sabittir —
  bir gövdeyi minimumunun altına küçültme (Button01 sabit yükseklik; küçük
  rozet için `badge_round`).
- Picto ikonlar 128 px kaynaktan `ICON_*` boyutlarına küçülür (1.5× cihazda
  48–108 px, keskin). Owner sanatı zaten 512 px + mipmap.
- Dokunma hedefi ≥ 48 px; ikon butonu 56–64.
- Krem/koyu kontrast: krem üstünde `TEXT_PRIMARY` (≈ 9:1), koyu üstünde beyaz;
  cyan/nane üstünde lacivert (≈ 7:1). Pasif yazı `TEXT_DISABLED` (`#33304d`)
  açık gri gövdede ≈ 4.8:1 — pasif olduğu belli, telefonda okunur.

---

## 12. Android görsel QA kuralı

Her büyük UI işi (M8.5-17 kapısı): otomatik testler → masaüstü çekimler
(`tools/ui_system_gallery.tscn -- shots <dir>`, 720×1280 / 720×1560 / 540×960 /
1080×2340) → debug APK (`import_etc2_astc` açık, preset `exclude_filter`
`build/*` içerir, `build/.gdignore` var) → `adb install -r` → Samsung SM-A366B'de
başlat → `adb exec-out screencap` → çekimler `build/qa_<görev>/device/`.
Galeri cihazda **geçici** `run/main_scene` değişimiyle açılır; export sonrası
`project.godot` geri alınır (`git diff project.godot` boş). Kontrol listesi:
dokunma hedefi, keskinlik, 9-slice bütünlüğü, font, buton kontrastı, kaynak
pill'i, modal/kart görünümü. Fiziksel kurulum + başlatma olmadan "cihazda
doğrulandı" denmez.

---

## 13. Gameplay Shell (M8.6-02)

> *TASK/060'tan beri (TAMAM + MAIN, `27b60e5`, 2026-10-09): güç
> tepsileri / yuvaları / "×N" rozeti ve 80×84 slot anatomisi (§13 madde 5, §13.4) §31'deki V3 güç madalyonuyla değişir;
> HUD satırları, hedef kartı, board / kamera / şerit / banner yerleşimi AYNEN.*

**Kod:** `scripts/ui/gameplay_layout.gd` (bölge sözleşmesi + kamera sığdırma),
`scripts/ui/gameplay_hud.gd` (HUD katmanı), `scripts/ui/power_bar.gd`
(`UiKit.power_slot` x4), `scripts/ui/evolution_strip.gd`, `game_board.gd`
`_draw*` (kap kabuğu). **Test:** `tools/gameplay_shell_test.tscn` (146 kontrol).
**Çekim:** `tools/shell_shots.tscn -- <dir> [GxY]` (10 durum × 4 boyut).

### 13.1 Bölge sözleşmesi (responsive)

720 px tuval, yükseklik serbest (16:9 → 1280, 19.5:9 → 1560; 540×960 aynı
kompozisyonun 0.75'i, 1080×2340 1560'ın 1.5'i). Dikeyde dört bölge:

| Bölge | Yükseklik | İçerik |
|---|---|---|
| **HUD** | sabit: `max(SAFE_TOP 10, cihaz üst güvenli pay + 4) + ROW1 62 + 8 + ROW2 96` = 176 (A36 punch-hole: 92 px fiziksel = 61 tuval px → 231) | satır 1: Geri+Ayarlar · Skor · Sıradaki+Çıkış; satır 2: tepsi(2 güç) · Hedef kartı · tepsi(2 güç) |
| **BOARD** | esnek: kalan alanın tamamı | fizik penceresi (kamera ile sığdırılır) |
| **STRIP** | sabit 64 (+8 üst, +10 alt pay); kap BOARD'u doldurmuyorsa kabın tabanına yaklaşır (`hug_strip`) | evrim şeridi |
| **BANNER** | `GameplayLayout.banner_height()` — v1'de **0** | gelecek AdMob banner seam'i |

Üst güvenli pay `GameBoard._detect_safe_top` (`DisplayServer.get_display_safe_area`,
pencere → tuval ölçeği) ile okunur; A36'da punch-hole skor plakasının tam
üstüne düşüyordu (cihaz kapısında yakalandı), HUD payın altına iner, BOARD
küçülür, geri kalan hiçbir şey oynamaz.

Kurallar: kontroller yalnız HUD'da, BOARD ve BANNER'a hiçbir kontrol girmez;
HUD/strip/slot **ölçeklenmez**; fazla dikey alan BOARD'a gider. Banner
geldiğinde `set_banner_height(h)` çağrılır → STRIP ve BOARD yukarı kayar, HUD
yerinde kalır, gameplay yeniden yazılmaz (test: banner 0 ve 100 için çakışma
yok, seam'e kontrol/board girmiyor).

### 13.2 FLOOR_Y / kamera sığdırma

Fizik referans koordinatında kalır (`FLOOR_Y 1180`, `RIM_ABOVE_LINE 420`,
`playable_height 400`, duvar 20, kap genişlikleri — **hiçbiri değişmedi**).
`GameBoard.reference_frame()` = düşürme çizgisinin 60 üstünden taban eteğinin
6 altına, duvar (30) + 12 yan pay. `GameplayLayout.fit_board(frame, board,
view)` zoom = min(en, boy), tavan **1.2**; fazla dikey alanın yarısı kabın
üstüne (düşürme bölgesi), yarısı altına — şerit kabın tabanına yaklaştığı
için alttaki pay en alta (gelecek banner üstüne) toplanır. Girdi `screen_to_world`, HUD'daki
dünya-bağlı öğeler (ipucu) `world_to_screen` ile çevrilir. Sonuç: 720×1280'de
w600 kap zoom ≈ 0.99, 720×1560'ta 1.05 (genişlik sınırı), dar kaplar 1.2;
sonsuz (720) 0.90 — duvarlar ilk kez sonsuz modda da görünür. Alt ölü alan
yok; 1280'de kap tabanı şeridin hemen üstünde.

### 13.3 HUD hiyerarşisi (HUD v5 — `_visual_source/references/gameplay_hud_target/hud_target.png`)

Görsel hedef owner'ın onayladığı mockup; **logo yok** (tek bilinçli fark).
Dekor katmanı kuralı: `PanelContainer` dış dekoru içine alıp minimuma kattığı
için gölge/halka `GameplayHud._deco_back`, tepsi gloss'u + madalyon yuvaları
`_deco_mid` (tepsi üstü / madalyon altı), gloss/yıldız `_deco_front`
kontrollerine `UiKit.hud_attach` ile bağlanır ve plakanın dikdörtgenini izler.

**v4 "candy plate" reçetesi (düz label_round kutu hissi kaldırıldı):** gövde
pişmiş dudaklı sprite (`btn_bevel` çizgi+bevel: skor, kart çerçevesi, köşe
butonları, level rozeti; `card_bevel` yumuşak alt dudak: krem kart, tepsi;
`title_oval` pill: Sıradaki; `frame_round12`: portre; `label_trapezoid`: yüzde
pili) → `hud_shadow` (`popup_glow` bulanık blob, 8 px aşağı) → `hud_rim`
(`card_bevel`/`btn_bevel` 4–5 px açık lavanta / koyu lavanta) → `hud_gloss`
(`btn_bevel_light` üst şerit) → köşe butonlarında `border_round_thin` iç
parlama. Madalyon: dış krem halka 7 px + altın halka 4 px + cam-mavi disk +
tepside `item_circle` yuva; silahlıda `popup_glow` cyan hale.

**v5 yumuşatma (siyah çizgi/sert gölge → candy/plastik):** LayerLab
`btn_bevel`/`card_bevel` sprite'larının pişmiş SİYAH çizgisi modulate ile
boyanmıyordu (çarpan → siyah kalır); `tools/make_ui_core.py SOFTEN` ile
`btn_bevel_soft` / `card_bevel_soft` türetildi: çizgi 0.44 griye kaldırıldı
(tint × 0.44 → erik / koyu altın / koyu gül), dış gölge pikselleri yarı alfa.
HUD gövdeleri bu sürümleri kullanır. `hud_shadow` erik `(0.22, 0.09, 0.36)`,
α .20–.26, yayılım 14 px (siyah .42/10 px değil). `hud_rim` varsayılanı
`frame_round20` (düz beyaz yuvarlak plaka — pişmiş çizgisi yok → temiz açık
lavanta kenar). Tepsi `title_oval` pill: krem üst yüzey, altında 9 px aşağı
taşan `LAVENDER_DEEP` pill (alt derinlik) + 3 px `LAVENDER_LIGHT` kenar —
tek parça organik taban. Skor kapsülünün arkasında geniş, düşük alfa
`LAVENDER_DEEP` `popup_glow` backing + sol üst 14 px / sağ alt 10 px altın
pırıltı. Hedef çerçevesi `LAVENDER_DEEP`→`LAVENDER_LIGHT` %14 (pastel),
çubuk rayı `NAVY_PURPLE` (near-black `NAVY_PURPLE_DEEP` yalnız yüzde pilinde).
Köşe butonu iç parlama α .16, gölge 4 px/α .20. Yerleşim, davranış, board,
şerit, danger, mola akışı DEĞİŞMEDİ.

1. **Skor** — `PanelHudScore` (`btn_bevel_soft` koyu lavanta-mor `LAVENDER_DEEP`)
   + mor backing + `hud_shadow` (6 px, α .26) + `hud_rim` (`LAVENDER_LIGHT` 5 px)
   + üst `hud_gloss` + 2 pırıltı; solda owner yıldızı 40, beyaz "SKOR" + beyaz `LabelHudScore`
   34, sağ uçta 12 px yıldız aksanı. Ekran merkezinde. "+N" pop'u kartın sağ
   omzundan (`score_pop_home`: üst kenarın 12 px üstü) yayla büyüyüp 14 px
   yükselerek 0.6 s'de söner (altın, `LabelSectionOnDark`).
2. **Hedef kartı** — `UiKit.hud_card(back, front, with_stars=true)`:
   `PanelHudFrame` (`label_round` `LAVENDER_DEEP`, 6/6/6/8) içinde `PanelHudCard`
   (`label_round` krem) + gölge + açık halka + gloss + çerçeve kenarlarında
   altın yıldız. İçerik: altın `label_round` level rozeti (taç 30 üstte, Baloo
   24 numara; sonsuzda "SONSUZ" 15) · sütun: başlık satırı "HEDEF"/"REKOR"
   (`LabelHudCaptionDark`, lavanta-mor) + sağ ucunda skor hedefi ("+N skor",
   12 px; L8 / L10) → krem-derin pill içinde hedef portresi 28 + ad
   (`LabelSection` Baloo, 20 px tasarım puntosu, mor) → `ProgressBarHud`
   (`slider_thin_bg` koyu mor ray + `slider_fill_sm` nane, 22 px) sağ ucunda
   "%N" `LabelBadgeOnDark`. **Ad sığdırma (TASK/056):** ad satırında yalnız
   portre + ad var (skor hedefi ad için yer ayırmaz); ad 20 px'ten başlar,
   çizilen metnin ölçülen genişliği + 2 px pay etiketin genişliğine sığana
   kadar 1 px adımlarla en az 16 px'e iner (`GameplayHud.GOAL_NAME_*`),
   metin / genişlik / dil değişince yeniden sığdırılır; tabanda da sığmazsa
   kart içinde üç nokta. Ad satırı yüksekliği 20 px'in satır yüksekliğinde
   sabit. 720 tuvalde ad etiketi 148 px (meydan okuma 143, sonsuz 180):
   kanonik tier adları 19–20 px'te tam (T2 / T5 / T7 19 px).
3. **Sıradaki** — aynı `hud_card` (150×62): "SIRADAKI" + tier dokusu 38.
   (Mockup'taki konuşma balonu kuyruğu bilinçli olarak yok — kuyruk sağ
   tepsinin üstüne taşıyordu.)
4. **Geri / Ayarlar / Çıkış** — `UiKit.hud_icon_button`: `ButtonHud`
   (`btn_square` `LAVENDER_DEEP`, picto 34) / `ButtonHudExit` (pembe) + gölge
   + açık halka + gloss; 56 px. Çıkış'ta "ÇIKIŞ" yazısı yok (56 px'te
   okunmuyor). Geri/Çıkış → Mola (§13.9), Ayarlar → ayarlar (board donar).
5. **Güç tepsileri** — `PanelTray` (`label_round` `TRAY_CREAM`) + gölge +
   `LAVENDER_DEEP` halka; içinde ikişer madalyon (80×84): `btn_circle` krem
   gövde, altın halka, cam-mavi iç disk (`GLASS_BLUE`; silahlı cyan; stok 0
   `GLASS_MUTED` + açık lavanta gövde, sanat renkli-soluk), sağ üst altın ×N,
   stok 0'da sağ ALT nane "+".
6. Üst karartma: HUD+56 px yumuşak gradyan (`GameplayHud.scrim`).

### 13.4 Güç slotu anatomisi (`UiKit.power_slot`)

80×84 `Button` **madalyon** (erik `PanelTray` içinde ikişer): gövde `btn_circle` (3B basılabilir daire),
variation `PowerSlot` (krem) / `PowerSlotArmed` (cyan) / `PowerSlotEmpty`
(pasif lavanta-gri); arkada 3 px taşan çerçeve halkası (`btn_circle_flat`
lacivert / silahlı cyan-derin / boş pasif-koyu); alt yarıda erik gölge dairesi
(α .16), üst yarıda `item_circle_inner` gloss (α .42); rozet 34×26 sağ üstte; **owner güç
sanatı** 60 px (picto yok); sağ üstte `Badge` altın "×N"; silahlıyken arkada
yumuşak krem `btn_circle_flat` hale (+9 px, α .55 — neon değil); stok 0'da
sanat rengini korur (gri-mavi örtü, α .72), rozet **nane "+"** (dokununca
refill penceresi — davranış aynı);
`set_enabled(false)` → `disabled` + %55. Basış `UiMotion.attach_press`.
Konum: sol ikili hedefli güçler (Bomba, Büyütücü), sağ ikili anında güçler
(Sarsıntı, Temizleyici) — üst oyun alanının iki yanında, hedef plakasının
çevresinde (seçenek B; dört slotluk alt satır (A) kap tabanı + şerit + banner
ile aynı bölgede yarışıyor ve 16:9'da board'u küçültüyordu).

### 13.5 Kap kabuğu (board)

Yalnız çizim, collider yok: dış yumuşak gölge (5 kademe) → çivit iç dolgu α .24 +
tabana koyulaşan gradyan + iç kenar/taban bantları (derinlik) → taşma şeridi
(duvarların **altında**) → bambu duvar 30 px (fizik 20'nin dışına, alana
girmez) + açık kapak şeridi → bambu taban rayı + üst dudak ışığı → **temas
gölgeleri** (tabana oturan her parçanın altında rayın üstüne çizilen yumuşak
elips, `_draw_contact_shadows`, her kare) → tehlike. Candy-night zemin kabın
içinden görünmeye devam eder.

**"Havada duruyor" düzeltmesi (polish):** `board_floor_bamboo.png` 1024×269'un
üst %40'ı ve alt %13'ü saydamdır; doku `FLOOR_Y`'den gerildiğinde görünür ray
~22 px aşağıda başlıyor, parçalar fizik tabanında dururken altlarında koyu
boşluk kalıyordu. Artık yalnız görünür bölge (`FLOOR_TEXTURE_REGION` y 108–235)
`draw_texture_rect_region` ile çizilir ve rayın üst kenarı `FLOOR_Y − 3`
(`FLOOR_OVERLAP`) hizasına oturur: parça silueti rayın dudağına gömülü okunur,
fizik tabanı ve collider değişmez.

### 13.6 Evrim şeridi (`EvolutionStrip`)

`PanelStrip` (erik bevel raf + üst ışık) + 8 hücre, tier sanatı 34→50 px
büyüyerek; ulaşılmamış α .72 (görünür kalır), ulaşılan tam; bu round'un en
yüksek tier'ı yumuşak krem `btn_circle_flat` hale + %15 büyütme (pop ile),
level hedefi altın `alert_dot_ring`. Neon seçim çerçevesi yok, metin yok,
envanter değil. `GameBoard._note_tier` her spawn'da besler.

### 13.7 Tehlike sınırı

Mekanik aynı. Sakin: şerit yarı yükseklikte (`DANGER_STRIPE_HEIGHT_SCALE .5`),
α .20 + eşikte 2 px açık pembe hat — platform değil eşik. Tehlike: nabızla
α 1.0, hat beyaza, duvarların üst yarısı ve çizgi çevresi pembe rim glow
(`_draw_danger`, `WALL_VISUAL` genişliğinde). "Taştı!" / "Hedef tamam!" durum
metni pembe `title_oval` candy plakasında pop'lanır (`GameplayHud.set_status`).
Ek alarm UI yok.

### 13.9 Mola / çıkış akışı

`scenes/ui/pause_menu.tscn` (`PauseMenu`, `UiKit.modal_frame("Mola")`):
**DEVAM ET** (`ButtonCTA`) · **Yeniden Başlat** (`ButtonSecondary`) · **Ana
Menüye Dön** (`ButtonDanger`). Açılış yolları: HUD Geri, HUD Çıkış, Android
geri tuşu (oyun sırasında uygulama ASLA doğrudan kapanmaz; mola açıkken geri
tuşu = Devam Et). Açıkken board `set_menu_paused(true)`. Devam/refill
penceresi açıkken mola açılmaz. "Ana Menüye Dön" round'u terk eder: sonuç
ekranı, ödül ve kayıt akışı çalışmaz, harita sekmesine dönülür.

**Android geri tuşu — motor tuzakları (A36 cihaz kapısı, 2026-09-16):**
`SceneTree.quit_on_go_back` varsayılanı true'dur ve GO_BACK bildirimi
dağıtıldıktan sonra oyunu KAPATIR — bu yüzden `Main._ready` onu kapatır ve
çıkış yalnızca ana sekmede, kapatılacak pencere yokken `get_tree().quit()`
ile yapılır. Ayrıca Godot 4.6 Android tek geri basışında bildirimi iki kez
iletebilir (`android_input_handler.cpp` AKEYCODE_BACK + OnBackPressedDispatcher
→ `GodotLib.back`); `Main._notification` 250 ms debounce ile kopyayı yok
sayar. Sonuç ekranı açıkken geri tuşu yok sayılır (karar bekler).

### 13.8 Gelecek banner seam'i

`GameplayHud.banner_seam` (görünmez Control) = `layout["banner"]`; yüksekliği
`GameplayLayout.banner_height()`. v1: 0. AdMob bağlandığında sağlayıcı
`GameplayLayout.set_banner_height(px)` çağırır ve board `_apply_layout`
yeniden koşar; kontroller seam'e giremez (test kilitli).

---

## 14. Production Home hub (M8.6-03B)

**Karar (owner, 2026-09-16):** M8.6-03 Home (kart yığını + sekme çubuğu)
görsel olarak reddedildi — "cilalı uygulama/dashboard" okunuyordu. Yeni
yön: **casual mobil oyun lobisi** — rakip referansın (`_visual_source/
references/competitor_quality_target/`) bilgi mimarisi ve hub hissi; sanat,
harita, karakter ve marka KOPYALANMAZ. **Home'da harita YOK.**

**Kod:** `scripts/ui/home_screen.gd` (ekran; sahne yalnız zemin + Root),
`scripts/ui/home_feature_button.gd` (`HomeFeatureButton`, tek madalyon
bileşeni), `scripts/ui/bonus_chest_info.gd` (+ `scenes/ui/bonus_chest_info.tscn`),
`UiKit` `safe_top` / `safe_bottom` / `flat_plate` / `home_icon_button` /
`home_pill` / `hero_cta`, `DailyReward.is_claimable()` (yalnız okur),
`DailyRewardPopup.show_status` / `close_popup`, `tab_bar.active_tab()`.
**Tema:** `ButtonFeature`, `ButtonFeatureLocked`, `PanelFeaturePlaque`,
`ButtonHomeIcon`, `PanelHomePill`, `ButtonHomePill`, `ButtonHomeAdd` (GENERATED).
**Sanat:** `assets/visual/ui/hero_mascot.png` (800×778, `tools/make_home_art.py`
— `tutorial_pose.png` 350 px'ti, hero'da bulanıyordu; ipucu dosyası aynı).
**Test:** `tools/home_ui_test.tscn` (207 kontrol; 6 pencere boyutu + A36). **Çekim:**
`tools/home_shots.tscn -- <dir> [GxY] [safe=61]` (10 durum × 4 boyut + A36
payı simülasyonu, kayıt byte'ı geri konur).

### 14.1 Kompozisyon (bölgeler; 720 tuval, yükseklik serbest)

| Bölge | İçerik |
|---|---|
| **ÜST** (`safe_top` + 14) | tek 56 px satır, ortak optik merkez (test ±3 px): sol **profil avatarı** (`AvatarButton` 56 — TASK/044, eski `home_icon_button` ayarlarının yeri; §22) + `home_pill` seri (owner alev + "N günlük seri"; **yeni oyuncuda "Seri başlasın"**, asla çıplak "0") · sağ `home_pill` Hamur + nane yuvarlak "+" (48, → Mağaza). Pill'ler HUD v5 dili (koyu lavanta `label_round` + açık halka + erik gölge + gloss) — **koyu düz cip değil**. Sol iç pay = sağ iç pay (24). Gelecek premium para birimi için mimari yer var, **şimdi icat edilmedi**. |
| **LOGO** | `logo_lockup` 560 px, üst satırın altında ortada |
| **YAN** | sol sütun: **Günlük** (pembe candy kubbe + gift picto; alınabilirse pembe bildirim noktası, nabız) · **Koleksiyon** (takılı skin önizlemesi, altın `6/20` rozeti, nane ilerleme halkası) — sağ sütun: **Mağaza** (cyan candy kubbe + shop picto) · **Sandık** (owner sandığı, altın `49/75` rozeti, altın halka; ±3 px süzülme). Sütunlar logonun altından başlar, 28 px kenar payı, adım 146 (uzun ekranda büyür — hero'nun yanına yayılır). Etiket plakası `badge_round` (30 px'te tam yuvarlak uç). |
| **HERO** | `hero_mascot` (≤ 600 px, uzun ekranda ≤ 632; tuval genişliğine sığar; üst %22'si sütunların arasına sokulur — dar tepe, alfa duyarlı testle) + lavanta hale + krem sahne ışığı + erik yer gölgesi + tier 3 / tier 6 dumpling (ayak hizasında) + 6 pırıltı + alt bantta 4 pırıltı (bant ≥ 120 px ise). Zemin: `ShellBackdrop` Home'da daha az karartılır (`_tune_backdrop`) — gece kasabası görünür. |
| **OYNA grubu** (alt, 28 + `safe_bottom`; 03B.2) | dikey hiyerarşi, ikisi de **tuval ortasında**: üstte **level pill'i** `ButtonHomePill` 236..284×60 (genişlik içeriğe göre; koyu lavanta pill + açık halka + erik gölge + gloss; sol uçtan 10 px taşan 56 px **altın taç madalyonu**; iki satır: "SIRADAKİ" / "Level 4 ★ 8/30"; sonsuzda yalnız büyük taç, "SONSUZ MOD" / "Rekor 12 480 ★ 30/30") → Harita · 12 px altında `hero_cta` **OYNA 480×96** (tek `ButtonCTA`, Baloo EB 40; halka btn_cta'nın 4 gölge satırına oturur) → Harita. Testle: OYNA merkezi 360 ± 2, pill merkezi ± 3, aralık 8–16, pill OYNA'dan ≥ 100 px dar. |
| **Sekme çubuğu** | YOK — M8.6-06 ile `tab_bar.tscn` tamamen kalktı; Harita / Mağaza / Koleksiyon kendi `ScreenTopBar`'ıyla (geri → Ana Sayfa) döner (bkz. 14.4) |

Uzun ekran (tuval > 1280, `extra`; 03B.1 dağılımı): gök payı +%22, sütun
adımı +%36 (ikinci sıra hero'nun yanına iner, maskot onunla birlikte iner),
OYNA satırı +%18 yukarı, yan dumpling'ler +%26 aşağı (ayak hizasında kalır),
maskot +%12 büyür (≤ 632), alt bantta pırıltılar. Kısa ekran (1280 /
540×960): maskot 600, alt bant ~200 px dünya. Test: 4 tuval + A36 payı (61
px) — butonlar ekranda, ≥ 48×48, çakışma yok (madalyon plakaları dahil),
madalyonlar güvenli alanda, maskotun **opak pikselleriyle** kesişmiyor, OYNA
satırına girmiyor, maskot ≥ 480 px, maskot–OYNA bandı ≤ 420 px, üst satır
üç öğesi ortak merkez ±3 px, sol/sağ pay simetrik.

### 14.2 `HomeFeatureButton` anatomisi

96×100 `Button` (`ButtonFeature`, `btn_circle` krem 3B daire): erik
`hud_shadow` (6 px, α .28) → açık lavanta dış halka (8 px, `btn_circle_flat`)
→ koyu lavanta halka (4 px) → gövde → cam-mavi iç yuva (`item_circle_inner`
`GLASS_BLUE`) + alt derinlik + üst gloss → **owner sanatı** 58 px
(`set_art`) YA DA renkli candy kuyu + beyaz picto (`set_icon(role, tint)`;
owner sanatı olmayan sistemler: Günlük pembe, Mağaza cyan) → sağ üst altın
`Badge` (`set_badge`) → pembe bildirim noktası (`set_notification`; rozet
varsa sol üste kayar) → dış halka üstünde ilerleme yayı (`set_progress(ratio,
tint)`, 6 px, ray `LAVENDER_DEEP` α .55) → altta etiket plakası
(`PanelFeaturePlaque` `title_oval` koyu lavanta + açık kenar, Baloo 14 beyaz,
gövdeden 10 px içeri biner; plaka dokunma almaz). `set_locked(true)`:
`ButtonFeatureLocked`, cam soluk, sanat soluk, kilit rozeti, `disabled`.
Basış `UiMotion.attach_press` (0.94 + yay). Etiket metni büyük harf
ÇAĞIRANDAN gelir (Godot `to_upper` Türkçe İ'yi bilmez: "KOLEKSİYON").

### 14.3 Rotalar ve pencereler

| Kontrol | Rota |
|---|---|
| Profil avatarı (TASK/044) | `profile_requested` → `_show_tab(4)` (Profil; Ayarlar orada dişli çarkta — aynı tek pencere) |
| Günlük | alınabilirse `main._check_daily_reward()` (AYNI claim yolu, `DailyReward`) → ödül penceresi; alınmışsa `show_status(seri)` ("Bugünkü ödülünü aldın", TAMAM). Ekonomi değişmedi. |
| Koleksiyon / Mağaza / Hamur "+" | sekme 2 / 3 / 3 |
| Sandık | `BonusChestInfo` (kural §5.2 75 merge + altın ilerleme + kalan; OYNA → Harita). Sandık VERMEZ, kayda yazmaz. |
| OYNA / level plakası | Harita (mevcut level akışı; doğrudan level başlatma owner kararına açık) |
| Android geri | ayarlar → sandık bilgisi → günlük penceresi kapanır → diğer sekmede Ana Sayfa → Ana Sayfa'da pencere yokken çıkış (M8.6 politikası aynen) |

Home kaydı yalnız OKUR (`home_ui_test`: çizim/yenileme kayıt byte'ını
değiştirmez; `home_screen` / `bonus_chest_info` `save_game`/`add_dough`/
`grant_*` çağırmaz). Sahte buton yok: para/reklam ürünleri (Başlangıç Paketi,
Reklamsız) **yerleştirilmedi** — Play Billing/AdMob yok (GAME_DESIGN §5.7).

### 14.5 "Oturmuş" ikon butonu — HUD v5 köşe butonunun kayıt hatası (03B.1)

Owner: "ayarlar butonu tam oturmuyor". Kök neden (4× kırpma ile ölçüldü):
`hud_icon_button` gövdesi `btn_bevel_soft` 62×77 — son 7 satırı pişmiş
yarı saydam gölge (boyalı gövde 70/77 = %91) ve 9-slice kenarları
(30/37/31/39) 56 px butondan büyük → sprite dikeyde ezilir; düz
`frame_round20` halka dört yanda eşit taştığı için altta ~9 px, üstte 4 px
görünür (buton halkanın içinde "yüzer"); `border_round_thin` iç ışığının ~30
px köşe yarıçapı gövdenin ~14 px köşesiyle uyuşmaz (sağ üstte sapkın yay).
Aynı reçete gameplay HUD v5 köşe butonlarında da var — **cihazda onaylı,
DOKUNULMADI**; ileride owner onayıyla aynı düzeltme oraya taşınabilir.

Home varyantı `UiKit.home_icon_button(role, size)` (`ButtonHomeIcon`):
boyalı sınırı dikdörtgene birebir oturan düz plakalar — erik gölge → açık
lavanta halka (+4) → koyu taban plakası (butonun stylebox'ı; alt 6 px dudak)
→ yüz plakası `LAVENDER_DEEP` → `btn_bevel_light` gloss → beyaz picto (yüz
merkezinde). Basınca yüz + ikon dudağa oturur (4 px) ve UiMotion squash.
`UiKit.flat_plate(sprite, tint)`: NinePatchRect yerine StyleBoxTexture'lı
boş PanelContainer (NinePatchRect patch kenarlarının altına küçülemez).

### 14.4 Sekme çubuğu göçü (KAPANDI — M8.6-06)

Home hub; Harita (M8.6-04), Mağaza (M8.6-05) ve Koleksiyon (M8.6-06, §17)
kendi `ScreenTopBar`'ıyla döner (geri → Home). M8.5-10 alt sekme çubuğu
(`scenes/ui/tab_bar.tscn` + `scripts/ui/tab_bar.gd`) ve `main.gd`'deki
`_tabs` tamamen SİLİNDİ: hiçbir ekranda gizli çubuk yok, dokunma almaz
(`collection_ui_test` main'de `TabBar` düğümü olmadığını ve kaynakta `_tabs`
kalmadığını doğrular). `main._show_tab` adı tarihsel (ekran indeksi).
*(Sonra — TASK/057, main'de `84964af`: owner'ın son talimatıyla (Product Vision V3) Ana Sayfa dahil beş hub
ekranında YENİ küresel gezinme kabuğu `GlobalNav` — eski çubuk geri gelmedi; §27.)*

---

## 15. Production journey map — Harita (M8.6-04)

> *TASK/059'dan beri (main'de, `f13fa9c`; owner onaylı) bu bölüm `f6dcf29` haritasını anlatan
> TARİHSEL kayıttır: dünya artık sıkıştırılmaz, sabit kabuğun arkasında kayar; "Kaydırma yok", geri oku, `HeaderRibbon` "HARİTA",
> dokunma ≥ 72, "Rekor bekliyor" / "Level 10'u bitir" ifadeleri ve rota tablosu §30 ile değişir (MEYDAN portalı §30.3).*

**Karar:** Home'daki büyük OYNA'nın ilk durağı; owner'ın candy dünyası
(`map_background.png`) KAHRAMAN, üstünde aşağıdan yukarı on level düğümü +
kaledeki Sonsuz Mod madalyonu, aralarında candy patika. Dashboard/kart/grid
DEĞİL. Eski (M8.5-12) düz cipli üst şerit, StyleBoxFlat kare düğümler, gri
kilitli bloblar, tam ekran α .40 karartma ve alt sekme çubuğu KALKTI.

**Kod:** `scripts/ui/level_select.gd` (ekran), `scripts/ui/map_level_node.gd`
(`MapLevelNode`, tek düğüm bileşeni, 5 durum), `scripts/ui/screen_top_bar.gd`
(`ScreenTopBar`, ikincil ekran üst satırı — Mağaza/Koleksiyon de alacak),
`scripts/ui/map_trail.gd` (`MapTrail`, görünüm pası). **Tema:** `ButtonMapNode`,
`ButtonMapNodeLocked`, `ButtonMapEndless`, `PanelMapPlaque` (GENERATED).
**Test:** `tools/map_ui_test.tscn` (127 kontrol; 4 pencere + A36 payı).
**Çekim:** `tools/map_shots.tscn -- <dir> [GxY] [safe=61]` (10 durum × 4 boyut
+ A36 simülasyonu, kayıt byte'ı geri konur). Sanat üretilmedi; yeni asset yok.

### 15.1 Kompozisyon (720 tuval, yükseklik serbest)

| Bölge | İçerik |
|---|---|
| **ÜST** (`ScreenTopBar`: `safe_top` + 14, 56 px satır, 24 px kenar) | sol `home_icon_button("back")` → Ana Sayfa · ortada pembe `HeaderRibbon` "HARİTA" (62 px, Baloo EB 26, erik gölge — pencere kurdelesiyle aynı kimlik) · sağ `home_pill` Hamur + nane "+" (48) → Mağaza. Kurdele ekranda ortalanır; pill büyürse sola kayar (test: kesişme yok). Seri pill'i BİLEREK yok (Home'da var, haritada karar değeri yok). |
| **DÜNYA** | zemin `Rect2(0, safe_top, vw, vh − safe_top)` alanını KEEP_ASPECT_COVERED kaplar (ölçek = max(w/720, h/1280), merkez). Punch-hole yokken eski tam ekran dönüşümle birebir; A36'da dünya 61 px aşağıdan başlar, üstteki bant zeminin en üst 6 satırının dikey gerilmesi (`AtlasTexture`, görünen yatay aralığa hizalı, `flip_v` — bandın alt kenarı doku satırı 0; A36 kapısında aynasız şeritte ince dikiş görüldü ve kapatıldı) + haze. Kenarlarda radyal erik vignette (α .30, merkez temiz), üstte 150 px krem-lavanta haze (α .72 → 0). Karartma YOK. 6 atmosfer pırıltısı (owner yıldızı, sinüs sönüm). |
| **DÜĞÜMLER** | doku uzayı konumları (aşağıda), aynı cover dönüşümü. Perspektif: çap altta 84 → kalede 72 (`DEPTH_MIN` .86); uzun ekranda dünya ölçeğinin yarısı kadar büyür (1560'ta ×1.11). Sıradaki ×1.14. |
| **SONSUZ** | kalede (445,150) 116 px madalyon; altındaki plaka "Rekor N" / "Rekor bekliyor" / "Level 10'u bitir" (kanonik şart metni). |
| **ALT** | sekme çubuğu YOK; dünya (iki maskot, çiçek yatağı) tabana kadar görünür. |

Doku uzayı konumları (M8.5-12'den düzeltildi — 2/4/5 kaldırımdan yolun
üstüne, 8/9/10 aralığı ≥ 104 px): 1 (420,1120) · 2 (322,1030) · 3 (440,940) ·
4 (332,850) · 5 (322,742) · 6 (398,648) · 7 (468,556) · 8 (408,470) ·
9 (480,388) · 10 (440,292) · Sonsuz (445,150). Kaydırma yok: dünya her
oranda sığar, sıradaki düğüm her zaman ekranda.

### 15.2 `MapLevelNode` anatomisi

`Button` (çap d × (d + 4 dudak); `btn_circle` gövde). Arkadan öne: yassı erik
temas gölgesi (`popup_glow` 1.9d × 0.8d, gövdenin %86'sında — düğüm dünyaya
OTURUR) → hale (yalnız odak; krem-cyan / Sonsuz'da altın, nefes) → 2 px erik
kontur (`LAVENDER_DEEP` α .55 — krem halka açık zeminde kaybolmasın) → 6 px
krem halka → 3 px durum halkası (sıradaki/Sonsuz 4 px) → gövde → cam yuva
(`item_circle_inner` %74 çap) → alt gölge + üst gloss → içerik → yıldız sırası
→ owner kilit → plaka (`PanelMapPlaque` krem `badge_round` + `LAVENDER_DEEP`
kenar, gövdeye 8 px biner, dokunma almaz).

| Durum | Gövde | Halka | İçerik | Plaka |
|---|---|---|---|---|
| COMPLETED | cyan | `CYAN_DEEP` | Baloo numara (0.31d, lacivert) + 3 owner yıldızı (0.22d; boş α .55) | — |
| CURRENT | cyan, ×1.14 | **altın** (Home level rozetiyle aynı altın) | numara | "OYNA" |
| LOCKED | `LAVENDER_SURFACE` | `DISABLED` | numara erik α .72, cam `#ebe6f4`, owner pembe kilit sağ üst | — |
| ENDLESS_OPEN | altın (116) | `GOLD_DEEP`, krem cam | owner taç 0.38d + "SONSUZ" (0.13d) + 3 pırıltı | "Rekor 12 480" / "Rekor bekliyor" |
| ENDLESS_LOCKED | lavanta (116) | `DISABLED` | soluk taç + kilit | kilit + "Level 10'u bitir" |

Odak (`set_focused`): sıradaki level; her şey bitmişse açık Sonsuz. Hale
α .58–.88 + %7 ölçek nefes (1.9 s), gövde ≤ %1.5 — yalnız basış/açılış
tween'i çalışmıyorken (`hold_breath`, UiMotion meta tween'i kontrol edilir).
Kilitli dokunuş: `reject()` — kilit 220 ms sallanır + `ui_invalid`; buton
`disabled` DEĞİL ama `level_chosen` yaymaz (testle). Basış `UiMotion.attach_press`
(ses açık düğümde `ui_tap`). Tüm dokunma hedefleri ≥ 72 px.

### 15.3 Patika (`MapTrail`)

Catmull-Rom aynen; 10 px çizgi + 16 px erik gölge (α .40), 24 px aralıklı
5.4 px candy noktalar + beyaz tepe ışığı; tamamlanmış segment şeftali-altın
`(1, .87, .54)` + altın nokta, gelecek beyaz α .86 + lavanta-beyaz nokta.
Düğüm altında kalan uçlar düğüm yarıçapı + 10 px atlanır. Açılış: `lit` 0→1
(0.4 s) → düğüm 0.4→1.15→1.0 pop (0.32 s) → 12 parıltı + `level_unlock`
(~0.7 s, M8.5-12 ile aynı). Tazeleme canlı tween'leri öldürür (serbest
düğüme bağlı callback kalmaz). Ekran girişi: düğüm katmanı 0.18 s solma +
odak düğümü 1.06 pop (`_play_entry`, `call_deferred` — main refresh'ten sonra).

### 15.4 Rotalar

| Kontrol | Rota |
|---|---|
| Geri | `home_requested` → `main._on_home_requested` → Ana Sayfa |
| Android geri | `main._notification`: Harita → Ana Sayfa (açık pencere önce kapanır; gameplay politikası aynen) |
| Hamur "+" | `shop_requested` → Mağaza |
| Sıradaki / tamamlanmış düğüm | `level_chosen(level)` → `main._start_level` (kanonik; tekrar oynama korunur) |
| Kilitli düğüm / kilitli Sonsuz | yalnız geri bildirim, başlamaz |
| Açık Sonsuz | `LevelLibrary.load_endless()` → `level_chosen` (kanonik) |

Harita kaydı yalnız OKUR (`highest_level_unlocked`, `stars_for_level`,
`is_endless_unlocked`, `endless_high_score`, `dough`); `save_game` /
`complete_level` / `record_stars` çağrısı yok (testle). Ekonomi, level
verisi, unlock/yıldız kuralı, fizik, skin, reklam politikası DEĞİŞMEDİ.


---

## 16. Production Mağaza (M8.6-05 / 05.1 cila) — A36 CİHAZ KAPISI GEÇTİ (6baafbd)

> **ÖNCEKİ DURUM (tarihsel).** Bu bölüm M8.6-05 Mağaza'sını anlatır; bazı ayrıntıları main'de zaten eskimişti (geri oku
> TASK/057'de, "SKİNLER" başlığı TASK/044'te kalktı; M8.9-02 GÜNLÜK ÖDÜLLER bölümü eklendi). **TASK/062 Phase 1A Mağaza
> V3** (owner ONAYLADI 2026-10-18; yerel dalda, main entegrasyonu BEKLİYOR) güncel tarif için **§33**.

**Karar:** eski M8.5-10 mağazası (tam genişlik koyu satırlar, 72 px ikon,
sağda neon pill, alt sekme çubuğu) "ayar listesi / dashboard" okunuyordu.
Yeni yön: **dikey casual-game dükkânı** — ürün sanatı odak, krem candy
kartlar, 2 sütun grid, candy SATIN AL, pembe MAĞAZA kurdelesi. Sahte
monetizasyon YOK (gerçek para, gem, reklamsız, indirim, paket — billing/AdMob
kurulmadı, GAME_DESIGN §5.7.4); yalnız 4 güç + 20 skin, tek para Hamur.

**Kod:** `scripts/ui/shop_screen.gd` (ekran), `scripts/ui/shop_power_card.gd`
(`ShopPowerCard`), `scripts/ui/shop_skin_card.gd` (`ShopSkinCard`),
`ScreenTopBar` (`with_add = false`), `UiKit.candy_button` /
`set_candy_button_variation` / `candy_well` / `section_header` / `inset` /
**`card_face`** / **`seat_modal_close`** (05.1).
**Tema:** `PanelShopCard`, `PanelShopCardPower`, `PanelShopCardOwned`,
`PanelShopSection`, `PanelShopToast`, `OwnedBadge`, `ButtonBuyLocked`
(GENERATED); token `CYAN_MUTED`. **Test:** `tools/shop_ui_test.tscn` (212
kontrol; 4 pencere + A36 payı, SATIN AL üstünden gerçek sürükleme/fling/
dokunuş dizileri, kayıt byte'ı geri konur; bekçi + `_exit_tree` kayıt
güvenlik ağı). **SATIN AL kaydırma geçişi (06.3, dbf9127):** iki kartın SATIN AL
butonu `UiKit.make_candy_button_scrollable` ile `MOUSE_FILTER_PASS` —
Button'ın varsayılan STOP'u basışı butonda durduruyordu, ScrollContainer
basışı hiç görmüyor ve parmak butonun üstündeyken kaydırma başlamıyordu
(A36'da ölçüldü: 0 px). PASS ile olay ScrollContainer'a da ulaşır (Koleksiyon
kartıyla aynı desen); kaydırma başlayınca BaseButton basışı iptal eder
(`pressed` yayılmaz — sürükleme onay açamaz), kart `NOTIFICATION_SCROLL_
BEGIN`'de `UiKit.release_candy_button` ile yazı dudağı + 0.94 ölçeği bırakır.
Temiz dokunuş yine tam bir `pressed` → onay. Cihazda yeniden doğrulandı
(güç/skin SATIN AL: yavaş sürükleme ≈640 / ≈748 px, fling içeriğin sonuna kadar, dokunuş tek
onay). **Çekim:** `tools/shop_shots.tscn -- <dir> [GxY] [safe=61]`
(17 durum × 4 boyut + A36 simülasyonu; 05 için gerçek satın alma yolu
koşar, kayıt sonda AYNEN geri yazılır). Sanat üretilmedi; yeni asset yok.

**05.1 görsel cila (2026-09-17, tek odaklı pas — yeniden tasarım DEĞİL):**
kompozisyon (2 sütun grid, ScreenTopBar, bölüm plakaları, onay akışı) ve
tüm durum/ekonomi kuralları aynen; yalnız malzeme zenginliği ve ürün odağı.
Kart 328×**384** (372'den: içerik büyüdü, ölçüm §16.2). Skin önizlemesi
**164** (140'tan +%17), güç sanatı **96** (88'den +%9), SATIN AL **60**
(64'ten — hâlâ ≥ 48; buton kartı daha az domine eder). Kart yüzü
`UiKit.card_face`: gövdenin ilk çocuğu (içeriğin ALTINDA), `clip_contents`
ile gövde dikdörtgeninde tutulan beyaz düşük-alfa radyal ışık (üst-orta,
ürün sanatının arkası hafif aydınlık; sert kenar yok) + `popup_light`
kavisli üst gloss bandı — krem büyük yüzey düz okunmaz, gövde tonu korunur.
Skin kartında karakterin arkasında rarity renginde düşük-alfa radyal hale
(Common lavanta .14 / Rare .17 / Epic .18 / Legendary altın .24); Rare halka
beyaza %25 (eski %42 soluk kalıyordu), Epic %22; Common/Legendary aynen.
Güç kartı stok rozeti kartın köşesinden **kuyunun sağ üst omzuna** taşındı
(gameplay madalyonunun ×N rozetiyle aynı yer; krem halka 3 px + erik temas
gölgesi). Amaç metni satır aralığı 3. Bölüm plakası 4 px koyu lavanta dudak
(`SECTION_LIP`) + halka dudağı sarar + gloss .38 + küçük parlama noktası;
satır 48. Onay: sunum 190 (172'den), güç kuyusu 164/118, skin önizleme 184
+ rarity halesi; kurdele 60 px içeri çekildi ve kapat X'i krem halka + erik
gölgeyle köşeye oturdu (`seat_modal_close`, yalnız Mağaza — paylaşılan
`modal_frame` Mola/Bonus Sandık'ta değişmedi). QA: `build/qa_m8.6-05.1/`.

**A36 cihaz kapısı (2026-09-17, 6baafbd ağacı, Samsung SM-A366B 1080×2340):**
native'de üst satır punch-hole altında ve kaydırmada piksel-sabit, bölüm
plakaları/kartlar/rarity halkaları/TAKILI–SAHİPSİN ayrımı okunur, +%17
önizleme cihazda net kazanç (taç/fiyonk kırpılmadı), haze bandı α .94
altında kart hayaleti ~%6 (kolda görünmez, değiştirilmedi); yavaş kaydırma +
hızlı fling sonrası üst kare 0 px farklı, SATIN AL üstünden başlayan swipe
onay açmadı, son sıra jest alanının 130 px üstünde; Legendary'de 10 s boşta
yalnız pırıltı pikselleri değişti (PSS sabit). Geçici kayıtlarla: basılı
durum, onay (X kurdeleye binmiyor), Android geri önce onayı kapatır, güç
satın alma 335→215→35 (stok +1, tek transaction), stok 0 alınabilir
(1350→1250), Hamur yetmiyor (35): onay yok + pembe plaka + kayıt md5 aynı,
skin 1500→1350 + auto-equip yok + SAHİPSİN'e döner, SAHİPSİN/TAKILI
dokunuşu hiçbir şey yapmaz, Legendary onayı; rotalar (Home madalyon / Home
"+" / Harita "+" / Koleksiyon "Mağazaya Git" / eski sekme çubuğu) tek örnek.
logcat: 0 SCRIPT ERROR / 0 E godot / 0 res:// / 0 shader / 0 FATAL / 0 ANR.
Owner kaydı byte-identical geri kondu (md5 597d50ac…); doğrulama açılışı
yalnız günlük ödülü yazdı (80→95, seri 4 — normal davranış). Cihaza özel
kusur yok, kod değişmedi. Ayrıntı: `build/qa_m8.6-05.1/device/DEVICE_GATE_NOTES.md`.

### 16.1 Kompozisyon (720 tuval, yükseklik serbest)

| Bölge | İçerik |
|---|---|
| **ÜST** (`ScreenTopBar`, sabit: `safe_top` + 14, 56 px satır, 24 px kenar) | sol `home_icon_button("back")` → Ana Sayfa · ortada pembe `HeaderRibbon` "MAĞAZA" · sağ Hamur `home_pill` **"+" YOK** (`with_add = false`: Mağaza zaten Home/Harita "+"ının hedefi; kendine giden ölü rota olmasın). Altında koyu çivit haze: satır boyunca **düz bant** (`WORLD_INDIGO` α .94 — kayan kart satırın altında OKUNMAZ) + 36 px solma (`HAZE_FADE`; offset `_layout`'ta satır yüksekliğine göre). İlk plaka solmanın dışında başlar (`CONTENT_TOP_GAP = HAZE_FADE`). |
| **İÇERİK** (`ScrollContainer`, tam ekran, çubuk gizli, yatay kapalı; `MarginContainer` 24 / üst `bar.height() + 36` / alt `64 + safe_bottom`) | `UiKit.section_header("GÜÇLER")` (44 px plaka + 4 px dudak = 48 satır: iki yanda 4 px açık lavanta çizgi, ortada `PanelShopSection` koyu lavanta `title_oval` + altında koyu lavanta dudak (`SECTION_LIP`, candy puff) + açık halka (dudağı da sarar) + erik gölge + gloss .38 + sol üstte küçük beyaz parlama noktası, Baloo 22 beyaz; MAĞAZA kurdelesinin altında ikincil, dar ve kompakt) → `GridContainer` 2 sütun (h 16 / v 20): 4 × `ShopPowerCard` → 22 px → `section_header("SKİNLER")` → 2 sütun: 20 × `ShopSkinCard` (katalog sırası: rarity + id). Kart 328×384 (05.1); 24 + 328 + 16 + 328 + 24 = 720. Sekmeye her girişte kaydırma en üste. |
| **ZEMİN** | `ShellBackdrop` Home ayarında (gece modulate `(0.80, 0.78, 0.94)`, karartma α .30, alt solma .70) + Harita'nın radyal erik vignette'i (α .30). Kartlar dünyanın üstünde oturan krem candy nesneler. |
| **ALT** | sekme çubuğu YOK. |

Dikey ritim 720×1280 (VBox ayrımı 12 her öğe arasında; 05.1 ölçüleri): bar 70 →
GÜÇLER 106–154 (44 plaka + 4 dudak) → güçler 166–550 / 570–954 → 22 px boşluk →
SKİNLER 1000–1048 → ilk skin sırası 1060'ta başlar (ilk ekranda ~220 px'i
görünür, kaydırmaya davet). 720×1560 (ve 1080×2340) aynı kompozisyon, bir skin sırası fazla; 540×960
0.75 ölçek. A36: satır 61 px payın altına iner, haze bandı payı kapatır.

### 16.2 `ShopPowerCard` anatomisi (328×384)

Arkadan öne: erik `popup_glow` gölge (16/6/16/26 taşma, α .34) → açık lavanta
`frame_round20` halka (+5) → 2 px erik kontur (`LAVENDER_DEEP` α .5 — krem
gövde açık halkanın içinde yüzmesin) → lavanta-krem `card_bevel_soft` gövde
(`PanelShopCardPower` `TRAY_CREAM`: gameplay güç tepsisinin tonu, kozmetik
kartlardan ayrık; 16/14/16/20 iç pay) → **kart yüzü** (`UiKit.card_face`,
05.1: gövdenin ilk çocuğu, içeriğin altında; `Clip` gövde dikdörtgeni —
beyaz radyal ışık `popup_glow` α .34, merkez gövde yüksekliğinin %24'ünde,
genişlik gövde + 2×24, yükseklik %80 → `popup_light` üst gloss bandı α .58,
7/5 iç pay, 28 px) → sütun: **candy kuyu** (`UiKit.
candy_well`, 130 px: gücün vurgu renginde geniş düşük-alfa hale (α .30) →
erik temas gölgesi → vurgu renginin koyusu 6 px alt oturak → açık lavanta
halka 6 px → renkli yüzey (`PowerUp.ACCENTS`: pembe/altın/gök/yeşil) → alt
gölge + üst gloss → **owner güç sanatı 96 px**, picto YOK; kuyunun sağ üst
omzunda **altın `Badge` "Stok ×N"** (72×30, Baloo 16; erik temas gölgesi +
3 px krem halka + rozet düz bir sarmalayıcı Control içinde kardeş — kuyunun
çocuğu, kuyu dikdörtgeninden 14 px sağa / 2 px yukarı taşar; gameplay
madalyonunun ×N rozetiyle aynı yer ve dil, kart köşesinde yüzen etiket
değil) → Baloo 24 ad (`LabelSection`) → 2 satır Nunito 17 amaç, satır aralığı
3, min 54 (gerçek mekanik: "Seçtiğin dumpling'i yok eder" / "bir üst
seviyeye çıkarır" / "Tahtayı sarsar, parçalar karışır" / "Küçük
dumpling'leri (1–2. boy) temizler") → fiyat satırı (Hamur 26 + `LabelPrice`
"120 Hamur") → 6 px → **SATIN AL** `UiKit.candy_button` (296×60:
`ButtonPrimary` cyan `btn_normal` (orta satır gerilir) + erik gölge +
`title_oval` açık halka + üst gloss; yazı çocuk Label — Button kendi yazısını çocuklardan önce çizer, gloss
soldururdu; basınca yazı 3 px iner + UiMotion 0.94). Ölçülen içerik minimumu
381 ≤ 384 (testle). Stok 0 bir mağaza durumu DEĞİL: ürün Hamur yettiği
sürece satılık. Fiyat `PowerUpEconomy.price`, stok `SaveManager.powerup_count`.

### 16.3 `ShopSkinCard` anatomisi (328×384)

Aynı gövde reçetesi (krem `PanelShopCard` + `card_face`); farklar: **rarity
halkası** (Common `LAVENDER_LIGHT`, Rare `RARITY_RARE`→beyaz %25, Epic
`RARITY_EPIC`→beyaz %22 + lavanta hale α .34, Legendary `GOLD` + geniş
`GOLD_BRIGHT` hale α .65 + satılıkken hafif altın-krem gövde (`CREAM`→
`GOLD_BRIGHT` %12) + 4 köşe-simetrik sinüs pırıltısı yalnız önizleme
alanında — RNG yok, ekran `_process`'i `tick_sparkles` ile besler); sol üstte `rarity_tag`
(trapez); **sahne 184 px**: karakterin arkasında rarity renginde radyal
candy hale (`popup_glow` 236, Common `LAVENDER` α .14 / Rare .17 / Epic .18 /
Legendary `GOLD` .24 — kartın içinde kalır) → `TRAY_CREAM` `item_circle_inner`
kuyu 152 → **`SkinSwatch` 164 px** (05.1, +%17; kartın üst yarısına hâkim,
%6 iç payla saç/fiyonk/taç kırpılmaz; 8 px aşağı: rarity etiketi sanat
kutusuna değmez — testle) (`setup(entry, true)`: kilitli skin de FINAL
önizleme + kilit rozeti — canlı önizleme yolu, yeni sanat YOK); **Baloo 26**
ad (sanatın altında, diğer metinlerden güçlü); **fiyat yuvası 32 px**
(kilitlide "150 Hamur"; sahip olunanda Nunito 16 ipucu **"Koleksiyon'da
tak"** / takılıda **"Şu an takılı"** — kart çıkmaz sokak değil, yuva boş
kalmaz, durum plakası komşu SATIN AL hizasında); eylem yuvası 60 px: LOCKED →
SATIN AL / OWNED → `OwnedBadge` açık nane "✓ SAHİPSİN" (nane tik, erik yazı,
min 184×50) / EQUIPPED → `EquippedBadge` dolu nane "✓ TAKILI" (nane ailesi =
"senin"; lavanta-gri "pasif" ailesinden ayrık). Sahip olunan gövde
`PanelShopCardOwned` (`CREAM_DEEP`, bir ton geri vanilya). Durum `SkinEntry` tek kaynak; **Mağaza skin TAKMAZ**
(Koleksiyon takar), satın alınan skin SAHİPSİN'e döner, takılı değişmez.

### 16.4 Satın alma durumları ve geri bildirim

| Durum | Sunum |
|---|---|
| NORMAL | cyan SATIN AL (296×60), fiyat koyu altın |
| BASILI | buton koyu gövde + yazı 3 px aşağı + 0.94 squash (`UiMotion.attach_press`) |
| HAMUR YETMİYOR | `ButtonBuyLocked` soluk cyan (`CYAN_MUTED`) gövde + lacivert-mor yazı — hâlâ satın alma butonu okunur; fiyat **`PINK_DEEP`** (koyu altınla karışmaz), Hamur ikonu α .6; buton `disabled` DEĞİL — dokununca **onay AÇILMAZ**, kart 220 ms sallanır (±2.2°), `ui_invalid` + hafif titreşim, pembe `PanelShopToast` "Hamur yetmiyor · N Hamur'un var" **kartın hemen altında** (ekrana sığmazsa üstünde). Bedava Hamur / reklam rotası YOK. |
| ONAY | `UiKit.modal_frame("Satın Al", 560)` + `UiKit.seat_modal_close` (05.1: kurdele 60 px içeri, kapat X'i krem 4 px halka + erik gölgeyle gövde köşesine oturur, kurdele kuyruğuna binmez — yalnız Mağaza): ürün sunumu (190 px alan; güç: `candy_well` 164/118 / skin: rarity halesi + kuyu 168 + `SkinSwatch` 184 + rarity etiketi) → Baloo 30 ad ("Bomba ×1") → açıklama ("Stok ×3 → ×4" / "Rare skin · kalıcı, bir kez alınır") → Hamur 36 + Nunito 28 fiyat → Nunito 17 **"Bakiye 335 → 215"** (işlem şeffaf) → **SATIN AL** `ButtonCTA` (88) → Vazgeç `ButtonSecondary`; kapat / karartma / Android geri = Vazgeç, hiçbir şey harcanmaz. Onay yalnız Hamur yetiyorken açılır. |
| BAŞARI | kanonik tek transaction (`PowerUpEconomy.purchase` / `Shop.purchase` → `SaveManager.purchase_*_with_dough`, tek `save_game`) → `ui_purchase` + orta titreşim → kart `celebrate()`: 1.04 pop + stok rozeti 1.25 pop + 5 sabit açılı yıldız pırıltısı (güç) / önizleme 1.12 pop (skin) → bakiye pill'i pop → nane plaka (lacivert yazı, `EquippedBadge` dili) kartın altında: "Bomba ×1 alındı · Stok ×4" / "İspanak alındı · Koleksiyon'da tak". Bütün kartlar `refresh()` (yetmiyor durumları anında). |

Geri bildirim plakası (`PanelShopToast` `title_oval` + açık halka + erik
gölge + gloss, Baloo 21) ilgili kartın 12 px altında belirir (sığmazsa
üstünde; kart yoksa alt kenardan 150 + `safe_bottom` yukarıda), 34 px
yükselip söner (`UiMotion.toast`).

### 16.5 Rotalar

| Kontrol | Rota |
|---|---|
| Home MAĞAZA madalyonu / Home Hamur "+" / Harita Hamur "+" / Koleksiyon Hamur "+" | `_show_tab(3)` — tek Mağaza örneği, çubuk yok |
| Koleksiyon kilitli skin "MAĞAZAYA GİT" (M8.6-06) | `_show_tab(3)` + `ShopScreen.focus_skin(id)`: hedef skin kartı üst satırın altına kaydırılır + 1.03 pop (son kartlarda içerik sonuna kadar); Mağaza kompozisyonu / satın alma akışı değişmedi |
| Geri | `home_requested` → `main._on_home_requested` → Ana Sayfa |
| Android geri | `handle_back()`: onay açıksa kapanır; değilse `main._notification` → Ana Sayfa (ayarlar açıksa önce ayarlar; gameplay politikası aynen; çıkış yok) |

Mağaza Hamur'a doğrudan DOKUNMAZ (`add_dough` / `spend_dough` /
`data["dough"]` / `grant_*` / `equip_skin` / `save_game` yok — testle);
fiyat hardcode yok. **Gelecek Billing seam'i:** gerçek para Güç Paketi
(GAME_DESIGN §5.7.4, ×3/×6/×12 taslağı) gelirse GÜÇLER bölümünün altına
üçüncü bir `section_header` + aynı kart ailesinden bir "paket kartı" girer;
ekran yapısı ve `ShopPowerCard` değişmez. Şimdi YERLEŞTİRİLMEDİ.


---

## 17. Production Koleksiyon — Squishy albümü + parça detayı (TASK/044 Collection V1; M8.6-06 temeli)

**Owner kararı (TASK/044):** gameplay skinleri EMEKLİ (GAME_DESIGN §5.3) —
Koleksiyon artık bir **koleksiyon albümü**: kart albümün kendisi, dokunulan
parça büyük **detay penceresinde** incelenir; parça gameplay'i değiştirmez,
"TAK / TAKILI" yok, "Varsayılan" kartı yok. Mağaza kopyası DEĞİL (satın alma
yok), dashboard DEĞİL (dünya görünür). M8.6-06 malzeme ailesi, kart bileşeni
ve A36'da doğrulanmış kaydırma / dokunma davranışı korundu.

**Kod:** `scripts/ui/collection_screen.gd` (albüm + detay + değiştirme adımı),
`scripts/ui/collection_skin_card.gd` (`CollectionSkinCard`, tek kart),
`scripts/ui/collectible_stage.gd` (`CollectibleStage` — rarity halesi + candy kaide
+ nefes alan GERÇEK sanat; detayda ve Profil vitrininde ortak),
`scenes/ui/collection_screen.tscn`; `ScreenTopBar` (`with_add = true`);
`SkinSwatch.lock_badge_ratio`; `UiKit.modal_shell`; `ShopScreen.focus_skin`.
**Tema:** `PanelCollectionCard`, `PanelCollectionCardLocked`. **Test:**
`tools/collection_ui_test.tscn` (205 kontrol: albüm başlığı, detay durumları,
vitrin eylemleri + tek yazma, açık değiştirme adımı, rotalar, 7 pencere — 320 /
360 / 390 / 540 / 720 / 1080 genişlik — + A36 payında albüm ve dört detay durumu
kırpma / çakışma ölçümü) + `tools/collection_rework_test.tscn` (kurallar / göç /
kanonik gameplay). **Çekim:** `godot --resolution GxY --path .
res://tools/collection_shots.tscn -- <dir> [GxY] [safe=61]` (15 durum; xvfb'de
`--resolution` şart — çalışma anı `window_set_size` yok sayılır, kare 720×1280 kalır).

### 17.1 Kompozisyon (720 tuval, yükseklik serbest) — dört bölge

| Bölge | İçerik |
|---|---|
| **ÜST** (`ScreenTopBar`, sabit: `safe_top` + 14, 56 px satır) | geri → Ana Sayfa · pembe "KOLEKSİYON" kurdelesi · Hamur `home_pill` + nane "+" → Mağaza. Çivit haze yalnız satır bandında. |
| **ALBÜM BAŞLIĞI** (sabit, satırın 10 px altında, 24 px kenar, 128 px) | Home pill dili tek candy plaka (koyu lavanta `frame_round20` + açık halka + erik gölge + gloss): "KOLEKSİYON" + **N/20** (20/20: altın sayı + owner yıldızı) · sağda altın **VİTRİN N/3** çipi · nane ilerleme rayı (20/20 `ProgressBarGold`, ödül YOK) · dört rarity sayaç çipi (YAYGIN 3/8 · NADİR 2/6 · EPİK 1/4 · EFSANEVİ 0/2; rarity sözlüğü renkleri). |
| **ALBÜM** (`ScrollContainer`, başlığın altından tabana) | rarity bölüm plakaları + 3 sütunlu ortalı `HBoxContainer` sıraları (h 12 / v 12; 24 + 3×216 + 2×12 + 24 = 720; eksik son sıra ortada) — 8 / 6 / 4 / 2 kart, katalog sırası. Başlık altı dikişi (çivit gölge bandı). Sekmeye her girişte kaydırma en üstte; görünmezken kazanılan parça açılışta albümde öne alınır (kart pop). |
| **DETAY** (karta dokununca; tam ekran karartma + `modal_shell("SQUISHY", 600)`) | hero: `CollectibleStage` 300×282 (Legendary bloom, rarity halesi, kaide, 6 yıldız, nefes) · gövde: KOLEKSİYON PARÇASI künyesi · ad (Baloo 34) · rarity etiketi + durum çipi (KİLİTLİ lacivert + kilit / SAHİPSİN nane + tik / VİTRİNDE altın + yıldız) · kısa not · (dolu vitrinde) değiştirme adımı · altlık: bir hâkim eylem (+ gerekirse ikincil). X / karartma / Android geri kapatır. |

### 17.2 Durumlar ve eylemler (SkinEntry tek kaynak)

| Durum | Kart | Detay |
|---|---|---|
| KİLİTLİ | buzlu gövde + sanat %14 soğuk buz + owner kilit rozeti (gerçek final sanat — M8.5-14 / M8.6-06 owner kararı, silüet yok); kartta fiyat YOK | KİLİTLİ çipi · "Henüz keşfedilmedi. Sandıklardan çıkabilir ya da Mağaza'da N Hamur." · **MAĞAZAYA GİT** (→ `shop_skin_requested(id)` → Mağaza + `focus_skin`; Koleksiyon satın ALMAZ) |
| SAHİP | krem gövde, rarity halkası, durum satırı boş | SAHİPSİN · **VİTRİNE EKLE** (cyan) |
| VİTRİNDE | altın **VİTRİNDE** yıldız plakası (krem yüzün içinde) | VİTRİNDE · ilk yuvada: avatar notu + **VİTRİNDEN ÇIKAR** (lavanta); 2./3. yuvada: **AVATAR YAP** (cyan) + **VİTRİNDEN ÇIKAR** |
| SAHİP + vitrin DOLU | — | not "Vitrinin dolu (3/3)…"; VİTRİNE EKLE → **açık değiştirme adımı**: "VİTRİN DOLU · 3/3" + "Hangisinin yerine koyalım?" + üç yuva kutusu (164×200: AVATAR / 2. YUVA / 3. YUVA rozeti, önizleme, ad) + yalnız **VAZGEÇ**. Kutuya dokunmak yeni parçayı O yuvaya koyar (`showcase_replace`), diğerleri yerinde. Sessiz / rastgele değiştirme YOK; VAZGEÇ / geri hiçbir şey yazmaz. |

Yazma yalnız detay eylemlerinden, yalnız kanonik `SaveManager.showcase_add /
_remove / _replace / _make_first` ile (her biri tek `save_game` + tek
`showcase_changed`); kart ve sahne kayda yazmaz. **Çift dokunuş kilidi
(inceleme):** birincil buton her yazmadan sonra anlam değiştirdiği ve pencere
yeniden ortalandığı için her detay eyleminden (değiştirme adımına giriş dahil)
sonra 350 ms eylem kilidi — hızlı ikinci dokunuş AVATAR YAP / ÇIKAR / yuva
seçimine düşmez; Android geri kilide takılmaz. Detay AÇILIRKEN de kısa parmak
yatışması var (Main, 300 ms — §22.3): karta çift dokunuşun ikincisi karartmaya
düşüp detayı hemen kapatmaz (A36 kapısı). Aynı sekmede tazeleme (günlük
pencere kapanışı, Hamur yenilemesi) açık detayı **korur**; sekmeden çıkınca
detay kapanır. **Otomatik günlük pencere detay açıkken açılmaz** (TASK/045.1,
Main kapısı `CollectionScreen.is_detail_open`; pencere "due" kalır, detay
kapandıktan sonraki sekme geçişi / öne dönüşte açılır). Başarı: sanat pop + 8 altın
yıldız patlaması (`Fx`), kart plakası pop, `ui_equip` sesi (id tarihsel) +
hafif titreşim. Koleksiyon'da `purchase` / `spend_dough` / `add_dough` /
`grant_skin` / `save_game` / `data[` / `equip_skin` / `TAKILI` yok (kaynak
taramasıyla testli).

### 17.3 `CollectionSkinCard` anatomisi (216×220)

Stilsiz `Button` (`MOUSE_FILTER_PASS`, `UiMotion.attach_press`, kaydırma
başlayınca `UiMotion.release`); arkadan öne: Legendary altın / Epic mor hale →
erik gölge → rarity halkası (+4) → 2 px erik kontur → gövde (`card_bevel_soft`,
10/8/10/22; Legendary altın-krem) → kart yüzü → sahne 130 (rarity renginde düşük
alfa hale 176 → `TRAY_CREAM` kuyu 110 → `SkinSwatch` 124 px gerçek sanat) →
Baloo 19 ad → durum satırı 26 (**VİTRİNDE** altın plaka | boş). Legendary'de 4
köşe pırıltısı (ekran `_process`'inden). Seçim halkası ve TAKILI plakası
KALDIRILDI (TASK/044). Kart yalnız `selected(id)` yayar.

### 17.4 Rotalar

| Kontrol | Rota |
|---|---|
| Home KOLEKSİYON madalyonu · Profil KOLEKSİYONA GİT / boş yuva | `_show_tab(2)` |
| Profil dolu vitrin yuvası | `_show_tab(2, false)` + `open_detail(id)`, sonra otomatik günlük pencere denemesi (detay açıksa kapı tutar — TASK/045.1) |
| Geri | → Ana Sayfa |
| Android geri | değiştirme adımı → detaya; detay → kapanır; yoksa Ana Sayfa |
| Hamur "+" | → Mağaza |
| Kilitli MAĞAZAYA GİT | → Mağaza (`_show_tab(3, false)`: detay yüzünden ertelenen otomatik günlük pencere bu hedefli geçişte açılmaz — TASK/045.1) + `focus_skin(id)` |

### 17.5 Performans

Kartlarda `_process` yok; yalnız ekran işler (görünürken, Legendary
pırıltıları) ve detay sahnesi (nefes + yıldız sönümü, yalnız görünürken).
Detay tek örnek (kurulur, gizlenir; her açılışta yeniden kurulmaz).

> **Tarihçe (M8.6-06 → TASK/044 ile kalktı):** üstte sabit bir "vitrin"
> (seçili skin candy kaide üstünde, ad + etiket + TAK / ✓ TAKILI / MAĞAZAYA GİT +
> KOLEKSİYON N/20 pill'i), karta dokunmanın yalnız **seçmesi**, TAK ile kanonik
> `equip_skin`, galerinin en üstünde "Varsayılan / ORİJİNAL" taban şeridi (21
> seçenek) ve kartlarda cyan seçim halkası + nane TAKILI plakası vardı. A36 cihaz
> kapısı (06.2, 2026-09-17) o sürümde geçti; kaydırma / aynı-kare basış
> düzeltmeleri (06.2 / 06.3) aynen korunuyor.

---

## 18. İkincil UI denetimi — pencereler ve round sonu (M8.6-07, AUDIT)

**Kapsam:** Home / Harita / Mağaza / Koleksiyon / gameplay HUD onaylı referans;
kalan **yedi** runtime yüzeyi (hepsi `main.gd` `_ready`'de bir kez kurulan
`CanvasLayer`) + Mağaza onayı (referans) denetlendi, yeniden tasarım YAPILMADI.
Kanıt: `tools/secondary_ui_shots.tscn` (48 durum × 4 pencere + A36 simülasyonu,
kayıt byte'ı geri konur) → `build/qa_m8.6-07/` (envanter, ekran ekran denetim,
bağımlılık haritası, yol haritası, contact sheet'ler).

**Üç pencere iskeleti var (kod gerçeği):**

| İskelet | Kullanan | Karar |
|---|---|---|
| **A** `UiKit.modal_frame` (§5 `PanelModal` + kurdele + pembe kapat) | Mola, Bonus Sandık, Mağaza onayı (yalnız Mağaza'da `seat_modal_close`) | production; kapat halkası varsayılan olmalı, owner tepeliği (§10) seçenek |
| **B** M8.5-08 candy panel (`panel_candy.png` 600×540/560/650/770'e gerilmiş + `panel_candy_crown` + boş `ModalPanel`) + `CandyButton` mavi yıldızlı pill CTA | Günlük, Ayarlar, Devam, Refill | emekli: doku 9-slice değil (Refill %34 dikey gerilme), CTA ailesi §6'da yasak, birincil/ikincil aynı buton |
| **C** M8.5-10 koyu `PanelContainer` (`SB_surface`) + `CardPanel` + tema varsayılan neon `Button` | Round sonu | emekli: oyundaki son koyu M8.5 sayfası, HUD durum plakası içinden okunuyor |

**Ölçülen kusurlar (özet; ayrıntı build/qa_m8.6-07/SECONDARY_UI_AUDIT.md):**
Ayarlar'da Gizlilik → Göster metni sabit çerçeveden TAŞIYOR (sürüm satırı +
Kapat panel dışında, her boyutta); Round sonu sandık başlıkları İngilizce
(`ChestReward.title` → `rarity_name`), 80 px sandık kartı ödül anı vermiyor,
panel yalnız aşağı büyüyor (3 sandıkta CTA'lar kap dudağında, 4+ ödülde
ekran dışı, kaydırma yok), "Level listesi" etiketi eski (rota Harita); Devam:
"Bitir" ile "DEVAM ET" aynı pill, talep durumunda hiyerarşi tersine dönüyor;
Refill: üç aynı CTA; Mola/Bonus Sandık: kapat X kurdele kuyruğunda (05.1
yalnız Mağaza'ya uygulandı). Tipografi ailesi her yerde Baloo/Nunito (sistem
font yok); sorun rol/boyut/büyük-küçük harf. Android geri matrisi: tek boşluk
Refill (yok sayılıyor; beklenen = Kapat).

**Yol haritası (bağımlılığa göre, `build/qa_m8.6-07/SECONDARY_UI_ROADMAP.md`):**
**M8.6-08** modal shell v2 (`modal_frame`: oturmuş kapat varsayılan, tepelik,
kahraman sanat yuvası, taşmayan/kaydırılabilir gövde, tek açılış hareketi) +
Ayarlar (`settings_row`, picto + `switch_toggle`) + Günlük (7 günlük seri
şeridi, ödül çipi) + Mola/Bonus Sandık kapat oturması → A36 kapısı.
**M8.6-09** Round sonu / level tamam / kayıp + sandık reveal (`RewardCard`
+ mevcut `RewardGem`, Türkçe rarity, HARİTA CTA'sı; reveal zamanlaması, ses,
haptik, `Main` sözleşmesi aynen) → A36 kapısı. **M8.6-10** Devam + Refill
(shell v2, `UiKit.cta` iki satır, birincil/`ButtonPurchase`/ikincil
hiyerarşisi; 2 devam/round ve 1 refill/gün politikası, token, sağlayıcı
seam'i DEĞİŞMEZ) + `CandyButton` CTA / candy panel sahneleri / M8.5 rollerinin
emekliye ayrılması → A36 kapısı. Genel onay (`ConfirmationModal`) için kanıt
yok; "Ana Menüye Dön" onayı owner kararı.

---

## 19. Pencere iskeleti v2 + Ayarlar + Günlük + Mola/Bonus Sandık cilası (M8.6-08) — A36 CİHAZ KAPISI GEÇTİ (3d682e6)

**Kod:** `scripts/ui/ui_kit.gd` (`modal_shell`, `modal_relayout`,
`modal_body_cap`, `set_modal_height_cap`, `attach_dim_close`, `settings_row`,
`settings_divider`, `_seat_close`), `scripts/ui/streak_strip.gd`
(`StreakStrip`), `scripts/ui/settings_panel.gd` + `.tscn`,
`scripts/ui/daily_reward_popup.gd` + `.tscn`, `scripts/ui/pause_menu.gd`,
`scripts/ui/bonus_chest_info.gd`, `scripts/main.gd` (tek koruma satırı).
**Test:** `tools/secondary_modal_ui_test.tscn` (102). **Çekim:**
`tools/secondary_ui_shots.tscn -- <dir> [GxY] [safe=61] [groups=daily,chest,settings,pause,generic]`
→ `build/qa_m8.6-08/` (before = M8.6-07 denetim kareleri, after/final 21
durum × 4 pencere + A36, contact sheet'ler). Tema **değişmedi** (yeni
variation yok); `modal_frame` **değişmedi**.

### 19.1 `UiKit.modal_shell` anatomisi (shell v2)

`modal_shell(title, width = 560, header = &"ribbon" | &"heading", topper,
closable, glow)`; meta: `body`, `footer`, `close_button`, `ribbon` /
`heading`, `topper`, `scroll`, `body_host`, `panel`, `column`, `fade`,
`body_scrolls`.

| Katman | Malzeme | Not |
|---|---|---|
| parıltı | `popup_glow` `GLOW_SUBTLE` (−70 px) | modal_frame ile aynı |
| gövde | `PanelModal` (`popup_body` krem, iç pay 36/56/36/36) | üst 56 = kurdele/tepelik payı |
| gloss | `popup_light` α .5, üst 33 px | |
| sütun | VBox: [`heading`] / `body_host` / `footer` | ayrık 12 |
| `body_host` | düz Control: tam dikdörtgen `ScrollContainer` (dikey `SHOW_NEVER`, yatay kapalı, stil boş) + altta 40 px krem solma bandı (`fade`, yalnız kaydırılabilirken) | band ScrollContainer'ın çocuğu OLAMAZ (her çocuğu içerik sayar) |
| `body` | VBox, ekranın içeriği | kaydırılan tek bölge |
| `footer` | VBox (ayrık 8), CTA alanı | **hiç kaydırılmaz**; boşsa gizli |
| kurdele | `HeaderRibbon`, iki yandan **60 px** içeride, −34/+46 | `header = &"ribbon"` (Mola, Bonus Sandık; Mağaza onayı ile aynı ölçü) |
| başlık | `LabelTitle` 32 ortalı, gövde içinde | `header = &"heading"` (Ayarlar, Günlük) |
| tepelik | `panel_candy_crown.png` 300×96 (1024×328, oran korunur), −62 px taşma | owner kimlik katmanı (§10) |
| kapat | `ButtonRoundIcon` 64, sağ üst köşe (−40/+24, −26/+38), **her zaman oturmuş** (`_seat_close`: erik temas gölgesi + krem halka +4, 05.1 reçetesi) | kurdele kuyruğuyla kesişmez (testle) |

**Boyut sistemi.** Pencere içeriği kadar büyür (min = doğal gövde). Tavan:
`modal_body_cap` = tuval yüksekliği − `safe_top` − `safe_bottom` −
2 × `MODAL_OUTER_MARGIN` (36) − tepelik/kurdele taşması − krom (panel iç
payları + başlık + altlık + aralar). Doğal gövde tavanı aşarsa **gövde
kaydırılır** (`body_host` yüksekliği = tavan, en az `MODAL_BODY_MIN` 160),
metin küçültülmez, altlık yerinde kalır. `set_modal_height_cap(frame, h)`
pencere toplam yüksekliğini dışarıdan sınırlar (test / prova). Not:
`canvas_items` + `expand` tuvali hiçbir pencerede 1280'in altına indirmez
(540×960 = 720×1280'in 0.75'i), yani gerçek en kısa durum 1280'dir;
Gizlilik açık Ayarlar (≈ 700 px) ona sığar, kaydırma yalnız daha kısa
tavanda devreye girer (`secondary_modal_ui_test` 640 tavanıyla kanıtlar).

**Karartma.** `UiKit.attach_dim_close(dim, callback)`: tüm ikincil
pencerelerde TEK anlam — parmak/tık **bırakılınca** (basışta değil);
dokunmadan üretilen emülasyon fare olayı (`device == -1`) atlanır (bir dokunuş
iki kez tetiklemez); karartma `STOP` (arkadaki ekrana tıklama sızmaz —
Ana Sayfa OYNA'nın üstüne tık Harita'ya gitmez, testle). Renk her yerde
`Color(0.05, 0, 0.06, 0.62)` (değişmedi).

**Z-order.** Ayarlar katman **13** (Mola/Günlük/Sandık 12'nin üstünde):
Ayarlar ile Mola bir arada görünürse Ayarlar önde, Mola karartmanın arkasında
etkileşimsiz. `Main.open_pause_menu` Ayarlar açıkken mola AÇMAZ (tek odak
kuralı; dokunma yolu zaten karartmayla kapalıydı, kod yolları da kapandı).
Ayarlar kapanınca mola açıksa board donuk kalır (değişmedi).

**`modal_frame` (M8.6-01) DEĞİŞMEDİ:** Mağaza onayı onu + `seat_modal_close`
ile kullanmaya devam ediyor; `seat_modal_close` gövdesi `_seat_close`'a
taşındı (aynı düğüm sırası/ölçü) — `generic_01/02` kareleri M8.6-07
denetimiyle 5 pencere yapılandırmasında **piksel piksel aynı** (PIL fark = 0).

### 19.2 Ayarlar (yeniden kurulum)

`modal_shell("AYARLAR", 560, heading, tepelik)`. Gövde (ayrık 4):
`UiKit.settings_row` × 3 (44 px lavanta yuvarlak kuyucuk + 26 px plum picto
`sound_on` / `vibration` / `info`, `LabelSection` 24 başlık, sağda kontrol),
aralarında 2 px lavanta `settings_divider`. Kart çerçevesi YOK. Anahtar:
`UiKit.switch_toggle` 96×52 (`SwitchOn` nane / `SwitchOff` lavanta-gri +
LayerLab topuz), **`MOUSE_FILTER_PASS`** (kısa tavanda gövde kaydırılırken
anahtardan başlayan sürükleme de kaydırır; BaseButton kaydırma başlayınca
basışı iptal eder, anahtar yanlışlıkla dönmez). Gizlilik: `ButtonSecondary`
132×58 Göster/Gizle → gövdede bir ton geri krem (`CREAM_DEEP`,
`frame_round20`) plaka + `LabelBody` 19 `TEXT_SECONDARY` metin (kanonik kopya
`PRIVACY_TEXT`, değişmedi). Altlık: `LabelCaption` `TEXT_TERTIARY` sürüm +
`ButtonSecondary` Kapat. **Eski taşma kusuru yapısal olarak kapandı**
(pencere içeriği kadar büyür; 720×1280 / 1560 / 540×960 / 1080×2340 / A36'da
metin, sürüm ve Kapat panelin içinde — regresyon kontrolü). Kayıt sözleşmesi
aynı: yalnız `set_sfx_enabled` / `set_haptics_enabled` (dokunuşta), açıp
kapamak yazmaz. Müzik anahtarı bilerek yok. X / Kapat / karartma / Android
geri → `close_panel` (Ana Sayfa aynen kalır, uygulama kapanmaz).

### 19.3 Günlük ödül (yeniden kurulum) + `StreakStrip`

`modal_shell("GÜNLÜK ÖDÜL", 560, heading, tepelik)`. Gövde (ayrık 8):
`UiKit.candy_well(icon_dough, PINK, 164, 118)` (Mağaza onayı ürün sunumuyla
aynı ölçek; Ana Sayfa Günlük madalyonuyla aynı pembe aile) + 4 sabit altın
pırıltı (owner yıldızı) + sanatın yavaş süzülmesi (tek loop tween, kapanınca
durur; `_process` yok) → `LabelPrice` 38 **"+15 HAMUR"** (durum modunda
`LabelPositive` 24 "Bugünkü ödülünü aldın") → altın `Badge` **"N. GÜN"** →
`StreakStrip` → not (`LabelWarning` "Serin kırılmıştı, sayaç sıfırlandı." /
`LabelCaption` "Yarın tekrar gel, seri devam etsin."). Altlık: `ButtonCTA` 88
**AL** (ödül) ya da `ButtonPrimary` 58 **TAMAM** (durum).

`StreakStrip` (Control, 7 düğüm 44 px, bugün ×1.14, 14 px iç pay, altında
1–7 numaraları `LabelCaption`, bağlantı çizgileri `_draw` ile arkada):
CLAIMED nane disk + beyaz tik; TODAY altın odak halkası + krem disk + soluk
yıldız (kutlanmamış) / altın disk + parlak yıldız (`mark_today`, pop 1.22);
FUTURE lavanta-krem disk. Segmentler: tamamlanan nane, bugüne gelen altın,
gelecek lavanta. Seri > 7: 7. düğümde altın `CountBadge` "+N". Gün başına
farklı ödül **icat edilmedi** (runtime her gün `DailyReward.DAILY_DOUGH`).

**Claim işlemi (değişmedi):** ödül `DailyReward.claim_if_new_day` ile
Main'in açılış / madalyon yolunda kayda yazılır (`record_daily_login` +
`add_dough`, tek Hamur + tek seri mutasyonu), pencere yalnız gösterir. **AL**
kutlamadır: bugünkü düğüm yıldız + kuyu pop + 8 yıldızlık 0.42 s patlama
(deterministik tween'ler, parçacık düğümü yok) → 0.48 s sonra `close_popup`
→ `closed` → `Main._on_daily_closed` → Ana Sayfa yenilenir (Hamur pill'i
kanonik yoldan güncellenir). AL kayda DOKUNMAZ (kaynak taramasıyla testli);
ikinci basış yok sayılır; Android geri / X / karartma kutlamayı beklemez.
Aynı gün ikinci açılış = durum modu, ödül tekrar verilmez.
**Karartma dokunuşu kapatır (M8.6-08'de eklendi)** — diğer Ana Sayfa
pencereleriyle aynı; `show_reward` / `show_status` / `close_popup`
imzaları aynı.

### 19.4 Mola / Bonus Sandık (dar cila)

Mola: `modal_shell("Mola", 560, ribbon)`; üç eylem altlıkta — `ButtonCTA`
DEVAM ET (play) / `ButtonSecondary` Yeniden Başlat (refresh) / ince ayraç /
`ButtonDanger` Ana Menüye Dön (home); "Oyun duraklatıldı." dolgu satırı
kalktı; X oturmuş; X ve karartma = devam (bırakışta). Eylemler, terk,
Android geri, onay penceresinin olmaması DEĞİŞMEDİ.

Bonus Sandık: `modal_shell("Bonus Sandık", 560, ribbon)`; owner sandık sanatı
altın `candy_well` (150/112, ödül rengi) içinde; kural metni elle satır kırma
yerine autowrap; `ProgressBarGold` 22 + `LabelStat` sayaç + `LabelCaption`
kalan; OYNA altlıkta. İlerleme kaynağı, rota, uygunluk DEĞİŞMEDİ. Not:
"Sandık hazır" dalı runtime'da erişilemez — tasarım gereği (`add_merges`
sayacı `% 75` saklar, sandık aynı çağrıda verilir; sayaç 75'e ulaşmaz),
mantık kusuru değil; dal güvenlik için duruyor.

### 19.5 A36 cihaz kapısı (M8.6-08.1, 2026-09-18, 3d682e6)

Samsung SM-A366B, Android 16, native 1080×2340 (density 450, cutout 92 px):
debug APK 45 579 140 B sızıntısız (build/tools/_visual_source/docs/md/py/zip/sh/
kayıt/logcat 0; dört pencere + `modal_shell` / `StreakStrip` / `UiToggle`
sembolleri paketlenmiş bytecode'da). Owner kaydı (670 B) yalnız görsel
gezinmede kullanıldı — açılış, oyunun kendi kanonik günlük yolunu koştu
(dünkü giriş → 5. GÜN, gerçek otomatik açılış cihazda görüldü), AL owner
kaydında hiç basılmadı, sonda byte-identical geri kondu ve oyun bir daha
açılmadı. Native bulgular: tepelik/oturmuş X/krem gövde keskin; Ayarlar
Gizlilik açıkken metin + sürüm + Kapat panelde (4 aç/kapa döngüsünde panel
üst kenarı 846/723 px sabit, kayma yok), anahtar dokunuşları yalnız
`sfx_enabled` / `haptics_enabled` yazdı, sürükleyip bırakma anahtarı
döndürmedi ve 0.94'te bırakmadı; X / Kapat / geri / OYNA üstüne karartma
dokunuşu tek kapanış, Home'a sızma yok. Günlük: 1 / 4 / 12 (+5 rozeti
kırpılmadı) / kırık seri durumları geçici kayıtlarla; claim yalnız açılış
yolunda tam bir kez (+15, seri +1, tarih), AL basış görseli + kutlama +
kapanış + Home yenileme, AL sonrası kayıt md5 aynı; sürükleyip bırakma claim
etmedi; ikinci açılış "Bugünkü ödülünü aldın" + TAMAM, Hamur sabit;
alınmış durumda yeniden açılış pencere açmadı; 10 s boşta metin/şerit/CTA
0 px, yalnız kuyu sanatı süzülüyor, PSS 331→326 MB. Mola: geri / X / DEVAM ET
devam, Yeniden Başlat / Ana Menüye Dön semantiği aynı; Bonus Sandık 10 / 49 /
74; tek odak: karartma altındaki HUD butonları ikinci pencere açmıyor;
Mağaza onayı cihazda değişmemiş. logcat: SCRIPT ERROR 0 / E godot 0 / res://
0 / shader 0 / FATAL 0 / ANR 0. Cihaza özel kusur YOK, runtime değişmedi.
Kapı sonrası masaüstü otomatik kapı 3d682e6'da ilk koşuda temiz.
Kanıt: `build/qa_m8.6-08/device/` (20 zorunlu kare + ek kareler, 4 contact
sheet, DEVICE_GATE_NOTES.md).

### 19.6 Taşınmayan yüzeyler (bilerek)

Round sonu M8.6-09'da (§20), Devam ve Refill M8.6-10'da (§21) taşındı — M8.5
iskeleti kalmadı; `CandyButton`, `panel_candy.png`, `UiPalette`, candy pill
dokuları ve `assets/visual/ui/icons/` M8.6-10'da **silindi** (§21.6). Mağaza
onayı `modal_frame`'de kaldı (cihazda onaylı; piksel eşdeğerliği kanıtlanmış
olsa da göç için sebep yok).

---

## 20. Production Round sonu — level tamam / kayıp / ödül reveal (M8.6-09) — DEVICE VERIFIED (A36)

**Kod:** `scripts/ui/round_result.gd` + `scenes/ui/round_result.tscn` (kompozisyon,
katman 10), `scripts/ui/result_reward_card.gd` (`ResultRewardCard`),
`scripts/ui/result_star_strip.gd` (`ResultStarStrip`), `scripts/ui/reward_gem.gd`
(`setup(reward, size)`, `settle()`, `continuous_effects()` — RARITY_FX tablosu
DEĞİŞMEDİ), `scripts/game/chest_reward.gd` (Türkçe `title/description/note`),
`scripts/ui/ui_kit.gd` (`modal_shell`: **`hero` sabit üst bölge** + `topper_scale`
+ `glow` metası), `scripts/main.gd` (`show_result`'a salt-okunur `newly_unlocked`
/ `reached_tier`; RESULT_DELAY aralığında mola kilidi), `scripts/game/game_board.gd`
(`is_finished()` / `max_tier_reached()` okuyucuları), `tools/make_result_art.py`
→ `assets/visual/ui/icon_star_empty_soft.png` (owner kontur yıldızının beyaza
normalize türevi; boya runtime'da). **Test:** `tools/result_ui_test.tscn` (226).
**Çekim:** `tools/result_shots.tscn -- <dir> [GxY] [safe=61] [only=05,13]` →
`build/qa_m8.6-09/` (before = M8.6-07 denetim kareleri, after/v1 → v2 → final,
contact sheet'ler, QA_NOTES). Tema **değişmedi** (yeni variation yok).

**Neydi (M8.6-07 denetimi):** oyundaki son koyu M8.5-10 sayfası — yarı saydam
lacivert panel (HUD "Hedef tamam!" plakası içinden okunuyordu), 80 px sandık
satırları, İngilizce rarity başlıkları, gerilmiş `banner_new.png`, neon varsayılan
Button + "Level listesi", yalnız aşağı büyüyen 680 px kutu (3 sandıkta CTA kap
dudağında, 4+ ödülde ekran dışı, kaydırma yok), kazanma/kayıp yalnız başlık
kelimesiyle ayrışıyordu, skin ödülü sanatsız.

### 20.1 Mimari — tek bileşen, üç mod

`UiKit.modal_shell("", 600, ribbon, topper=true, closable=false, topper_scale 1.18)`:
X YOK (karar ekranı — çıkış yalnız iki CTA'dan). Sütun: **hero** (sabit) →
**body** (kaydırılan ödül kartları) → **footer** (sabit: özet çipleri + CTA'lar).
Karartma `Color(0.05, 0, 0.06, 0.74)` STOP (arkadaki HUD'a dokunuş sızmaz;
dokunuş kapatmaz). Çerçeve `CenterContainer` içinde; `Anchor.offset_top` =
aktif taşma (tepelik 73 / kurdele 34) → tepelik + gövde bileşiği ortalanır,
kısa ekranda tepelik üst kenara / çentiğe yaslanmaz.

| | WIN | FAIL | ENDLESS |
|---|---|---|---|
| tepelik | owner kanatlı kalp ×1.18 (354×113) | yok | yalnız yeni rekorda |
| kontur / parıltı | 4 px altın `popup_body` halkası (panelin arkasında; altta panelin pişmiş gölgesi kalır) + sıcak `GLOW_WIN` | yok / `GLOW_SUBTLE` | rekor: altın; değil: yok |
| başlık | gövde İÇİNDE altın `header_ribbon` "LEVEL 4 TAMAM!" (beyaz Baloo 34 + 6 px `GOLD_DEEP` kontur) | üst kenardan taşan `LAVENDER_DEEP` kurdele "OLMADI" | "YENİ REKOR!" (altın, gövde içi) / "TUR BİTTİ" (lavanta, kenar) |
| hero | [yeni kilit rozeti] + `ResultStarStrip` | `ResultStarStrip` (0★) + teşvik satırı | SKOR kahraman çipi (Nunito 44) |
| footer çipleri | SKOR · HEDEF (+skor satırı) · HAMUR | aynı | REKOR · HAMUR |
| kahraman CTA (`ButtonCTA`) | **▶ SONRAKİ BÖLÜM** + krem numara rozeti (`play`) → `next_pressed` *(owner 2026-11-03; son level 30'da eski: **HARİTA** → `exit_pressed`)* | **TEKRAR DENE** (`refresh`) → `retry_pressed` | **TEKRAR OYNA** → `retry_pressed` |
| ikincil (`ButtonSecondary`) | HARİTA → `exit_pressed` + yanında küçük **↻** (yalnız ikon) → `retry_pressed` *(30'da: TEKRAR OYNA → `retry_pressed`)* | HARİTA → `exit_pressed` | HARİTA → `exit_pressed` |

Rotalar: `exit_pressed` → `Main._on_exit_pressed` (board silinir, Harita; yeni açılan düğüm oradaki açılış
animasyonuyla), `retry_pressed` → `_start_level(_current_level)`, **`next_pressed` → `Main._on_next_pressed`
(owner 2026-11-03): N+1 doğrudan `_start_level`** — ilerleme / ödül round bitişinde zaten yazıldı, geçiş reklamı
molası sonuçtan önce geçti; haritanın kilit açma animasyonu bir sonraki Harita ziyaretinde en yeni açılışla oynar
(gizli harita tazelemesi tüketmez). SONRAKİ BÖLÜM'ü yalnız Main verir (`show_result(..., next_level)`): kazanılan
sabit level + açık N+1; sonsuz / meydan okuma / kayıp / son level'da yok. Yaş sorusu (TASK/043) henüz sorulmadıysa
(onboarding sonrası ilk kabuk) SONRAKİ BÖLÜM HARİTA yolundan gider (yaş ekranı + rıza round'un üstüne gelmez).
Kilit rozeti: `EquippedBadge` nane "LEVEL N AÇILDI" (`unlock`
picto) / L10'da altın `Badge` "SONSUZ MOD AÇILDI" (`trophy`) — yalnız Main'in
yazımdan önce-sonra karşılaştırdığı `newly_unlocked` true iken (tekrar
oynanan level'da yok). Teşvik: ulaşılan tier = hedef−1 → "Hedefe çok
yaklaştın!"; hedef tier'a ulaşılmış ama skor hedefi (L8/L10) eksik → "Hedef
tier tamam, skor az kaldı!"; diğer → "Bir dahaki sefere!". Kazanma dili
Sonsuz'da hiç kullanılmaz.

### 20.2 `ResultStarStrip`

Üç owner yıldızı yay üzerinde (yan 86, orta 104 ve 16 px yukarıda, aralık 10;
126 px şerit). Kazanılan = dolu altın; kazanılmayan = `icon_star_empty_soft`
× `#c9b3e6` (yumuşak lavanta kontur — "üç kez kaybettin" okunmaz). Reveal:
`set_stars(earned, hidden)` → `reveal(i)`: 0 → 1.28 → 1.0 yay (0.16 + 0.14 s)
+ 5 mini altın yıldız pırıltısı (0.42 s, deterministik açılar, parçacık düğümü
yok). Sahibi 0.3 s bekler, yıldızları **0.2 s arayla** açar (owner brief'i §10;
GAME_DESIGN §5.1'deki ~400 ms notu bu brief'le güncellenmeli — doküman
değişikliği owner onayına bırakıldı) ve `star_reveal`'i 1.0/1.12/1.24 pitch ile
çalar. Kayıpta pop yok (sahte kazanım yok); Sonsuz'da şerit gizli.

### 20.3 `ResultRewardCard` (528 × 128 / skin 176)

Yatay satır, `card_bevel_soft` gövde (`TRAY_CREAM`; teselli `CREAM_DEEP`;
Legendary krem→`GOLD_BRIGHT` %14) + `frame_round20` halka (Common gri-lavanta /
Rare mavi / Epic mor / Legendary altın + altın hale + 3 pırıltı) + erik gölge +
`card_face`; gövde `clip_contents` (sandık ışınları kartın içinde kalır, halka
ve hale kökte). **Sahne** (116; skin 160): rarity renginde düşük alfa hale →
`RewardGem` 88 (kapalı sandık; `open()` = owner sandığı açılır + kalibre rarity
katmanları). **Yazı sütunu** (açılışa kadar α 0): `UiKit.rarity_tag` (YAYGIN /
NADİR / EPİK / EFSANEVİ) ya da lavanta "TESELLİ" trapezi → ana satır → not.

| ödül | sahne | ana satır | not |
|---|---|---|---|
| Hamur (rarity) | sandık açık, katmanlar | Hamur ikonu 34 + `LabelPrice` 30 "+25 HAMUR" | — |
| skin | sandık açılır → 0.24 s sonra söner/küçülür → krem `item_circle_inner` kaide üstünde GERÇEK final sanat `SkinSwatch` 140 pop (0.28 s) | skin adı Baloo 30 | pembe **YENİ SKİN** rozeti (pop) + "Koleksiyon'a eklendi"; satın alma CTA'sı YOK |
| geri düşüş (rarity tamam) | Hamur kartıyla aynı | "+60 HAMUR" | "Epik skinlerin tamamı sende" (iç terim yok, skin verildi denmez) |
| teselli | sandık YOK: lavanta `candy_well` 84 içinde owner Hamur sanatı | "+5 HAMUR" | — |

Kart `MOUSE_FILTER_IGNORE` (eylemi yok → karttan başlayan sürükleme doğrudan
ScrollContainer'a). Kart kayda DOKUNMAZ; skin vitrini `SkinEntry.for_skin` +
`owned = true` ile her zaman "senin" görünümünde (kanonik grant ekrandan önce).
Reveal sonunda `settle()`: parçacık yayımı ve nabız durur, ışın dönüşü yalnız
Legendary'de kalır; kart başına `_process` yok; Legendary pırıltıları sahibin
tek `tween_method`'undan (Legendary kart yoksa hiç çalışmaz).

### 20.4 Reveal ve Hamur sayacı

`show_result` → kartlar kurulur (α 0, yer ayırır) → `modal_relayout` →
`UiMotion.modal_open` → 0.3 s → yıldızlar (0.2 s) → her kart: 0.45 s bekle
(4+ ödülde 0.30), gövde kaydırılıyorsa açılan karta kay (0.28 s), `appear()`
(0.26 s yay) + `chest_open` (teselli hariç), 0.35 s (4+ ödülde 0.25) sonra
`open()` + rarity renginde ışık
patlaması (FxLayer, kırpılmaz, kendini siler) + `AudioManager.play_reward` +
titreşim (Legendary `special`, Epic/yeni skin `medium`, Hamur `light`) →
sonda `settle()`. Butonlar ilk kareden aktif ("hemen tekrar dene"). HAMUR çipi
`SaveManager.dough() − açılmamış Hamur` ile başlar, her açılışta pop'la artar →
son değer = kayıt (sayaç yalnız sunum; harness'ta sahte ödülle de tutarlı).
`_sequence_id` gizleme / yeniden açılışta eski reveal'i geçersiz kılar;
`hide_result` kartları serbest bırakır, döngüleri öldürür.

### 20.5 Taşma / kaydırma

Doğal yükseklik: 1 ödül ≈ 676, 3 ödül ≈ 956 px (720×1280 tavanı 1146 −
krom). **4 Hamur kartı 1280'e sığar; 5+ ödülde gövde kaydırılır**, hero
(başlık + yıldız) ve altlık (çipler + CTA) SABİT. Runtime'da ödül sayısı için
tavan yok (level: 1 sandık + ⌊(merge+taşıma)/75⌋ bonus; tipik L10 ≈ 3; Sonsuz
uzun tur ≈ 5); harness 5 (Sonsuz gerçekçi en çok) ve 6 (stres) ile doğrular:
bütün kartlar kaydırmayla erişilir, birbirine binmez, altlık ve CTA ekranda.

### 20.6 Sıra, geri tuşu, güvenlik

Devam teklifi (katman 11) açıkken sonuç YOK: `round_finished` yalnız Bitir /
hak yok yolunda yayılır; Main teklifi kapattıktan 0.8 s sonra sonuç açılır
(sonuç teklifin altında hiç görünmez). Android geri sonuçta yok sayılır
(değişmedi); yeni: RESULT_DELAY aralığında da mola açılmaz
(`Main.open_pause_menu` `is_finished()` kilidi — eskiden bu 0.8 s'de açılan
mola "Ana Menüye Dön" ile board'u silip sonucu haritanın üstünde
bırakabiliyordu). Bütün yazımlar (`complete_level`, `record_stars`,
`ChestSystem.open/consolation`, `add_merges`, `record_endless_score`) sonuç
açılmadan önce ve tam bir kez; sonuç ağacı `SaveManager` yazma çağrısı içermez
(kaynak taraması + byte kontrolü testte).

### 20.7 A36 cihaz kapısı (M8.6-09.1, 2026-09-18, c3c6a0d)

Samsung SM-A366B, Android 16 (SDK 36), native 1080×2340 (density 450, cutout
92 px, 3 tuşlu gezinme çubuğu 135 px, 120 Hz). Owner masaüstü incelemesini
onayladıktan sonra koşuldu; **cihaza özel kusur çıkmadı, runtime dosyası
değişmedi**. Debug APK c3c6a0d ağacından: 45 620 684 B, 787 girdi, sızıntı 0
(build/tools/_visual_source/docs/md/py/zip/sh/kayıt/logcat/contact sheet);
`round_result / result_reward_card / result_star_strip / reward_gem /
chest_reward / skin_*` ve `show_result / _run_reveal / set_stars / note /
is_finished / RESULT_DELAY / hero` sembolleri paketlenmiş bytecode'da, emekli
`CandyButton / UiPalette / style_cta` sonuç bytecode'unda yok.

Owner kaydı (670 B) yalnız açılış + Ana Sayfa/Harita görsel geçişinde
kullanıldı (açılış oyunun kendi kanonik günlük yolunu koştu, AL basılmadı,
round oynanmadı); bütün sonuç/ödül/ilerleme testleri geçici kayıtlarda ya da
**ayrı paketteki** (`com.example.squishymerge.qa`, kendi user-data dizini)
`tools/result_device.tscn` sürücüsünde koştu. Sonda owner kaydı byte-identical
geri kondu (`cmp` aynı), uygulama bir daha açılmadı, QA paketi kaldırıldı.

Native bulgular:

* **Güvenli alan:** krem panel üst kenarı en dar durumda cutout'un 167 px
  altında; alt kenar gerçekçi tavanda (5 ödül) nav bölgesinin 73 px, yalnız
  harness'a özgü 6 ödül stresinde 9 px üstünde — çakışma yok (yükseklik
  tavanı devreye girip gövdeyi kaydırılabilir yapıyor).
* **HUD sızması (eski kusur) kapandı:** sonuç açıkken HUD parlaklığı %31'e
  düşüyor (skor plakası 154.6 → 47.4), krem gövde tamamen opak — içinden
  yazı okunmuyor.
* **Yıldızlar:** cihazda ölçülen görünürlük 305 / 517 / 718 ms → **≈207 ms
  arayla** (hedeflenen 0.2 s), titreme/çift pop yok, son konumlar sabit.
* **Kartlar:** dört Hamur rarity'si ve dört skin kartı 450 dpi'da net; skin
  sanatı büyük ve keskin, YENİ SKİN rozeti baskın, "Koleksiyon'a eklendi"
  ikincil; EFSANEVİ kart altın, soluk değil; geri düşüş kartı skin iddia
  etmiyor.
* **Kaydırma:** 5 ödül (gerçekçi tavan) cihazda kaydırma bile gerektirmiyor;
  6 ödül stresinde kart üstünden başlayan yavaş sürükleme, hızlı fling, ters
  yön ve iki limite tekrar kaydırma sorunsuz (0 ↔ 130), altlık sabit, kart
  sürüklemeyi yutmuyor, ödül mutasyonu yok.
* **İki izleme maddesi ölçüldü, değişiklik yapılmadı:** (1) kaydırmada üst
  kenar kırpması — durağan hâlde kartlar tam oturuyor, parmak basılıyken kesim
  ayırıcı çizginin hemen altında temiz; (2) reveal öncesi boş krem gövde —
  1 ödülde hiç yok (panel büyüyor), 3 ödüllü 3 yıldızlı kazanmada ~0.15 → 1.28 s
  (yıldızlar bu sırada pop'luyor), Sonsuz'da ~0.12 → 0.60 s; panel yüksekliği
  zıplamıyor, kartlar patlama + sesle sırayla doluyor. Zaman çizelgesi kanıtı:
  `build/qa_m8.6-09/device/contact_device_reveal_timeline_3.jpg` / `_5.jpg`.
* **İlerleme:** gerçek dokunuşla oynanan Level 1 kazanması tam bir kez yazdı
  (Hamur 100 → 110, kilit 1 → 2, yıldız {} → {"1": 3}); gerçek taşma → Devam
  teklifi → BİTİR yolunda teselli +5 bir kez; sonuç açıkken ikinci `_finish`
  ve ikinci `show_result` kopya pencere/kart/ödül üretmedi (kayıt sha256 aynı).
* **Rotalar:** Android geri sonuçta yok sayıldı (kare farkı 0 px), kart
  dokunuşu/sürüklemesi sunum-only, HARİTA tek geçiş + harita açılış
  animasyonu, TEKRAR DENE/TEKRAR OYNA aynı level'ı yeniden başlattı (ek yazım
  yok), RESULT_DELAY aralığında mola açılmadı (kontrol: canlı board'da aynı
  dokunuş molayı açıyor), Devam → Sonuç sırasında sonuç parlaması yok.
* **Performans:** reveal sırasında ortalama kare 8.8–12.2 ms, 25 ms üstü kare
  13 durumun 11'inde 0 (kalan ikisinde birer kare), SkinSwatch kaynaklı takılma
  yok; 15 s boşta düğüm 3023 → 3023, FX 0, PSS 389.5 → 386.4 MB. Logcat
  (206 506 satır): 0 SCRIPT ERROR / 0 E godot / 0 eksik res:// / 0 shader / 0
  FATAL / 0 ANR / 0 tombstone.

Kanıt ve sürücüler: `build/qa_m8.6-09/device/` (`DEVICE_GATE_NOTES.md`, 01–25
kare + X_/N_/R_ ek kareler, 9 contact sheet, `apk_leak_check.txt`,
`export_log.txt`, `logcat_gate.txt`, kayıt yedeği/geri koyma kanıtı,
`dev.sh` / `qa.sh` / `drive.sh` / `play_l1.py` / `pause_race.py`).

### 20.8 Şimdilik yapılmayan

GAME_DESIGN §5.1 "~400 ms" yıldız notu owner brief'iyle 0.2 s'ye çekildi —
doküman güncellemesi owner onayına bırakıldı (cihazda ölçülen 207 ms).
Harness notu (runtime kusuru değil): `RoundResult._clear_cards()` `_rewards`
dizisini de temizlediği için, `show_result`'a sonucun **kendi** `_rewards`
dizisi geri verilirse kart kalmaz; üretim yolunda `Main` her zaman
`_collect_rewards`'tan taze dizi veriyor.

---

## 21. Production Devam (revive) + stok 0 Refill (M8.6-10) — DEVICE VERIFIED (A36, 40bab45)

**Kod:** `scripts/ui/revive_offer.gd` + `scenes/ui/revive_offer.tscn` (katman 11),
`scripts/ui/power_refill.gd` + `scenes/ui/power_refill.tscn` (katman 11),
`scripts/ui/ui_kit.gd` (`cta` metaları `subtitle_label` / `picto` +
`set_cta_enabled`), `scripts/main.gd` (`_revive_provider_ready`, `show_offer`'a
sağlayıcı durumu, Android geri: Refill = Kapat), `tools/make_revive_art.py` →
`assets/visual/ui/icon_heart_revive.png` (owner kanatlı-kalp tepeliğinden
izole kalp; yeni sanat değil). **Test:** `tools/revive_refill_ui_test.tscn` (266).
**Çekim:** `tools/revive_refill_shots.tscn -- <dir> [GxY] [safe=61] [only=01,08]`
→ `build/qa_m8.6-10/` (before = M8.6-07 denetim harness'ı ile 15 durum × 5
yapılandırma; after/final 17 durum × 5; contact sheet'ler; QA_NOTES).
Tema **değişmedi** (yeni variation yok); `modal_shell` **değişmedi**.

**Neydi (M8.6-07 denetimi, `build/qa_m8.6-10/before/`):** ikisi de M8.5-08
candy paneli (`panel_candy.png` 600×650/770'e gerilmiş, Refill'de %34 dikey
gerilme) + mavi yıldızlı `CandyButton` pill'leri: Devam'da "Bitir" ile "DEVAM
ET" aynı pill (talep sırasında hiyerarşi tersine dönüyordu), Refill'de üç aynı
CTA, 88 px güç ikonu, sağlayıcı yokken DEVAM ET aktif görünüp basınca "bağlı
değil" diyordu, Android geri Refill'de yok sayılıyordu (tek boşluk).

### 21.1 Devam — kompozisyon

`modal_shell("DEVAM ETMEK İSTER MİSİN?", 560, heading, topper=true,
closable=false)`: X YOK, karartma (α .62, STOP) dokunuşu KAPATMAZ, Android geri
yok sayılır — karar penceresi, çıkış yalnız iki CTA'dan. Tepelik = owner kanatlı
kalp (duygusal katman; Kazanma sonucundan daha güçlü değil: kontur/altın yok,
tepelik 1.0×). Hero (sabit): Baloo 30 başlık (tek satır, testle) → `LabelBody`
19 `TEXT_SECONDARY` "Taşan parçaları temizle, kaldığın yerden devam et." →
**DEVAM HAKKI plakası** (`label_round` `CREAM_DEEP` + lavanta kontur + arkasında
pembe α .16 hale): "DEVAM HAKKI" 13 → iki kalp 84 px (`icon_heart_revive`;
kalan = renkli, kullanılmış = `Color(.62,.58,.72,.42)` soluk lavanta) → "2 / 2"
`LabelStat` 22. Kalp sayısı = `GameBoard.max_revives()` (2); sahte üçüncü yuva
yok; açılışta kalan kalpler 1.14 pop (tek seferlik). Altlık (sabit):
`UiKit.cta("DEVAM ET", "Reklam izle", ButtonCTA, "movie")` → durum notu →
`ButtonSecondary` "BİTİR".

| durum | DEVAM ET | not |
|---|---|---|
| A/B hak var + sağlayıcı bağlı (test çifti) | cyan aktif | — |
| D sağlayıcı yok (bugünkü production) | **pasif** (DISABLED gövde, TEXT_DISABLED yazı) | "Ödüllü reklam henüz bağlı değil." (uyarı) |
| E talep gönderildi | pasif (kilitli) | "Reklam isteniyor…" (sakin) |
| sağlayıcı "olmadı" | bağlıysa yeniden aktif (tekrar dene); değilse pasif | sağlayıcı mesajı |
| C hak yok (0/2, savunma — runtime açmaz) | pasif | "Bu turdaki devam hakkın bitti." |

`show_offer(remaining, max_revives, provider_ready)` — Main
`_revive_provider_ready()` (sağlayıcı bağlı ve `show_rewarded_revive` var)
verir. Talep yalnız `provider_ready and remaining > 0 and not pending` iken
yayılır (çift dokunuş / çift talep yok). Devam **yalnız** sağlayıcının ödül
callback'i → `Main.grant_revive` → `GameBoard.grant_revive` ile; pencere o
anda kapanır (board aynı karede çözülür; ayrı "başarı geçişi" bilerek yok —
oyun süresi yenmesin). Pencere kayda/ekonomiye dokunmaz (kaynak taraması).

### 21.2 Refill — kompozisyon

> *TASK/060'tan beri (TAMAM + MAIN): bu kompozisyon (kurdele "STOK BİTTİ", "STOK ×0", iki metin kartı, ortak "Bugünkü hakkın: 1/1") §31.3'teki
> V3 penceresiyle değişir; bu alt bölüm M8.6-10 kaydıdır.*

`modal_shell("STOK BİTTİ", 560, ribbon, topper=false, closable=true)`: oturmuş
X, karartma bırakışı KAPATIR (diğer terminal olmayan pencereler gibi), KAPAT
altlıkta, **Android geri = Kapat** (M8.6-07'nin tek boşluğu; kanıt: bütün
terminal olmayan pencereler geri ile kapanıyor, Kapat yolu hiçbir şey
tüketmiyor — `Main._on_refill_closed` → `exit_refill_pending(false)`;
regresyon testi). Hero (sabit): `candy_well(güç sanatı, güç vurgu rengi, 156,
112)` (Mağaza onayının sunumundan büyük — pencerenin konusu bu güç; dört güçte
gerçek sanat, generic refill ikonu yok) → güç adı Baloo 28 → `LockBadge`
"STOK ×0". Gövde (kaydırılan): iki **ayrı kimlikli** seçenek kartı
(`card_bevel_soft` `CREAM_DEEP` + `frame_round20` lavanta halka; sol üstte
küçük kuyu 60/38, Baloo 20 başlık + "+1 Bomba" satırı, durum satırı, gerekirse
sebep notu, tam genişlik 58 px buton):

| kart | kuyu | durum satırı | buton |
|---|---|---|---|
| ÖDÜLLÜ REKLAM | koyu lavanta + beyaz `movie` pictosu | "Bugünkü hakkın: 1/1" (nane; 0/1 uyarı) | `ButtonPrimary` cyan "REKLAM İZLE" + film |
| HAMURLA AL | altın + owner Hamur sanatı | Hamur 24 + `LabelPrice` 22 "120 Hamur" · sağda "Bakiyen: 335" | `ButtonPurchase` nane "SATIN AL" |

Pasif seçenek = pasif buton + kartın içinde kısa sebep: "Ödüllü reklam henüz
bağlı değil." / "Bugünkü reklam hakkın doldu, yarın yenilenir." / "Reklam
isteniyor…" / "Hamur yetersiz (10 Hamur'un var)." (bakiye de uyarı rengine
döner). Sessiz başarısızlık yok. Altlık: sağlayıcı/işlem notu (Main'in
`show_unavailable` mesajı) + `ButtonSecondary` KAPAT. Fiyat
`PowerUpEconomy.price()` (100 / 120 / 160 / 180 — testle kilitli, UI'da sayı
yok), kota `RewardedPolicy` (günde 1, **dört gücün toplamı**: Bomba'ya ödül →
Büyütücü/Sarsıntı/Temizleyici 0/1, testle). Güç Paketi seam'i
(`power_pack_requested`) bağlı değil, butonu yok (billing yok).

**İşlem sınırı (değişmedi):** REKLAM İZLE → `rewarded_refill_requested` →
Main token'lı talep → sağlayıcı → `Main.grant_rewarded_power(type, token)` →
`RewardedPolicy.grant` (tek transaction). SATIN AL → `dough_refill_requested`
→ `PowerUpEconomy.purchase` (tek transaction) → `_finish_refill` (kapanış +
niyet geri dönüşü: hedefli güçte hedefleme yeniden açılır). Pencere stok
vermez, Hamur düşmez, kota tüketmez, kayda yazmaz. Çift basış: reklam butonu
cevap gelene kadar kilitli; SATIN AL tek sinyal (`_purchase_sent`, Main
cevaplayınca sıfırlanır). Talep / sağlayıcı hatası / kapanış / geri kota
tüketmez ve yazmaz (byte kontrolü).

### 21.3 Responsive

720×1280 / 720×1560 / 540×960 / 1080×2340 / A36 (720×1560 + safe 61): iki
pencerede çerçeve + tepelik/kurdele ekranda ve güvenli payın altında, altlık
çerçevede, CTA'lar ekranda, başlık tek satır, güç sanatı ≥ 96 px görünür, iki
kart çerçevede (1280 tuvalde kaydırma gerekmiyor; refill doğal yükseklik ≈
900 px). Devam ≈ 560 px.

### 21.4 Performans

Düğüm: Devam 37, Refill 83 (ağaç, CanvasLayer dahil). Sürekli tween yok
(kalp pop / pencere açılışı tek seferlik; dinlenmede 0 çalışan tween, testle).
Parçacık yok. `_process` yok.

### 21.5 Sıra, geri tuşu, güvenlik

fail → Devam → BİTİR / hak yok → `round_finished(false)` tam bir kez → 0.8 s →
Sonuç (KAYIP); teklif aynı karede kapanır, sonuç teklifin altında hiç
görünmez (testle). Hak bitince (2 devam) teklif AÇILMAZ (3. devam yok).
Android geri: Devam açıkken yok sayılır (mola/çıkış/sonuç atlama yok);
Refill açıkken Kapat; Refill kapalıyken oyun içi mola (değişmedi). Refill
açıkken mola açılmaz, ikinci güç isteği yok sayılır, stoklu güç silahlanmaz,
board donuk; fail-pending'de refill açılmaz.

### 21.6 Eski M8.5 kabuğunun emekliliği

Runtime tüketicisi kalmadığı kanıtlanıp (production `scripts/` + `scenes/`
taraması, testle) **silindi:** `scripts/ui/candy_button.gd` (`CandyButton`),
`scripts/ui/ui_palette.gd` (`UiPalette`), `assets/visual/ui/panel_candy.png`,
`cta_button_normal/disabled.png`, `power_button_normal/selected/disabled.png`
(hepsi yalnız `CandyButton`/`UiPalette` okuyordu), `assets/visual/ui/icons/`
(14 Free Casual GUI türevi; tek tüketici `UiPalette`) ve türetme aracı
`tools/make_pack_icons.gd`; `tools/make_gameplay_art.py` candy pill üretimini,
`tools/make_owner_sprites.gd` `panel_candy` kırpımını bıraktı (CREDITS.md
güncel). **Kalanlar (bilerek):** `panel_candy_crown.png` (modal tepeliği),
`UiType` (`game_board.gd` "+N" uçan skor etiketi `UiType.CARD_TITLE` — gameplay
görseline dokunulmadı), `UiIcons` (Home pill'leri / SkinSwatch kilidi),
`ui_theme.tres` içindeki M8.5 rolleri (`Display` / `Stat` / `Caption` /
`SecondaryButton` / `ModalPanel` …: `make_ui_theme.gd` GENERATED listesinde
değil, temayı yeniden üretmeden silinemez — production kullanıcısı yalnız
`UiType.CARD_TITLE`; ayrı bir tema temizliği adayı), M7 dönemi ölü owner
asset'leri (`banner_new`, `ui_button_*`, `ui_panel`, `ui_star_*` — bu
milestone'un konusu değil, owner kararı).

### 21.7 A36 cihaz kapısı (M8.6-10.1, 2026-09-19, 40bab45)

Samsung SM-A366B / Android 16 / native 1080×2340 (yoğunluk 450, cutout 92 px, nav 135 px,
120 Hz). Debug APK `40bab45` ağacından (44 800 970 B, 743 girdi — M8.6-09'un 45 620 684 /
787'sinden küçük: emekli asset'ler gitti), sızıntı 0; APK'da `candy_button` / `ui_palette` /
`panel_candy.png` / `cta_button_*` / `power_button_*` / `ui/icons/` YOK, `revive_offer` /
`power_refill` / tepelik / `icon_heart_revive` / dört güç sanatı / `movie` pictosu / politika +
ekonomi + kayıt sembolleri VAR. **Runtime değişmedi; cihaza özel kusur YOK.** Owner kaydı
(671 B, md5 `942aa5c3…`) gate boyunca hiç yüklenmedi — bütün üretim paketi testleri geçici
kayıtlarla (`run-as cp`), sonunda pre-gate byte'lar geri kondu (on-device md5/sha256/stat +
read-back cmp aynı), uygulama force-stop'ta bırakıldı; telefon gate ortasında kendi kendine
kilitlendi ve **açılması beklendi** (hiç uyandırılmadı / kilidi açılmadı). Logcat 0 SCRIPT
ERROR / 0 E godot / 0 missing res / 0 shader / 0 FATAL / 0 ANR / 0 tombstone.

- **Devam (native):** panel 742–1597 px, tepelik cutout'un 557 px altında, alt kenar nav
  bölgesinin 608 px üstünde; 2/2 ↔ 1/2 kalpleri anında ayrışıyor, sağlayıcısız DEVAM ET gri
  gövde + koyu yazı + turuncu sebep (kırık doku gibi değil), BİTİR lavanta. Sağlayıcısız:
  pasif CTA'ya iki gerçek dokunuş + karartma dokunuşu + karartma altındaki HUD geri / güç
  slotu dokunuşları + Android geri ×3 → pencere bölgesi **piksel piksel aynı**, 0 talep,
  fail-pending sürüyor, mola/sonuç yok, kayıt aynı. Test sağlayıcısıyla: çift + tekrar
  dokunuş → **1** talep; callback bir kez → devam #1 (sayaç 1), ikinci callback `false`;
  1/2 → #2; hak bitince taşma teklif AÇMAZ (3. devam yok). Sağlayıcı hatası → tekrar dene.
  Basıp sürükleyerek bırakma → takılı ölçek yok. **Gerçek taşma → teklif → gerçek BİTİR
  basışı:** uygulama içi zaman çizelgesi (50 ms): teklif kapanır + round biter aynı örnekte,
  **836 ms** boyunca ne teklif ne sonuç, sonra sonuç (KAYIP, teselli +5 tam bir kez,
  `round_finished` 1); hızlı üçlü BİTİR de tek bitiş. 15 s dinlenme: düğüm/bellek sabit,
  tween 0, PSS 337 → 334 MB.
- **Refill (native):** panel 507–1831 px, kurdele + X 468 px'te (cutout'un 376 px altında),
  alt kenar nav bölgesinin **374 px** üstünde, iki kart tam görünür, **kaydırma yok**. Dört
  kahraman doğru sanat/renk/ad/fiyat (120/180/100/160). Ödüllü ↔ Hamur kartları ilk bakışta
  ayrı. Sağlayıcısız: REKLAM İZLE pasif + sebep, kota 1/1 dürüst, dokunuş 0 talep. **Satın
  alma (gerçek basış):** Bomba 500 → 380 / stok 1 (basılı kare + kapanış + slot ×1 + hedefleme
  geri), Büyütücü hızlı üçlü dokunuş 380 → 200 / stok 1 (tek işlem), Temizleyici 200 → 40 /
  yalnız clear_small +1 (yanlış güç yok), Sarsıntı tam 100 → 0. Yetersiz (10): SATIN AL pasif +
  sebep, üçlü dokunuş kayıt sha aynı. **Ödüllü (test sağlayıcı):** çift dokunuş → 1 talep,
  callback → Bomba +1, kota 1/1 → 0/1; Büyütücü / Sarsıntı / Temizleyici üçü de **0/1 +
  pasif** (dört gücün toplamı); kopya callback `false`; sağlayıcı hatası kota tüketmez, CTA
  yeniden açılır, geç callback `false`; **bekleyen talep + Android geri** → pencere kapanır,
  token iptal, geç callback `false`, stok/kota aynı. **Kapanış:** geri / X / KAPAT / karartma
  bırakışı → kayıt sha aynı, board sürer, mola açılmaz; Refill kapalıyken geri → Mola
  (değişmedi). Stok 0 gerçek slot dokunuşu dört güçte doğru pencereyi açar; Refill açıkken
  stoklu slota dokunuş pencereyi kapatır ama gücü **silahlamaz** (kontrol: canlı board'da aynı
  dokunuş silahlar). 15 s dinlenme: düğüm/bellek sabit, tween 0, PSS 341 → 336 MB.
- **Üretim paketi (geçici kayıt, gerçek build):** Level 4'te stok 0 Bomba slotu → Refill
  (sağlayıcı yok, 120 / 500) → pasif reklam dokunuşları etkisiz → geri kapatır (yazma yok) →
  SATIN AL → cihaz kaydı **380 / bomb 1** (tek yazma) → Sarsıntı stok 0 → KAPAT (byte aynı).
  Level 10 hızlı orta dokunuşlarla **gerçek taşma → gerçek Devam** → pasif CTA + karartma +
  geri ×3 etkisiz → BİTİR: +0.4 s "Bitti" board'u, sonuç yok; ~1.3 s sonuç (teselli +5, kayıt
  405 → 410, merge'ler bir kez). 10 Hamur kaydında yetersiz durum gerçek build'de de aynı.
  Kanıt: `build/qa_m8.6-10/device/` (`DEVICE_GATE_NOTES.md`, 55 kare, 7 contact sheet,
  logcat, kayıt kanıtları).

### 21.8 Şimdilik yapılmayan

Devam'da "başarı geçişi" (kalp pop / nane flaş) yok: kanonik `grant_revive`
board'u aynı karede çözüyor, pencere beklerse oyun süresi yenir. Refill talebi
açıkken KAPAT / geri hâlâ açık (M8.5-06 davranışı korundu): gerçek sağlayıcı
bağlanınca "reklam yüklenirken kapatma → token iptali → izlenen reklam ödülsüz"
riski sağlayıcı entegrasyonunda ele alınmalı (sağlayıcı iptalde reklamı
göstermemeli ya da KAPAT bekleme sırasında kilitlenmeli — owner kararı).

---

## 22. Production Profil (TASK/044 Player Meta V1)

**Karar:** oyuncunun uzun vadeli kimliği / vitrini / istatistikleri — candy
dünyada dikey bir oyun profili; ayar tablosu, dashboard, gri kartlar ya da debug
dökümü DEĞİL. Kayda yazmaz, satın almaz; reklam yüzeyi değil (`Surface.NONE`,
GAME_DESIGN §12.1).

**Kod:** `scripts/ui/profile_screen.gd` + `scenes/ui/profile_screen.tscn` (katman
5, Main ekran 4), `scripts/ui/avatar_button.gd` (`AvatarButton`),
`scripts/ui/profile_showcase_slot.gd` (`ProfileShowcaseSlot`),
`scripts/ui/profile_stat_tile.gd` (`ProfileStatTile`), `CollectibleStage` (§17),
`ScreenTopBar(title, false, "settings")` (TASK/044: `action_icon` — Hamur pill'i
yerine aynı 56 px `home_icon_button` → `action_pressed`), model
`scripts/game/player_profile.gd` (`PlayerProfile`, salt okunur). **Test:**
`tools/profile_test.tscn` (153 kontrol: üç ilerleme durumu + eski kayıt, rotalar, geçiş sonrası parmak yatışması,
oyun içi ayarlar/mola, gerçek round sayaçları, sahte reklam arka ucuyla banner
yüzeyi, 7 pencere + A36 payı). **Çekim:** `godot --resolution GxY --path .
res://tools/profile_shots.tscn -- <dir> [GxY] [safe=61]` (13 kare; `--resolution` şart).

### 22.1 Kompozisyon (720 tuval; içerik tam ekran kayar, üst satır sabit)

| Bölge | İçerik |
|---|---|
| **ÜST** (`ScreenTopBar`) | geri → Ana Sayfa · pembe "PROFİL" kurdelesi · sağda **dişli çark** → Main'in TEK `SettingsPanel`'i. Çivit haze satır bandında. |
| **KİMLİK** (krem kart, 178) | büyük `AvatarButton` 136 (dekor, dokunma almaz) · "Oyuncu" (Baloo 40) · "Bu cihazdaki profilin" · avatar rarity etiketi + adı **ya da** kural ipucu "Vitrine eklediğin ilk Squishy avatarın olur." |
| **VİTRİN** | bölüm plakası + 3 `ProfileShowcaseSlot` (216×262; 3×216 + 2×12 = 672) + not "Vitrin yalnız profilini süsler — oyundaki Squishy'lerin görünümü değişmez." |
| **İSTATİSTİKLER** | 2 sütun `ProfileStatTile` (330×112): SONSUZ REKOR · BİRLEŞTİRME · YILDIZ · TAMAMLANAN LEVEL · OYNANAN TUR · EN YÜKSEK TIER. Değer yoksa "—"; notlar: "Sonsuz mod kilitli / açık", "güncellemeden beri" (eski kayıt), "Tier N" (yalnız tamamlanan level'lardan türeyen alt sınırsa "Tier N · en az"). |
| **GÜÇLER** | 4 salt okunur kutucuk (159×182): candy kuyuda owner güç sanatı (92) · "×N" (0'da soluk) · güç adı. Buton YOK. |
| **KOLEKSİYON** (krem kart, 198) | N/20 SQUISHY (+ 20/20 yıldız) · ray (20/20 altın) · 4 rarity çipi · cyan **KOLEKSİYONA GİT** (58, kaydırılabilir candy buton). |

Alt pay: 56 + `bottom_inset` (banner yuvası korunur; Profil'de banner gizli).
İlk kart haze bandının altında (üst boşluk 28 = haze solması). **Kart gövdesi
iç payı gerçekten uygulanır** (`card_bevel_soft` üzerine `UiKit.style` override —
temanın 10/8/10/12'si değil) ve **alt pay ≥ 24**: pişmiş dudak kartın alt
kenarından 11–22 px yukarıda (sprite: yüz 0–36, dudak 37–47, kontur 48–49, gölge
50–58, alt dilim 30) — yazı / buton / avatar krem yüzde kalır (`profile_test`
her pencerede ölçer); kart içeriğe göre uzar. Rarity çipleri `badge_round`
(34 px; `label_round`'un 66 px dikey 9-dilim payı küçük çipte sekme gibi çizilir).

### 22.2 Bileşenler

- **`AvatarButton`** — yuvarlak candy madalyon: erik gölge → açık lavanta dış
  halka → rarity halkası (varsayılan / Common koyu lavanta, Rare mavi, Epic mor,
  Legendary altın) → krem iç yuva → alt gölge → owner'ın final sanatı → gloss.
  Tek kaynak `SkinEntry.avatar_entry()` (vitrinin ilk parçası; boşsa kanonik
  tier 3 Squishy). Ana Sayfa'da 56 px (etkileşimli), Profil'de 136 px (dekor).
- **`ProfileShowcaseSlot`** — Koleksiyon kartı malzemesi. DOLU: üst kenara oturan
  yuva rozeti (ilki altın AVATAR, diğerleri "2. YUVA" / "3. YUVA") → küçük
  `CollectibleStage` (150×142, yıldızsız) → ad → rarity etiketi. BOŞ: buzlu gövde
  → lavanta kuyuda "+" → "BOŞ YUVA" → "Koleksiyondan ekle". Dokunma yalnız
  `pressed` (dolu → Koleksiyon detayı, boş → Koleksiyon); `MOUSE_FILTER_PASS`.
- **`ProfileStatTile`** — kart dili; solda candy kuyuda owner sanatı (taç / yıldız
  / bayrak / tier dumpling'i), sağda büyük değer (uzunsa 22 px) + etiket + not.

### 22.3 Rotalar

| Kontrol | Rota |
|---|---|
| Ana Sayfa avatarı | `_show_tab(4)` |
| Geri / Android geri | Ana Sayfa (Ayarlar açıksa önce Ayarlar kapanır) |
| Dişli çark | `open_settings` (Profil altta açık kalır) |
| Dolu vitrin yuvası | Koleksiyon + o parçanın detayı |
| Boş yuva / KOLEKSİYONA GİT | Koleksiyon |
| Oyun içi HUD ayarları / mola | DEĞİŞMEDİ (board donar; Profil'e gitmek gerekmez) |

**Geçiş sonrası parmak yatışması (TASK/044 A36 kapısı):** Ana Sayfa avatarı ile
Profil geri AYNI dikdörtgende; A36'da hızlı çift dokunuşun ikincisi (~130 ms) yeni
ekranın geri butonuna düşüp Ana Sayfa'ya dönüyordu (KOLEKSİYONA GİT → altındaki kartın
detayı; karta / dişliye çift dokunuş → pencere karartmadan hemen kapanıyordu). Main,
görünen ekran değişince (`_show_tab`), `open_settings` ve Koleksiyon detayı açılınca
(`detail_opened`) **300 ms** (Android çift dokunuş penceresi) PARMAK basışlarını yutar
(`Main._input`, GUI'den önce: gerçek ScreenTouch + dokunuştan öykünülen fare). Kod
yolu (`pressed.emit()`) ve masaüstü fare etkilenmez. Test: `profile_test` "yatışma".

## 23. Oyuncu İlerlemesi — seviye / XP / başarımlar / unvanlar (TASK/045 Player Progression V1)

**Karar:** Profil kimlik kartına oyuncu seviyesi + XP rayı, yeni BAŞARIMLAR bölümü,
Profil'e ait iki pencere (Başarımlar, Unvanlar) ve sonuç ekranında kompakt XP şeridi.
Candy-night kawaii sistemi (lavanta / krem / altın / cyan; Baloo 2 + Nunito) — RPG
paneli, Material, dashboard, minik yazı ya da düz bootstrap barı DEĞİL. Yeni sekme,
yeni tam ekran sonuç sayfası, banner, monetizasyon YOK. Sayılar ve kurallar
GAME_DESIGN §5.9'da kilitli; bu bölüm yalnız görünüm ve etkileşim.

**Kod:** `scripts/ui/player_level_badge.gd` (`PlayerLevelBadge`),
`player_level_bar.gd` (`PlayerLevelBar`), `achievement_badge.gd` (`AchievementBadge`),
`achievement_card.gd` (`AchievementCard`), `achievements_overlay.gd`
(`AchievementsOverlay`), `title_row.gd` (`TitleRow`), `title_selector.gd`
(`TitleSelector`), `result_progress_strip.gd` (`ResultProgressStrip`);
`profile_screen.gd` (kimlik + BAŞARIMLAR + pencereler), `round_result.gd` (şerit).
Model zinciri: `SaveManager` (tek yazan) → `PlayerProgression` / `AchievementCatalog`
(saf hesap) → `PlayerProfile` (salt okunur satırlar) → UI. **Test:**
`tools/progression_ui_test.tscn` (Profil / pencereler / unvan / yatışma / sonuç şeridi /
6 görünüm + A36 güvenli payı / kaynak taraması / banner), `player_progression_test`,
`achievement_test`, `profile_test`, `tutorial_test`. **Çekim:** `godot --resolution GxY
--path . res://tools/progression_shots.tscn -- <dir> [GxY] [safe=61] [only=P|A|T|R]`
(32 kare: P Profil 9 durum + başarım bölümü kareleri, A Başarımlar 5, T Unvanlar 3,
R Sonuç 5 gerçek round; her karenin piksel boyutu doğrulanır, tutmazsa çıkış 3).

### 23.1 Profil — kimlik kartı ve BAŞARIMLAR

| Bölge | İçerik |
|---|---|
| **KİMLİK** (krem kart, içeriğe göre uzar) | avatar 136 · "Oyuncu" (Baloo 40) · **unvan hapı** (lavanta `title_oval`, 48 yüksek: taç + unvan adı 21 px + ok → Unvanlar) · "Bu cihazdaki profilin" · avatar satırı / kural ipucu · ince lavanta çizgi · **`PlayerLevelBar`** tam genişlik: `PlayerLevelBadge` 76 + cyan candy XP rayı (22) + "84 / 180 XP" + "SONRAKİ: LV. 8". Kümülatif XP gösterilmez; tam sınırda "0 / 200 XP". |
| **BAŞARIMLAR** (VİTRİN ile İSTATİSTİKLER arası; krem kart) | kupa + "7 / 12" (Baloo 32) + "BAŞARIM" · Mint ray · "SIRADAKİ HEDEFLERİN" · en fazla 3 kompakt `AchievementCard` satırı (düz, çizgiyle ayrık — kart içinde kart yok) · cyan **TÜM BAŞARIMLAR** (58, kaydırılabilir candy buton). 12/12: sayı ve ray altın, yıldız, satırlar yerine "Tüm başarımlar tamam — harikasın!". |

Önizleme seçimi: her kategorinin (birleştirme / yıldız / bölüm / koleksiyon) ilk
açılmamış başarımı, hedefe oranca en yakın önce (eşitse katalog sırası) — oyuncu
"sıradaki" hedefi görür, ileri kademeler kafa karıştırmaz. Kart iç payı ve alt pay
≥ 24 §22.1'deki pişmiş dudak kuralıyla aynı (`profile_test` ölçer).

### 23.2 Bileşenler

- **`PlayerLevelBadge`** — lavanta candy kuyu disk: "LV." başlık + sayı; sayı basamak
  sayısına göre 36 → 14 px küçülür (1.000.000.000 XP bozukluk sınırındaki ~2,5 milyon
  seviye bile taşmaz). `celebrate()`: altın parlama + pop.
- **`PlayerLevelBar`** — rozet + ray + "into / required XP" + "SONRAKİ: LV. N".
  `show_xp` anlık; `animate_xp(from, to)` rayı seviye seviye akıtır (0.75 sn + 0.28 sn /
  seviye, en çok 1.9 sn), her geçişte rozet kutlar, ray bir an altın olur ve
  `level_crossed` yayılır. Ray `step = 0` (0.01 kuantalaması yok).
- **`AchievementBadge`** — starburst halka + owner sanatı (birleştirme: tier 2 / 4 / 6 / 8
  dumpling; yıldız: yıldız / taç; bölüm: bayrak; koleksiyon: tier 3 / maskot / sepet) +
  altta hedef çipi — halka karesinin altına sarkar ve rozetin KUTUSUNA dahildir (kartlar
  kutuya göre yerleşir, çip kartın pişmiş dudağına binmez). Kilitli: buzlu lavanta ton +
  kilit (çamur gri DEĞİL); açık: altın ışıma.
- **`AchievementCard`** — tam (pencere; ≥ 132, `card_bevel_soft`, gövde payı 14/12/16/24)
  ya da kompakt (Profil önizlemesi; ≥ 76, düz). Rozet · ad · "AÇILDI" mint çipi ·
  açıklama (sarar) · ray (açıkken altın) + "değer / hedef" · varsa taç + "Unvan: X".
- **`TitleRow`** — en az 92 yüksek buton (rozet + çip payıyla ~102; içerikle uzar): kaynak başarımın rozeti · unvan adı · durum
  ("SEÇİLİ UNVAN" / "Her zaman açık" / "Açıldı · …" / "Kilitli · <başarım açıklaması>")
  · işaret diski (seçili altın tik, açık lavanta, kilitli kilit). Kilitli satır `disabled`.

### 23.3 Pencereler (Profil'e ait; yeni sekme YOK)

- **`AchievementsOverlay`** — karartma + `UiKit.modal_shell("BAŞARIMLAR", 600)`: hero
  (kupa + "N / 12" + ray; 12/12'de "Hepsi tamam!") · kayan gövde: BİRLEŞTİRME / YILDIZ /
  BÖLÜM / KOLEKSİYON başlıkları altında 12 tam `AchievementCard`.
- **`TitleSelector`** — karartma + `modal_shell("UNVANLAR", 600)`: not "Unvanın profilinde
  adının altında görünür. Yeni unvanlar başarımlarla açılır." + 9 `TitleRow`
  (varsayılan + 8). Açık ve FARKLI unvana dokunuş → `SaveManager.select_title` (tek
  yazma) → `ui_equip` sesi + hafif titreşim + satır pop (bırakıştan sonra — aynı olayın
  `button_up`'ı pop'u öldürmesin diye ertelenir) + Profil anında güncellenir. Aynı unvan
  yazmaz; kilitli satır pasif (dokunuş sessizce yok sayılır; kod yolundan gelirse
  `ui_invalid`, yazma yok). 350 ms eylem kilidi.
- Tavana dayanan pencere (Başarımlar her zaman; Unvanlar kısa ekranda) cihazın üst
  güvenli alanı + kurdele taşmasının ALTINDA ortalanır (`UiKit.seat_modal_below_safe_top`,
  `round_result` deseni) — A36 benzeri 61 px payda kurdele / X durum çubuğuna girmez.
- Otomatik günlük pencere Profil penceresi açıkken açılmaz (Main'in kapısı;
  `ProfileScreen.has_open_overlay`).
- İki pencere birbirini dışlar. Android geri açık pencereyi kapatır (Profil'de kalınır);
  karartma ya da X da kapatır; Profil gizlenince açık pencere kapanır. Açmak / kapatmak
  kayda YAZMAZ. Banner yok (Profil `Surface.NONE`; pencereler yeni reklam yüzeyi değil).

### 23.4 Sonuç ekranı — `ResultProgressStrip`

Altlıkta özet çiplerinin ÜSTÜNDE koyu krem `label_round` şerit: kompakt
`PlayerLevelBar` (rozet 58, ray 16) + "+42 XP" (Baloo 26, mint) · koşullu satır
(`HFlowContainer`): altın "SEVİYE ATLADIN! · LV. 8" hapı (çok seviyede son seviye) ve
lavanta kupa hapı ("Başarım açıldı: Yıldız Avcısı" / "3 başarım açıldı"). Ray sonuç
açıldıktan 0.35 sn sonra akar; seviye geçişinde bir kez `level_unlock` sesi + hafif
titreşim; haplar akıştan sonra belirir (baştan yerleşik, şeffaf → altlık zıplamaz).
**Bloklamaz:** dokunma almaz, CTA'lar ilk kareden aktif, geçiş reklamı sırası ve
kadansı değişmedi. Veri yalnız `PlayerProgression.round_summary` (round kesinleşince);
göç ve geriye dönük açılışlar gösterilmez; özetsiz çağrıda şerit gizli.

### 23.5 Dokunma ve responsive

- **Parmak yatışması (TASK/044 koruması genişletildi):** Profil'in `overlay_toggled`
  sinyali (Başarımlar / Unvanlar açıldı ya da kapandı — X, karartma, geri, unvan seçimi
  sonrası kapanış dahil) → `Main.settle_touch_input()` → 300 ms parmak basışı yutulur;
  hızlı çift dokunuşun ikincisi yeni görünen kontrole düşmez. Kod yolu ve masaüstü
  fare etkilenmez. Test: `progression_ui_test` "yatışma".
- Kaydırma: unvan hapı, önizlemeler, TÜM BAŞARIMLAR, `TitleRow` ve kartlar kaydırmayı
  bloklamaz (`MOUSE_FILTER_PASS` / `make_candy_button_scrollable`); kaydırma başlarken
  basılı görünüm bırakılır (takılı basılı durum yok).
- 720 tuval: 320×568, 360×640, 390×844, 360×800, 720×1280, 1080×2340 (+ güvenli alan 61) —
  kırpma / taşma / üst üste binme yok; pencerelerin kurdele / X'i üst güvenli payın
  altında; 12 kart ve 9 unvan satırında rozet + çip dudaktan ≥ 22 px yukarıda
  (`progression_ui_test` her görünümde ölçer).

### 23.6 Şimdilik yapılmayan (bilerek)

Takma ad / hesap / skor tablosu / paylaşım; başarım ödülü (Hamur / sandık / güç) —
başarımlar ekonomik değil; oyun içi toast / bildirim; yeni tam ekran sonuç sayfası;
unvan / rozet vitrini. Hepsi owner kararı ister.

## 24. Günlük / Haftalık Görevler (TASK/046 Missions V1)

> **TASK/061 (dal aşaması, owner görsel incelemesi bekliyor):** ödül artık elle alınır (ÖDÜLÜ AL) ve dönem sonunda
> alınmamış ödül tam bir kez teslim edilir — kart / pencere / Ana Sayfa rozeti / sonuç rozeti V3 hâli **§32**'de. Bu
> bölümdeki "talep butonu YOK", "ödül otomatik eklendi", "+10 HAMUR" rozeti ve "otomatik eklenir" notu TASK/046'nın
> TARİHSEL kaydıdır.

**Karar:** Ana Sayfa'ya TEK kompakt GÖREVLER girişi, Main'e ait GÖREVLER penceresi ve sonuç
ekranının TASK/045 şeridinde kompakt görev rozeti. Aynı candy-night kawaii sistemi (lavanta /
krem / nane / altın; Baloo 2 + Nunito) — görev panosu / dashboard / liste uygulaması DEĞİL.
Yeni ekran, alt gezinme, sekme, tam ekran ödül penceresi, talep butonu, banner, reklam YOK.
Sayılar ve kurallar GAME_DESIGN §5.10'da kilitli; bu bölüm yalnız görünüm ve etkileşim.

**Kod:** `scripts/ui/missions_overlay.gd` (`MissionsOverlay`, `scenes/ui/missions_overlay.tscn`,
katman 12), `mission_card.gd` (`MissionCard`), `home_screen.gd` (GÖREVLER girişi +
`refresh_missions`), `result_progress_strip.gd` (görev rozeti), `main.gd` (`open_missions`,
geri / pencere kapıları). Model zinciri: `SaveManager` (tek yazan: `record_mission_round`,
round kesinleşmesinde) → `Missions` (saf katalog / dönem / doğrulama) → UI (yalnız okur).
**Test:** `tools/missions_ui_test.tscn` (giriş + N/6, pencere içeriği ve durumları, TAMAMLANDI
çipi + durum halkası, geri / X / karartma / hızlı çift dokunuş / yeniden açılış, kapılar —
sandık / ayarlar / günlük / yaş / kısıt ekranı açıkken açılmaz, ekran değişimi / round /
pencereleri kapatma kapatır —, 5 görünüm + A36 üst payı: giriş / sayaç / not / başlık / kart
metinleri kırpılmaz, halkalar kırpılmaz; uzun metin, dil, sahte arka uçla banner / yüzey,
kayıt yazılmaz (bayt + yazma girişimi dedektörü), günlük pencere kapısı, öne dönüşte gün
dönümü pencereyi ve Ana Sayfa rozetini aynı yeni döneme tazeler), `missions_test` (çekirdek),
`result_ui_test` "görev geri bildirimi" + en uzun şerit (LV. 20 + en uzun başarım + "6 GÖREV
TAMAMLANDI · +150 HAMUR" — TASK/061'den beri "6 GÖREV TAMAMLANDI · ÖDÜLÜ AL") her boyutta ve
A36'da. **Çekim:** `godot --resolution GxY
--path . res://tools/missions_shots.tscn -- <dir> [GxY] [safe=61] [only=H|M|R]` (14 kare: H Ana
Sayfa 3 durum, M pencere 7 durum — uzun metin provası dahil, R sonuç 4 gerçek round; kayıt
test yoluna yönlendirilir, her karenin piksel boyutu doğrulanır, tutmazsa çıkış 3).

### 24.1 Ana Sayfa girişi

- **Yer:** üst madalyon sırasının DİKEY ortasında, Günlük ile Mağaza ARASINDA, yatayda ortalı —
  logonun altında, maskotun dar tepesinin üstünde (her görünümde maskotun opak piksellerine
  değmez). 2+2 madalyon düzeni, avatar / seri / Hamur satırı, level pill'i, OYNA ve banner
  yuvası DEĞİŞMEDİ (`home_ui_test` aynen geçer).
- **Anatomi:** level pill'iyle AYNI malzeme — `ButtonHomePill` gövde (56 yüksek, genişlik
  içeriğe göre 206..260) + erik gölge + açık lavanta halka + üst gloss; solda nane candy kuyu
  (40, koyu taban + kenar + gövde + gloss) içinde beyaz hedef pictosu (`goal`); ortada
  "GÖREVLER" (Baloo 19, beyaz); sağda "N/6" rozeti — altın `Badge`, altısı tamamlanınca nane.
  Basış `UiMotion` squash. Kayda YAZMAZ.
- **N/6:** içinde bulunulan dönemlerde (bugün + bu pazartesi haftası) ödülü verilmiş görev
  sayısı; her `refresh()`, öne dönüşte ve pencere açılırken yeniden okunur (gün değişmiş
  olabilir — rozet ile pencere hep aynı dönemi gösterir).

### 24.2 GÖREVLER penceresi

`UiKit.modal_shell("GÖREVLER", 600)` — pembe kurdele + oturmuş X (GÜNLÜK ÖDÜLLER / Bonus Sandık
ile aynı iskelet), tavana dayanırsa üst güvenli pay + kurdele taşmasının ALTINDA ortalanır
(`seat_modal_below_safe_top`), banner varken yuvanın ÜSTÜNE oturur.

| Bölge | İçerik |
|---|---|
| **Hero** (sabit) | pembe hedef picto + "2 / 6" (Baloo 32) + "GÖREV" · nane ray (6/6'da altın + yıldız) · not "Ödüller görev tamamlanınca otomatik eklenir." (6/6: "Hepsi tamam!", altın) |
| **Gövde** (kayar) | "GÜNLÜK" başlığı + ince lavanta çizgi + takvim picto + "Yarın yenilenir" · 3 kart · "HAFTALIK" + "Pazartesi yenilenir" · 3 kart. İpuçları SABİT metin (ikincil erik, 15 px — kremde okunur kontrast) — canlı geri sayım yok. |

**`MissionCard`** (GÜNLÜK ÖDÜLLER seçenek kartının malzemesi: bir ton geri krem
`card_bevel_soft` gövde + gövdeyi çevreleyen 3 px durum halkası — açıkta lavanta `#dccbe8`,
tamamda nane; ≥ 96). Yapı: kök düz `Control` → halka (kartın tam dikdörtgeni) → gövde
`PanelContainer` her yandan 3 px içeride — halka gövdenin çocuğu olsaydı `PanelContainer` onu
içerik payına oturtup opak gövdenin altında saklardı; kartın dışına taşsaydı pencerenin
`ScrollContainer`'ı yan kenarlarını kırpardı (`missions_ui_test` her görünümde ölçer). Solda
metrik kuyusu (`candy_well` 56 — merge: owner dumpling'i / pembe · tur: oyna pictosu / cyan ·
level: owner bayrağı / altın) · görev metni
(Baloo 20, tek satır, uzun metinde üç nokta — kart taşmaz) + durum çipi · nane ilerleme rayı
(14) + sabit genişlikte sağa yaslı "x / y" (altı rayın boyu hizalı) · sağda owner Hamur sanatı
(34) + "+10" / "+40" (altın fiyat dili). **Tamamlanan kart:** açık nane gövde + nane halka, ray
dolu, sayaç nane, "✓ TAMAMLANDI" nane çipi — ödül zaten eklendi, basılacak buton YOK
(pencerede tek buton X). Kartlar dokunma almaz; kaydırma üstlerinden başlar.

### 24.3 Sonuç ekranı — görev rozeti

`ResultProgressStrip`'in koşullu satırına üçüncü hap: nane gövde + hedef picto + "GÖREV
TAMAMLANDI · +10 HAMUR" (tek) / "2 GÖREV TAMAMLANDI · +50 HAMUR" (çok; günlük + haftalık
birlikte). "SEVİYE ATLADIN!" ve "Başarım açıldı" haplarıyla aynı akış: baştan şeffaf yerleşir
(altlık zıplamaz), XP akışından sonra belirir; sığmazsa alt satıra kayar (kırpma yok).
Bloklamaz: dokunma almaz, CTA'lar ilk kareden aktif, geçiş reklamı sırası / kadansı değişmedi;
yeni kart / ayrı sonuç sayfası yok. Hamur çipi kanonik bakiyeyi gösterir (görev Hamur'u round
kaydında zaten eklenmiştir; çip yalnız sandık Hamur'unu sayarak ekler).

### 24.4 Dokunma, geri tuşu, responsive

- **Parmak yatışması:** pencerenin `opened` ve `closed` sinyalleri → `Main.settle_touch_input()`
  (TASK/045.2 dizi kuralı, 300 ms aynen): girişe hızlı çift dokunuşun ikincisi karartmaya
  düşüp pencereyi kapatmaz; X'e çift dokunuşun ikincisi Ana Sayfa kontrolüne (Hamur "+" vb.)
  düşmez; yatışmadan sonra ilk dokunuş çalışır. Kod yolu / masaüstü fare etkilenmez.
- **Geri:** Main zincirinde Ayarlar / Sandık / Günlük'ten sonra — açık pencere kapanır, Ana
  Sayfa'da kalınır (uygulama kapanmaz). X ve karartma bırakışı da kapatır.
- **Kapılar:** tutorial koçluğu, round, başka ekran, yaş / kısıt ekranı, başka ikincil pencere
  açıkken açılmaz; açıkken otomatik günlük pencere açılmaz ("due" kalır), sandık bilgisi / günlük
  pencere kod yolundan da altına açılmaz (aynı katman 12); kabuk gizlenince / başka ekrana
  geçişte sessizce kapanır; yaş sorusu gelince diğer ikincil pencerelerle kapanır.
- **Responsive:** 720 tuval — 320×568, 360×640, 390×844, 360×800, 1080×2340 (+ A36 üst payı 61):
  giriş ≥ 48, güvenli alanda, hiçbir Ana Sayfa kontrolüyle çakışmaz; pencerenin kurdele / X'i
  üst payın altında, altı kart erişilebilir (1280 tuvalde kaydırmasız sığar), kırpma / taşma /
  üst üste binme yok (`missions_ui_test` her görünümde ölçer).
- **Dil:** tek üretim dili Türkçe; görev id'leri iç kimlik, metin `Missions.TITLE_FORMATS`
  tablosunda (sayı hedeften). Projede çeviri / RTL katmanı yok → RTL uygulanamaz; "x / y"
  soldan sağa.

### 24.5 Şimdilik yapılmayan (bilerek)

Talep butonu / ödül animasyonu penceresi; reklamla görev yenileme / tamamlama / ikiye
katlama; görev serisi / çarpan / "mükemmel hafta"; canlı geri sayım; bildirim noktası /
"yeni tamamlandı" durumu (UI durumu saklanmaz); görev geçmişi; yeni sekme. Hepsi owner kararı
ister.

## 25. Yaş ekranı — 13+ seçim (TASK/046.1)

> **main'de** — `task/046-1-age-gate-13plus-redesign` (TASK/046 ile birlikte ff-only `56106ef →
> b90bc3c`, 2026-09-30; Samsung A36 yerel kapısı GEÇTİ). Kurallar ve uyum notu: [monetization/AGE_BAND_ROUTING.md](monetization/AGE_BAND_ROUTING.md)
> §0.1 / §3.1. TASK/043'ün tuş takımlı nötr ekranı ve 13 altı kısıt / ÇIKIŞ ekranı emekli
> (§24 ve öncesindeki "yaş / kısıt ekranı" anmaları tarihçedir; kısıt ekranı artık yok).

### 25.1 Pencere

- `UiKit.modal_shell` (gövde içi başlık, **tepelik YOK** — taç / yıldız ödül ekranlarının dili),
  katman 14 (Ayarlar 13, günlük 12 üstünde). Zemin: karartmanın çocuğu olarak **opak kabuk
  zemini** (`shell_backdrop` — gece kasabası, sekme ekranlarıyla aynı) → arkadaki Ana Sayfa /
  Ayarlar kontrolleri görünmez; zemin karartmayla birlikte solarak gelir, dokunuşu karartma alır.
  Tam ekran çapaları sahnede VE `_ready`'de açıkça kurulur (A36 kapısı: dışa aktarılmış derlemede
  alt sahne kökünün çapaları kayboluyordu).
- Üst bölge (kaydırılmaz): küçük nötr Squishy (tier 2 sanatı, 92 px) + alt başlık "Devam etmek
  için doğum tarihini seç." ("kaydedildi" adımında yalnız Squishy). Başlık "YAŞINI DOĞRULA".
- Giriş: üç büyük seçici **GÜN / AY / YIL** (`ButtonSecondary`, 140 / 206 / 164 × 92 px; üstte
  küçük başlık, içte değer 30 px + küçük `arrow_down`; boşken soluk "Seç"). Altta gizlilik notu
  "Doğum tarihin cihazından çıkmaz." (17 px, ikincil renk); CTA **DEVAM ET** (tarih tam değilken
  pasif görünüm).
- Seçim ızgarası pencerenin İÇİNDE (yeni pencere / açılır liste yok): başlık satırı "Geri"
  (`arrow_prev`) + "Yıl seç" / "Ay seç" / "Gün seç"; seçenekler 70 px, sütun 4 (yıl) / 3 (ay
  adları) / 6 (gün); seçili değer `ButtonPrimary`, diğerleri `ButtonSecondary`. Yıl listesi en
  genç yıldan başlar; gövde gerekirse kaydırılır (solma bandı), seçili değer görünür alana gelir.
- Onay: "Seçtiğin tarih" + tarih (`LabelDisplay`, ör. "30 Eylül 2008") + "Doğru mu?"; altlıkta
  DÜZELT (`ButtonSecondary`) / ONAYLA (CTA) yan yana. Yeniden girişte ayrıca "Vazgeç" ve X.
- Tek nötr hata: "Tarihi kontrol edip tekrar dene." (20 px, `9a4a12` — krem zeminde ≥ 4.5:1).
- Metin nötrlüğü: "13+", "18+", eşik, yaş grubu, TEEN / ADULT, reklam, ödül, kilit, çıkış sözü
  YOK; ödül / sandık / para / yıldız / konfeti sanatı YOK (`age_gate_test` görünen metin ve
  dokuları tarar).

### 25.2 Dokunma, geri, responsive

- Seçenek butonları `MOUSE_FILTER_PASS` (kaydırma seçenek üstünden başlar; kaydırma başlayınca
  basış bırakılır — seçim olmaz). Açılış, ızgara aç / seç / kapat, onay, "kaydedildi", kapanış
  Main'in 300 ms dizi bazlı parmak yatışmasını başlatır: seçiciye çift dokunuşun ikincisi
  ızgaradan değer seçmez, ONAYLA'ya çift dokunuş tek sonuç verir ve arkaya düşmez; yatışmadan
  sonra ilk dokunuş çalışır (`age_gate_ui_test`, gerçek parmak olayları).
- Geri: zorunlu kipte uygulamadan ÇIKMAZ (ızgara / onay açıksa bir adım geri, yoksa yok sayılır);
  yeniden girişte vazgeç / tamam. Karartma: zorunlu kipte kapatmaz; yeniden girişte giriş ve
  ızgara adımında kapatır (onay / "kaydedildi" adımında yanlış dokunuşa karşı kapatmaz).
- Banner: panel açıkken gösterilmez (yüzey NONE, yuva sabit — düzen zıplamaz).
- 720 tuval — 320×568, 360×640, 390×844, 360×800, 1080×2340 (+ A36 üst payı 61): her adımda
  pencere ekranda ve üst payın altında, seçiciler / not / hata / seçenekler kaydırma alanında ve
  altlığın üstünde, dokunma hedefleri ≥ 56 px, kırpma yok (`age_gate_test`); görsel kanıt
  `tools/age_gate_shots.tscn` (6 boyut × 11 kare).

### 25.3 Şimdilik yapılmayan (bilerek)

Kaydırmalı çark (wheel) seçici; önceki / sonraki okları; kayıtlı yaşı / tarihi gösterme;
serbest metin girişi; 13 altı için ayrı ekran. Hepsi owner kararı ister.

## 26. Günlük meydan okuma — MEYDAN OKUMA (TASK/047)

**Karar:** Ana Sayfa'ya GÖREVLER'in hemen altında TEK kompakt MEYDAN OKUMA pill'i, GÖREVLER
ailesinden Main'e ait MEYDAN OKUMA penceresi, oyun HUD'unda dar bir sunum değişikliği (BUGÜN /
HAMLE / güç tepsileri gizli) ve sonuç ekranında kendi kilitli kopyası. Aynı candy-night kawaii
sistemi; yeni ekran, alt gezinme, sekme, tam ekran ödül sayfası, talep butonu, banner, reklam,
seri / takvim / skor tablosu YOK. Sayılar ve kurallar GAME_DESIGN §5.11'de kilitli; bu bölüm
yalnız görünüm ve etkileşim.

**Kod:** `scripts/ui/daily_challenge_overlay.gd` (`DailyChallengeOverlay`,
`scenes/ui/daily_challenge_overlay.tscn`, katman 12), `home_screen.gd` (pill +
`refresh_daily_challenge`), `gameplay_hud.gd` (`set_daily_challenge` / `set_moves` /
`set_powers_visible` / `set_next_visible`), `power_bar.gd` (`lock_disabled`), `round_result.gd`
(`show_challenge_result`, `Mode.CHALLENGE_WIN` / `CHALLENGE_FAIL`), `main.gd`
(`open_daily_challenge`, BAŞLA gün yeniden okuması, pencere kapıları). Model:
`scripts/game/daily_challenge.gd` (saf) → `SaveManager` (tek yazan:
`complete_daily_challenge`) → UI yalnız okur.
**Test:** `tools/daily_challenge_ui_test.tscn` (giriş durumları, pencere içeriği T5 / T6 /
tamamlandı, geri / X / karartma / KAPAT / hızlı çift dokunuş / BAŞLA bırakışı tahtaya düşmez,
kapılar, açık pencerede gün dönümü + öne dönüş, oyun HUD'u, sonuç kopyaları, 5 görünüm + A36 üst
payı + tamamlandı / T6 varyantları: çakışma / maskotun opak pikselleri / kırpma yok, sahte arka
uçla banner yuvası, kayıt yazılmaz), `daily_challenge_flow_test`, `daily_challenge_board_test`.
**Çekim:** `godot --resolution GxY --path . res://tools/daily_challenge_shots.tscn -- <dir> [GxY]
[safe=61] [only=HSGR]` (15 kare: H Ana Sayfa 3 — banner yuvası magenta plakayla işaretli —, S
pencere 3, G oyun 4, R sonuç 5; kayıt test yoluna yönlendirilir; `safe=61` A36 üst payını kabuğa,
pencereye VE board'a — HUD üst satırı + kap, sonuç bu board'un üstünde — uygular).

### 26.1 Ana Sayfa girişi

- **Yer:** GÖREVLER pill'inin HEMEN altında (10 px), yatayda ortalı — madalyon sütunlarının
  arasında, maskotun dar tepesinin üstünde; her görünümde hiçbir kontrolle ve maskotun opak
  pikselleriyle çakışmaz. Madalyon / maskot / level pill'i / OYNA / banner düzeni DEĞİŞMEDİ.
- **Anatomi:** GÖREVLER ile AYNI malzeme (`ButtonHomePill`, 56 yüksek, genişlik içeriğe göre
  236..320, erik gölge + açık lavanta halka + gloss). Ayırt edici: solda **pembe** candy kuyuda
  bugünün HEDEF portresi (tier sanatı; T5 / T6), ortada "MEYDAN OKUMA" (Baloo 19), sağda altın
  "+20" rozeti; tamamlanınca rozet nane, içinde tik ikonu (glif değil — §12 font kapsamı).
- **Görünürlük:** onboarding bitmeden ve gün gerçeği yokken gizli; tutorial'ın bitirildiği gün
  görünür. `refresh()`, öne dönüş ve pencerenin gün tazelemesi yeniden okur. Giriş kendisi yazmaz;
  meydan okumanın gün okuması yeni bir günü ilk kez kabul ettiğinde yalnız gün gözlemini
  (`last_seen_day_key`) işler — GAME_DESIGN §5.11 monoton gün.

### 26.2 MEYDAN OKUMA penceresi

`UiKit.modal_shell("MEYDAN OKUMA", 600)` — pembe kurdele + oturmuş X, `seat_modal_below_safe_top`,
banner varken yuvanın ÜSTÜNE oturur.

| Bölge | İçerik |
|---|---|
| **Hero** (sabit) | hedef portresi (`candy_well` 132 — T5 lavanta, T6 altın kuyu) + ana satır "Büyük Dumpling yap · 18 hamlede" (Baloo 26; hedef adı TierConfig'ten — T6 günlerinde "Dev Dumpling") |
| **Gövde** | Hamur ikonu + "+20 HAMUR · İlk tamamlayışta" (altın-derin) · ipucu "Her gün yeni meydan okuma. Parça sırası gün boyu aynı; istediğin kadar dene." · yalıtım notu **"Görev, XP ve sandık ilerlemesine sayılmaz."** (gövde yazısı 16 — 320 dp'de de okunur; KALDIRILMAZ) |
| **Altlık** | BAŞLA (cyan `ButtonCTA` + oyna pictosu) |
| **Tamamlandı** | ödül + ipucu yerine nane "✓ TAMAMLANDI" çipi (tik ikonu) + "Yarın yenilenir"; altlıkta KAPAT; yalıtım notu durur |

BAŞLA yalnız gösterilen günle talep yayar; Main günü yeniden okur — gün değiştiyse / bugün
tamamlandıysa pencere bugüne tazelenir ve round başlamaz (oyuncu yeni günü görüp yeniden basar;
tazeleme 300 ms parmak yatışmasını yeniden kurar — hızlı çift dokunuşun ikincisi yeni günü görmeden
başlatmaz).

### 26.3 Oyun HUD'u

Level rozeti **"BUGÜN"** (SONSUZ ile aynı 15 px ölçek), skor plakası **"HAMLE"** + kalan bırakış
(her bırakışta hafif pop; skor metni / "+N" skor pop'u yok), güç tepsileri + madalyonlar + yuvaları
GİZLİ (mola / ayarlar dönüşünde de — çubuk kilitli), hedef kartı / portre / evrim şeridi aynen.
SIRADAKİ kartı son izinli bırakışta, bırakış çizgisi parçası bütçe bitince gizli (sahte parça yok);
yatışma boyunca durum plakası **"Hamle bitti"**. Yeni HUD öğesi YOK.

### 26.4 Sonuç

`show_challenge_result` — ödül kartı / sandık / yıldız / XP şeridi / rekor YOK.

| Durum | Başlık | Gövde | Altlık | Eylem |
|---|---|---|---|---|
| İlk başarı | "MEYDAN OKUMA TAMAM!" (tepelik + altın kurdele) | Hamur ikonu + "+20 HAMUR" (çip sayarak varır) | HAMUR + HAMLE "17 / 18" · "Yarın yenilenir" (gün değiştiyse "Gün değişti · yeni meydan okuma hazır.") | yalnız ANA SAYFA |
| Ödül zaten alındı (savunma) | "MEYDAN OKUMA TAMAM!" | "Bugünün ödülü zaten alındı." | HAMUR + HAMLE · "Yarın yenilenir" | yalnız ANA SAYFA |
| Taşma | "OLMADI" (lavanta kurdele) | "Kap taştı. Sıra aynı, tekrar dene!" | HEDEF + HAMLE | TEKRAR DENE + ANA SAYFA |
| Hamle bitti | "OLMADI" | "Hamlen bitti. Sıra aynı, tekrar dene!" (+ bir tier kaldıysa "Hedefe çok yaklaştın!") | HEDEF + HAMLE | TEKRAR DENE + ANA SAYFA |
| Gün değişti (kayıp) | "OLMADI" | "Gün değişti · yeni meydan okuma hazır." | HEDEF + HAMLE | YENİ MEYDAN OKUMA + ANA SAYFA |

Gün, sonuç gösterilirken okunur. Açık kayıp sonucu gece yarısını geçerse TEKRAR DENE (ve öne
dönüş) önce sonucu YERİNDE (açılış animasyonu yok) "Gün değişti" satırına yeniler ve 300 ms parmak
yatışmasını yeniden kurar (hızlı çift dokunuşun ikincisi yeni günü görmeden başlatmaz); ikinci basış
yeni günün meydan okumasını başlatır. Ardından gelen normal sonuç kendi düzenine döner
(meydan okuma parçaları gizlenir).

### 26.5 Dokunma, geri tuşu, responsive

Pencere açılış / kapanışı, BAŞLA / TEKRAR DENE ile başlayan round ve meydan okuma sonucunun
açılışı Main'in 300 ms dizi bazlı parmak yatışmasını başlatır (yeni kural değil): girişe çift
dokunuşun ikincisi pencereyi kapatmaz, X'in ardından Ana Sayfa'ya düşmez, BAŞLA / TEKRAR DENE
dokunuşunun bırakışı / ikinci dokunuşu yeni tahtaya bırakış olarak düşmez, "Hamle bitti"
yatışmasında süren dokunuşlar açılan sonucun düğmesine görünmeden basmaz. Android geri / X / karartma / KAPAT kapatır. Sandık / ayarlar / günlük / GÖREVLER /
yaş ekranı açıkken açılmaz; açıkken onlar altına açılmaz, otomatik günlük pencere "due" kalır;
Ana Sayfa dışına geçiş / round başlangıcı kapatır *(TASK/059'dan beri: pencere onu açan ekranındır — Ana Sayfa ya da Harita
MEYDAN portalı; o ekrandan başka ekrana geçiş kapatır, §30.3)*. 320×568, 360×640, 390×844, 360×800, 1080×2340
(+ A36 üst payı 61) ve banner yuvası ile kırpma / çakışma yok (`daily_challenge_ui_test`).

### 26.6 Şimdilik yapılmayan (bilerek)

Seri, kaçırılan gün cezası, takvim, yedi günlük zincir, günde birden çok meydan okuma, skor
tablosu / arkadaş / dünya sıralaması, meydan okuma tutorial'ı, bildirim isteği, ödül talep ekranı,
tekrar / pratik modu. Hepsi owner kararı ister.


---

## 27. Squishy UI System V3 + küresel gezinme kabuğu (TASK/057) — TAMAM + MAIN (`84964af`)

**Durum:** **TAMAM + MAIN** — owner / ChatGPT görsel onayı **APPROVED** (2026-10-07); owner onayıyla ff-only
`d5237bf → 84964af` (merge commit / rebase / squash / cherry-pick / force push yok); son üretim / test adayı `a126ace`
masaüstü kapılarından ve gerçek Samsung A36 görsel kapısından entegrasyondan ÖNCE geçti (yeniden koşulmadı). Product
Vision V3'ün (GitHub Issue #1) ilk uygulama görevi; TASK/058 / 059 BAŞLAMADI, Release PAUSED. Bu bölüm sonraki
görevlerin (TASK/058–064) üzerine kuracağı temeli anlatır — `FeatureCard` / `OfferCard` / `PowerCard` /
`SquishyButton` bugün temel / vitrin primitifleri, üretim içeriğine sonraki görevlerde bağlanır. Görsel Cila Tur 2
(2026-10-06) — §27.11; son görsel cila + gerçek A36 kapısı (2026-10-07) — §27.12. Aşağıdaki "owner incelemesi" geçen
alt bölümler o turların tarihidir. *(Sonra — 2026-10-08: TASK/058 Ana Sayfa V3 TAMAM + MAIN, §28; §27.8 / §27.9'daki Ana
Sayfa maddeleri — OYNA ↔ merkez HARİTA, yinelenen madalyonlar / avatar, maskot boyu — TASK/058'de kapandı. Sonra — 2026-10-08: TASK/059 Harita V3 de TAMAM + MAIN, §30; §27.8 / §27.9'daki Harita sıkıştırması
ve MEYDAN OKUMA rotası maddeleri TASK/059'da kapandı.)*

**Kural — ikinci sistem YOK:** V3, M8.6 katmanının EVRİMİDİR. Sayılar `UiTokens`'ın V3 bölümünde,
tipografi rolleri `UiType.V3_ROLES`'ta (mevcut tema variation'ları + token boyutu; tema yeniden
üretilmedi, yeni font yok), çizim `UiKit.draw_candy` / `draw_candy_circle`'da, bileşenler ayrı
sınıflarda. M8.6 bileşenleri (`candy_button`, `home_pill`, `section_header`, `modal_shell` …) ve
onaylı ekranlar DEĞİŞMEDİ; V3 bileşenleri yeni / yeniden tasarlanan yüzeylerde (TASK/058+) kullanılır.

**Owner kararının güncellenmesi:** 2026-09-16 "Ana Sayfa'da sekme çubuğu yok" (§14, §14.4) kararı,
owner'ın son açık talimatıyla (Issue #1 §7–§8, TASK/057) değişti: küresel gezinme Ana Sayfa dahil beş
hub ekranında. Eski M8.5 sekme çubuğu geri GELMEDİ — kabuk yeni bir bileşendir (§27.5).

### 27.1 Ölçüm temeli ve dokunma kuralı

Mantıksal tuval her telefonda 720 px genişlik (`canvas_items` + `expand`; yükseklik serbest). Samsung
A36: 1080 px fiziksel, yoğunluk 2.625 → **1 tuval px = 1.5 fiziksel px = 0.571 dp**; 360 dp telefonda
0.5 dp. Ölçülen kök neden: eski `TOUCH_MIN` 48 px = A36'da 27 dp, 56 px köşe butonları 32 dp, Mağaza
SATIN AL 60 px = 34 dp (Android önerisi 48 dp). **V3 kuralı:** birincil kontroller (CTA, gezinme öğesi,
kart) en az **`TOUCH_TARGET` = 84 px** (A36'da 48 dp; 360 dp telefonda 42 dp); kart içi kompakt
eylemler (ödül / reklam / fiyat) en az **`TOUCH_COMPACT` = 64 px** yükseklik + komşusuyla ≥ 12 px
boşluk (A36'da 37 dp). Mevcut 56 px köşe butonları TASK/060 (HUD) / TASK/064'te ele alınır *(sonra: TASK/060 yalnız güç
bölgesini yeniledi; oyun HUD'unun 56 px köşe butonları aynen kaldı → TASK/064)*.

### 27.2 Tokenlar (`scripts/ui/ui_tokens.gd`, V3 bölümü)

| Aile | Tokenlar |
|---|---|
| Tipografi (px) | kahraman 44 · ekran başlığı 30 · bölüm 24 · kart başlığı 23 · gövde 19 · ikincil 16 · buton 36 / 26 / 21 (HERO / NORMAL / COMPACT) · rozet 16 · gezinme 18 · **meta 14 = en küçük** |
| Font | Baloo 2 = başlık / CTA / rozet / gezinme; Nunito = gövde / ikincil / meta (UiType kuralı aynen) |
| Boşluk | micro 2 · xs 4 · sm 8 · md 12 · lg 20 · xl 32 · 2xl 48 |
| Yarıçap | kompakt 14 · kontrol 22 · özellik / teklif kartı 30 · pencere / gezinme tepsisi 36 |
| Derinlik | candy dudağı: dinlenme 7 · basılı 2 · düz (pasif / alınmış) 2 · kart 6; gölge kademeleri RESTING (6 / α .28) · ELEVATED (12 / α .36) · FLOATING (20 / α .50); gloss α .26, yüzün üst %38'i |
| Kenar | standart 3 px açık halka · seçili 4 px beyaz-altın · premium 4 px altın · pasif α .25. **Kenar hiyerarşi taşımaz** (boyut / ikon / derinlik taşır); V3 kartının içinde ikinci kenarlı panel açılmaz |
| Renk rolleri | birincil cyan · ikincil koyu lavanta · ödül nane · ödüllü reklam pembe · fiyat nane (Hamur yetmiyor = krem yüz + mercan-koyu fiyat, pasif griden ayrık) · premium altın · yıkıcı mercan · yüzey krem / yükseltilmiş krem / hub lavanta `#6c55c4` · gezinme tepsisi `#7259c9` + krem seçili karo + koyu dock · pasif lavanta-gri · dikkat mercan-kırmızı · para birimi altın |
| Boy | CTA `BUTTON_HEIGHT_HERO` 108 · `BUTTON_HEIGHT` 84 · `BUTTON_HEIGHT_COMPACT` 64. Eski ↔ V3 eşleşmesi `UiTokens`'ta yazılı (eski tokenlar onaylı M8.6 ekranlarında aynen) |

Kontrastlar testle kilitli: seçili gezinme ikonu krem karoda ≥ 4.5:1, etiketi ≥ 7:1; seçili OLMAYAN gezinme
etiketi tepside ≥ 4.5:1 (5.0); merkez Harita ikonu (lacivert) cyan dairede ≥ 4.5:1; özellik kartının beyaz
başlık / alt yazısı hub yüzeyinde ≥ 4.5:1; Hamur yetmiyor fiyatı krem yüzde ≥ 4.5:1; cyan / nane yüzde lacivert
≥ 4.5:1; pasif yüzde `TEXT_DISABLED` ≥ 4.5:1.

### 27.3 Bileşen aileleri

| Aile | Dosya / API | Durumlar |
|---|---|---|
| Birincil CTA (OYNA / BAŞLA) | `SquishyButton` `Kind.PRIMARY`, `SizeClass.HERO` 108 / `NORMAL` 84; `set_state(state, reason)` = `disabled`'ın TEK kaynağı, `set_enabled` kısayol | normal · basılı (yüz dudağa iner + squash + `ui_tap`) · pasif (basılıyken pasifleşirse basış görseli + ölçek bırakılır) |
| İkincil CTA (MEYDAN OKUMA) | `Kind.SECONDARY` | normal · basılı · pasif |
| Ödül CTA (ÖDÜLÜ AL) | `Kind.REWARD` | alınabilir · alındı (`CLAIMED`: düz krem + nane tik + ALINDI) · pasif |
| Ödüllü reklam CTA (REKLAM İZLE n/2) | `Kind.REWARDED_AD`, `set_ad_progress(done, total)` — yalnız NORMAL ↔ EXHAUSTED türetir, çağıranın pasif / yok durumunu ezmez; tükenmiş ilerleme NORMAL istense de EXHAUSTED kalır | 0/2 · 1/2 · 2/2 `EXHAUSTED` · `UNAVAILABLE` (yaş / rıza / dolgu; `set_state(UNAVAILABLE, "REKLAM YOK")` geçici sebep başlığı, NORMAL'de asıl başlık döner) |
| Para birimi CTA | `Kind.CURRENCY`, `set_price(n)` | yeterli · `INSUFFICIENT` (dokunulabilir, soluk) · pasif |
| Özellik kartı | `FeatureCard` — sanat kuyusu, başlık, tek satır alt yazı, ilerleme, rozet, › ya da kompakt CTA; kartın tamamı tek hedef (124 px); en küçük genişlik içerikten (yan yana kartta CTA taşmaz); `set_cta(text, kind, state)` CTA'nın düz durumunu karta yansıtır | normal · basılı · seçili · pasif (`set_enabled`) |
| Teklif kartı | `OfferCard` — altın premium bant + başlık, çerçevesiz ödül karoları (sanat + adet cipi), fiyat CTA, süre cipi, değer etiketi (cip boyu metni izler); `set_scrollable` (Mağaza kaydırması) | premium / normal; fiyat ve süre ÇAĞIRANIN metni |
| Bölüm başlığı | `UiKit.section_header_v3(title, accessory)` — M8.6 plakasının kendisi + plakada isteğe bağlı aksesuar (rozet) | — |
| Dikkat rozeti | `AttentionBadge` — `show_dot` / `show_count` (0 → yok, 99+) / `show_new` (YENİ) / `show_claim` (!) / `clear`; `place_at(köşe)` ebeveyni büyütmez | — |
| Güç kartı primitifi | `PowerCard(type, stock, with_ad)` — büyük owner güç sanatı (candy kuyu), Türkçe büyük harf ad, stok YALNIZ rakam, isteğe bağlı REKLAM İZLE yuvası; **kota VARSAYILMAZ** (sayaç çağırandan: bugün GAME_DESIGN §5.7.3 dört güç toplamı 1/gün kilitli; Issue #1'in güç başına 2/gün kararı TASK/060'ta owner onayı + GAME_DESIGN güncellemesi ister); `set_scrollable` | seçili · stok 0 soluk rakam |
| Onay penceresi | `UiKit.confirm_shell(title, message, primary, secondary)` — `modal_shell` v2 + iki SquishyButton; karartma = `attach_dim_close` (bırakışta kapatır, iptal kapatmaz) | — |
| Gezinme öğesi | `NavItem` — ikon (picto ya da avatar), etiket, rozet; merkez kipi | seçili · seçili değil · basılı · pasif · rozet |

Odak: oyun dokunmatik (`FOCUS_NONE`, uygulamada klavye odağı yok); kodla `pressed` / erişilebilirlik
tıklaması çalışır. Eylem bağlama her zaman `GestureGuard.on_pressed` (TASK/055); bileşenler basış
sahipliğine dokunmaz, yalnız görseli çizer. Kaydırılan içerikte `set_scrollable(true)` (PASS +
`NOTIFICATION_SCROLL_BEGIN`'de basış görseli bırakılır — M8.6-06.3 kuralı). Ekonomi / reklam / görev
mantığı YOK: durum ve sayaç çağırandan gelir.

### 27.4 Küresel gezinme kabuğu (`GlobalNav` + `NavItem`)

Hedefler Main'in GERÇEK beş ekranı (yeni rota yok):
**ANA SAYFA (0) · MAĞAZA (3) · [ HARİTA (1) ] · KOLEKSİYON (2) · PROFİL (4)**. Merkez HARİTA büyük cyan
daire (92 px, tepsinin 40 px üstüne taşar — kısa ekran + banner'da KOMPAKT kipte taşmaz, §27.11; LACİVERT ikon;
Ana Sayfa'nın OYNA'sıyla aynı hedef — oyunun ana yolu). Yan öğeler lavanta candy tepside (92 px, kenar payı 12,
yarıçap 36, 10 px ön dudak; etiket Baloo 19 beyaz). **Tek simge ailesi (son cila, §27.12):** her hedef aynı candy
madalyonu (beyaz kenar + vurgu yüz + koyu dudak + lacivert picto; Profil'de yüz = avatar). **Seçili durum TEK aile**
(`NavItem.selected_family()`): madalyon büyür ve tepsiden yükselir + krem kaide halkası + sıcak altın hale + etiket
krem hapta koyu; merkeze özgü tek ek katman ince altın dış halka. Basılı (seçili değil) öğe: kalın krem kaide
önizlemesi + açılan yüz + dudağa inme; Profil avatarı vitrin değişince hemen tazelenir. Tepsinin arkasında opak koyu DOCK: tepsi üst kenarının
30 px üstünden ekran altına (banner yuvası dahil) solar — kaydırılan içerik tepsinin altında / yanında görünmez
ve dokunuş almaz; gerçek banner yuvada dock'un üstüne çizilir. **Dokunma alanı:** seçili olmayan yan öğe yalnız
tepsi (92 px), seçili yan öğe tepsi + yükselen karo payı (106 px), merkez yalnız daire + tepsi — tepsi üstündeki görünür
içeriğe dokunuş çalınmaz. Basılı (seçili olmayan) öğenin önizleme karosunda etiket koyu (beyaz ~2.4:1 kalırdı).
Konum sekmeler arasında SABİT (banner'sız sekmede de zıplamaz): tepsi alt kenarı = ekran altı −
`UiKit.bottom_inset` (gesture bar + banner yuvası) − 8 (yuva varsa **28**: tepsinin dokunulan öğeleri reklamın
hemen üstüne oturmaz — kazara reklam tıklaması riski; AdMob yerleşim kuralı birebir metinle doğrulanmadı,
uyum değerlendirmesi owner'da AÇIK). Katman 6 (hub ekranları 5 · tutorial 8 · sonuç 10 · pencereler 11–14).

**Sahiplik (`Main._sync_nav`, tek karar noktası, sinyalle):** kabuk yalnız bir hub ekranı öndeyken ve
engelleyici yüzey yokken görünür; seçili öğe = `_active_tab`. Kabuk yalnız
`destination_requested(tab)` yayar; Main görünmeyen kabuktan gelen / bayat isteği ve zaten açık hedefi
yok sayar (yinelenen rota, ikinci giriş animasyonu yok). Hızlı çift dokunuşun ikincisi TASK/044 300 ms
parmak yatışmasında yutulur. Ekranlar kalıcı düğümlerdir (yeniden kurulmaz), ama her sekme girişi mevcut
`refresh()` davranışını korur: Mağaza / Koleksiyon / Profil başa kayar, Harita giriş animasyonunu oynatır,
ekran içi pencereler sekmeden çıkınca kapanır — kabuk bunu DEĞİŞTİRMEDİ (kaydırma konumunu koruma bir ürün
kararıdır). Sekme geçişi tek senkronla biter (kabuk ara durumda yanıp sönmez).

### 27.5 Görünürlük matrisi

| Yüzey | Kabuk |
|---|---|
| Ana Sayfa · Harita · Mağaza · Koleksiyon · Profil (pencere kapalı) | GÖRÜNÜR, seçili = ekran |
| Oyun (board; tutorial round'u dahil) · mola · sonuç · devam teklifi · refill | gizli |
| Ayarlar · günlük ödüller · bonus sandık bilgisi · GÖREVLER · MEYDAN OKUMA · yaş ekranı · tutorial katmanı | gizli |
| Ekran içi pencere: Mağaza onayı · Koleksiyon parça detayı · Profil başarımlar / unvan seçici | gizli (`overlay_changed` sinyali) |
| İlk açılış (onboarding bitmemiş) | gizli (Ana Sayfa hiç görünmez) |

Gizlenen kabukta basılı öğenin basışı GestureGuard ile eylemsiz biter.

### 27.6 Paylar — içerik kabuğun altına girmez

Hub ekranları `set_nav_inset(nav.reserve())` alır (Main verir, banner yuvası kesinleşince yeniden; kabuksuz tek başına
test 0 — eski yerleşim birebir). `reserve()` = alt boşluk + tepsi 92 + merkez taşması 40 = yuvasız **140 px**
(720×1280'in %10.9'u), yuvalı **160 px**, kompakt kipte (kısa ekran + yuva) **120 px** (`UiKit.bottom_inset`'in
ÜSTÜNE). Ana Sayfa: OYNA + level pill'i payın üstünde, kabukla arasında +18 px nefes payı (Tur 2),
maskot kalan hero bölgesine sığar. Mağaza / Koleksiyon / Profil: kaydırılan içeriğin alt payı + pay — son kart / satır
kabuğun üstüne kaydırılır; Mağaza geri bildirim plakası da payın üstünde. **Harita:** zemin tepsinin ÜST kenarına kadar
uzanır (merkez daire dünyaya biner), düğümler payın TAMAMININ üstünde kalır (`set_nav_inset(reserve,
NavItem.CENTER_RISE)` — kompakt kipte taşma 0); zemin dikeyde sıkışırsa düğümler aynı oranda küçülür (gövdeler
birbirine değmez; sıradaki düğüm ≥ `TOUCH_TARGET`). Ölçülen sıkıştırma (Tur 2): 720×1600 ve A36 benzeri (yuvalı) 1.000 ·
720×1280 yuvasız 0.944 · **16:9 + 112 px banner yuvası 0.926 (%7.4; ilk aday 0.819 / %18 owner tarafından
reddedildi)** — `MIN_SQUASH_NAV` 0.92 (en çok %8) tavan; bu yerleşimde kabuk kompakt ve başlık kurdelesi satırını
bırakır (§27.11); 16:9 + 128 px yuva 0.909, yalnız uç durumlarda son çare `MIN_SQUASH_NAV_HARD` 0.88. Kalıcı çözüm TASK/059 (kaydırılabilir yolculuk) — owner kararı *(TASK/059'dan beri, main: sıkıştırma KALKTI, tek tip ölçek + kaydırma,
§30; bu cümledeki oranlar tarihsel)*. Gelecek MEYDAN OKUMA rotası (TASK/059) için ayrılan bölge: dünyanın sol / sağ
yan bantları ve kabuğun üstündeki alt dünya şeridi — kabuk ayak izi (alt 140 px + banner yuvası) hiçbir harita ögesine
verilmez.

### 27.7 Android GERİ ve TASK/055

GERİ zinciri DEĞİŞMEDİ (pencere → ekran penceresi → hub dışı ekrandan Ana Sayfa → Ana Sayfa'da çıkış).
Kabuk öğeleri GestureGuard'a aittir: ACTION_CANCEL, basılıyken GERİ, basılıyken pencere açılışı ve
pencere odağı kaybı → 0 gezinme; sonraki taze dokunuş tam bir kez. Tepsi boşlukları `MOUSE_FILTER_STOP`
(alttaki kaydırılan içeriğe dokunuş sızmaz).

### 27.8 Bilinçli olarak YAPILMAYAN (sonraki görevlerin kapsamı)

Ana Sayfa V3 hiyerarşisi (büyük OYNA + Günlük / Meydan Okuma özellik kartları + Başlangıç Paketi +
rozetler) → **TASK/058**; Harita MEYDAN OKUMA rotası / portalı → **TASK/059**; Gameplay HUD V3 + günlük
2 reklamlı güç kotası → **TASK/060** *(sonra TAMAM + MAIN — §31)*; Günlük / Görevler V3 (ÖDÜLÜ AL, devir otomatik talebi, görev
rozetleri; Ana Sayfa Günlük hatası) → **TASK/061** *(sonra TAMAM + MAIN — §32; Günlük hatası TASK/058'de kapanmıştı)*;
Mağaza V3 + Başlangıç Paketi (fiyat, 72 saat, gerçek
hak akışı) → **TASK/062**; Meydan Okuma merkezi → **TASK/063**; Koleksiyon / Profil / Ayarlar tutarlılığı
→ **TASK/064**. Kabuğun rozetleri bu görevde HİÇBİR veriye bağlanmadı (yalnız API).

### 27.9 Bilinen görsel uzlaşmalar → kabul edilen, engellemeyen takip işleri (owner onayıyla)

- Ana Sayfa'da büyük OYNA ile kabuğun merkez HARİTA dairesi aynı hedefe gider ve üst üste durur —
  Ana Sayfa V3 (TASK/058) OYNA'nın davranışını / yerini belirler.
- Ana Sayfa'daki Koleksiyon / Mağaza madalyonları ve sol üst avatar artık kabukla yinelenir — TASK/058.
- ~~Harita / Mağaza / Koleksiyon / Profil üst satırındaki geri oku kaldı~~ → **Tur 2: owner kararıyla KALDIRILDI**
  (§27.11); Android GERİ zinciri aynen.
- ~~A36'da Harita ve Profil kabuğun altında boş bant gösterir~~ → gerçek A36'da (2026-10-07) Harita banner yüzeyidir
  (gerçek TEST banner görünür); yalnız **Profil** ürün kararıyla banner göstermez — kabuk sekmeler arasında sabit
  kaldığı için altında koyu ayrılmış footer alanı: DÜŞÜK, engellemeyen görsel konu (sonraki cila; kabuk zıplamaz).
- Fiziksel A36'da ~2 s'yi aşan basılı tutuşta basış önizlemesi düşebiliyor — gözlem; normal dokunuş ve iptal
  anlamı doğru (kullanıcı etkisi kanıtlanırsa yeniden ele alınır).
- Harita: ~~16:9 + banner yuvasında %18~~ → **Tur 2: %7.4** (kompakt kabuk + kurdele satırı); 720×1280 yuvasız %5.6
  — kalıcı çözüm TASK/059 (main'de — §30; sıkıştırma kalktı).
- Ana Sayfa maskotu kabukla küçülür (A36 benzeri + banner: ~391 px, önce ~597; 720×1280: 538) — Ana Sayfa V3
  (TASK/058) hiyerarşiyi yeniden kurar.
- Kabuk ile banner arası 28 px dokunulmayan aralık: gerçek A36 + gerçek Google TEST banner ile FİZİKSEL yerleşim /
  etkileşim doğrulandı (çakışma yok, dokunuş sızmıyor); AdMob politika / uyumu resmî metinle doğrulanmadı —
  **HARİCİ RELEASE KONTROLÜ** (bu cihaz kapısı politika sertifikası değildir).

### 27.10 Test ve araçlar

`tools/ui_system_v3_test.tscn` (token / kontrast / tipografi / bileşen / durum / rozet çağrı sırası / kaynak
sözleşmesi), `tools/global_nav_shell_test.tscn` (gerçek Main: kurulum + dokunma alanı + dock, seçili durum, her hedefe
tek gezinme, yineleme / hızlı dokunuş + yatışma ön koşulu, iptal / GERİ / pencere / odak kaybı + gizlen-görün-bırak
(pozitif kontrollerle), işaretçisiz, GERİ zinciri, görünürlük matrisi (tutorial katmanı tek başına dahil), dört
görünümde paylar + doğrudan alt pay, geç gelen banner yuvası, kabuk görünürken Harita düğümü / geri, Mağaza son satır
SATIN AL ve Koleksiyon son kart GERÇEK dokunuşla). Kabukla uyarlanan koruma suite'leri (niyet aynı): `home_ui_test`,
`map_ui_test`, `monetization_test`, `profile_test`. Görsel inceleme: `tools/hub_nav_shots.tscn` (taban ve aday aynı
araçla; masaüstü / 720×1600 / A36 benzeri), `tools/ui_v3_showcase.tscn` (üretim bileşenleriyle vitrin, 5 sayfa).

### 27.11 Görsel Cila Tur 2 (owner incelemesi, 2026-10-06)

Owner kararları (değişmeyenler): sıra ANA SAYFA · MAĞAZA · [HARİTA] · KOLEKSİYON · PROFİL, merkez vurgulu HARİTA, kabuk
Ana Sayfa'da da var, oyun / pencerelerde gizli, 84 / 64 px dokunma kuralı, GestureGuard, V3 token / bileşenleri.

- **Hub geri okları KALDIRILDI** (Harita / Mağaza / Koleksiyon / Profil): `ScreenTopBar.back_button()` her zaman
  null, `back_pressed` / ekranların `home_requested`'i / `Main._on_home_requested` yok. Ana Sayfa'ya dönüş kabuğun
  ANA SAYFA'sı + Android sistem GERİ (DEĞİŞMEDİ). Pencere / detay kapatma ve oyun içi geri aynen. Üst satır: kurdele
  ekranın tam ortasında (en az 220 px, 27 px başlık), sağda kaynak pill'i (Profil'de dişli), sol taraf nefes payı.
- **Kabuk cilası:** tepsi 10 px ön dudak + iç aydınlık bant (candy hacmi); ikonlar 58 px; etiketler Baloo 19 (tepsi
  yüksekliği aynı 92); seçili durum TEK aile (§27.4, `applied_selection()` testle kilitli); seçili olmayan beyaz
  picto + gölge, beyaz etiket (soluk değil); basılı = dudağa inen yarı saydam krem karo + koyu etiket.
- **Kısıtlı yerleşim (kullanılabilir yükseklik < 1200 px; pratikte 16:9 + banner):** kabuk KOMPAKT — merkez daire
  62 px (ikon 44) tepsi kenarına oturur (3 px dekoratif taşma, dokunuş almaz), etiketi yan etiketlerden 4 px aşağıda;
  dokunma alanı tam tepsi dilimi (her öğe ≥ 84 px), pay 160 → 120; seçili yan karonun yükselişi yalnız görsel. Harita:
  yolculuk başlık satırıyla ancak > %8 sıkıştırmayla sığıyorsa başlık kurdelesi satırını bırakır (Harita kimliği
  kabuğun seçili HARİTA'sında; kilit rozeti tepeden ≥ 4 px); Hamur pill'i kaleyle yatayda çakışırsa kale pill'in altına
  iner; yine sığmazsa son çare `MIN_SQUASH_NAV_HARD` 0.88 (arayüzle çakışmaktansa). Pill genişleyince karar yeniden
  verilir. Ölçüm: 16:9 + 112 yuva **sy/sx 0.926** (en küçük düğüm 67 px, sıradaki 84 px; Hamur 5 haneye kadar aynı);
  16:9 + 128 yuva (en büyük gerçekçi uyarlanabilir banner) 0.909; uç durumlar 6 haneli Hamur 0.880 (kalenin sağ üst
  köşesi pill kenarına ~1 px değer) ve üst güvenli pay 40 0.885 — v1'de ulaşılamaz / 16:9'da nadir.
- **Banner aralığı:** 28 px aralık dock'un parçası — tepsinin altında koyu lavanta kaide + yuvanın üst kenarında ince
  açık dikiş (`BannerPlinth`, dokunuş almaz); ölü gri şerit değil, sıfıra indirilmedi. AdMob uyumu AÇIK (§27.9).
- **Ana Sayfa:** OYNA ile kabuğun en üst noktası arasına +18 px (`NAV_PLAY_CLEARANCE`); hero bölgesi kısalınca yan
  dumpling'ler level pill'inin arkasına inmez (A36 bulgusu; sınır gerçek çizim boyuyla). Yinelenen madalyonlar TASK/058.
- **Seçili merkez:** krem kaide halkası 10 px (kompaktta 7) — yan karoyla aynı malzeme; dış altın halka yan karoyla aynı
  RESTING derinlikte; basılı önizleme karosu α 0.68 (pasif gibi soluk değil).
- **Bileşenler (vitrin):** HERO CTA 10 px dudak + ELEVATED gölge; FeatureCard kuyu 96 / sanat 82, başlık 27, alt yazı
  koyu yüzeyde tam beyaz (≥ 4.5:1); OfferCard premium = sıcak kraliyet moru candy (`SURFACE_PREMIUM`) + altın halka +
  altın hale + yıldız parıltıları (beyaz web kartı değil); PowerCard stok kabarcığı 56 px / rakam 34; kompakt CTA yan
  pay 12, ikon 24; rozetler bir kademe küçük (nokta 18, hap 26). Bunlar yalnız vitrinde / yeni yüzeylerde (FeatureCard /
  OfferCard / PowerCard'ın üretim tüketicisi yok; Ana Sayfa OYNA `UiKit.hero_cta`) — onaylı M8.6 ekranları aynen.
- Test / vitrin kancası: `GlobalNav.set_compact_override(-1 / 0 / 1)` (üretim çağırmaz).
- Testler: `global_nav_shell_test` L bölümü (geri oku yok + kaynak sözleşmesi, beş sekmede tek seçili aile, kompakt kip
  dokunma alanı / etiket hizası / kaide / dock, Harita ≤ %8 + düğümler + kale ↔ pill, Hamur 5–6 hane, üst güvenli pay 40)
  + B bölümünde her sekmede aile + I bölümünde yan dumpling ↔ level pill; `ui_system_v3_test` seçili ailenin çizim yolu
  kaynak sözleşmesi; geri okuna dayanan koruma testleri kabuk ANA SAYFA / Android GERİ'ye taşındı (niyet aynı).

### 27.12 Son görsel cila + gerçek Samsung A36 kapısı (2026-10-07) — owner onaylı, main'de (`84964af`)

Owner / ChatGPT incelemesi: Tur 2 teknik olarak güçlü ve yön onaylı; ancak kabuk kısmen genel bir mobil uygulama
araç çubuğu gibi okunuyordu. Tutulanlar aynen (sıra, merkez HARİTA, Ana Sayfa'da kabuk, geri okları yok, Android GERİ,
V3, 84 / 64 px, GestureGuard, görünürlük matrisi, kompakt kip, TASK/058 / 059 ertelemeleri).

- **Tek simge ailesi:** her hedef aynı candy MADALYONU — beyaz kenar (3 px) + vurgu yüz + koyu dudak (5 px) + yumuşak
  gölge + lacivert picto (32 px; seçili 40). Vurgular `UiTokens.NAV_ACCENT_*`: Ana Sayfa pembe, Mağaza altın, Harita
  cyan, Koleksiyon nane, Profil lavanta (yüz = `AvatarButton`, madalyon çapına ölçekli). Kimlik = picto + vurgu.
  Lacivert picto her yüzde ≥ 4.5:1 (en düşük pembe 4.8; basılı açık yüz dahil). Merkez Harita aynı reçetenin büyük üyesi
  (92 px; kompakt 62). Ana Sayfa'nın madalyon diliyle (GÜNLÜK / MAĞAZA / KOLEKSİYON / SANDIK) aynı aile.
- **Oyun benzeri seçili durum:** yan madalyon 52 → 62 px büyür, tepsinin 12 px üstüne yükselir, krem kaide halkası
  (5 px) + sıcak altın hale + etiket krem hapta koyu. Hücre boyu krem karo KALDIRILDI. Merkez: krem kaide 10 px (kompakt
  7) + ek tek katman ince altın halka. Dokunma alanı değişmedi (seçili yan öğe normal kipte +14 px; kompaktta tepsi).
- **Basılı:** kalın (7 px), neredeyse opak (α 0.95) krem kaide önizlemesi + yüz %24 açılır + dudağa iner + UiMotion
  küçülmesi. (İlk A36 ön koşusunda α 0.7 / 5 px önizleme parmak altında zor okunuyordu → güçlendirildi.)
- **Tek parça tepsi:** tek dış halka (açık lavanta) + 10 px ön dudak + ince üst ışık; iç parlaklık bandı ve gloss
  kaldırıldı (çerçeve içinde çerçeve yok).
- **Gerçek A36 (SM-A366B, QA paketi `com.obappstudio.squishymerge.qa`, aday `a126ace`, Google TEST reklamları):** gerçek
  uyarlanabilir TEST banner 168 fiziksel px = 64 dp = **112 tuval px** (yuva hesabı 113; masaüstü 112 varsayımı geçerli);
  banner üstü ekran y 2172, hesaplanan yuva 2170; tepsi altı 2128 → 42 px (28 tuval px) koyu lavanta kaide aralığı;
  dock 1990 → ekran altı dokunuş tutar. Banner kabukla çakışmaz, kabuk banner'la çakışmaz. Banner yüzeyleri Ana Sayfa /
  Harita / Mağaza / Koleksiyon; Profil banner yüzeyi değil (yuva boş, kabuk aynı yerde). A36'da Harita sıkışmasız
  (sy/sx 1.000, kurdele görünür). AdMob politika uyumu AÇIK (yalnız fiziksel yerleşim / etkileşim kontrolü).
- **Bilinen gözlem:** cihazda basılı tutuş ~2 s'yi aşınca basış önizlemesi düşüyor (Android uzun basış penceresi;
  araştırılmadı) — normal dokunuşu etkilemez, uzun tutup bırakmak gezinme kanıtı değildir.

## 28. Ana Sayfa V3 (TASK/058) — TAMAM + MAIN (`7025bd4`)

**Durum:** **TAMAM + MAIN** — owner görsel onayı **APPROVED** (2026-10-08; son fiziksel Samsung A36 Ana Sayfa'sı; onay
YALNIZ Ana Sayfa V3 içindir); owner onayıyla ff-only `28a5bf1 → 7025bd4` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/058-home-v3` = `7025bd4` duruyor). Kabul edilen tasarım: kompakt
GÜNLÜK | MEYDAN `FeatureTile` karoları (§28.10), TEXT-LIGHT / ICON-FIRST Ana Sayfa (§29), ilk gün GÜNLÜK kilidi "YARIN"
(§28.2). Son üretim / test adayı `9b4e2ed`'in masaüstü + gerçek A36 kanıtı entegrasyondan ÖNCE alındı, yeniden koşulmadı.
*(Sonra — 2026-10-08: TASK/059 Harita V3 TAMAM + MAIN, §30; 2026-10-09: TASK/060 Gameplay HUD V3 + Ödüllü Güçler V3 TAMAM + MAIN, §31.)* TASK/061+ BAŞLAMADI, Release PAUSED. *(Tarihsel — dal aşaması, 2026-10-07: K1–K9 kilitlendi (§28.8); owner gerçek A36'da elle
denedi — alt gezinme iyi; GÜNLÜK ÖDÜLLER / MEYDAN OKUMA kartları fazla büyük ve fazla yazılı → K10: iki büyük kart
reddedildi, yerine iki kompakt karo; K9 adayı `6de0410`'ın A36 kapısı §28.9.)* İnceleme paketi `build/qa_058_visual_review/` + owner ZIP `build/qa_058_owner_review/TASK058_OWNER_REVIEW.zip`
(git dışı).

**Okuma sırası:** kimlik / maskot → OYNA → GÜNLÜK ÖDÜLLER + MEYDAN OKUMA → küresel gezinme. Eşdeğer ağırlıkta küçük
düğmeler kalktı: etkileşimli öğe 10 → **5** (OYNA, iki özellik kartı, iki ikincil madalyon) + kabuğun 5 öğesi.

### 28.1 Kompozisyon (yukarıdan aşağı)

| Bölge | İçerik | Dokunuş |
|---|---|---|
| Üst durum satırı | sol: `PlayerLevelBadge` (74 px, "SV." 14 px — K9; Profil / sonuç "LV." aynen) pill'in sol ucundan taşar + seçili unvan + XP rayı (gerçek `player_xp`); sağ: Hamur bakiyesi (`UiKit.home_pill`, "+" YOK) | YOK (durum) |
| Logo | SQUISHY MERGE, 540 px (kısa ekranda 420'ye kadar küçülür) | — |
| Hero | owner maskotu (hale, yer gölgesi, maskotla ölçeklenen tier 3 / 6 dumpling, pırıltılar, nefes); üst köşelerde `HomeFeatureButton` madalyonları: sol **GÖREVLER** (N/6; 6/6 nane), sağ **BONUS SANDIK** (N/75 + altın halka) | madalyon gövdesi + etiket plakası |
| OYNA | `SquishyButton` PRIMARY HERO (108 px, ▶ OYNA, ≤ 520 px) + cyan hale + %1.5 nefes → Harita (rota aynen); üstünde dokunma almayan harita ilerlemesi ("SIRADAKİ BÖLÜM 5 ★ 11/30" — K9 / "SONSUZ MOD Rekor …") | OYNA |
| Karolar (K10) | iki kompakt `FeatureTile` YAN YANA (yarım sütun 328 × 108 px): **GÜNLÜK** (pembe hediye kuyusu; seri alevi + sayı, "HAZIR" + "!" + hale yalnız alınacak varsa, nane "TAMAM"; ilk gün kilit + "YARIN") ve **MEYDAN** (bugünün hedef portresi, "N HAMLE", Hamur ikonu "+20" / nane "TAMAM"). *(Önce: iki tam genişlik `FeatureCard`, alt yazılı — owner K10 ile reddedildi.)* | karonun tamamı (ikon + kelime + cipler dahil) |
| Teklif yuvası | gizli, boş `OfferSlot` (TASK/062 sözleşmesi; yer kaplamaz, içerik verilince kendini yerleştirir) | — |
| Kabuk | TASK/057 `GlobalNav` (DEĞİŞMEDİ); kartlar payın üstünde biter | — |

Yerleşim alttan yukarı (K10'dan beri tek karo sırası): karolar kabuğun payının 14 px üstünde biter (kompakt kabukta — merkez taşması < 30 px, 16:9 +
banner — 32 px: seçili yan madalyon 14 px yükselir, dock solması tepsinin 30 px üstünde başlar); OYNA kartların 26 px
(kompaktta 16) üstünde; kalan yükseklik hero'ya. Maskot iki yerleşimden büyüğünü alır: madalyon sütunlarının ARASINDA
(kısa ekran) ya da yalnız dar tepesi madalyonların arasına sokulup gövdesi altlarında (uzun ekran); en az 300 px, yer
yoksa 200'e kadar (çakışmaktansa küçülür). Ölçülen maskot: 720×1280 449 · 16:9 + 112 361 · 16:9 + 128 347 · 720×1600 600
· A36 benzeri 600 · A36 + 112 528. Geniş tuvalde (≥ 720) içerik 720 sütunda ortalı.

### 28.2 GÜNLÜK karosunun durumları (K10; yalnız gerçek veri; kayda yazmaz)

| Durum | Cipler | "!" + hale | Karo |
|---|---|---|---|
| ilk gün (tutorial bugün bitti — GAME_DESIGN §12.3) | "YARIN" (koyu hap) | yok | PASİF: gri yüz, kilit pictosu, kelime TEXT_DISABLED; pencere AÇILMAZ (kural) |
| giriş ödülü bekliyor | "HAZIR" (altın) | var | etkin |
| ücretsiz sandık hazır | 🔥 N · "HAZIR" | var | etkin |
| sandık alındı (reklamlı haklar duruyor) | 🔥 N | yok | etkin |
| bugünlük tamam | 🔥 N · ✓ "TAMAM" (nane) | yok | etkin |

Seri cipi (alev ikonu + sayı) yalnız bugünün giriş ödülü alındıysa ve seri > 0 iken. Cümle / › yok. Uygulama öne dönünce
(ertesi gün) karo Main'den tazelenir — bayat kilit ölü düğme olmaz.

### 28.3 Owner bulgusu ve düzeltme (Ana Sayfa Günlük)

Owner'ın 2026-10-06 telefonda yaşadığı: ilk gün kapısı — `Main.open_daily_rewards()` o gün sessizce döner, eski madalyon
etkin ve sıradan görünüyordu (QA kaydında `onboarding_completed_day = 2026-10-06`, salt okunur cihaz kanıtı). Ayrıca
inceleme sırasında iki gizli kusur bulundu ve düzeltildi: madalyon etiketi ölü bölgesi (`HomeFeatureButton._has_point`
artık etiket plakasını kapsar) ve günlük pencerenin 300 ms yatışmasız açılış / kapanışı (`Main` açılış ve kapanışta
`settle_touch_input`, GÖREVLER / MEYDAN OKUMA ile aynı). Ödül / kota / ilk gün kuralı / pencere içi DEĞİŞMEDİ.

### 28.4 Kaldırılan yinelenen girişler (+ K10: madalyon etiketi "BONUS SANDIK" → "SANDIK")

MAĞAZA / KOLEKSİYON madalyonları, Hamur "+", Profil avatarı, Harita'ya giden level hapı — hedefleri kabukta (rotalar ve
diğer ekranlardaki kısayollar aynen). Ana Sayfa'nın `shop_requested` / `collection_requested` / `profile_requested` /
`map_requested` sinyalleri yok.

### 28.5 Bileşen değişiklikleri (eklemeli)

`FeatureCard`: `set_tag(text, icon, done)` (başlık satırı sağ ucunda altın ödül / nane tamam cipi — dikkat rozeti değil),
`set_subtitle_size`, `tag_text` / `is_tag_done` / `art_texture`; pasif kartta yazılar TEXT_DISABLED (gri yüzde 4.8:1 —
önceki %55 opak beyaz ~2:1), kuyu soluk, › gizli. `HomeFeatureButton`: etiket plakası isabet alanında; `badge_panel`.

### 28.6 Test ve araçlar

`tools/home_v3_test.tscn` (A–I; `-- daily-only` taban farkı — dokunulmamış `28a5bf1` kodunda 22 kontrol / 5 açık FAIL,
adayda tamamı geçer), `tools/home_ui_test.tscn` (V3 için yeniden yazıldı), `tools/home_v3_shots.tscn` (taban ve aday
aynı araç; 6 görünüm × 8 kare). Kabuğa / eski pill geometrisine dayanan koruma suite'leri aynı niyetle uyarlandı.
Kanıt (son aday `6de0410`): kontrollü tam masaüstü kapısı (gate3) 56 / 56 temiz (home_v3_test dahil), 7248 kontrol,
0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı bayt-aynı; `home_v3_test` 191 / 191 (K9 dahil). Görsel inceleme adayında
(`6e88368`) 56 / 56, 7243 kontrol.

### 28.7 Bilinçli olarak YAPILMAYAN

TASK/059 Harita V3 / Meydan Okuma rotası *(sonra TAMAM + MAIN — §30)* · TASK/060 ödüllü güçler *(sonra TAMAM + MAIN — §31)* · TASK/061 görev manuel talebi / devir / görev rozetleri ·
TASK/062 Başlangıç Paketi (fiyat / 72 saat / gerçek hak akışı) · TASK/063 Meydan Okuma merkezi · TASK/064 kalan cila.
~~GAME_DESIGN ifadeleri owner onayını bekliyor~~ → owner onayıyla yalnız ifade güncellendi (`6de0410`: §5.4.1 / §5.8 /
§5.10 / §5.11 / §7 / §12.3; kural / sayı / ekonomi aynen).

### 28.8 Son cila — K9 terimleri (owner kararı, yalnız Ana Sayfa)

Oyuncu seviyesi (XP ile) ile harita ilerlemesi aynı ekranda karışmasın: oyuncu rozeti **"SV. N"** (`HomeScreen.
STATUS_LEVEL_CAPTION` → `PlayerLevelBadge.set_caption`; varsayılan "LV." Profil / sonuç ekranında aynen), OYNA'nın üstü
**"SIRADAKİ BÖLÜM N"** (`NEXT_LEVEL_FORMAT`); sonsuzda "SONSUZ MOD" + rekor, yıldız toplamı aynen. Yeniden tasarım YOK;
Günlük sözleşmesi (ilk gün kilidi, kart hedefi, etiket isabet alanı, açılış / kapanış yatışması, öne dönüş tazelemesi)
aynen.

### 28.9 Gerçek Samsung A36 kapısı (K9 adayı `6de0410` — K10 öncesi, tarihsel) — GEÇTİ

QA paketi `com.obappstudio.squishymerge.qa` (Google TEST reklamları), QA APK `6de0410`'dan. 9 fiziksel kare (1080×2340):
Ana Sayfa gerçek TEST banner'lı / banner'sız, seçili ANA SAYFA, ilk gün kilitli, hepsi tamam, GÜNLÜK / MEYDAN OKUMA /
GÖREVLER pencereleri. Gerçek dokunuşla her giriş tam bir kez; çift dokunuş tek açılış / tek Harita geçişi; basılı tut +
bırak tek açılış; sürükle-bırak iptali 0; ilk gün kilitli kart 0 açılış; öne dönüş doğru; 0 SCRIPT ERROR / 0 çökme / 0
ANR. Gerçek Google TEST banner (yerleşim kanıtı, politika sertifikası DEĞİL): 113 tuval px = 170 fiziksel px; tepsinin alt
kenarı ile banner arasında ~42 fiziksel px (~28 tuval px) koyu aralık, çakışma yok. Fiziksel görsel değerlendirme:
hiyerarşi masaüstüyle aynı, "SV." ve "SIRADAKİ BÖLÜM 5" okunur, kırpma / taşma yok — TASK/058'e özgü gerileme yok.
Engellemeyen not (TASK/058 dışı): banner yuvası hiç yokken kabuk tepsisi ekran altına ~12 fiziksel px yakın oturuyor
(TASK/057 `GlobalNav`, değişmedi) — TASK/064 cila turunda değerlendirilebilir.

### 28.10 K10 — kompakt özellik karoları (owner onaylı, main'de)

Owner gerçek A36'da elle denedi: "Alt bar iyi. Günlük ve Meydan Okuma çok büyük, ortada ağır duruyor; fazla yazı."
Yalnız bu bölge yeniden kuruldu; durum satırı, logo, maskot, GÖREVLER / SANDIK, "SIRADAKİ BÖLÜM N", OYNA, kabuk, banner
entegrasyonu, rotalar ve oyun mantığı aynen.

- **Bileşen:** `FeatureTile` (V3, yeni; `FeatureCard` değişmedi): `[candy ikon kuyusu 80] TEK KELİME (Baloo 28) /
  [durum cipleri]`, köşede `AttentionBadge`, alınacak varsa vurgu renginde hale; › YOK; karonun tamamı tek hedef (kuyu /
  kelime / cipler fare almaz); basış dudağı + UiMotion squash; pasifte gri yüz. Cip türleri: altın (ödül / HAZIR) · nane
  (✓ TAMAM) · bilgi (sayı: seri, hamle) · pasif (koyu hap: YARIN).
- **Yerleşim:** OYNA'nın altında YAN YANA iki karo (16 px ara, yarım sütun 328 × 108 px — TOUCH_TARGET 84'ün üstünde);
  MEYDAN gizliyse GÜNLÜK ortada. İki büyük kart (2 × 124 + 14) yerine tek sıra (108): maskot 720×1280 449 → 600 ·
  16:9 + banner 112 361 → 486 · 16:9 + banner 128 347 → 465 · A36 + banner 528 → 600 (tuval px).
- **Metin:** "GÜNLÜK ÖDÜLLER" → "GÜNLÜK", "MEYDAN OKUMA" → "MEYDAN", seri cümlesi → 🔥 N, "ücretsiz sandık hazır" /
  "Giriş ödülü hazır" → "HAZIR", "bugünlük tamam" / "Bugün tamamlandı · yarın yenisi" → "TAMAM", "Yarın açılır" →
  "YARIN", "Dev Dumpling yap · 38 hamlede" → hedef portresi + "38 HAMLE" (oyun HUD'unun kelimesi), "+20 HAMUR" → Hamur
  ikonu + "+20", "BONUS SANDIK" → "SANDIK". Pencerelerin içi DEĞİŞMEDİ (ayrıntı orada).
- **Test:** `home_v3_test` (yapı: FeatureCard yok, iki FeatureTile yan yana / yarım sütun / ≥ 84; durumlar; ikon + kelime +
  karo dokunuşu tam bir kez, iptal 0, çift dokunuş tek; Ana Sayfa'da uzun / açıklayıcı metin sızmaz; kaynak sözleşmesi;
  maskot ≥ 440). **Kanıt (son aday `9b4e2ed`):** `home_v3_test` 229 / 229; kontrollü tam masaüstü kapısı 56 / 56 temiz,
  7286 kontrol, 0 FAIL, 0 SCRIPT ERROR, bot 2 / 2, sahibin kaydı bayt-aynı; 4 / 4 hafif negatif kontrol öldü. **Gerçek
  Samsung A36 — GEÇTİ:** 9 fiziksel kare; karolar 492 × 162 fiziksel px, tepsiden 81 px yukarıda; GÜNLÜK / MEYDAN gövde /
  ikon / kelime dokunuşu tam bir kez, çift dokunuş tek, iptal 0, kilitli 0; 0 SCRIPT ERROR / 0 çökme / 0 ANR; gerçek TEST
  banner karoları sıkıştırmıyor (yerleşim kanıtı, politika iddiası değil). Ayrıntı PROJECT_STATUS §4.38.

## 29. TEXT-LIGHT / ICON-FIRST — Product Vision V3 metin ilkesi (owner, TASK/058 K10)

**Kural:** normal oyun gezinmesi ve özellik girişlerinde `İKON + TEK KELİME + SAYI / ROZET / İLERLEME`, şunun yerine:
`BAŞLIK + ALT YAZI + AÇIKLAMA + OK`. Hub ekranı bir uygulama listesi değil, bir oyun HUD'u gibi okunur: karakter + OYNA +
oyun sistemleri. Oyuncu görsel dili anlar; görsel durum anlamı taşıyorsa açıklayıcı metin YAZILMAZ.

- **Tercih:** güçlü ikon / sanat · tek kelime etiket (Türkçe doğal kalır — zorlama kısaltma yok: "GÖREVLER" kalır) ·
  sayı (seri, kalan, ödül) · rozet ("!", N/6) · ilerleme (halka / ray) · görsel durum (kilit, ✓, hale, soluk).
- **Kaçın:** paragraf benzeri alt yazı, uzun yatay bilgi satırları, gereksiz › okları, eşit ağırlıklı metin blokları,
  aynı bilgiyi hem ikonla hem cümleyle söylemek.
- **Şifreli yapma:** tek başına anlaşılmayan ikon + sayı varsa KISA destek kelimesi eklenir ("38 HAMLE" — oyunun kendi
  HUD kelimesi). Yeni veri / ikon uydurulmaz; mevcut gerçek veri kısaltılır.
- **Açık kalır (metin gerekli):** güvenlik, yasal / uyum (yaş, gizlilik, reklam rızası), satın alma onayı, geri alınamaz
  eylemler, hata durumları; pencerelerin İÇİ ayrıntıyı taşıyabilir (giriş kısa, içerik açıklayıcı).
- **Kapsam:** üretim yüzeyinde uygulandı ve owner onaylı, main'de: Ana Sayfa (TASK/058, §28.10; metin denetimi
  PROJECT_STATUS §4.38) + Harita (TASK/059, §30.4) + oyun HUD'u ve refill penceresi (TASK/060, §31). Ürün geneli metin
  yeniden yazımı YAPILMADI. Bu ilke TASK/061–064 yeniden tasarımlarının (Günlük & Görevler, Mağaza, Meydan Okuma merkezi,
  Koleksiyon / Profil / Ayarlar)
  varsayılanıdır — o ekranlar henüz bu ilkeyle uygulanmadı ve owner onaylı DEĞİL (her biri kendi görsel onayını ister);
  kabuk (TASK/057) etiketleri ayrı onaylı görev olmadan değişmez.


---

## 30. Harita V3 — kaydırılabilir candy yolculuk + MEYDAN portalı (TASK/059) — TAMAM + MAIN (`f13fa9c`)

**Durum:** **TAMAM + MAIN** — owner görsel onayı **APPROVED** (2026-10-08; onay YALNIZ Harita V3 içindir); owner onayıyla ff-only `f6dcf29 → f13fa9c` (2026-10-08; merge commit / rebase / squash / cherry-pick / force push YOK; dal `task/059-map-v3` = `f13fa9c` duruyor).
Kabul edilen tasarım: ~1.3× tek tip büyütme + kaydırma (§30 tablo, §30.1), 10 düğüm + Sonsuz ve odak kamerası, görünür MEYDAN
yan portalı (§30.3), kilitli kale "10'U BİTİR" (§30.2), TEXT-LIGHT / ICON-FIRST (§30.4). Unlock / yıldız / ekonomi / ödül /
reklam kuralları DEĞİŞMEDİ. Son üretim / test adayı `c1c58a9`'un masaüstü (57 / 57, 7451 kontrol, 0 FAIL, bot 2 / 2) + gerçek
Samsung A36 Harita kanıtı ve ayrı masaüstü kilit teşhisi (40 / 40) entegrasyondan ÖNCE alındı, yeniden koşulmadı
(PROJECT_STATUS §4.39). QA uygulamasında 4–10'un açık görünmesi QA sürücüsünün eski vitrin ön ayarıdır (`highest_level_unlocked
= 11`, yalnız ilk 3 level'a yıldız) — üretim kilidi ihlali DEĞİL; telefonda normal ilerleme yeniden test edilmedi. Engellemeyen:
`map_level_node.gd` doküman yorumunda eski "BÖLÜM 10" (kod değişmedi); açık doküman takibi GAME_DESIGN §12.1 eski sıkıştırma
ifadesi (kilitli belge, owner izni). TASK/060 TAMAM + MAIN (§31, 2026-10-09), TASK/061+ BAŞLAMADI, Release PAUSED. *(Tarihsel — dal aşaması, 2026-10-08: görsel yön
ChatGPT incelemesiyle güçlü bulundu; owner D1–D7 yanıtı uygulandı (D3 kale "10'U BİTİR", D1 GAME_DESIGN §5.11 yalnız ifade);
son tam masaüstü kapısı 57 / 57; gerçek A36 kapısı GEÇTİ (QA paketi, `c1c58a9`).)* Paket:
`build/qa_059_owner_review/TASK059_OWNER_REVIEW.zip` (git dışı).
§15 TARİHSEL (f6dcf29 haritası). Kural / sayı / kayıt / ekonomi DEĞİŞMEDİ (GAME_DESIGN §5.5 aynen).

**Karar (Seçenek A, ölçülerek):** ikinci bir harita sistemi YOK — aynı owner zemini, aynı on düğüm konumu, aynı Catmull-Rom
`MapTrail`, aynı `MapLevelNode` durumları, aynı giriş / açılış animasyonları ve aynı `level_chosen` yolu; değişen dünyanın
ölçeği ve kamerası. Zemin TEK TİP ölçekle (`WORLD_ZOOM` 1.3, ya da ekranı kaplayan cover — hangisi büyükse) büyür ve sabit
kabuğun (üst satır + gezinme kabuğu + banner yuvası) ARKASINDA dikeyde kayar. Eski sığdırma yolundaki dikey sıkıştırma
(`sy/sx` 0.82–0.94, `MIN_SQUASH*`, kurdele bırakma) KALKTI. Fizibilite ölçümü (`build/qa_059/shots/FEAS_*`): 1.45 A36'da 1:1
yumuşak (2.18× fiziksel), 1.15 A36'da neredeyse kaymıyor (205 px); 1.3 A36'da 1.95× (bugünkü onaylı A36 haritası 1.83×).
Yeni sanat / sprite / gerilmiş bitmap YOK; tek uzatmalar mevcut 6 satırlık aynalı gök şeridi (üst) ve kabuğun arkasında
kalan aynalı toprak bandı (alt — MEYDAN OKUMA penceresi açıkken kabuk gizlenince alt kenarda koyu şerit kalmaz).

| Görünüm | Kaydırma aralığı (px) | Giriş odağı L5 |
|---|---|---|
| 720×1280 | 0–484 | 289 |
| 720×1280 + banner 112 | 0–616 | 342 |
| 720×1280 + banner 128 (en dar) | 0–632 | 352 |
| 720×1600 | 0–164 | 41 (pill düzeltmesi) |
| A36 benzeri 720×1560 + üst 61 | 0–265 | 42 (pill düzeltmesi) |
| A36 benzeri + üst 61 + banner 112 | 0–397 | 279 (pill düzeltmesi) |

### 30.1 Kamera ve girdi

- **Kamera:** `_scroll` ∈ [0, sınır]; 0'da gök bandı ekranın tepesinde (kale + son level'lar), sınırda zeminin alt kenarı
  kabuk tepsisinin üst kenarında (level 1 + OYNA plakası tepsinin / merkez dairenin üstünde). Her GİRİŞTE (sekme geçişi,
  oyundan dönüş) odak düğümüne (sıradaki level; her şey bitmişse Sonsuz) döner; ziyaret içinde oyuncunun kaydırması korunur
  (aynı sekmenin yeniden istenmesi — pencere kapanışı — kamerayı oynatmaz). Odak düğümünün görsel merkezi düğümlere açık
  bandın %58'inde; dinlenme konumunda bir düğüm / plaka / kilit rozeti / portal üst satır pill'lerinin altında yarım kalacaksa
  kamera en çok 160 px kayar (mümkünse). Geç gelen banner yuvasında oyuncu kaydırmadıysa odak korunur. Yeni açılan level'da
  kamera bir önceki düğümden yenisine 0.45 s süzülür (açılış animasyonu aynen).
- **Jest sahibi:** kayan `World` kontrolü (MOUSE_FILTER_STOP); düğümler ve portal `MOUSE_FILTER_PASS` (basış düğüme işlenir
  VE dünyaya ulaşır). Dikey 14 px eşik → sürükleme; `NOTIFICATION_SCROLL_BEGIN` BaseButton basışını iptal eder (sürükleme level
  / pencere BAŞLATMAZ). Bırakışta sönümlü savurma (≤ 3200 px/s, sınırda durur, taşma yok); iptal edilen bırakış
  (ACTION_CANCEL) ya da duran parmak savurmaz. Savurma / süzülme sürerken gelen dokunuş yalnız kamerayı durdurur
  ("yakalama"; altındaki düğüm başlamaz). Sınırın ötesine sürüklenip dönülünce kamera hemen izler. Masaüstünde fare tekerleği.
- **İptal:** ekran gizlenince, tazelemede, Android GERİ'de, pencere odağı kaybında ve Main `_sync_nav`'da (pencere açık /
  başka sekme / oyun / sonuç) jest eylemsiz biter (basılı düğüm / portal: GestureGuard `invalidate`); gizlenen haritanın açılış
  animasyonu (sesi dahil) durur. Düğüm basışlarının sahibi TASK/055 GestureGuard (değişmedi); 300 ms parmak yatışması aynen.
- **Sabit üst satır:** pill'ler (⭐ toplam yıldız, Hamur) dokunuşu TUTAR — altlarına kayan düğüme dokunuş geçmez; pill'in
  üstünden başlayan sürükleme dünyayı yine kaydırır. Hamur "+" → Mağaza aynen.

### 30.2 Düğümler ve Sonsuz

- Perspektif çapı 84 → 72 × düğüm ölçeği (dünya ölçeğinin yarısı kadar büyür; taban: en uzak düğüm ≥ `TOUCH_TARGET` 84) —
  1.3'te 97.7 → 84 px, sıradaki ×1.14 (111 / 96), Sonsuz 135 px. Dokunma alanı = gövde + plaka (`_has_point`): "OYNA"
  kelimesine dokunuş da düğümündür (TASK/058 Günlük plakası dersi); komşularla çakışmaz (testli).
- Sonsuz: kilitliyken soluk taç + kilit rozeti + plaka **kilit ikonu + "10'U BİTİR"** (owner D3: tek eylem — level 10'u
  bitir; ilk adaydaki "BÖLÜM 10" kalenin kendisini "bölüm 10" gibi okutabiliyordu; 15 px, altı görünümde sığar; kural aynı —
  Level 10 tamamlanınca); açıkken altın + taç + SONSUZ + pırıltı, rekor varsa "Rekor 12 480", yoksa plaka YOK.

### 30.3 MEYDAN portalı (`MapChallengePortal`) + yan yol

- **Yer:** sol pembe köprünün sol ucu (doku (176, 692)) — zeminin kendi yan yolu, 1.3'ün yatay kırpmasında (görünen doku x ≈
  83..637) ekranda; ölçülen tüm görünümlerde HER kamera konumunda düğümlere açık bantta (keşif için kaydırma gerekmez).
- **Kimlik (level düğümü DEĞİL):** owner `badge_starburst` yıldız halkası (yavaş döner) → pembe candy kuyu (`UiKit.candy_well`)
  içinde bugünün GERÇEK hedef dumpling'i (T5 / T6) → pembe "MEYDAN" plakası → durum çipi: bekliyor = altın Hamur ikonu + "+20"
  (Ana Sayfa MEYDAN karosuyla aynı gerçek ilk başarı ödülü), bugün tamamlandı = nane ✓ (portal sakinleşir: halka durur, hale /
  pırıltı söner). Sahte süre / ödül / deneme sayısı YOK; "!" (alınacak ödül) kullanılmaz.
- **Yan yol:** ana patikanın 5→6 kesiminin ortasından (level düğümüne değil — portal ilerlemeye bağlı değil) köprü boyunca
  portala; `MapTrail` yan yol paleti (krem çizgi + sıcak pembe boncuk, ×1.35 kalınlık), her zaman "yanık".
- **Rota:** `challenge_requested` → Main'in MEVCUT `open_daily_challenge()` (artık Ana Sayfa YA DA Harita öndeyken açılır;
  pencere onu açan ekranındır — başka ekrana geçişte kapanır, GERİ / X / karartma kapatınca oyuncu açtığı ekranda kalır).
  Pencere içeriği, BAŞLA'nın gün yeniden okuması, ödül ve meydan okuma round'undan çıkış (sonuç "ANA SAYFA" → Ana Sayfa)
  DEĞİŞMEDİ. Gün gerçeği yoksa / onboarding bitmemişse portal + yan yol gizli. Ana Sayfa MEYDAN karosu aynen geçerli.
  Meydan Okuma merkezi / landing **TASK/063**'ün.

### 30.4 Üst satır ve text-light (§29)

"HARİTA" kurdelesi gizli (ekran kimliği kabuğun seçili HARİTA'sında); solda yalnız-gösterim ⭐ toplam yıldız pill'i ("11/30",
gerçek `stars_for_level` toplamı), sağda Hamur pill'i. Haritanın görünen metinleri: düğüm numaraları · OYNA · SONSUZ ·
"Rekor N" · kilit + "10'U BİTİR" · MEYDAN · "+20" / ✓ · "N/30". "Level 10'u bitir" ve "Rekor bekliyor" kalktı. Kabuk (TASK/057)
ve Ana Sayfa (TASK/058) DEĞİŞMEDİ.

### 30.5 Test ve araçlar

`tools/map_v3_test.tscn` (165 kontrol; gerçek Main, `user://qa_map_v3/` kaydı, gerçek parmak olayları): 6 görünüm geometrisi,
odak / kırpma / giriş politikası, dokunuş / sürükleme / iptal / bayat bırakış / GERİ / sekme / savurma / yakalama / tekerlek,
MEYDAN portalı + Ana Sayfa MEYDAN + pencere sahipliği + gün dönümü, kayıt yazılmaz, animasyon, sahiplik + text-light. Uyarlanan
koruma suite'leri (niyet aynı): `map_ui_test`, `global_nav_shell_test`, `monetization_test`, `daily_challenge_ui_test`,
`start_level_touch_settle_test` (bitmiş oyuncuda level 3 önce kamerayla görünür yapılır). Çekim:
`godot --path . res://tools/map_v3_shots.tscn -- <dir> [GxY] [banner|a36|a36nb] [slot=N] [zoom=Z]` (taban ve aday AYNI araç;
kayıt yönlendirilir). Tasarım dışı bırakılanlar (owner kararı): `02_OWNER_DECISIONS.md` (ZIP).


---

## 31. Gameplay HUD V3 + ödüllü güçler (TASK/060) — TAMAM, main'de (COMPLETE + MAIN)

**Durum (2026-10-09):** **TAMAM + MAIN** — owner görsel onayı + owner'ın gerçek Samsung A36 elle oynanış testi APPROVED /
PASS (yalnız TASK/060); owner onayıyla ff-only `75fe3f3 → 27b60e5` (merge commit YOK; dal duruyor). Gerçek A36 cihaz kapısı
GEÇTİ (üretim kodu `8924974`), tam masaüstü kapısı `27b60e5` 59 / 59 — entegrasyondan ÖNCE; entegrasyonda yeniden koşulmadı
(§31.5). Kural tarafı: GAME_DESIGN §5.7.3 (güç başına günde 2 ödüllü refill). TASK/061+ BAŞLAMADI.

*(Tarihsel — dal aşaması, 2026-10-08:)* **Durum:** dal `task/060-gameplay-hud-v3-rewarded-powers` (taban `75fe3f3` = TASK/059 sonrası kanonik main), **main'de
DEĞİL, owner onaylı DEĞİL**. Yalnız oyun HUD'unun güç bölgesi ve bağlı stok 0 refill penceresi yenilendi; Ana Sayfa V3,
Harita V3, küresel gezinme, oyun fiziği ve diğer pencereler DEĞİŞMEDİ. Kural tarafı: GAME_DESIGN §5.7.3 (güç başına günde
2 ödüllü refill). Gerçek Samsung A36 TEST-reklam kapısı owner görsel onayından SONRA.

### 31.1 Güç madalyonu (`PowerMedallion`, `UiKit.power_slot`)

- Tek candy madalyon (V3 `UiKit.draw_candy_circle`): gövde gücün vurgu rengi (`PowerUp.ACCENTS` — Bomba pembe, Büyütücü
  altın, Sarsıntı cyan, Temizleyici yeşil), krem halka 3 px, dudak 6 px + erik dinlenme derinliği + gloss; owner güç ikonu
  gövdenin %84'ü (~65 px). Eski tepsi (`PanelTray` + gölge + taban + gloss) ve madalyon yuvası (`hud_socket`) KALKTI —
  çerçeve-içinde-çerçeve azaldı.
- **Stok kabarcığı YALNIZ rakam** ("0", "1", "3", "12" — "x1" / "×1" / "STOK" yok): sağ alt, 36 px lacivert-mor candy daire,
  beyaz rakam 22 px; stok 0'da gri kabarcık + KOYU rakam (kontrast) + gövde lavantaya solar, ikon rengini koruyarak soluk
  (dokunuş → refill); çok haneli stok (10+) kabarcığı sola doğru hap biçiminde genişletir.
- Durumlar: **silahlı** (Bomba / Büyütücü hedeflemede) kalın CYAN halka 6 px + parlak cyan hale — board'daki hedef
  vurgusuyla aynı renk; **kapalı** (mola / pencere dondurması) `disabled` + %55; **basılı** yüz dudağa iner + `UiMotion`
  squash. HUD'da metin etiketi yok (TEXT-LIGHT: ikon + rakam).
- **Dokunma alanı = düğme dikdörtgeni 86 × 92** (her iki boyutta ≥ `TOUCH_TARGET` 84; A36'da ~48 dp), ikili arası 6 px —
  dokunma alanları çakışmaz; görsel gövde dokunma alanının içinde ortalı, kabarcık ≤ 4 px taşar (dokunma haritası =
  görsel). İkilinin dışı eski tepsiyle aynı 178 px → hedef kartı 300 px, HUD satırları (64 + 8 + 104), board / kamera
  zoom / şerit TABANLA birebir (6 görünüm ölçüldü — `hud_v3_test` C).
- Girdi: `GestureGuard` (TASK/055) aynen — iptal edilen dokunuş / madalyondan sürükleyip çıkma eylem üretmez; stok 0
  basışı tek refill penceresi.

### 31.2 Yerleşim (değişmeyen sözleşme)

`GameplayLayout`: `SLOT_SIZE` 78×82 → **86×92**, `SLOT_GAP` 8 → **6**, `TRAY_PAD` 7 → **0** (tepsi dikdörtgeni yalnız
yerleşim kutusu, 178 × 92). Satır 2'nin yüksekliği (104), `GOAL_GAP`, hedef kartı, board bölgesi, kamera sığdırma, kompakt
kip ve banner yuvası DEĞİŞMEDİ; fizik / kap / FLOOR_Y / taşma / nişan koordinatları DEĞİŞMEDİ. TASK/056 uzun hedef adları
(T2 / T5 / T7) aynı 300 px kartta sığar (`target_card_text_fit_test` 328 / 328). Günlük meydan okumada dört madalyon ve
ikili kutuları gizli, çubuk kilitli (TASK/047).

### 31.3 Refill penceresi V3 (`scripts/ui/power_refill.gd`)

- `modal_shell`, **kurdele = gücün adı** ("BOMBA"), oturmuş X; hero: güç vurgusunda candy kuyu + gerçek güç sanatı +
  stok kabarcığı YALNIZ rakam ("0").
- Gövde: yan yana iki **"+1" karosu** (düz yumuşak yüzey, üstten hizalı): film kuyusu + "+1" + `SquishyButton`
  REWARDED_AD "İZLE" + **BAŞARILI kullanım cipi `0/2 → 1/2 → 2/2`** (kalan hak değil) · Hamur kuyusu + "+1" +
  `SquishyButton` CURRENCY gerçek fiyat (`PowerUpEconomy.price`) + bakiye (ikon + rakam).
- Durumlar: 2/2 → EXHAUSTED + "Bugünlük bitti — yarın yenilenir."; sağlayıcı / SDK / yaş / rıza yok → UNAVAILABLE + kısa
  sebep ("Ödüllü reklam henüz bağlı değil." / "Reklam hazırlanıyor…" / nötr not); talep açık → pasif + "Reklam isteniyor…";
  Hamur yetmiyor → INSUFFICIENT (V3: soluk, dokunulabilir; basış hiçbir şey almaz, `ui_invalid`) + "Hamur yetersiz".
  Her durumda sebep TEK yerde (ilgili karo; altlıkta ikinci kopya yok — altlık yalnız sağlayıcının "tamamını izle" /
  gösterim hatası gibi ek bilgisi için). Ödüllü talep açıkken Hamur düğmesi kilitli; Hamur satın alması açık talebin
  token'ını ve sağlayıcı talebini kapatır (geç ödül kapanmış pencereye düşmez). Bir gücün 2/2'si diğer güçlerin penceresini
  etkilemez. Gizli ücretsiz güç / ödül CTA'sı YOK. Küçük uyarı yazıları (karo sebebi, yetersiz bakiye, altlık notu)
  `UiTokens.TEXT_WARNING_STRONG` (A36 ölçümü 4.82:1 — §31.5).
- KAPAT (`SquishyButton` SECONDARY) / X / karartma / Android geri → hiçbir şey alınmaz, oyun sürer. Açılış / satın alma /
  kapanış mevcut 300 ms parmak yatışmasını kurar: hızlı çift dokunuş yeni pencereyi kapatmaz, alttaki board'a bırakış ya da
  yeniden açılan hedeflemeyle gücün istemeden kullanımı olmaz.

### 31.4 Kanıt ve araçlar

`tools/hud_v3_shots.tscn` (taban ve aday AYNI araç; yönlendirilmiş test kaydı): 6 görünüm (720×1280, +112 / +128 banner,
720×1600, A36 benzeri 1080×2340 güvenli pay 61 ± banner 112) × 14 kare — HUD stok 3 / 1 / 0 / 2, silahlı Bomba / Büyütücü,
kapalı çubuk, L8 / L3 hedef adları, meydan okuma, refill 0/2 · 1/2 · 2/2 · başka güç 0/2 · sağlayıcı yok · Hamur yetersiz ·
talep bekliyor. Testler: `hud_v3_test`, `rewarded_powers_test` (+ uyarlanan suite'ler; PROJECT_STATUS §4.40). Not: A36
benzeri çekimlerde TABAN karelerinde skor kartının üstünde soluk plaka = çekim aracının güvenli payı board kurulduktan
SONRA vermesinin yan etkisi (cihazda pay ilk yerleşimde bilinir; aday çekimlerinde araç dekoru eşitler) — ürün değişikliği
değil.

### 31.5 Gerçek A36 doğrulaması ve main entegrasyonu (2026-10-09)

- **Cihaz (gerçek Samsung A36, 1080×2340, QA paketi, Google TEST kimlikleri):** dört madalyon gerçek stok rakamlarıyla
  (3 / 1 / 0 / 2), Bomba / Büyütücü silahlı halkası belirgin, hedef kartı / skor / sıradaki / board / gerçek TEST banner ile
  çakışma yok (dokunma alanı 129×138 fiziksel px ≈ 49 dp); refill durumları 0/2 · 1/2 · 2/2 · başka güç 0/2 · Hamur yetersiz ·
  sağlayıcı hazır değil · talep bekliyor çekildi (son ikisi QA-only sahte arka uçla — gerçek SDK kanıtı değil); meydan okumada
  madalyon yok. Kareler `build/qa_060-gate/device/final_real_a36/` (git dışı).
- **Cihazda bulunan okunurluk düzeltmesi (`8924974`):** küçük uyarı yazıları (karo sebebi "Bugünlük bitti — yarın
  yenilenir." / "Hamur yetersiz", yetersiz bakiye, altlık notu) `TEXT_WARNING` #d4762b ile açık karoda 2.34:1 ölçüldü →
  refill'de `UiTokens.TEXT_WARNING_STRONG` #94450a, cihazda **4.82:1**; yazı boyutu (V3 secondary 16 px), ortak
  `TEXT_WARNING` ve diğer ekranlar DEĞİŞMEDİ. `hud_v3_test` kontrast + token kontrolü taşır.
- **Bilinçli olarak değişmeyen:** oyun HUD'unun 56 px köşe butonları (geri / ayarlar / çıkış) — TASK/064; Mağaza / Profil güç
  kartlarındaki "×N" — TASK/062 / TASK/064.
- **Entegrasyon:** ff-only `75fe3f3 → 27b60e5` (2026-10-09); son tam masaüstü kapısı `27b60e5` 59 / 59, 7601 kontrol, 0 FAIL
  (`27b60e5` yalnız test kodu); PROJECT_STATUS §4.40.

---

## 32. Günlük & Görevler V3 — ÖDÜLÜ AL + dönem sonu teslimi (TASK/061) — TAMAM + MAIN

**Durum:** **TAMAM + MAIN** — owner onayıyla ff-only `60f6202 → fab7095` (2026-10-12; dal `task/061-daily-missions-v3`
duruyor). Owner görsel onayı **APPROVED** + owner'ın elle Samsung A36 testi **PASS** (2026-10-12, yalnız TASK/061).
Kural tarafı GAME_DESIGN §5.10 (TASK/061 paragrafı: AKTİF → TAMAMLANDI → ÖDÜLÜ AL → ALINDI + kapanan dönemin alınmamış
ödülü tam bir kez teslim). Yalnız GÖREVLER penceresi, görev kartı, Ana Sayfa GÖREVLER madalyonunun rozetleri ve sonuç
ekranının görev rozeti değişti; GÜNLÜK ÖDÜLLER penceresi / Günlük karosu / Ana Sayfa V3 yerleşimi / maskot / OYNA /
kabuk DEĞİŞMEDİ. TEXT-LIGHT (§29): pencere içi kısa metin; yeni açıklama paragrafı yok.

### 32.1 Görev kartı (`MissionCard` V3)

Malzeme aynı (`card_bevel_soft` gövde + 3 px durum halkası; kök düz `Control`, halka kökün tam dikdörtgeni — §24.2
kuralı). Sağda **sabit 156 px ödül yuvası** ve sabit 96 px sayaç (tik + "120 / 120") — üç durumda aynı genişlik → altı
kartın rayları her durumda hizalı (`missions_ui_test` her görünümde ölçer); ödül miktarı her durumda AYNI yerde görünür:

| Durum | Gövde / halka | İlerleme | Ödül yuvası |
|---|---|---|---|
| **AKTİF** | krem / lavanta | nane ray kısmi, "7 / 15" | pasif ödül kutusu: krem düz kutu + 2 px lavanta kenar, owner Hamur sanatı + "+10" (altın fiyat dili; dudak / gölge / gloss YOK — basılabilir görünmez, dokunma almaz) |
| **ALINABİLİR** | açık altın `#fff1cf` / altın | ray dolu, nane tik + "15 / 15" (sayı birincil erik — okunurluk) | **ÖDÜLÜ AL** — `SquishyButton` REWARD (nane candy) iki satır: "ÖDÜLÜ AL" + Hamur sanatı "+10" |
| **ALINDI** | açık nane / nane | ray dolu, nane tik + sayı | `SquishyButton` CLAIMED: düz krem + nane tik + "ALINDI" (pasif) |

Durum yalnız renkle anlatılmaz: metin (ÖDÜLÜ AL / ALINDI) + ikon (tik, Hamur) + ilerleme sayısı. Kontrast (WCAG, token
değerlerinden — `build/qa_061/contrast.py`): pasif kutuda altın "+10" kremde 3,57:1 (22 px kalın, büyük yazı eşiği 3:1;
ilk taslağın lavanta-gri kutusu 2,73:1 idi), ÖDÜLÜ AL lacivert / nane 8,08:1, ALINDI nane koyu / krem 3,20:1 (21 px
kalın), sayaç birincil erik 9,89:1 (TASK/046'nın nane sayısı açık zeminde 16 px'te ~3:1 kalıyordu). CTA görseli
`TOUCH_COMPACT` 64 px (kart içi kompakt eylem, §27.1), **dokunma alanı dikeyde `TOUCH_TARGET` 84 px (A36'da 48 dp)**,
yanlarda +8 px — `ClaimButton._has_point`; alan kartın içinde kalır (komşu karta / başka kontrole taşmaz). Kartın
kendisi dokunma almaz (kaydırma kartın üstünden başlar); CTA kaydırılan içerikte `set_scrollable(true)` — kaydırma
başlayınca basış iptal, talep YOK; eylem `GestureGuard.on_pressed` (ACTION_CANCEL / gizlenme / odak kaybı / GERİ
eylemsiz). Kart yalnız `claim_pressed(id, period_key)` yayar; ödülü SaveManager verir.

### 32.2 GÖREVLER penceresi

İskelet aynı (`modal_shell("GÖREVLER", 600)`, pembe kurdele, X, karartma, Android GERİ, üst güvenli pay, banner
yuvasının üstü, GÜNLÜK / HAFTALIK bölümleri + sabit ipuçları, üçer kart). **Hero:** hedef picto + "N / 6" + "GÖREV" +
**alınabilir ödül sayısı** (`AttentionBadge` COUNT, 0 → gizli) · ray (6/6 VE hepsi alınmışsa altın + yıldız) · not
**"Tamamla, ödülünü al!"** (hepsi alınınca "Hepsi tamam!"; eski "Ödüller görev tamamlanınca otomatik eklenir."
kaldırıldı — artık yanlıştı). **Talep geri bildirimi** (yalnız talep Hamur verdiyse — CLAIMED ya da AUTO_CLAIMED):
kartlar kanonik veriden tazelenir, ödül yuvasının candy pop'u (%10 — tam genişlikteki kart değil, halkası kırpılmasın),
CTA'nın üstünden yükselip solan owner Hamur sanatı + "+N" = bu talebin verdiği TOPLAM Hamur (pencere gece yarısını açık
geçtiyse kapanan dönemin diğer teslimleri dahil — bakiyedeki artışın aynısı; 0,85 sn, dokunma almaz), `daily_reward`
sesi + hafif titreşim; Ana Sayfa'nın Hamur hapı pop'la güncellenir, GÖREVLER rozetleri tazelenir. Tam ekran kutlama /
parçacık / ikinci pencere YOK. Hamur vermeyen talep (`ui_invalid`) yalnız tazeler. **Kayıt güvenliği (son
sertleştirme):** kutlama (yuva pop'u / "+N" / `daily_reward` / titreşim / Ana Sayfa hap pop'u) YALNIZ talep kanonik
kayıtta doğrulanınca. Kaydedilemedi (`SAVE_FAILED`) → kart ÖDÜLÜ AL kalır, hero notu **"KAYDEDİLEMEDİ"**
(`TEXT_WARNING_STRONG`, krem zeminde 6,31:1) + `ui_invalid`; kayıt bekliyor (`SaveFile.Outcome.PENDING`) → kart ALINDI
(kurtarılacak kopyayla aynı gerçek), not **"KAYIT BEKLİYOR"**, bakiye pop'suz; not bir sonraki tazelemede normale döner.
Dönem noktası teslimi aynı ilke: PENDING'de hap pop'suz, FAILED'de teslim yok (sonraki noktada tam bir kez).

### 32.3 Ana Sayfa GÖREVLER madalyonu (TASK/058 yerleşimi aynen)

İki AYRI anlam, iki rozet: sağ üst altın **"N/6"** = içinde bulunulan dönemlerde TAMAMLANAN görev (alınabilir + alınmış;
6/6 VE hepsi alınmışsa nane) · sol üst **dikkat sayısı** = ÖDÜLÜ AL bekleyen görev (`HomeFeatureButton.attention()` →
`AttentionBadge` COUNT; Günlük karosunun "!" dikkat diliyle aynı aile, mercan). Örn. 2 tamam, 1 alındı → "2/6" + "1".
Madalyon boyu / dokunma alanı / maskot / OYNA / kabuk değişmedi; rozet fare almaz.

### 32.4 Sonuç ekranı görev rozeti (`ResultProgressStrip`)

"GÖREV TAMAMLANDI" / "2 GÖREV TAMAMLANDI" (nane hap) + içinde krem düz **"ÖDÜLÜ AL"** etiketi (hediye picto): Hamur
miktarı YOK (round görev Hamur'u vermez), etiket buton DEĞİL (düz, fare almaz) — oyuncuyu GÖREVLER penceresine
yönlendirir. Bloklamaz; ikinci pencere / talep yok. Round, kapanan dönemin alınmamış ödülünü teslim ettiyse (gece
yarısını geçen round) bu teslim sonuçta görev Hamur'u gibi gösterilmez (sonuç Hamur cipi kanonik bakiyeyi zaten içerir).

### 32.5 Dönem noktaları (Main)

Dönem geçişi `SaveManager.settle_missions()` — açılış (`DailyRewards.observe_day` sonrası), öne dönüş, `_show_tab`
(ekranlar tazelenmeden önce), `open_missions`; round sürerken atlanır (round bitişi kendi tek yazmasında uygular).
Teslim yoksa yazma yok; teslim olursa açık pencere, Ana Sayfa rozetleri ve görünen ekranın bakiyesi tazelenir (Ana Sayfa
hapı pop'la; Harita / Mağaza / Koleksiyon / Profil önündeyken o ekranın bakiye satırı). ÖDÜLÜ AL (yalnız Ana Sayfa
sekmesinde, pencere açıkken): `MissionsOverlay.claim_requested` → `Main._on_mission_claim_requested` →
`SaveManager.claim_mission_reward` → `MissionsOverlay.apply_claim` + Ana Sayfa tazeleme. Pencere gece yarısını açık
geçerse dokunuş AUTO_CLAIMED (dokunulan ödül dönem sonu teslimiyle tam bir kez) ve pencere yeni güne tazelenir. Otomatik
GÜNLÜK ÖDÜLLER penceresi GÖREVLER açıkken yine açılmaz ("due" kalır).

### 32.6 Kanıt ve araçlar

`tools/missions_v3_shots.tscn` (`-- <çıktı> [GxY] [banner|a36|a36nb] [only=H|M|R]`; yönlendirilmiş test kaydı, sabit
gün): H 01–04 · M 05–12, 15–17 (+10b talep anı) · R 13–14. Testler: `missions_claim_test` (yeni — talep / göç / dönem
sonu / çökme matrisi / gerçek girdi / ekonomi), `missions_ui_test` (V3 durumları, CTA dokunma alanı her görünümde,
dikkat sayısı yerleşimi), `missions_test` + `result_ui_test` (anlam değişikliği), PROJECT_STATUS §4.41.

### 32.7 Bilinçli olarak YAPILMAYAN

GÜNLÜK ÖDÜLLER penceresinin yeniden tasarımı (TASK/058'de düzeltilen giriş korunur); dönem sonu teslimi için ayrı bir
bildirim / tost (teslim sessiz: Ana Sayfa Hamur hapı güncellenir — owner kararı); görev geçmişi; reklamla yenileme /
ikiye katlama; görev serisi; erişilebilirlik okuyucu adları (projede erişilebilirlik katmanı yok — durumlar metin +
ikonla).

## 33. Mağaza V3 (TASK/062 Phase 1A + 1A.1) — OWNER ONAYLADI (görsel + Samsung A36 elle 7/7, 2026-10-18); yerel dalda, main entegrasyonu BEKLİYOR

**Karar ve kapsam (owner, TASK/062 Phase 1A brief'i):** M8.6-05 Mağaza'sı (§16) Squishy UI System V3 diline (§27) ve
TEXT-LIGHT / ICON-FIRST ilkesine (§29) taşındı; yalnız GERÇEK ürünler (GÜNLÜK ödüller + 4 güç + 20 koleksiyon parçası).
Başlangıç Paketi / gerçek para / indirim / reklam ürünü YOK (Phase 1B ayrı); Ana Sayfa `OfferSlot` BOŞ ve gizli kalır
(§28). Fiyat / ödül / kota DEĞİŞMEDİ. Dal `task/062-shop-v3-starter-pack` (yerel, commit yok).

### 33.1 Kompozisyon (720 tuval; ölçümler `tools/shop_v3_shots.tscn` SHOT-MEASURE)

| Bölge | İçerik |
|---|---|
| ÜST (sabit) | `ScreenTopBar("MAĞAZA")` aynen (pembe kurdele + Hamur hapı; "+" ve geri oku yok) — 720×1280'de 70 px, A36 (üst pay 61) 131 px |
| KATEGORİ (sabit) | `ShopCategoryBar`: ÜCRETSİZ · GÜÇLER · KOLEKSİYON — üç eşit candy cip, 672×64 (her cip ≥ 64 × ~217), satırın 8 px altında; ikon = owner sanatı (sandık · Bomba · Sade Squishy) + tek kelime. Seçili: krem yüz + koyu mor yazı + altın kenar + sıcak altın hale (küresel gezinmenin seçili ailesi); seçili olmayan: koyu hub yüzü + beyaz yazı |
| HAZE | düz koyu bant kategori çubuğunun 6 px altına kadar, sonra 30 px solma; içerik dinlenmede bunun altında başlar (`content_top`: 720×1280 → 178, A36 → 239). Sabit bölge (y 0 → bant sonu) `HeaderBlock` (STOP) ile dokunuşu YUTAR: cip arası / üst boşluk / bant dokunuşu altından kayan karta / CTA'ya düşmez; solma şeridi geçirgen (içerik orada görünür) |
| İÇERİK | ÜCRETSİZ işareti + GÜNLÜK `FeatureCard` (124 px) · GÜÇLER işareti + 2×2 güç kartı · KOLEKSİYON işareti ("N/20" sayaç aksesuarı) — Phase 1A.1: bölüm işareti = ince çizgi · küçük açık lavanta başlık (20 px) · ince çizgi, 34 px (önce 53 px oval plaka; §33.9) + 4 rarity alt başlığı + 3 sütun parça ızgarası; alt pay `64 + UiKit.bottom_inset + nav.reserve()` |
| ALT | küresel gezinme kabuğu (§27; pay 140 / banner'lı 160 / kompakt 120) + banner yuvası (112) — son satır payın ÜSTÜNE kaydırılır |

İçerik uzunluğu 720×1280 + banner: **5 670 → 4 179 px** (−%26; parçalar 2 → 3 sütun) **→ 4 122 px** (Phase 1A.1 hafif
bölüm işaretleri). İlk ekranda ÜCRETSİZ + GÜNLÜK +
GÜÇLER başlığı + ilk güç satırı tamamen görünür (A36'da iki güç satırı + KOLEKSİYON başlığı).

### 33.2 Kategori gezinmesi

Cip `category_selected(key)` → `scroll_to_section(key, animate)`: bölüm başlığı sabit bölgenin hemen altına (0.32 s
cubic kaydırma, içerik sonu sınırında kalır). Seçili cip kaydırmayı izler (`_sync_category`): en üstte ilk görünen bölüm,
başlığı sabit kenarı geçen son bölüm, içerik sonunda son bölüm; programatik kaydırma sürerken hedef seçili kalır,
parmakla kesilirse kaydırma oyuncuya geçer. Cip yeni sahne / ikinci Mağaza açmaz; `GestureGuard.on_pressed` (iptal edilen
dokunuş seçmez). ÜCRETSİZ bölümü onboarding bitmeden gizliyse cipi de gizli.

### 33.3 Kartlar

| Kart | Anatomi | Durumlar |
|---|---|---|
| GÜNLÜK (`FeatureCard`, koyu hub yüzü) | pembe kuyuda sandık sanatı · "GÜNLÜK" (tek kelime; bölüm başlığını tekrarlamaz) · durum cipi · AÇ (PRIMARY kompakt, görsel CTA — kartın tamamı tek hedef, PASS) | cip: dört hak duruyor → altın HAZIR · kısmen → altın "N KALDI" · hepsi alındı → nane ✓ TAMAM; ücretsiz alınacak bir şey varsa (giriş ödülü / ücretsiz sandık) "!" dikkat rozeti (Ana Sayfa GÜNLÜK karosuyla aynı) |
| Güç (`ShopPowerCard`, 328×337) | krem V3 yüzey (yükseltilmiş derinlik, ince lavanta halka) · vurgu renginde candy kuyu 150 + owner sanatı 124 · sağ üst omuzda stok kabarcığı 58 (lacivert — Phase 1A.1'den beri 0'da da AYNI lacivert + beyaz rakam, gri değil; YALNIZ rakam) · Türkçe büyük harf ad (Baloo 26) · fiyat CTA'sı = `SquishyButton CURRENCY NORMAL` 296×84 (Phase 1A.1: küçük "AL" 22 + Hamur ikonu 36 + rakam 26 px; Hamur yetmezken "AL" yok) | yeterli → nane; yetmiyor → INSUFFICIENT (krem yüz + mercan rakam, DOKUNULABİLİR — sallanma + "HAMUR YETMİYOR · N EKSİK"); PURCHASED → kart pop + kabarcık pop + nane parıltı + 5 yıldız |
| Parça (`ShopSkinCard`, 216×290) | krem V3 yüz, rarity kenarı (Yaygın açık lavanta · Nadir mavi · Epik mor + hafif hale · Efsanevi altın 4 px + altın hale + 3 sessiz pırıltı) · rarity renginde düşük alfa radyal hale + gerçek owner sanatı 144 (satılıkta da TAM renk final sanat, kilit rozeti YOK — Phase 1A.1) · ad (Baloo 21) · eylem yuvası 64 | satılık → fiyat CTA'sı (CURRENCY kompakt 192×64; yetiyorken "AL" 18 + ikon 24 + rakam 21); sahip → TEK nane "✓ SAHİPSİN" cipi, CTA yok, yüz bir ton geri; PURCHASED → kart + Squishy + cip pop |

Rarity etiketi karttan kalktı (rarity alt başlığında + kenarda); "Stok ×N", "N Hamur" kelimesi, güç amaç alt yazısı,
"Koleksiyonunda" ipucu kalktı (§29). Rarity alt başlığı: rarity renginde hap ("YAYGIN" — Yaygın / Efsanevi koyu yazı,
Nadir / Epik beyaz) + gerçek sahiplik "n/m" + ince çizgi.

### 33.4 Satın alma onayı (`UiKit.confirm_shell` — üretimde ilk kullanım)

Kurdele = ürün adı (BOMBA / KARABİBER); gövde: büyük sanat (güç kuyusu 164 + sanat 134; parça krem kuyu + sanat 178 +
rarity etiketi; önizleme alınacak parçayı tam renk gösterir — kilit rozeti / soluk ton yok; Phase 1A.1'den beri kart da kilitsiz) · kısa mekanik (güç: `ShopPowerCard.purpose` — gerçek oyun kuralı; Temizleyici sınırı
`PowerUp.CLEAR_SMALL_MAX_TIER`'den; parça: "Koleksiyonuna kalıcı eklenir.") · güçte "STOK 3 → 4" (iki stok kabarcığı) ·
fiyat (Hamur ikonu 44 + rakam 36) · "BAKİYE 335 → 215"; altlık VAZGEÇ (SECONDARY) + SATIN AL (CURRENCY, Hamur ikonlu)
84 px; oturmuş X; karartma bırakışta kapatır (iptal kapatmaz). Açılış / kapanışta Main 300 ms parmak yatışması kurar
(`shop.overlay_changed → settle_touch_input`); açıkken gezinme kabuğu gizli; Android GERİ önce onayı kapatır. SATIN AL:
pencere ÖNCE kapanır (ikinci basış görünmeyen düğmede eylem üretmez), sonra tek kanonik işlem.

### 33.5 Sonuç geri bildirimi (kalıcılık sınıfı — GAME_DESIGN §5.7.6)

| Sonuç | Görünen |
|---|---|
| PURCHASED | `ui_purchase` + orta titreşim + kart kutlaması + nane plaka "BOMBA +1" / "KOLEKSİYONA EKLENDİ" + bakiye pop |
| PENDING | kutlama YOK (satın alma sesi / titreşim / bakiye pop'u yok; nötr `ui_select`); altın plaka "KAYIT BEKLİYOR" (1.8 s); stok / bakiye bellekteki (kurtarılabilir) duruma tazelenir |
| SAVE_FAILED | `ui_invalid` + hafif titreşim; pembe plaka "KAYDEDİLEMEDİ" (1.8 s); kart / bakiye işlem öncesi (geri alındı) |
| INSUFFICIENT (onay açıkken bakiye düştü) | pembe "HAMUR YETMEDİ" |

Plaka kartın hemen altında (sığmazsa üstünde), sabit bölge ile kabuk arasında (34 px yükselişi dahil — kategori
çubuğuna binmez); yeni onay açılınca ve sekmeden çıkınca biter. Oyun içi refill penceresi (Main, TASK/060 arayüzü aynen):
PURCHASED → satın alma sesi + titreşim; PENDING → pencere kapanır, güç verilir, kutlama YOK (nötr `ui_select`);
SAVE_FAILED → pencere açık, "KAYDEDİLEMEDİ".

### 33.6 Dokunma / girdi

Tüm satın alma / cip / GÜNLÜK eylemleri `GestureGuard.on_pressed` (TASK/055). Kaydırma içindeki CTA'lar PASS
(`set_scrollable(true)`; kaydırma başlayınca basış görseli bırakılır — M8.6-06.3); CTA üzerinden başlayan sürükleme
kaydırır, onay açmaz. Ölçüler: güç CTA 84 (TOUCH_TARGET), parça CTA 64 (TOUCH_COMPACT), cip 64.

### 33.7 Kanıt ve araçlar

`tools/shop_v3_shots.tscn` (`-- <çıktı> [GxY] [banner|a36|a36nb] [only=01,…]`; yönlendirilmiş test kaydı, eski
Mağaza'da da çalışır — önce / sonra aynı durumlar): 01 genel · 02 güçler · 03 güç durumları · 04–06 koleksiyon · 07 / 08
onaylar · 09 / 10 satın alma sonrası · 11 yetersiz · 12 SAVE_FAILED · 13 PENDING · 14 hepsi sahip. Testler:
`shop_ui_test` (V3 — yapı, kategori, satın alma, sürükleme, sabit bölge boşluk dokunuşu, gerçek parmak dizisiyle 300 ms
yatışma, GERİ, 4 pencere + A36, gizli metin dahil yasaklar), `shop_purchase_safety_test` (yeni — sonuç sözleşmesi + 32
durumluk hata matrisi + Mağaza / refill geri bildirimi, refill PENDING kutlamasız). Owner inceleme paketi
`build/qa_062_phase1a/TASK062_PHASE1A_OWNER_REVIEW.zip`.

### 33.8 Bilinçli olarak YAPILMAYAN

Başlangıç Paketi / teklif kartı / Play Billing (Phase 1B, owner kararları); gerçek para fiyatı / indirim; yeni sink /
fiyat / ödül değişikliği; Mağaza'da ödüllü güç refill'i (TASK/060 kararı: yalnız oyunda); Ana Sayfa / Harita / oyun
yeniden tasarımı; kaydırma konumunu sekme geçişinde koruma (giriş en üstten — §27.4 kuralı aynen).

### 33.9 Phase 1A.1 cila (owner incelemesi sonrası — yalnız sadeleştirme)

Owner Phase 1A ekranlarını inceledi: görsel yön korunur, dört küçük düzeltme (+ P6). Yeni asset / tasarım sistemi / ekonomi
YOK; öğe EKLEMEK yerine AZALTILDI.

| Konu | Phase 1A | Phase 1A.1 |
|---|---|---|
| Bölüm başlıkları | kategori cipiyle aynı kelime büyük mor oval plaka (`UiKit.section_header_v3`, 53 px) | hafif ortalı işaret: ince çizgi · küçük açık lavanta başlık 20 px (cip yazısı 21'in altında) · ince çizgi, 34 px; KOLEKSİYON "N/20" aksesuarı aynen; kaydırma hedefi / seçili cip aynı düğüm (`ShopScreen._make_section_marker`, meta `section_marker`) |
| Satılık parça kartı | final sanat %93 soğuk ton + pembe kilit rozeti | TAM renk, kilit YOK (yerel `SkinEntry` önizleme kopyası `owned = true`); satılık / sahip ayrımı fiyat CTA'sı ↔ "✓ SAHİPSİN" + yüz tonu. Koleksiyon ekranının kilit dili DEĞİŞMEDİ |
| Fiyat CTA'sı | Hamur ikonu + rakam (Varyant A) | Varyant B: ikonun SOLUNDA küçük "AL" (`SquishyButton.set_lead`; NORMAL 22 / COMPACT 18 px, rakam 26 / 21 baskın); Hamur yetmezken (INSUFFICIENT) "AL" gizli — yalnız ikon + mercan rakam. Boy sınıfları (84 / 64) ve candy yüzey aynen. A/B kontrollü çekim: `tools/shop_v3_shots.tscn ... cta=a` |
| Stok 0 kabarcığı | gri (`ROLE_DISABLED`) + soluk rakam — "pasif" algısı | stoklu kabarcıkla aynı lacivert + beyaz rakam (`ShopPowerCard.stock_fill_color`); satın alınabilirlik yalnız Hamur'dan |
| Oyun içi refill PENDING (P6) | pencere kapanır, kutlama yok, ayrı not yok | + mevcut HUD durum plakasında "KAYIT BEKLİYOR" ~2 s (`GameBoard.flash_status`; dokunma almaz); oyun / girdi / hedefleme / refill semantiği aynen |

Ölçüm (720×1280 + banner): içerik 4 179 → 4 122 px; güç CTA 296×84, parça CTA 192×64, cip 64 — değişmedi; A36 ilk ekranında
dört güç kartı + KOLEKSİYON işareti + YAYGIN alt başlığı görünür. Kanıt: `build/qa_062_phase1a1/` (önce / sonra, A/B,
duyarlı matris, testler).

### 33.10 Android export: kabuk zemini çapaları (Phase 1A.3 / 1A.4)

Gerçek A36'da Mağaza, Koleksiyon ve Profil'in arkası düz griydi (Godot varsayılan temizleme rengi 77,77,77); masaüstünde
hiç görünmedi. Neden: Godot 4.6.3 export'u bir Control'ün (`Root`) altındaki `ShellBackdrop` örneğine `anchors_preset = 0`
yazıyor; cihazda zemin 0×0 kalıyor, gece kasabası çizilmiyor. Ana Sayfa (zemin doğrudan CanvasLayer altında) etkilenmiyor.
**Kural:** `ShellBackdrop`'u bir Control altına koyan her ekran `_ready()` başında
`_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)` çağırır (Mağaza / Koleksiyon / Profil; TASK/046.1 yaş
ekranıyla aynı yöntem). Zemin ve katmanları `mouse_filter = IGNORE` kalır. Masaüstünde etkisiz (kaynak sahnede çapalar
zaten tam ekran) — bu yüzden `shop_ui_test` / `collection_ui_test` / `profile_test` dışa aktarılmış başlangıç durumunu
(çapa 0) elle kurup zeminin tam ekran olduğunu doğrular. Kanıt: `build/qa_062_background_fix/` (kök neden, APK dosyalarıyla
masaüstü render) ve `build/qa_062_background_fix/a36_final/` (gerçek A36 önce / sonra).

### 33.11 Onay durumu

Owner kabulü (2026-10-18): Mağaza V3 görsel tasarımı APPROVED; gerçek Samsung A36 (QA paketi `…qa062`) — owner'ın 7 elle
kontrolü 7 / 7 PASS, Mağaza / Koleksiyon / Profil zemini PASS, gerçek Google TEST banner PASS, QA kayıt koruması PASS. Yerel
dalda commit; main entegrasyonu ayrı owner onayı BEKLİYOR. Başlangıç Paketi / Play Billing (Phase 1B) UYGULANMADI.
