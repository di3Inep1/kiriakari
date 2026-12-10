"""Bake the Chapter 3 hall at 64 pixels per tile. Run with Python and Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter


SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[2] / "godot" / "content"
FILTER = Image.Resampling.LANCZOS


def pack_sprite(atlas, source, size, at):
    sprite = source.resize(size, FILTER)
    width, height = size
    shadow = Image.new("RGBA", size)
    ImageDraw.Draw(shadow).ellipse(
        (5, height - 11, width - 5, height - 2), fill=(37, 25, 27, 105)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(2))
    shadow.alpha_composite(sprite)
    atlas.paste(shadow, at)


def build():
    room = Image.open(SOURCE / "room-master.png")
    floor = Image.new("RGBA", (16 * 64, 11 * 64))
    shell = room.crop((46, 22, 1473, 994)).resize((960, 660), FILTER)
    floor.paste(shell, (32, 15))
    floor.save(CONTENT / "shrine-hall-interior-64.png")

    sheet = Image.open(SOURCE / "furniture-master.png").convert("RGBA")
    sheet.putalpha(sheet.getchannel("A").point(lambda a: 0 if a < 16 else a))
    closed = sheet.crop((74, 54, 586, 654))
    opened = closed.copy()
    # The second altar is registered 581 pixels to the right. Keep the mirror,
    # candles and legs pixel-identical as the sockets fill and the drawer opens.
    drawer_open = sheet.crop((655, 54, 1167, 654))
    for box in [(78, 366, 429, 446), (103, 475, 409, 597)]:
        opened.paste(drawer_open.crop(box), box[:2])
    for seal, left in [("moon", 101), ("mountain", 191), ("river", 278), ("boat", 367)]:
        stamp = Image.open(CONTENT / "investigation" / f"ch3-sigil-{seal}.png")
        face = stamp.crop((64, 111, 192, 228)).resize((44, 30), FILTER)
        opened.paste(ImageEnhance.Brightness(face).enhance(0.89), (left, 376))

    atlas = Image.new("RGBA", (264, 290))
    pack_sprite(atlas, closed, (128, 150), (0, 0))
    pack_sprite(atlas, opened, (128, 150), (136, 0))
    pack_sprite(atlas, sheet.crop((52, 811, 592, 1207)), (120, 88), (0, 160))
    pack_sprite(atlas, sheet.crop((696, 720, 1160, 1220)), (120, 130), (136, 160))
    atlas.save(CONTENT / "shrine-hall-furniture-64.png")


if __name__ == "__main__":
    build()
