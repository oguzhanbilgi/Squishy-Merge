"""Squishy Merge release factory -- create / update the Play one-time products (every IapCatalog SKU) from store/products.json (stdlib only).

  python tools/factory/play_products.py --root . [--only ID,ID] [--apply]

DRY-RUN by default: prints what exists on Play and what would be written. --apply upserts each product (listings en-US /
tr-TR, one legacy-compatible buy option, multi-quantity OFF, regional prices converted by Play from usdPrice) and activates
its purchase option. It never touches the game's billing flags: buyers only see the products once a paid build ships.
Auth: the same service account as play_sync.py (%USERPROFILE%/.squishy/play-service-account.json).
"""
import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import play_sync as ps  # noqa: E402

OPTION_ID = "buy"   # one purchase option per product (IAP_CONTRACT §2.1: exactly one option, no offers)


def money(usd):
    units, _, frac = usd.partition(".")
    return {"currencyCode": "USD", "units": units, "nanos": int((frac + "000000000")[:9])}


def product_body(play, p):
    conv = play.call("POST", ps.API + "/pricing:convertRegionPrices", {"price": money(p["usdPrice"])})
    regional = [{"regionCode": code, "price": r["price"], "availability": "AVAILABLE"}
                for code, r in sorted(conv.get("convertedRegionPrices", {}).items())]
    other = conv.get("convertedOtherRegionsPrice", {})
    option = {"purchaseOptionId": OPTION_ID,
              "buyOption": {"legacyCompatible": True, "multiQuantityEnabled": bool(p.get("multiQuantityEnabled", False))},
              "regionalPricingAndAvailabilityConfigs": regional}
    if other.get("usdPrice") and other.get("eurPrice"):
        option["newRegionsConfig"] = {"usdPrice": other["usdPrice"], "eurPrice": other["eurPrice"], "availability": "AVAILABLE"}
    body = {"packageName": ps.PACKAGE, "productId": p["productId"],
            "listings": [{"languageCode": loc, "title": l["title"], "description": l["description"]}
                         for loc, l in p["listings"].items()],
            "purchaseOptions": [option]}
    return body, conv.get("regionVersion", {}).get("version", "2022/02"), len(regional)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--only", default="")
    ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()
    products = json.load(open(os.path.join(a.root, "store/products.json"), encoding="utf-8"))["products"]
    only = [x for x in a.only.split(",") if x]
    if only:
        products = [p for p in products if p["productId"] in only]
    missing = [p["productId"] for p in products if not p.get("usdPrice")]
    if missing:
        sys.exit("no usdPrice for: " + ", ".join(missing))
    play = ps.Play(ps.access_token(json.load(open(os.environ.get("SQUISHY_PLAY_SA_JSON") or ps.DEFAULT_KEY, encoding="utf-8"))))
    remote = {p["productId"]: p for p in play.call("GET", ps.API + "/oneTimeProducts").get("oneTimeProducts", [])}
    failed = 0
    for p in products:
        pid = p["productId"]
        have = remote.get(pid)
        state = ",".join(o.get("state", "?") for o in (have or {}).get("purchaseOptions", [])) or "-"
        print("%-24s $%-5s on Play: %s" % (pid, p["usdPrice"], ("yes, option state " + state) if have else "no"))
        if not a.apply:
            continue
        try:
            body, version, nreg = product_body(play, p)
            q = urllib.parse.urlencode({"allowMissing": "true", "regionsVersion.version": version,
                                        "updateMask": "listings,purchaseOptions"})
            # the upsert answers only on the lower-case path, activation / GET only on the camel-case one (observed 2026-10-28)
            play.call("PATCH", "%s/onetimeproducts/%s?%s" % (ps.API, pid, q), body)
            play.call("POST", "%s/oneTimeProducts/%s/purchaseOptions:batchUpdateStates" % (ps.API, pid),
                      {"requests": [{"activatePurchaseOptionRequest": {"packageName": ps.PACKAGE, "productId": pid,
                                                                       "purchaseOptionId": OPTION_ID}}]})
            print("  -> upserted (%d regions, regions version %s) and activated" % (nreg, version))
        except ps.ApiError as e:
            failed += 1
            print("  -> FAILED: %s" % e)
    if not a.apply:
        print("dry run - nothing written (add --apply)")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
