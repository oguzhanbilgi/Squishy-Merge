class_name LossHelp
extends RefCounted
## Üst üste kaybedene yardım (vc12, owner 2026-12-24 — GAME_DESIGN §3.2): aynı sabit level'da LOSSES_NEEDED kez üst üste
## kaybeden oyuncunun sonraki denemelerinde kap EXTRA_WIDTH px genişler (en çok MAX_WIDTH). Level kazanılınca biter.
## Hedef, skor eşiği, yıldız kuralı ve ekonomi DEĞİŞMEZ; yardım gizli değildir — kayıp ekranı söyler (RES_WIDER_JAR).
## Sonsuz mod, meydan okuma ve tutorial dışında. Yarıda bırakılan round sayılmaz.
##
## Sayaç `user://loss_help.cfg`'de: oyunu kapatıp dönen oyuncu yardımı kaybetmesin (oyun kaydına dokunulmaz).

const LOSSES_NEEDED: int = 2
const EXTRA_WIDTH: float = 120.0
## 720 px viewport'ta yan duvarlar görünür kalsın (GAME_DESIGN §4 notu: 680 tam ekran kenarı).
const MAX_WIDTH: float = 660.0
const STATE_PATH: String = "user://loss_help.cfg"
## Genişletilmiş kopyanın asıl level'ı (yeniden deneme kopyanın kopyasını üretmesin).
const BASE_META: StringName = &"loss_help_base"


static func losses(level_number: int) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(STATE_PATH) != OK:
		return 0
	return maxi(0, int(cfg.get_value("losses", str(level_number), 0)))


static func is_due(level_number: int) -> bool:
	return losses(level_number) >= LOSSES_NEEDED


## Kesinleşen sabit level round'u (Main, round başına bir kez).
static func note_round(level: LevelData, won: bool) -> void:
	if level == null or level.is_endless:
		return
	var before: int = losses(level.level_number)
	var after: int = 0 if won else mini(before + 1, LOSSES_NEEDED)
	if after == before:
		return
	var cfg := ConfigFile.new()
	cfg.load(STATE_PATH)
	cfg.set_value("losses", str(level.level_number), after if after > 0 else null)
	cfg.save(STATE_PATH)


## Oynanacak level: yardım sırası geldiyse genişletilmiş kopya, değilse level'ın kendisi.
static func apply(level: LevelData) -> LevelData:
	if level == null or level.is_endless:
		return level
	var base: LevelData = level.get_meta(BASE_META, level)
	if not is_due(base.level_number) or base.container_width >= MAX_WIDTH:
		return base
	var wide: LevelData = base.duplicate()
	wide.set_meta(BASE_META, base)
	wide.container_width = minf(base.container_width + EXTRA_WIDTH, MAX_WIDTH)
	return wide
