"""Audit the two licence texts and the files shipped in an installable ZIP.

With --rebuild, regenerate the procedural meshes in an empty directory using only the
generators in the repository. Requires Godot 4.7.2 and NumPy, like the original bake.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
# GPL from TARDIS XR, AGPL from MOG Server. Normalise checkout line endings.
TEXTS = {
    "LICENSE": "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986",
    "LICENSES/AGPL-3.0.txt": "8486a10c4393cee1c25392769ddd3b2d6c242d6ec7928e1414efff7dfb2f07ef",
}
PREFIX = "mods/xargon.christmas/"


def canonical(data):
    # Godot allocates random local material IDs for each resource save.
    return re.sub(rb'StandardMaterial3D_\w+', b'material', data.replace(b'\r\n', b'\n'))


def rebuild(pack, sources, models):  # sources: repository paths of the generators
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        (base / "tools").mkdir()
        (base / "models").mkdir()
        for source in sources:
            (base / source).write_bytes((ROOT / source).read_bytes())
        for script in ("firs", "build_models", "hanging"):
            subprocess.run([sys.executable, f"tools/{script}.py"], cwd=base, check=True)
        for group in ("firs", "hanging", "props"):
            subprocess.run(["godot", "--headless", "-s", "tools/bake.gd", "--", group],
                           cwd=base, check=True, timeout=60)
        generated = {p.relative_to(base).as_posix() for p in (base / "models").glob("*.tres")}
        if generated != models:
            raise SystemExit(f"Unmatched models: {generated ^ models}")
        for path in models:
            if canonical((base / path).read_bytes()) != canonical(pack.read(PREFIX + path)):
                raise SystemExit(f"Mesh differs from its generator: {path}")
        print(f"Verified the origin of {len(models)} mesh resources")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("--rebuild", action="store_true")
    args = parser.parse_args()
    for path, digest in TEXTS.items():
        if hashlib.sha256((ROOT / path).read_text(encoding="utf-8").encode()).hexdigest() != digest:
            raise SystemExit(f"Review licence change: {path}")
    with ZipFile(args.zip) as pack:
        names = {path.removeprefix(PREFIX) for path in pack.namelist()}
        credits = json.loads(pack.read(PREFIX + "CREDITS.json"))
        sources = set(credits["assets"]["generators"])
        if sources != {"tools/firs.py", "tools/build_models.py", "tools/hanging.py", "tools/bake.gd"}:
            raise SystemExit("Review generator list")
        if not credits["assets"].get("source", "").startswith("https://"):
            raise SystemExit("CREDITS.json has no link to the source")
        for path in sources:
            if not (ROOT / path).is_file():
                raise SystemExit(f"Missing generator in the repository: {path}")
        for path in {"LICENSE", "CREDITS.json"}:
            if pack.read(PREFIX + path) != (ROOT / path).read_bytes():
                raise SystemExit(f"Incorrect file in ZIP: {path}")
        if {path for path in names if path.startswith("tools/")}:
            raise SystemExit("Tooling must not be in the runtime ZIP")
        print("Verified licence texts, credits and a tool-free runtime ZIP")
        clips = {f"audio/{name}.tres" for name in
                 ("jingle_bells", "silent_night", "deck_the_halls", "we_wish_you", "o_christmas_tree")}
        if {path for path in names if path.startswith("audio/")} != clips:
            raise SystemExit("Unexpected opening melodies")
        for path in clips:
            if pack.read(PREFIX + path) != (ROOT / path).read_bytes():
                raise SystemExit(f"Unexpected audio in ZIP: {path}")
        adapted = set()
        for item in credits["assets"]["adaptations"]:
            if not (item["license"].startswith("CC-BY-4.0 ") and item["author"]
                    and item["source"] and item["changes"] and item["title"]):
                raise SystemExit("Incomplete CC BY attribution")
            for path, digest in item["outputs"].items():
                if hashlib.sha256(pack.read(PREFIX + path)).hexdigest() != digest:
                    raise SystemExit(f"Review adapted mesh: {path}")
                adapted.add(path)
        if adapted != {f"models/{name}.tres" for name in
                       ("stocking", "stocking_green", "santa", "bells", "fireplace")}:
            raise SystemExit("Unexpected adapted mesh list")
        if args.rebuild:
            rebuild(pack, sources, {n for n in names if n.startswith("models/")} - adapted)


if __name__ == "__main__":
    main()
