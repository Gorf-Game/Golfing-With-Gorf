"""Thornveld's own pieces: umbrella thorns, fever trees, baobabs, termite mounds, a thatched lodge, and elephants, giraffes, zebras and hippos.
Run like heath.py: python tools/blender/savanna.py <folder>. It also draws assets/textures/leaf_acacia.png. scripts/herds.gd and shaders/beast.gdshader move the animals."""
import math, pathlib, random, sys
from shape import Shape, mix, tube, card, UP # (this brings in Blender, so it comes first)
import bpy
from mathutils import Vector, Matrix
V = Vector

# ---------- trees ----------
def acacia(n): # a flat crown on limbs that rise like the ribs of an umbrella
    r = random.Random(40 + n); wood, leaf = Shape(), Shape(); bark = (.27, .235, .20); top = [6.4, 5.7, 7.0][n]; wide = [4.7, 4.2, 5.2][n]; fork = [1.9, 1.4, 2.4][n]; ends = []
    lean = V((r.uniform(-.3, .3), r.uniform(-.3, .3), 0)); foot = [V((0, 0, -.4)), V((0, 0, .5)) + lean * .3, V((0, 0, fork)) + lean]; tube(wood, foot, [.34, .25, .22], 9, bark); many = [4, 5, 4][n]; turn = r.uniform(0, 6)
    for i in range(many):
        a = turn + i * math.tau / many + r.uniform(-.3, .3); out = V((math.cos(a), math.sin(a), 0)); far = wide * r.uniform(.42, .56); knee = foot[-1] + out * far * .42 + UP * (top - fork) * .48; end = foot[-1] + out * far + UP * (top - fork) * .88
        tube(wood, [foot[-1] - UP * .1, knee, end], [.17, .12, .08], 6, bark)
        for k in range(3):
            b = a + (k - 1) * .75 + r.uniform(-.15, .15); o = V((math.cos(b), math.sin(b), 0)); e = V((0, 0, top)) + lean + o * wide * r.uniform(.68, .92) - UP * r.uniform(.15, .55); m = (end + e) / 2 + UP * .22; tube(wood, [end, m, e], [.075, .05, .02], 4, bark); ends += [m, e]
            i2 = lean + o * wide * .3 + UP * top; tube(wood, [end, i2], [.05, .015], 3, bark); ends.append(i2)
    for i in range(250):
        t = math.sqrt((i + .5) / 250); a = i * 2.39996; edge = wide * (1 + .10 * math.sin(3 * a + n) + .07 * math.sin(5 * a + 2 * n)); p = lean + V((math.cos(a) * t * edge, math.sin(a) * t * edge, top + .50 * (1 - t ** 2.2) - .32 * t ** 3 + r.uniform(-.30, .14)))
        low = i % 4 == 0; face = V((math.cos(a) * (.25 + t * .55) + r.uniform(-.55, .55), math.sin(a) * (.25 + t * .55) + r.uniform(-.55, .55), .30 if low else .85)).normalized()
        card(leaf, p - UP * (.22 if low else 0), face, r.uniform(1.15, 1.6), r, .30 + .24 * r.random() ** 1.5 + (0 if low else .06), (UP + V((math.cos(a), math.sin(a), 0)) * t * .7).normalized())
    wood.save(f"acacia_{n}_wood"); leaf.save(f"acacia_{n}_leaf")

def fever(n): # yellow-green all the way up, airy, by the water
    r = random.Random(70 + n); wood, leaf = Shape(), Shape(); bark = (.58, .60, .22); top = [10.5, 9.4, 11.4][n]; tips = []; fork = [2.6, 2.0, 3.2][n]
    base = V((r.uniform(-.2, .2), r.uniform(-.2, .2), fork)); tube(wood, [V((0, 0, -.4)), V((0, 0, .8)), base], [.33, .25, .22], 9, bark)
    def grow(p, way, long, thick, depth):
        q = p + way * long * .5 + V((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * long * .06; e = q + (way + UP * .10).normalized() * long * .5; tube(wood, [p, q, e], [thick, thick * .8, thick * .6], [7, 5, 4][depth], bark)
        if depth == 2: tips.append(e); tips.append(q); return
        t = r.uniform(0, 6)
        for i in range(3): a = t + i * math.tau / 3; grow(e, (way + V((math.cos(a), math.sin(a), .05)) * r.uniform(.45, .75)).normalized(), long * r.uniform(.60, .75), thick * .55, depth + 1)
    t = r.uniform(0, 6)
    for i in range(3): a = t + i * math.tau / 3; grow(base, V((math.cos(a) * .42, math.sin(a) * .42, 1)).normalized(), (top - fork) * .42, .16, 0)
    mid = sum(tips, V()) / len(tips)
    for i in range(230):
        p = tips[i % len(tips)] + V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.5, .5))) * .75; out = (p - mid).normalized(); face = (out + V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.2, 1)))).normalized(); card(leaf, p, face, r.uniform(1.2, 1.7), r, .40 + .20 * r.random(), (out + UP * .6).normalized())
    wood.save(f"fever_{n}_wood"); leaf.save(f"fever_{n}_leaf")

def baobab(n):
    s = Shape(); r = random.Random(5 + n); bark = (.190, .158, .142); H = [6.2, 5.2][n]; R = [1.9, 2.2][n]; N = 18; rows = []
    for k in range(9):
        u = k / 8; q = R * (1.22 - .42 * u + .10 * math.sin(u * 5) - .30 * max(u - .8, 0) / .2); rows.append([(V((math.cos(a) * w, math.sin(a) * w, -.6 + u * (H + .6))), V((math.cos(a), math.sin(a), .1))) for i in range(N + 1) for a in [i / N * math.tau] for w in [q * (1 + .07 * math.sin(3 * a + n + u) + .05 * math.sin(7 * a + 2 * u) + .16 * (1 - u) ** 4 * math.sin(5 * a))]])
    for a, b in zip(rows, rows[1:]):
        for i in range(N): q = [a[i], a[i + 1], b[i + 1], b[i]]; s.face([v[0] for v in q], mix(bark, (.135, .102, .088), .5 + .5 * math.sin(i * 2.1)), None, [v[1] for v in q])
    s.face([v[0] for v in rows[-1][:-1]], bark)
    def limb(p, way, long, thick, depth):
        pts = [p]; rad = [thick]
        for k in range(3): way = (way + V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.2, .5))) * .28).normalized(); pts.append(pts[-1] + way * long / 3); rad.append(thick * (1 - .24 * (k + 1)))
        tube(s, pts, rad, [9, 6, 4, 3][depth], bark)
        if depth < 3:
            t = r.uniform(0, 6)
            for i in range(3): a = t + i * 2.1; limb(pts[-1] if i else pts[2], (way * .8 + V((math.cos(a), math.sin(a), .25)) * .8).normalized(), long * r.uniform(.5, .68), rad[-1] * .85, depth + 1)
    for i in range(7): a = i / 7 * math.tau + r.uniform(-.3, .3); limb(V((math.cos(a) * R * .42, math.sin(a) * R * .42, H - .6)), V((math.cos(a) * .85, math.sin(a) * .85, .75)).normalized(), r.uniform(2.6, 3.6), .62, 0)
    s.save(f"baobab_{n}")

def mound(n): # built by termites, of red earth
    s = Shape(); r = random.Random(n); H = [2.3, 1.5, 1.9][n]; N = 9
    for x, y, h, w in [(0, 0, H, .62), (.42, .2, H * .55, .40), (-.3, .38, H * .42, .36)][:[3, 2, 3][n]]:
        rows = [[V((x + math.cos(a) * q, y + math.sin(a) * q, -.2 + u * (h + .2))) + V((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * .05 for i in range(N) for a in [i / N * math.tau + u] for q in [w * (1.25 * (1 - u) ** .8 + .16) * (1 + .16 * math.sin(3 * a + n + 4 * u))]] for u in (0, .14, .32, .52, .74, .92)]; tip = V((x, y, h))
        for j, (a, b) in enumerate(zip(rows, rows[1:])):
            for i in range(N): m = (i + 1) % N; mid = V((x, y, 0)); lie = lambda p: V((p.x - x, p.y - y, .25)); c = mix((.225, .105, .055), (.33, .175, .095), r.random()); s.face([a[i], a[m], b[m], b[i]], c, None, [lie(p) for p in (a[i], a[m], b[m], b[i])])
        for i in range(N): s.face([rows[-1][i], rows[-1][(i + 1) % N], tip], (.33, .175, .095))
    s.save(f"mound_{n}_leaf")

def lodge(): # 26 by 12 metres, as the clubhouse it stands for. Thatch on poles, with a deck round it
    s = Shape(); thatch, edge, stone, wall, pole, glass, deck = (.255, .200, .118), (.150, .112, .062), (.25, .215, .18), (.46, .335, .205), (.120, .080, .050), (.016, .030, .048), (.205, .145, .095)
    def box(x0, x1, y0, y1, z0, z1, c, top=None):
        a = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]; b = [(x, y, z1) for x, y, _ in a]
        for k in range(4): m = (k + 1) % 4; s.face([a[k], a[m], b[m], b[k]], c)
        s.face(b, top or c); s.face(a[::-1], c)
    box(-13, 13, -6, 6, -5, .45, stone, deck); box(-10.4, 10.4, -3.9, 3.9, .45, 3.3, wall)
    for x in range(-9, 10, 3):
        for y, o in ((-3.9, -1), (3.9, 1)): q = [(x - 1.05, y + o * .04, .65), (x + 1.05, y + o * .04, .65), (x + 1.05, y + o * .04, 2.85), (x - 1.05, y + o * .04, 2.85)]; s.face(q if o < 0 else q[::-1], glass)
    for y in (-2, 0, 2):
        for x, o in ((-10.4, -1), (10.4, 1)): q = [(x + o * .04, y - .7, .65), (x + o * .04, y + .7, .65), (x + o * .04, y + .7, 2.85), (x + o * .04, y - .7, 2.85)]; s.face(q if o > 0 else q[::-1], glass)
    for x in (-12.5, -8.3, -4.2, 0, 4.2, 8.3, 12.5):
        for y in (-5.6, 5.6): tube(s, [V((x, y, .4)), V((x, y, 3.2))], [.14, .12], 7, pole)
    for y in (-5.75, 5.75): box(-12.7, 12.7, y - .04, y + .04, 1.30, 1.40, pole)
    for x in (-12.7, 12.7): box(x - .04, x + .04, -5.7, 5.7, 1.30, 1.40, pole)
    def roof(hx, hy, z, ridge, rx, x=0, y=0): # thick at the eaves, and combed smooth above
        N = 5; prof = [(1, 0), (.80, .30), (.55, .62), (.28, .86), (0, 1)]; ring = [[V((x + sx * (rx + (hx - rx) * f), y + sy * hy * f, z + (ridge - z) * h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for f, h in prof]
        for j, (a, b) in enumerate(zip(ring, ring[1:])):
            for k in range(4): m = (k + 1) % 4; q = [a[k], a[m], b[m], b[k]]; s.face(q if j < N - 2 else [p for i, p in enumerate(q) if i == 0 or (p - q[i - 1]).length > .01], mix(thatch, edge, .25 * (j % 2)))
        d = V((0, 0, -.42)); a = ring[0]
        for k in range(4): m = (k + 1) % 4; s.face([a[k] + d, a[m] + d, a[m], a[k]], edge)
        s.face([p + d for p in a][::-1], mix(edge, (0, 0, 0), .5)); box(x - rx - .3, x + rx + .3, y - .22, y + .22, ridge - .18, ridge + .16, mix(edge, thatch, .4))
    roof(14.2, 7.2, 3.35, 8.2, 7.4); roof(4.2, 3.6, 7.6, 10.0, .9); s.save("lodge")

def leaves(): # fine double-feathered leaves
    from PIL import Image, ImageDraw
    N = 1024; r = random.Random(4); im = Image.new("RGBA", (N, N), (92, 108, 58, 0)); d = ImageDraw.Draw(im); c = N / 2
    def frond(x, y, a, long):
        tone = r.uniform(.75, 1.15); col = tuple(int(v * tone) for v in r.choice([(98, 116, 58), (112, 126, 64), (84, 104, 54), (124, 130, 70)])) + (255,); e = (x + math.cos(a) * long, y + math.sin(a) * long); d.line([(x, y), e], fill=(104, 88, 52, 255), width=5)
        for k in range(6):
            t = .2 + .8 * k / 5; px, py = x + (e[0] - x) * t, y + (e[1] - y) * t
            for side in (-1, 1):
                b = a + side * r.uniform(.8, 1.05); l = long * .46 * (1 - .35 * abs(t - .55)); q = (px + math.cos(b) * l, py + math.sin(b) * l); d.line([(px, py), q], fill=col, width=4)
                for j in range(9):
                    w = .12 + .88 * j / 8; ux, uy = px + (q[0] - px) * w, py + (q[1] - py) * w
                    for o in (-1, 1): f = b + o * 1.15; d.line([(ux, uy), (ux + math.cos(f) * 13, uy + math.sin(f) * 13)], fill=col, width=6)
    for i in range(12):
        a = i / 12 * math.tau + r.uniform(-.2, .2); long = r.uniform(.30, .42) * N; e = (c + math.cos(a) * long, c + math.sin(a) * long); d.line([(c, c), e], fill=(98, 82, 62, 255), width=8)
        for t in (.18, .40, .60, .78, .96): frond(c + (e[0] - c) * t, c + (e[1] - c) * t, a + r.uniform(-1.3, 1.3), r.uniform(75, 125))
    im = im.resize((512, 512), Image.LANCZOS); a = im.getchannel("A"); solid = Image.new("RGBA", im.size, (92, 108, 58, 255)); solid.paste(im.convert("RGB"), (0, 0), a.point(lambda v: 255 if v > 90 else 0)); solid.putalpha(a); solid.save(pathlib.Path(__file__).resolve().parents[2] / "assets/textures/leaf_acacia.png")

# ---------- animals ----------
def beast(name, parts, voxel, faces, legs, hip, neck, colour, extras):
    """Balls and tubes melted into one skin. UV.x: which leg (its place in the stride) or -1 for eyes and tusks, which have no pattern. UV.y: how far down that leg. Alpha: how far along the neck and head.
    They look along +y, which is ahead (-z) in the game. neck: where it begins, and where the head does."""
    bpy.ops.wm.read_factory_settings(use_empty=True); s = Shape()
    for p in parts:
        if p[0] == "ball": bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=p[1], rotation=p[3] if len(p) > 3 else (0, 0, 0)); bpy.context.object.scale = p[2]
        else:
            t = Shape(); pts = [V(q) for q in p[1]]; tube(t, pts, p[2], 14, (0, 0, 0)); m = bpy.data.meshes.new("t"); m.from_pydata(t.v, [], t.f); o = bpy.data.objects.new("t", m); bpy.context.collection.objects.link(o)
            for q, w in ((pts[0], p[2][0]), (pts[-1], p[2][-1])): bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, location=q, radius=w)
            bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0005); bpy.ops.mesh.fill_holes(sides=0); bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="SELECT"); o = bpy.context.view_layer.objects.active or bpy.data.objects[0]; bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel; bpy.ops.object.modifier_apply(modifier="r"); a, b = V(neck[0]), V(neck[1])
    for part, turns in (("body", int((.075 * hip / voxel) ** 2 * 2) + 4), ("all", 5)): # the body is one smooth barrel, while the legs and head keep their shape
        g = o.vertex_groups.new(name=part)
        for v in o.data.vertices: p = v.co; t = (p - a).dot(b - a) / (b - a).length_squared; up = min(max((p.z / hip - .80) / .25, 0), 1); g.add([v.index], 1 if part == "all" else up * min(max((.55 - t) / .4, 0), 1), "REPLACE")
        m = o.modifiers.new(part, "SMOOTH"); m.iterations = turns; m.factor = .5; m.vertex_group = part; bpy.ops.object.modifier_apply(modifier=part)
    for v in o.data.vertices: v.co.z = max(v.co.z, 0)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); many = sum(len(p.vertices) - 2 for p in e.polygons); m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(faces / max(many, 1), 1); bpy.context.view_layer.update()
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); normals = [v.normal.copy() for v in e.vertices]
    def about(p):
        best = min(legs, key=lambda l: (p.x - l[0]) ** 2 + (p.y - l[1]) ** 2); w = max(0, min((hip - p.z) / hip, 1)) if (p.x - best[0]) ** 2 + (p.y - best[1]) ** 2 < best[3] ** 2 else 0; t = max(0, min((p - a).dot(b - a) / (b - a).length_squared, 1)); return (best[2], 1 - w), t if p.z > neck[2] or p.y > neck[3] else 0
    for f in e.polygons:
        i = list(f.vertices)
        for k in range(1, len(i) - 1): c = [i[0], i[k], i[k + 1]]; q = [about(e.vertices[v].co) for v in c]; s.face([e.vertices[v].co.copy() for v in c], [(*colour, t) for _, t in q], [(u[0], 1 - u[1]) for u, _ in q], [normals[v] for v in c])
    for pts, rad, col, sides in extras: n = len(s.u); c = len(s.c); tube(s, [V(p) for p in pts], rad, sides, (*col, about(V(pts[0]))[1])); s.u[n:] = [(-1, 0)] * (len(s.u) - n)
    s.save("beast_" + name)
both = lambda f: [f(-1), f(1)]

def animals():
    ivory, dark = (.60, .53, .40), (.015, .012, .010)
    beast("elephant", [("ball", (0, -.05, 2.10), (.92, 1.62, .98)), ("ball", (0, -1.15, 2.15), (.82, .80, .95)), ("ball", (0, 1.0, 2.28), (.80, .85, .98)), ("tube", [(0, 1.3, 2.50), (0, 2.0, 2.72)], [.68, .55]), ("ball", (0, 2.12, 2.78), (.50, .58, .66)), ("ball", (0, 2.22, 2.25), (.33, .42, .36)),
        ("tube", [(0, 2.50, 2.55), (0, 2.80, 2.0), (0, 2.88, 1.35), (0, 2.80, .75), (0, 2.90, .30)], [.32, .235, .18, .14, .105])]
        + both(lambda x: ("ball", (x * .80, 1.66, 2.46), (.085, .66, .86), (0, x * .16, x * .50))) + both(lambda x: ("tube", [(x * .50, 1.0, 2.0), (x * .50, 1.02, 1.1), (x * .50, 1.0, .10)], [.40, .27, .275])) + both(lambda x: ("tube", [(x * .48, -1.15, 2.0), (x * .48, -1.02, 1.15), (x * .48, -1.12, .10)], [.48, .29, .27])),
        .06, 5200, [(-.5, 1, .25, .55), (.5, 1, .75, .55), (-.48, -1.12, 0, .62), (.48, -1.12, .5, .62)], 1.75, ((0, 1.2, 2.5), (0, 2.1, 2.7), 2.0, 2.3), (.122, .118, .120),
        both(lambda x: ([(x * .24, 2.48, 2.18), (x * .33, 2.85, 1.82), (x * .34, 3.18, 1.74), (x * .28, 3.45, 1.86)], [.075, .070, .055, .015], ivory, 7)) + both(lambda x: ([(x * .44, 2.42, 2.72), (x * .485, 2.43, 2.72)], [.05, .02], dark, 6)) + [([(0, -1.88, 2.55), (0, -2.08, 1.9), (0, -2.05, 1.15), (0, -2.05, .85)], [.07, .05, .03, .05], (.10, .09, .08), 5)])
    beast("giraffe", [("ball", (0, -.05, 2.42), (.40, .98, .52)), ("ball", (0, .60, 2.60), (.37, .50, .62)), ("ball", (0, -.72, 2.35), (.36, .45, .50)), ("tube", [(0, .80, 2.85), (0, 1.22, 3.55), (0, 1.58, 4.30), (0, 1.78, 4.82)], [.38, .25, .175, .15]), ("tube", [(0, 1.76, 4.90), (0, 2.08, 4.82), (0, 2.42, 4.62)], [.17, .135, .09])]
        + both(lambda x: ("ball", (x * .22, 1.70, 4.95), (.14, .035, .06), (0, x * -.35, x * -.4))) + both(lambda x: ("tube", [(x * .21, .68, 2.3), (x * .20, .70, 1.25), (x * .20, .70, .62), (x * .20, .68, .06)], [.21, .115, .068, .085])) + both(lambda x: ("tube", [(x * .21, -.78, 2.3), (x * .20, -.70, 1.45), (x * .20, -.90, .95), (x * .20, -.82, .06)], [.27, .13, .070, .085])),
        .036, 5200, [(-.2, .69, .25, .36), (.2, .69, .75, .36), (-.2, -.8, 0, .42), (.2, -.8, .5, .42)], 2.05, ((0, .8, 2.8), (0, 1.8, 4.85), 2.6, 9), (.56, .42, .24),
        both(lambda x: ([(x * .065, 1.76, 5.03), (x * .085, 1.70, 5.27)], [.032, .040], (.06, .035, .02), 6)) + both(lambda x: ([(x * .125, 2.0, 4.90), (x * .155, 2.0, 4.90)], [.034, .015], dark, 6)) + [([(0, -1.12, 2.55), (0, -1.28, 2.0), (0, -1.26, 1.55), (0, -1.26, 1.15)], [.05, .025, .03, .06], (.05, .03, .02), 5)])
    beast("zebra", [("ball", (0, 0, .98), (.29, .66, .32)), ("ball", (0, .42, 1.02), (.26, .32, .33)), ("ball", (0, -.42, 1.02), (.28, .34, .34)), ("tube", [(0, .50, 1.10), (0, .76, 1.38), (0, .92, 1.62)], [.245, .175, .125]), ("tube", [(0, .92, 1.64), (0, 1.12, 1.52), (0, 1.36, 1.30)], [.135, .115, .080]), ("ball", (0, .72, 1.52), (.035, .34, .13), (.85, 0, 0))]
        + both(lambda x: ("ball", (x * .085, .86, 1.80), (.040, .030, .095), (0, x * .3, 0))) + both(lambda x: ("tube", [(x * .15, .44, .90), (x * .14, .45, .50), (x * .14, .45, .28), (x * .14, .45, .04)], [.125, .070, .043, .055])) + both(lambda x: ("tube", [(x * .16, -.48, .92), (x * .15, -.44, .58), (x * .15, -.54, .36), (x * .15, -.50, .04)], [.165, .080, .045, .055])),
        .022, 4600, [(-.14, .45, .25, .22), (.14, .45, .75, .22), (-.15, -.5, 0, .25), (.15, -.5, .5, .25)], .84, ((0, .5, 1.05), (0, .92, 1.62), 1.0, 9), (.60, .57, .50),
        both(lambda x: ([(x * .105, 1.08, 1.60), (x * .125, 1.08, 1.60)], [.024, .010], dark, 6)) + [([(0, -.74, 1.18), (0, -.84, .95), (0, -.84, .72), (0, -.84, .50)], [.035, .022, .035, .02], (.05, .045, .04), 5)])
    beast("hippo", [("ball", (0, -.05, .98), (.70, 1.42, .64)), ("ball", (0, -.85, .98), (.66, .66, .62)), ("ball", (0, .85, .95), (.62, .62, .60)), ("tube", [(0, 1.1, 1.0), (0, 1.75, 1.05)], [.52, .40]), ("ball", (0, 1.92, 1.08), (.34, .46, .32)), ("ball", (0, 2.34, .90), (.40, .34, .30))]
        + both(lambda x: ("ball", (x * .20, 1.92, 1.38), (.08, .10, .08))) + both(lambda x: ("ball", (x * .20, 2.42, 1.16), (.07, .08, .06))) + both(lambda x: ("ball", (x * .29, 1.62, 1.38), (.035, .06, .10))) + both(lambda x: ("tube", [(x * .40, .85, .9), (x * .40, .85, .08)], [.26, .19])) + both(lambda x: ("tube", [(x * .42, -.85, .9), (x * .42, -.85, .08)], [.30, .19])),
        .05, 3000, [(-.4, .85, .25, .4), (.4, .85, .75, .4), (-.42, -.85, 0, .42), (.42, -.85, .5, .42)], .8, ((0, 1.1, 1.0), (0, 1.9, 1.05), .55, 9), (.150, .105, .098), both(lambda x: ([(x * .255, 1.96, 1.40), (x * .285, 1.97, 1.40)], [.035, .012], dark, 6)))

if __name__ == "__main__":
    for n in range(3): acacia(n); fever(n); mound(n)
    baobab(0); baobab(1); lodge(); leaves(); animals()
