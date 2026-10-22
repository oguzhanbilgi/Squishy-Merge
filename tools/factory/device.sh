#!/usr/bin/env bash
# Squishy Merge release factory — A36 device actions (the owner's daily phone). Every input targets ONLY $QA_PKG and
# runs only after a safety check (authorized, awake, unlocked, no call / VoIP, no notification shade / heads-up / toast,
# game or launcher in front). Never unlocks, dismisses, uninstalls, clears data or touches another app's private files.
#   device.sh SERIAL check | state
#   device.sh SERIAL wait_safe [MAX_S]        wait until the check passes 20 s in a row (default max 180 s)
#   device.sh SERIAL installed_sha             base.apk sha256 of the installed QA package (empty = not installed)
#   device.sh SERIAL save_fp                   size + sha256 of the QA package save family (run-as, QA package only)
#   device.sh SERIAL install APK               new install, or `install -r` over the SAME debug-signed QA package (keeps data)
#   device.sh SERIAL launch | stop | front | pid
#   device.sh SERIAL tap X Y | back
#   device.sh SERIAL cap OUT.png               safety-checked screencap (frame deleted if an overlay appeared)
#   device.sh SERIAL log SINCE OUT.txt         logcat of the QA package pid(s) only, device ids redacted
source "$(dirname "$0")/common.sh"
SERIAL="${1:?serial}"; CMD="${2:?command}"; shift 2
A() { "$ADB" -s "$SERIAL" "$@"; }
[ "$QA_PKG" = "com.obappstudio.squishymerge.qa065" ] || die "package guard"
case " $PROTECTED_PKGS " in *" $QA_PKG "*) die "QA package is protected" ;; esac

state() {
	local dev wake kg2 kg3 call amode shade hu focus
	dev=$(A get-state 2>/dev/null | tail -n1 | tr -d '\r')
	wake=$(A shell dumpsys power 2>/dev/null | grep -m1 -oE "mWakefulness=[A-Za-z]+")
	kg2=$(A shell dumpsys trust 2>/dev/null | grep -m1 -oE "deviceLocked=[0-9a-z]+")
	kg3=$(A shell dumpsys window 2>/dev/null | grep -A3 KeyguardStateMonitor | grep -m1 -oE "mIsShowing=[a-z]+")
	call=$(A shell dumpsys telephony.registry 2>/dev/null | grep -m1 -oE "mCallState=[0-9]+")
	amode=$(A shell dumpsys audio 2>/dev/null | grep -m1 -oE "mMode=[A-Z_]+")
	# heads-up banners and the pulled-down shade put the NotificationShade window on screen; Samsung One UI heads-up
	# banners use their own EdgeLighting window
	shade=$(A shell dumpsys window windows 2>/dev/null | grep -A25 "Window #.*NotificationShade" | grep -oE "mViewVisibility=0x[0-9]|mHasSurface=[a-z]+|isOnScreen=[a-z]+" | tr '\n' ' ')
	hu=$(A shell dumpsys window windows 2>/dev/null | grep -A25 -E "Window #.*(EdgeLighting|HeadsUp|Toast|Bubble|Volume)" | grep -oE "Window #[0-9]+ Window\{[0-9a-f]+ u0 [A-Za-z_.]+|mHasSurface=[a-z]+|isOnScreen=[a-z]+" | tr '\n' ' ')
	focus=$(A shell dumpsys window 2>/dev/null | grep -m1 -oE "mCurrentFocus=.*")
	echo "dev=$dev wake=$wake keyguard=$kg2 $kg3 call=$call audio=$amode shade[$shade] headsup[$hu]"
	echo "focus=$focus"
}

check() {
	local s ok=0; s=$(state)
	echo "$s" | grep -q "dev=device" || { echo "!! device not authorized/attached"; ok=1; }
	echo "$s" | grep -q "mWakefulness=Awake" || { echo "!! display not awake"; ok=1; }
	echo "$s" | grep -qE "mIsShowing=true|deviceLocked=(1|true)" && { echo "!! keyguard showing"; ok=1; }
	echo "$s" | grep -qE "mCallState=[12]" && { echo "!! phone call active"; ok=1; }
	echo "$s" | grep -qE "mMode=MODE_IN_(CALL|COMMUNICATION|RINGTONE)" && { echo "!! call / VoIP audio mode"; ok=1; }
	echo "$s" | grep -qE "shade\[.*(mHasSurface=true|isOnScreen=true|mViewVisibility=0x0)" && { echo "!! notification shade / heads-up on screen"; ok=1; }
	echo "$s" | grep -qE "headsup\[.*(Window|mHasSurface=true|isOnScreen=true)" && { echo "!! heads-up / toast / bubble window present"; ok=1; }
	echo "$s" | grep -qiE "focus=.*(InstallConfirm|whatsapp|incallui|dialer|telecom|SystemDialog|packageinstaller|permissioncontroller|HeadsUp|Toast|alertdialog)" && { echo "!! a call / system / other-app window has focus"; ok=1; }
	echo "$s" | grep -qiE "focus=.*($QA_PKG|launcher)" || { echo "!! foreground is neither the QA app nor the launcher"; ok=1; }
	[ $ok -ne 0 ] && echo "$s" | grep -oE "focus=.*" | cut -c1-140
	return $ok
}

front() { A shell dumpsys window 2>/dev/null | grep -m1 -E "mCurrentFocus=" | grep -q "$QA_PKG/" ; }
pid_of() { A shell pidof "$QA_PKG" 2>/dev/null | tr -d '\r'; }
installed_path() { A shell pm path "$QA_PKG" 2>/dev/null | tr -d '\r' | grep -m1 '^package:' | cut -c9-; }

case "$CMD" in
	state) state ;;
	check) check ;;
	wait_safe)
		max="${1:-180}"; t0=$(date +%s); first=0
		while [ $(( $(date +%s) - t0 )) -lt "$max" ]; do
			if check > /dev/null 2>&1; then
				[ $first -eq 0 ] && first=$(date +%s)
				[ $(( $(date +%s) - first )) -ge 20 ] && { echo "safe for 20 s"; exit 0; }
			else first=0; fi
			sleep 5
		done
		check; echo "!! phone not continuously safe within ${max} s"; exit 1 ;;
	installed_sha) p=$(installed_path); [ -n "$p" ] && A shell sha256sum "$p" | tr -d '\r' | cut -c1-64 ;;
	save_fp)
		[ -n "$(installed_path)" ] || { echo "(not installed)"; exit 0; }
		A shell run-as "$QA_PKG" sh -c "'cd files 2>/dev/null && for f in squishy_merge_save.json squishy_merge_save.json.bak; do [ -f \$f ] && echo \"\$f \$(stat -c %s \$f) \$(sha256sum \$f | cut -c1-64)\"; done'" 2>&1 | tr -d '\r' ;;
	install)
		apk="${1:?apk}"
		got=$("$BT/aapt2.exe" dump badging "$apk" 2>/dev/null | grep -m1 -oE "package: name='[^']+'" | cut -d"'" -f2)
		[ "$got" = "$QA_PKG" ] || die "APK package is '$got', expected $QA_PKG"
		cert=$("$BT/apksigner.bat" verify --print-certs "$apk" 2>&1 | grep -m1 "certificate SHA-256" | grep -oE "[0-9a-f]{64}")
		[ "$cert" = "$GODOT_DEBUG_CERT" ] || die "APK is not signed with the Godot debug cert"
		check > /dev/null || { check; die "phone not in a safe state — install skipped"; }
		if [ -n "$(installed_path)" ]; then
			say "updating $QA_PKG in place (adb install -r: same signature, app data kept)"
			A install -r "$apk" 2>&1 | tr -d '\r' | tail -2
		else
			say "installing $QA_PKG (new package)"
			A install "$apk" 2>&1 | tr -d '\r' | tail -2
		fi
		[ -n "$(installed_path)" ] || die "install did not register $QA_PKG" ;;
	launch) check > /dev/null || { check; die "unsafe before launch"; }
		A shell monkey -p "$QA_PKG" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1 && echo "launched" ;;
	stop) A shell am force-stop "$QA_PKG" && echo "stopped" ;;
	front) front && echo "QA app in front" || { echo "!! QA app is not in front"; exit 1; } ;;
	pid) pid_of ;;
	tap) front || die "QA app is not in front — tap skipped"; check > /dev/null || { check; die "unsafe — tap skipped"; }
		A shell input tap "$1" "$2" ;;
	back) front || die "QA app is not in front — back skipped"; check > /dev/null || { check; die "unsafe — back skipped"; }
		A shell input keyevent 4 ;;
	cap)
		out="${1:?out.png}"
		front || die "QA app is not in front — capture skipped"
		check > /dev/null || { check; die "unsafe — capture skipped"; }
		A exec-out screencap -p > "$out"
		if ! check > /dev/null || ! front; then rm -f "$out"; die "overlay / focus change during capture — frame deleted"; fi ;;
	log)
		since="${1:?since}"; out="${2:?out}"
		: > "$out"
		for p in $( (A logcat -d -b main -b system -t "$since" | tr -d '\r' | grep -aoE "Process [0-9]+ created for $QA_PKG" | awk '{print $2}'; pid_of) | grep -E '^[0-9]+$' | sort -un); do
			A logcat -d -b main -b system -b crash --pid="$p" -t "$since" | tr -d '\r' \
				| sed -E -e 's/(Advertising ID as test device: ).*/\1<redacted>/' -e 's/(Set test device IDs: )\[.*/\1[<redacted>]/' \
				         -e 's/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/<uuid>/g' -e 's/"[0-9A-F]{32}"/"<device-hash>"/g' >> "$out"
		done ;;
	*) die "unknown command $CMD" ;;
esac
