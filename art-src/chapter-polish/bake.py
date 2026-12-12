"""Reproducible, spatially bounded art edits; never repaint the cast."""
import argparse
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[1] / 'godot' / 'content'


def broadcast_note():
    name = 'cg-broadcast-seal.png'
    # The accepted CG now depicts the map's cabinet console and wooden chair.
    # Copy the master verbatim so rebuilding cannot restore the old furniture.
    shutil.copyfile(SOURCE / 'broadcast-cabinet-master.png', CONTENT / name)
    print('Copied', name, 'from the accepted cabinet-console master')


def workshop():
    name = 'cg-nagi-saya-mio-lantern-workshop.png'
    original = Image.open(SOURCE / ('before-' + name)).convert('RGB')
    area = Image.new('L', original.size)
    # Follow the visible window around Saya's silhouette, not a rectangular
    # grade across her face or the warm stove-lit interior.
    ImageDraw.Draw(area).polygon([
        (0, 0), (716, 0), (716, 326), (626, 334), (626, 374),
        (594, 374), (586, 284), (564, 226), (516, 164), (454, 120),
        (385, 78), (342, 82), (289, 94), (264, 123), (243, 175),
        (225, 224), (200, 281), (166, 368), (0, 368),
    ], fill=255)
    area = area.filter(ImageFilter.GaussianBlur(2))
    for box in [(260, 195, 600, 750), (790, 35, 1190, 750), (1200, 80, 1672, 820), (0, 420, 1672, 941)]:
        ImageDraw.Draw(area).rectangle(box, fill=0)
    red, green, blue = original.split()
    # Reproduce the original ImageGen request mask. The accepted source is
    # already composited by the service, so this mask is not applied twice.
    cool = ImageChops.subtract(blue, red, 1, 40).point(
        lambda value: max(0, min(255, round((value - 20) * 8))))
    request_mask = ImageChops.multiply(area, cool)
    corrected = Image.open(SOURCE / 'codex-candidates' / 'workshop-night.png').convert('RGB')
    if corrected.size != original.size:
        raise ValueError('The accepted masked edit must retain the original CG dimensions')
    # ImageGen already merged the masked Codex edit. Keep an additional local
    # spatial guard so rebuilding never repaints a face or the warm interior.
    result = Image.composite(corrected, original, area)
    request_mask.save(SOURCE / 'workshop-night-mask.png', optimize=True)
    area.save(SOURCE / 'workshop-composite-guard.png', optimize=True)
    result.save(CONTENT / name, optimize=True)
    print('Baked', name, 'with protected cast and warm interior')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target', choices=['workshop', 'broadcast', 'all'])
    args = parser.parse_args()
    if args.target in ['workshop', 'all']:
        workshop()

    if args.target in ['broadcast', 'all']:
        broadcast_note()


if __name__ == '__main__':
    main()
