"""Snowline 47 | Red Switch workshop. Blender background, metres, +Y forward.

Use a new empty directory after --. The five individual glTFs have local
origins. The .blend library lays the same parts out as a miniature siding.
"""

from math import cos, sin, tau
from pathlib import Path
import json
import struct
import sys

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import line47

LIVERY = line47.LIVERY
LIVERY.update({
    'Bottle': ('0c555e', .46, .10, 0),
    'Glacier': ('158482', .37, .13, 0),
    'Copper': ('e48a4a', .36, .44, 0),
    'Canvas': ('f0ce99', .92, .01, 0),
    'Vermilion': ('e33a21', .81, .02, 0),
    'Claret': ('a61f24', .66, 0, 0),
    'Braid': ('623826', .82, .02, 0),
    'Paint': ('bc3430', .61, .04, 0),
    'Clinker': ('b86139', .71, .02, 0),
    'Slate': ('253950', .64, .19, 0),
})


def wagon(w):
    # Two short axles. Separate springs, grease covers, buffers, screw coupling.
    w.deck('Enamel', (0, 0, .704), (2.31, 6.09, .27), .08)
    for end in (-1, 1):
        cy = 1.846*end
        w.pipe('Weathered', (-1.015, cy, .328), (1.015, cy, .328), .093)
        for s in (-1, 1):
            w.pipe('Enamel', (.615*s, cy, .328), (.816*s, cy, .328), .326, 16)
            w.pipe('Weathered', (.816*s, cy, .328), (.864*s, cy, .328), .252, 16)
            w.pipe('Enamel', (.859*s, cy, .328), (.907*s, cy, .328), .199, 12)
            w.deck('Weathered', (.984*s, cy, .336), (.204, .318, .261), .035)
            w.pipe('Brass', (1.08*s, cy, .336), (1.119*s, cy, .336), .066)
            for i in range(3):
                w.deck('Weathered', (1.013*s, cy, .488+i*.049), (.122, .67+i*.186, .047))
            for edge in (-1, 1):
                w.deck('Enamel', (1.031*s, cy+edge*.458, .53), (.143, .095, .277))
            w.pipe('Weathered', (.833*s, 3.03*end, .63), (.833*s, 3.276*end, .63), .109)
            w.pipe('Enamel', (.833*s, 3.264*end, .63), (.833*s, 3.325*end, .63), .164)
        w.deck('Oxide', (0, 3.05*end, .729), (2.419, .14, .233))
        w.deck('Weathered', (0, 3.19*end, .55), (.267, .39, .219), .034)
        w.deck('Enamel', (0, 3.401*end, .55), (.416, .174, .267), .042)
    for i in range(24):
        w.deck('Timber' if i%3 else 'Braid', (0, i*.25-2.875, .851), (2.26, .245, .115))
    # Low timber sides leave the changing load legible from a following view.
    for s in (-1, 1):
        w.deck('Bottle', (1.148*s, 0, 1.009), (.117, 6., .518), .026)
        w.deck('Glacier', (1.212*s, 0, 1.151), (.022, 5.981, .157))
        w.deck('Lining', (1.218*s, 0, .86), (.023, 5.974, .048))
        for j in range(5):
            cy = (j-2)*1.458
            w.deck('Weathered', (1.238*s, cy, .965), (.065, .103, .665), .012)
            for h in (.766, 1.19):
                w.pipe('Brass', (1.26*s, cy, h), (1.292*s, cy, h), .026, 6)
        for cy in (-2.452, 2.452):
            for j in range(3):
                y = cy+(j-1)*.178
                w.pipe('Cream', (1.235*s, y-.062, .952), (1.235*s, y+.061, 1.092), .033, 6)
        w.deck('Weathered', (0, s*2.965, 1.006), (2.244, .088, .518))
        for i in range(3):
            w.deck('Glacier' if i!=1 else 'Bottle', (0, s*3.017, .882+i*.161), (2.246, .037, .145))
        w.deck('Lining', (0, s*3.027, 1.298), (2.418, .049, .037))
        for x in (-.88, .88):
            w.pipe('Enamel', (x, 3.024*s, 1.126), (x, 3.087*s, 1.126), .138, 12)
            w.pipe('RedLamp', (x, 3.079*s, 1.126), (x, 3.123*s, 1.126), .094, 12)
    w.deck('Enamel', (0, -3.067, 1.079), (.567, .084, .312))
    for j in (-1, 0, 1):
        w.deck('Cream', (.113*j, -3.118, 1.084), (.04, .047, .194))


def battery(w):
    w.deck('Enamel', (0, 0, .056), (.889, .883, .112), .063)
    w.deck('Paint', (0, 0, .492), (.866, .853, .823), .083)
    w.deck('Oxide', (0, 0, .85), (.899, .89, .134), .062)
    w.deck('Cream', (0, 0, .77), (.878, .862, .057), .071)
    for side in (-1, 1):
        x = side*.27
        w.pipe('Brass', (x, 0, .914), (x, 0, 1.018), .082)
        w.deck('Brass', (x, 0, .956), (.109, .911, .043))
        for y in (-.445,.445):
            w.deck('Brass', (x, y, .483), (.105, .028, .925))
        w.deck('Enamel', (0, side*.438, .437), (.33, .036, .311), .024)
        w.deck('Cream', (0, side*.461, .437), (.223, .014, .04))
        w.deck('Cream', (0, side*.459, .437), (.04, .024, .226))
        for k in range(4):
            w.deck('Oxide', (side*.435, (k-1.5)*.117, .443), (.025, .055, .342))
    for x in (-.127, .127):
        w.pipe('Enamel', (x, 0, .915), (x, 0, 1.085), .029)
    w.pipe('Enamel', (-.137, 0, 1.101), (.137, 0, 1.101), .034)


def reel(w):
    # The cable spools stand on end. Copper windings and a steel hub survive
    # downsampling at the smallest WebGL viewport.
    w.pipe('Copper', (0, 0, .069), (0, 0, .876), .371, 16)
    for z in (.016, .838):
        w.pipe('Timber', (0, 0, z), (0, 0, z+.092), .477, 16)
        w.pipe('Glacier', (0, 0, z+.023), (0, 0, z+.073), .482, 16)
    for i in range(7):
        z=.126+i*.103
        w.pipe('Brass', (0, 0, z), (0, 0, z+.047), .38, 16)
    w.pipe('Glacier', (0, 0, .917), (0, 0, .947), .187, 12)
    w.pipe('Enamel', (0, 0, .94), (0, 0, .957), .109, 12)
    for i in range(6):
        x, y = .276*cos(i*tau/6), .276*sin(i*tau/6)
        w.pipe('Brass', (x, y, .928), (x, y, .961), .033, 6)


def shed(w):
    # Sloping gable, timber siding and glazed front facing the passing train.
    w.deck('Slate', (0, 0, -.62), (4.38, 6.32, 1.32), .12)
    w.deck('Braid', (0, 0, 1.472), (4.12, 6., 2.943), .034)
    for i in range(13):
        w.deck('Clinker' if i%2 else 'Timber', (0, 0, .119+i*.222), (4.172, 6.076, .207))
    for side in (-1, 1):
        for end in (-1, 1):
            w.deck('Braid', (side*2.08, end*3.018, 1.474), (.174, .191, 2.946))
        # The overhang frames a loading door and two shuttered windows.
        y=side*1.842
        w.deck('Cream', (-2.109, y, 1.62), (.112, 1.272, 1.31))
        w.deck('Slate', (-2.18, y, 1.62), (.057, 1.106, 1.184))
        for edge in (-1, 1):
            for row in (-1, 1):
                w.deck('Sky', (-2.212, y+.267*edge, 1.62+.284*row), (.034, .475, .519))
            w.deck('Bottle', (-2.148, y+.813*edge, 1.623), (.081, .299, 1.281))
            for row in (-1, 1):
                w.deck('Glacier', (-2.194, y+.813*edge, 1.62+.401*row), (.02, .292, .07))
        w.deck('Timber', (-2.224, y, .931), (.259, 1.438, .092))
        w.deck('Snow', (-2.247, y, 1.005), (.281, 1.376, .07), .034)
        # Gable silhouette and a small attic grille at each end.
        w.extrusion('Clinker', [[(-2.093,y,2.823),(2.093,y,2.823),(0,y,4.582)]
                                for y in (side*2.956,side*3.094)])
        w.deck('Braid', (0, side*3.106, 3.487), (.608,.053,.628))
        for r in range(4):
            w.deck('Glacier', (0, side*3.148, 3.276+r*.145), (.558,.076,.068))
        for direction in (-1, 1):
            w.pipe('Cream', (2.602*direction, side*3.492, 2.614), (0, side*3.492, 4.731), .089, 6)
        for k in range(7):
            x=(k-3)*.65
            w.deck('Braid', (x,side*3.196,2.817),(.116,.439,.166))
    # Roof profile. Snow is a distinct, thin overhanging layer.
    for mat,edge,z,d in [('Slate',2.594,.0,.202),('Snow',2.662,.214,.248)]:
        w.extrusion(mat, [[(-edge,y,2.54+z), (0,y,4.633+z),
                           (edge,y,2.54+z), (edge,y,2.54+z+d),
                           (0,y,4.633+z+d),(-edge,y,2.54+z+d)]
                          for y in (-3.47,3.47)])
    w.deck('Cream', (-2.134,0,1.176),(.156,1.786,2.326))
    w.deck('Bottle', (-2.243,0,1.115),(.112,1.655,2.23))
    for side in (-1,1):
        w.deck('Glacier',(-2.326,.409*side,1.095),(.048,.697,2.102))
        for z in (.377,1.887):
            w.deck('Slate',(-2.358,.595*side,z),(.076,.302,.093))
        w.pipe('Cream',(-2.361,.116*side,.289),(-2.361,.729*side,1.956),.048,6)
        w.pipe('Brass',(-2.38,.123*side,.944),(-2.38,.123*side,1.201),.035,6)
    w.deck('Enamel',(-2.259,0,2.487),(.46,.867,.166))
    w.deck('Lamp',(-2.367,0,2.392),(.176,.694,.072))
    w.deck('Clinker',(.933,-1.997,4.371),(.635,.694,2.117))
    w.deck('Snow',(.933,-1.997,5.489),(.773,.79,.193),.077)
    w.deck('Enamel',(.933,-1.997,5.584),(.45,.463,.073))


def balloon(w):
    # Fabric gores bowed between seams. All pieces are closed solids.
    n=16
    rings=[(.326,1.745),(.601,2.157),(1.593,3.427),(2.117,4.56),
           (2.236,5.42),(2.145,6.127),(1.89,6.725),(1.291,7.352),
           (.765,7.606),(.13,7.747)]
    for i in range(n):
        a,b=i*tau/n,(i+1)*tau/n
        def panel(profile):
            return [[(f*r*cos(phi),f*r*sin(phi),z) for f,phi in
                     ((.936,a),(1.018,(a+b)*.5),(.936,b),(.914,b),(.986,(a+b)*.5),(.914,a))]
                    for r,z in profile]
        tint=['Vermilion','Paint','Cream','Claret'][i%4]
        w.extrusion(tint,panel(rings[:4]))
        w.extrusion('Cream' if i%2 else 'Canvas',panel(rings[3:5]))
        w.extrusion(tint,panel(rings[4:]))
        w.pipe('Canvas', (.257*cos(a),.257*sin(a),.382),
               (.316*cos(a),.316*sin(a),1.838),.018,6)
        if i%2==0:
            w.pipe('Braid',(.311*cos(a),.311*sin(a),1.744),
                   (.663*cos(a),.663*sin(a),1.264),.021,6)
            w.pipe('Braid',(.663*cos(a),.663*sin(a),1.264),
                   (.334*cos(a),.334*sin(a),.415),.023,6)
    w.pipe('Claret',(0,0,7.68),(0,0,7.783),.209,16)
    w.pipe('Brass',(0,0,1.682),(0,0,1.856),.339,16)
    w.deck('Timber',(0,0,.224),(.652,.629,.472),.043)
    w.deck('Canvas',(0,0,.471),(.713,.697,.065),.057)
    w.deck('Cream',(0,0,.532),(.479,.473,.082),.016)
    for side in (-1,1):
        for i in range(5):
            w.deck('Braid',(side*.325,(i-2)*.122,.245),(.048,.026,.419))
            w.deck('Braid',((i-2)*.122,side*.312,.245),(.026,.048,.419))
    for i in range(3):
        w.deck('Clinker',(0,0,.101+i*.112),(.693,.672,.027),.05)


def export(scene, directory, name, model, where):
    w=line47.Shop()
    model(w)
    parts=list(w.assemble(scene))
    for obj in parts:
        obj.name=obj.name.replace('Cabin',name.title())
        obj.data.name=obj.name
        obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    path=directory/(name+'.glb')
    assert not path.exists()
    status=bpy.ops.export_scene.gltf(
        filepath=str(path),check_existing=False,use_selection=True,use_active_scene=True,
        export_animations=False,export_texcoords=False,export_normals=True,
        export_yup=True,export_copyright="Snowline 47")
    assert 'FINISHED' in status
    data=path.read_bytes()
    assert struct.unpack_from('<4sII',data)==(b'glTF',2,len(data))
    n=struct.unpack_from('<I',data,12)[0]
    gltf=json.loads(data[20:20+n])
    assert len(gltf['scenes'])==1 and len(gltf['meshes'])==len(parts)
    assert not gltf.get('images') and not any('uri' in b for b in gltf['buffers'])
    triangles=sum(len(p.data.loop_triangles) for p in parts)
    assert sum(gltf['accessors'][p['indices']]['count'] for mesh in gltf['meshes']
               for p in mesh['primitives'])==3*triangles
    for p in parts:
        p.select_set(False)
        p.location=where
    print('RED SWITCH',name,len(data),'bytes',len(parts),'groups',triangles,'triangles')


def build():
    assert bpy.app.background and not bpy.data.filepath and '--factory-startup' in sys.argv
    argv=sys.argv[sys.argv.index('--')+1:]
    assert len(argv)==1
    directory=Path(argv[0]).resolve()
    directory.mkdir(exist_ok=False,parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name='Red Switch'
    export(scene,directory,'wagon',wagon,(0,0,0))
    export(scene,directory,'battery',battery,(-.518,-1.69,.908))
    export(scene,directory,'reel',reel,(-.518,-.474,.908))
    export(scene,directory,'shed',shed,(5.71,0,.607))
    export(scene,directory,'balloon',balloon,(3.59,6.39,1.31))
    blend=directory/'RedSwitch.blend'
    bpy.data.libraries.write(str(blend),{scene},path_remap='NONE',fake_user=True,compress=False)
    raw=blend.read_bytes()
    assert raw.startswith(b"BLENDER") and b":\\Users\\" not in raw and b":/Users/" not in raw
    print("RED SWITCH studio",len(scene.objects),"parts",len(raw),"bytes")


if __name__=='__main__':
    build()
