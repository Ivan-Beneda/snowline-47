# Architecture along Snowline 47

These five original static buildings share a palette of varnished larch, dark spruce paint, pale plaster and copper. The entrance clock and waiting shelter face the railway. Exposed timber joints, window bars, roof snow, lamps and the observatory aperture are geometry. The GLBs contain no external images, lights, signs or platform. The models and Blender generators were made with AI assistance.

## Placement

One scene unit is one metre. In the exported files, X spans the facade, Y points up and **+Z faces the track**. Place the origin at ground level. The centres of the foundation bounds sit at X = 0 and Z = 0. Stone extends down to Y = −0.4 m to accommodate uneven ground. Roof overhangs, balconies and thresholds extend beyond the foundation.

| Asset | Foundation width × depth (m) | Top Y (m) | Front Z (m) | Triangles | Surfaces |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Station](../../Game/architecture/station.glb) | 11 × 6 | 10.623 | 4.456 | 10,644 | 16 |
| [Covered stop](../../Game/architecture/hut.glb) | 4.77 × 2.64 | 4.959 | 2.049 | 3,492 | 8 |
| [Chalet](../../Game/architecture/chalet.glb) | 6.812 × 5.414 | 8.559 | 4.027 | 4,792 | 10 |
| [Town hall and clock tower](../../Game/architecture/tower.glb) | 11.33 × 5.26 | 17.284 | 3.233 | 11,940 | 14 |
| [Observatory](../../Game/architecture/observatory.glb) | 11.28 × 5.94 | 10.611 | 3.831 | 11,592 | 13 |

Each finish uses a single merged surface per building. The window and lamp finishes include modest emission. In-game lighting, snow on the ground, collision and station names belong to the host scene.

## Rebuild

Run from the repository root in an isolated Blender background process. The script writes the requested files to [Game/architecture](../../Game/architecture). Running without a list builds every model.

```sh
blender --background --factory-startup --disable-autoexec --threads 3 --python-exit-code 1 --python art/architecture/build.py
```

To rebuild just the station and covered stop, append `-- station hut`. Other supported names are `chalet`, `tower` and `observatory`.

- [fabric.py](fabric.py) collects closed solids by finish, converts the axes, exports binary glTF and checks each file.
- [details.py](details.py) contains the pitched and clipped roofs, joinery, clocks, lamps and arches.
- [station.py](station.py) assembles the double gable, timber frieze, porch and benches.
- [homes.py](homes.py) builds the open waiting hut and balcony chalet.
- [landmarks.py](landmarks.py) builds the municipal arcade, clock tower and ribbed observatory dome.

The builder checks manifold edges, nonzero polygon areas, material counts, GLB headers, embedded buffers, index ranges, unit normals, bounds and triangle counts. The station also has explicit limits on its forward projection and geometry budget.

## Validation

On 12 December 2026, a fresh Blender 5.3.1 session reproduced the five GLBs byte for byte. [Khronos glTF Validator](https://github.com/KhronosGroup/glTF-Validator) 2.0.0-dev.3.10 reported zero errors and zero warnings for all five. Exporter versions can affect file layout. The visual review used reimported GLBs with an elevated view and a perspective camera 8 m from the centre line of the frontage at an eye height of 2.52 m.
