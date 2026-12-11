"""Bake the linear railway and veranda sprites. Run with Python and Pillow."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

HERE = Path(__file__).resolve().parent
CONTENT = HERE.parents[1] / "godot" / "content"
LANCZOS = Image.Resampling.LANCZOS


def trimmed(name):
    image = Image.open(HERE / name).convert("RGBA")
    bounds = image.getchannel("A").point(lambda a: 255 if a > 32 else 0).getbbox()
    return image.crop(bounds)


def save(image, name):
    image.save(CONTENT / name, optimize=True)


def veranda():
    source = Image.open(HERE / "east-eaves-master.png").convert("RGBA")
    house = Image.new("RGBA", (512, 282))
    # Allocate one walkable tile of depth to the boards without stretching the facade.
    top = 0
    for start, end, height in [(43, 672, 184), (672, 746, 66), (746, 856, 32)]:
        band = source.crop((5, start, 1769, end)).resize((512, height), LANCZOS)
        house.paste(band, (0, top))
        top += height
    save(house, "east-eaves-veranda.png")


def hillside_view():
    master = Image.open(HERE / "station-woodland-ground.png").convert("RGB")
    field = ImageOps.fit(master, (27 * 32, 17 * 32), LANCZOS)
    # Register the painted gravel shoulders with rows 7..9 of the collision map.
    view = Image.new("RGB", field.size)
    for top, bottom, y, end_y in [(0, 212, 0, 224), (212, 302, 224, 320), (302, 544, 320, 544)]:
        strip = field.crop((0, top, field.width, bottom))
        view.paste(strip.resize((field.width, end_y - y), LANCZOS), (0, y))
    save(view, "station-slope-vista.png")
    trees = Image.open(HERE / "station-woodland-trees.png").convert("RGBA")
    crowns = Image.new("RGBA", (3 * 128, 144))
    column = trees.width // 3
    for i in range(3):
        crown = trees.crop((column * i, 0, column * (i + 1), trees.height))
        bounds = crown.getchannel("A").point(lambda alpha: 255 if alpha > 60 else 0).getbbox()
        crown = crown.crop(bounds)
        crown.thumbnail((126, 141), LANCZOS)
        crowns.alpha_composite(crown, (i * 128 + (128 - crown.width) // 2, 143 - crown.height))
    save(crowns, "station-slope-cedars.png")
    # Seen end-on on the upper flight, the iron posts keep their vertical silhouette.
    rail = Image.new("RGBA", (24, 300))
    pen = ImageDraw.Draw(rail)
    pen.line((13, 12, 13, 258), fill=(41, 34, 31), width=6)
    pen.line((11, 14, 11, 258), fill=(126, 108, 79), width=2)
    post = Image.open(CONTENT / "station-platform-fittings.png").crop((195, 327, 216, 392))
    for y in [0, 82, 164, 246]:
        rail.alpha_composite(post.resize((15, 48), LANCZOS), (5, y))
    save(rail, "station-slope-handrail.png")


def railway():
    shelter = trimmed("departure-shelter-master.png")
    shelter.thumbnail((832, 250), LANCZOS)
    save(shelter, "departure-shelter.png")
    coach_fittings()
    city_skyline()
    platform_tiles()


def coach_fittings():
    with Image.open(HERE / "coach-fixtures.png") as fixtures:
        for start, end, size, name in [(0, fixtures.width // 2, (320, 86), "train-facing-bench"),
                                        (fixtures.width // 2, fixtures.width, (96, 176), "train-gangway")]:
            prop = fixtures.crop((start, 0, end, fixtures.height)).convert("RGBA")
            alpha = prop.getchannel("A").point(lambda a: 0 if a < 32 else a)
            prop.putalpha(alpha)
            save(prop.crop(alpha.getbbox()).resize(size, LANCZOS), name + ".png")
    # Through the platform-side opening we see the opposite double doors.
    # This crop of the playable carriage includes the lamp, seat ends and aisle floor.
    with Image.open(CONTENT / "train-night-64.png") as carriage:
        vestibule = carriage.crop((456, 18, 696, 378)).convert("RGB")
        save(vestibule.resize((96, 144), LANCZOS), "train-vestibule.png")


def city_skyline():
    skyline = Image.open(HERE / "departure-skyline-master.png").convert("RGB")
    apartments = Image.open(HERE / "departure-apartments-master.png").convert("RGBA")
    # Grey holds the distant windows back. Black preserves nearer roofs and utility wires.
    mask = Image.open(HERE / "departure-skyline-mask.png").convert("L")
    for bounds, left, width in [((14, 160, 1140, 644), 400, 390),
                                ((1225, 160, 2158, 644), 1320, 324)]:
        block = apartments.crop(bounds)
        block.thumbnail((width, block.height), LANCZOS)
        top = 376 - block.height
        visible = mask.crop((left, top, left + block.width, 376))
        skyline.paste(block, (left, top), ImageChops.multiply(block.getchannel("A"), visible))
    # Frame the roofs and hills behind the original boundary fence. The 6:1 crop
    # scales uniformly to the map's width and is drawn at native size in Godot.
    view = skyline.crop((0, 79, 2172, 441))
    fence = skyline.crop((0, 608, 2172, 648))
    view.paste(fence, (0, view.height - fence.height))
    view.thumbnail((1152, 192), LANCZOS)
    save(view, "departure-skyline.png")


def platform_tiles():
    # One painted length supplies 18 columns of 64 px tiles. Row 0 is the near
    # lip and tactile band; rows 1–5 retain the continuous paving and its drains.
    master = Image.open(HERE / "departure-paving-master.png").convert("RGB")
    paving = master.crop((4, 0, 2164, 720)).resize((1152, 384), LANCZOS)
    red, green, blue = paving.split()
    paving = Image.merge("RGB", (red.point(lambda v: v * .93), green,
                                 blue.point(lambda v: v * 1.06)))
    atlas = Image.new("RGBA", (paving.width, 9 * 64))
    atlas.paste(paving, (0, 0))
    # The far lip faces the track too. Reorder the materials so highlights on
    # the raised studs still face the same light as those on the near platform.
    top = 6 * 64
    for start, end in [(60, 64), (19, 60), (0, 19)]:
        atlas.paste(paving.crop((0, start, paving.width, end)), (0, top))
        top += end - start
    track = Image.open(CONTENT / "station-platform-64.png").crop((768, 85, 1280, 213))
    atlas.paste(track.convert("RGB"), (0, 7 * 64))
    save(atlas, "departure-platform-64.png")


def lantern():
    master = Image.open(HERE / "veranda-lantern-master.png").convert("RGBA")
    bounds = (302, 105, 1180, 910)
    save(master.crop(bounds).resize((74, 68), LANCZOS), "veranda-folding-lantern.png")
    # The empty present-day porch keeps only the extinguished lantern.
    dark = master.copy()
    alpha = dark.getchannel("A").point(lambda a: max(0, min(255, (a - 190) * 5)))
    ImageDraw.Draw(alpha).polygon([(910, 0), (910, 713), (794, 800), (786, 910),
                                   (1536, 1024), (1536, 0)], fill=0)
    dark = ImageEnhance.Brightness(ImageEnhance.Color(dark.convert("RGB")).enhance(.14)).enhance(.44)
    dark.putalpha(alpha)
    save(dark.crop(bounds).resize((74, 68), LANCZOS), "veranda-unlit-lantern.png")

if __name__ == "__main__":
    veranda()
    hillside_view()
    railway()
    lantern()
