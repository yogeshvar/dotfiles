#!/usr/bin/env -S uv run --with pillow python
"""make-live-wallpaper — animated, seamlessly looping version of the Dracula Fuji wallpaper.

Same scene as make-wallpaper.py, with motion: stars twinkle, the sun's synthwave
stripes drift down, the reflection shimmers, and a shooting star crosses once per
loop. Renders frames with Pillow and pipes them to ffmpeg (HEVC, hardware encoded).

    wallpaper/make-live-wallpaper.py                      # 2880x1864, 12s @ 30fps
    wallpaper/make-live-wallpaper.py 1920 1242 out.mp4    # other sizes

Load the .mp4 into Wallspace (drag it into its window) or any video-wallpaper app.
"""
import math
import random
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W = int(sys.argv[1]) if len(sys.argv) > 2 else 2880
H = int(sys.argv[2]) if len(sys.argv) > 2 else 1864
OUT = Path(sys.argv[3] if len(sys.argv) > 3 else
           Path.home() / "Pictures/wallpapers/dracula-quiet-night-live.mp4")
FPS, SECONDS = 30, 12
FRAMES = FPS * SECONDS

D = {
    "deep": (25, 26, 33), "bg_alt": (33, 34, 44), "bg": (40, 42, 54), "line": (68, 71, 90),
    "comment": (98, 114, 164), "fg": (248, 248, 242), "purple": (189, 147, 249),
    "pink": (255, 121, 198), "red": (255, 85, 85), "cyan": (139, 233, 253),
}
MINCHO = "/System/Library/Fonts/ヒラギノ明朝 ProN.ttc"
random.seed(7)


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def s(v):
    return round(v * H / 1864)


horizon = int(H * 0.80)
sun_cx, sun_cy, sun_r = int(W * 0.56), int(H * 0.38), s(330)
peak_x, peak_y = int(W * 0.56), int(H * 0.43)
crater, base_y = s(70), int(H * 0.82)

# ─── static back layer: sky gradient + glow ───────────────────────────────────
back = Image.new("RGB", (W, H))
bd = ImageDraw.Draw(back)
for y in range(H):
    t = y / horizon
    if t < 0.55:
        c = lerp(D["deep"], D["bg"], t / 0.55)
    elif t <= 1:
        c = lerp(D["bg"], lerp(D["line"], D["purple"], 0.25), (t - 0.55) / 0.45)
    else:
        c = D["bg_alt"]
    bd.line([(0, y), (W, y)], fill=c)
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse([sun_cx - s(900), sun_cy - s(520), sun_cx + s(900), sun_cy + s(420)], fill=D["purple"] + (70,))
g.ellipse([sun_cx - s(460), sun_cy - s(300), sun_cx + s(460), sun_cy + s(260)], fill=D["pink"] + (60,))
glow = glow.filter(ImageFilter.GaussianBlur(s(160)))
back.paste(glow, (0, 0), glow)

# ─── static front layer: Fuji, snow, hills, water, kanji, seal ────────────────
front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
fd = ImageDraw.Draw(front)


def flank(x0, x1):
    return [(x0 + (x1 - x0) * i / 100, peak_y + (base_y - peak_y) * (1 - (1 - i / 100) ** 1.9)) for i in range(101)]


left, right = flank(peak_x - crater, peak_x - W * 0.46), flank(peak_x + crater, peak_x + W * 0.46)
mountain = [(peak_x - W * 0.46, H)] + left[::-1] + [(peak_x - crater, peak_y),
            (peak_x - crater // 3, peak_y + s(10)), (peak_x + crater // 3, peak_y + s(6)),
            (peak_x + crater, peak_y)] + right + [(peak_x + W * 0.46, H)]
fd.polygon(mountain, fill=D["bg_alt"] + (255,))

snow_line = peak_y + s(180)
cap = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(cap).polygon(mountain, fill=lerp(D["comment"], D["purple"], 0.25) + (200,))
mask = Image.new("L", (W, H), 0)
ragged = [(0, 0), (W, 0), (W, snow_line)]
for i in range(60, -1, -1):
    x = peak_x - W * 0.62 + (W * 1.24) * i / 60
    jag = s(random.choice([0, 20, 40, 55, 30, 10])) * (1 if i % 2 else -0.4)
    ragged.append((x, snow_line + jag - abs(x - peak_x) * 0.10))
ragged.append((0, snow_line))
ImageDraw.Draw(mask).polygon(ragged, fill=255)
cap.putalpha(Image.composite(cap.split()[3], Image.new("L", (W, H), 0), mask))
front.alpha_composite(cap)

hills = [(0, H)] + [(W * i / 40, int(H * 0.80) - s(70) * math.sin(i / 40 * math.pi * 2.3 + 0.6) - s(25) * math.sin(i * 1.7))
                    for i in range(41)] + [(W, H)]
fd.polygon(hills, fill=D["deep"] + (255,))
for y in range(int(H * 0.86), H):
    t = (y - H * 0.86) / (H * 0.14)
    fd.line([(0, y), (W, y)], fill=lerp(D["deep"], (18, 18, 24), t) + (255,))

font = ImageFont.truetype(MINCHO, s(120), index=0)
tx, ty = int(W * 0.90), int(H * 0.16)
for i, ch in enumerate("静かな夜"):
    fd.text((tx, ty + i * s(150)), ch, font=font, fill=D["purple"] + (150,), anchor="mm")
seal = s(96)
sx, sy = tx - seal // 2, ty + 4 * s(150) - s(30)
fd.rounded_rectangle([sx, sy, sx + seal, sy + seal], radius=s(10), fill=D["red"] + (215,))
fd.text((sx + seal // 2, sy + seal // 2), "夢", font=ImageFont.truetype(MINCHO, s(66), index=0),
        fill=D["fg"] + (235,), anchor="mm")

# ─── stars (positions fixed; brightness animated) ─────────────────────────────
stars = []
for _ in range(int(W * H / 9000)):
    stars.append((random.randrange(W), int(random.random() ** 1.6 * horizon * 0.85),
                  random.choice([1, 1, 1, 2, 2, 3]) * H / 1864, random.randint(60, 220),
                  random.choice([D["fg"], D["fg"], D["fg"], D["cyan"], D["purple"]]),
                  random.random(), random.choice([1, 1, 2, 3])))   # phase, twinkle speed (whole loops)


def frame(t):
    """t in [0, 1): one loop. Everything is periodic in t, so the loop is seamless."""
    img = back.copy()
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)

    for x, y, r, a, col, ph, k in stars:
        tw = 0.55 + 0.45 * math.sin(2 * math.pi * (k * t + ph))
        ld.ellipse([x - r, y - r, x + r, y + r], fill=col + (int(a * tw),))

    # shooting star, once per loop (t 0.30 → 0.36)
    if 0.30 <= t < 0.36:
        p = (t - 0.30) / 0.06
        x0, y0 = W * 0.18 + p * W * 0.22, H * 0.10 + p * H * 0.10
        for j in range(24):
            q = j / 24
            ld.line([(x0 - q * s(260), y0 - q * s(118)), (x0 - (q + 1 / 24) * s(260), y0 - (q + 1 / 24) * s(118))],
                    fill=D["fg"] + (int(230 * (1 - q) * math.sin(math.pi * p)),), width=max(1, s(3)))

    # sun with stripes drifting down: two stripe periods per loop
    period = s(34)
    shift = t * period * 2
    for y in range(sun_cy - sun_r, sun_cy + sun_r):
        dy = y - sun_cy
        half = math.sqrt(max(sun_r * sun_r - dy * dy, 0))
        tt = (y - (sun_cy - sun_r)) / (2 * sun_r)
        if tt > 0.5:
            k = (tt - 0.5) / 0.5
            if (y - sun_cy - shift) % period < s(4) + k * s(16):
                continue
        ld.line([(sun_cx - half, y), (sun_cx + half, y)], fill=lerp(D["pink"], D["purple"], tt) + (255,))

    img = img.convert("RGBA")
    img.alpha_composite(layer)
    img.alpha_composite(front)

    # shimmering reflection on the water
    rd = ImageDraw.Draw(img)
    for i in range(9):
        y = int(H * 0.885) + i * s(15)
        wob = 1 + 0.08 * math.sin(2 * math.pi * (t * 2 + i * 0.13))
        half = (sun_r * 0.8) * (1 - i / 10) * wob
        off = s(10) * math.sin(2 * math.pi * (t + i * 0.21))
        col = lerp(D["pink"], D["purple"], i / 9)
        alpha = (120 - i * 11) * (0.75 + 0.25 * math.sin(2 * math.pi * (t * 3 + i * 0.3)))
        rd.line([(sun_cx - half + off, y), (sun_cx + half + off, y)],
                fill=col + (int(alpha),), width=max(1, s(3)))
    return img.convert("RGB")


OUT.parent.mkdir(parents=True, exist_ok=True)
enc = subprocess.Popen(
    ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
     "-r", str(FPS), "-i", "-", "-c:v", "hevc_videotoolbox", "-b:v", "10M", "-tag:v", "hvc1",
     "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(OUT)],
    stdin=subprocess.PIPE)
for n in range(FRAMES):
    enc.stdin.write(frame(n / FRAMES).tobytes())
    if n % 60 == 0:
        print(f"frame {n}/{FRAMES}", file=sys.stderr, flush=True)
enc.stdin.close()
enc.wait()
print(OUT)
