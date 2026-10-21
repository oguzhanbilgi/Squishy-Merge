extends SceneTree
## RC P1-2 — writes the owner billing verification record (scripts/game/billing/billing_release.cfg) BOUND to the tested
## build: versionCode (project.godot), SHA-256 of the Play licensing public key and SHA-256 pins of every billing file
## (ReleaseReadiness.billing_record_pins). The release gate recomputes all of them; any later change → OWNER blocker.
##
## Run ONLY by the owner / lead, ONLY after the real Samsung A36 licence-tester proof on the internal test track, from the
## exact commit that was tested (clean tree), with the correct Godot 4.6.3 binary:
##   godot --headless --path . --script res://tools/release/make_billing_record.gd -- --evidence=<proof ref>
##       → dry run: prints the pins + why the current record does not cover this build; writes NOTHING
##   ... -- --evidence=<proof ref> --confirm-a36-licence-tester-proof
##       → writes verified=true (refused without evidence, without a configured key or with versionCode < 1)
## Commit the record with the build. No secrets: the key is PUBLIC and only its SHA-256 is stored.

const CONFIRM_FLAG: String = "--confirm-a36-licence-tester-proof"


func _initialize() -> void:
	var evidence: String = ""
	var confirm: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--evidence="):
			evidence = arg.trim_prefix("--evidence=").strip_edges()
		elif arg == CONFIRM_FLAG:
			confirm = true
	var code: int = int(ProjectSettings.get_setting(ReleaseReadiness.SETTING_VERSION_CODE, 0))
	var key_sha: String = ReleaseReadiness.play_key_sha256()
	var pins: Dictionary = ReleaseReadiness.billing_record_pins()
	print("billing record: versionCode=%d key_sha256=%s key_ok=%s files=%d" % [code, key_sha if not key_sha.is_empty()
		else "(none)", str(ReleaseReadiness.play_license_key_ok()), pins.size()])
	for path: String in pins:
		print("  %s  %s" % [String(pins[path]) if not String(pins[path]).is_empty() else "(missing)", path])
	var problems: Array = ReleaseReadiness.billing_release_problems(ReleaseReadiness.BILLING_RELEASE_CFG, code, pins, key_sha)
	print("current record covers this build: %s %s" % [str(problems.is_empty()), str(problems)])
	if not confirm:
		print("DRY RUN — nothing written (add %s only after the A36 licence-tester proof)" % CONFIRM_FLAG)
		quit(0)
		return
	if evidence.is_empty() or not ReleaseReadiness.play_license_key_ok():
		print("REFUSED: --evidence=<proof ref> and a valid project.godot %s are required" % PurchaseVerifier.SETTING_PUBLIC_KEY)
		quit(2)
		return
	var err: Error = ReleaseReadiness.write_billing_record(ReleaseReadiness.BILLING_RELEASE_CFG, evidence, code, pins, key_sha)
	print("written: %s (error %d)" % [ReleaseReadiness.BILLING_RELEASE_CFG, err])
	quit(0 if err == OK else 1)
