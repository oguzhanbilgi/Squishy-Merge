#!/usr/bin/env bash
# Squishy Merge release factory — `preview`: debug QA APK of the committed HEAD (Google TEST ads, package qa065), then —
# if the A36 is attached and safe — update it in place (app data kept), launch, walk the 5 main tabs, take real-device
# screenshots and a QA-pid-only log. Report: build/factory/preview/REPORT.md. No device = build-only result (exit 0).
# The APK is reused (no rebuild) while the shipped game files are unchanged (tools/, store/, docs/ do not ship).
#   bash tools/factory/preview.sh [--no-device] [--rebuild]
source "$(dirname "$0")/common.sh"
set -uo pipefail
NO_DEVICE=0; REBUILD=0
for a in "$@"; do case "$a" in --no-device) NO_DEVICE=1 ;; --rebuild) REBUILD=1 ;; esac; done
OUT="$OUT_ROOT/preview"; SRC="$OUT/src"; DEV="$OUT/device"
mkdir -p "$OUT/apk"
REV=$(git -C "$REPO" rev-parse --short HEAD); BRANCH=$(git -C "$REPO" rev-parse --abbrev-ref HEAD)
REPORT="$OUT/REPORT.md"; RESULT="PASS"; NOTES=()
note() { NOTES+=("$*"); say "$*"; }
fail() { RESULT="FAIL"; note "FAIL: $*"; }

# content key of everything the APK is built from (git tree minus the non-shipping folders)
GAME_KEY=$(git -C "$REPO" ls-tree -r HEAD | grep -vE $'	(tools|store|docs|_visual_source)/|\.md$' | sha256sum | cut -c1-16)
REUSE=0
if [ $REBUILD -eq 0 ] && [ -f "$OUT/apk/latest.apk" ] && [ "$(cat "$OUT/apk/latest.key" 2>/dev/null)" = "$GAME_KEY" ] && grep -q "^SCAN PASS" "$OUT/scan.txt" 2>/dev/null; then REUSE=1; fi

if [ $REUSE -eq 1 ]; then
APK="$OUT/apk/latest.apk"; APK_SHA=$(sha256sum "$APK" | cut -c1-64)
note "shipped game files unchanged since the last build — APK reused (factory.ps1 preview -Rebuild forces a build)"
else
check_godot
P=$(godot_running); [ -n "$P" ] && die "a Godot process is already running ($P) — close it first (export needs the editor settings alone)"
DIRTY=$(git -C "$REPO" status --porcelain --untracked-files=no | wc -l)
[ "$DIRTY" -gt 0 ] && note "checkout has $DIRTY uncommitted tracked change(s) — the APK is built from the COMMITTED HEAD $REV only"
SAVE_BEFORE=$(owner_save_fp)

say "1/4 isolated copy of $BRANCH@$REV"
make_src_copy "$SRC"
"$PY" -X utf8 "$FACTORY_DIR/preset_qa.py" "$(cygpath -m "$SRC/export_presets.cfg")" > "$OUT/preset.txt" || die "preset edit refused"
# the upstream AdMob export plugin picks the MANIFEST app id from is_real alone (not the build type): a QA/debug copy
# must keep Google's sample app id, so the copy goes back to the test configuration (runtime debug ids are samples anyway)
sed -i 's/^is_real=true\r\?$/is_real=false/' "$SRC/addons/AdmobPlugin/android_export.cfg"
grep -q '^is_real=false' "$SRC/addons/AdmobPlugin/android_export.cfg" || die "could not force the test AdMob config in the copy"
import_if_needed "$SRC"

say "2/4 export debug APK (Gradle)"
APK="$OUT/apk/squishy_merge_qa065_${REV}.apk"
if run_export "$SRC" --export-debug "Android" "build/squishy_merge_qa065_debug.apk" "$OUT/export.log"; then
	cp -p "$SRC/build/squishy_merge_qa065_debug.apk" "$APK"
	cp -p "$APK" "$OUT/apk/latest.apk"
else
	sed 's/\x1b\[[0-9;]*m//g' "$OUT/export.log" | grep -aE "ERROR|error:|FAILURE|BUILD FAILED" | tail -8
	die "export failed — see $OUT/export.log"
fi
APK_SHA=$(sha256sum "$APK" | cut -c1-64)
echo "$APK_SHA" > "$OUT/apk/latest.sha256"
[ "$(owner_save_fp)" = "$SAVE_BEFORE" ] || fail "owner desktop save family changed during the build"
if "$PY" -X utf8 "$REPO/tools/release/scan_artifact.py" "$(cygpath -m "$APK")" --mode debug --sdk "$SDK" > "$OUT/scan.txt" 2>&1; then
	say "artifact scan PASS (debug, Google TEST ad ids)"
else fail "artifact scan failed — $OUT/scan.txt"; fi
echo "$GAME_KEY" > "$OUT/apk/latest.key"
fi

SERIAL=""
if [ $NO_DEVICE -eq 0 ]; then SERIAL=$(find_a36); fi
DEVICE_RESULT="not run"
SHOTS=()
if [ -z "$SERIAL" ]; then
	DEVICE_RESULT="NO DEVICE — Samsung A36 not attached/authorized over ADB (USB debugging); build-only result"
	[ $NO_DEVICE -eq 1 ] && DEVICE_RESULT="skipped (--no-device)"
	say "$DEVICE_RESULT"
else
	D() { bash "$FACTORY_DIR/device.sh" "$SERIAL" "$@"; }
	rm -rf "$DEV"; mkdir -p "$DEV/shots"
	say "3/4 A36 $SERIAL: install / update $QA_PKG"
	if ! D wait_safe 180 > "$DEV/safety.txt" 2>&1; then
		DEVICE_RESULT="SKIPPED — phone not in a safe state (call / lock / notification / other app in front): $(grep '!!' "$DEV/safety.txt" | head -2 | tr '\n' ' ')"
		RESULT="PARTIAL"
	else
		D save_fp > "$DEV/save_before.txt" 2>&1
		OLD_SHA=$(D installed_sha)
		D stop > /dev/null 2>&1
		if D install "$APK" > "$DEV/install.txt" 2>&1; then
			NEW_SHA=$(D installed_sha)
			[ "$NEW_SHA" = "$APK_SHA" ] || fail "installed base.apk is not the new APK"
			D save_fp > "$DEV/save_after_install.txt" 2>&1
			if [ -n "$OLD_SHA" ]; then
				cmp -s "$DEV/save_before.txt" "$DEV/save_after_install.txt" && note "app data kept across the update (save sha256 identical)" || fail "QA save changed during install"
			fi
			say "4/4 launch + main tabs"
			SINCE=$("$ADB" -s "$SERIAL" shell "date '+%m-%d %H:%M:%S.000'" | tr -d '\r')
			if D launch > /dev/null 2>&1; then
				sleep 14
				if D front > /dev/null 2>&1; then
					D cap "$DEV/shots/01_start.png" && SHOTS+=("01_start")
					# a start-of-day popup (Daily Rewards) eats the first nav tap: tap Home (the start tab) once to close it
					D tap 130 2040 > /dev/null 2>&1; sleep 2
					# GlobalNav (A36 1080x2340): Map 540, Shop 334, Collection 770, Profile 948, Home 130 at y 2040
					for step in "02_map 540" "03_shop 334" "04_collection 770" "05_profile 948" "06_home 130"; do
						set -- $step
						D tap "$2" 2040 > /dev/null 2>&1 || { note "tap for $1 skipped (focus / safety)"; break; }
						sleep 3
						D cap "$DEV/shots/$1.png" > /dev/null 2>&1 && SHOTS+=("$1") || note "capture $1 skipped (focus / overlay)"
					done
				else fail "QA app is not in front 14 s after launch"; fi
				PID=$(D pid)
				[ -n "$PID" ] && note "QA process alive (pid $PID)" || fail "QA process not running at the end"
			else fail "launch refused (phone unsafe)"; fi
			D log "$SINCE" "$DEV/log.txt"
			SE=$(grep -ac "SCRIPT ERROR" "$DEV/log.txt"); FA=$(grep -acE "FATAL EXCEPTION|ANR in|Fatal signal|SIGSEGV|SIGABRT" "$DEV/log.txt")
			GE=$(grep -acE " E godot|ERROR: " "$DEV/log.txt")
			NONTEST=$(grep -aoE "ca-app-pub-[0-9]+" "$DEV/log.txt" | grep -vc "ca-app-pub-3940256099942544")
			note "log: $(wc -l < "$DEV/log.txt") lines, script errors $SE, fatal/ANR $FA, godot E $GE, non-test ad ids $NONTEST"
			[ "$SE" -eq 0 ] && [ "$FA" -eq 0 ] && [ "$NONTEST" -eq 0 ] || fail "log shows script errors / crash / non-test ad id"
			[ ${#SHOTS[@]} -ge 6 ] || { [ "$RESULT" = "PASS" ] && RESULT="PARTIAL"; note "only ${#SHOTS[@]}/6 screens captured"; }
			DEVICE_RESULT="A36 $SERIAL: $([ -n "$OLD_SHA" ] && echo "updated in place (install -r)" || echo "new install"), launched, ${#SHOTS[@]}/6 screens"
		else
			fail "install failed — $(tail -2 "$DEV/install.txt" | tr '\n' ' ')"
			DEVICE_RESULT="install failed"
		fi
	fi
fi

{
	echo "# Preview — $RESULT"
	echo
	echo "| item | value |"
	echo "|---|---|"
	echo "| source | \`$BRANCH\` @ \`$REV\` (committed HEAD, isolated copy) |"
	echo "| APK | \`$(cygpath -m "$APK")\` |"
	echo "| APK sha256 / size | \`$APK_SHA\` / $(stat -c %s "$APK") B |"
	echo "| package | \`$QA_PKG\` (debug-signed, Google TEST ads) |"
	echo "| artifact scan | $(grep -q "^SCAN PASS" "$OUT/scan.txt" && echo PASS || echo "FAIL ($(tail -1 "$OUT/scan.txt"))") |"
	echo "| device | $DEVICE_RESULT |"
	[ ${#SHOTS[@]} -gt 0 ] && echo "| screenshots | \`$(cygpath -m "$DEV/shots")\` (${SHOTS[*]}) |"
	[ -f "$DEV/log.txt" ] && echo "| log | \`$(cygpath -m "$DEV/log.txt")\` |"
	echo
	for n in "${NOTES[@]}"; do echo "- $n"; done
	echo
	echo "_$(date '+%F %T')_"
} > "$REPORT"
echo "PREVIEW $RESULT  apk=$(cygpath -m "$APK")  device: $DEVICE_RESULT"
[ "$RESULT" = "FAIL" ] && exit 1 || exit 0
