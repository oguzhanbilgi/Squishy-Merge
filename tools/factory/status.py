"""Squishy Merge release factory -- `status`: one short table of the release state (reads only local files + adb).

    python -X utf8 tools/factory/status.py --root REPO
"""
import argparse
import glob
import os
import re
import subprocess
import sys

ADB = os.environ.get("SQUISHY_ANDROID_SDK", r"C:\Users\ledaj\AppData\Local\Android\Sdk") + r"\platform-tools\adb.exe"
QA_PKG = "com.obappstudio.squishymerge.qa065"


def sh(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=30).stdout.strip()
    except Exception:
        return ""


def read(path):
    return open(path, encoding="utf-8", errors="replace").read() if os.path.exists(path) else ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    root = os.path.abspath(ap.parse_args().root)
    fb = os.path.join(root, "build", "factory")
    rows = []
    git = lambda *a: sh("git", "-C", root, *a)

    branch, head = git("rev-parse", "--abbrev-ref", "HEAD"), git("rev-parse", "--short", "HEAD")
    dirty = len([l for l in git("status", "--porcelain", "--untracked-files=no").splitlines() if l.strip()])
    ahead = git("rev-list", "--count", "main..HEAD")
    rows.append(("branch / HEAD", "%s @ %s (%s commits over main, %d uncommitted, not pushed)" % (branch, head, ahead or "?", dirty)))

    rc = read(os.path.join(fb, "rc", "RC_STATUS.md"))
    m = re.search(r"\| focused tests \| (.+?) \|", rc)
    evid = dict(l.split("=", 1) for l in read(os.path.join(root, "tools/factory/rc_evidence.txt")).splitlines() if "=" in l and not l.startswith("#"))
    rows.append(("tests", ("rc: " + m.group(1) if m else "rc not run") + " · RC1 evidence @" + evid.get("rev", "?")))

    pv = read(os.path.join(fb, "preview", "REPORT.md"))
    apk = os.path.join(fb, "preview", "apk", "latest.apk")
    pr = re.search(r"^# Preview — (\w+)", pv, re.M)
    rows.append(("latest APK", "%s (%s)" % (apk.replace("\\", "/"), pr.group(1) if pr else "?") if os.path.exists(apk) else "none — factory.ps1 preview"))
    aabs = sorted(glob.glob(os.path.join(fb, "rc", "aab", "*.aab")), key=os.path.getmtime)
    rows.append(("latest AAB", aabs[-1].replace("\\", "/") if aabs else "none (upload key / gate inputs missing — see rc)"))

    devs = sh(ADB, "devices", "-l")
    a36 = re.search(r"^(\S+)\s+device .*model:SM_A36", devs, re.M)
    if a36:
        path = sh(ADB, "-s", a36.group(1), "shell", "pm", "path", QA_PKG).replace("package:", "").strip()
        inst = sh(ADB, "-s", a36.group(1), "shell", "sha256sum", path)[:64] if path else ""
        want = read(os.path.join(fb, "preview", "apk", "latest.sha256")).strip()
        rows.append(("ADB phone", "A36 %s attached; qa065 %s" % (a36.group(1), "= latest APK" if inst and inst == want else ("installed (older build)" if inst else "not installed"))))
    else:
        rows.append(("ADB phone", "A36 not attached / not authorized"))

    ps = read(os.path.join(fb, "play", "PLAY_SYNC.md"))
    keydir = os.path.join(os.path.expanduser("~"), ".squishy")
    sa_default = os.path.join(keydir, "play-service-account.json")
    sa = os.environ.get("SQUISHY_PLAY_SA_JSON", "") or (sa_default if os.path.exists(sa_default) else "")
    keystore = os.environ.get("GODOT_ANDROID_KEYSTORE_RELEASE_PATH", "") or os.path.join(keydir, "upload-keystore.jks")
    app = re.search(r"\| app record \| (.+?) \| (\w+) \|", ps)
    rows.append(("Google Play API", ("service account key found" if sa else "NO service account key (~/.squishy/play-service-account.json)") +
                 ("; app record " + app.group(2) if app else "; app record unknown")))

    val = read(os.path.join(fb, "store", "play", "VALIDATION.md"))
    sv = re.search(r"^# Store assets — (\w+)", val, re.M)
    nshots = len(glob.glob(os.path.join(fb, "store", "play", "screenshots", "*", "*.png")))
    rows.append(("store assets", "%s — %d screenshots, icon, feature graphic, EN/TR texts (%s)" % (
        sv.group(1), nshots, os.path.join(fb, "store", "play", "gallery.html").replace("\\", "/")) if sv else "not built — factory.ps1 store"))

    cat = read(os.path.join(root, "scripts/game/billing/iap_catalog.gd"))
    ids = re.findall(r'^const [A-Z_]+: String = "([a-z0-9_.]+_v\d+)"', cat, re.M)
    flag = re.search(r"STORE_ENABLED_DEFAULT: bool = (\w+)", cat)
    prod = re.search(r"\| one-time products \| (.+?) \|", ps)
    rows.append(("8 billing products", "%d in code, store flag %s; Play: %s" % (len(ids), "ON" if flag and flag.group(1) == "true" else "OFF",
                 prod.group(1) if prod else "not checked (no Play access)")))

    rec = read(os.path.join(root, "scripts/game/billing/billing_release.cfg"))
    verified = re.search(r"^verified=true", rec, re.M)
    rows.append(("real payment test", "verified record (billing_release.cfg)" if verified else "NONE — A36 licence-tester purchase not done (record is the unverified template)"))

    gate = read(os.path.join(fb, "rc", "release_check.txt"))
    lines = [l for l in gate.splitlines() if re.search(r"\[(OWNER|CODE|CONFIG)\]", l)]
    kinds = []
    for key, label in (("] AdMob:", "AdMob prod ids"), ("jurisdiction_age_review", "jurisdiction review"),
                       ("app_content_rating", "IARC rating"), ("policy_url", "privacy URL"),
                       ("anahtar deposu", "upload keystore"), ("takma ad", "key alias/password")):
        n = sum(1 for l in lines if key in l)
        if n:
            kinds.append(label + (" x%d" % n if n > 1 else ""))
    other = len(lines) - sum(1 for l in lines if re.search(r"AdMob|jurisdiction_age_review|app_content_rating|policy_url|anahtar deposu|takma ad", l))
    if other:
        kinds.append("%d other" % other)
    rows.append(("release blockers", "%d (all owner): %s" % (len(lines), ", ".join(kinds)) if gate else "rc not run"))

    rows.append(("upload keystore", "found (outside the repo)" if os.path.exists(keystore) else "none — factory.ps1 upload-key"))
    if not sa:
        nxt = ("Google Cloud service account with Play Console app access; save its JSON key as "
               "~/.squishy/play-service-account.json (store/PLAY_ACCESS.md)")
    elif not os.path.exists(keystore):
        nxt = "run: tools/factory.ps1 upload-key (you choose the password) and back the file up"
    elif "gizlilik" in gate:
        nxt = "publish the privacy policy and give its URL (project.godot squishy/privacy/policy_url)"
    elif "AdMob" in gate:
        nxt = "give the 4 AdMob production ids + approve is_real"
    else:
        nxt = "A36 licence-tester purchase of the 4 product kinds"
    rows.append(("NEXT user action", nxt))

    w = max(len(r[0]) for r in rows)
    print("-" * 100)
    for k, v in rows:
        print("%-*s  %s" % (w, k, v))
    print("-" * 100)
    return 0


if __name__ == "__main__":
    sys.exit(main())
