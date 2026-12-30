"""Northlight's own pieces: red fishermen's cabins on stilts, the clubhouse, a lighthouse, racks of drying cod and small fishing boats.
Run like heath.py: python tools/blender/arctic.py <folder>. Corners with an alpha of 1 are lit from within (shaders/model.gdshader)."""
import math, random
from shape import Shape, mix, tube, UP
from mathutils import Vector
V = Vector
RED, TRIM, SLATE, WOOD, STONE = (.300, .030, .022), (.62, .61, .57), (.050, .054, .060), (.115, .085, .060), (.12, .115, .11)
DARK, LIT = (.014, .028, .046), (1.0, .56, .20, 1.0)

def box(s, x0, x1, y0, y1, z0, z1, c, top=None, under=False):
    a = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]; b = [(x, y, z1) for x, y, _ in a]
    for k in range(4): m = (k + 1) % 4; s.face([a[k], a[m], b[m], b[k]], c)
    s.face(b, top or c)
    if under: s.face(a[::-1], c)

def pane(s, at, along, up, w, h, c): # a window on a wall: its frame, and the glass in front of it with a cross of bars
    out = along.cross(up)
    def flat(cx, cy, w, h, off, c): m = at + along * cx + up * cy + out * off; s.face([m - along * w - up * h, m + along * w - up * h, m + along * w + up * h, m - along * w + up * h], c)
    flat(0, 0, w + .11, h + .11, .03, TRIM); flat(0, 0, w, h, .045, c); flat(0, 0, .03, h, .06, TRIM); flat(0, h * .25, w, .03, .06, TRIM)

def house(s, X, Y, z0, eaves, ridge, turf, lit, r, windows, doors=(0,), white=True): # its ridge runs along x, its front looks along -y
    box(s, -X, X, -Y, Y, z0, eaves, RED)
    for x in (-1, 1): # gables
        g = [(x * X, -Y * x, eaves), (x * X, Y * x, eaves), (x * X, 0, ridge)]; s.face(g, RED)
        if white:
            for y in (-1, 1): box(s, x * X - .09, x * X + .09, y * Y - .09, y * Y + .09, z0, eaves + .05, TRIM)
    over, lip = .45, .16; roof = (.070, .088, .030) if turf else SLATE; k = (ridge - eaves) / Y
    for y in (-1, 1): # the two sides of the roof, with their thickness, and boards along the gables
        e = lambda x, d, up: V((x * (X + over), y * d, ridge - k * d + up)); D = Y + over
        n = 6 if turf else 1; ds = [D * i / n for i in range(n + 1)]
        for a, b in zip(ds, ds[1:]):
            q = [e(-1, b, lip), e(1, b, lip), e(1, a, lip), e(-1, a, lip)]; s.face(q if y < 0 else q[::-1], mix(roof, (.115, .100, .040), r.random() * .7) if turf else roof)
        q = [e(-1, D, -.10), e(1, D, -.10), e(1, D, lip), e(-1, D, lip)]; s.face(q if y < 0 else q[::-1], TRIM if white else roof)
        q = [e(-1, 0, -.05), e(1, 0, -.05), e(1, D, -.05), e(-1, D, -.05)]; s.face(q if y < 0 else q[::-1], WOOD)
        for x in (-1, 1): q = [e(x, 0, -.10), e(x, D, -.10), e(x, D, lip), e(x, 0, lip)]; s.face(q if y * x > 0 else q[::-1], TRIM)
    m = (z0 + .55 + 1.05)
    for y, o in ((-Y, V((1, 0, 0))), (Y, V((-1, 0, 0)))):
        for i in range(windows):
            x = (i + .5) / windows * 2 * X - X
            if y < 0 and i in doors: at = V((x, y, z0 + 1.05)); f = o.cross(UP); s.face([at + f * .04 + o * a * .52 + UP * b * 1.05 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], TRIM); s.face([at + f * .06 + o * a * .42 + UP * (b * .97 - .02) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (.03, .075, .10)); continue
            pane(s, V((x, y, m)), o, UP, .42, .58, LIT if r.random() < lit else DARK)
    for x, o in ((-X, V((0, -1, 0))), (X, V((0, 1, 0)))):
        for y in (-Y * .45, Y * .45): pane(s, V((x, y, m)), o, UP, .42, .58, LIT if r.random() < lit else DARK)
        if ridge - eaves > 1.7: pane(s, V((x, 0, eaves + .45)), o, UP, .36, .45, LIT if r.random() < lit else DARK)

def cabin(n): # out over the water on stilts, with a quay in front
    s = Shape(); r = random.Random(3 + n); X, Y = [(4.6, 2.9), (3.9, 2.7), (5.4, 3.0)][n]
    house(s, X, Y, .45, 3.0, [5.3, 4.9, 5.5][n], n == 1, .65, r, [4, 3, 5][n], (1,)); box(s, X * .3, X * .3 + .55, -.3, .3, 4.0, [6.1, 5.7, 6.3][n], STONE)
    box(s, -X - .3, X + .3, -Y - 2.4, Y + .2, .25, .45, WOOD, (.175, .145, .115), True)
    for x in range(5):
        for y in (-Y - 2.1, -Y - .2, 0, Y): p = V((-X + x / 4 * 2 * X, y, 0)); tube(s, [p + UP * .3, p - UP * 5], [.11, .13], 5, WOOD)
    for x in range(5): px = -X - .1 + x / 4 * (2 * X + .2); box(s, px - .04, px + .04, -Y - 2.36, -Y - 2.28, .45, 1.35, TRIM)
    box(s, -X - .1, X + .1, -Y - 2.37, -Y - 2.27, 1.30, 1.40, TRIM, None, True); box(s, X * .7, X * .7 + .5, -Y - .6, -Y - .1, .45, 1.0, (.23, .17, .09)); box(s, X * .55, X * .55 + .35, -Y - .55, -Y - .15, .45, .8, (.05, .12, .16)); s.save(f"cabin_{n}")

def hall(): # 26 by 12 metres, the clubhouse
    s = Shape(); r = random.Random(1); house(s, 11.6, 4.6, .5, 3.6, 7.3, True, .85, r, 9, (4,)); box(s, -13, 13, -6, 6, -5, .3, STONE); box(s, -12.6, 12.6, -5.9, 5.9, .3, .5, WOOD, (.175, .145, .115))
    for x in (-6.5, 5.8): box(s, x, x + .7, -.4, .4, 6.4, 8.4, STONE)
    for x in range(13): px = -12.4 + x / 12 * 24.8; box(s, px - .05, px + .05, -5.85, -5.75, .5, 1.45, TRIM) if x != 6 else None
    for a, b in ((-12.4, -1.9), (1.9, 12.4)): box(s, a, b, -5.86, -5.74, 1.40, 1.50, TRIM, None, True)
    s.save("hall")

def lighthouse(): # of red iron, with a white belt, and the keeper's store beside it
    s = Shape(); N = 20
    def ring(z, w): return [V((math.cos(i / N * math.tau) * w, math.sin(i / N * math.tau) * w, z)) for i in range(N)]
    def lathe(rows):
        for (z0, w0, c), (z1, w1, _) in zip(rows, rows[1:]):
            a, b = ring(z0, w0), ring(z1, w1)
            for i in range(N): m = (i + 1) % N; f = [V((math.cos((j + .0) / N * math.tau), math.sin(j / N * math.tau), .1)) for j in (i, i + 1)]; s.face([a[i], a[m], b[m], b[i]], c, None, [f[0], f[1], f[1], f[0]] if abs(z1 - z0) > .3 else None)
    white = (.66, .65, .62); black = (.03, .032, .036)
    lathe([(-4, 4.2, STONE), (.8, 4.0, STONE), (.8, 2.9, RED), (5.6, 2.55, white), (9.6, 2.26, RED), (14.4, 1.95, RED), (14.6, 2.9, black), (14.9, 2.9, black), (14.9, 1.35, white), (15.7, 1.35, LIT), (17.5, 1.35, RED), (17.6, 1.75, RED), (18.7, .9, RED), (19.3, .22, RED), (19.9, .16, RED), (20.0, 0.0, RED)])
    for i in range(10): a = i / 10 * math.tau; p = V((math.cos(a) * 2.8, math.sin(a) * 2.8, 14.9)); tube(s, [p, p + UP * 1.05], [.035, .035], 4, black); q = V((math.cos(a) * 1.37, math.sin(a) * 1.37, 15.7)); tube(s, [q, q + UP * 1.8], [.05, .05], 4, black)
    a, b = ring(15.85, 2.83), ring(15.95, 2.83)
    for i in range(N): m = (i + 1) % N; s.face([a[i], a[m], b[m], b[i]], black); s.face([a[m], a[i], b[i], b[m]], black)
    for z, a in ((3.2, -math.pi / 2), (7.4, -math.pi / 2), (11.8, -math.pi / 2), (7.4, 0), (11.8, 2.4)):
        w = 2.9 - (z - .8) * .0705 + .02; o = V((math.cos(a), math.sin(a), 0)); pane(s, o * w + UP * z, V((-math.sin(a), math.cos(a), 0)), UP, .30, .46, LIT if z > 7 else DARK)
    s.save("lighthouse")

def rack(): # cod, hung up by the tail in pairs
    s = Shape(); r = random.Random(8); grey = (.20, .17, .14)
    for x in (-6, -3, 0, 3, 6):
        for y in (-1, 1): tube(s, [V((x, y * 2.9, -.6)), V((x, y * -.25, 5.1))], [.075, .05], 5, grey)
        tube(s, [V((x, -1.9, 1.75)), V((x, 1.9, 1.75))], [.05, .05], 4, grey)
    for z, y in ((4.8, 0), (3.6, .9), (3.6, -.9), (2.45, 1.55), (2.45, 0), (2.45, -1.55)): tube(s, [V((-6.5, y, z)), V((6.5, y, z + r.uniform(-.05, .05)))], [.045, .045], 4, grey)
    for z, y in ((3.6, .9), (3.6, -.9), (2.45, 1.55), (2.45, 0), (2.45, -1.55)):
        for i in range(34):
            x = -6.2 + i * .375 + r.uniform(-.06, .06); long = r.uniform(.62, .85); c = mix((.36, .31, .22), (.22, .18, .13), r.random()); t = r.uniform(-.5, .5) + math.pi / 2; w = V((math.cos(t), math.sin(t), 0)) * .10
            for side in (-1, 1):
                p = V((x, y + side * .07, z)); q = [p - w * .25, p + w * .25, p + w - UP * long * .75, p - UP * long, p - w - UP * long * .75]; s.face(q, c); s.face(q[::-1], mix(c, (0, 0, 0), .15))
    s.save("rack")

def boat(n): # nine metres, its bow towards +x, floating at 0
    s = Shape(); hull = [(.66, .66, .62), (.035, .105, .20)][n]; under = (.20, .035, .025); band = [(.035, .10, .24), (.62, .60, .55)][n]
    rows = []
    for i in range(11):
        u = i / 10; x = -4.4 + 9.0 * u; w = 1.45 * (1 - max(u - .45, 0) ** 2 * 3.25) * (.86 + .14 * min(u * 4, 1)); top = .95 + .75 * u ** 2.4; keel = -.62 + .55 * max(u - .75, 0) / .25
        rows.append([V((x - (.0 if u < .9 else .35), 0, keel)), V((x - (0 if u < .9 else .2), w * .62, -.32 + .3 * max(u - .8, 0))), V((x, w * .92, .12 + .1 * u)), V((x, w * .99, top - .28)), V((x, w, top - .12)), V((x, max(w - .10, 0), top - .12)), V((x, max(w - .16, 0), .42))])
    cols = [under, under, hull, band, TRIM, WOOD]
    for a, b in zip(rows, rows[1:]):
        for k in range(6):
            q = [a[k], b[k], b[k + 1], a[k + 1]]; s.face(q[::-1], cols[k]); s.face([V((p.x, -p.y, p.z)) for p in q], cols[k])
        s.face([a[6], b[6], V((b[6].x, -b[6].y, .42)), V((a[6].x, -a[6].y, .42))][::-1], (.16, .125, .09))
    a = rows[0]; s.face([V((p.x, p.y, p.z)) for p in a[:5]] + [V((p.x, -p.y, p.z)) for p in a[:5][::-1][:-1]], hull)
    box(s, .1, 2.2, -.88, .88, .42, 2.45, TRIM); box(s, -.05, 2.4, -1.02, 1.02, 2.45, 2.55, band, None, True)
    for x, o in ((2.2, V((0, 1, 0))), (.1, V((0, -1, 0)))):
        for y in (-.42, .42): pane(s, V((x, y, 1.98)), o, UP, .28, .24, LIT if x > 1 else DARK)
    for y, o in ((-.88, V((1, 0, 0))), (.88, V((-1, 0, 0)))): pane(s, V((1.15, y, 1.98)), o, UP, .55, .24, LIT)
    tube(s, [V((.4, 0, 2.5)), V((.3, 0, 5.0))], [.05, .03], 5, WOOD); tube(s, [V((-3.9, 0, .4)), V((-3.9, 0, 2.7))], [.05, .035], 5, WOOD); tube(s, [V((.32, 0, 4.7)), V((-3.9, 0, 2.7))], [.012, .012], 3, WOOD); tube(s, [V((.32, 0, 4.7)), V((4.5, 0, 1.7))], [.012, .012], 3, WOOD)
    s.face([V((.26, .08, 4.85)), V((.10, .08, 4.85)), V((.10, .08, 5.05)), V((.26, .08, 5.05))], LIT); box(s, -3.0, -2.1, -.5, .4, .42, .95, (.55, .20, .03)); box(s, -1.8, -1.1, -.2, .7, .42, .8, (.04, .14, .17))
    for x in (-2.6, 0, 2.2):
        for y in (-1, 1): p = V((x, y * 1.60, .35)); tube(s, [p + UP * .22, p, p - UP * .22], [.05, .17, .05], 7, (.60, .17, .04))
    s.save(f"boat_{n}")

if __name__ == "__main__":
    for n in range(3): cabin(n)
    hall(); lighthouse(); rack(); boat(0); boat(1)
