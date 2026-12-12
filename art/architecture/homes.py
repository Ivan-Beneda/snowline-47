"""A small waiting shelter and a timber family chalet."""
from details import SIDES, bench, chimney, door, gable, lamp, porch_post, roof, window
from fabric import Building


def hut():
    # The benches sit well behind the front posts so the waiting area reads as
    # a free opening when seen obliquely from the moving train.
    b = Building('hut', {'Frost': 'Powder', 'Slate': 'Iron', 'Cedar': 'Larch',
                         'Brass': 'Larch', 'Verdigris': 'Spruce'})
    b.box('Stone', 0, 0, -.154, 4.77, 2.64, .492)
    b.box('Walnut', 0, 0, .13, 4.79, 2.661, .136)
    b.box('Larch', 0, 0, .219, 4.783, 2.646, .047)
    b.box('Walnut', 0, -1.198, 1.592, 4.606, .201, 2.852)
    for i in range(-10, 11):
        x = i * .207
        b.box('Larch', x, -1.101, 1.558, .187, .063, 2.704)
        b.box('Larch', x, -1.314, 1.622, .19, .053, 2.792)
    for h in (.485, 1.336, 2.594):
        b.box('Spruce', 0, -1.34, h, 4.663, .113, .147)
        b.box('Spruce', 0, -1.044, h, 4.484, .125, .132)
    with b.at(f=-1.047):
        for s in SIDES:
            window(b, .998 * s, 1.985, 1.097, .855, rich=False, panes=3)
    roof(b, 2.874, -1.757, 1.957, 2.427, 4.721, cut=.173, snow=.238)
    for sign in SIDES:
        with b.at(f=sign * 1.268, turn=0 if sign > 0 else 2):
            gable(b, 2.283, -.151, .035, 2.804, 4.556)
            for i in range(-9, 10):
                u = i * .203
                height = 1.619 - .77 * abs(u)
                b.box('Larch', u, .059, 2.829 + height / 2, .186, .073, height)
            for side in SIDES:
                b.beam('Spruce', (side * 2.143, .095, 2.77),
                       (side * .329, .095, 4.219), .144, .12)
                b.beam('Walnut', (side * 1.263, .114, 2.787),
                       (side * .174, .114, 3.659), .146, .114)
            b.box('Spruce', 0, .071, 2.799, 4.773, .19, .134)
            b.disk('Spruce', 0, .156, 3.474, .552, .129, 20)
            b.disk('Opal', 0, .226, 3.474, .404, .061, 20)
            b.box('Walnut', 0, .262, 3.474, .789, .054, .052)
            b.box('Walnut', 0, .263, 3.474, .052, .044, .813)
    for q in SIDES:
        f = q * 1.183
        b.box('Walnut', 0, f, 2.775, 4.634, .213, .213)
        b.box('Spruce', 0, f * 1.055, 2.702, 4.699, .163, .067)
        for s in SIDES:
            porch_post(b, s * 2.181, f, 2.705, .191, (-s,))
    b.box('Larch', 0, 0, 4.444, .193, 3.043, .193)
    for s in SIDES:
        b.box('Walnut', s * 2.187, 0, 2.796, .208, 2.517, .224)
        b.box('Larch', s * 2.199, 0, 1.027, .183, 2.326, .162)
        b.box('Walnut', s * 2.196, 0, .42, .165, 2.371, .12)
        for i in range(-5, 6):
            b.box('Spruce', s * 2.209, i * .189, .714, .071, .156, .542)
        b.box('Powder', s * 2.238, 0, 1.119, .173, 2.042, .079)
        for sign in SIDES:
            b.beam('Larch', (s * 2.195, sign * 1.178, 1.87),
                   (s * 2.195, sign * .44, 2.731), .117, .144)
    with b.at(h=.209):
        bench(b, 0, -.633, 3.667)
    lamp(b, 0, 1.194, 2.726, .866)
    return b


def balcony(b):
    front = 3.517
    b.box('Walnut', 0, 3.081, 2.96, 5.731, 1.184, .163)
    b.box('Spruce', 0, front + .092, 2.961, 5.853, .142, .198)
    b.box('Larch', 0, front, 3.954, 5.684, .139, .127)
    b.box('Powder', 0, front, 4.045, 5.713, .158, .085)
    b.box('Larch', 0, front, 3.174, 5.665, .128, .108)
    step = 1.092
    for i in range(6):
        x = (i - 2.5) * step
        b.box('Walnut', x, front, 3.508, .091, .105, .962)
        b.box('Walnut', x, 3.17, 2.811, .133, 1.119, .211)
        if i < 5:
            for s in SIDES:
                b.beam('Larch', (x + .026, front + s * .016, 3.54 - s * .37),
                       (x + step - .026, front + s * .016, 3.54 + s * .37), .107, .064)
    for s in SIDES:
        x = s * step * 2.5
        b.box('Larch', x, 3.086, 3.95, .133, .908, .133)
        b.box('Powder', x, 3.086, 4.037, .145, .907, .081)
        b.beam('Walnut', (x, 2.664, 2.109), (x, 3.438, 2.807), .131, .154)
        b.beam('Larch', (x, 2.658, 3.175), (x, front, 3.938), .107, .077)


def chalet():
    # This building repeats along the hillside. Share the dark metals, timber
    # highlights and lamp finishes to reduce the number of submitted surfaces.
    b = Building('chalet', {'Frost': 'Powder', 'Slate': 'Iron', 'Cedar': 'Larch',
                            'Verdigris': 'Larch', 'Brass': 'Larch', 'Opal': 'Amber'})
    b.box('Stone', 0, 0, -.019, 6.812, 5.414, .762)
    b.box('Plaster', 0, 0, 1.711, 6.685, 5.288, 2.783)
    b.box('Walnut', 0, 0, 2.867, 6.947, 5.496, .203)
    b.box('Walnut', 0, 0, 3.956, 6.885, 5.369, 2.074)
    gable(b, 3.442, -2.685, 2.685, 4.955, 8.112)
    for i in range(8):
        b.box('Larch', 0, 0, 3.094 + i * .245, 6.902, 5.406, .222)
        for s in SIDES:
            for q in SIDES:
                x = s * (3.301 if i % 2 else 3.412)
                f = q * (2.65 if i % 2 else 2.531)
                b.box('Walnut', x, f, 3.092 + i * .245, .417, .413, .201)
    roof(b, 4.165, -3.417, 3.935, 4.376, 8.275, .209, .284, boards=False)
    for s in SIDES:
        with b.at(f=s * 2.688, turn=0 if s > 0 else 2):
            b.box('Larch', 0, .028, 5.021, 6.821, .167, .142)
            for i in range(-7, 8):
                x = i * .351
                height = 2.861 - abs(x) * .927
                b.box('Larch', x, .033, 5.093 + height / 2, .301, .074, height)
            for q in SIDES:
                b.beam('Walnut', (q * 3.123, .113, 5.117),
                       (q * .106, .113, 7.867), .202, .139)
                b.box('Walnut', q * .798, .093, 6.083, .132, .134, 1.952)
            with b.at(f=.106):
                window(b, 0, 6.074, .893, 1.014, rich=False)
        with b.at(x=s * 3.343, turn=s):
            for sign in SIDES:
                window(b, sign * 1.24, 1.662, .943, 1.284, rich=False, shutters=True)
            with b.at(f=.109):
                window(b, 0, 3.893, 1.223, 1.268, rich=False, panes=3)
        b.box('Walnut', s * 1.912, 3.136, 6.197, .193, 1.415, .209)
        b.beam('Walnut', (s * 1.912, 2.691, 5.321), (s * 1.912, 3.558, 6.137), .126, .139)
    with b.at(f=2.644):
        door(b, -.493, 1.16, 2.204)
        window(b, -2.16, 1.611, .934, 1.302, rich=False, shutters=True)
        window(b, 1.694, 1.625, 1.214, 1.323, shutters=True)
        lamp(b, -.512, .469, 2.876, .721)
    with b.at(f=2.705):
        with b.at(h=2.869):
            door(b, 0, 1.034, 1.884)
        for s in SIDES:
            window(b, s * 1.772, 4.042, 1.024, 1.318, rich=False)
    with b.at(f=-2.645, turn=2):
        for s in SIDES:
            window(b, s * 1.536, 1.643, 1.094, 1.302, rich=False)
            with b.at(f=.061):
                window(b, s * 1.536, 3.944, .979, 1.246, rich=False)
    balcony(b)
    chimney(b, -1.849, -.227, 5.498, 8.021, .729)
    return b
