"""Shearwater's own pieces: sheep, a woolshed for a clubhouse, a hay barn and a wind pump. Run like heath.py: python tools/blender/downs.py <folder>."""
import math, random
from shape import Shape, mix, tube, UP
from mathutils import Vector
from savanna import beast, both
from arctic import box, pane
V = Vector
IRON, RUST, ROOF, POST, WHITE, DARK = (.235, .070, .042), (.17, .062, .034), (.36, .38, .385), (.17, .135, .10), (.60, .59, .55), (.014, .028, .046)

def roof(s, X, Y, eaves, ridge, over=.4, y0=0.0): # of iron sheets, some of them newer than others; its ridge runs along x
    r = random.Random(4); n = 13
    for y in (-1, 1):
        for i in range(n):
            a, b = [(k / n * 2 - 1) * (X + over) for k in (i, i + 1)]; k = (ridge - eaves) / Y; q = [V((a, y0 + y * (Y + over), eaves - k * over + .06)), V((b, y0 + y * (Y + over), eaves - k * over + .06)), V((b, y0, ridge + .06)), V((a, y0, ridge + .06))]
            s.face(q if y < 0 else q[::-1], mix(ROOF, (.25, .115, .065), max(r.random() * 1.3 - .55, 0))); s.face([p - UP * .08 for p in (q[::-1] if y < 0 else q)], (.10, .09, .08))
    box(s, -X - over, X + over, y0 - .14, y0 + .14, ridge + .02, ridge + .14, ROOF)

def woolshed(): # 26 by 12 metres, as the clubhouse it stands for: on piles, with a ramp for the sheep and a porch for golfers
    s = Shape(); X, Y, E, R = 11.5, 4.4, 4.1, 7.0; box(s, -X, X, -Y, Y, .7, E, IRON); box(s, -X + .3, X - .3, -Y + .3, Y - .3, -4, .7, (.05, .045, .04))
    for x in (-1, 1): s.face([V((x * X, -Y * x, E)), V((x * X, Y * x, E)), V((x * X, 0, R))], IRON)
    roof(s, X, Y, E, R)
    for i in range(9):
        for y in (-Y, Y): px = -X + .1 + i / 8 * (2 * X - .2); box(s, px - .1, px + .1, y - .1, y + .1, -4, .7, POST)
    box(s, -X, X, -Y - 1.9, -Y, .5, .7, POST, (.24, .20, .16), True) # the porch, and its own roof
    q = [V((-X - .3, -Y - 2.1, 3.05)), V((X + .3, -Y - 2.1, 3.05)), V((X + .3, -Y, 3.75)), V((-X - .3, -Y, 3.75))]; s.face(q, ROOF); s.face([p - UP * .07 for p in q[::-1]], (.12, .11, .10))
    for i in range(9): px = -X + .1 + i / 8 * (2 * X - .2); box(s, px - .07, px + .07, -Y - 1.85, -Y - 1.71, -4, 3.1, POST)
    for x, w in ((-8.6, 0), (-5.6, 0), (-2.6, 1), (2.6, 1), (5.6, 0), (8.6, 0)):
        if w: s.face([V((x + a * 1.1, -Y - .04, .7 + b)) for a, b in ((-1, 0), (1, 0), (1, 2.2), (-1, 2.2))], WHITE); s.face([V((x + a * .98, -Y - .06, .75 + b)) for a, b in ((-1, 0), (1, 0), (1, 2.03), (-1, 2.03))], (.055, .095, .075))
        else: pane(s, V((x, -Y, 2.0)), V((1, 0, 0)), UP, .85, .55, DARK)
    for x in (-9, -5, -1, 3, 7): pane(s, V((x, Y, 2.7)), V((-1, 0, 0)), UP, .6, .4, DARK)
    for x, o in ((-X, V((0, -1, 0))), (X, V((0, 1, 0)))):
        pane(s, V((x, 0, 5.2)), o, UP, .5, .4, DARK); f = o.cross(UP) * .05; s.face([V((x, 0, 0)) + f + o * a + UP * b for a, b in ((-1.7, .7), (1.7, .7), (1.7, 3.7), (-1.7, 3.7))], RUST)
        for a, b, c, d in ((-1.7, .8, 1.7, 3.6), (1.7, .8, -1.7, 3.6)): p, q = V((x, 0, b)) + f * 1.6 + o * a, V((x, 0, d)) + f * 1.6 + o * c; n = (q - p).cross(f).normalized() * .07; s.face([p - n, q - n, q + n, p + n], WHITE); s.face([p + n, q + n, q - n, p - n], WHITE)
    ramp = [V((X, -1.2, .7)), V((X, 1.2, .7)), V((X + 4.6, 1.2, -.3)), V((X + 4.6, -1.2, -.3))]; s.face(ramp[::-1], (.24, .20, .16)); s.face(ramp, POST)
    for y in (-1.2, 1.2):
        for k in range(4): p = V((X + .1 + k * 1.45, y, .68 - k * .315)); tube(s, [p - UP * 2, p + UP * 1.1], [.06, .06], 5, POST)
        for h in (.45, .95): tube(s, [V((X + .1, y, .68 + h)), V((X + 4.45, y, -.27 + h))], [.04, .04], 4, POST)
    N = 16; a, b = [[V((-X - 2.1 + math.cos(i / N * math.tau) * 1.6, 2.2 + math.sin(i / N * math.tau) * 1.6, z)) for i in range(N)] for z in (-4, 3.0)] # a water tank
    for i in range(N): m = (i + 1) % N; s.face([a[i], a[m], b[m], b[i]], (.37, .36, .33)); s.face([b[i], b[m], V((-X - 2.1, 2.2, 3.35))], (.33, .32, .30))
    s.save("woolshed")

def shed(): # a hay barn, 12 by 9, open in front
    s = Shape(); r = random.Random(2); X, Y, E, R = 6, 4.2, 3.9, 5.6; rough = (.215, .19, .16)
    for q in ([(-X, Y), (X, Y)], [(-X, -Y), (-X, Y)], [(X, Y), (X, -Y)]):
        (ax, ay), (bx, by) = q; f = [V((ax, ay, -4)), V((bx, by, -4)), V((bx, by, E)), V((ax, ay, E))]; s.face(f, IRON); s.face(f[::-1], mix(IRON, (0, 0, 0), .45))
    for x in (-1, 1): g = [V((x * X, -Y * x, E)), V((x * X, Y * x, E)), V((x * X, 0, R))]; s.face(g, IRON); s.face(g[::-1], mix(IRON, (0, 0, 0), .45))
    roof(s, X, Y, E, R, .5)
    for x in (-X, -2, 2, X): box(s, x - .13, x + .13, -Y - .13, -Y + .13, -4, E, rough)
    for x in range(4): # round bales
        for z in range(2 if x < 3 else 1):
            c = V((-4.2 + x * 1.62 + z * .8, 1.4, .75 + z * 1.35)); N = 12
            for d in (0, 1): ring = [c + V((math.cos(i / N * math.tau) * .8, -1.6 * d + 1.0, math.sin(i / N * math.tau) * .8)) for i in range(N)]; a = ring if d == 0 else a; b = ring
            for i in range(N): m = (i + 1) % N; s.face([a[m], a[i], b[i], b[m]], mix((.42, .33, .14), (.30, .235, .11), r.random()))
            s.face(b, (.36, .275, .12))
    s.save("shed")

def pump(): # a wind pump over a trough
    s = Shape(); iron = (.33, .34, .34); H = 9.0
    for x in (-1, 1):
        for y in (-1, 1): tube(s, [V((x * 1.25, y * 1.25, -.6)), V((x * .12, y * .12, H))], [.06, .04], 4, iron)
    for k in range(1, 5):
        z = H * k / 5.2; w = 1.25 - 1.13 * (z + .6) / (H + .6); c = [V((w, w, z)), V((-w, w, z)), V((-w, -w, z)), V((w, -w, z))]
        for i in range(4): tube(s, [c[i], c[(i + 1) % 4]], [.03, .03], 4, iron)
    hub = V((0, -.55, H + .2)); tube(s, [hub + V((0, -.12, 0)), V((0, .5, H + .2)), V((0, 2.1, H + .25))], [.10, .07, .04], 6, iron)
    for i in range(18): # the wheel
        a = i / 18 * math.tau; o = V((math.cos(a), 0, math.sin(a))); t = V((-math.sin(a), 0, math.cos(a))); q = [hub + o * .45 - t * .06, hub + o * 1.55 - t * .20 + V((0, -.09, 0)), hub + o * 1.55 + t * .20 + V((0, .09, 0)), hub + o * .45 + t * .06]; s.face(q, iron); s.face(q[::-1], mix(iron, (0, 0, 0), .2))
    for w in (.75, 1.35):
        for i in range(18): a, b = i / 18 * math.tau, (i + 1) / 18 * math.tau; tube(s, [hub + V((math.cos(a) * w, .04, math.sin(a) * w)), hub + V((math.cos(b) * w, .04, math.sin(b) * w))], [.02, .02], 3, iron)
    f = [V((0, 1.5, H + .1)), V((0, 2.7, H - .35)), V((0, 2.7, H + .95)), V((0, 1.5, H + .45))]; s.face(f, RUST); s.face(f[::-1], RUST)
    N = 14; a, b = [[V((3.0 + math.cos(i / N * math.tau) * 1.3, math.sin(i / N * math.tau) * 1.3, z)) for i in range(N)] for z in (-1, .6)]
    for i in range(N): m = (i + 1) % N; s.face([a[i], a[m], b[m], b[i]], (.36, .35, .32))
    s.face([p - UP * .1 for p in b], (.02, .035, .045)); s.save("pump")

def sheep():
    dark = (.015, .012, .010); face = (.045, .038, .034)
    beast("sheep", [("ball", (0, -.02, .64), (.265, .50, .27)), ("ball", (0, .26, .67), (.23, .25, .25)), ("ball", (0, -.30, .66), (.255, .25, .26)), ("tube", [(0, .36, .74), (0, .52, .88), (0, .58, .93)], [.20, .145, .115]), ("tube", [(0, .56, .95), (0, .70, .90), (0, .82, .81)], [.095, .078, .052])]
        + both(lambda x: ("ball", (x * .135, .56, .965), (.075, .022, .034), (0, x * .35, 0))) + both(lambda x: ("tube", [(x * .13, .27, .52), (x * .125, .28, .28), (x * .125, .27, .03)], [.085, .036, .034])) + both(lambda x: ("tube", [(x * .13, -.32, .54), (x * .125, -.31, .32), (x * .125, -.34, .03)], [.105, .042, .034])),
        .016, 2400, [(-.125, .27, .25, .16), (.125, .27, .75, .16), (-.125, -.33, 0, .17), (.125, -.33, .5, .17)], .48, ((0, .34, .74), (0, .60, .93), .66, .42), (.60, .56, .47), both(lambda x: ([(x * .066, .665, .935), (x * .082, .665, .935)], [.014, .006], dark, 5)) + [([(0, -.52, .72), (0, -.58, .60), (0, -.57, .46)], [.045, .04, .03], (.56, .52, .44), 6)])

if __name__ == "__main__": woolshed(); shed(); pump(); sheep()
