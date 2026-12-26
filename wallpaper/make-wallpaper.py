#!/usr/bin/env -S uv run --with pillow python
"""make-wallpaper — draw the Dracula Mt Fuji wallpaper for this rice, at any time of day.

Sky, a synthwave-striped sun behind Mt Fuji, still water, and vertical kanji with a red
hanko seal. Four versions, all from the Dracula palette (same as kitty, tmux, sketchybar):

    night  静かな夜  the original "quiet night": stars, pink→purple setting sun
    dawn   静かな朝  peach horizon, pale low sun, the last few stars
    day    静かな昼  soft blue-violet sky, small high sun, white snow, no stars
    dusk   静かな夕  pink-orange horizon, orange sun, the first stars

    wallpaper/make-wallpaper.py                     # night, 2880x1864 → ~/Pictures/wallpapers/dracula-quiet-night.png
    wallpaper/make-wallpaper.py --time all          # all four → ~/Pictures/wallpapers/fuji-<time>.png
    wallpaper/make-wallpaper.py --time dawn         # one of them
    wallpaper/make-wallpaper.py 3456 2234 out.png   # other screen sizes (night)

Hammerspoon (hammerspoon/.hammerspoon/wallpaper.lua) shows the one that fits the clock.
"""
import math
import random
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

args = sys.argv[1:]
TIME = None
if "--time" in args:
    i = args.index("--time")
    TIME = args[i + 1] if i + 1 < len(args) else "all"
    del args[i:i + 2]

W = int(args[0]) if len(args) > 1 else 2880
H = int(args[1]) if len(args) > 1 else 1864
WALLS = Path.home() / "Pictures/wallpapers"

D = {  # Dracula
    "deep": (25, 26, 33), "bg_alt": (33, 34, 44), "bg": (40, 42, 54), "line": (68, 71, 90),
    "comment": (98, 114, 164), "fg": (248, 248, 242), "purple": (189, 147, 249),
    "pink": (255, 121, 198), "red": (255, 85, 85), "cyan": (139, 233, 253),
    "orange": (255, 184, 108), "yellow": (241, 250, 140),
}
MINCHO = "/System/Library/Fonts/ヒラギノ明朝 ProN.ttc"
if not Path(MINCHO).exists():   # Linux: whichever Japanese serif font is installed
    MINCHO = subprocess.run(["fc-match", "-f", "%{file}", "serif:lang=ja"], capture_output=True, text=True, check=True).stdout


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


THEMES = {
    "night": {
        "sky": (D["deep"], D["bg"], lerp(D["line"], D["purple"], 0.25)), "below": D["bg_alt"],
        "glow": ((D["purple"], 70), (D["pink"], 60)),
        "stars": 1.0, "sun_y": 0.38, "sun_r": 330, "sun": (D["pink"], D["purple"]),
        "mountain": D["bg_alt"], "snow": (lerp(D["comment"], D["purple"], 0.25), 200),
        "hills": D["deep"], "water": (D["deep"], (18, 18, 24)), "reflect": (D["pink"], D["purple"], 120),
        "kanji": "静かな夜", "kanji_col": (D["purple"], 150),
    },
    "dawn": {
        "sky": ((44, 42, 72), lerp(D["comment"], D["purple"], 0.35), lerp(D["orange"], D["pink"], 0.35)),
        "below": (52, 46, 66),
        "glow": ((D["orange"], 80), (D["pink"], 70)),
        "stars": 0.25, "sun_y": 0.44, "sun_r": 300, "sun": ((255, 226, 170), D["pink"]),
        "mountain": (54, 50, 76), "snow": (lerp(D["pink"], D["fg"], 0.55), 190),
        "hills": (32, 30, 46), "water": ((34, 32, 48), (22, 21, 30)), "reflect": (D["orange"], D["pink"], 110),
        "kanji": "静かな朝", "kanji_col": (D["pink"], 160),
    },
    "day": {
        "sky": ((70, 88, 150), lerp(D["comment"], D["cyan"], 0.35), lerp(D["purple"], D["fg"], 0.55)),
        "below": (78, 84, 118),
        "glow": ((D["cyan"], 45), (D["fg"], 55)),
        "stars": 0.0, "sun_y": 0.21, "sun_r": 220, "sun": ((255, 250, 225), D["yellow"]),
        "mountain": (70, 74, 112), "snow": (D["fg"], 235),
        "hills": (44, 48, 72), "water": ((52, 58, 88), (36, 40, 62)), "reflect": (D["fg"], D["cyan"], 70),
        "kanji": "静かな昼", "kanji_col": (D["bg"], 150),
    },
    "dusk": {
        "sky": ((34, 28, 52), (84, 58, 112), lerp(D["pink"], D["orange"], 0.45)), "below": (44, 34, 56),
        "glow": ((D["pink"], 80), (D["orange"], 70)),
        "stars": 0.4, "sun_y": 0.40, "sun_r": 330, "sun": (D["orange"], D["pink"]),
        "mountain": (40, 34, 54), "snow": (lerp(D["pink"], D["purple"], 0.4), 190),
        "hills": (26, 22, 34), "water": ((28, 24, 38), (18, 16, 26)), "reflect": (D["orange"], D["pink"], 120),
        "kanji": "静かな夕", "kanji_col": (D["pink"], 160),
    },
}


def s(v):  # scale a 1864-high design value to this screen
    return round(v * H / 1864)


def render(th, out):
    random.seed(7)               # same stars and snow line in every version
    twinkle = random.Random(3)   # separate stream, so fewer stars never shifts the snow line
    img = Image.new("RGB", (W, H))
    px = ImageDraw.Draw(img)

    # ─── sky: top colour, middle colour, then a haze near the horizon ────────
    top, mid, haze = th["sky"]
    horizon = int(H * 0.80)
    for y in range(H):
        t = y / horizon
        if t < 0.55:
            c = lerp(top, mid, t / 0.55)
        elif t <= 1:
            c = lerp(mid, haze, (t - 0.55) / 0.45)
        else:
            c = th["below"]
        px.line([(0, y), (W, y)], fill=c)

    # soft glow around the sun
    sun_cx, sun_cy, sun_r = int(W * 0.56), int(H * th["sun_y"]), s(th["sun_r"])
    (g1, a1), (g2, a2) = th["glow"]
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    g.ellipse([sun_cx - s(900), sun_cy - s(520), sun_cx + s(900), sun_cy + s(420)], fill=g1 + (a1,))
    g.ellipse([sun_cx - s(460), sun_cy - s(300), sun_cx + s(460), sun_cy + s(260)], fill=g2 + (a2,))
    blurred = glow.filter(ImageFilter.GaussianBlur(s(160)))
    img.paste(blurred, (0, 0), blurred)

    # ─── stars (always the same random draws; `stars` sets how many show) ─────
    stars = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    st = ImageDraw.Draw(stars)
    for _ in range(int(W * H / 9000)):
        x, y = random.randrange(W), int(random.random() ** 1.6 * horizon * 0.85)
        r = random.choice([1, 1, 1, 2, 2, 3]) * H / 1864
        a = random.randint(60, 220)
        col = random.choice([D["fg"], D["fg"], D["fg"], D["cyan"], D["purple"]])
        if th["stars"] >= 1 or twinkle.random() < th["stars"]:
            st.ellipse([x - r, y - r, x + r, y + r], fill=col + (a,))
    img.paste(stars, (0, 0), stars)

    # ─── sun, cut by synthwave stripes in its lower half ─────────────────────
    sun_top, sun_bottom = th["sun"]
    sun = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sun)
    for y in range(sun_cy - sun_r, sun_cy + sun_r):
        dy = y - sun_cy
        half = math.sqrt(max(sun_r * sun_r - dy * dy, 0))
        t = (y - (sun_cy - sun_r)) / (2 * sun_r)
        # stripes get thicker towards the bottom
        if t > 0.5:
            k = (t - 0.5) / 0.5
            period = s(34)
            gap = s(4) + k * s(16)
            if (y - sun_cy) % period < gap:
                continue
        sd.line([(sun_cx - half, y), (sun_cx + half, y)], fill=lerp(sun_top, sun_bottom, t) + (255,))
    img.paste(sun, (0, 0), sun)

    # ─── Mt Fuji ──────────────────────────────────────────────────────────────
    peak_x, peak_y = int(W * 0.56), int(H * 0.43)
    crater = s(70)
    base_y = int(H * 0.82)   # below the hill line, so the foot never shows

    def flank(x0, x1):
        """Concave mountain flank from the crater edge down to the base."""
        pts = []
        for i in range(0, 101):
            t = i / 100
            pts.append((x0 + (x1 - x0) * t, peak_y + (base_y - peak_y) * (1 - (1 - t) ** 1.9)))
        return pts

    left = flank(peak_x - crater, peak_x - W * 0.46)
    right = flank(peak_x + crater, peak_x + W * 0.46)
    mountain = [(peak_x - W * 0.46, H)] + left[::-1] + [(peak_x - crater, peak_y),
                (peak_x - crater // 3, peak_y + s(10)), (peak_x + crater // 3, peak_y + s(6)),
                (peak_x + crater, peak_y)] + right + [(peak_x + W * 0.46, H)]
    px.polygon(mountain, fill=th["mountain"])

    # snow cap with a ragged lower edge
    snow_col, snow_a = th["snow"]
    snow_line = peak_y + s(180)
    cap = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cap)
    cd.polygon(mountain, fill=snow_col + (snow_a,))
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    ragged = [(0, 0), (W, 0), (W, snow_line)]
    for i in range(60, -1, -1):
        x = peak_x - W * 0.62 + (W * 1.24) * i / 60
        jag = s(random.choice([0, 20, 40, 55, 30, 10])) * (1 if i % 2 else -0.4)
        ragged.append((x, snow_line + jag - abs(x - peak_x) * 0.10))
    ragged.append((0, snow_line))
    md.polygon(ragged, fill=255)
    img.paste(cap, (0, 0), Image.composite(cap.split()[3], Image.new("L", (W, H), 0), mask))

    # ─── foreground hills + still water ──────────────────────────────────────
    hills = [(0, H)]
    for i in range(0, 41):
        x = W * i / 40
        hills.append((x, int(H * 0.80) - s(70) * math.sin(i / 40 * math.pi * 2.3 + 0.6) - s(25) * math.sin(i * 1.7)))
    hills.append((W, H))
    px.polygon(hills, fill=th["hills"])
    w_top, w_bottom = th["water"]
    for y in range(int(H * 0.86), H):
        t = (y - H * 0.86) / (H * 0.14)
        px.line([(0, y), (W, y)], fill=lerp(w_top, w_bottom, t))
    # reflection of the sun in the water
    r1, r2, ra = th["reflect"]
    ref = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ref)
    for i in range(9):
        y = int(H * 0.885) + i * s(15)
        half = (sun_r * 0.8) * (1 - i / 10)
        rd.line([(sun_cx - half, y), (sun_cx + half, y)], fill=lerp(r1, r2, i / 9) + (max(0, ra - i * 11),),
                width=max(1, s(3)))
    img.paste(ref, (0, 0), ref)

    # ─── vertical kanji + hanko seal, top right ──────────────────────────────
    font = ImageFont.truetype(MINCHO, s(120), index=0)
    text = th["kanji"]
    k_col, k_a = th["kanji_col"]
    tx, ty = int(W * 0.90), int(H * 0.16)
    kanji = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    kd = ImageDraw.Draw(kanji)
    for i, ch in enumerate(text):
        kd.text((tx, ty + i * s(150)), ch, font=font, fill=k_col + (k_a,), anchor="mm")
    img.paste(kanji, (0, 0), kanji)

    seal = s(96)
    sx, sy = tx - seal // 2, ty + len(text) * s(150) - s(30)
    sl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sld = ImageDraw.Draw(sl)
    sld.rounded_rectangle([sx, sy, sx + seal, sy + seal], radius=s(10), fill=D["red"] + (215,))
    sld.text((sx + seal // 2, sy + seal // 2), "夢", font=ImageFont.truetype(MINCHO, s(66), index=0),
             fill=D["fg"] + (235,), anchor="mm")
    img.paste(sl, (0, 0), sl)

    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out, optimize=True)
    print(out)


if TIME is None:   # the original behaviour: the night picture, optionally at a given path
    render(THEMES["night"], Path(args[2]) if len(args) > 2 else WALLS / "dracula-quiet-night.png")
else:
    times = list(THEMES) if TIME == "all" else [TIME]
    for name in times:
        if name not in THEMES:
            sys.exit(f"unknown --time {name!r}: use {', '.join(THEMES)} or all")
        render(THEMES[name], Path(args[2]) if len(args) > 2 and len(times) == 1 else WALLS / f"fuji-{name}.png")
