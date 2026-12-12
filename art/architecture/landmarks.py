"""Civic clock tower and mountain observatory, both seen from the railway."""
from math import cos, pi, sin, sqrt

from details import SIDES, arcade, chimney, clock, door, gable, lamp, roof, window
from fabric import Building


def cupola(b):
    # A square apron leads to the octagonal lantern. The flared copper cap
    # changes profile several times before the final slender brass finial.
    b.lathe('Spruce', 0, 0, [(10.402, 3.173), (10.552, 3.151), (11.41, 1.7)], 4, pi / 4)
    b.lathe('Powder', 0, 0, [(10.53, 3.21), (10.699, 3.223), (11.566, 1.683)], 4, pi / 4)
    b.lathe('Verdigris', 0, 0, [(11.366, 1.628), (11.552, 1.457), (11.685, 1.422)], 8, pi / 8)
    b.lathe('Walnut', 0, 0, [(11.649, 1.223), (13.001, 1.223)], 8, pi / 8)
    for i in range(8):
        with b.at(turn=i / 2):
            b.box('Iron', 0, 1.144, 12.322, .65, .072, .993)
            b.box('Amber', 0, 1.192, 12.283, .49, .047, .787)
            b.disk('Amber', 0, 1.193, 12.655, .246, .049, 12)
            for k in range(4):
                b.box('Spruce', 0, 1.226, 11.946 + k * .186, .572, .079, .095)
            b.box('Brass', .453, 1.119, 12.36, .061, .093, 1.347)
    b.lathe('Spruce', 0, 0, [(12.905, 1.263), (13.11, 1.715), (13.216, 1.675)], 8, pi / 8)
    b.lathe('Powder', 0, 0, [(13.149, 1.738), (13.265, 1.769), (13.518, .861)], 8, pi / 8)
    b.lathe('Verdigris', 0, 0, [(13.454, .818), (13.756, .789), (14.181, 1.11),
                               (14.541, 1.134), (14.765, 1.043)], 8, pi / 8)
    b.lathe('Powder', 0, 0, [(14.659, 1.178), (14.84, 1.133), (15.141, .87),
                             (15.472, .405)], 8, pi / 8)
    b.lathe('Spruce', 0, 0, [(15.419, .523), (15.628, .413), (16.642, .075)], 8, pi / 8)
    b.lathe('Brass', 0, 0, [(16.531, .082), (16.661, .173), (16.787, .146),
                            (16.863, .056), (17.284, .022)], 10)


def town_clock(b):
    b.box('Stone', 0, 0, .132, 4, 4, 1.064)
    b.box('Plaster', 0, 0, 2.691, 3.848, 3.848, 4.206)
    b.box('Brick', 0, 0, .744, 3.972, 3.972, .223)
    b.box('Ivory', 0, 0, 4.708, 3.966, 3.966, .292)
    b.box('Spruce', 0, 0, 4.947, 4.064, 4.064, .226)
    b.box('Powder', 0, 0, 5.082, 4.11, 4.11, .129)
    b.box('Plaster', 0, 0, 6.294, 3.574, 3.574, 2.482)
    b.box('Ivory', 0, 0, 7.493, 3.772, 3.772, .202)
    b.box('Spruce', 0, 0, 7.675, 3.874, 3.874, .173)
    b.box('Powder', 0, 0, 7.792, 3.93, 3.93, .091)
    b.box('Plaster', 0, 0, 9.101, 3.584, 3.584, 2.689)
    b.box('Ivory', 0, 0, 10.317, 3.892, 3.892, .215)
    b.box('Spruce', 0, 0, 10.474, 4.225, 4.225, .196)
    for side in range(4):
        with b.at(turn=side):
            for i in range(8):
                w = .437 if i % 2 else .558
                b.box('Ivory', 1.964 - w / 2, 1.964 - w / 2,
                      1.086 + .459 * i, w, w, .4)
            if side != 1:
                with b.at(f=1.924):
                    arcade(b, 0, 1.749, 2.805, .283 if side == 0 else .989)
                    if side == 0:
                        with b.at(f=.194):
                            door(b, 0, 1.404, 2.361, double=True)
                            b.box('Iron', 0, .058, 4.077, .103, .563, .092)
                            lamp(b, 0, .306, 4.073, .831)
            b.box('Ivory', 1.726, 1.726, 6.263, .242, .242, 2.291)
            b.box('Ivory', 1.726, 1.726, 9.057, .239, .239, 2.464)
            if side != 1:
                with b.at(f=1.787):
                    window(b, 0, 6.207, .608, 1.419, shutters=True, rich=False, panes=1)
            with b.at(f=1.801):
                if side == 1:
                    # Clear the peak of the adjoining hall.
                    clock(b, 0, 9.157, .829, detailed=False)
                else:
                    clock(b, 0, 9.053, 1.001, detailed=(side == 0))
            for i in range(-2, 3):
                b.box('Brick', i * .621, 1.881, 10.105, .159, .215, .194)
    cupola(b)


def tower():
    b = Building('tower', {'Cedar': 'Larch', 'Frost': 'Powder'})
    with b.at(x=-3.665, f=.63):
        town_clock(b)
    with b.at(x=1.915, f=-.184):
        b.box('Stone', 0, 0, .104, 7.5, 4.892, 1.008)
        b.box('Plaster', 0, 0, 3.163, 7.399, 4.791, 5.371)
        b.box('Brick', 0, 0, .743, 7.453, 4.862, .298)
        b.box('Larch', 0, 0, 3.87, 7.573, 4.983, .183)
        b.box('Spruce', 0, 0, 5.644, 7.607, 5.106, .219)
        with b.at(turn=1):
            gable(b, 2.396, -3.702, 3.702, 5.818, 8.161, 'Plaster')
            roof(b, 2.957, -4.034, 4.279, 5.319, 8.352, .236, .228)
        for side in SIDES:
            with b.at(f=side * 2.396, turn=0 if side > 0 else 2):
                for i in (-1, 0, 1):
                    x = i * 2.365
                    if side > 0:
                        arcade(b, x, 1.638, 2.603, .911)
                    elif i:
                        window(b, x, 2.141, 1.233, 1.85, shutters=True, rich=False)
                    else:
                        door(b, x, 1.255, 2.351)
                    window(b, x, 4.693, .993, 1.039, shutters=True, rich=False)
                    b.box('Ivory', x, .082, 3.628, .269, .229, .241)
        with b.at(x=3.7, turn=1):
            for s in SIDES:
                arcade(b, s * 1.075, 1.468, 2.566, .899)
                window(b, s * 1.075, 4.642, 1.055, 1.056, rich=False)
                b.beam('Larch', (s * 2.347, .071, 5.836), (0, .071, 8.093), .128, .149)
            b.box('Walnut', 0, .093, 5.871, 4.831, .206, .146)
            b.disk('Spruce', 0, .062, 6.678, .565, .162)
            b.disk('Amber', 0, .157, 6.678, .401, .074)
            for s in SIDES:
                b.beam('Walnut', (-.303, .205, 6.678 + s * .303),
                       (.303, .205, 6.678 - s * .303), .061, .047)
        chimney(b, 2.387, -.396, 6.32, 8.914, .629)
    return b


def dome(b):
    """Two copper shells around an open meridian slit.

    Each cross section is a vertical semicircle. The side ribs follow those
    same arcs, so the aperture stays open from the horizon over the apex.
    """
    base = 7.763
    radius = 2.789
    gap = .419
    steps = 20

    def section(x, start=0):
        r = sqrt(radius * radius - x * x)
        return [(x, r * cos(i * pi / steps), base + r * sin(i * pi / steps))
                for i in range(start, steps + 1)]

    for s in SIDES:
        rings = [section(s * u) for u in
                 (gap, .867, 1.316, 1.761, 2.129, 2.417, 2.622, 2.748, 2.785)]
        b.loft('Verdigris', rings)
        for k, u in enumerate((gap, 1.316, 2.129, 2.622)):
            r = sqrt(radius * radius - u * u)
            with b.at(x=s * u, turn=-1):
                b.arc('Spruce', 0, 0, base, r - .057, r + .057,
                      .105 if k == 0 else .071, steps)
                b.arc('Frost', 0, 0, base, r + .024, r + .091,
                      .128 if k == 0 else .085, 12, pi * .2, pi * .8)
            if k == 0:
                for i in range(1, 11, 2):
                    angle = i * pi / steps
                    b.box('Brass', s * u, (r + .08) * cos(angle), base + (r + .08) * sin(angle),
                          .14, .086, .088)
    # The rear quadrant is fixed. Under the slot a second, dark shell gives a
    # genuine recess without the need for any two-sided material or alpha.
    b.loft('Verdigris', [section(u, 13) for u in (-gap, 0, gap)])
    shell = radius - .314
    b.lathe('Iron', 0, 0, [(base + shell * sin(i * pi / 20), shell * cos(i * pi / 20))
                           for i in range(10)] + [(base + shell, .114)], 20)
    b.box('Iron', 0, 2.628, base + .254, .798, .225, .503)
    b.box('Brass', 0, 2.763, base + .421, .763, .082, .047)


def gallery(b):
    # Twelve chordal faces align to the windows. The gallery rail has twice
    # that angular resolution and a separate upper band of packed snow.
    step = pi / 12
    b.lathe('Stone', 0, 0, [(-.4, 2.924), (.416, 2.924), (.61, 2.764)], 24)
    b.lathe('Plaster', 0, 0, [(.493, 2.719), (5.741, 2.719)], 12, step)
    b.lathe('Brick', 0, 0, [(.529, 2.803), (.829, 2.803)], 12, step)
    b.lathe('Walnut', 0, 0, [(2.955, 2.791), (3.119, 2.791)], 12, step)
    b.lathe('Larch', 0, 0, [(3.106, 2.825), (3.177, 2.825)], 12, step)
    b.lathe('Walnut', 0, 0, [(5.547, 2.783), (5.705, 3.292), (5.844, 3.292)], 24)
    b.lathe('Powder', 0, 0, [(5.802, 3.318), (5.929, 3.318)], 24)
    b.lathe('Spruce', 0, 0, [(5.844, 2.455), (7.373, 2.455)], 12, step)
    b.lathe('Iron', 0, 0, [(7.277, 2.489), (7.414, 2.798), (7.604, 2.821)], 24)
    b.lathe('Powder', 0, 0, [(7.557, 2.904), (7.691, 2.904)], 24)
    b.lathe('Spruce', 0, 0, [(7.642, 2.786), (7.766, 2.765)], 24)
    b.lathe('Brass', 0, 0, [(7.692, 2.833), (7.771, 2.833)], 24)

    for i in range(12):
        with b.at(turn=i / 3):
            if i not in (8, 9, 10):
                with b.at(f=2.719 * cos(step)):
                    window(b, 0, 1.883, .707, 1.318, rich=False, panes=1)
                    window(b, 0, 4.197, .707, 1.384, rich=False, panes=1)
                    b.beam('Walnut', (.654, 0, 5.005), (.746, .551, 5.688), .106, .11)
            b.box('Iron', 0, 2.388, 6.731, .826, .105, .724)
            b.box('Amber', 0, 2.433, 6.725, .691, .052, .507)
            b.box('Spruce', 0, 2.461, 6.725, .066, .053, .54)
            b.box('Brass', 0, 2.44, 7.111, .885, .073, .045)
    for i in range(24):
        a, c = i * step, (i + 1) * step
        x, f = 3.198 * cos(a), 3.198 * sin(a)
        u, v = 3.198 * cos(c), 3.198 * sin(c)
        b.box('Iron', x, f, 6.313, .054, .054, .876)
        for mat, high, width in [('Iron', 6.327, .039), ('Spruce', 6.755, .081),
                                 ('Powder', 6.814, .058)]:
            b.beam(mat, (x, f, high), (u, v, high), width)


def lodge(b):
    b.box('Stone', 0, 0, .003, 6.262, 5.941, .806)
    b.box('Plaster', 0, 0, 1.58, 6.112, 5.785, 2.509)
    b.box('Brick', 0, 0, .539, 6.173, 5.844, .27)
    b.box('Walnut', 0, 0, 2.859, 6.39, 5.993, .261)
    b.box('Larch', 0, 0, 3.948, 6.214, 5.838, 2.189)
    gable(b, 3.102, -2.917, 2.917, 5.008, 7.635)
    roof(b, 3.693, -3.44, 3.699, 4.677, 7.882, snow=.226, trim_right=.409)
    for s in SIDES:
        with b.at(f=s * 2.919, turn=0 if s > 0 else 2):
            b.box('Walnut', 0, .051, 4.916, 6.418, .184, .194)
            b.box('Larch', 0, .145, 5.075, 5.644, .139, .144)
            for i in (-1, 0, 1):
                window(b, i * 1.815, 3.999, 1.159, 1.21, rich=False)
            for x in (-2.776, -.873, .873, 2.776):
                b.box('Walnut', x, .052, 3.925, .123, .14, 1.966)
            if s > 0:
                # A warm triangular clerestory sits under the observation roof.
                b.profile('Amber', [(-2.102, 5.249), (2.102, 5.249), (0, 7.135)], .051, .132)
                for q in SIDES:
                    b.beam('Larch', (q * 2.302, .131, 5.181), (0, .131, 7.271), .157, .134)
                    b.beam('Walnut', (0, .151, 5.289), (q * .928, .151, 6.311), .071, .105)
                b.box('Walnut', 0, .141, 6.117, .109, .129, 1.961)
                b.box('Walnut', 0, .149, 5.873, 2.916, .128, .116)
                b.box('Larch', 0, .122, 5.203, 4.453, .186, .134)
            else:
                window(b, 0, 5.894, .88, 1.01, rich=False)
        with b.at(f=s * 2.893, turn=0 if s > 0 else 2):
            door(b, 0, 1.219, 2.242)
            for q in SIDES:
                window(b, q * 1.906, 1.704, .966, 1.441, shutters=True, rich=False)
            b.box('Spruce', 0, .413, 2.822, 2.354, .959, .135)
            b.box('Powder', 0, .476, 2.918, 2.418, .924, .113)
            for q in SIDES:
                b.beam('Walnut', (q * .944, .015, 2.164),
                       (q * .944, .694, 2.794), .116, .121)
    with b.at(x=-3.056, turn=-1):
        for i in (-1, 0, 1):
            window(b, i * 1.736, 1.776, 1.169, 1.436, rich=False)
            with b.at(f=.053):
                window(b, i * 1.736, 3.943, 1.03, 1.252, rich=False)
    chimney(b, -1.894, -.512, 5.157, 7.257, .647)


def observatory():
    b = Building('observatory', {'Cedar': 'Larch', 'Opal': 'Amber'})
    with b.at(x=-2.509):
        lodge(b)
    with b.at(x=2.716):
        gallery(b)
        dome(b)
    return b
