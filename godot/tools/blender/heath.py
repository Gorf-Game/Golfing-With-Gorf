"""Heatherdune's own pieces: clumps of heather, tufts of dune grass and the big red-brick hotel by the sea.
Run with Blender 5.2, or with its module from PyPI (pip install bpy==5.2.6): python tools/blender/heath.py <folder>
Writes <name>.glb files there; godot --headless tools/blender/meshes.tscn -- <folder> makes them into assets/meshes/<name>.res.
Colours are in the corners: what a shader draws, with their alpha for how much a part moves in the wind."""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix
OUT = sys.argv[-1]

class Shape:
    def __init__(s): s.v, s.f, s.c = [], [], []
    def face(s, pts, cols):
        i = len(s.v); s.v += [tuple(p) for p in pts]; s.f.append(tuple(range(i, i + len(pts)))); s.c.append([cols] * len(pts) if not isinstance(cols[0], (tuple, list)) else cols)
    def save(s, name, smooth=False):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = bpy.data.meshes.new(name); m.from_pydata(s.v, [], s.f); a = m.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); k = 0
        for c in s.c:
            for q in c: a.data[k].color = (*q[:3], q[3] if len(q) > 3 else 0.0); k += 1
        o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
        if smooth:
            for p in m.polygons: p.use_smooth = True
        mat = bpy.data.materials.new("m"); m.materials.append(mat)
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_tangents=False, export_yup=True); print(name, sum(len(f) - 2 for f in s.f), "triangles")

def mix(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))

def heather(n):
    r = random.Random(40 + n); s = Shape(); wide = [.62, .50, .74][n]; high = [.36, .42, .30][n]
    stem, leaf = (.060, .040, .022), (.050, .068, .026); bloom = [(.185, .062, .150), (.225, .090, .190), (.150, .052, .128)][n]
    dome = lambda a, t: Vector((math.cos(a) * t * wide * (1 + .16 * math.sin(3 * a + n)), math.sin(a) * t * wide * (1 + .16 * math.sin(3 * a + n)), high * .62 * (1 - t ** 2.4) - .05))
    R, S = 3, 9 # a dark cushion of twigs, which the sprigs stand on
    for i in range(R):
        for k in range(S):
            a, b, t, u = k / S * math.tau, (k + 1) / S * math.tau, i / R, (i + 1) / R; col = lambda q: (*mix(mix(stem, leaf, .5), bloom, .55 * q), .1)
            p = [dome(a, t), dome(a, u), dome(b, u), dome(b, t)]; q = [col(1 - t), col(1 - u), col(1 - u), col(1 - t)]
            if i == 0: p, q = p[:3], q[:3]
            s.face(p, q)
    for i in range(125): # sprigs: two narrow leaves of a triangle, green low down and in flower above
        a, t = i * 2.39996, math.sqrt((i + .5) / 125); at = dome(a, t * .96); lean = Vector((math.cos(a) * t, math.sin(a) * t, 0)) * r.uniform(.35, .75) + Vector((r.uniform(-.2, .2), r.uniform(-.2, .2), 1)); lean.normalize(); long = high * r.uniform(.34, .62); w = r.uniform(.015, .025); turn = r.uniform(0, math.pi); c = mix(bloom, (.30, .165, .270), r.random() * .45) if r.random() < .8 else (.115, .085, .045); c = tuple(x * r.uniform(.75, 1.2) for x in c); low = mix(leaf, bloom, .25)
        for e in (0, 1):
            side = Vector((math.cos(turn + e * 1.57), math.sin(turn + e * 1.57), 0)); m = at + lean * long * .45
            s.face([at, m + side * w, m - side * w], [(*low, .2), (*c, .6), (*c, .6)]); s.face([m - side * w, m + side * w, at + lean * long], [(*c, .6), (*c, .6), (*mix(c, (.34, .20, .31), .3), 1.0)])
    s.save(f"heather_{n}_leaf")

def marram(n):
    r = random.Random(70 + n); s = Shape(); high = [.78, .62, .92][n]
    for i in range([46, 40, 50][n]): # blades that arch outwards, the outer ones more
        a, t = i * 2.39996 + r.uniform(-.2, .2), math.sqrt((i + .5) / 46); out = Vector((math.cos(a), math.sin(a), 0)); at = out * t * .17; at.z = -.04; long = high * r.uniform(.65, 1.1); w = r.uniform(.009, .015); side = Vector((-out.y, out.x, 0)); side = (side + out * r.uniform(-.6, .6)).normalized(); bend = .12 + .55 * t * r.uniform(.6, 1.2)
        green, gold = (.115, .150, .055), (.46, .37, .17); c = mix(green, gold, r.random() ** 1.5); p = []
        for k in range(4):
            q = k / 3; p.append((at + out * bend * long * q * q + Vector((0, 0, long * (q - .38 * bend * q * q))), w * (1 - q) ** .6, (*mix(tuple(x * .5 for x in c), mix(c, gold, .45), q), q)))
        for k in range(3):
            (a0, w0, c0), (a1, w1, c1) = p[k], p[k + 1]; f = [a0 - side * w0, a0 + side * w0, a1 + side * w1, a1 - side * w1]
            if k == 2: s.face(f[:3], [c0, c0, c1])
            else: s.face(f, [c0, c0, c1, c1])
    s.save(f"marram_{n}_leaf")

def hotel():
    """Three storeys of red brick with sandstone round the windows, gables, corner turrets and one tall tower with a spire. It looks along -y, which is +z in the game."""
    s = Shape(); brick, stone, slate, glass, white = (.150, .046, .034), (.52, .40, .28), (.050, .058, .072), (.030, .042, .055), (.62, .60, .55); r = random.Random(5); F = 4.1
    def wall(a, b, z0, z1, gaps, col=brick): # from a to b, seen from the right of that way; gaps: windows as (from, to, low, high), cut in and glazed
        a, b = Vector((*a, 0)), Vector((*b, 0)); d = b - a; long = d.length; d.normalize(); out = Vector((d.y, -d.x, 0)); P = lambda u, z, o=0.0: a + d * u + out * o + Vector((0, 0, z)); quad = lambda u0, u1, h0, h1, c, o=0.0: u1 - u0 > .01 and h1 - h0 > .01 and s.face([P(u0, h0, o), P(u1, h0, o), P(u1, h1, o), P(u0, h1, o)], c)
        rows = {}
        for g in gaps: rows.setdefault((g[2], g[3]), []).append(g)
        z = z0
        for (lo, hi), gs in sorted(rows.items()):
            quad(0, long, z, lo, col); u = 0
            for g in sorted(gs):
                quad(u, g[0], lo, hi, col); u = g[1]; I = -.32
                quad(g[0], g[1], lo, hi, glass, I)
                for q in ([P(g[0], lo), P(g[1], lo), P(g[1], lo, I), P(g[0], lo, I)], [P(g[1], hi), P(g[0], hi), P(g[0], hi, I), P(g[1], hi, I)], [P(g[0], hi), P(g[0], lo), P(g[0], lo, I), P(g[0], hi, I)], [P(g[1], lo), P(g[1], hi), P(g[1], hi, I), P(g[1], lo, I)]): s.face(q, stone)
                m = (g[0] + g[1]) / 2; h = (lo + hi) / 2 + .25; quad(m - .05, m + .05, lo, hi, white, I + .05); quad(g[0], g[1], h - .05, h + .05, white, I + .05)
                quad(g[0] - .22, g[1] + .22, hi, hi + .30, stone, .06); quad(g[0] - .18, g[1] + .18, lo - .18, lo, stone, .08)
            quad(u, long, lo, hi, col); z = hi
        quad(0, long, z, z1, col)
        for k in range(1, int((z1 - z0) / F) + 1): quad(0, long, z0 + k * F - .16, z0 + k * F + .10, stone, .07)
    def windows(long, floors, every=3.4, wide=1.15, z=0.0):
        n = max(int((long - 1.6) / every), 1); return [((long - (n - 1) * every) / 2 + i * every - wide / 2, (long - (n - 1) * every) / 2 + i * every + wide / 2, z + k * F + 1.0, z + k * F + 3.25) for k in range(floors) for i in range(n)]
    def block(x0, x1, y0, y1, floors, rise, down=-9.0): # with a roof that falls to both long sides, and gables at its ends
        c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]; h = floors * F
        for k in range(4):
            a, b = c[k], c[(k + 1) % 4]; L = math.dist(a, b); wall(a, b, down, 0, []); wall(a, b, 0, h, windows(L, floors))
        e = .5
        if x1 - x0 >= y1 - y0:
            m = (y0 + y1) / 2; s.face([(x0 - e, y0 - e, h), (x1 + e, y0 - e, h), (x1 + e, m, h + rise), (x0 - e, m, h + rise)], slate); s.face([(x1 + e, y1 + e, h), (x0 - e, y1 + e, h), (x0 - e, m, h + rise), (x1 + e, m, h + rise)], slate)
            s.face([(x1, y0, h), (x1, y1, h), (x1, m, h + rise - .2)], brick); s.face([(x0, y1, h), (x0, y0, h), (x0, m, h + rise - .2)], brick)
        else:
            m = (x0 + x1) / 2; s.face([(x1 + e, y0 - e, h), (x1 + e, y1 + e, h), (m, y1 + e, h + rise), (m, y0 - e, h + rise)], slate); s.face([(x0 - e, y1 + e, h), (x0 - e, y0 - e, h), (m, y0 - e, h + rise), (m, y1 + e, h + rise)], slate)
            s.face([(x0, y0, h), (x1, y0, h), (m, y0, h + rise - .2)], brick); s.face([(x1, y1, h), (x0, y1, h), (m, y1, h + rise - .2)], brick)
    def spire(x, y, R, z, rise, sides=8, col=slate):
        for k in range(sides): a, b = [(k + e + .5) / sides * math.tau for e in (0, 1)]; s.face([(x + math.cos(a) * R, y + math.sin(a) * R, z), (x + math.cos(b) * R, y + math.sin(b) * R, z), (x, y, z + rise)], col)
    def round_(x, y, R, z0, z1, floors, rise, sides=8): # a turret
        c = [(x + math.cos((k + .5) / sides * math.tau) * R, y + math.sin((k + .5) / sides * math.tau) * R) for k in range(sides)]
        for k in range(sides):
            a, b = c[k], c[(k + 1) % sides]; L = math.dist(a, b); wall(a, b, z0, 0, []); wall(a, b, 0, z1, [(L / 2 - .42, L / 2 + .42, f * F + 1.0, f * F + 3.2) for f in range(floors)])
        spire(x, y, R + .5, z1, rise, sides)
    def stack(x, y, z0, z1, w=.9, d=1.7): # a chimney
        c = [(x - w, y - d), (x + w, y - d), (x + w, y + d), (x - w, y + d)]
        for k in range(4): a, b = c[k], c[(k + 1) % 4]; s.face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], brick)
        s.face([(*q, z1) for q in c], stone)
        for q in (-1, 0, 1): spire(x, y + q * d * .6, .28, z1, .9, 5, (.42, .20, .12))
    block(-46, 46, -7, 7, 3, 6.5)
    for x in (-40, -20, 17, 38): block(x - 5.2, x + 5.2, -11.5, -2, 3, 7.0) # gabled bays
    block(-46, -32, 4, 26, 3, 6.0); block(30, 46, 4, 24, 3, 6.0); block(-12, 8, -9, 14, 4, 7.0)
    round_(-46, -7, 3.1, -9, 14.6, 3, 7.5); round_(46, -7, 3.1, -9, 14.6, 3, 7.5); round_(10, -11.5, 2.4, -9, 13.6, 3, 6.0)
    c = [(-12.6, -14.2), (-4.6, -14.2), (-4.6, -6.2), (-12.6, -6.2)]; top = 27.5 # the great tower
    for k in range(4):
        a, b = c[k], c[(k + 1) % 4]; wall(a, b, -9, 0, []); wall(a, b, 0, top, windows(8, 5, 3.0, 1.1) + [(1.3, 2.9, 22.2, 25.6), (3.2, 4.8, 22.2, 25.6), (5.1, 6.7, 22.2, 25.6)])
        spire(a[0], a[1], 1.25, top - 1, 5.0, 6); s.face([(a[0], a[1], top), (b[0], b[1], top), (-8.6, -10.2, top + 17)], slate)
        for q in (a,): 
            for j in range(6): u, v = [(j + e) / 6 * math.tau for e in (0, 1)]; s.face([(q[0] + math.cos(u) * 1.05, q[1] + math.sin(u) * 1.05, top - 6), (q[0] + math.cos(v) * 1.05, q[1] + math.sin(v) * 1.05, top - 6), (q[0] + math.cos(v) * 1.05, q[1] + math.sin(v) * 1.05, top - .9), (q[0] + math.cos(u) * 1.05, q[1] + math.sin(u) * 1.05, top - .9)], brick)
    for x in (-34, -27, -14, 12, 24, 33): stack(x, 1.0, 13, 21.5)
    for x in range(-30, 45, 6): # dormers
        if min(abs(x - q) for q in (-40, -20, 17, 38, -8)) > 6.5: wall((x - 1.2, -6.4), (x + 1.2, -6.4), 12.6, 15.0, [(.45, 1.95, 13.1, 14.7)], white); s.face([(x - 1.5, -6.8, 15), (x + 1.5, -6.8, 15), (x, -6.8, 16.6)], white); s.face([(x + 1.5, -6.8, 15), (x + 1.5, -1.2, 15), (x, -1.2, 16.6), (x, -6.8, 16.6)], slate); s.face([(x - 1.5, -1.2, 15), (x - 1.5, -6.8, 15), (x, -6.8, 16.6), (x, -1.2, 16.6)], slate)
    s.save("hotel")

for n in range(3): heather(n); marram(n)
hotel()
