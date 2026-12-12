"""Build the bundled UI font from the upstream Noto Sans SC variable font."""
import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Upstream NotoSansSC[wght].ttf")
    args = parser.parse_args()
    project = Path(__file__).resolve().parent.parent
    source_paths = [project / "project.godot", project / "content" / "world.json"]
    source_paths += sorted((project / "scripts").glob("*.gd"))
    sample = "".join(path.read_text(encoding="utf-8") for path in source_paths)
    characters = {ord(c) for c in sample if c.isprintable() or c == "\u3000"} | set(range(32, 127))
    # Engine-supplied license text contains accented author names and copyright
    # symbols. Those strings are available at runtime rather than in scripts.
    characters |= {code for code in range(0xA0, 0x100) if chr(code).isprintable()}

    with TTFont(args.source, recalcTimestamp=False) as original:
        missing = characters - original.getBestCmap().keys()
        if missing:
            raise SystemExit("Missing source glyphs: " + "".join(map(chr, sorted(missing))))
        font = instantiateVariableFont(original, {"wght": 420})
        options = subset.Options()
        options.recalc_bounds = True
        reducer = subset.Subsetter(options=options)
        reducer.populate(unicodes=characters)
        reducer.subset(font)

        names = font["name"]
        for name_id in (1, 2, 3, 4, 6, 16, 17):
            names.removeNames(nameID=name_id)
        for name_id, value in {
            1: "Kiriakari UI",
            2: "Regular",
            3: "KiriakariUI-Regular",
            4: "Kiriakari UI Regular",
            6: "KiriakariUI-Regular",
        }.items():
            names.setName(value, name_id, 3, 1, 0x409)

        output = project / "content" / "KiriakariUI.ttf"
        font.save(output)
    with TTFont(output) as result:
        assert characters <= result.getBestCmap().keys(), "Saved font lost glyphs"
    print(f"{len(characters)} glyph code points, {output.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
