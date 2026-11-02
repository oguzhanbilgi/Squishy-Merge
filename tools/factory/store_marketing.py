"""Squishy Merge release factory -- framed marketing store screenshots (owner 2026-11-02).

Turns a real 1080x1920 game frame into a store screenshot: pink -> purple gradient with a soft dumpling / sparkle
pattern, a big rounded caption (Baloo 2 ExtraBold, white with a plum outline) on top, the frame inside a phone, and
the game's own dumplings cheering along the bottom. Only the game's own art and fonts are used; nothing is generated.

  python tools/factory/store_marketing.py --repo REPO --shot FRAME.png --caption "Text" --out OUT.png [--variant N]
"""
import argparse
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1080, 1920
TOP = (255, 190, 226)        # pastel pink
BOTTOM = (124, 82, 230)      # candy purple
INK = (59, 30, 90)           # plum outline / bezel
SCREEN_W = 744
SCREEN_X = (W - SCREEN_W) // 2
SCREEN_Y = 372
SCREEN_H = round(SCREEN_W * 16 / 9)
BEZEL = 18
RIM = 12
# per-shot dumpling line-ups along the bottom: (tier, height px, x centre, y bottom, mirrored)
LINEUPS = [
    [(8, 250, 120, 1955, False), (3, 120, 300, 1935, True), (5, 150, 965, 1945, True)],
    [(6, 220, 950, 1955, True), (2, 95, 785, 1935, False), (4, 140, 120, 1945, False)],
    [(7, 230, 125, 1955, False), (1, 90, 290, 1930, False), (8, 200, 960, 1950, True)],
    [(5, 190, 955, 1955, True), (3, 120, 790, 1935, False), (6, 180, 120, 1950, False)],
]


def font(repo, size):
    return ImageFont.truetype(os.path.join(repo, "assets/fonts/Baloo2-ExtraBold.ttf"), size)


def sprite(repo, tier):
    return Image.open(os.path.join(repo, "assets/visual/dumpling_tier%d.png" % tier)).convert("RGBA")


def sparkle(repo, size, rgb):
    src = Image.open(os.path.join(repo, "assets/visual/fx/fx_sparkle.png")).convert("RGBA").resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), rgb + (0,))
    out.putalpha(src.getchannel("A").point(lambda v: min(255, v * 255 // 223)))
    return out


def background(repo, seed):
    col = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / (H - 1)
        t = t * t * (3 - 2 * t)
        col.putpixel((0, y), tuple(round(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)))
    bg = col.resize((W, H)).convert("RGBA")
    # soft glow behind the caption
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse((-200, -420, W + 200, 520), fill=150)
    bg = Image.composite(Image.new("RGBA", (W, H), (255, 236, 248, 255)), bg, glow.filter(ImageFilter.GaussianBlur(120)))
    # staggered pattern: white dumpling silhouettes + sparkles, very faint (like the paw prints in cosy listings)
    pat = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rnd = random.Random(seed)
    sil = sprite(repo, 2)
    step_x, step_y = 180, 170
    for row in range(-1, H // step_y + 2):
        for col in range(-1, W // step_x + 2):
            x = col * step_x + (step_x // 2 if row % 2 else 0) + rnd.randint(-12, 12)
            y = row * step_y + rnd.randint(-10, 10)
            if (row + col) % 3 == 0:
                s = sparkle(repo, 54, (255, 255, 255))
                a = 150
            else:
                h = 64
                s = sil.resize((round(sil.width * h / sil.height), h)).rotate(rnd.uniform(-18, 18), expand=True,
                                                                             resample=Image.BICUBIC)
                a = 46
            white = Image.new("RGBA", s.size, (255, 255, 255, 0))
            white.putalpha(s.getchannel("A").point(lambda v: v * a // 255))
            pat.alpha_composite(white, (x - s.width // 2, y - s.height // 2))
    bg.alpha_composite(pat)
    return bg


def rounded_mask(size, r):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), r, fill=255)
    return m


def phone(bg, shot):
    x0, y0 = SCREEN_X - BEZEL - RIM, SCREEN_Y - BEZEL - RIM
    x1, y1 = SCREEN_X + SCREEN_W + BEZEL + RIM, SCREEN_Y + SCREEN_H + BEZEL + RIM
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x0 + 6, y0 + 26, x1 + 6, y1 + 26), 96, fill=(48, 20, 90, 120))
    bg.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(26)))
    d = ImageDraw.Draw(bg)
    d.rounded_rectangle((x0, y0, x1, y1), 96, fill=(255, 255, 255, 255))
    d.rounded_rectangle((x0 + RIM, y0 + RIM, x1 - RIM, y1 - RIM), 84, fill=INK + (255,))
    screen = shot.convert("RGBA").resize((SCREEN_W, SCREEN_H), Image.LANCZOS)
    bg.paste(screen, (SCREEN_X, SCREEN_Y), rounded_mask(screen.size, 64))
    # glass highlight on the top-left of the rim
    hl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle((x0 + 4, y0 + 4, x1 - 4, y1 - 4), 92, outline=(255, 255, 255, 140), width=3)
    bg.alpha_composite(hl)


def wrap(text, fnt, max_w, draw):
    words = text.split(" ")
    lines, cur = [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if draw.textlength(t, font=fnt) <= max_w or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = w
    lines.append(cur)
    return lines


def balanced(text, fnt, max_w, draw):
    """Two lines of similar width when the caption does not fit on one line."""
    if draw.textlength(text, font=fnt) <= max_w:
        return [text]
    words = text.split(" ")
    best = None
    for i in range(1, len(words)):
        a, b = " ".join(words[:i]), " ".join(words[i:])
        wa, wb = draw.textlength(a, font=fnt), draw.textlength(b, font=fnt)
        if max(wa, wb) <= max_w and (best is None or abs(wa - wb) < best[0]):
            best = (abs(wa - wb), [a, b])
    return best[1] if best else wrap(text, fnt, max_w, draw)


def caption(bg, repo, text):
    d = ImageDraw.Draw(bg)
    for size in range(112, 60, -4):
        fnt = font(repo, size)
        lines = balanced(text, fnt, 960, d)
        if len(lines) <= 2 and all(d.textlength(l, font=fnt) <= 960 for l in lines):
            break
    line_h = round(size * 1.02)
    block_h = line_h * len(lines)
    top = 190 - block_h // 2 - round(size * 0.12)
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    for i, l in enumerate(lines):
        sd.text((W // 2, top + i * line_h + 10), l, font=fnt, anchor="ma", fill=INK + (150,), stroke_width=12,
                stroke_fill=INK + (150,))
    bg.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(6)))
    for i, l in enumerate(lines):
        d.text((W // 2, top + i * line_h), l, font=fnt, anchor="ma", fill=(255, 255, 255), stroke_width=11,
               stroke_fill=INK)
    # two little sparkles beside the caption
    for (x, y, s, rgb) in ((70, top + 6, 86, (255, 226, 120)), (W - 74, top + block_h - 34, 70, (255, 255, 255)),
                           (W - 120, top - 6, 44, (255, 226, 120))):
        bg.alpha_composite(sparkle(repo, s, rgb), (x - s // 2, y - s // 2))


def mascots(bg, repo, variant):
    for tier, h, cx, bottom, mirror in LINEUPS[variant % len(LINEUPS)]:
        s = sprite(repo, tier)
        s = s.resize((round(s.width * h / s.height), h), Image.LANCZOS)
        if mirror:
            s = s.transpose(Image.FLIP_LEFT_RIGHT)
        sh = Image.new("RGBA", s.size, (48, 20, 90, 0))
        sh.putalpha(s.getchannel("A").point(lambda v: v * 90 // 255))
        layer = Image.new("RGBA", (W, H + 200), (0, 0, 0, 0))
        layer.alpha_composite(sh, (cx - s.width // 2 + 6, bottom - h + 14))
        layer = layer.filter(ImageFilter.GaussianBlur(8))
        layer.alpha_composite(s, (cx - s.width // 2, bottom - h))
        bg.alpha_composite(layer.crop((0, 0, W, H)))


def compose(repo, shot_path, text, out_path, variant=0):
    bg = background(repo, seed=variant * 7 + 3)
    caption(bg, repo, text)
    phone(bg, Image.open(shot_path))
    mascots(bg, repo, variant)
    bg.convert("RGB").save(out_path, optimize=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--shot", required=True)
    ap.add_argument("--caption", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--variant", type=int, default=0)
    a = ap.parse_args()
    compose(a.repo, a.shot, a.caption, a.out, a.variant)


if __name__ == "__main__":
    main()
