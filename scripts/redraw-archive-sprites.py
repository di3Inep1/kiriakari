"""Rebuild art-src/archive-redraw.png: the reading chair and card catalogue used by the archive.

Two sources, one sheet:
  * art-src/archive-chair-seedream.jpg  -> frame 0, the chair front view (doubao-seedream-5.0-pro)
  * art-src/archive-redraw-src.png      -> frames 1 and 2, the card catalogue and the chair side view

Steps per object: key out the white field -> split by column occupancy (the sheet source only)
-> flatten the background onto the object's own average colour -> box-downsample to the final 1x
pixel size -> transfer the tone of the room's walnut (recordCabinet) -> quantise -> upscale
exactly 2x for the nearest-neighbour importer.

The 2x step matters: scripts/import-interior-art.cjs samples the source with floor((x+.5)*w/dw),
so a source at twice the drawn size downsamples to an exact 1:1 pickup at 48px tiles and to a
near-exact 2.8:1 pickup at 32px tiles. Anything else shimmers.

Run: python scripts/redraw-archive-sprites.py && node scripts/import-interior-art.cjs
"""
from PIL import Image
import colorsys
import statistics

SRC_SHEET = r"E:/jrpg/art-src/archive-redraw-src.png"
SRC_CHAIR = r"E:/jrpg/art-src/archive-chair-seedream.jpg"
SRC_CARD = r"E:/jrpg/art-src/archive-card-seedream.jpg"
OUT = r"E:/jrpg/art-src/archive-redraw.png"
# mean and standard deviation per channel of the room's recordCabinet sprite at 48px tiles
REF = [(104.0, 52.6), (73.5, 47.5), (54.9, 38.9)]
ZOOM, COLORS = 2, 18
# final 1x sizes in pixels at 48px tiles: chair front, card catalogue, chair side
SIZES = [(35, 54), (48, 68), (30, 54)]


def keyed(path, dark=232):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    alpha = Image.new("L", (w, h), 0)
    ap = alpha.load()
    for y in range(h):
        for x in range(w):
            m = min(px[x, y])
            ap[x, y] = 255 if m < dark else 0
    return im, alpha


def split_columns(im, alpha):
    w, h = im.size
    a = alpha.load()
    occ = [sum(1 for y in range(h) if a[x, y] > 40) for x in range(w)]
    runs, start = [], None
    for x, n in enumerate(occ):
        if n > 2 and start is None:
            start = x
        elif n <= 2 and start is not None:
            if x - start > 40:
                runs.append((start, x - 1))
            start = None
    if start is not None:
        runs.append((start, w - 1))
    parts = []
    for x0, x1 in runs:
        ys = [y for y in range(h) if any(a[x, y] > 40 for x in range(x0, x1 + 1))]
        parts.append((im.crop((x0, min(ys), x1 + 1, max(ys) + 1)), alpha.crop((x0, min(ys), x1 + 1, max(ys) + 1))))
    return parts


def stats(im, alpha):
    p = im.load()
    q = alpha.load()
    w, h = im.size
    vals = [[], [], []]
    for y in range(h):
        for x in range(w):
            if q[x, y] < 160:
                continue
            r, g, b = p[x, y]
            vals[0].append(r)
            vals[1].append(g)
            vals[2].append(b)
    return [(statistics.mean(v), statistics.pstdev(v) or 1.0) for v in vals]


def build(im, alpha, size):
    w, h = size
    p = im.load()
    q = alpha.load()
    iw, ih = im.size
    # flatten the background onto the object's own average colour so box filtering cannot bleach the rim
    sr = sg = sb = n = 0
    for y in range(ih):
        for x in range(iw):
            if q[x, y] >= 160:
                r, g, b = p[x, y]
                sr += r
                sg += g
                sb += b
                n += 1
    avg = (sr // max(1, n), sg // max(1, n), sb // max(1, n))
    flat = Image.new("RGB", (iw, ih), avg)
    fl = flat.load()
    for y in range(ih):
        for x in range(iw):
            if q[x, y] >= 160:
                fl[x, y] = p[x, y]
    small = flat.resize(size, Image.BOX)
    sm = alpha.resize(size, Image.BOX)
    cur = stats(small, sm)
    sp = small.load()
    mq = sm.load()
    out = Image.new("RGB", size, avg)
    op = out.load()
    for y in range(h):
        for x in range(w):
            if mq[x, y] < 160:
                continue
            rgb = []
            for c in range(3):
                m0, s0 = cur[c]
                m1, s1 = REF[c]
                rgb.append(max(0, min(255, (sp[x, y][c] - m0) * min(1.45, s1 / s0) + m1)))
            H, S, V = colorsys.rgb_to_hsv(*[c / 255 for c in rgb])
            if V > 0.55 and S < 0.5:  # brass labels: match the neighbours' gilt
                rgb = [int(c * 255) for c in colorsys.hsv_to_rgb(0.105, 0.52, min(1, V * 0.94))]
            op[x, y] = tuple(int(c) for c in rgb)
    qt = out.quantize(colors=COLORS, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    qp = qt.load()
    big = Image.new("RGBA", (w * ZOOM, h * ZOOM), (0, 0, 0, 0))
    bp = big.load()
    for y in range(h):
        for x in range(w):
            if mq[x, y] >= 160:
                c = (qp[x, y][0], qp[x, y][1], qp[x, y][2], 255)
                for dy in range(ZOOM):
                    for dx in range(ZOOM):
                        bp[x * ZOOM + dx, y * ZOOM + dy] = c
    return big


def main():
    sheet_im, sheet_a = keyed(SRC_SHEET, 236)
    parts = split_columns(sheet_im, sheet_a)
    if len(parts) < 4:
        raise SystemExit("expected four objects on the sheet source, found %d" % len(parts))
    chair_im, chair_a = keyed(SRC_CHAIR)
    chair_first = split_columns(chair_im, chair_a)[0]
    card_im, card_a = keyed(SRC_CARD)
    card_first = split_columns(card_im, card_a)[0]
    sprites = [build(chair_first[0], chair_first[1], SIZES[0])]
    sprites.append(build(card_first[0], card_first[1], SIZES[1]))
    sprites.append(build(parts[1][0], parts[1][1], SIZES[2]))
    rects, x = [], 0
    for s in sprites:
        rects.append({"x": x, "y": 0, "w": s.width + 8, "h": s.height + 8})
        x += s.width + 8
    sheet = Image.new("RGBA", (x, max(s.height for s in sprites) + 8), (0, 0, 0, 0))
    for s, r in zip(sprites, rects):
        sheet.paste(s, (r["x"] + 4, r["y"] + 4))  # frame() insets every rect by 4px
    sheet.save(OUT)
    print("wrote", OUT, sheet.size, rects)


main()
