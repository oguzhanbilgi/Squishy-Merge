#!/usr/bin/env bash
# Squishy Merge release factory — shared paths and helpers (sourced by the other tools/factory/*.sh).
# Machine-local inputs (never committed) come from FACTORY_LOCAL_INPUTS (default: the main checkout):
#   export_presets.cfg (gitignored, per machine) and the android/ Gradle template.
# Every build runs from an isolated copy under build/factory/ — the checkout itself is never written.
export MSYS_NO_PATHCONV=1
# D:/... form (pwd -W): native git / python / godot / adb read these paths as they are
FACTORY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -W)"
REPO="$(cd "$FACTORY_DIR/../.." && pwd -W)"
OUT_ROOT="$REPO/build/factory"
LOCAL_INPUTS="${FACTORY_LOCAL_INPUTS:-D:/dev/squishy-merge}"
GODOT="${SQUISHY_GODOT:-C:/Users/ledaj/AppData/Local/Godot463/Godot_v4.6.3-stable_win64_console.exe}"
GODOT_VERSION="4.6.3.stable.official.7d41c59c4"
SDK="${SQUISHY_ANDROID_SDK:-${ANDROID_HOME:-C:/Users/ledaj/AppData/Local/Android/Sdk}}"
ADB="$SDK/platform-tools/adb.exe"
BT="$SDK/build-tools/36.1.0"
PY="${PYTHON:-python}"
# The ONLY package the factory ever installs / launches / reads private data of. Everything else is protected.
QA_PKG="com.obappstudio.squishymerge.qa065"
PROTECTED_PKGS="com.obappstudio.squishymerge com.obappstudio.squishymerge.qa com.obappstudio.squishymerge.qa060 com.obappstudio.squishymerge.qa061 com.obappstudio.squishymerge.qa062 com.example.squishymerge"
GODOT_DEBUG_CERT="62b6700279422a32b05ab51e337e2d77814317aadd067b3af3911e13521cd7fb"
OWNER_UD="$APPDATA/Godot/app_userdata/Squishy Merge"

say() { printf '[factory] %s\n' "$*"; }
die() { printf '[factory] ERROR: %s\n' "$*" >&2; exit 1; }

check_godot() { [ "$("$GODOT" --version 2>/dev/null | tr -d '\r')" = "$GODOT_VERSION" ] || die "Godot is not 4.6.3-stable ($GODOT)"; }

godot_running() {   # prints the PIDs of running Godot processes (empty = none)
	powershell.exe -NoProfile -Command "Get-Process | Where-Object { \$_.ProcessName -like 'Godot*' } | ForEach-Object { \$_.Id }" | tr -d '\r'
}

owner_save_fp() {   # byte fingerprint of the owner's desktop save family
	( cd "$OWNER_UD" 2>/dev/null && for f in squishy_merge_save.json squishy_merge_save.json.tmp squishy_merge_save.json.bak; do [ -f "$f" ] && sha256sum "$f"; done ) 2>/dev/null
}

# make_src_copy DEST — committed HEAD (git archive) + .godot import cache + android/ template + local export presets.
# DEST must be inside build/factory/ (it is deleted and recreated).
make_src_copy() {
	local dest="$1"
	case "$dest" in "$OUT_ROOT"/*) ;; *) die "refusing to build a copy outside $OUT_ROOT: $dest" ;; esac
	[ -f "$LOCAL_INPUTS/export_presets.cfg" ] || die "missing $LOCAL_INPUTS/export_presets.cfg (machine-local, see docs/ANDROID_RELEASE_CHECKLIST.md)"
	[ -d "$LOCAL_INPUTS/android/build" ] || die "missing $LOCAL_INPUTS/android/build (Godot Android build template)"
	rm -rf "$dest"; mkdir -p "$dest"
	git -C "$REPO" archive HEAD | tar -x -C "$dest"
	[ -d "$REPO/.godot" ] && cp -r "$REPO/.godot" "$dest/.godot"
	( cd "$LOCAL_INPUTS" && tar -c --exclude=./android/build/build --exclude=./android/build/.gradle ./android ) | tar -x -C "$dest"
	cp "$LOCAL_INPUTS/export_presets.cfg" "$dest/export_presets.cfg"
	# docs/licenses stays: billing_plugin_test compares the plugin LICENSE with its copy (docs/* is export-excluded anyway)
	rm -rf "$dest/_visual_source" "$dest/store"
	find "$dest/docs" -mindepth 1 -maxdepth 1 ! -name licenses -exec rm -rf {} +
	mkdir -p "$dest/build"; : > "$dest/build/.gdignore"
}

# import_if_needed DEST — run the (slow) Godot import only when the copied cache does not cover the source:
# a class_name missing from the class cache, or an asset whose imported file is missing.
import_if_needed() {
	local dest="$1" why=""
	if [ ! -f "$dest/.godot/global_script_class_cache.cfg" ]; then why="no import cache"
	else
		local missing
		missing=$(cd "$dest" && grep -rhoE '^class_name [A-Za-z0-9_]+' --include='*.gd' scripts addons 2>/dev/null | awk '{print $2}' | sort -u \
			| while read -r c; do grep -q "&\"$c\"" .godot/global_script_class_cache.cfg || echo "$c"; done | head -3)
		[ -n "$missing" ] && why="class cache lacks: $(echo $missing)"
		if [ -z "$why" ]; then
			local gone
			# dest_files covers both .godot/imported/* and generated files next to the source (gitignored *.translation)
			gone=$(cd "$dest" && grep -rh '^dest_files=' --include='*.import' assets resources scenes scripts localization addons 2>/dev/null \
				| grep -oE '"res://[^"]+"' | sed -E 's/^"res:\/\///; s/"$//' | while read -r p; do [ -f "$p" ] || echo "$p"; done | head -3)
			[ -n "$gone" ] && why="imported files missing: $(echo $gone | cut -c1-120)"
		fi
	fi
	if [ -n "$why" ]; then
		say "import needed ($why) — running Godot --import on the copy"
		timeout 900 "$GODOT" --headless --path "$dest" --import > "$dest/../import.log" 2>&1 || true
		grep -aE "SCRIPT ERROR|Parse Error" "$dest/../import.log" | head -5
	else
		say "import cache is current — import skipped"
	fi
}

# run_export DEST MODE PRESET REL_OUT LOG — headless Gradle export; Godot sometimes lingers after "[ DONE ] export", so
# once the artifact + DONE line exist only THIS process is stopped. 30 min cap.
run_export() {
	local dest="$1" mode="$2" preset="$3" rel="$4" log="$5" t0 pid w=0
	t0=$(date +%s)
	rm -f "$dest/$rel"
	"$GODOT" --headless --path "$dest" "$mode" "$preset" "$rel" > "$log" 2>&1 &
	pid=$!
	while kill -0 "$pid" 2>/dev/null; do
		if [ -f "$dest/$rel" ] && grep -aE 'DONE.*export' "$log" >/dev/null 2>&1; then sleep 5; break; fi
		[ "$w" -ge 1800 ] && { say "export did not finish in 30 min"; break; }
		sleep 3; w=$((w + 3))
	done
	if kill -0 "$pid" 2>/dev/null; then
		local winpid; winpid="$(cat "/proc/$pid/winpid" 2>/dev/null || true)"
		if [ -n "$winpid" ]; then taskkill /F /T /PID "$winpid" >/dev/null 2>&1 || true; else kill "$pid" 2>/dev/null || true; fi
	fi
	wait "$pid" 2>/dev/null || true
	say "export took $(( $(date +%s) - t0 )) s"
	[ -f "$dest/$rel" ] && [ "$(stat -c %Y "$dest/$rel")" -ge "$t0" ]
}

# find_a36 — prints the serial of the attached, authorized Samsung A36 (SM-A36*); empty if none.
find_a36() {
	[ -x "$ADB" ] || [ -f "$ADB" ] || return 0
	"$ADB" devices -l 2>/dev/null | tr -d '\r' | awk '$2=="device" && /model:SM_A36/ {print $1; exit}'
}
