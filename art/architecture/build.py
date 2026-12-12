"""Build Snowline 47 scenery in a clean Blender background session.

From the repository root, for all buildings or optional stem names after --,
blender -b --factory-startup --disable-autoexec --threads 3 --python-exit-code 1 \
  -P art/architecture/build.py -- station hut
"""
from importlib import import_module
from pathlib import Path
import sys

import bpy


def main():
    if not (bpy.app.background and not bpy.data.filepath and '--factory-startup' in sys.argv):
        raise RuntimeError('Start a fresh background session using --factory-startup')
    source = Path(__file__).resolve().parent
    destination = source.parents[1] / 'Game' / 'architecture'
    if not destination.is_dir():
        raise FileNotFoundError(destination)
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(source))
    choices = {'station': 'station', 'hut': 'homes', 'chalet': 'homes',
               'tower': 'landmarks', 'observatory': 'landmarks'}
    requested = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    keys = requested or list(choices)
    if not all(name in choices for name in keys) or len(set(keys)) != len(keys):
        raise ValueError('Choose one or more unique building names')
    for name in keys:
        model = getattr(import_module(choices[name]), name)()
        assert name == model.name
        model.export(destination)


if __name__ == '__main__':
    main()
