#!/usr/bin/env -S uv run --with pillow python
"""make-wallpaper — draw the Dracula "quiet night" wallpaper for this rice.

Night sky with stars, a pink→purple setting sun cut by synthwave stripes behind
Mt Fuji, and the vertical kanji 静かな夜 ("quiet night") with a red hanko seal.
Everything uses the Dracula palette (same as kitty, tmux, sketchybar, nvim).

    wallpaper/make-wallpaper.py                    # 2880x1864 → ~/Pictures/wallpapers/
    wallpaper/make-wallpaper.py 3456 2234 out.png  # other screen sizes
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W = int(sys.argv[1]) if len(sys.argv) > 2 else 2880
H = int(sys.argv[2]) if len(sys.argv) > 2 else 1864
OUT = Path(sys.argv[3] if len(sys.argv) > 3 else
           Path.home() / "Pictures/wallpapers/dracula-quiet-night.png")

D = {  # Dracula
    "deep": (25, 26, 33), "bg_alt": (33, 34, 44), "bg": (40, 42, 54), "line": (68, 71, 90),
    "comment": (98, 114, 164), "fg": (248, 248, 242), "purple": (189, 147, 249),
    "pink": (255, 121, 198), "red": (255, 85, 85), "cyan": (139, 233, 253),
}
MINCHO = "/System/Library/Fonts/ヒラギノ明朝 ProN.ttc"
random.seed(7)  # same stars every time


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def s(v):  # scale a 1864-high design value to this screen
    return round(v * H / 1864)


img = Image.new("RGB", (W, H))
px = ImageDraw.Draw(img)

# ─── sky: deep at the top, Dracula bg, then a violet haze near the horizon ────
horizon = int(H * 0.80)
for y in range(H):
    t = y / horizon
    if t < 0.55:
        c = lerp(D["deep"], D["bg"], t / 0.55)
    elif t <= 1:
        c = lerp(D["bg"], lerp(D["line"], D["purple"], 0.25), (t - 0.55) / 0.45)
    else:
        c = D["bg_alt"]
    px.line([(0, y), (W, y)], fill=c)

# soft purple + pink glow around where the sun sets
sun_cx, sun_cy, sun_r = int(W * 0.56), int(H * 0.38), s(330)
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse([sun_cx - s(900), sun_cy - s(520), sun_cx + s(900), sun_cy + s(420)], fill=D["purple"] + (70,))
g.ellipse([sun_cx - s(460), sun_cy - s(300), sun_cx + s(460), sun_cy + s(260)], fill=D["pink"] + (60,))
img.paste(glow.filter(ImageFilter.GaussianBlur(s(160))), (0, 0), glow.filter(ImageFilter.GaussianBlur(s(160))))

# ─── stars ────────────────────────────────────────────────────────────────────
stars = Image.new("RGBA", (W, H), (0, 0, 0, 0))
st = ImageDraw.Draw(stars)
for _ in range(int(W * H / 9000)):
    x, y = random.randrange(W), int(random.random() ** 1.6 * horizon * 0.85)
    r = random.choice([1, 1, 1, 2, 2, 3]) * H / 1864
    a = random.randint(60, 220)
    col = random.choice([D["fg"], D["fg"], D["fg"], D["cyan"], D["purple"]])
    st.ellipse([x - r, y - r, x + r, y + r], fill=col + (a,))
img.paste(stars, (0, 0), stars)

# ─── sun: pink → purple, cut by synthwave stripes in its lower half ───────────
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
    sd.line([(sun_cx - half, y), (sun_cx + half, y)], fill=lerp(D["pink"], D["purple"], t) + (255,))
img.paste(sun, (0, 0), sun)

# ─── Mt Fuji ──────────────────────────────────────────────────────────────────
peak_x, peak_y = int(W * 0.56), int(H * 0.43)
crater = s(70)
base_y = int(H * 0.82)   # below the hill line, so the foot never shows


def flank(x0, x1, side):
    """Concave mountain flank from the crater edge down to the base."""
    pts = []
    for i in range(0, 101):
        t = i / 100
        x = x0 + (x1 - x0) * t
        y = peak_y + (base_y - peak_y) * (1 - (1 - t) ** 1.9)
        pts.append((x, y))
    return pts if side == "l" else pts


left = flank(peak_x - crater, peak_x - W * 0.46, "l")
right = flank(peak_x + crater, peak_x + W * 0.46, "r")
mountain = [(peak_x - W * 0.46, H)] + left[::-1] + [(peak_x - crater, peak_y),
            (peak_x - crater // 3, peak_y + s(10)), (peak_x + crater // 3, peak_y + s(6)),
            (peak_x + crater, peak_y)] + right + [(peak_x + W * 0.46, H)]
px.polygon(mountain, fill=D["bg_alt"])

# snow cap with a ragged lower edge, slightly purple-lit
snow_line = peak_y + s(180)
cap = Image.new("RGBA", (W, H), (0, 0, 0, 0))
cd = ImageDraw.Draw(cap)
cd.polygon(mountain, fill=lerp(D["comment"], D["purple"], 0.25) + (200,))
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

# ─── foreground hills + still water ───────────────────────────────────────────
hills = [(0, H)]
for i in range(0, 41):
    x = W * i / 40
    hills.append((x, int(H * 0.80) - s(70) * math.sin(i / 40 * math.pi * 2.3 + 0.6) - s(25) * math.sin(i * 1.7)))
hills.append((W, H))
px.polygon(hills, fill=D["deep"])
for y in range(int(H * 0.86), H):
    t = (y - H * 0.86) / (H * 0.14)
    px.line([(0, y), (W, y)], fill=lerp(D["deep"], (18, 18, 24), t))
# reflection of the sun in the water
ref = Image.new("RGBA", (W, H), (0, 0, 0, 0))
rd = ImageDraw.Draw(ref)
for i in range(9):
    y = int(H * 0.885) + i * s(15)
    half = (sun_r * 0.8) * (1 - i / 10)
    rd.line([(sun_cx - half, y), (sun_cx + half, y)], fill=lerp(D["pink"], D["purple"], i / 9) + (120 - i * 11,), width=max(1, s(3)))
img.paste(ref, (0, 0), ref)

# ─── vertical kanji + hanko seal, top right ───────────────────────────────────
font = ImageFont.truetype(MINCHO, s(120), index=0)
text = "静かな夜"
tx, ty = int(W * 0.90), int(H * 0.16)
kanji = Image.new("RGBA", (W, H), (0, 0, 0, 0))
kd = ImageDraw.Draw(kanji)
for i, ch in enumerate(text):
    kd.text((tx, ty + i * s(150)), ch, font=font, fill=D["purple"] + (150,), anchor="mm")
img.paste(kanji, (0, 0), kanji)

seal = s(96)
sx, sy = tx - seal // 2, ty + len(text) * s(150) - s(30)
sl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
sld = ImageDraw.Draw(sl)
sld.rounded_rectangle([sx, sy, sx + seal, sy + seal], radius=s(10), fill=D["red"] + (215,))
sld.text((sx + seal // 2, sy + seal // 2), "夢", font=ImageFont.truetype(MINCHO, s(66), index=0),
         fill=D["fg"] + (235,), anchor="mm")
img.paste(sl, (0, 0), sl)

OUT.parent.mkdir(parents=True, exist_ok=True)
img.save(OUT, optimize=True)
print(OUT)
