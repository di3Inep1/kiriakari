"""Offline composite of the archive room: real maps.js placements + the game atlas at 48 px tiles.

This is not a game screenshot; the floor and walls are painted flat, everything else is the shipped art.
Run: python scripts/draw-archive-composite.py
"""
from PIL import Image, ImageDraw, ImageFont
import json
import sys
from subprocess import check_output

NODE = r"C:/Users/Administrator/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/node/bin/node.exe"
js = ("const M=require('./maps.js'),F=require('./furniture.js'),A=require('./interior-art.js');"
      "const m=M.maps.archive;console.log(JSON.stringify({w:m.w,h:m.h,props:m.props.map(p=>({k:p.kind,x:p.x,y:p.y})),cat:F.catalog,sp:A.sprites}))")
DATA = json.loads(check_output([NODE, "-e", js], cwd=r"E:/jrpg").decode())
ATLAS = Image.open(r"E:/jrpg/assets/interior-native-48.png").convert("RGBA")
TILE = 48
CAT, SP = DATA["cat"], DATA["sp"]
W, H = DATA["w"], DATA["h"]


OVERRIDE = {}
OUT = r"E:/jrpg/docs/archive-composite.png"
for arg in sys.argv[1:]:
    if arg.startswith('--override='):
        k, v = arg.split('=', 1)[1].split('::', 1)
        OVERRIDE[k] = v
    elif arg.startswith('--out='):
        OUT = arg.split('=', 1)[1]


def sprite(kind):
    if kind in OVERRIDE:
        return Image.open(OVERRIDE[kind]).convert('RGBA')
    f = SP.get(kind)
    d = CAT.get(kind)
    if not f or not d or not f[0]:
        return None
    fr = f[0]
    x, y = int(fr["col"] * 144), int(fr["row"] * 144)
    return ATLAS.crop((x, y, x + int(round(fr["w"] * TILE)), y + int(round(fr["h"] * TILE))))


im = Image.new("RGBA", (W * TILE, H * TILE), (126, 116, 100, 255))
d = ImageDraw.Draw(im)
# faint tatami-like grid so the floor reads as tiles rather than a void
for gx in range(1, W):
    d.line([(gx * TILE, 0), (gx * TILE, H * TILE)], fill=(120, 110, 95, 255))
for gy in range(1, H):
    d.line([(0, gy * TILE), (W * TILE, gy * TILE)], fill=(120, 110, 95, 255))
# walls: the room's border row and columns
d.rectangle([0, 0, W * TILE - 1, TILE - 1], fill=(84, 66, 50, 255))
d.rectangle([0, (H - 1) * TILE, W * TILE - 1, H * TILE - 1], fill=(84, 66, 50, 255))
d.rectangle([0, 0, TILE - 1, (H - 1) * TILE], fill=(92, 72, 54, 255))
d.rectangle([(W - 1) * TILE, 0, W * TILE - 1, (H - 1) * TILE], fill=(92, 72, 54, 255))

items = []
for p in DATA["props"]:
    d0 = CAT.get(p["k"])
    img = sprite(p["k"])
    if not img or not d0:
        continue
    items.append((p["y"] + d0.get("h", 1), img.height, p["x"], p["y"], d0.get("h", 1), d0.get("d", 1), img))
items.sort(key=lambda t: (t[0], -t[1]))
for depth, _, x, y, h, dep, img in items:
    im.paste(img, (x * TILE + (dep * TILE - img.width) // 2, (y + h) * TILE - img.height), img)

im = im.convert("RGB")
d = ImageDraw.Draw(im)


def font(size, bold=False):
    for p in ((r"C:\Windows\Fonts\msyhbd.ttc" if bold else r"C:\Windows\Fonts\msyh.ttc"), r"C:\Windows\Fonts\segoeui.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            pass
    return ImageFont.load_default()


band = Image.new("RGB", (im.width, 74), (38, 32, 26))
im.paste(band, (0, 0))
d.text((28, 14), "旧校书库 · 离线合成预览", font=font(28, True), fill=(246, 238, 220))
d.text((28, 48), "真实 maps.js 摆位 + 出厂图集，地板与墙为平涂；不是游戏截图。", font=font(16), fill=(206, 194, 172))
im.save(OUT)
print("ok", im.size, len(items), "props")
