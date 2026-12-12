"""Joinery, slate roofs and masonry shared by the five stops."""
from math import cos, sin, tau

SIDES = (-1, 1)


def roof(b, half, rear, front, eave, peak, cut=0, snow=.18, boards=True, valley=0, trim_right=0):
    """A pitched roof with an optional clipped hip above the front gable.

    The two main planes and the triangular hip share their contact edges. All
    three faces have a separate layer of packed snow over the slate decking.
    """
    drop = (peak - eave) / half
    clip = min(half * cut * 1.24, (front - rear) * .32)
    tip = half * cut
    top = peak - tip * drop

    def panel(plane):
        b.slab('Slate', plane, (0, 0, -.16))
        b.slab('Powder', plane, (0, 0, snow))

    eaves = eave
    for s in SIDES:
        trim = trim_right if s == 1 else 0
        edge = (half - trim) * s
        eave = eaves + trim * drop
        face = [(0, rear, peak), (edge, rear, eave), (edge, front, eave)]
        if cut:
            face.append((s * tip, front, top))
        face.append((0, front - clip, peak))
        if valley:
            # Stop the two roof wings just under a transverse gable. A continuous
            # main eave here would obscure the timber frieze above the windows.
            assert not cut
            for sign, end in ((-1, rear), (1, front)):
                panel([(0, end, peak), (edge, end, eave),
                       (edge, sign * valley, eave), (0, sign * .1, peak)])
            runs = ((rear, -valley), (valley, front))
        else:
            panel(face)
            runs = ((rear, front),)
        for start, finish in runs:
            mid = (start + finish) * .5
            size = finish - start
            b.box('Walnut', edge * .989, mid, eave - .14, .14, size + .01, .20)
            b.box('Frost', edge, mid, eave + .028, .075, size + .04, snow * .65)
        length = front - rear
        # Snow settles unevenly at the free ends of the rafters.
        count = max(3, round(length / .71))
        for i in range(count):
            if (i * 3 + count) % 7 in (2, 4):
                continue
            d = rear + (i + .5) * length / count
            if valley and abs(d) < valley + .21:
                continue
            thick = .10 + .025 * ((i * 5 + count) % 4)
            b.box('Powder', edge, d, eave + .034, .13, .32 + .065 * (i % 3), thick, .05)
        if boards:
            for i in range(count + 1):
                d = rear + .14 + i * (length - .28) / count
                if valley and abs(d) < valley:
                    continue
                b.beam('Larch', (edge * .75, d, eave + (peak - eave) * .25 - .215),
                       (edge * .976, d, eave - .155), .117, .109)
        for f, end, high, sign in ((front, tip, top, 1), (rear, 0, peak, -1)):
            # Exposed bargeboards, with a narrow ochre edge visible from below.
            d = f + sign * .009
            b.beam('Larch', (edge, d, eave - .173), (end * s, d, high - .173), .184, .127)
            b.beam('Cedar', (edge, d + sign * .067, eave - .199),
                   (end * s, d + sign * .067, high - .199), .056, .031)
    if cut:
        panel([(0, front - clip, peak), (tip, front, top), (-tip, front, top)])
        b.box('Larch', 0, front + .007, top - .146, tip * 2 + .12, .14, .2)
        b.box('Cedar', 0, front + .079, top - .187, tip * 2 + .12, .02, .05)


def gable(b, half, rear, front, eave, peak, mat='Walnut'):
    b.profile(mat, [(-half, eave), (half, eave), (0, peak)], rear, front)


def chimney(b, x, f, base, top, width=.59):
    b.box('Brick', x, f, (top + base) / 2, width, width * .8, top - base)
    b.box('Walnut', x, f, top - .32, width + .055, width * .8 + .055, .074)
    b.box('Brick', x, f, top - .128, width + .139, width * .8 + .139, .2)
    b.box('Slate', x, f, top, width + .193, width * .8 + .193, .09)
    b.box('Powder', x, f, top + .084, width + .225, width * .8 + .22, .116, .067)
    b.box('Iron', x, f, top + .144, width * .57, width * .43, .013)
    for i, d in enumerate((.52, .87, 1.26)):
        if top - d > base:
            b.box('Larch', x + (-1) ** i * width * .25, f + width * .4,
                  top - d, width * .45, .012, .094)


def window(b, x, h, w=1.1, t=1.52, *, shutters=False, panes=2, rich=True, cold=False):
    """Fit a glazed frame on the current wall plane, centred at (x, h)."""
    glass = 'Iron' if cold else 'Amber'
    b.box('Walnut', x, .018, h, w + .157, .125, t + .164)
    b.box('Ivory' if rich else 'Larch', x, .072, h, w + .067, .071, t + .067)
    b.box(glass, x, .112, h, w - .061, .031, t - .069)
    for i in range(1, panes):
        b.box('Walnut', x + w * (i / panes - .5), .141, h, .052, .063, t - .039)
    b.box('Walnut', x, .148, h + t * .152, w - .025, .053, .052)
    if rich:
        b.box('Larch', x, .068, h + t * .5 + .11, w + .356, .205, .108)
        b.box('Cedar', x, .125, h + t * .5 + .19, w + .41, .15, .076)
    b.box('Larch', x, .073, h - t * .5 - .115, w + .327, .29, .129)
    b.box('Powder', x, .168, h - t * .5 - .049, w + .286, .153, .077, .018)
    if shutters:
        sw = min(w * .43, .455)
        for s in SIDES:
            u = x + s * (w / 2 + .11 + sw / 2)
            b.box('Spruce', u, .051, h, sw, .112, t + .05)
            for sign in SIDES:
                b.box('Verdigris', u, .114, h + sign * t * .37, sw - .029, .028, .095)
            if rich:
                b.beam('Verdigris', (u - s * sw * .37, .113, h - t * .35),
                       (u + s * sw * .37, .113, h + t * .35), .057, .023)
                b.box('Iron', u - s * sw * .29, .14, h + t * .37, .098, .032, .046)


def door(b, x, width=1.25, height=2.40, double=False):
    bottom = .151
    middle = bottom + height / 2
    b.box('Walnut', x, .019, middle, width + .25, .143, height + .161)
    b.box('Larch', x, .085, middle, width + .135, .1, height + .045)
    b.box('Spruce', x, .137, middle, width, .054, height)
    pieces = 2 if double else 1
    w = width / pieces
    for i in range(pieces):
        center = x - width / 2 + (i + .5) * w
        b.box('Walnut', center, .163, bottom + height * .64, w - .116, .043, height * .566)
        b.box('Amber', center, .188, bottom + height * .64, w - .215, .021, height * .52)
        b.box('Spruce', center, .207, bottom + height * .64, .037, .033, height * .52)
        b.box('Spruce', center, .212, bottom + height * .73, w - .2, .034, .047)
        b.box('Verdigris', center, .171, bottom + height * .19, w - .134, .035, height * .225)
        b.box('Spruce', center, .189, bottom + height * .19, w - .207, .018, height * .185)
        b.box('Brass', center + (-1) ** i * (w / 2 - .079), .219, 1.09, .052, .076, .261)
    b.box('Stone', x, .172, .107, width + .349, .48, .214, .04)
    b.box('Larch', x, .071, bottom + height + .117, width + .489, .207, .153)


def clock(b, x, h, radius, detailed=True):
    """A convex brass rim around an ivory clock, set just before five."""
    n = 32 if detailed else 20
    b.disk('Iron', x, .054, h, radius * 1.105, .159, n)
    b.disk('Brass', x, .144, h, radius * 1.032, .104, n)
    b.disk('Opal', x, .204, h, radius * .905, .071, n)
    for i in range(12):
        angle = i * tau / 12
        u, v = cos(angle) * radius, sin(angle) * radius
        start = .60 if i % 3 == 0 else .714
        b.beam('Iron', (x + start * u, .248, h + start * v),
               (x + .847 * u, .248, h + .847 * v), radius * .071, .024)
    for angle, length, width, f in ((-.97, .571, .109, .276), (2.36, .744, .071, .308)):
        u, v = cos(angle) * radius, sin(angle) * radius
        b.beam('Iron', (x - .1 * u, f, h - .1 * v), (x + u * length, f, h + v * length),
               radius * width, .03)
    b.disk('Brass', x, .352, h, radius * .112, .092, 10)


def lamp(b, x, f, top, size=1):
    with b.at(x, f, top):
        b.box('Iron', 0, 0, -.075 * size, .054, .054, .198 * size)
        b.lathe('Spruce', 0, 0, [(-.242 * size, .215 * size), (-.136 * size, .09 * size)], 8)
        b.lathe('Opal', 0, 0, [(-.526 * size, .102 * size), (-.231 * size, .159 * size)], 8)
        b.lathe('Iron', 0, 0, [(-.567 * size, .13 * size), (-.52 * size, .135 * size)], 8)


def porch_post(b, x, f, top, width=.18, braces=SIDES):
    b.box('Stone', x, f, .218, width + .165, width + .165, .438, .035)
    b.box('Walnut', x, f, top / 2 + .129, width, width, top - .258)
    b.box('Larch', x, f, .48, width + .091, width + .091, .105)
    b.box('Spruce', x, f, top - .248, width + .09, width + .09, .224)
    b.box('Cedar', x, f, top - .374, width + .116, width + .116, .066)
    b.box('Walnut', x, f, top - .06, width + .26, width + .103, .14)
    for s in braces:
        b.beam('Larch', (x, f, top - .77), (x + s * .69, f, top - .022), .123, width * .82)


def bench(b, x, f, width):
    for s in SIDES:
        u = x + s * (width * .5 - .19)
        b.box('Iron', u, f, .268, .109, .434, .409)
        b.beam('Iron', (u, f - .143, .38), (u, f - .236, 1.059), .069)
    for i in range(3):
        b.box('Larch', x, f + (i - 1) * .165, .535, width, .149, .083)
        b.box('Larch', x, f - .179 - i * .018, .724 + i * .143, width, .052, .122)


def arcade(b, x, width, spring, base, mat='Ivory'):
    """A glazed arch with a transom and radiating fanlight bars."""
    radius = width * .5
    contour = [(x - radius, base), (x + radius, base)] + [
        (x + radius * cos(i * tau / 24), spring + radius * sin(i * tau / 24))
        for i in range(13)]
    b.profile('Amber', contour, -.025, .078)
    b.arc(mat, x, .12, spring, radius - .015, radius + .163, .166)
    b.arc('Walnut', x, .136, spring, radius - .098, radius, .065)
    b.box('Walnut', x, .132, spring, width - .075, .101, .088)
    for s in SIDES:
        b.box(mat, x + s * (radius + .076), .115, (spring + base) / 2,
              .192, .184, spring - base)
        b.box(mat, x + s * (radius + .076), .137, spring, .293, .22, .106)
        b.box('Walnut', x + s * (radius - .04), .145, (spring + base) / 2,
              .107, .087, spring - base)
    for sign in (-1, 0, 1):
        angle = tau / 4 + sign * tau / 8
        b.beam('Walnut', (x, .119, spring),
               (x + radius * cos(angle), .119, spring + radius * sin(angle)), .046, .069)
        b.box('Walnut', x + sign * radius * .48, .11, (spring + base) / 2,
              .049, .075, spring - base)
    b.box('Walnut', x, .139, (spring + base) / 2, width, .081, .064)
    b.box(mat, x, .127, base - .053, width + .52, .272, .145)
    b.box('Powder', x, .192, base + .026, width + .443, .226, .067)
