"""Pack the original transparent railway poses in NightTrain.Pose order."""
from pathlib import Path

from PIL import Image


HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "godot" / "content" / "train-passengers.png"
CELL = (80, 112)
SHEETS = (
    ("platform-master.png", 3, 2, (104, 103, 102, 84, 84, 102)),
    ("commuters-master.png", 4, 1, (104, 85, 72, 58)),
    ("developer-master.png", 1, 1, (85,)),
    ("commuter-gestures.png", 4, 2, (84, 84, 58, 85, 102, 102, 102, 104)),
    ("train-seated-cast.png", 5, 1, (84, 84, 84, 87, 87)),
    ("commuter-steps.png", 5, 2, (104, 103, 72, 102, 102) * 2),
)


def main():
    count = sum(len(heights) for _, _, _, heights in SHEETS)
    atlas = Image.new("RGBA", (CELL[0] * count, CELL[1]))
    frame = 0
    for name, columns, rows, heights in SHEETS:
        with Image.open(HERE / name) as source:
            for index, height in enumerate(heights):
                x, y = index % columns, index // columns
                pose = source.convert("RGBA").crop((
                    x * source.width // columns, y * source.height // rows,
                    (x + 1) * source.width // columns, (y + 1) * source.height // rows,
                ))
                # Clear the nearly transparent halo left by generation before resampling.
                alpha = pose.getchannel("A").point(lambda a: 0 if a < 24 else a)
                pose.putalpha(alpha)
                pose = pose.crop(alpha.getbbox())
                width = round(height * pose.width / pose.height)
                if width > CELL[0] - 4:
                    raise ValueError(f"{name} pose {index} does not fit its cell")
                pose = pose.resize((width, height), Image.Resampling.LANCZOS)
                atlas.alpha_composite(pose, (frame * CELL[0] + (CELL[0] - width) // 2, CELL[1] - height - 1))
                frame += 1
    atlas.save(OUT, optimize=True)


if __name__ == "__main__":
    main()
