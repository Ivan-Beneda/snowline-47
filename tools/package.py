"""Adapt the standard single-thread Godot 4.7.2 export for a static host."""
from __future__ import annotations

import gzip
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile
from io import BytesIO
import argparse
from hashlib import sha256

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / 'dist'
WEB = DIST / 'www'


def verified(path: Path, content: bytes):
    if not path.exists() or path.read_bytes() != content:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
    if path.read_bytes() != content:
        raise IOError(path)
    print(path.name, len(content), sha256(content).hexdigest()[:14])


def make_web():
    export = ROOT / 'dist-web'
    shell = ROOT / 'web'
    library = (export / 'snowline.js').read_text(encoding='utf-8')
    old = 'return fetch(file).then(function (response) {'
    new = 'return window.snowResource(file).then(function (response) {'
    if library.count(old) != 1:
        raise ValueError('Check the loading API of this Web template.')
    verified(WEB / 'snowline.js', library.replace(old, new).encode())
    sizes = {}
    for original, packed in [('snowline.wasm', 'engine.bin'), ('snowline.pck', 'journey.bin')]:
        source = (export / original).read_bytes()
        if not source.startswith(b'\x00asm' if packed == 'engine.bin' else b'GDPC'):
            raise ValueError(original)
        sizes[original] = len(source)
        data = gzip.compress(source, compresslevel=8, mtime=0)
        if len(data) >= 25 * 1024**2 or gzip.decompress(data) != source:
            raise ValueError(packed)
        verified(WEB / packed, data)
    script = (shell / 'player.js').read_text(encoding='utf-8')
    if script.count('__SIZES__') != 1:
        raise ValueError('Unknown export sizes')
    verified(WEB / 'player.js', script.replace('__SIZES__', json.dumps(sizes)).encode())
    for name in ['index.html', 'shell.css', 'winter.webp']:
        verified(WEB / name, (shell / name).read_bytes())
    for name in ['snowline.audio.position.worklet.js', 'snowline.audio.worklet.js']:
        verified(WEB / name, (export / name).read_bytes())
    verified(WEB / 'THIRD-PARTY.txt', (DIST / 'THIRD-PARTY.txt').read_bytes())
    verified(WEB / 'icon.svg', (ROOT / 'Game' / 'icon.svg').read_bytes())
    verified(WEB / 'extended.woff2', (ROOT / 'Game' / 'type' / 'barlow-condensed-latin-ext-800-normal.woff2').read_bytes())
    verified(WEB / 'display.woff2', (ROOT / 'Game' / 'type' / 'barlow-condensed-latin-800-normal.woff2').read_bytes())


def make_windows():
    game = ROOT / 'dist-win'
    payload = {name: (game / name).read_bytes() for name in ['Snowline47.exe', 'Snowline47.pck']}
    if not payload['Snowline47.exe'].startswith(b'MZ') or not payload['Snowline47.pck'].startswith(b'GDPC'):
        raise ValueError('The desktop export is incomplete.')
    payload['THIRD-PARTY.txt'] = (DIST / 'THIRD-PARTY.txt').read_bytes()
    payload['START.txt'] = (ROOT / 'docs' / 'START.txt').read_bytes()
    f = BytesIO()
    with ZipFile(f, mode='w', compression=ZIP_DEFLATED, compresslevel=8) as z:
        for name, content in payload.items():
            z.writestr('Snowline-47/' + name, content)
    version = json.loads((ROOT / 'package.json').read_text(encoding='utf-8'))['version']
    settings = (ROOT / 'Game' / 'project.godot').read_text(encoding='utf-8')
    if f'config/version="{version}"' not in settings or version.encode() not in payload['START.txt']:
        raise ValueError('Check the game, package and start guide versions.')
    result = DIST / f'Snowline-47-Windows-{version}.zip'
    verified(result, f.getvalue())
    with ZipFile(result) as z:
        if z.testzip() or any(z.read('Snowline-47/' + k) != v for k, v in payload.items()):
            raise IOError('The packaged payload and export do not match.')
    digest = sha256(f.getvalue()).hexdigest()
    verified(result.with_suffix('.zip.sha256'), f'{digest}  {result.name}\n'.encode('ascii'))
    print('SHA256', digest)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('platform', choices=['web', 'windows', 'both'])
    target = cli.parse_args().platform
    if target in ('web', 'both'):
        make_web()
    if target in ('windows', 'both'):
        make_windows()
