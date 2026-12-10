"""Render the six-second silent corridor insert from the approved paintings."""
import shutil
import subprocess
from pathlib import Path

from PIL import Image


SOURCE = Path(__file__).resolve().parent
ART = SOURCE.parents[1]
OUT = ART.parent / "godot/content/investigation/school-door-echo.ogv"
SIZE = (768, 432)
FPS = 24


def frame(image, width, center):
    w = image.width * width
    h = w * SIZE[1] / SIZE[0]
    x = max(0, min(image.width - w, center[0] * image.width - w / 2))
    y = max(0, min(image.height - h, center[1] * image.height - h / 2))
    return image.resize(SIZE, Image.Resampling.BICUBIC, (x, y, x + w, y + h))


def main():
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        from imageio_ffmpeg import get_ffmpeg_exe
        ffmpeg = get_ffmpeg_exe()
    desk = Image.open(SOURCE / "broadcast-desk-master.png").convert("RGB")
    boards = Image.open(ART / "cg/cg-soma-deduction-raw.png").convert("RGB")
    hall = Image.open(ART / "cg/cg-corridor-speaker-raw.png").convert("RGB")
    cmd = [ffmpeg, "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "768x432",
           "-r", str(FPS), "-i", "pipe:0", "-an", "-c:v", "libtheora", "-q:v", "7",
           "-pix_fmt", "yuv420p", str(OUT)]
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        for index in range(6 * FPS):
            t = index / FPS
            if t < 1.9:
                image = frame(desk, .75 - .035 * t, (.49, .60))
            elif t < 3.65:
                image = frame(boards, .32, (.84, .38 + .035 * (t - 1.9)))
            else:
                image = frame(hall, min(1, .82 + .055 * (t - 3.65)), (.64, .45))
            encoder.stdin.write(image.tobytes())
        encoder.stdin.close()
        if encoder.wait() != 0:
            raise SystemExit("Could not render the broadcast-room insert")


if __name__ == "__main__":
    main()
