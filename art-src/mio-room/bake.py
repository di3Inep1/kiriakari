"""Export the bedroom TileSet, movable props and memory insert."""
from pathlib import Path

from PIL import Image, ImageFilter, ImageOps


SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[1] / "godot" / "content"
# Source scanlines register the desk and tucked stool to row 4 and the bed foot to row 5.
BANDS = [(0, 0), (337, 139), (697, 256), (832, 320), (1049, 448)]


def bake_room():
    room = Image.open(SOURCE / "room-master.png").convert("RGB")
    atlas = Image.new("RGB", (640, 448))
    for (top, dest), (bottom, end) in zip(BANDS, BANDS[1:]):
        band = room.crop((0, top, room.width, bottom))
        atlas.paste(band.resize((atlas.width, end - dest), Image.Resampling.LANCZOS), (0, dest))
    atlas = atlas.filter(ImageFilter.UnsharpMask(0.65, 42, 3))
    atlas.save(CONTENT / "mio-room-64.png", optimize=True)


def bake_props():
    sheet = Image.open(SOURCE / "props-master.png").convert("RGBA")
    for name, box, size in [
        ("satchel", (0, 0, 980, 1024), (82, 64)),
        ("phone", (980, 0, 1536, 1024), (16, 28)),
    ]:
        prop = sheet.crop(box)
        alpha = prop.getchannel("A").point(lambda value: value if value >= 8 else 0)
        prop.putalpha(alpha)
        prop = prop.crop(alpha.getbbox())
        prop.thumbnail(size, Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", size)
        canvas.paste(prop, ((size[0] - prop.width) // 2, (size[1] - prop.height) // 2))
        canvas.save(CONTENT / f"mio-room-{name}.png", optimize=True)


if __name__ == "__main__":
    bake_room()
    bake_props()
    with Image.open(SOURCE / "cord-master.png") as memory:
        frame = ImageOps.fit(memory, (1280, 720), method=Image.Resampling.LANCZOS)
        frame.save(CONTENT / "mio-room-cord.png", optimize=True)
