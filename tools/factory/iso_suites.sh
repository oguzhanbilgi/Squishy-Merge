#!/bin/bash
# Release factory -- ISOLATED Godot 4.6.3 suite runner (from the release sprint runner). Safe to run in parallel.
#
# Isolation: every suite runs with APPDATA redirected to a private folder
#   build/factory/rc/userdata/<TAG>/<suite>/   (Godot user:// = <that>/Godot/app_userdata/Squishy Merge)
# freshly seeded with the fixed baseline save (the same bytes the TASK/061-062 gates started from), so the owner's real
# desktop save is NEVER read or written. The owner save family is fingerprinted before and after the whole run.
# Kills only its OWN Godot process (Windows PID of the child) on timeout / parse error -- never another agent's.
#
#   bash tools/factory/iso_suites.sh PROJECT_DIR OUT_DIR TAG [suite ...]
#     PROJECT_DIR  repo root or a git worktree (must already be imported: godot --headless --path DIR --import)
#     OUT_DIR      logs + summary.txt
#     TAG          unique per agent / run (e.g. t063_focus)
#   default suites = the 70-suite full desktop gate (RC1).
PROJ="$1"; OUT="$2"; TAG="$3"; shift 3
[ -f "$PROJ/project.godot" ] || { echo "no project.godot in $PROJ"; exit 2; }
DEFAULT="missions_claim_test rewarded_powers_test hud_v3_test map_v3_test home_v3_test ui_system_v3_test global_nav_shell_test target_card_text_fit_test gui_action_cancel_test collection_hold_back_test settings_terminal_ownership_test fullscreen_break_recovery_test ad_policy_test ad_inventory_sim start_level_touch_settle_test daily_challenge_terminal_modal_test round_finish_modal_test result_delay_race_test daily_challenge_day_test daily_challenge_test daily_challenge_board_test daily_challenge_flow_test daily_challenge_ui_test gameplay_input_cancel_test missions_test missions_ui_test settings_input_test profile_test progression_ui_test power_input_test daily_popup_gate_test collection_ui_test collection_rework_test tutorial_test player_progression_test age_gate_test age_ad_routing_test age_gate_ui_test monetization_test release_config_test save_persistence_test achievement_test daily_rewards_test skin_test ui_smoke_test home_ui_test shop_ui_test result_ui_test economy_test interstitial_test audio_test gameplay_feedback_test gameplay_shell_test map_ui_test refill_test revive_refill_ui_test revive_test secondary_modal_ui_test ui_foundation_test bot_test retention_test shop_purchase_safety_test challenge_hub_test starter_pack_test billing_plugin_test iap_billing_test iap_integration_test store_v4_test localization_test localization_csv_test localization_meta_test"
SUITES="${*:-$DEFAULT}"
source "$(dirname "$0")/common.sh"; G="$GODOT"
BASE_SAVE="${FACTORY_BASE_SAVE:-$LOCAL_INPUTS/build/qa_062_phase1a/integrity/before/squishy_merge_save.json}"   # fixed gate baseline (local, not committed)
ISO_ROOT="$OUT_ROOT/rc/userdata/$TAG"

owner_fp() { for f in squishy_merge_save.json squishy_merge_save.json.tmp squishy_merge_save.json.bak; do [ -e "$OWNER_UD/$f" ] && sha256sum "$OWNER_UD/$f" | cut -c1-64; done | tr '\n' ' '; }
mkdir -p "$OUT"
SUM="$OUT/summary.txt"
: > "$SUM"
OWNER0=$(owner_fp)
echo "start $(date '+%F %T') project $PROJ head $(git -C "$PROJ" rev-parse --short HEAD) branch $(git -C "$PROJ" rev-parse --abbrev-ref HEAD) dirty=$(git -C "$PROJ" status --porcelain --untracked-files=no | wc -l) tag $TAG (isolated APPDATA)" >> "$SUM"
TOTAL_OK=0; TOTAL_FAIL=0; TOTAL_SE=0; NS=0; NPASS=0
for suite in $SUITES; do
	LOG="$OUT/${suite}.log"
	ARGS=(); LIMIT=300
	case "$suite" in
		bot_test) ARGS=(-- 3 2); LIMIT=600 ;;
		gui_action_cancel_test) LIMIT=780 ;;
		global_nav_shell_test|revive_test) LIMIT=600 ;;
		collection_hold_back_test|settings_terminal_ownership_test|fullscreen_break_recovery_test|ad_policy_test|ad_inventory_sim|start_level_touch_settle_test|daily_challenge_terminal_modal_test|round_finish_modal_test|result_delay_race_test|progression_ui_test|tutorial_test|settings_input_test|missions_test|missions_ui_test|gameplay_input_cancel_test|daily_challenge_flow_test|daily_challenge_ui_test|map_v3_test) LIMIT=540 ;;
	esac
	ISO="$ISO_ROOT/$suite"
	rm -rf "$ISO"; mkdir -p "$ISO/Godot/app_userdata/Squishy Merge"
	[ -f "$BASE_SAVE" ] && cp "$BASE_SAVE" "$ISO/Godot/app_userdata/Squishy Merge/squishy_merge_save.json"
	ISO_WIN=$(cygpath -w "$ISO")
	T0=$(date +%s)
	APPDATA="$ISO_WIN" "$G" --headless --audio-driver Dummy --path "$PROJ" "res://tools/$suite.tscn" "${ARGS[@]}" > "$LOG" 2>&1 &
	GPID=$!
	WINPID=$(cat "/proc/$GPID/winpid" 2>/dev/null)
	ABORT=""
	while kill -0 "$GPID" 2>/dev/null; do
		sleep 2
		if grep -a -q -E "Parse Error|Failed to load script" "$LOG" 2>/dev/null; then ABORT="parse / script load error"; break; fi
		[ $(( $(date +%s) - T0 )) -ge "$LIMIT" ] && { ABORT="timeout ${LIMIT}s"; break; }
	done
	if [ -n "$ABORT" ] && kill -0 "$GPID" 2>/dev/null; then
		[ -n "$WINPID" ] && taskkill /F /T /PID "$WINPID" >/dev/null 2>&1
		kill "$GPID" 2>/dev/null
		echo "ABORTED: $ABORT" >> "$LOG"
	fi
	wait "$GPID"; RC=$?
	[ -n "$ABORT" ] && RC=124
	DT=$(( $(date +%s) - T0 ))
	OK=$(grep -ac '\[OK\]' "$LOG"); FL=$(grep -ac '\[FAIL\]' "$LOG"); SE=$(grep -ac 'SCRIPT ERROR' "$LOG")
	RES=$(grep -aE '=== SONUC|^SONUC:|UI FOUNDATION TEST:|=== gameplay_shell_test|--- SONUC|kazanma' "$LOG" | tail -2 | tr '\n' ' ')
	NS=$((NS + 1))
	[ "$RC" = "0" ] && [ "$FL" = "0" ] && [ "$SE" = "0" ] && NPASS=$((NPASS + 1))
	TOTAL_OK=$((TOTAL_OK + OK)); TOTAL_FAIL=$((TOTAL_FAIL + FL)); TOTAL_SE=$((TOTAL_SE + SE))
	printf "%-34s exit=%-3s ok=%-4s fail=%-3s script_errors=%-2s %4ss | %s\n" "$suite" "$RC" "$OK" "$FL" "$SE" "$DT" "$RES" >> "$SUM"
done
echo "TOTAL suites=$NS clean=$NPASS ok_checks=$TOTAL_OK fail_checks=$TOTAL_FAIL script_errors=$TOTAL_SE" >> "$SUM"
[ "$(owner_fp)" = "$OWNER0" ] && echo "final: owner desktop save family untouched" >> "$SUM" || echo "final: !! OWNER SAVE FAMILY CHANGED" >> "$SUM"
echo "done $(date '+%F %T')" >> "$SUM"
tail -4 "$SUM"
