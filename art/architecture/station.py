"""The two-storey main railway station and its overhanging waiting shelter."""
from details import SIDES, bench, chimney, clock, door, gable, lamp, porch_post, roof, window
from fabric import Building


def canopy(b):
    front, rear = 4.405, 2.854
    h1, h2 = 3.232, 3.755
    plane = [(-5.77, rear, h2), (5.77, rear, h2), (5.77, front, h1), (-5.77, front, h1)]
    b.slab('Slate', plane, (0, 0, -.144))
    b.slab('Powder', plane, (0, 0, .174))
    b.box('Spruce', 0, 4.324, 3.114, 11.555, .164, .212)
    b.box('Cedar', 0, 4.403, 3.046, 11.567, .049, .045)
    b.box('Frost', 0, 4.398, 3.234, 11.625, .114, .071)
    b.box('Walnut', 0, 4.054, 3.012, 11.335, .246, .22)
    b.box('Larch', 0, 3.018, 3.401, 11.266, .192, .196)
    for i in range(-8, 9):
        x = i * .697
        b.beam('Larch', (x, 2.969, 3.5), (x, 4.284, 3.035), .117, .113)
        if i % 4:
            b.box('Powder', x, 4.399, 3.291, .288 + .083 * (i % 3), .113, .125 + .03 * (i % 2), .045)
    for s in SIDES:
        porch_post(b, s * 5.185, 4.059, 2.971, .179, (-s,))
        porch_post(b, s * 1.955, 4.059, 2.971, .183)
        for x in (s * 5.185, s * 1.955):
            b.beam('Larch', (x, 4.053, 2.265), (x, 3.277, 3.228), .135, .124)
            b.box('Brass', x, 4.158, 2.379, .056, .054, .061)
        b.beam('Larch', (s * 5.768, 2.912, 3.597), (s * 5.768, 4.358, 3.088), .185, .081)
        bench(b, s * 3.579, 3.444, 2.085)
        lamp(b, s * 3.573, 3.786, 3.312, .914)
    lamp(b, 0, 3.739, 3.337, 1.024)


def upper_gable(b):
    # Slatted central field, painted scallop trim and a clock set in a truss.
    for i in range(-9, 10):
        x = .209 * i
        end = 9.797 - abs(x) * 1.672
        b.box('Larch' if i % 3 else 'Walnut', x, .018, (end + 6.194) / 2,
              .192, .064, end - 6.194)
    b.box('Walnut', 0, .06, 6.354, 4.442, .213, .278)
    b.box('Cedar', 0, .171, 6.337, 4.28, .024, .053)
    for i in range(-9, 10):
        x = .219 * i
        h = 6.183 - abs(i % 2) * .072
        b.profile('Larch', [(x - .090, 6.264), (x + .090, 6.264),
                            (x + .069, h), (x, h - .059), (x - .069, h)], .036, .168)
    for s in SIDES:
        b.beam('Cedar', (s * 2.217, .097, 6.226), (s * .063, .097, 9.872), .154, .161)
        b.beam('Spruce', (s * 1.787, .114, 6.455), (s * .486, .114, 7.763), .164, .144)
        b.beam('Spruce', (s * 1.055, .132, 6.484), (s * .348, .132, 7.383), .099, .129)
        b.box('Cedar', s * .833, .07, 7.373, .109, .11, 1.866)
        b.box('Walnut', s * 1.966, .072, 4.944, .173, .171, 2.891)
        b.beam('Walnut', (s * 1.215, .065, 4.131), (s * 1.968, .065, 5.995), .154, .133)
        b.beam('Larch', (s * 1.2, .081, 5.978), (s * 1.936, .081, 4.143), .097, .129)
        window(b, s * .551, 4.985, .843, 1.433, panes=2, rich=False)
    b.box('Walnut', 0, .062, 7.994, .166, .15, 3.281)
    b.box('Walnut', 0, .065, 4.919, .127, .138, 2.453)
    b.box('Larch', 0, .078, 4.082, 2.567, .243, .147)
    b.box('Powder', 0, .158, 4.17, 2.498, .179, .067)
    with b.at(f=.171):
        clock(b, 0, 7.543, .777)


def end_wall(b):
    # The side windows are the first and last views from a moving railcar.
    for s in SIDES:
        window(b, s * 1.424, 1.766, 1.238, 1.694, shutters=True, rich=False)
        window(b, s * 1.424, 4.803, 1.063, 1.5, shutters=True)
        b.beam('Larch', (s * 2.794, .073, 6.412), (s * .083, .073, 9.276), .177, .145)
        b.beam('Larch', (s * 2.19, .053, 6.404), (s * .75, .053, 7.612), .121, .113)
        b.box('Larch', s * .794, .057, 7.244, .119, .117, 1.767)
    b.box('Walnut', 0, .07, 6.376, 6.105, .172, .223)
    b.box('Cedar', 0, .092, 6.296, 5.994, .165, .074)
    b.disk('Larch', 0, .105, 7.523, .535, .151)
    b.disk('Amber', 0, .187, 7.523, .432, .059)
    b.box('Walnut', 0, .225, 7.523, .068, .046, .882)
    b.box('Walnut', 0, .226, 7.523, .882, .054, .068)


def station():
    b = Building('station')
    b.box('Stone', 0, 0, .01, 11, 6, .82)
    b.box('Plaster', 0, 0, 3.401, 10.926, 5.926, 6.165)
    b.box('Larch', 0, 0, .471, 11.048, 6.06, .171)
    b.box('Walnut', 0, 0, 3.372, 11.129, 6.097, .243)
    b.box('Cedar', 0, 0, 3.533, 11.184, 6.144, .096)
    b.box('Walnut', 0, 0, 6.202, 11.141, 6.077, .267)
    # Main ridge runs parallel to the railway.
    with b.at(turn=1):
        gable(b, 2.963, -5.463, 5.463, 6.454, 9.55)
        roof(b, 3.632, -6.063, 6.063, 5.848, 9.644, valley=2.394)
    for s in SIDES:
        with b.at(x=s * 5.463, turn=s):
            end_wall(b)
        for q in SIDES:
            b.box('Walnut', s * 5.373, q * 2.885, 4.865, .264, .255, 2.707)
            for i in range(7):
                length = .317 if i % 2 else .468
                b.box('Brick', s * (5.528 - length / 2), q * (3.027 - length / 2),
                      .745 + i * .392, length, length, .344)
    # A perpendicular, clipped gable sits above the double entrance.
    b.box('Plaster', 0, .087, 3.409, 4.18, 6.092, 6.365)
    gable(b, 2.09, -2.943, 3.133, 6.573, 9.917)
    roof(b, 2.543, -3.746, 3.866, 5.86, 10.166, .261, .201)
    with b.at(f=3.133):
        upper_gable(b)
        door(b, 0, 1.945, 2.427, True)
        for s in SIDES:
            b.box('Walnut', s * 1.664, .061, 1.779, .146, .155, 2.917)
            b.box('Spruce', s * 1.405, .057, 1.931, .226, .127, 1.179)
            b.box('Amber', s * 1.405, .119, 1.938, .147, .041, 1.039)
    with b.at(f=2.963):
        for s in SIDES:
            window(b, s * 3.664, 1.906, 1.932, 1.508, panes=3)
            window(b, s * 3.707, 4.938, 1.367, 1.494, shutters=True)
    with b.at(f=-2.963, turn=2):
        door(b, 0, 1.487, 2.365, True)
        window(b, 0, 4.83, 1.29, 1.523, shutters=True)
        b.box('Iron', 0, .133, 3.384, .072, .275, .075)
        lamp(b, 0, .238, 3.378, .891)
        b.box('Larch', 0, .074, 6.563, 4.129, .171, .18)
        b.box('Cedar', 0, .11, 6.406, 4.124, .148, .084)
        for s in SIDES:
            window(b, s * 3.325, 1.845, 1.48, 1.597, shutters=True, rich=False)
            window(b, s * 3.325, 4.76, 1.285, 1.498, shutters=True, rich=False)
            b.beam('Larch', (s * 1.635, .049, 6.438), (0, .049, 9.448), .127, .149)
        window(b, 0, 7.433, .778, 1.114, rich=False)
    canopy(b)
    chimney(b, -3.765, -.667, 7.295, 10.247, .754)
    chimney(b, 3.955, -.253, 7.346, 10.473, .671)
    return b
