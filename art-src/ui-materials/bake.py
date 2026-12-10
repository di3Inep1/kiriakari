"""Export the two opaque ImageGen masters at in-game resolutions."""
from pathlib import Path

from PIL import Image

SOURCE = Path(__file__).resolve().parent
CONTENT = SOURCE.parents[1] / "godot" / "content"

for name, width in (("ink-washi", 1280), ("smoked-bronze", 192)):
    with Image.open(SOURCE / f"{name}-master.png") as master:
        height = round(master.height * width / master.width)
        texture = master.convert("RGB").resize((width, height), Image.Resampling.LANCZOS)
        texture.save(CONTENT / f"ui-{name}.webp", quality=93, method=6)
