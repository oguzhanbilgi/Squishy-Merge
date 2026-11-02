"""Squishy Merge release factory -- assemble + validate the Google Play store folder (called by store.sh).

    python -X utf8 tools/factory/store_assets.py --repo REPO --out build/factory/store

Inputs : <out>/raw/<lang>/<set>/*.png  (real-game renders, 1080x1920)
         store/listing/<locale>/{title,short_description,full_description}.txt  ([[IAP]]..[[/IAP]] = only when billing ON)
         assets/visual/icon/adaptive_{background,foreground}_432.png  (the shipped launcher icon)
Output : <out>/play/  listings/<locale>/*.txt · graphics/icon_512.png · graphics/feature_1024x500.png ·
         screenshots/<locale>/NN_<name>.png · gallery.html · VALIDATION.md · manifest.json
Exit 1 if any Play limit is violated or a screenshot is missing.
"""
import argparse
import glob
import hashlib
import html
import json
import os
import re
import shutil
import sys

from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import store_marketing  # noqa: E402  framed marketing shots (owner 2026-11-02)

LOCALES = {"en": "en-US", "tr": "tr-TR", "es": "es-ES", "de": "de-DE", "fr": "fr-FR", "it": "it-IT", "id": "id"}  # every in-game language
LIMITS = {"title": 30, "short_description": 80, "full_description": 4000}
SHOTS = [  # (name, set, chooser)
    ("01_merge", "play", "big_merge"),   # owner 2026-11-02: a full board + big combo badge, not an early empty board
    ("02_gameplay", "play", "board"),
    ("03_dumpling_king", "play", "king"),
    ("04_home", "home", "01_home_"),
    ("05_map", "map", "03_mid_focus_"),
    ("06_challenge", "challenge", "02_hub_from_home_"),
    ("07_collection", "collection", "c01_top_"),
    ("08_profile", "profile", "p01_top_"),
]


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def pick(raw_dir, kind):
    files = sorted(glob.glob(os.path.join(raw_dir, "*.png")))
    names = [os.path.basename(f) for f in files]
    if kind == "big_merge":
        # right after a T7 merge (f03 = the combo badge at full size) in the middle of the run: board full, King not yet
        hits = [f for f, n in zip(files, names) if re.search(r"_merge_t7_t\d+s_f03", n)]
        if hits:
            return hits[len(hits) // 2]
        kind = "combo"
    if kind == "combo":
        best = None
        for f, n in zip(files, names):
            m = re.search(r"_combo_x(\d+)_t(\d+)s", n)
            if m and int(m.group(2)) >= 30 and (best is None or int(m.group(1)) > best[0]):
                best = (int(m.group(1)), f)
        if best:
            return best[1]
        kind = "merge_t6"
    if kind == "board":
        boards = [f for f, n in zip(files, names) if "_board_" in n]
        return boards[len(boards) // 2] if boards else None
    if kind == "king":
        # f03: the King + its toast right after the merge (by f08 a growing combo badge can cover the toast)
        for tier in (8, 7):
            for frame in ("_f03.png", "_f08.png"):
                hits = [f for f, n in zip(files, names) if "_merge_t%d_" % tier in n and n.endswith(frame)]
                if hits:
                    return hits[0]
        return None
    if kind == "merge_t6":
        hits = [f for f, n in zip(files, names) if re.search(r"_merge_t[67]_.*_f08\.png$", n)]
        return hits[0] if hits else None
    hits = [f for f, n in zip(files, names) if n.startswith(kind)]
    return hits[0] if hits else None


def listing_text(path, billing_on):
    text = open(path, encoding="utf-8").read().rstrip("\n")
    if billing_on:
        return text.replace("[[IAP]]", "").replace("[[/IAP]]", "")
    return re.sub(r"\s*\[\[IAP\]\].*?\[\[/IAP\]\]", "", text, flags=re.S)


def icon(repo, dst):
    bg = Image.open(os.path.join(repo, "assets/visual/icon/adaptive_background_432.png")).convert("RGBA")
    fg = Image.open(os.path.join(repo, "assets/visual/icon/adaptive_foreground_432.png")).convert("RGBA")
    im = Image.alpha_composite(bg, fg).resize((512, 512), Image.LANCZOS)
    im.save(dst, optimize=True)


def feature(repo, dst):
    """1024x500 from the game's own art only: board background, in-game wordmark, the 8 tier sprites."""
    W, H = 1024, 500
    bg = Image.open(os.path.join(repo, "assets/visual/ui/board_background.png")).convert("RGB")
    s = W / bg.width
    bg = bg.resize((W, int(bg.height * s)), Image.LANCZOS)
    top = int(bg.height * 0.42) - H // 2
    canvas = bg.crop((0, top, W, top + H)).filter(ImageFilter.GaussianBlur(2)).convert("RGBA")
    logo = Image.open(os.path.join(repo, "assets/visual/ui/logo_lockup.png")).convert("RGBA")
    lw = 760
    logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    canvas.alpha_composite(logo, ((W - lw) // 2, 34))
    tiers = []
    for t in range(1, 9):
        p = os.path.join(repo, "assets/visual/dumpling_tier%d.png" % t)
        if os.path.exists(p):
            tiers.append(Image.open(p).convert("RGBA"))
    if tiers:
        gap = 6
        heights = [70 + i * 26 for i in range(len(tiers))]
        raw_w = sum(im.width * h / im.height for im, h in zip(tiers, heights)) + gap * (len(tiers) - 1)
        fit = min(1.0, (W - 40) / raw_w)  # the whole T1..T8 row must fit
        heights = [int(h * fit) for h in heights]
        widths = [int(im.width * h / im.height) for im, h in zip(tiers, heights)]
        x = (W - (sum(widths) + gap * (len(tiers) - 1))) // 2
        base = H - 26
        for im, w, h in zip(tiers, widths, heights):
            canvas.alpha_composite(im.resize((w, h), Image.LANCZOS), (x, base - h))
            x += w + gap
    canvas.convert("RGB").save(dst, optimize=True)


def check_image(path, kind):
    im = Image.open(path)
    w, h = im.size
    errs = []
    size = os.path.getsize(path)
    if kind == "icon":
        if (w, h) != (512, 512):
            errs.append("icon must be 512x512")
        if im.mode != "RGBA":
            errs.append("icon must be 32-bit PNG")
        elif im.getchannel("A").getextrema()[0] < 255:
            errs.append("icon has transparent pixels (Play wants a full square)")
        if size > 1024 * 1024:
            errs.append("icon > 1024 KB")
    elif kind == "feature":
        if (w, h) != (1024, 500):
            errs.append("feature graphic must be 1024x500")
        if im.mode != "RGB":
            errs.append("feature graphic must be 24-bit (no alpha)")
    else:
        if im.mode != "RGB":
            errs.append("screenshot must be 24-bit (no alpha)")
        if min(w, h) < 320 or max(w, h) > 3840 or max(w, h) > 2 * min(w, h):
            errs.append("screenshot size/ratio outside Play limits")
        if (w, h) != (1080, 1920):
            errs.append("not 1080x1920 (9:16 portrait for game recommendations)")
        if size > 8 * 1024 * 1024:
            errs.append("screenshot > 8 MB")
    return "%dx%d %s %d KB" % (w, h, im.mode, size // 1024), errs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    repo, out = a.repo, a.out
    play = os.path.join(out, "play")
    if os.path.isdir(play):
        shutil.rmtree(play)
    for d in ("listings", "graphics", "screenshots"):
        os.makedirs(os.path.join(play, d))
    catalog = open(os.path.join(repo, "scripts/game/billing/iap_catalog.gd"), encoding="utf-8").read()
    billing_on = bool(re.search(r"const STORE_ENABLED_DEFAULT: bool = true", catalog))
    rows, problems, manifest = [], [], {"billing_on": billing_on, "listings": {}, "graphics": {}, "screenshots": {}}

    for lang, loc in LOCALES.items():
        d = os.path.join(play, "listings", loc)
        os.makedirs(d)
        manifest["listings"][loc] = {}
        for field, limit in LIMITS.items():
            src = os.path.join(repo, "store/listing", loc, field + ".txt")
            text = listing_text(src, billing_on)
            open(os.path.join(d, field + ".txt"), "w", encoding="utf-8", newline="\n").write(text + "\n")
            n = len(text)
            ok = 0 < n <= limit
            extra = []
            if re.search(r"(?i)(#1|\bbest\b|\btop\b|\bfree\b|% off|indirim|bedava)", text if field != "full_description" else ""):
                extra.append("ranking / promo word")
            rows.append(("listing %s %s" % (loc, field), "%d / %d chars" % (n, limit), "OK" if ok and not extra else "FAIL " + ", ".join(extra)))
            if not ok or extra:
                problems.append("%s %s: %d chars (limit %d) %s" % (loc, field, n, limit, " ".join(extra)))
            manifest["listings"][loc][field] = {"chars": n, "limit": limit}

    gi, gf = os.path.join(play, "graphics", "icon_512.png"), os.path.join(play, "graphics", "feature_1024x500.png")
    icon(repo, gi)
    feature(repo, gf)
    for kind, p in (("icon", gi), ("feature", gf)):
        info, errs = check_image(p, kind)
        rows.append((kind, info, "OK" if not errs else "FAIL " + "; ".join(errs)))
        problems += ["%s: %s" % (kind, e) for e in errs]
        manifest["graphics"][kind] = {"file": os.path.relpath(p, play).replace("\\", "/"), "sha256": sha(p)}

    cap_path = os.path.join(repo, "store", "screenshot_captions.json")
    captions = json.load(open(cap_path, encoding="utf-8")) if os.path.exists(cap_path) else {}
    for lang, loc in LOCALES.items():
        d = os.path.join(play, "screenshots", loc)
        os.makedirs(d)
        manifest["screenshots"][loc] = []
        for name, set_, chooser in SHOTS:
            src = pick(os.path.join(out, "raw", lang, set_), chooser)
            if not src:
                rows.append(("%s %s" % (loc, name), "-", "MISSING (no %s frame in raw/%s/%s)" % (chooser, lang, set_)))
                problems.append("%s %s missing" % (loc, name))
                continue
            dst = os.path.join(d, name + ".png")
            text = captions.get(loc, {}).get(name, "")
            if text:   # real game frame inside a phone, caption on top (store_marketing.py)
                store_marketing.compose(repo, src, text, dst, variant=[n for n, _, _ in SHOTS].index(name))
            else:
                problems.append("%s %s: no caption in store/screenshot_captions.json" % (loc, name))
                Image.open(src).convert("RGB").save(dst, optimize=True)
            info, errs = check_image(dst, "shot")
            rows.append(("%s %s" % (loc, name), info + " <- " + os.path.basename(src), "OK" if not errs else "FAIL " + "; ".join(errs)))
            problems += ["%s %s: %s" % (loc, name, e) for e in errs]
            manifest["screenshots"][loc].append({"file": os.path.relpath(dst, play).replace("\\", "/"), "source": os.path.relpath(src, out).replace("\\", "/"), "sha256": sha(dst)})

    # legal pages (privacy policy) for preview; published separately, with the owner's approval
    legal = os.path.join(repo, "store", "legal")
    if os.path.isdir(legal):
        shutil.copytree(legal, os.path.join(play, "legal"))
        manifest["legal"] = sorted(f for f in os.listdir(legal) if f.endswith(".html"))
    json.dump(manifest, open(os.path.join(play, "manifest.json"), "w", encoding="utf-8"), indent=2)
    with open(os.path.join(play, "VALIDATION.md"), "w", encoding="utf-8") as f:
        f.write("# Store assets — %s\n\nBilling in code: %s (purchase paragraph %s)\n\n| item | value | result |\n|---|---|---|\n"
                % ("PASS" if not problems else "FAIL", "ON" if billing_on else "OFF", "included" if billing_on else "left out"))
        for r in rows:
            f.write("| %s | %s | %s |\n" % r)
        f.write("\nOwner approval still needed before upload: feature graphic layout (new composition of in-game art), "
                "final screenshot choice.\n")
    gallery(play, manifest, rows, problems)
    for r in rows:
        if not r[2].startswith("OK"):
            print("  %-34s %s" % (r[0], r[2]))
    print("STORE %s  %d screenshots, icon, feature graphic, %d listings -> %s" % (
        "PASS" if not problems else "FAIL", sum(len(v) for v in manifest["screenshots"].values()),
        len(manifest["listings"]), os.path.join(play, "gallery.html").replace("\\", "/")))
    return 1 if problems else 0


def gallery(play, manifest, rows, problems):
    h = ["<!doctype html><meta charset='utf-8'><title>Squishy Merge — store assets</title>",
         "<style>body{font:14px system-ui,sans-serif;margin:24px;background:#f6f3fa;color:#222}"
         "h2{margin-top:32px}.row{display:flex;flex-wrap:wrap;gap:12px}.row figure{margin:0;width:200px}"
         ".row img{width:200px;border-radius:8px;box-shadow:0 1px 4px #0003}figcaption{font-size:12px;color:#555}"
         "pre{white-space:pre-wrap;background:#fff;padding:12px;border-radius:8px;max-width:760px}"
         "table{border-collapse:collapse;font-size:12px}td,th{border:1px solid #ccc;padding:3px 8px;text-align:left}"
         ".fail{color:#b00020;font-weight:600}</style>",
         "<h1>Squishy Merge — Google Play assets (%s)</h1>" % ("PASS" if not problems else "<span class=fail>FAIL</span>"),
         "<p>Real-game renders at 1080×1920 (V3 UI). Billing in code: <b>%s</b>.</p>" % ("ON" if manifest["billing_on"] else "OFF"),
         "<h2>Icon + feature graphic</h2><div class=row><figure><img src='graphics/icon_512.png' style='width:160px'>"
         "<figcaption>icon_512.png</figcaption></figure><figure style='width:520px'><img src='graphics/feature_1024x500.png' "
         "style='width:512px'><figcaption>feature_1024x500.png — candidate, owner approval needed</figcaption></figure></div>"]
    for page in manifest.get("legal", []):
        h.append("<p>Privacy policy preview: <a href='legal/%s'>%s</a> (not published yet)</p>" % (page, page))
    for loc, shots in manifest["screenshots"].items():
        h.append("<h2>Screenshots %s</h2><div class=row>" % loc)
        for s in shots:
            h.append("<figure><img src='%s'><figcaption>%s</figcaption></figure>" % (s["file"], html.escape(os.path.basename(s["file"]))))
        h.append("</div>")
    for loc in manifest["listings"]:
        h.append("<h2>Listing %s</h2>" % loc)
        for field in LIMITS:
            text = open(os.path.join(play, "listings", loc, field + ".txt"), encoding="utf-8").read().rstrip("\n")
            h.append("<h3>%s (%d/%d)</h3><pre>%s</pre>" % (field, len(text), LIMITS[field], html.escape(text)))
    h.append("<h2>Validation</h2><table><tr><th>item<th>value<th>result</tr>")
    for r in rows:
        h.append("<tr><td>%s<td>%s<td%s>%s</tr>" % (html.escape(r[0]), html.escape(r[1]), "" if r[2].startswith("OK") else " class=fail", html.escape(r[2])))
    h.append("</table>")
    open(os.path.join(play, "gallery.html"), "w", encoding="utf-8").write("\n".join(h))


if __name__ == "__main__":
    sys.exit(main())
