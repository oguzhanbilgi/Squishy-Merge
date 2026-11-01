#!/usr/bin/env bash
# Squishy Merge release factory — `store`: Google Play assets from the REAL game (approved V3 UI, no design change).
#   1. isolated copy of the committed HEAD (+ import only if the cache is stale) under build/factory/store/src
#   2. the existing V3 shot harnesses + tools/store_play_shots (genuine bot play) render at 1080x1920 in EN and TR,
#      with APPDATA redirected to build/factory/store/appdata (the owner's saves are never opened)
#   3. tools/factory/store_assets.py picks the 8 frames per language, flattens them to 24-bit PNG, builds the 512 icon
#      (= the shipped launcher icon) and the 1024x500 feature graphic, checks Play limits and writes gallery.html
#   bash tools/factory/store.sh [--only=play,home,map,challenge,collection,profile] [--assets-only]
source "$(dirname "$0")/common.sh"
set -uo pipefail
ONLY=""; ASSETS_ONLY=0
for a in "$@"; do case "$a" in --only=*) ONLY="${a#--only=}" ;; --assets-only) ASSETS_ONLY=1 ;; esac; done
OUT="$OUT_ROOT/store"; SRC="$OUT/src"; RAW="$OUT/raw"
want() { [ -z "$ONLY" ] || [[ ",$ONLY," == *",$1,"* ]]; }

if [ $ASSETS_ONLY -eq 0 ]; then
	check_godot
	say "1/3 isolated copy of $(git -C "$REPO" rev-parse --abbrev-ref HEAD)@$(git -C "$REPO" rev-parse --short HEAD)"
	rm -rf "$SRC"; mkdir -p "$SRC"
	git -C "$REPO" archive HEAD | tar -x -C "$SRC"
	[ -d "$REPO/.godot" ] && cp -r "$REPO/.godot" "$SRC/.godot"
	rm -rf "$SRC/_visual_source" "$SRC/store"; mkdir -p "$SRC/build"; : > "$SRC/build/.gdignore"
	import_if_needed "$SRC"
	mkdir -p "$OUT/appdata"
	ISO_APPDATA="$(cygpath -w "$OUT/appdata")"   # every harness save lands here, never in the owner's user dir (Godot only)
	shoot() {   # shoot LANG SET SCENE ARGS...
		local lang="$1" set="$2" scene="$3"; shift 3
		local dir="$RAW/$lang/$set"; rm -rf "$dir"; mkdir -p "$dir"
		( cd "$SRC" && APPDATA="$ISO_APPDATA" timeout 900 "$GODOT" --resolution 1080x1920 --path . "res://tools/$scene.tscn" -- "$dir" "$@" "lang=$lang" ) > "$dir.log" 2>&1
		local rc=$?
		local n; n=$(ls "$dir"/*.png 2>/dev/null | wc -l)
		grep -aE "SCRIPT ERROR|Parse Error" "$dir.log" | head -3
		say "  $lang/$set: $n frame(s), exit $rc"
	}
	say "2/3 render (1080x1920, all 7 game languages)"
	for lang in en tr es de fr it id; do
		# genuine play is not bit-identical run to run: retry other seeds until the Dumpling King (T8) really appears
		if want play; then
			for sd in 7707 7708 7709; do
				shoot "$lang" play store_play_shots seconds=200 "seed=$sd"
				ls "$RAW/$lang/play" | grep -q "_merge_t8_" && break
				say "  $lang/play: no T8 with seed $sd — retrying"
			done
		fi
		want home && shoot "$lang" home home_v3_shots 1080x1920 only=01_home
		want map && shoot "$lang" map map_v3_shots 1080x1920 only=03_mid_focus,04_mid_top
		want challenge && shoot "$lang" challenge challenge_hub_shots 1080x1920 only=02_hub_from_home,01_home_available
		want collection && shoot "$lang" collection meta_v3_shots 1080x1920 only=c01,c07
		want profile && shoot "$lang" profile meta_v3_shots 1080x1920 only=p01
	done
fi
say "3/3 assemble + validate"
"$PY" -X utf8 "$FACTORY_DIR/store_assets.py" --repo "$REPO" --out "$(cygpath -m "$OUT")"
