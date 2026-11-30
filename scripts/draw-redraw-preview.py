"""Render docs/archive-redraw-preview.png: the redrawn chair and card catalogue at true size and 6x."""
from PIL import Image, ImageDraw, ImageFont
import json
from subprocess import check_output

NODE = r"C:/Users/Administrator/.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/node/bin/node.exe"
js = "const m=require('./interior-art.js');console.log(JSON.stringify({card:m.sprites.cardCatalogue[0],chair:m.sprites.readingChairNorth[0],side:m.sprites.readingChairSouth[0],shelf:m.sprites.libraryShelf[0],cab:m.sprites.recordCabinet[0],desk:m.sprites.libraryDesk[0]}))"
FR = json.loads(check_output([NODE, "-e", js], cwd=r"E:/jrpg").decode())
A48 = Image.open(r"E:/jrpg/assets/interior-native-48.png").convert("RGBA")
FLOOR = (126, 116, 100)


def crop(key):
    e = FR[key]
    x, y = int(e["col"] * 144), int(e["row"] * 144)
    return A48.crop((x, y, x + int(round(e["w"] * 48)), y + int(round(e["h"] * 48))))


def font(size, bold=False):
    for p in (r"C:\Windows\Fonts\seguisb.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            pass
    return ImageFont.load_default()


chair, card, side, shelf, cab, desk = (crop(k) for k in ("chair", "card", "side", "shelf", "cab", "desk"))
im = Image.new("RGB", (1400, 900), FLOOR)
d = ImageDraw.Draw(im)
d.text((52, 30), "ARCHIVE REDRAW  /  SEEDREAM 5.0 PRO CHAIR AND CARD CATALOGUE", font=font(25, True), fill=(248, 244, 230))
d.text((52, 66), "True size at 48 px tiles on the top row; 6x below, next to the room's existing furniture. Side view comes from the earlier sheet.", font=font(17), fill=(222, 212, 192))

y = 120
d.text((52, y - 26), "true size", font=font(15), fill=(196, 186, 166))
x = 60
for img, label in ((chair, "chair 45x54"), (card, "card 48x72"), (side, "side 45x54")):
    im.paste(img, (x, y), img)
    d.text((x, y + img.height + 8), label, font=font(14), fill=(232, 222, 202))
    x += img.width + 55
x += 30
for img, label in ((shelf, "shelf"), (cab, "record cabinet"), (desk, "desk")):
    im.paste(img, (x, y), img)
    d.text((x, y + img.height + 8), label, font=font(14), fill=(200, 190, 170))
    x += img.width + 55

y2, z = 380, 6
d.text((60, y2 - 26), "6x", font=font(15), fill=(232, 222, 202))
x = 60
for img in (chair, card, side):
    big = img.resize((img.width * z, img.height * z), Image.NEAREST)
    im.paste(big, (x, y2), big)
    x += big.width + 60
im.save(r"E:/jrpg/docs/archive-redraw-preview.png")
print("ok", chair.size, card.size, side.size)
