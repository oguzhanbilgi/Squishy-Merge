#!/usr/bin/env bash
# Squishy Merge release factory — `rc`: release-candidate check WITHOUT a needless full regression.
#   1. what changed since the RC1 evidence (rc_evidence.txt: the commit the full 70-suite gate + release gate passed on)
#   2. only the suites those changes can affect (tools/factory/iso_suites.sh, isolated APPDATA, never the owner's save);
#      tool-only changes (factory, store harnesses, docs, listing texts) get a parse check instead
#   3. the existing release gate (tools/release/release_android.sh check) on an isolated copy
#   4. signed AAB only if the upload key env vars exist AND the gate is clear; otherwise one table of missing inputs
#   Billing stays OFF (IapCatalog.STORE_ENABLED_DEFAULT is only reported, never changed).
#   bash tools/factory/rc.sh [--full]
source "$(dirname "$0")/common.sh"
set -uo pipefail
FULL=0; [ "${1:-}" = "--full" ] && FULL=1
OUT="$OUT_ROOT/rc"; SRC="$OUT/src"; mkdir -p "$OUT"
REV=$(git -C "$REPO" rev-parse --short HEAD)
EVID=$(grep -m1 '^rev=' "$FACTORY_DIR/rc_evidence.txt" | cut -d= -f2)
REPORT="$OUT/RC_STATUS.md"
check_godot

say "1/4 changes since the RC1 evidence $EVID"
CHANGED=$(git -C "$REPO" diff --name-only "$EVID" HEAD)
printf '%s\n' "$CHANGED" > "$OUT/changed_files.txt"
SUITES=""; PARSE=""
add() { for s in "$@"; do [[ " $SUITES " == *" $s "* ]] || SUITES="$SUITES $s"; done; }
while read -r f; do
	[ -z "$f" ] && continue
	case "$f" in
		tools/factory/*|tools/factory.ps1|store/*|docs/*|*.md) ;;
		tools/*_test.gd|tools/*_test.tscn) add "$(basename "${f%.*}")" ;;
		tools/*_shots.gd) PARSE="$PARSE res://$f" ;;
		tools/*) ;;
		scripts/game/billing/*|scripts/ui/shop_*|scripts/ui/starter_pack*|scripts/ui/store_*) add iap_billing_test iap_integration_test billing_plugin_test starter_pack_test store_v4_test shop_ui_test shop_purchase_safety_test localization_test ;;
		scripts/ads/*|addons/AdmobPlugin/*) add monetization_test ad_policy_test interstitial_test age_ad_routing_test release_config_test ;;
		addons/GodotGooglePlayBilling/*) add billing_plugin_test iap_billing_test release_config_test ;;
		scripts/i18n/*|localization/*) add localization_test localization_csv_test localization_meta_test ;;
		scripts/autoload/save_manager.gd|scripts/game/save_*) add save_persistence_test missions_claim_test iap_billing_test ;;
		scripts/main.gd|scenes/main.tscn) add ui_smoke_test global_nav_shell_test round_finish_modal_test result_delay_race_test iap_integration_test localization_test ;;
		scripts/game/*|scenes/game/*) add gameplay_shell_test gameplay_feedback_test hud_v3_test power_input_test bot_test ;;
		scripts/*|scenes/*|resources/*) add ui_smoke_test localization_test ;;
		project.godot|export_presets*|addons/*) add release_config_test ui_smoke_test ;;
		*) ;;
	esac
done <<< "$CHANGED"
[ $FULL -eq 1 ] && SUITES=""   # iso_suites.sh with no suite list = the full 70-suite gate
NCH=$(printf '%s\n' "$CHANGED" | grep -c .)
say "  $NCH changed file(s); suites: ${SUITES:-$([ $FULL -eq 1 ] && echo 'FULL gate' || echo none)}; parse checks: $(echo $PARSE | wc -w)"

say "2/4 isolated copy + focused tests"
make_src_copy "$SRC"
import_if_needed "$SRC"
mkdir -p "$OUT/appdata"
TEST_RESULT="not needed (no game-code change since $EVID)"
if [ -n "$PARSE" ]; then
	PFAIL=0
	# compile with the autoloads present: open the tool's own scene headless — the *_shots harnesses refuse headless
	# right after compiling (exit 4); `--check-only --script` cannot see autoloads and reports false errors
	for s in $PARSE; do
		scene="${s%.gd}.tscn"
		[ -f "$SRC/${scene#res://}" ] || { say "  no scene for $s — skipped"; continue; }
		APPDATA="$(cygpath -w "$OUT/appdata")" timeout 120 "$GODOT" --headless --path "$SRC" "$scene" > "$OUT/parse.log" 2>&1
		grep -aqE "SCRIPT ERROR|Parse Error|Failed to load" "$OUT/parse.log" && { PFAIL=1; say "  compile FAIL $s"; grep -aE "ERROR|Error" "$OUT/parse.log" | head -3; }
	done
	TEST_RESULT="compile check of $(echo $PARSE | wc -w) changed tool script(s): $([ $PFAIL -eq 0 ] && echo PASS || echo FAIL)"
fi
if [ -n "$SUITES" ] || [ $FULL -eq 1 ]; then
	bash "$FACTORY_DIR/iso_suites.sh" "$SRC" "$OUT/tests" "rc_$REV" $SUITES > /dev/null 2>&1
	TEST_RESULT="$TEST_RESULT; $(grep '^TOTAL' "$OUT/tests/summary.txt")"
	grep -E "exit=[^0]|fail=[1-9]|script_errors=[1-9]" "$OUT/tests/summary.txt" | head -5
fi

say "3/4 release gate (existing tools/release/release_android.sh check)"
( cd "$SRC" && APPDATA="$(cygpath -w "$OUT/appdata")" bash tools/release/release_android.sh check ) > "$OUT/release_check.txt" 2>&1
GATE=$(grep -aoE "== release_check .*: [A-Z_]+ ==" "$OUT/release_check.txt" | head -1)
NCODE=$(grep -ac '\[CODE\]' "$OUT/release_check.txt"); NCFG=$(grep -ac '\[CONFIG\]' "$OUT/release_check.txt"); NOWN=$(grep -ac '\[OWNER\]' "$OUT/release_check.txt")
say "  $GATE  CODE $NCODE · CONFIG $NCFG · OWNER $NOWN"

say "4/4 AAB"
BILLING=$(grep -m1 -oE 'STORE_ENABLED_DEFAULT: bool = (true|false)' "$REPO/scripts/game/billing/iap_catalog.gd" | awk '{print $NF}')
KEY_OK=1; for v in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; do [ -n "${!v:-}" ] || KEY_OK=0; done
AAB_RESULT=""
if [ $KEY_OK -eq 1 ] && [ "$NCODE$NCFG$NOWN" = "000" ]; then
	# release_android.sh passes MSYS paths (/d/...) to godot.exe and relies on Git Bash converting them: undo common.sh's
	# MSYS_NO_PATHCONV for this one call (with it set, Godot got "/d/dev/..." and refused the export folder)
	( cd "$SRC" && env -u MSYS_NO_PATHCONV bash tools/release/release_android.sh aab ) > "$OUT/aab.log" 2>&1 && {
		mkdir -p "$OUT/aab"; cp -p "$SRC"/build/release/*.aab "$OUT/aab/" 2>/dev/null
		AAB_RESULT="built: $(ls -t "$OUT"/aab/*.aab 2>/dev/null | head -1)"; } || AAB_RESULT="aab export FAILED — $OUT/aab.log"
else
	AAB_RESULT="not built — inputs missing (table below)"
fi
say "  $AAB_RESULT"

{
	echo "# RC status — $(git -C "$REPO" rev-parse --abbrev-ref HEAD) @ $REV"
	echo
	echo "| item | result |"
	echo "|---|---|"
	echo "| evidence reused | RC1: $(grep -m1 '^summary=' "$FACTORY_DIR/rc_evidence.txt" | cut -d= -f2-) |"
	echo "| changed since $EVID | $NCH file(s) — \`$(cygpath -m "$OUT/changed_files.txt")\` |"
	echo "| focused tests | $TEST_RESULT |"
	echo "| release gate | ${GATE:-no result} — CODE $NCODE · CONFIG $NCFG · OWNER $NOWN — \`$(cygpath -m "$OUT/release_check.txt")\` |"
	echo "| billing production flag | STORE_ENABLED_DEFAULT = $BILLING (kept OFF until the real A36 licence-tester purchase) |"
	echo "| AAB | $AAB_RESULT |"
	echo
	if [ -z "${AAB_RESULT##not built*}" ]; then
		echo "## Missing inputs (all owner)"
		echo
		echo "| # | input | where it goes |"
		echo "|---|---|---|"
		i=0
		while IFS= read -r l; do
			i=$((i + 1)); txt=$(echo "$l" | sed -E 's/^ *\[(OWNER|CODE|CONFIG)\] *//' | cut -c1-150)
			where="project.godot / android_export.cfg"
			case "$l" in *app_content_rating*) where="android_export.cfg [Audience] app_content_rating (IARC result)" ;;
				*jurisdiction_age_review*) where="android_export.cfg [Audience] jurisdiction_age_review" ;;
				*AdMob*) where="addons/AdmobPlugin/android_export.cfg [Release] + is_real" ;; *gizlilik*) where="project.godot squishy/privacy/policy_url" ;;
				*anahtar*|*keystore*) where="env vars GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD (never a file)" ;; esac
			echo "| $i | $txt | $where |"
		done < <(grep -aE '\[(OWNER|CODE|CONFIG)\]' "$OUT/release_check.txt")
		[ $KEY_OK -eq 0 ] && ! grep -aq 'upload anahtar' "$OUT/release_check.txt" && echo "| + | upload key env vars not set | GODOT_ANDROID_KEYSTORE_RELEASE_* |"
	fi
	echo
	echo "_$(date '+%F %T')_"
} > "$REPORT"
echo "RC $REV  tests: $TEST_RESULT  gate: CODE $NCODE CONFIG $NCFG OWNER $NOWN  AAB: $AAB_RESULT  -> $(cygpath -m "$REPORT")"
