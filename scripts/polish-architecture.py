# -*- coding: utf-8 -*-
"""Rebuild the subtitle band from clean neighbouring background, then typeset a real subtitle."""
import random, os
from PIL import Image, ImageDraw, ImageFont

SRC = r"C:\Users\Administrator\.dsh\dsh-imagegen\images\c9976f34-fa9f-4ede-a54f-62887e4d6e1f-1.png"
DST = r"E:\jrpg\docs\architecture.png"

img = Image.open(SRC).convert("RGB")
W, H = img.size
px = img.load()

def lum(x, y):
    r, g, b = px[x, y]
    return (r + g + b) / 3.0

Y0, Y1, X0, X1 = 150, 245, 300, 2300
rows = [y for y in range(Y0, Y1) if 3 < sum(1 for x in range(X0, X1, 2) if lum(x, y) > 55) < 400]
top, bot = min(rows), max(rows)
xs = [x for y in range(top, bot + 1) for x in range(X0, X1) if lum(x, y) > 55]
left, right = min(xs), max(xs)
ax0, ax1 = left - 30, right + 30
ay0, ay1 = top - 16, bot + 16
w, h = ax1 - ax0, ay1 - ay0
print("patch box:", (ax0, ay0, ax1, ay1), "size", (w, h))

# clean donor strip of identical height from empty background to the right
dx = ax1 + 60
donor = [[px[dx + i, ay0 + j] for i in range(w)] for j in range(h)]

# match tone against the untouched ring around the patch
ring = [lum(x, y) for x in range(ax0, ax1, 3) for y in (ay0 - 9, ay0 - 5, ay1 + 4, ay1 + 8)]
donor_mean = sum(lum(dx + i, ay0 + j) for i in range(w) for j in range(h)) / (w * h)
delta = sum(ring) / len(ring) - donor_mean
print("tone delta: %+.2f" % delta)

for x in range(ax0, ax1):
    fx = 1.0 if min(x - ax0, ax1 - 1 - x) >= 12 else min(x - ax0, ax1 - 1 - x) / 12.0
    for y in range(ay0, ay1):
        fy = 1.0 if min(y - ay0, ay1 - 1 - y) >= 9 else min(y - ay0, ay1 - 1 - y) / 9.0
        a = min(fx, fy)
        dr, dg, db = donor[y - ay0][x - ax0]
        v = (dr + dg + db) / 3.0 + delta
        r0, g0, b0 = px[x, y]
        px[x, y] = tuple(max(0, min(255, int(round(c0 * (1 - a) + (v + (c1 - (dr + dg + db) / 3.0)) * a)))) for c0, c1 in ((r0, dr), (g0, dg), (b0, db)))

text = "ZERO-DEPENDENCY CANVAS 2D   /   12 UMD MODULES   /   NODE 18+"
font = None
for path in (r"C:\Windows\Fonts\seguisb.ttf", r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf"):
    if os.path.exists(path):
        try:
            font = ImageFont.truetype(path, 19)
            break
        except Exception:
            pass
if font is None:
    font = ImageFont.load_default()

tracking = 5.2
widths = [font.getlength(ch) + tracking for ch in text]
total = sum(widths) - tracking
draw = ImageDraw.Draw(img)
x = (ax0 + ax1) / 2.0 - total / 2.0
for ch, wd in zip(text, widths):
    draw.text((x, (ay0 + ay1) / 2.0 - 1), ch, font=font, fill=(150, 158, 166), anchor="lm")
    x += wd

img.save(DST, optimize=True)
print("saved", DST, img.size)
