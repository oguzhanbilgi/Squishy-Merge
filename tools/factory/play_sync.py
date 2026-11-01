"""Squishy Merge release factory -- `play-sync`: Google Play Developer API readiness + store diff. DRY-RUN by default.

    python -X utf8 tools/factory/play_sync.py --root REPO [--apply]

Credentials: a service-account JSON key OUTSIDE the repo -- env SQUISHY_PLAY_SA_JSON, else the default
%USERPROFILE%/.squishy/play-service-account.json (never copied, never logged).
The JWT is signed with the openssl that ships with Git for Windows; the private key goes to a temp file that is deleted
immediately. Standard library only.

Dry-run (read-only; the temporary edit it opens is deleted, never committed):
  token -> app record (edits.insert) -> listings (all 7 game locales) -> icon / featureGraphic / phoneScreenshots (sha1) ->
  tracks + releases -> testers (Google Groups) per test track -> one-time products vs store/products.json (all IapCatalog SKUs)
--apply (factory.ps1 asks for typed confirmation first): writes ONLY what differs -- listing texts and graphics -- in one
  edit and commits it. It never uploads an AAB, never changes a track / rollout, never creates or activates a product
  (product definitions are written to build/factory/play/products_to_create.json for the owner).
Report: build/factory/play/PLAY_SYNC.md
"""
import argparse
import base64
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

PACKAGE = "com.obappstudio.squishymerge"
API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PACKAGE
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/" + PACKAGE
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
LOCALES = ("en-US", "tr-TR", "es-ES", "de-DE", "fr-FR", "it-IT", "id")  # every in-game language
FIELDS = {"title": "title", "shortDescription": "short_description", "fullDescription": "full_description"}
IMAGE_TYPES = {"icon": ["graphics/icon_512.png"], "featureGraphic": ["graphics/feature_1024x500.png"]}
TEST_TRACKS = ("internal", "alpha", "beta")
DEFAULT_KEY = os.path.join(os.path.expanduser("~"), ".squishy", "play-service-account.json")


class ApiError(Exception):
    def __init__(self, code, msg):
        super().__init__("HTTP %s %s" % (code, msg))
        self.code = code


def b64u(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def openssl():
    for p in (shutil.which("openssl"), r"C:\Program Files\Git\usr\bin\openssl.exe", r"C:\Program Files\Git\mingw64\bin\openssl.exe"):
        if p and os.path.exists(p):
            return p
    raise SystemExit("openssl not found (Git for Windows ships one)")


def access_token(sa):
    now = int(time.time())
    head = b64u(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claim = b64u(json.dumps({"iss": sa["client_email"], "scope": SCOPE, "aud": sa["token_uri"], "iat": now, "exp": now + 3000}).encode())
    signing = (head + "." + claim).encode()
    fd, key = tempfile.mkstemp(suffix=".pem")
    try:
        with os.fdopen(fd, "w") as f:
            f.write(sa["private_key"])
        sig = subprocess.run([openssl(), "dgst", "-sha256", "-sign", key], input=signing, capture_output=True, check=True).stdout
    finally:
        os.remove(key)
    body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                                   "assertion": head + "." + claim + "." + b64u(sig)}).encode()
    with urllib.request.urlopen(urllib.request.Request(sa["token_uri"], data=body), timeout=30) as r:
        return json.load(r)["access_token"]


class Play:
    def __init__(self, token):
        self.token = token

    def call(self, method, url, body=None, data=None, ctype="application/json"):
        headers = {"Authorization": "Bearer " + self.token}
        if body is not None:
            data = json.dumps(body).encode()
        if data is not None:
            headers["Content-Type"] = ctype
        req = urllib.request.Request(url, data=data, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            try:
                msg = json.load(e).get("error", {}).get("message", "")
            except Exception:
                msg = e.reason
            raise ApiError(e.code, msg)


def sha1(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()


def local_state(root):
    play = os.path.join(root, "build/factory/store/play")
    st = {"dir": play, "listings": {}, "images": {}, "ok": os.path.isdir(play)}
    for loc in LOCALES:
        d = os.path.join(play, "listings", loc)
        st["listings"][loc] = {api: open(os.path.join(d, f + ".txt"), encoding="utf-8").read().rstrip("\n")
                               for api, f in FIELDS.items()} if os.path.isdir(d) else None
        imgs = dict(IMAGE_TYPES)
        sd = os.path.join(play, "screenshots", loc)
        imgs["phoneScreenshots"] = ["screenshots/%s/%s" % (loc, n) for n in sorted(os.listdir(sd))] if os.path.isdir(sd) else []
        st["images"][loc] = {t: [os.path.join(play, p) for p in ps if os.path.exists(os.path.join(play, p))] for t, ps in imgs.items()}
    return st


def catalog_ids(root):
    src = open(os.path.join(root, "scripts/game/billing/iap_catalog.gd"), encoding="utf-8").read()
    import re
    return re.findall(r'^const [A-Z_]+: String = "([a-z0-9_.]+_v\d+)"', src, flags=re.M)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    out = os.path.join(root, "build/factory/play")
    os.makedirs(out, exist_ok=True)
    rows = []          # (check, result, status)
    actions = []       # what --apply would / did write
    blockers = []

    def row(check, result, status):
        rows.append((check, result, status))
        print("  %-28s %-6s %s" % (check, status, result))

    products = json.load(open(os.path.join(root, "store/products.json"), encoding="utf-8"))["products"]
    ids = catalog_ids(root)
    pids = [p["productId"] for p in products]
    row("catalog vs products.json", "%d SKUs in IapCatalog, %d definitions" % (len(ids), len(pids)),
        "OK" if sorted(ids) == sorted(pids) and len(ids) == 8 else "FAIL")
    json.dump({"note": "Owner creates these in Play Console (or approves an API create) and sets prices; multi-quantity OFF.",
               "products": products}, open(os.path.join(out, "products_to_create.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    loc_state = local_state(root)
    row("local store folder", loc_state["dir"].replace("\\", "/"), "OK" if loc_state["ok"] else "MISSING (run: factory.ps1 store)")

    key = os.environ.get("SQUISHY_PLAY_SA_JSON", "") or (DEFAULT_KEY if os.path.exists(DEFAULT_KEY) else "")
    play = None
    if not key:
        row("service account", "no key (SQUISHY_PLAY_SA_JSON or %USERPROFILE%/.squishy/play-service-account.json)", "MISSING")
        blockers.append("Create a Google Cloud service account, enable the Google Play Android Developer API, invite the "
                        "account in Play Console (Users and permissions) with app access, save its JSON key as "
                        "%USERPROFILE%/.squishy/play-service-account.json")
    elif os.path.abspath(key).lower().startswith(root.lower()):
        row("service account", "key file is inside the repo -- refused", "FAIL")
        blockers.append("Move the service-account key outside the repository")
    elif not os.path.exists(key):
        row("service account", "SQUISHY_PLAY_SA_JSON points to a missing file", "FAIL")
    else:
        try:
            sa = json.load(open(key, encoding="utf-8"))
            play = Play(access_token(sa))
            row("service account", "token OK for %s" % sa.get("client_email", "?").split("@")[-1], "OK")
        except Exception as e:
            row("service account", "token failed: %s" % str(e)[:120], "FAIL")
            blockers.append("Service-account token failed (key revoked / wrong JSON / clock)")

    edit_id = None
    if play:
        try:
            edit_id = play.call("POST", API + "/edits", {})["id"]
            row("app record", PACKAGE + " found (temporary edit opened)", "OK")
        except ApiError as e:
            if "has not been used in project" in str(e) or "is disabled" in str(e):
                hint = "enable the Google Play Android Developer API in the service account's Cloud project"
            elif e.code in (403, 404):
                hint = "app not created in Play Console yet, or the service account has no access to it"
            else:
                hint = ""
            row("app record", "%s %s" % (e, hint), "FAIL")
            blockers.append("Play Console app record %s not reachable: %s" % (PACKAGE, hint or e))
    if play and edit_id:
        E = API + "/edits/" + edit_id
        try:
            remote = {l["language"]: l for l in play.call("GET", E + "/listings").get("listings", [])}
            for loc in LOCALES:
                want = loc_state["listings"].get(loc)
                have = remote.get(loc)
                if want is None:
                    row("listing " + loc, "no local text", "MISSING")
                    continue
                diff = [k for k in FIELDS if (have or {}).get(k, "") != want[k]]
                row("listing " + loc, "in sync" if not diff else "differs: " + ",".join(diff), "OK" if not diff else "DIFF")
                if diff:
                    actions.append(("listing", loc, want))
                for itype, files in loc_state["images"][loc].items():
                    # a listing language that does not exist yet has no images (reading them returns 404)
                    imgs = play.call("GET", "%s/listings/%s/%s" % (E, loc, itype)).get("images", []) if have else []
                    same = sorted(i.get("sha1", "") for i in imgs) == sorted(sha1(f) for f in files) and (itype != "phoneScreenshots" or [i.get("sha1") for i in imgs] == [sha1(f) for f in files])
                    row("%s %s" % (itype, loc), "%d remote / %d local" % (len(imgs), len(files)), "OK" if same else "DIFF")
                    if not same and files:
                        actions.append(("images", loc, itype, files))
            for t in play.call("GET", E + "/tracks").get("tracks", []):
                rel = ["%s:%s" % (r.get("status"), ",".join(r.get("versionCodes", []))) for r in t.get("releases", [])]
                row("track " + t["track"], " ".join(rel) or "no release", "INFO")
            for t in TEST_TRACKS:
                try:
                    g = play.call("GET", "%s/testers/%s" % (E, t)).get("googleGroups", [])
                    row("testers " + t, ", ".join(g) or "no Google Group", "OK" if g else "MISSING")
                except ApiError as e:
                    row("testers " + t, str(e)[:80], "INFO")
        except ApiError as e:
            row("listing/track read", str(e)[:120], "FAIL")
        try:
            have = {p["productId"]: p for p in play.call("GET", API + "/oneTimeProducts").get("oneTimeProducts", [])}
            missing = [p for p in pids if p not in have]
            row("one-time products", "%d/%d exist in Play; missing: %s" % (len(pids) - len(missing), len(pids), ",".join(missing) or "none"),
                "OK" if not missing else "MISSING")
            for pid in pids:
                if pid in have:
                    opts = have[pid].get("purchaseOptions", [])
                    states = ",".join(o.get("state", "?") for o in opts) or "no purchase option"
                    multi = any(o.get("buyOption", {}).get("multiQuantityEnabled") for o in opts)
                    row("  " + pid, states + (" MULTI-QUANTITY ON" if multi else ""), "FAIL" if multi else "INFO")
        except ApiError as e:
            row("one-time products", str(e)[:120], "FAIL")

        if a.apply and actions:
            try:
                for act in actions:
                    if act[0] == "listing":
                        play.call("PUT", "%s/listings/%s" % (E, act[1]), dict(act[2], language=act[1]))
                    else:
                        _, loc, itype, files = act
                        play.call("DELETE", "%s/listings/%s/%s" % (E, loc, itype))
                        for f in files:
                            play.call("POST", "%s/edits/%s/listings/%s/%s?uploadType=media" % (UPLOAD, edit_id, loc, itype),
                                      data=open(f, "rb").read(), ctype="image/png")
                play.call("POST", E + ":commit")
                row("apply", "%d change(s) committed (listings / graphics only)" % len(actions), "DONE")
                edit_id = None
            except ApiError as e:
                row("apply", "FAILED, nothing committed: %s" % e, "FAIL")
        if edit_id:
            try:
                play.call("DELETE", E)
            except ApiError:
                pass

    mode = "APPLY" if a.apply else "DRY-RUN"
    with open(os.path.join(out, "PLAY_SYNC.md"), "w", encoding="utf-8") as f:
        f.write("# play-sync %s — %s\n\n| check | result | status |\n|---|---|---|\n" % (mode, time.strftime("%Y-%m-%d %H:%M")))
        for r in rows:
            f.write("| %s | %s | %s |\n" % r)
        f.write("\n## Would write (only with -Apply + typed confirmation)\n\n")
        f.write("".join("- %s %s%s\n" % (x[0], x[1], (" " + x[2]) if x[0] == "images" else "") for x in actions) or "- nothing (in sync or not readable)\n")
        f.write("\nNever automatic: AAB upload, track / rollout change, product creation or activation, production release.\n")
        f.write("Product definitions for the owner: `build/factory/play/products_to_create.json` (no prices).\n")
        if blockers:
            f.write("\n## Blockers\n\n" + "".join("- %s\n" % b for b in blockers))
    print("PLAY-SYNC %s  %s  -> %s" % (mode, "blocked: " + blockers[0][:90] if blockers else "%d pending write(s)" % len(actions),
                                       os.path.join(out, "PLAY_SYNC.md").replace("\\", "/")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
