"""Geometry and glTF export for the buildings along Snowline 47.

Dimensions are metres. Plans use (right, towards the track, up). The conversion
to Blender coordinates happens once while adding a solid. In an imported GLB
the track is on the +Z side, height is Y and a straight wall spans X.
"""
from collections import defaultdict
from contextlib import contextmanager
from functools import cache
from math import cos, isfinite, pi, sin, tau
from pathlib import Path
import json
import struct
import sys

import bmesh
import bpy
from mathutils import Vector

# sRGB, roughness, metallic, emission. No lights or images in the exports.
FINISHES = {
    'Powder': ('f2fbff', .88, 0, 0),
    'Frost': ('bed9ea', .81, 0, 0),
    'Slate': ('3c4e60', .57, .11, 0),
    'Iron': ('263443', .52, .23, 0),
    'Walnut': ('5a3024', .64, 0, 0),
    'Larch': ('a45a31', .55, 0, 0),
    'Cedar': ('d68c49', .58, 0, 0),
    'Spruce': ('125956', .46, .06, 0),
    'Verdigris': ('39877d', .49, .24, 0),
    'Plaster': ('eddbb6', .78, 0, 0),
    'Ivory': ('fff1cf', .66, 0, 0),
    'Brick': ('a14d37', .8, 0, 0),
    'Stone': ('89848a', .86, 0, 0),
    'Amber': ('ffb358', .26, .08, .86),
    'Brass': ('eaa64e', .32, .48, 0),
    'Opal': ('ffe5ab', .26, .04, .98),
}


@cache
def paint(name):
    """Reuse the same datablocks so a batch and a single export have identical names."""
    value, roughness, metal, emission = FINISHES[name]

    def channel(i):
        s = int(value[i:i + 2], 16) / 255
        return s / 12.92 if s < .04045 else ((s + .055) / 1.055) ** 2.4

    col = channel(0), channel(2), channel(4), 1.
    mat = bpy.data.materials.new('Alpine_' + name)
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.diffuse_color = col
    bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Base Color'].default_value = col
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metal
    if emission:
        bsdf.inputs['Emission Color'].default_value = col
        bsdf.inputs['Emission Strength'].default_value = emission
    return mat


class Building:
    """Collect closed solids, then merge by finish for a static Godot asset."""

    def __init__(self, name, aliases=None):
        self.name = name
        self.aliases = aliases or {}
        self.parts = defaultdict(list)
        self.origin = (0, 0, 0)
        self.heading = 0

    def point(self, x, f, h):
        ox, of, oh = self.origin
        c, s = cos(self.heading), sin(self.heading)
        return ox + x * c + f * s, of - x * s + f * c, oh + h

    @contextmanager
    def at(self, x=0, f=0, h=0, turn=0):
        """A turn of 1 places the local facade on the right wall."""
        previous = self.origin, self.heading
        self.origin = self.point(x, f, h)
        self.heading += turn * pi / 2
        try:
            yield
        finally:
            self.origin, self.heading = previous

    def solid(self, finish, verts, faces):
        key = self.aliases.get(finish, finish)
        assert key in FINISHES
        coords = []
        for vertex in verts:
            x, f, h = self.point(*vertex)
            coords.append((x, -f, h))
        assert all(isfinite(q) for v in coords for q in v)
        self.parts[key].append((coords, faces))

    def loft(self, mat, rings):
        """A series of corresponding polygon rings, capped at both ends."""
        n = len(rings[0])
        assert n >= 3 and all(len(r) == n for r in rings)
        vertices = [v for ring in rings for v in ring]
        faces = [list(reversed(range(n))), list(range(len(vertices) - n, len(vertices)))]
        for row in range(len(rings) - 1):
            for i in range(n):
                a, b = row * n + i, row * n + (i + 1) % n
                faces.append((a, b, b + n, a + n))
        self.solid(mat, vertices, faces)

    def slab(self, mat, outline, delta):
        """Extrude a flat polygon in an arbitrary direction."""
        self.loft(mat, [outline, [(x + delta[0], f + delta[1], h + delta[2]) for x, f, h in outline]])

    def profile(self, mat, path, f0, f1):
        """A vertical profile, specified as (x, height) pairs."""
        self.loft(mat, [[(x, f, h) for x, h in path] for f in (f0, f1)])

    def box(self, mat, x, f, h, width, depth, height, cut=0):
        assert min(width, depth, height) > 0
        a, b = width / 2, depth / 2
        r = min(cut, a * .95, b * .95)
        ring = ([(-a + r, -b), (a - r, -b), (a, -b + r), (a, b - r),
                 (a - r, b), (-a + r, b), (-a, b - r), (-a, -b + r)]
                if r > 0 else [(-a, -b), (a, -b), (a, b), (-a, b)])
        self.loft(mat, [[(x + u, f + v, h + z) for u, v in ring]
                        for z in (-height / 2, height / 2)])

    def beam(self, mat, a, b, width, depth=None):
        """A square or rectangular timber spanning two points."""
        axis = (Vector(b) - Vector(a)).normalized()
        up = Vector((0, 0, 1)) if abs(axis.z) < .999 else Vector((0, 1, 0))
        side = axis.cross(up).normalized()
        tall = axis.cross(side)
        u = side * ((depth or width) * .5)
        v = tall * (width * .5)
        self.loft(mat, [[Vector(p) + offset for offset in (-u - v, u - v, u + v, -u + v)]
                        for p in (a, b)])

    def lathe(self, mat, x, f, levels, sides=12, offset=0):
        angles = [tau * i / sides + offset for i in range(sides)]
        self.loft(mat, [[(x + radius * cos(a), f + radius * sin(a), h) for a in angles]
                        for h, radius in levels])

    def disk(self, mat, x, f, h, r, depth, sides=20):
        circle = [(x + r * cos(i * tau / sides), h + r * sin(i * tau / sides))
                  for i in range(sides)]
        self.profile(mat, circle, f - depth / 2, f + depth / 2)

    def arc(self, mat, x, f, h, inner, outer, depth, steps=12, a=0, b=pi):
        rings = []
        for i in range(steps + 1):
            theta = a + (b - a) * i / steps
            rings.append([(x + r * cos(theta), f + y, h + r * sin(theta))
                          for r, y in ((inner, -depth / 2), (outer, -depth / 2),
                                       (outer, depth / 2), (inner, depth / 2))])
        self.loft(mat, rings)

    def assemble(self, scene):
        triangles = 0
        for finish, parts in sorted(self.parts.items()):
            vs, fs = [], []
            for coords, polygons in parts:
                fs.extend([[len(vs) + idx for idx in face] for face in polygons])
                vs.extend(coords)
            name = self.name.title() + '_' + finish
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata(vs, [], fs)
            assert not mesh.validate(), name
            geometry = bmesh.new()
            geometry.from_mesh(mesh)
            assert all(e.is_manifold for e in geometry.edges), name
            assert all(face.calc_area() > 1e-8 for face in geometry.faces), name
            bmesh.ops.recalc_face_normals(geometry, faces=list(geometry.faces))
            geometry.to_mesh(mesh)
            geometry.free()
            mesh.materials.append(paint(finish))
            mesh.update()
            mesh.calc_loop_triangles()
            triangles += len(mesh.loop_triangles)
            obj = bpy.data.objects.new(name, mesh)
            scene.collection.objects.link(obj)
            obj.select_set(True)
        return triangles

    def export(self, directory):
        assert bpy.app.background and not bpy.data.filepath and '--factory-startup' in sys.argv
        assert len(self.parts) <= 16
        scene = bpy.data.scenes.new(self.name.title())
        bpy.context.window.scene = scene
        triangle_count = self.assemble(scene)
        filename = directory / (self.name + '.glb')
        status = bpy.ops.export_scene.gltf(
            filepath=str(filename), export_format='GLB', use_selection=True,
            use_active_scene=True, check_existing=False, export_yup=True,
            export_animations=False, export_texcoords=False, export_normals=True,
            export_copyright='Snowline 47')
        assert 'FINISHED' in status
        return inspect(filename, len(self.parts), triangle_count)


def inspect(path: Path, surfaces: int, expected_triangles: int):
    """Check the written GLB, including buffers, indices, bounds and axes."""
    payload = path.read_bytes()
    assert len(payload) < 2_500_000
    assert struct.unpack_from('<4sII', payload) == (b'glTF', 2, len(payload))
    jsize, section = struct.unpack_from('<I4s', payload, 12)
    assert section == b'JSON'
    doc = json.loads(payload[20:20 + jsize])
    bsize, section = struct.unpack_from('<I4s', payload, 20 + jsize)
    assert section == b'BIN\0' and 28 + jsize + bsize == len(payload)
    assert doc['asset']['version'] == '2.0' and len(doc['scenes']) == 1
    assert len(doc['buffers']) == 1 and 'uri' not in doc['buffers'][0]
    assert not any(key in doc for key in ('textures', 'images', 'animations', 'cameras', 'skins'))
    assert len(doc['meshes']) == len(doc['materials']) == surfaces
    assert len(doc['nodes']) == len(doc['scenes'][0]['nodes']) == surfaces
    assert all(not {'matrix', 'translation', 'rotation', 'scale'}.intersection(node)
               for node in doc['nodes'])
    assert any('emissiveFactor' in m for m in doc['materials'])

    def values(index, fmt):
        accessor = doc['accessors'][index]
        view = doc['bufferViews'][accessor['bufferView']]
        n = struct.calcsize('<' + fmt)
        base = view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
        stride = view.get('byteStride', n)
        assert base + stride * (accessor['count'] - 1) + n <= bsize
        return [struct.unpack_from('<' + fmt, payload, 28 + jsize + base + i * stride)
                for i in range(accessor['count'])]

    points = []
    triangles = 0
    for item in doc['meshes']:
        assert len(item['primitives']) == 1
        primitive = item['primitives'][0]
        assert primitive.get('mode', 4) == 4
        attrs = primitive['attributes']
        assert 'NORMAL' in attrs and 'POSITION' in attrs
        pos = values(attrs['POSITION'], 'fff')
        normals = values(attrs['NORMAL'], 'fff')
        assert len(pos) == len(normals)
        assert all(.99 < sum(q * q for q in n) < 1.01 for n in normals)
        assert all(isfinite(q) for p in pos for q in p)
        idx = primitive['indices']
        fmt = {5121: 'B', 5123: 'H', 5125: 'I'}[doc['accessors'][idx]['componentType']]
        indices = values(idx, fmt)
        assert len(indices) % 3 == 0 and max(n for n, in indices) < len(pos)
        points.extend(pos)
        triangles += len(indices) // 3
    assert expected_triangles == triangles
    bounds = [(round(min(axis), 3), round(max(axis), 3)) for axis in zip(*points)]
    assert bounds[1][0] == -.4 and 3 < bounds[1][1] < 30
    foot = [p for p in points if abs(p[1] + .4) < .0001]
    footprint = [(round(min(axis), 3), round(max(axis), 3)) for axis in zip(*foot)]
    assert abs(sum(footprint[0])) < .001 and abs(sum(footprint[2])) < .001
    if path.stem == 'station':
        assert footprint[0] == (-5.5, 5.5) and footprint[2] == (-3, 3)
        assert 4.1 < bounds[2][1] <= 4.5 and triangles <= 15000
    result = dict(name=path.name, triangles=triangles, surfaces=surfaces,
                  bytes=len(payload), bounds=bounds, foundation=footprint)
    print('Checked', json.dumps(result), flush=True)
    return result
