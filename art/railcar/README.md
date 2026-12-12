# Line 47 · Electric railcar

[Editable Blender scene](line47.blend) · [Packed glTF model](../../Game/rolling_stock/line47.glb) · [Game view](../../docs/preview.webp)

A fictional electric mountain car in cherry enamel with cream window surrounds, brass trim, a pantograph, lit vestibules and snow on its roof. The body and sliding door groups are assembled from 609 solids. Grouping by finish and moving part leaves **25 meshes and 15,588 triangles**. Fifteen finishes distinguish enamel, wood, glass, running gear and lighting.

Blender uses +Y for travel and Z for height. In Godot, the car travels along −Z with Y up. The door names begin with `LeafA` or `LeafB`. The [runtime](../../Game/valley.gd) offsets them by 0.487 m in opposite directions.

## Rebuild

Run [line47.py](line47.py) from a fresh Blender background process in the repository root. The script checks the background and factory-startup flags, validates the meshes and compares the packed triangle and mesh counts. It exports the game model when run without optional arguments.

```sh
blender --background --factory-startup --disable-autoexec --threads 3 --python-exit-code 1 --python art/railcar/line47.py
```

An optional `-- --blend` also stages the model with an orthographic camera and three lights. An existing editable file is protected unless you explicitly add `--replace` after `--blend`. Run the exporter on a copy if you are preserving hand edits.

The studio exporter clears the backing buffers of Blender’s file-browser directories before saving. From the project root, `node --test tests/model.test.mjs` checks the decompressed scene and verifies the glTF asset. Tested with Blender 5.3.1 and Node 24.
