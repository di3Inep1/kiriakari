"""Cut the north-facing bend beside the southwest house from the existing alley materials."""

from pathlib import Path

import numpy as np
from PIL import Image


ART = Path(__file__).resolve().parent
CONTENT = ART.parents[1] / "godot" / "content"


def build():
    # Seven by five 64 px tiles. Coordinates below are in 32 px world units.
    y, x = np.mgrid[0:320, 0:448] / 2 + 0.25
    x += 288
    y += 608
    result = np.zeros((*x.shape, 4), dtype=np.uint8)

    def paint(material, u, v, opacity, light=1.0):
        pixels = np.asarray(material)
        h, w = pixels.shape[:2]
        color = pixels[np.floor(v * 2).astype(int) % h, np.floor(u * 2).astype(int) % w, :3]
        coverage = np.clip(opacity, 0, 1)
        old_alpha = result[:, :, 3] / 255 * (1 - coverage)
        alpha = coverage + old_alpha
        rgb = color * np.broadcast_to(light, x.shape)[:, :, None]
        result[:, :, :3] = (rgb * coverage[:, :, None] + result[:, :, :3] * old_alpha[:, :, None]) / np.maximum(alpha[:, :, None], .0001)
        result[:, :, 3] = np.rint(255 * alpha)

    # Carry the actual street slabs into the bend. The western end disappears
    # behind the existing house. The southern edge blends into the street.
    with Image.open(CONTENT / "village-south-landing-64.png") as landing:
        paving = landing.crop((190, 148, 862, 236)).convert("RGB")
    with Image.open(ART / "south-alley-wall.png") as master:
        facing = master.crop((50, 269, 2110, 480)).convert("RGB").resize((656, 62), Image.Resampling.LANCZOS)
        coping = master.crop((50, 269, 2110, 309)).convert("RGB").resize((680, 14), Image.Resampling.LANCZOS)
    with Image.open(ART / "south-bank-stone.png") as master:
        earth = master.convert("RGB").resize((468, 252), Image.Resampling.LANCZOS)

    toe = np.interp(y, [616, 643, 678, 702, 730, 742], [414, 423, 432, 439, 448, 448])
    back = np.interp(x, [298, 350, 383, 407, 425], [630, 624, 624, 628, 635])
    # The far stretch runs west behind the roof. Its visible strip ends in
    # foliage; a wall across the mouth here would read as a second blockage.
    left_edge = np.interp(y, [624, 651, 683], [301, 307, 353])
    west_fade = np.clip((x - left_edge) / 12, 0, 1)
    end = np.clip((751 - y) / 12, 0, 1)
    strip = np.clip((toe + 15 - x) / 3, 0, 1) * west_fade
    paint(paving, x - 223, y - 746, strip * end * np.clip(y - back, 0, 1),
          .98 - .25 * np.exp(-np.abs(x - toe) / 5) - .12 * np.exp(-np.abs(y - back) / 6))
    # A short rear wall marks the turn. The taller eastern return ends in an
    # exposed dressed-stone face beside the spot that gives way on the 16th.
    west = np.clip((toe - x + 1) / 2, 0, 1) * west_fade * np.clip((y - 608) / 6, 0, 1)
    paint(facing, x - 370, y - back + 18, west * (y >= back - 18) * (y < back), .85)
    paint(coping, x - 370, y - back + 20, west * (y >= back - 21) * (y < back - 16), .95)
    inner = x - toe
    ledge = np.clip((494 - x) / 26, 0, 1) * np.clip((y - 612) / 10, 0, 1)
    front = 734 - np.clip((x - 463) / 5, 0, 1) * 4
    # Texture coordinates run along the wall and down its face, including the
    # staggered mortar joints at the corner.
    top = (inner >= 14) * np.clip((front - 18 - y) / 3, 0, 1) * ledge
    paint(earth, x - 452, y - 651, top, .72)
    end_face = (inner >= 0) * (y >= front - 19) * (y < front) * ledge
    paint(facing, x - 375, y - front + 22, end_face, .86)
    side = (inner >= 0) * (inner < 15) * (y < front - inner * 1.3) * ledge
    paint(facing, y - 626, 32 - inner * 1.8, side, .76)
    along = (inner >= 12) * (inner < 18) * (y < front - 17) * ledge
    paint(coping, y - 626, inner - 12, along, .96)
    across = (inner >= 14) * (y >= front - 22) * (y < front - 17) * ledge
    paint(coping, x - 375, y - front + 23, across, .96)
    Image.fromarray(result).save(CONTENT / "village-south-corner-64.png", optimize=True)


if __name__ == "__main__":
    build()
