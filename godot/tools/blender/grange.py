"""Skerneside's own pieces: the brick clubhouse, a red telephone box and bluebells. Run like heath.py: python tools/blender/grange.py <folder>."""
import math, random
from shape import Shape, mix, tube, UP
from mathutils import Vector
from arctic import box, pane
V = Vector
BRICK, DARKER, TILE, WHITE, GLASS, STONE, LEAD = (.235, .080, .050), (.17, .058, .040), (.150, .062, .042), (.62, .61, .57), (.016, .032, .052), (.42, .37, .29), (.10, .105, .115)

def slope(s, a, b, c, d, col, thick=.12): # a roof from eaves a, b up to ridge c, d, with its underside, tiled in courses
    n = 9; r = random.Random(round(a.x * 7 + a.y))
    for k in range(n):
        p, q = k / n, (k + 1) / n; lip = UP * .035
        s.face([a.lerp(d, p) + lip, b.lerp(c, p) + lip, b.lerp(c, q), a.lerp(d, q)], mix(col, (.09, .05, .04), r.random() * .45))
    s.face([q - UP * thick for q in (d, c, b, a)], (.30, .29, .27))
    e = (b - a); s.face([a - UP * thick, b - UP * thick, b + UP * .04, a + UP * .04], WHITE)

def hipped(s, x0, x1, y0, y1, eaves, high, over=.5, col=TILE):
    x0, x1, y0, y1 = x0 - over, x1 + over, y0 - over, y1 + over; m = (y0 + y1) / 2; w = (y1 - y0) / 2 * .95; A, B, C, D = V((x0, y0, eaves)), V((x1, y0, eaves)), V((x1, y1, eaves)), V((x0, y1, eaves)); P, Q = V((x0 + w, m, high)), V((x1 - w, m, high))
    slope(s, A, B, Q, P, col); slope(s, C, D, P, Q, col); slope(s, B, C, Q, Q, col); slope(s, D, A, P, P, col); box(s, P.x, Q.x, m - .12, m + .12, high - .05, high + .10, DARKER)

def window(s, x, y, z, w, h, out=-1): # four panes in a white frame, with a stone sill and lintel; it looks along y * out
    a = V((1, 0, 0)) * -out; f = V((0, out * .05, 0)); c = V((x, y, z)) + f
    q = lambda l, r, b, t, o, col: s.face([c + f * o + a * u + UP * v for u, v in ((l, b), (r, b), (r, t), (l, t))], col)
    q(-w - .10, w + .10, -h - .10, h + .10, 0, WHITE); q(-w, w, -h, h, .4, GLASS)
    for k in range(1, 3): u = -w + 2 * w * k / 3; q(u - .035, u + .035, -h, h, .8, WHITE)
    q(-w, w, h * .3, h * .3 + .07, .8, WHITE); q(-w - .22, w + .22, -h - .26, -h - .10, 1.6, STONE); q(-w - .22, w + .22, h + .10, h + .34, .8, STONE)

def club(): # 26 by 12: a long brick front of two storeys with bay windows on to the course, a gabled porch, and a low wing. It looks along -y, which is +z in the game
    s = Shape(); X, Y, E = 9.5, 4.6, 5.6
    box(s, -X, X, -Y, Y, -3, E, BRICK); box(s, -X - .06, X + .06, -Y - .06, Y + .06, -3, .45, DARKER); box(s, -X - .05, X + .05, -Y - .05, Y + .05, 2.85, 3.02, STONE)
    hipped(s, -X, X, -Y, Y, E, 8.4)
    box(s, X, 12.8, -3.2, 4.2, -3, 3.0, BRICK); hipped(s, X - 1.5, 12.8, -3.2, 4.2, 3.0, 5.0, .4) # the wing
    window(s, 11.2, -3.2, 1.7, .9, .7); window(s, 11.2, 4.2, 1.7, .9, .7, 1)
    for x in (-7.4, -4.4, 4.4, 7.4): window(s, x, -Y, 4.35, .85, .62); window(s, x, Y, 4.35, .75, .62, 1); window(s, x, Y, 1.75, .75, .7, 1)
    window(s, 0, -Y, 4.35, .8, .62); window(s, 0, Y, 4.35, .75, .62, 1)
    for x in (-6, 6): # bays, glazed all round, under roofs of lead
        p = [V((x - 2.5, -Y, 0)), V((x - 1.5, -Y - 1.3, 0)), V((x + 1.5, -Y - 1.3, 0)), V((x + 2.5, -Y, 0))]
        for a, b in zip(p, p[1:]):
            d = (b - a).normalized(); f = V((d.y, -d.x, 0)) * .05; s.face([a - UP * 3, b - UP * 3, b + UP * .8, a + UP * .8], BRICK); s.face([a + UP * .8, b + UP * .8, b + UP * 2.75, a + UP * 2.75], WHITE); n = max(round((b - a).length / .85), 1); long = (b - a).length
            for k in range(n): u, v = long * k / n + .07, long * (k + 1) / n - .07; s.face([a + f + d * u + UP * .92, a + f + d * v + UP * .92, a + f + d * v + UP * 2.62, a + f + d * u + UP * 2.62], GLASS)
        t = V((x, -Y, 3.35)); q = [V((x + (c.x - x) * 1.08, -Y + (c.y + Y) * 1.12, 2.75)) for c in p]
        for a, b in zip(q, q[1:]): s.face([a, b, t], LEAD)
    box(s, -1.7, 1.7, -Y - 2.0, -Y, -3, .15, STONE); g = -Y - 2.0 # the porch: white posts and a gable with a clock
    for x in (-1.5, 1.5): box(s, x - .13, x + .13, g + .1, g + .36, .15, 2.7, WHITE)
    P, Q = V((0, g - .2, 4.0)), V((0, -Y, 4.0)); slope(s, V((-2.0, -Y, 2.6)), V((-2.0, g - .2, 2.6)), P, Q, TILE); slope(s, V((2.0, g - .2, 2.6)), V((2.0, -Y, 2.6)), Q, P, TILE)
    s.face([V((-1.75, g, 2.66)), V((1.75, g, 2.66)), V((0, g, 3.9))], WHITE); c = V((0, g - .03, 3.12)); N = 16
    s.face([c + V((math.cos(i / N * math.tau) * .34, 0, math.sin(i / N * math.tau) * .34)) for i in range(N)], (.03, .03, .03)); s.face([c + V((math.cos(i / N * math.tau) * .29, -.01, math.sin(i / N * math.tau) * .29)) for i in range(N)], (.75, .73, .66))
    for a, l in ((.9, .17), (2.3, .25)): d = V((math.cos(a), 0, math.sin(a))); n = V((-d.z, 0, d.x)) * .015; s.face([c + V((0, -.02, 0)) + q for q in (-n, d * l - n, d * l + n, n)], (.03, .03, .03))
    s.face([V((x, -Y - .04, z)) for x, z in ((-1.0, .15), (1.0, .15), (1.0, 2.45), (-1.0, 2.45))], WHITE)
    for x in (-.48, .48): s.face([V((x + u * .40, -Y - .07, z)) for u, z in ((-1, .3), (1, .3), (1, 2.3), (-1, 2.3))], (.030, .085, .055)); s.face([V((x + u * .27, -Y - .09, z)) for u, z in ((-1, 1.25), (1, 1.25), (1, 2.15), (-1, 2.15))], GLASS)
    for x, y in ((-7.2, 0), (7.2, 0)): # chimneys
        box(s, x - .75, x + .75, y - .42, y + .42, 6, 9.7, BRICK); box(s, x - .85, x + .85, y - .52, y + .52, 9.45, 9.7, DARKER)
        for k in (-.4, .4): tube(s, [V((x + k, y, 9.7)), V((x + k, y, 10.3))], [.17, .14], 8, (.30, .13, .07))
    box(s, -11.5, 11.5, -Y - 3.4, -Y - .02, -3, .06, (.33, .31, .28)) # a terrace with benches
    for x in (-4.0, 4.0, -9.4, 9.4):
        for z, y0, y1 in ((.50, -.25, .20), (.80, .22, .27), (.98, .24, .29)): box(s, x - .85, x + .85, -Y - 2.6 + y0, -Y - 2.6 + y1, z - .05, z + .05, (.21, .13, .07))
        for k in (-.75, .75): box(s, x + k - .04, x + k + .04, -Y - 2.85, -Y - 2.35, .06, .95, (.17, .105, .06))
    tube(s, [V((-10.8, -Y - 2.6, 0)), V((-10.8, -Y - 2.6, 9.5))], [.06, .03], 6, WHITE)
    s.save("club")

def phone(): # a telephone box, as at a tenth tee from where one calls in what one wants for lunch
    s = Shape(); red, deep = (.42, .018, .014), (.26, .012, .010); w = .46
    box(s, -w, w, -w, w, -1, .16, deep)
    for x in (-1, 1):
        for y in (-1, 1): box(s, x * w - .06 if x > 0 else -w, w if x > 0 else -w + .06, y * w - .06 if y > 0 else -w, w if y > 0 else -w + .06, .16, 2.12, red)
    box(s, -w, w, -w, w, 2.10, 2.42, red); box(s, -w - .03, w + .03, -w - .03, w + .03, 2.36, 2.44, red)
    for i in range(4): # a low dome
        a, b = i / 4 * math.pi / 2, (i + 1) / 4 * math.pi / 2; p, q = w * math.cos(a), w * math.cos(b); y, z = 2.44 + .17 * math.sin(a), 2.44 + .17 * math.sin(b); c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for k in range(4): (e, f), (g, h) = c[k], c[(k + 1) % 4]; s.face([V((e * p, f * p, y)), V((g * p, h * p, y)), V((g * q, h * q, z)), V((e * q, f * q, z))][:4 if i < 3 else 3], red)
    for k in range(4):
        a = k * math.pi / 2; o = V((math.sin(a), -math.cos(a), 0)); u = V((math.cos(a), math.sin(a), 0)); at = lambda x, z, d: o * d + u * x + UP * z; f = lambda x0, x1, z0, z1, d, c: s.face([at(x0, z0, d), at(x1, z0, d), at(x1, z1, d), at(x0, z1, d)], c)
        f(-.27, .27, 2.18, 2.31, w + .006, (.80, .78, .68)); f(-.21, .21, 2.225, 2.265, w + .012, (.04, .04, .04))
        if k == 2: f(-w + .06, w - .06, .16, 2.10, w - .03, red); continue
        f(-w + .06, w - .06, .16, .52, w - .03, red); f(-w + .06, w - .06, .52, 2.10, w - .035, (.030, .055, .065))
        for x in (-.22, .22): f(x - .017, x + .017, .52, 2.10, w - .02, red)
        for i in range(1, 8): z = .52 + 1.58 * i / 8; f(-w + .06, w - .06, z - .014, z + .014, w - .02, red)
    s.save("phone")

def bluebell(n): # a clump: strap leaves on the ground and stems that nod under their bells
    r = random.Random(20 + n); s = Shape(); blue = [(.125, .120, .40), (.150, .135, .43), (.105, .115, .37)][n]
    for i in range(12):
        a = i * 2.39996 + n; t = math.sqrt((i + .5) / 12) * .30; at = V((math.cos(a) * t, math.sin(a) * t, -.02)); d = V((math.cos(a + r.uniform(-1, 1)), math.sin(a + r.uniform(-1, 1)), 0)); w = V((-d.y, d.x, 0)) * .013; l = r.uniform(.16, .26); g = mix((.045, .105, .030), (.075, .150, .040), r.random())
        m = at + d * l * .5 + UP * l * .62; s.face([at - w, at + w, m + w, m - w], [(*mix(g, (0, 0, 0), .45), 0)] * 2 + [(*g, .4)] * 2); s.face([m - w, m + w, at + d * l + UP * l * .45], [(*g, .4), (*g, .4), (*g, .7)])
    for i in range(10):
        a = i * 2.39996 + .7; t = math.sqrt((i + .5) / 10) * .34; at = V((math.cos(a) * t, math.sin(a) * t, 0)); d = V((math.cos(a * 1.7), math.sin(a * 1.7), 0)); h = r.uniform(.24, .36); w = V((-d.y, d.x, 0)); c = mix(blue, (.24, .20, .50), r.random() * .5)
        s.face([at - w * .005, at + w * .005, at + d * .04 + UP * h], (.060, .100, .045, .5))
        for k in range(4): # bells hang to the side it leans to
            p = at + d * (.03 + .028 * k) + UP * (h * (.98 - .13 * (3 - k)) if k < 3 else h * .99); q = p + d * .03 - UP * .045; e = w * (.021 if k < 3 else .016); s.face([p, q - e, q + e], [(*mix(c, (.05, .05, .2), .3), .6), (*c, .8), (*c, .8)])
            f = d * .016; s.face([p + w * .003, q - f, q + f], [(*mix(c, (.05, .05, .2), .3), .6), (*c, .8), (*mix(c, (.3, .28, .6), .3), .8)])
    s.save(f"bluebell_{n}_leaf")

if __name__ == "__main__":
    club(); phone()
    for n in range(3): bluebell(n)
