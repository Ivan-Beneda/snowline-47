"""Make a separate HD recording project without changing the shipped defaults."""
from __future__ import annotations

import argparse
from pathlib import Path
from shutil import copyfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Game"
SKIP = {".godot", ".import", ".export", "export_credentials.cfg", "override.cfg"}


def prepare(width: int):
    dest = ROOT / "dist" / ("capture-%d" % width) / "Game"
    if dest.exists():
        raise FileExistsError("Choose a fresh build directory to preserve the preceding capture.")
    height = width * 9 // 16
    copied = 0
    for original in sorted(SOURCE.rglob("*")):
        relative = original.relative_to(SOURCE)
        if SKIP.intersection(relative.parts) or not original.is_file():
            continue
        target = dest / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        reference = original.read_bytes()
        if relative.as_posix() == "project.godot":
            for key, value in [(b"width=1320", width), (b"height=792", height)]:
                old = b"window/size/viewport_" + key
                if reference.count(old) != 1:
                    raise ValueError("Check project window defaults before recording.")
                reference = reference.replace(old, old.split(b"=")[0] + b"=%d" % value)
            target.write_bytes(reference)
        else:
            copyfile(original, target)
        if reference != target.read_bytes():
            raise IOError(relative)
        copied += 1
    print("Capture project", width, height, copied, "verified files")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--width", type=int, default=1920, choices=(1280, 1600, 1920))
    prepare(cli.parse_args().width)
