"""Prepare the school case photographs. Pass the upstream Noto Sans SC font."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("font", type=Path)
    args = parser.parse_args()
    source = Path(__file__).resolve().parent
    out = source.parents[2] / "godot" / "content" / "investigation"
    docket = Image.open(source / "school-work-order-master.png").convert("RGBA")
    ink = Image.new("RGBA", docket.size)
    pen = ImageDraw.Draw(ink)
    face = ImageFont.truetype(str(args.font), 32)
    for y, line in [(293, "乙三　　放送室"), (388, "七月十二日　　試音"), (484, "廊下　二音　確認")]:
        pen.text((325, y), line, font=face, fill=(41, 53, 62, 205))
    ink = ink.rotate(3.7, Image.Resampling.BICUBIC, center=(325, 293))
    docket = Image.alpha_composite(docket, ink).convert("RGB")
    docket.crop((30, 70, 1065, 852)).save(out / "school-docket.webp", quality=89, method=6)
    docket.thumbnail((1280, 960), Image.Resampling.LANCZOS)
    docket.save(out / "school-docket-joined.webp", quality=89, method=6)
    console = Image.open(source / "broadcast-desk-master.png").convert("RGB")
    console.thumbnail((1280, 960), Image.Resampling.LANCZOS)
    console.save(out / "school-audio-desk.webp", quality=89, method=6)


if __name__ == "__main__":
    main()
