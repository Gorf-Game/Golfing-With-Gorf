"""Sakurane's own pieces: cherry trees in blossom, black pines like those of a Japanese garden, a torii gate, a pagoda, stone lanterns and a volcano with snow on it.
Run like heath.py: python tools/blender/sakura.py <folder>. It also draws assets/textures/leaf_cherry.png."""
import math, pathlib, random, sys
from shape import Shape, mix, OUT # (this brings in Blender, so it comes first)
from mathutils import Vector
UP = Vector((0, 0, 1)); SQUARE = [(0, 0), (1, 0), (1, 1), (0, 1)]

def tube(s, pts, radii, sides, col): # rounded, with its bark twice round it and a turn every metre and a half
    side = None; rows = []; far = 0.0
    for k, p in enumerate(pts):
        way = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized(); side = way.orthogonal().normalized() if side is None else (side - way * side.dot(way)).normalized(); other = way.cross(side); far += (p - pts[k - 1]).length if k else 0
        rows.append([(p + (side * math.cos(a) + other * math.sin(a)) * radii[k], side * math.cos(a) + other * math.sin(a), (i / sides * 2, far / 1.5)) for i in range(sides + 1) for a in [i / sides * math.tau]])
    for a, b in zip(rows, rows[1:]):
        for i in range(sides): q = [a[i], a[i + 1], b[i + 1], b[i]]; s.face([v[0] for v in q], col, [v[2] for v in q], [v[1] for v in q])

def card(s, at, out, size, r, shade, normal): # a square of leaves that looks this way
    a = out.orthogonal().normalized(); b = out.cross(a); t = r.uniform(0, math.tau); u, v = (a * math.cos(t) + b * math.sin(t)) * size / 2, (b * math.cos(t) - a * math.sin(t)) * size / 2
    s.face([at - u - v, at + u - v, at + u + v, at - u + v], (shade, shade, shade), SQUARE, [normal] * 4)

def cherry(n):
    r = random.Random(90 + n); wood, leaf = Shape(), Shape(); bark = (.30, .25, .24); mid = Vector((0, 0, 4.0)); tips = []
    def grow(p, way, long, thick, depth):
        joints = [5, 4, 4, 3][depth]; pts, rad = [p.copy()], [thick * (1.35 if depth == 0 else 1)]
        for k in range(joints): way = (way + Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.5, .6))) * [.10, .20, .26, .30][depth] + UP * [0, .02, .0, -.05][depth]).normalized(); p = p + way * long / joints; pts.append(p.copy()); rad.append(thick * (1 - .55 * (k + 1) / joints))
        tube(wood, pts, rad, [9, 6, 4, 3][depth], bark)
        if depth == 3: tips.append(pts); return
        if depth == 2: tips.append(pts[2:])
        many = [[4, 5, 4][n], 3, 3, 0][depth]; turn = r.uniform(0, math.tau)
        for i in range(many):
            a = turn + i * math.tau / many + r.uniform(-.35, .35); at = pts[-1] if i < many - 1 or depth == 0 else pts[-2]
            if depth == 0: new = Vector((math.cos(a), math.sin(a), r.uniform(.45, .85)))
            else: side = Vector((math.cos(a), math.sin(a), .1)); new = way * 1.0 + side * r.uniform(.55, .95)
            grow(at, new.normalized(), long * [1.45, .72, .66][depth] * r.uniform(.85, 1.15) if depth else r.uniform(2.3, 3.0), thick * [.52, .52, .5][depth], depth + 1)
    grow(Vector((0, 0, -.4)), Vector((r.uniform(-.15, .15), r.uniform(-.15, .15), 1)).normalized(), 2.5, .27, 0)
    spots = [p for t in tips for p in t[1:]]; r.shuffle(spots)
    for i in range(300): # squares of blossom along the twigs, thicker than leaves ever are
        p = spots[i % len(spots)] + Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.6, .8))) * .42; out = p - mid; out.z *= 1.3; d = min(out.length / 4.2, 1); out.normalize(); face = (out + Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))) * .8).normalized()
        card(leaf, p, face, r.uniform(1.15, 1.65), r, .30 + .24 * d + .05 * max(out.z, 0), (out + UP * .35).normalized())
    wood.save(f"cherry_{n}_wood"); leaf.save(f"cherry_{n}_leaf")

def kuro(n): # leaning and bent by the sea wind, its needles in flat clouds
    r = random.Random(20 + n); wood, leaf = Shape(), Shape(); bark = (.30, .27, .26); lean = [.5, -.35, .7][n]; high = [8.2, 7.0, 8.8][n]; pts = []
    for k in range(9): u = k / 8; pts.append(Vector((lean * 2.2 * u + .55 * math.sin(u * 6 + n), .45 * math.sin(u * 4.2 + 2 * n), -.4 + u * (high + .4))))
    foot = pts[0].copy(); pts = [Vector((p.x - foot.x, p.y - foot.y, p.z)) for p in pts]; tube(wood, pts, [.34 * (1 - .78 * k / 8) for k in range(9)], 8, bark)
    clouds = [(pts[-1] + UP * .3, 1.75)]
    for i in range([7, 6, 8][n]):
        u = .34 + .60 * i / 7; k = u * 8; a, b = pts[int(k)], pts[min(int(k) + 1, 8)]; p = a.lerp(b, k - int(k)); turn = i * 2.4 + n; out = Vector((math.cos(turn), math.sin(turn), 0)); long = (3.3 - 2.0 * (u - .34)) * r.uniform(.8, 1.1)
        q = [p, p + out * long * .4 + UP * .10, p + out * long * .75 + UP * .05 + Vector((-out.y, out.x, 0)) * .25, p + out * long + UP * .38]; tube(wood, q, [.13, .10, .07, .03], 5, bark); clouds.append((q[-1], r.uniform(1.15, 1.6)))
        if i % 2 == 0: e = q[2] + (out * .4 + Vector((-out.y, out.x, 0)) * r.choice([-1, 1])) * 1.1 + UP * .25; tube(wood, [q[1], (q[1] + e) / 2 + UP * .05, e], [.08, .05, .03], 4, bark); clouds.append((e, r.uniform(.85, 1.15)))
    for at, wide in clouds:
        for i in range(int(13 * wide)):
            a, t = i * 2.39996, math.sqrt((i + .5) / int(13 * wide)); p = at + Vector((math.cos(a) * t * wide, math.sin(a) * t * wide, .42 * (1 - t * t) + r.uniform(-.10, .10))); face = Vector((math.cos(a) * t * .8 + r.uniform(-.4, .4), math.sin(a) * t * .8 + r.uniform(-.4, .4), .9)).normalized()
            card(leaf, p, face, r.uniform(1.15, 1.5), r, .36 + .20 * (1 - t) + r.uniform(-.04, .04), (face + UP * .4).normalized())
    wood.save(f"kuro_{n}_wood"); leaf.save(f"kuro_{n}_leaf")

def box(s, x0, x1, y0, y1, z0, z1, col, top=None, taper=0.0):
    a = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]; b = [(x0 + taper, y0 + taper, z1), (x1 - taper, y0 + taper, z1), (x1 - taper, y1 - taper, z1), (x0 + taper, y1 - taper, z1)]
    for k in range(4): m = (k + 1) % 4; s.face([a[k], a[m], b[m], b[k]], col)
    s.face(b, top or col); s.face(a[::-1], col)
def eaves(s, half, z, rise, inner, col, under, thick=.22, curl=.35, y=None): # a roof that turns up at its corners
    N = 6; hy = y or half; c = [(-half, -hy), (half, -hy), (half, hy), (-half, hy)]; i = inner / half; edge = lambda k, t: (lambda a, b, u: Vector((a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u, z + curl * abs(2 * u - 1) ** 3)))(c[k], c[(k + 1) % 4], t)
    for k in range(4):
        for j in range(N):
            a, b = edge(k, j / N), edge(k, (j + 1) / N); lift = lambda p, f, h: Vector((p.x * f, p.y * f, h)); m = lambda p: lift(p, (1 + i) / 2, z + rise * .34 + (p.z - z) * .3); t = lambda p: lift(p, i, z + rise); d = Vector((0, 0, -thick))
            s.face([a, b, m(b), m(a)], col); s.face([m(a), m(b), t(b), t(a)], col); s.face([a + d, b + d, b, a], mix(col, (0, 0, 0), .35)); s.face([lift(a, i, z), lift(b, i, z), b + d, a + d], under)

def torii():
    s = Shape(); red, black, stone = (.42, .050, .022), (.030, .028, .030), (.30, .29, .27)
    for x in (-3.1, 3.1): tube(s, [Vector((x * 1.05, 0, -2.5)), Vector((x, 0, 5.9))], [.36, .30], 14, red); tube(s, [Vector((x * 1.05, 0, -2.5)), Vector((x * 1.047, 0, .55))], [.46, .44], 14, black)
    box(s, -3.9, 3.9, -.17, .17, 4.35, 4.85, red); box(s, -.32, .32, -.14, .14, 4.85, 5.75, red)
    N = 12
    for lo, hi, half, deep, col in ((5.75, 6.15, 4.5, .27, red), (6.15, 6.50, 4.85, .36, black)):
        z = lambda x: .42 * abs(x / half) ** 2.4
        for k in range(N):
            a, b = -half + 2 * half * k / N, -half + 2 * half * (k + 1) / N; p = lambda x, y, h: (x, y, h + z(x))
            s.face([p(a, -deep, lo), p(b, -deep, lo), p(b, -deep, hi), p(a, -deep, hi)], col); s.face([p(b, deep, lo), p(a, deep, lo), p(a, deep, hi), p(b, deep, hi)], col); s.face([p(a, -deep, hi), p(b, -deep, hi), p(b, deep, hi), p(a, deep, hi)], col); s.face([p(a, deep, lo), p(b, deep, lo), p(b, -deep, lo), p(a, -deep, lo)], col)
        for x in (-half, half): e = [p(x, -deep, lo), p(x, deep, lo), p(x, deep, hi), p(x, -deep, hi)]; s.face(e if x > 0 else e[::-1], col)
    s.save("torii")

def pagoda():
    s = Shape(); wall, red, tile, stone, gold = (.62, .58, .50), (.33, .050, .026), (.060, .072, .078), (.32, .31, .29), (.48, .34, .09); z = 1.4
    box(s, -6.2, 6.2, -6.2, 6.2, -6, .7, stone); box(s, -5.3, 5.3, -5.3, 5.3, .7, 1.4, stone)
    for f in range(5):
        h = 3.8 - .32 * f; w = 3.9 - .42 * f; box(s, -w, w, -w, w, z, z + h, wall)
        for k in range(4):
            c, n = [(1, 0), (0, 1), (-1, 0), (0, -1)][k]; at = lambda u, o, q: (u * c + (w + o) * n, u * n - (w + o) * c, q)
            quad = lambda u0, u1, q0, q1, o, col: s.face([at(u0, o, q0), at(u1, o, q0), at(u1, o, q1), at(u0, o, q1)], col)
            for u in (-w, -w * .36, w * .36, w): quad(u - .15, u + .15, z, z + h, .07, red)
            quad(-w, w, z + h - .5, z + h, .09, red); quad(-w, w, z + .75, z + .95, .11, red); quad(-w * .27, w * .27, z + .1, z + h - .8, .05, mix(red, (0, 0, 0), .4))
            for e in (-1, 1): quad(min(e * w * .46, e * w * .85), max(e * w * .46, e * w * .85), z + 1.1, z + h - .8, .05, (.10, .16, .07))
            for o, q0, q1 in ((.95, .55, .75),): quad(-w - o, w + o, z + q0 - .2, z + q1 - .1, o, red)
        z += h; eaves(s, w + 2.0, z + .15, 1.5, w * .82, tile, mix(red, (0, 0, 0), .25)); z += 1.15
    s2 = z + .3; eaves(s, 1.9, z + .2, 1.6, .25, tile, red); tube(s, [Vector((0, 0, s2 + .6)), Vector((0, 0, s2 + 8.2))], [.14, .05], 8, gold)
    for k in range(8): q = s2 + 2.4 + k * .55; tube(s, [Vector((0, 0, q)), Vector((0, 0, q + .16))], [.62 - .045 * k, .62 - .045 * k], 10, gold)
    s.save("pagoda")

def lantern():
    s = Shape(); g = (.27, .27, .24); moss = (.13, .16, .07); h6 = lambda R0, R1, z0, z1, c: tube(s, [Vector((0, 0, z0)), Vector((0, 0, z1))], [R0, R1], 6, c)
    h6(.52, .46, -.4, .22, moss); h6(.17, .15, .22, 1.15, g); h6(.20, .42, 1.15, 1.32, g); h6(.42, .42, 1.32, 1.40, g); h6(.27, .27, 1.40, 1.80, mix(g, (.65, .42, .12), .55)); h6(.62, .60, 1.80, 1.88, g); h6(.60, .12, 1.88, 2.14, mix(g, moss, .5)); h6(.12, .13, 2.14, 2.24, g); h6(.13, .01, 2.24, 2.42, g); s.save("lantern")

def volcano(): # 1 is the height of its rim. It grows steeper to the top, and gullies run down it
    s = Shape(); r = random.Random(3); A, R = 120, 30; wave = [(k, r.uniform(0, 6.28), r.uniform(.4, 1)) for k in (3, 5, 9, 17, 29, 47)]; rock, wood, snow = (.115, .120, .150), (.075, .105, .085), (.80, .83, .90)
    def at(i, j):
        t = j / R; a = i / A * math.tau; out = .085 + 2.55 * t ** 1.55; g = sum(w / k ** .55 * math.sin(k * a + p + (2.2 * math.sin(3 * t + p)) * .4) for k, p, w in wave); h = math.exp(-(out - .085) / .62) * 1.045 - .03 - .02 * (out > 2.4); h *= 1 + .040 * g * min(t * 5, 1) * (1 - t); h += .012 * math.sin(2 * a + 1) * (j == 0) + .02 * math.exp(-((a - 5.2) ** 2) * 6) * math.exp(-((out - .75) ** 2) * 30); return Vector((out * math.cos(a), out * math.sin(a), h)), g
    def tint(p, g): line = .56 + .075 * g + .03 * math.sin(p.x * 60 + p.y * 45); k = min(max((p.z - line) / .05, 0), 1); return mix(mix(wood, rock, min(max((p.z - .22) / .25, 0), 1)), snow, k)
    grid = [[at(i % A, j) for i in range(A)] for j in range(R + 1)]
    def lie(i, j): e = grid[j][(i + 1) % A][0] - grid[j][i - 1][0]; f = grid[min(j + 1, R)][i % A][0] - grid[max(j - 1, 0)][i % A][0]; n = f.cross(e); return n if n.z > 0 else -n
    for j in range(R):
        for i in range(A): q = [(i, j), (i, j + 1), ((i + 1) % A, j + 1), ((i + 1) % A, j)]; v = [grid[b][a] for a, b in q]; s.face([p for p, _ in v], [tint(p, g) for p, g in v], None, [lie(a, b) for a, b in q])
    s.face([grid[0][i][0] - UP * .004 for i in range(A)], snow); s.save("volcano")

def blossom(): # five petals, over and over, on dark twigs
    from PIL import Image, ImageDraw, ImageFilter
    N = 1024; r = random.Random(8); im = Image.new("RGBA", (N, N), (226, 170, 190, 0)); d = ImageDraw.Draw(im); c = N / 2; spots = []
    for k in range(9):
        a = k / 9 * math.tau + r.uniform(-.25, .25); long = r.uniform(.30, .44) * N; e = (c + math.cos(a) * long, c + math.sin(a) * long); d.line([(c, c), e], fill=(74, 52, 50, 255), width=9); spots += [(c + (e[0] - c) * t + r.gauss(0, 34), c + (e[1] - c) * t + r.gauss(0, 34)) for t in (.18, .36, .52, .66, .78, .90, 1.0) for _ in range(3)]
    r.shuffle(spots)
    for x, y in spots:
        R = r.uniform(34, 50); t = r.uniform(0, 7); lit = r.uniform(.80, 1.0); tone = r.random() # one flower
        if r.random() < .10: d.ellipse([x - 13, y - 30, x + 13, y + 30], fill=(126, 104, 62, 255)); continue # a young leaf
        for k in range(5):
            a = t + k * math.tau / 5; px, py = x + math.cos(a) * R * .55, y + math.sin(a) * R * .55; w, h = R * .52, R * .37; q = [(px + math.cos(a) * w * math.cos(b) - math.sin(a) * h * math.sin(b), py + math.sin(a) * w * math.cos(b) + math.cos(a) * h * math.sin(b)) for b in [j / 14 * math.tau for j in range(14)]]
            m = lit * r.uniform(.92, 1.04); d.polygon(q, fill=tuple(min(int(v * m), 255) for v in mix((252, 214, 226), (255, 240, 243), tone)) + (255,), outline=(222, 160, 182, 255))
        d.ellipse([x - R * .17, y - R * .17, x + R * .17, y + R * .17], fill=(206, 104, 134, 255))
    im = im.resize((512, 512), Image.LANCZOS); a = im.getchannel("A"); solid = Image.new("RGBA", im.size, (232, 180, 198, 255)); solid.paste(im.convert("RGB"), (0, 0), a.point(lambda v: 255 if v > 90 else 0)); solid.putalpha(a); solid.save(pathlib.Path(__file__).resolve().parents[2] / "assets/textures/leaf_cherry.png")

if __name__ == "__main__":
    for n in range(3): cherry(n); kuro(n)
    torii(); pagoda(); lantern(); volcano(); blossom()
