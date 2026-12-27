"""Encode a silent 30-second gameplay film, a loop and gallery frames.

Inputs are the PNGs from tests/switch_reel.gd and tests/dispatch.gd.
Use a fresh destination with ffmpeg on PATH. The marker checks only catch
obvious mistakes. Review each image and the complete film before sharing.
"""

from pathlib import Path
import argparse
import hashlib
import subprocess


def run(*args):
    return subprocess.run(
        ['ffmpeg', '-v', 'error', '-nostdin', '-n', *map(str, args)],
        stdout=subprocess.PIPE,
        check=True,
    ).stdout


def inspect(path):
    body = path.read_bytes()
    assert 8_192 < len(body) < 18_000_000
    if path.suffix == '.webp':
        assert body[8:12] == b'WEBP' and b'EXIF' not in body and b'XMP ' not in body
    else:
        assert 0 < body.find(b'moov') < body.find(b'mdat')
        assert b'mp4a' not in body[:body.find(b'mdat')]
    assert b':/users/' not in body.lower() and b':\\users\\' not in body.lower()
    print(path.name, len(body), hashlib.sha256(body).hexdigest())


def encode(directory, dest, first, count, width):
    assert not dest.exists()
    run('-framerate', 30, '-start_number', first, '-i', directory / 'switch%04d.png',
        '-map_metadata', -1, '-an', '-frames:v', count,
        '-vf', f'scale={width}:-2:flags=lanczos:in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p',
        '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
        '-c:v', 'libx264', '-threads', 3, '-preset', 'fast', '-crf', 19 if width > 1100 else 21,
        '-maxrate', '3450k', '-bufsize', '4800k', '-g', 60, '-movflags', '+faststart', dest)
    inspect(dest)
    rows = run('-xerror', '-i', dest, '-map', '0:v:0', '-f', 'framemd5', '-')
    assert len([r for r in rows.splitlines() if not r.startswith(b'#')]) == count


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('frames', type=Path)
    cli.add_argument('screens', type=Path)
    cli.add_argument('output', type=Path)
    args = cli.parse_args()
    frames, screens, out = args.frames, args.screens, args.output
    assert all((frames / f'switch{i:04d}.png').is_file() for i in range(900))
    pictures = {
        'dolinky': frames / 'switch0052.png',
        'vyhybka': frames / 'switch0108.png',
        'pila': screens / 'bay0.png',
        'ela': screens / 'talk1.png',
        'mlyn': frames / 'switch0489.png',
        'viadukt': frames / 'switch0522.png',
        'most': screens / 'cross1.png',
        'balon': frames / 'switch0899.png',
    }
    assert all(file.is_file() for file in pictures.values())
    out.mkdir(exist_ok=False, parents=True)
    for name, file in pictures.items():
        dest = out / (name + '.webp')
        run('-i', file, '-map_metadata', -1, '-c:v', 'libwebp', '-quality', 93,
            '-compression_level', 6, '-frames:v', 1, dest)
        inspect(dest)
        run('-xerror', '-i', dest, '-f', 'null', '-')
    encode(frames, out / 'snowline-switch.mp4', 0, 900, 1600)
    encode(frames, out / 'snowline-switch-loop.mp4', 178, 225, 1024)


if __name__ == '__main__':
    main()
