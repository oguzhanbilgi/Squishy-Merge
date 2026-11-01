class_name LevelData
extends Resource
## Tek bir level'ın verisi. Yeni level eklemek için kod değiştirmeye gerek yok:
## resources/levels/ altına yeni bir .tres koymak yeterli (LevelLibrary klasörü
## tarayıp level_number'a göre sıralıyor).

## Level sırası. Sonsuz modda kullanılmaz.
@export var level_number: int = 1

## Hedef: bu tier'a ulaş. Sonsuz modda 0 (hedef yok).
@export var target_tier: int = 4

## Ek hedef: bu skora da ulaş. 0 = skor hedefi yok.
@export var target_score: int = 0

## Kabın iç genişliği (px). GAME_DESIGN.md §3'teki geniş/orta/dar etiketlerinin
## ölçümle belirlenmiş karşılığı.
@export var container_width: float = 600.0

## Taban ile taşma çizgisi arası (px). M1'de ölçülerek 400'de kilitlendi.
@export var playable_height: float = 400.0

## Sonsuz mod: hedef yok, sadece skor ve kişisel rekor.
@export var is_endless: bool = false


## Yıldız eşikleri: hedef tier'a ulaşan oyuncuların skor dağılımından
## (GAME_DESIGN.md §5.1) — 2★ medyan (p50), 3★ p85.


func star_2_threshold() -> int:
	return TierConfig.score_p50(target_tier)


func star_3_threshold() -> int:
	return TierConfig.score_p85(target_tier)


## Owner kararı 2026-11-01 (seçenek b, GAME_DESIGN §5.1): skor hedefi hedef tier'ın 2★ eşiğine (p50)
## eşit / üstündeyse round hedefleri tutunca bittiği için her kazanma ≥ 2★ (bugün hepsi p85'in de üstünde →
## her kazanma 3★) — tier eşikleri ayırt etmez. Bu level'larda 3★ devamsız (revive kullanmadan) kazanmayı ister.
## Yalnız level verisinden türer (liste yok) — yeni / düzenlenen .tres kendiliğinden doğru sınıflanır.
func is_revive_star_gated() -> bool:
	return not is_endless and has_score_target() and target_score >= star_2_threshold()


## Sonsuz modda yıldız yok — sadece skor ve rekor. `revived`: bu round'da en az bir devam (revive) kullanıldı;
## yalnız `is_revive_star_gated()` level'larda etkili — orada yıldız en fazla 2★ (skor hedefi ≥ p50 olduğu için
## devamlı kazanma tam 2★). Tier-only level'larda eşikler aynen.
func stars_earned(won: bool, score: int, revived: bool = false) -> int:
	if is_endless or not won:
		return 0
	var stars: int = 1
	if score >= star_3_threshold():
		stars = 3
	elif score >= star_2_threshold():
		stars = 2
	if revived and is_revive_star_gated():
		stars = mini(stars, 2)
	return stars


func has_score_target() -> bool:
	return target_score > 0


## Uygulanan dildeki ad (yerelleştirme: core.csv LEVEL_*; TR "Bölüm N" — terim normalleştirmesi).
func display_name() -> String:
	return Localization.t("LEVEL_ENDLESS_NAME") if is_endless else Localization.t("LEVEL_NAME", [level_number])


## Hedef metni — HUD ve level seçim ekranı aynı ifadeyi kullansın diye burada (uygulanan dilde).
func objective_text() -> String:
	if is_endless:
		return Localization.t("LEVEL_NO_GOAL")
	var text: String = Localization.t("LEVEL_GOAL", [TierConfig.tier_name(target_tier)])
	if has_score_target():
		text += " " + Localization.t("LEVEL_GOAL_SCORE", [target_score])
	return text
