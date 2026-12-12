"""Snowline 47 | Builder for the original electric railcar.

Run from the root with a clean background Blender. The travel axis is Blender
+Y, so a glTF import looks down -Z in Godot. One scene unit is one metre.
"""

from collections import defaultdict
from math import cos, sin, tau
from pathlib import Path
import json
import struct
import sys

import bmesh
import bpy
from mathutils import Vector

# sRGB paint, roughness, metalness, emission.
LIVERY = {
    'Cherry': ('c52e32', .37, .1, 0),
    'Oxide': ('6d192b', .53, .10, 0),
    'Cream': ('ffdda0', .44, .08, 0),
    'Lining': ('f9be51', .24, .52, 0),
    'Enamel': ('192637', .42, .20, 0),
    'Weathered': ('445469', .52, .43, 0),
    'Brass': ('e89745', .27, .61, 0),
    'Snow': ('cee3f1', .85, .01, 0),
    'Window': ('ffb358', .26, .08, .95),
    'Sky': ('27516d', .20, .32, .12),
    'Toplight': ('ffe19b', .21, 0, 1.05),
    'Timber': ('88402c', .66, 0, .04),
    'Lamp': ('fff0bc', .21, 0, 2),
    'RedLamp': ('ff5a36', .21, 0, 1.48),
    'Snowlight': ('f8fcff', .80, 0, 0),
}

def colour(code):
    def val(i):
        s = int(code[i:i+2], 16) / 255
        return s / 12.92 if s <= .04045 else ((s + .055) / 1.055) ** 2.4
    return (val(0), val(2), val(4), 1.0)

def finish(name):
    col, rough, metallic, emission = LIVERY[name]
    mat = bpy.data.materials.new(name)
    if mat.node_tree is None:
        mat.use_nodes = True
    mat.diffuse_color = colour(col)
    shader = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value = mat.diffuse_color
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Metallic'].default_value = metallic
    if emission:
        shader.inputs['Emission Color'].default_value = mat.diffuse_color
        shader.inputs['Emission Strength'].default_value = emission
    return mat

class Shop:
    """Compress individual solids by surface and moving group before export."""
    def __init__(self):
        self.parts = defaultdict(list)

    def extrusion(self, colour, rings, group='Cabin'):
        n = len(rings[0])
        assert n >= 3 and all(len(r) == n for r in rings)
        vertices = [v for ring in rings for v in ring]
        faces = [list(range(n-1, -1, -1)), list(range(len(vertices)-n, len(vertices)))]
        for row in range(len(rings)-1):
            for m in range(n):
                a, b = row*n+m, row*n+(m+1)%n
                faces.append([a, b, b+n, a+n])
        self.parts[group, colour].append((vertices, faces))

    def deck(self, colour, pos, size, r=0, group='Cabin'):
        x,y,z = pos
        a,b,c = (s*.5 for s in size)
        r = min(r, a*.94, b*.94)
        if r:
            points = [(-a+r,-b), (a-r,-b), (a,-b+r), (a,b-r),
                      (a-r,b), (-a+r,b), (-a,b-r), (-a,-b+r)]
        else:
            points = [(-a,-b), (a,-b), (a,b), (-a,b)]
        self.extrusion(colour, [[(x+u,y+v,z+t) for u,v in points] for t in (-c,c)],group)

    def pipe(self, colour, a, b, r, count=8, group='Cabin'):
        axis = (Vector(b)-Vector(a)).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        self.extrusion(colour, [[Vector(p)+r*(u*cos(tau*i/count)+v*sin(tau*i/count))
                         for i in range(count)] for p in (a,b)], group)

    def plate(self, colour, centre, normal, width, height, depth, cut=.018, group='Cabin'):
        # Chamfered upright slab, for doors, glass and inset panels.
        x,y,z = centre
        w,h = width*.5,height*.5
        r = min(cut,w*.91,h*.91)
        ring = [(-w+r,-h), (w-r,-h), (w,-h+r), (w,h-r), (w-r,h),
                (-w+r,h), (-w,h-r), (-w,-h+r)]
        def oriented(u,v,d):
            return (x+d,y+u,z+v) if normal=='x' else (x+u,y+d,z+v)
        self.extrusion(colour, [[oriented(u,v,d) for u,v in ring] for d in (-depth*.5,depth*.5)],group)

    def assemble(self, scene):
        mats = {name:finish(name) for name in LIVERY}
        for (group,name), parts in self.parts.items():
            vertices, faces = [], []
            for v, f in parts:
                faces.extend([[len(vertices)+i for i in ring] for ring in f])
                vertices.extend(v)
            mesh = bpy.data.meshes.new(group+'_'+name)
            mesh.from_pydata(vertices,[],faces)
            assert not mesh.validate(), (group,name)
            clean = bmesh.new()
            clean.from_mesh(mesh)
            assert all(e.is_manifold for e in clean.edges)
            bmesh.ops.recalc_face_normals(clean, faces=list(clean.faces))
            clean.to_mesh(mesh)
            clean.free()
            mesh.materials.append(mats[name])
            mesh.update()
            mesh.calc_loop_triangles()
            obj = bpy.data.objects.new(group+'_'+name, mesh)
            scene.collection.objects.link(obj)
            yield obj

def bogies(w):
    # Recessed bogies with visible axle boxes, leaf springs and sand boxes.
    w.deck('Enamel',(0,0,.775),(2.34,10.8,.26),.22)
    for p in (-1,1):
        cy = 3.42*p
        w.deck('Enamel',(0,cy,.48),(1.54,2.4,.29),.13)
        for t in (-1,1):
            y = cy+.875*t
            w.pipe('Weathered',(-1.06,y,.338),(1.06,y,.338),.081)
            for s in (-1,1):
                w.pipe('Enamel',(.61*s,y,.338),(.83*s,y,.338),.34,16)
                w.pipe('Weathered',(.815*s,y,.338),(.875*s,y,.338),.279,16)
                w.pipe('Enamel',(.87*s,y,.338),(.886*s,y,.338),.202,12)
                w.deck('Weathered',(s*1.013,y,.42),(.18,.32,.28),.035)
                w.pipe('Enamel',(s*1.10,y,.406),(s*1.127,y,.406),.088)
        for s in (-1,1):
            w.deck('Weathered',(s*.985,cy,.549),(.128,2.36,.15),.025)
            for i in range(3):
                w.deck('Weathered',(s*1.035,cy,.32+.045*i),(.11,.79+.21*i,.036))
            for t in (-1,1):
                w.pipe('Enamel',(s*1.06,cy+t*.27,.26),(s*1.06,cy+t*.27,.58),.059)
        w.deck('Weathered',(0,5.165*p,.47),(2.25,.25,.23),.10)
        w.deck('Enamel',(0,5.48*p,.53),(.47,.47,.235),.045)
        w.deck('Weathered',(0,5.74*p,.535),(.34,.18,.17),.029)
        for i in range(-4,5):
            w.pipe('Weathered',(i*.23,5.22*p,.42),(i*.245,5.46*p,.16),.026,6)
        w.deck('Oxide',(0,5.48*p,.15),(2.2,.10,.118),.038)
        w.deck('Enamel',(0,1.08*p,.46),(1.75,1.68,.46),.08)
        for i in range(6):
            w.deck('Weathered',(0,p*(.43+.235*i),.46),(1.824,.064,.48))
        w.pipe('Weathered',(p*1.07,-1.47,.52),(p*1.07,1.47,.52),.121,10)
        for y in (-1.25,1.25):
            w.pipe('Enamel',(p*1.07,y,.52),(p*1.07,y+.069,.52),.14,10)

def number(w,s):
    # A two-digit route display on each cab, composed from a custom numeric grid.
    w.plate('Lining',(0,5.485*s,2.915),'y',.86,.365,.105,.055)
    w.plate('Enamel',(0,5.542*s,2.915),'y',.811,.323,.016,.045)
    for row,line in enumerate(('1010111','1010001','1110010','0010010','0010010')):
        for i,dot in enumerate(line):
            if dot=='1':
                w.deck('Toplight',((3-i)*.067*s,5.56*s,3.015-row*.05),(.058,.025,.048))

def front(w,s):
    # Tall inset windshield and low chromed skirting.
    for t in (-1,1):
        x=t*.51
        w.plate('Oxide',(x,s*5.454,2.22),'y',.921,1.029,.058,.081)
        w.plate('Enamel',(x,s*5.488,2.22),'y',.86,.963,.022,.07)
        w.plate('Sky',(x,s*5.507,2.22),'y',.811,.888,.024,.064)
        w.plate('Weathered',(x,s*5.528,2.58),'y',.792,.091,.022,.027)
        w.pipe('Enamel',(x+.27,s*5.54,1.731),(x-.107,s*5.542,2.314),.015)
        w.pipe('Enamel',(x-.198,s*5.55,2.104),(x-.064,s*5.55,2.477),.021)
        w.pipe('Lining',(x,s*5.528,2.674),(x,s*5.53,2.72),.032)
        w.pipe('Oxide',(t*.764,s*5.431,1.215),(t*.764,s*5.58,1.215),.191,14)
        w.pipe('Cream',(t*.764,s*5.579,1.215),(t*.764,s*5.616,1.215),.166,14)
        w.pipe('Lamp' if s>0 else 'RedLamp',(t*.764,s*5.612,1.215),
               (t*.764,s*5.634,1.215),.119,14)
        w.pipe('Lining',(t*1.01,s*5.488,1.565),(0,s*5.497,1.305),.020,7)
        w.pipe('Cream',(t*1.01,s*5.488,1.477),(0,s*5.497,1.215),.015,7)
        w.pipe('Weathered',(t*1.22,s*4.68,2.68),(t*1.431,s*4.804,2.65),.027)
        w.plate('Enamel',(t*1.419,s*4.812,2.517),'y',.189,.251,.079,.053)
        w.plate('Sky',(t*1.419,s*4.77,2.517),'y',.142,.208,.022,.04)
    w.pipe('Enamel',(0,s*5.46,1.329),(0,s*5.546,1.329),.155,12)
    w.pipe('Lining',(0,s*5.546,1.329),(0,s*5.572,1.329),.125,8)
    w.pipe('Cherry',(0,s*5.572,1.329),(0,s*5.59,1.329),.074,8)
    number(w,s)

def door(w,s,y):
    # The leaves slide in opposite directions as two colour groups.
    w.plate('Enamel',(s*1.255,y,1.867),'x',1.22,2.13,.061,.059)
    w.plate('Timber',(s*1.29,y,1.87),'x',1.125,2.05,.009,.054)
    w.plate('Window',(s*1.298,y,2.18),'x',1.083,1.331,.012,.05)
    for j in (-1,1):
        pos=y+j*.279
        group = 'LeafB' if j==1 else 'LeafA'
        w.plate('Cherry',(s*1.32,pos,1.89),'x',.536,2.05,.034,.022,group)
        w.plate('Cream',(s*1.341,pos,2.321),'x',.493,1.072,.009,.042,group)
        w.plate('Sky',(s*1.355,pos,2.321),'x',.398,.942,.02,.035,group)
        w.plate('Oxide',(s*1.345,pos,1.319),'x',.413,.639,.018,.036,group)
        w.plate('Cherry',(s*1.36,pos,1.319),'x',.369,.552,.018,.028,group)
        w.pipe('Lining',(s*1.387,y+j*.081,1.466),(s*1.387,y+j*.081,1.717),.019,7,group)
    for k in range(2):
        w.deck('Weathered',(s*(1.245+.074*k),y,.783-.172*k),(.195,1.26,.072))
        w.deck('Lining',(s*(1.35+.074*k),y,.793-.172*k),(.015,1.21,.04))
    for j in (-1,1):
        w.pipe('Brass',(s*1.316,y+j*.677,1.19),(s*1.316,y+j*.677,2.101),.025)
        for k in (1.19,2.101):
            w.pipe('Enamel',(s*1.25,y+j*.677,k),(s*1.325,y+j*.677,k),.034)

def windows(w,s):
    for i, y in enumerate([-2.36,-1.18,0,1.18,2.36]):
        w.plate('Timber',(s*1.263,y,2.293),'x',1.092,1.096,.061,.084)
        w.plate('Enamel',(s*1.301,y,2.293),'x',1.012,1.004,.021,.081)
        w.plate('Window',(s*1.314,y,2.213),'x',.939,.741,.017,.068)
        w.plate('Toplight',(s*1.315,y,2.69),'x',.943,.148,.019,.036)
        w.deck('Timber',(s*1.324,y,2.604),(.046,1.037,.04))
        w.deck('Lining',(s*1.315,y,1.769),(.068,1.076,.042))
        # Uneven folded curtains, reflections and seat backs in silhouette.
        for j in (-1,1):
            w.plate('Timber',(s*1.326,y+j*.41,2.411),'x',.096,.344,.022,.021)
            w.plate('Cream',(s*1.339,y+j*.41,2.366),'x',.041,.409,.017,.016)
            w.plate('Timber',(s*1.33,y+j*.27,1.925),'x',.305,.164,.022,.049)
        if i in (0,3) or s<0 and i==1:
            at=y+(.17 if i%2 else -.19)
            w.plate('Timber',(s*1.345,at,2.02),'x',.27,.228,.021,.082)
            w.pipe('Timber',(s*1.331,at+.026,2.181),(s*1.35,at+.026,2.181),.115,10)
            w.deck('Timber',(s*1.353,at,2.238),(.02,.293,.051))
        w.plate('Oxide',(s*1.264,y,1.239),'x',1.108,.458,.028,.058)
        w.plate('Cherry',(s*1.287,y,1.239),'x',1.038,.39,.032,.048)

    for t in (-1,1):
        cy=4.785*t
        w.plate('Enamel',(s*1.267,cy,2.278),'x',.768,1.034,.058,.068)
        w.plate('Sky',(s*1.306,cy,2.278),'x',.691,.939,.029,.064)
        w.deck('Weathered',(s*1.327,cy,2.558),(.032,.692,.066))
        w.deck('Cream',(s*1.328,cy,1.793),(.063,.76,.045))
        w.plate('Oxide',(s*1.26,cy,1.171),'x',.623,.271,.039,.037)
        for k in range(3):
            w.deck('Cherry',(s*1.29,cy,1.114+k*.059),(.043,.629,.028))
        door(w,s,3.669*t)
    # A small hand-drawn alpine range on each side.
    w.plate('Enamel',(s*1.317,0,1.234),'x',.864,.383,.059,.079)
    for a,b in [((-.326,1.131),(-.116,1.358)),((-.116,1.36),(.055,1.18)),
                ((-.068,1.14),(.115,1.319)),((.115,1.32),(.315,1.129))]:
        w.pipe('Lining',(s*1.35,*a),(s*1.35,*b),.018,6)

def roof(w):
    # A rolled edge and a resting blanket of powder snow.
    for z,b,h,col in [(2.928,2.67,.097,'Oxide'),(2.998,2.73,.093,'Enamel'),
                       (3.071,2.68,.105,'Weathered'),(3.163,2.51,.111,'Snow'),
                       (3.235,2.228,.058,'Snowlight')]:
        w.deck(col,(0,0,z),(b,10.996-(z-2.928)*1.59,h),.33)
    for k in range(11):
        y=-4.79+k*.945
        w.deck('Snow',(0,y,3.269),(2.135,.059,.029),.025)
    for u in (-1,1):
        w.deck('Weathered',(0,3.4*u,3.335),(1.386,1.562,.151),.113)
        w.deck('Snowlight',(0,3.4*u,3.438),(1.463,1.635,.075),.141)
        for side in (-1,1):
            for i in range(6):
                w.deck('Enamel',(.699*side,3.4*u+.19*(i-2.5),3.327),(.055,.078,.093))
        w.pipe('Brass',(0,4.619*u,3.247),(0,4.619*u,3.471),.068)
        w.pipe('Lining',(0,4.61*u,3.425),(0,4.932*u,3.425),.108,10)

    for x in (-.475,.475):
        for y in (-1.184,1.184):
            w.pipe('Timber',(x,y,3.235),(x,y,3.502),.096)
            for i in range(3):
                w.pipe('Oxide',(x,y,3.29+i*.073),(x,y,3.334+i*.073),.143)
        w.deck('Enamel',(x,0,3.544),(.147,2.735,.095),.051)
        for t in (-1,1):
            w.pipe('Enamel',(x,t*.719,3.56),(x,t*1.422,4.024),.045)
            w.pipe('Enamel',(x,t*1.42,4.017),(x,t*.254,4.629),.038)
            w.pipe('Oxide',(x,t*.721,3.59),(x,t*1.42,4.037),.026)
            if x>0:
                w.pipe('Weathered',(-.531,t*1.413,4.021),(.531,t*1.413,4.021),.035)
    for t in (-1,1):
        y=t*.235
        w.pipe('Brass',(-.741,y,4.638),(.741,y,4.638),.037)
        for a in (-1,1):
            w.pipe('Brass',(a*.726,y,4.638),(a*.88,y,4.472),.031)

def build_body():
    w=Shop()
    bogies(w)
    w.deck('Oxide',(0,0,.837),(2.588,10.996,.143),.239)
    w.deck('Cherry',(0,0,1.233),(2.498,10.912,.711),.223)
    w.deck('Lining',(0,0,.936),(2.522,10.928,.052),.223)
    w.deck('Cream',(0,0,2.277),(2.498,10.900,1.392),.219)
    w.deck('Oxide',(0,0,1.585),(2.541,10.925,.087),.217)
    w.deck('Lining',(0,0,1.629),(2.559,10.941,.056),.225)
    w.deck('Cherry',(0,0,2.86),(2.527,10.9,.05),.221)
    for s in (-1,1):
        front(w,s)
        windows(w,s)
    roof(w)
    return w

def illuminate(scene):
    def link(obj, loc):
        obj.location = loc
        obj.rotation_euler = (Vector((0,0,1.96))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
        scene.collection.objects.link(obj)
    lens = bpy.data.cameras.new("Timetable")
    lens.type = 'ORTHO'
    lens.ortho_scale = 13.42
    cam = bpy.data.objects.new("Railway poster",lens)
    link(cam,(-13,10,7.36))
    scene.camera=cam
    for name,p,c,e,r in [
        ('Sunset',(-6,8,7),(1,.72,.44),2050,6),
        ('Shade',(-5,-6,5),(.48,.66,1),1580,5),
        ('Cloud',(4,-4,8),(1,.91,.7),3110,6)
    ]:
        light=bpy.data.lights.new(name,'AREA')
        light.energy=e
        light.color=c
        light.size=r
        link(bpy.data.objects.new(name, light),p)
    scene.world=bpy.data.worlds.new("Winter")
    scene.world.color=(.20,.27,.39)
    scene.render.film_transparent=True
    scene.render.resolution_x=1440
    scene.render.resolution_y=1000
    scene.render.resolution_percentage=100
    scene.render.filepath="//poster.png"

def construct(scene):
    shop=build_body()
    objects=list(shop.assemble(scene))
    tri=sum(len(obj.data.loop_triangles) for obj in objects)
    print("Line 47",len(objects),"draw groups",sum(map(len,shop.parts.values())),"parts",tri,"triangles")
    return objects,tri

def preview():
    scene=bpy.data.scenes.new("Snowline · 47")
    bpy.context.window.scene=scene
    return construct(scene)

def export():
    assert bpy.app.background and not bpy.data.filepath and '--factory-startup' in sys.argv
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name="Snowline · 47"
    objects,tri=construct(scene)
    root=Path(__file__).resolve().parents[2]
    path=root/'Game'/'rolling_stock'/'line47.glb'
    path.parent.mkdir(exist_ok=True,parents=True)
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    prev=path.read_bytes() if path.exists() else None
    status=bpy.ops.export_scene.gltf(
        filepath=str(path),check_existing=False,use_selection=True,use_active_scene=True,
        export_animations=False,export_texcoords=False,export_normals=True,
        export_yup=True,export_copyright="Snowline 47")
    assert 'FINISHED' in status
    data=path.read_bytes()
    assert struct.unpack_from('<4sII',data)==(b'glTF',2,len(data))
    n=struct.unpack_from('<I',data,12)[0]
    gltf=json.loads(data[20:20+n])
    assert len(gltf['scenes'])==1 and len(gltf['meshes'])==len(objects)
    assert sum(gltf['accessors'][p['indices']]['count'] for mesh in gltf['meshes']
               for p in mesh['primitives'])==3*tri
    assert len([m for m in gltf['materials'] if 'emissiveFactor' in m])>=4
    for obj in objects:
        obj.select_set(False)
    print('Verified',len(data),'bytes, same as previous:',prev==data)
    if '--blend' in sys.argv:
        illuminate(scene)
        edit=Path(__file__).with_suffix('.blend')
        if edit.exists() and '--replace' not in sys.argv:
            raise FileExistsError('Rerun with --replace to replace the studio file')
        # Blender keeps directory values in a fixed-size buffer. Setting only
        # a shorter relative path can leave bytes from the previous directory.
        for screen in bpy.data.screens:
            for area in screen.areas:
                for space in area.spaces:
                    if space.type == 'FILE_BROWSER' and space.params:
                        params = space.params
                        params.directory = b'/' * max(64, len(params.directory))
                        params.directory = b'//'
                        assert params.directory == b'//'
        bpy.ops.wm.save_as_mainfile(filepath=str(edit),compress=True)
        assert edit.exists() and edit.stat().st_size>10000
        print('Saved studio',edit.name,edit.stat().st_size,'bytes')

if __name__=='__main__':
    export()
