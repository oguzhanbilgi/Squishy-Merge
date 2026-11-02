"""Squishy Merge release factory -- Google Play Data safety declaration (owner 2026-11-02, stdlib only).

  python tools/factory/data_safety.py --template SAMPLE.csv --out store/datasafety/data_safety.csv     # build + check
  python tools/factory/data_safety.py --csv store/datasafety/data_safety.csv [--apply]                 # submit

Build: starts from a form-structure CSV -- store/datasafety/play_form_structure_2026-11.csv (the current Play form
rows: Google's sample CSV + the account-creation and deletion questions Play added; every answer blank) -- clears every
answer and fills ONLY the answers in DECLARATION below, then checks that every selected data type has its required
usage answers and no unselected type has any. Submit: DRY-RUN by default (prints what would be sent);
--apply POSTs the CSV to applications.dataSafety (overwrites the whole form; the API has no read method).
Source of the answers: store/datasafety/DATA_SAFETY_ANSWERS.md (SDK disclosures + vc6 code facts).
"""
import argparse
import csv
import io
import json
import os
import sys

# data type -> (shared?, collection purposes, sharing purposes, required?)   every type: collected, not ephemeral
AD_PURPOSES = ["PSL_ANALYTICS", "PSL_FRAUD_PREVENTION_SECURITY", "PSL_ADVERTISING"]
DECLARATION = {
    "types": {
        # AdMob (collected + shared: advertising, analytics, fraud prevention) + Firebase Analytics (analytics)
        "PSL_APPROX_LOCATION": (True, AD_PURPOSES, AD_PURPOSES, True),
        "PSL_USER_INTERACTION": (True, AD_PURPOSES, AD_PURPOSES, True),
        "PSL_PERFORMANCE_DIAGNOSTICS": (True, AD_PURPOSES, AD_PURPOSES, True),
        "PSL_DEVICE_ID": (True, AD_PURPOSES, AD_PURPOSES, True),
        # Firebase Analytics only (automatic in_app_purchase event): collected for analytics. OPTIONAL: it exists only
        # when the player buys, and the game is fully playable without buying (Play: optional when the user "can use
        # the app without providing it" — like data "only collected when a user signs in"). Shared only when the
        # Google Analytics "Google products & services" data sharing setting is ON (--ga-sharing on).
        "PSL_PURCHASE_HISTORY": (False, ["PSL_ANALYTICS"], ["PSL_ANALYTICS"], False),
    },
    "encrypted_in_transit": True,
    "user_request_delete": False,
}
TYPE_GROUP = {"PSL_APPROX_LOCATION": "PSL_DATA_TYPES_LOCATION", "PSL_USER_INTERACTION": "PSL_DATA_TYPES_APP_ACTIVITY",
              "PSL_PERFORMANCE_DIAGNOSTICS": "PSL_DATA_TYPES_APP_PERFORMANCE", "PSL_DEVICE_ID": "PSL_DATA_TYPES_IDENTIFIERS",
              "PSL_PURCHASE_HISTORY": "PSL_DATA_TYPES_FINANCIAL"}
B = lambda v: "TRUE" if v else "FALSE"  # noqa: E731


def answer(q, r, types):
    """The value for one template row ('' = left blank)."""
    if q == "PSL_DATA_COLLECTION_COLLECTS_PERSONAL_DATA":
        return "TRUE"
    if q == "PSL_DATA_COLLECTION_ENCRYPTED_IN_TRANSIT":
        return B(DECLARATION["encrypted_in_transit"])
    if q == "PSL_DATA_COLLECTION_USER_REQUEST_DELETE":   # older form layout (Google's sample CSV)
        return B(DECLARATION["user_request_delete"])
    if q == "PSL_SUPPORT_DATA_DELETION_BY_USER":         # current form layout (2026-11)
        return "TRUE" if r == ("DATA_DELETION_YES" if DECLARATION["user_request_delete"] else "DATA_DELETION_NO") else ""
    if q == "PSL_SUPPORTED_ACCOUNT_CREATION_METHODS":    # no accounts in the game
        return "TRUE" if r == "PSL_ACM_NONE" else ""
    if q.startswith("PSL_DATA_TYPES_"):
        return "TRUE" if r in types and TYPE_GROUP[r] == q else ""
    if q.startswith("PSL_DATA_USAGE_RESPONSES:"):
        _, t, field = q.split(":")
        if t not in types:
            return ""
        shared, cpur, spur, required = types[t]
        if field == "PSL_DATA_USAGE_COLLECTION_AND_SHARING":
            return {"PSL_DATA_USAGE_ONLY_COLLECTED": "TRUE", "PSL_DATA_USAGE_ONLY_SHARED": "TRUE" if shared else ""}.get(r, "")
        if field == "PSL_DATA_USAGE_EPHEMERAL":
            return "FALSE"
        if field == "DATA_USAGE_USER_CONTROL":
            want = "PSL_DATA_USAGE_USER_CONTROL_REQUIRED" if required else "PSL_DATA_USAGE_USER_CONTROL_OPTIONAL"
            return "TRUE" if r == want else ""
        if field == "DATA_USAGE_COLLECTION_PURPOSE":
            return "TRUE" if r in cpur else ""
        if field == "DATA_USAGE_SHARING_PURPOSE":
            return "TRUE" if shared and r in spur else ""
    return ""


def build(template, out):
    rows = list(csv.reader(open(template, encoding="utf-8", newline="")))
    hdr, body = rows[0], rows[1:]
    types = DECLARATION["types"]
    seen_types, problems = set(), []
    for row in body:
        q, r = row[0], row[1]
        row[2] = answer(q, r, types)
        if q.startswith("PSL_DATA_TYPES_") and row[2] == "TRUE":
            seen_types.add(r)
    if seen_types != set(types):
        problems.append("data type rows: template has %s, declaration %s" % (sorted(seen_types), sorted(types)))
    for t, (shared, cpur, spur, _required) in types.items():
        mine = [x for x in body if x[0].startswith("PSL_DATA_USAGE_RESPONSES:%s:" % t)]
        if not mine:
            problems.append("%s: no usage rows in the template" % t)
        got_c = {x[1] for x in mine if x[0].endswith("COLLECTION_PURPOSE") and x[2] == "TRUE"}
        got_s = {x[1] for x in mine if x[0].endswith("SHARING_PURPOSE") and x[2] == "TRUE"}
        if got_c != set(cpur) or got_s != (set(spur) if shared else set()):
            problems.append("%s: purposes collected %s / shared %s" % (t, sorted(got_c), sorted(got_s)))
    leaks = [x for x in body if x[0].startswith("PSL_DATA_USAGE_RESPONSES:") and x[0].split(":")[1] not in types and x[2]]
    if leaks:
        problems.append("%d answers on undeclared types" % len(leaks))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="") as f:
        csv.writer(f, lineterminator="\n").writerows([hdr] + body)
    print("wrote %s: %d rows, %d answered" % (out, len(body), sum(1 for x in body if x[2])))
    for p in problems:
        print("PROBLEM:", p)
    return 1 if problems else 0


def submit(path, apply):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import play_sync as ps
    text = open(path, encoding="utf-8").read()
    rows = list(csv.reader(io.StringIO(text)))
    print("CSV %s: %d rows, %d answered; package %s" % (path, len(rows) - 1, sum(1 for x in rows[1:] if x[2]), ps.PACKAGE))
    for x in rows[1:]:
        if x[2] and not x[0].startswith("PSL_DATA_USAGE_RESPONSES:"):
            print("  %-48s %-32s %s" % (x[0], x[1], x[2]))
    if not apply:
        print("dry run - nothing sent (add --apply; overwrites the Play Console Data safety form)")
        return 0
    play = ps.Play(ps.access_token(json.load(open(os.environ.get("SQUISHY_PLAY_SA_JSON") or ps.DEFAULT_KEY, encoding="utf-8"))))
    res = play.call("POST", ps.API + "/dataSafety", {"safetyLabels": text})
    print("submitted: %s" % (json.dumps(res) if res else "OK (empty response)"))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--template")
    ap.add_argument("--out")
    ap.add_argument("--csv")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--ga-sharing", choices=["on", "off"], default="off",
                    help="Google Analytics data sharing (Google products & services): on = Firebase purchase history is shared")
    a = ap.parse_args()
    if a.ga_sharing == "on":
        DECLARATION["types"]["PSL_PURCHASE_HISTORY"] = (True, ["PSL_ANALYTICS"], ["PSL_ANALYTICS"], False)
    if a.template:
        return build(a.template, a.out)
    return submit(a.csv, a.apply)


if __name__ == "__main__":
    sys.exit(main())
