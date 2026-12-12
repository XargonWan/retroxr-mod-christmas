"""Encode the Classic tree captures from tests/render.gd -- clips with FFmpeg."""
from pathlib import Path
from subprocess import run
from zipfile import ZipFile
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "dist" / "video"
OUT.mkdir(exist_ok=True, parents=True)
FRAMES = Path("/tmp/xr-frames")
LABELS = [
    ("Combo", "Cambio automatico ogni 8 secondi"),
    ("Waves", "Onde luminose"),
    ("Sequential", "Accensione in sequenza"),
    ("Slo-glo", "Dissolvenza a gruppi"),
    ("Chase", "Luci a inseguimento"),
    ("Slow fade", "Dissolvenza simultanea"),
    ("Twinkle", "Scintillio"),
    ("Steady", "Luce fissa"),
]


def name(i):
    return f"{i+1:02d}-{LABELS[i][0].lower().replace(' ', '-')}.mp4"


def ffmpeg(*args):
    run(["ffmpeg", "-y", "-loglevel", "error", *args], check=True, cwd=OUT)


def encode(i):
    title, subtitle = LABELS[i]
    count = 240 if i == 0 else (1 if i == 7 else 120)
    assert all((FRAMES / f"{i}-{j:03}.png").exists() for j in range(count))
    inputs = ["-framerate", "20"]
    if i == 7:
        inputs += ["-loop", "1"]
    inputs += ["-i", str(FRAMES / f"{i}-%03d.png")]
    font = "/usr/share/fonts/truetype/noto/NotoSans"
    filters = [
        "pad=600:900:0:0:color=0x0C1321",
        "drawbox=x=28:y=821:w=3:h=58:color=0xF5C674:t=fill",
        f"drawtext=fontfile={font}-Bold.ttf:text='{title}':fontsize=28:fontcolor=white:x=51:y=819",
        f"drawtext=fontfile={font}-Regular.ttf:text='{subtitle}':fontsize=19:fontcolor=0xCED9E8:x=51:y=857",
        f"drawtext=fontfile={font}-Bold.ttf:text='0{i+1} / 08':fontsize=19:fontcolor=0xF5C674:x=w-tw-28:y=839",
    ]
    ffmpeg(*inputs, "-vf", ",".join(filters), "-frames:v", str(240 if i == 0 else 120),
           "-an", "-c:v", "libx264", "-threads", "2", "-pix_fmt", "yuv420p",
           "-crf", "15", "-preset", "fast", "-movflags", "+faststart", name(i))


def collect():
    names = [name(i) for i in range(8)]
    playlist = OUT / "clips.txt"
    playlist.write_text("".join(f"file '{n}'\n" for n in names))
    ffmpeg("-f", "concat", "-i", playlist.name, "-c", "copy", "-movflags", "+faststart",
           "Christmas-Decorations.mp4")
    with ZipFile(OUT.parent / "Christmas-Decorations-video.zip", "w") as archive:
        for n in names:
            archive.write(OUT / n, n)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        for arg in sys.argv[1:]:
            collect() if arg == "collect" else encode(int(arg))
    else:
        for mode in range(8):
            encode(mode)
        collect()
