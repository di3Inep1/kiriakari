"""Pack the school masters into the runtime 32/64 px map atlases."""

from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps


SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[1] / "godot" / "content"
RESAMPLE = Image.Resampling.LANCZOS


def cutout(master, box, size):
    sprite = master.crop(box)
    # The generator leaves a few almost-transparent pixels in some empty gutters.
    bounds = sprite.getchannel("A").point(lambda a: 255 if a > 25 else 0).getbbox()
    if bounds is None:
        raise ValueError(f"Empty sprite at {box}")
    return sprite.crop(bounds).resize(size, RESAMPLE)


def fittings(source, target, sizes):
    master = Image.open(SOURCE / source).convert("RGBA")
    atlas = Image.new("RGBA", (768, 480))
    for i, size in enumerate(sizes):
        x, y = i % 4, i // 4
        edges = [0, 384, 768, 1152, 1536]
        if source == "library-master.png" and y == 1:
            edges = [0, 384, 700, 1168, 1536]
        box = (edges[x], master.height * y // 3, edges[x + 1], master.height * (y + 1) // 3)
        atlas.paste(cutout(master, box, size), (x * 192, y * 160))
    atlas.save(CONTENT / target, optimize=True)


def frontages():
    master = Image.open(SOURCE / "facade-western-master.png").convert("RGBA")
    vestibule = Image.open(SOURCE / "entrance-views-master.png").convert("RGBA")
    inset = cutout(vestibule, (1024, 0, 1536, 1024), (122, 184))
    master.alpha_composite(ImageEnhance.Brightness(inset).enhance(.57), (708, 340))
    annex = Image.open(SOURCE / "wing-master.png").convert("RGBA")
    atlas = Image.new("RGBA", (960, 864))
    for box, origin, size in [
        ((0, 0, 1536, 550), (0, 0), (960, 312)),
        ((0, 570, 538, 1024), (0, 320), (310, 180)),
        ((539, 570, 937, 1024), (320, 320), (240, 180)),
        ((937, 570, 1536, 1024), (576, 320), (320, 120)),
    ]:
        atlas.paste(cutout(master, box, size), origin)
    # The older granite boundary marker predates the brick school gate.
    stone = Image.open(SOURCE / "facade-master.png").convert("RGBA")
    post = stone.crop((88, 740, 164, 967)).resize((43, 92), RESAMPLE)
    badge = stone.crop((268, 691, 304, 724)).resize((19, 17), RESAMPLE)
    post.alpha_composite(badge, (12, 25))
    atlas.paste(post, (904, 320))
    atlas.paste(cutout(annex, (0, 0, 1536, 667), (320, 320)), (0, 504))
    stonework = Image.open(SOURCE / "stone-and-cupboard-master.png").convert("RGBA")
    # Use the open channel between the two end caps to join the drain runs.
    atlas.paste(cutout(stonework, (319, 44, 450, 469), (16, 128)), (320, 504))
    atlas.paste(cutout(stonework, (768, 0, 1536, 512), (208, 86)), (344, 504))
    atlas.paste(cutout(stonework, (0, 512, 768, 1024), (240, 68)), (560, 504))
    bridge = Image.open(SOURCE / "bridge-abutment-master.png").convert("RGBA")
    atlas.paste(cutout(bridge, (0, 0, bridge.width, bridge.height), (320, 272)), (344, 592))
    granite = Image.open(CONTENT / "village-granite-stairs-64.png").convert("RGBA")
    # Extend the tread's flat top into the resting platform, with the same granite grain.
    atlas.paste(granite.crop((64, 0, 256, 34)).resize((192, 64), RESAMPLE), (688, 592))
    atlas.save(CONTENT / "school-frontages.png", optimize=True)


def school_details():
    # Each cell is bottom-centred. The school map places its foot in world pixels.
    atlas = Image.new("RGBA", (1536, 1344))

    def place(slot, sprite):
        atlas.paste(sprite, (slot % 6 * 256 + (256 - sprite.width) // 2,
                             (slot // 6 + 1) * 192 - sprite.height))

    lists = [
        ("yard-objects-master.png", 3, 2, [(104, 52), (88, 60), (64, 43), (25, 49), (41, 38), (18, 61)]),
        ("evidence-objects-master.png", 4, 3, [(47, 65), (47, 65), (44, 65), (65, 39),
            (91, 59), (35, 67), (40, 48), (60, 48), (39, 42), (39, 42), (90, 58), (35, 44)]),
    ]
    slot = 0
    for source, cols, rows, sizes in lists:
        master = Image.open(SOURCE / source).convert("RGBA")
        for i, (w, h) in enumerate(sizes):
            col, row = i % cols, i // cols
            box = (col*master.width//cols, row*master.height//rows,
                   (col+1)*master.width//cols, (row+1)*master.height//rows)
            sprite = cutout(master, box, (w*2, h*2))
            place(slot, sprite)
            if slot == 0:
                # Draw the seat in front of the tree, with its roots in the planter.
                place(30, sprite.crop((0, sprite.height//2, sprite.width, sprite.height)))
            if slot == 4:
                # Rotate the same leaf inward in plan; its left hinge stays on the pillar.
                narrow = sprite.resize((20, sprite.height), RESAMPLE)
                folded = Image.new("RGBA", (20, sprite.height + 32))
                for x in range(20):
                    folded.paste(narrow.crop((x, 0, x+1, narrow.height)), (x, 32-round(32*x/19)))
                place(21, folded)
            if slot == 6:
                light_wood = ImageEnhance.Brightness(sprite.convert("RGB")).enhance(1.22)
                light_wood.putalpha(sprite.getchannel("A"))
                place(22, light_wood)
            slot += 1
    annex = Image.open(SOURCE / "wing-master.png").convert("RGBA")
    for i, size in enumerate([(48, 22), (52, 34), (92, 104)]):
        place(18+i, cutout(annex, (i*512, 670, (i+1)*512, 1024), size))
    closed = Image.open(SOURCE / "stone-and-cupboard-master.png").convert("RGBA")
    place(23, cutout(closed, (768, 512, 1536, 1024), (174, 87)))
    corridor = Image.open(SOURCE / "corridor-and-drain-master.png").convert("RGBA")
    for i, (w, h) in enumerate([(44, 65), (44, 65), (62, 41), (16, 21), (17, 12), (35, 47)]):
        col, row = i % 3, i // 3
        edges = [0, 510, 966, 1536] if row == 0 else [0, 505, 1000, 1536]
        box = (edges[col], 512*row, edges[col+1], 512*(row+1))
        place(24+i, cutout(corridor, box, (w*2, h*2)))
    vestibule = Image.open(SOURCE / "entrance-views-master.png").convert("RGBA")
    for col in range(2):
        place(31+col, cutout(vestibule, (512*col, 0, 512*(col+1), 1024), (92, 136)))
    furnishings = Image.open(SOURCE / "room-furnishings-master.png").convert("RGBA")
    for i, (w, h) in enumerate([(54, 58), (37, 43), (26, 39), (72, 41), (48, 28), (36, 66)]):
        col, row = i % 3, i // 3
        place(33+i, cutout(furnishings, (512*col, 512*row, 512*(col+1), 512*(row+1)), (w*2, h*2)))
    library = Image.open(SOURCE / "library-light-and-fern-master.png").convert("RGBA")
    for i, (w, h) in enumerate([(15, 30), (27, 39)]):
        place(39+i, cutout(library, (library.width*i//2, 0, library.width*(i+1)//2, library.height), (w*2, h*2)))
    atlas.save(CONTENT / "school-details.png", optimize=True)


def surfaces():
    master = Image.open(SOURCE / "surfaces-master.png").convert("RGB")
    atlas = Image.new("RGBA", (768, 576))
    for y in range(2):
        for x in range(3):
            if (x, y) == (2, 1):
                continue  # The continuous yard and riverbank supply their own gravel.
            # Inset the swatches to exclude the neighbouring material's edge pixels.
            box = (x * 512 + 2, y * 512 + 2, (x + 1) * 512 - 2, (y + 1) * 512 - 2)
            patch = master.crop(box)
            size = (256, 128) if (x, y) == (0, 1) else (256, 256)
            atlas.paste(patch.resize(size, RESAMPLE), (256 * x, 256 * y))
    timber = master.crop((521, 62, 762, 123)).resize((64, 64), RESAMPLE)
    timber = ImageEnhance.Brightness(timber).enhance(.62)
    atlas.paste(timber, (0, 512))
    side = timber.transpose(Image.Transpose.ROTATE_90)
    atlas.paste(side, (64, 512))
    atlas.paste(ImageOps.mirror(side), (128, 512))
    atlas.save(CONTENT / "school-surfaces-64.png", optimize=True)


if __name__ == "__main__":
    fittings("fixtures-master.png", "school-fittings.png", [
        (160, 92), (140, 150), (88, 136), (88, 136), (96, 95), (96, 95),
        (96, 126), (144, 114), (182, 106), (128, 96), (158, 104), (68, 91)])
    fittings("library-master.png", "school-library-fittings.png", [
        (116, 120), (184, 100), (124, 148), (87, 100), (66, 144), (59, 140),
        (182, 82), (56, 114), (73, 128), (65, 105), (48, 132), (125, 105)])
    frontages()
    school_details()
    surfaces()
    with Image.open(SOURCE / "river-path-master.png") as master:
        master.resize((24 * 32, 16 * 32), RESAMPLE).save(CONTENT / "school-east-bank.png", optimize=True)
    with Image.open(SOURCE / "court-path-master.png") as master:
        master.resize((23 * 32, 16 * 32), RESAMPLE).save(CONTENT / "school-yard.png", optimize=True)
