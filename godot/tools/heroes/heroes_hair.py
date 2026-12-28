
# ======== hair, beards, glasses and hats: all of them fixed to the head
EY = [Vector((sum(abs(v.co.x) for v in eyes.data.vertices) / len(eyes.data.vertices) * e, 0, sum(v.co.z for v in eyes.data.vertices) / len(eyes.data.vertices))) for e in (1, -1)]
EFRONT = min(v.co.y for v in eyes.data.vertices); EZ = EY[0].z
for c in EY: c.y = EFRONT
TOPZ = max(v.co.z for v in body.data.vertices); FRONTY = min(v.co.y for v in body.data.vertices if abs(v.co.z - EZ - .05) < .02 and abs(v.co.x) < .02); BACKY = max(v.co.y for v in body.data.vertices if abs(v.co.z - EZ - .03) < .02 and abs(v.co.x) < .02)
C = Vector((0, (FRONTY + BACKY) / 2 + .004, EZ + .028)); PI = math.pi
def ang(a, e): return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
def polar(p): d = p - C; r = d.length; return math.atan2(d.x, -d.y), math.asin(max(-1, min(1, d.z / max(r, 1e-6)))), r
def far(d, tree=None): h = (tree or NB).ray_cast(C + d * .5, -d, .5); return .5 - h[3] if h[0] else .08
GA, GE = 96, 60; grid = [[far(ang(i * math.tau / GA - PI, k * PI / GE - PI / 2)) for i in range(GA)] for k in range(GE + 1)]
full = [r[:] for r in grid]
for k in range(GE + 1): # without the ears
    e = math.degrees(k * PI / GE - PI / 2)
    if -50 < e < 25:
        for i in range(GA):
            a = abs(math.degrees(i * math.tau / GA - PI))
            if 62 < a < 122:
                t = (a - 62) / 60; q = lambda x: grid[k][int(round((x + 180) / 360 * GA)) % GA]; grid[k][i] = min(grid[k][i], q(62) * (1 - t) + q(122) * t + .004)
for _ in range(3): grid = [[(grid[k][i - 1] + grid[k][(i + 1) % GA] + grid[max(0, k - 1)][i] + grid[min(GE, k + 1)][i] + grid[k][i] * 2) / 6 for i in range(GA)] for k in range(GE + 1)]
def look_up(g, a, e):
    x = (a + PI) / math.tau * GA; y = max(0, min(GE - 1e-6, (e + PI / 2) / PI * GE)); i = int(math.floor(x)); k = int(y); u = x - i; w = y - k
    return (g[k][i % GA] * (1 - u) + g[k][(i + 1) % GA] * u) * (1 - w) + (g[k + 1][i % GA] * (1 - u) + g[k + 1][(i + 1) % GA] * u) * w
def skull(a, e): return look_up(grid, a, e)
def noise3(p, s): return noise.noise(p * s)
under_o = extra[-1]
# the hairline, from the cropped hair of the pack
LINE = [(0, 31), (30, 29), (48, 21), (58, 2), (66, -16), (74, -18), (82, -2), (92, 5), (102, 0), (112, -16), (126, -31), (150, -36), (180, -37)]
def hairline(a):
    x = abs(math.degrees((a + PI) % math.tau - PI))
    for (x0, y0), (x1, y1) in zip(LINE, LINE[1:]):
        if x <= x1 + 1e-6: u = (x - x0) / (x1 - x0); return math.radians(y0 + (y1 - y0) * u * u * (3 - 2 * u))
    return math.radians(-37)
print('NOTE', WHO, 'C', [round(x, 3) for x in C], 'eyes', round(EZ, 3), round(EY[0].x, 3), 'top', round(TOPZ, 3), 'hairline', [round(math.degrees(hairline(math.radians(x)))) for x in (0, 30, 60, 75, 90, 105, 120, 150, 180)])

def cap(name, thick, line=None, N=96, R=30, tuck=.010, m='hair'):
    """A shell of hair over the skull. thick(a, e, t) is how thick it is, t from 0 at the crown to 1 at the hairline."""
    rows = []; line = line or hairline
    for k in range(1, R + 4):
        t = min(1, k / R); row = []
        for i in range(N):
            a = i * math.tau / N - PI; e = PI / 2 + (line(a) - PI / 2) * t; d = ang(a, e); h = thick(a, e, t) * math.sqrt(max(0, 1 - max(0, (t - .86) / .14) ** 2.2) * .92 + .08)
            if k > R: h = [.0, -.003, -tuck][k - R - 1]
            row.append(C + d * (skull(a, e) + h))
        rows.append(row)
    bm = loft(rows); top = bm.verts.new(C + Vector((0, 0, 1)) * (skull(0, PI / 2) + thick(0, PI / 2, 0))); bm.verts.ensure_lookup_table()
    for i in range(N): bm.faces.new((bm.verts[i], bm.verts[(i + 1) % N], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return new(name, bm, [m], 'Head')
def fuse(o, size=.006, soft=6, m='hair', bone='Head'):
    apply(o, 'REMESH', mode='VOXEL', voxel_size=size); apply(o, 'SMOOTH', iterations=soft, factor=.5); o.data.materials.clear(); o.data.materials.append(M(m)); o.vertex_groups.clear(); o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1, 'REPLACE')
    for f in o.data.polygons: f.use_smooth = True; f.material_index = 0
    return o
def mapped(f, name, own): # hair of the pack, made for the other head: fitted to this one
    o = hairpiece(f, name)
    if not own:
        g = hairpiece('Hair_BuzzedFemale' if MAN else 'Hair_Buzzed', 'g'); box_ = lambda q: [(min(v.co[i] for v in q.data.vertices), max(v.co[i] for v in q.data.vertices)) for i in range(3)]
        a, b = box_(g), box_(RAW)
        for v in o.data.vertices: v.co = Vector([b[i][0] + (v.co[i] - a[i][0]) / (a[i][1] - a[i][0]) * (b[i][1] - b[i][0]) for i in range(3)])
        bpy.data.objects.remove(g)
    for v in o.data.vertices: v.co = head(v.co)
    o.data.materials.clear(); o.data.materials.append(M('hair')); o.vertex_groups.clear(); o.vertex_groups.new(name='Head').add(range(len(o.data.vertices)), 1, 'REPLACE'); o.parent = arm
    for f_ in o.data.polygons: f_.use_smooth = True
    return o
RAW = hairpiece('Hair_Buzzed' if MAN else 'Hair_BuzzedFemale', 'raw'); JH = None
buzz = mapped('Hair_Buzzed' if MAN else 'Hair_BuzzedFemale', 'hair_buzz', True)
back = lambda a: smooth(.9, 2.2, abs(a))
strand = lambda a, e, n, amp: amp * math.sin(a * n + math.sin(e * 5) * 1.2)
def short(a, e, t):
    f = max(0, math.cos(a)); q = noise3(ang(a, e) * 1.0, 6.5) * .5 + .5
    return .010 + .015 * smooth(-.2, .8, e) + .020 * f ** 2 * smooth(.25, .75, e) * smooth(1.45, .8, e) + q * .010 * smooth(-.1, .6, e) + strand(a, e, 13, .0018)
cap('hair_short', short)
def over(o): # with cropped hair under it, and nowhere inside the skull
    for v in o.data.vertices:
        a, e, q = polar(v.co); lim = skull(a, e) + .005
        if q < lim and e > hairline(a) - .1: v.co = C + ang(a, e) * lim
    u = buzz.copy(); u.data = buzz.data.copy(); scene.collection.objects.link(u); return join(o.name, [o, u])
over(mapped('Hair_SimpleParted', 'hair_parting', MAN))
def curly():
    random.seed(4); parts = [cap('c', lambda a, e, t: .012)]
    for i in range(330):
        z = 1 - 2 * (i + .5) / 520; e = math.asin(max(-1, z)); a = (i * 2.399963) % math.tau - PI
        if e < hairline(a) + .10: continue
        r = random.uniform(.017, .024); parts.append(new('b', ball(C + ang(a + random.uniform(-.05, .05), e) * (skull(a, e) + .016 + random.uniform(0, .008)), r, 10, 8), ['hair']))
    return fuse(join('hair_curly', parts), .0052, 3)
curly()
TIE = {'hi': (PI, .62), 'low': (PI, -.30)}
def slick(name, tie): # combed back to where it is tied
    pole = ang(*TIE[tie]); u = pole.cross(Vector((1, 0, 0))).normalized(); w = pole.cross(u)
    def f(a, e, t):
        d = ang(a, e); g = math.atan2(d.dot(u), d.dot(w)); return .010 + .003 * smooth(-.2, 1, e) + .0022 * math.sin(g * 26) * smooth(1.0, .8, d.dot(pole)) + .004 * smooth(.6, 1, d.dot(pole))
    return cap(name, f)
def at_tie(tie, out): a, e = TIE[tie]; return C + ang(a, e) * (skull(a, e) + out)
def ring_at(tie, out, r, th=.006, m='tie'):
    d = ang(*TIE[tie]); u = d.cross(Vector((1, 0, 0))).normalized(); w = d.cross(u); c = at_tie(tie, out); rows = []
    for i in range(24):
        q = i * math.tau / 24; n = u * math.cos(q) + w * math.sin(q); rows.append([c + n * (r + th * math.cos(k * math.tau / 8)) + d * th * 1.3 * math.sin(k * math.tau / 8) for k in range(8)])
    bm = bmesh.new(); r_ = [[bm.verts.new(p) for p in row] for row in rows]
    for i in range(24):
        for k in range(8): bm.faces.new((r_[i][k], r_[i][(k + 1) % 8], r_[(i + 1) % 24][(k + 1) % 8], r_[(i + 1) % 24][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return new('ring', bm, [m], 'Head')
def spread(o, top, low_, much=.75): # what hangs down the back follows the body more, the lower it is
    g = [o.vertex_groups.get(n) or o.vertex_groups.new(name=n) for n in ('Head', 'spine_03')]
    for v in o.data.vertices: w = smooth(top, low_, v.co.z) * much; g[0].add([v.index], 1 - w, 'REPLACE'); g[1].add([v.index], w, 'REPLACE')
    return o
def tail(tie, drop, r, name='t', out=.05):
    p0 = at_tie(tie, .004); d = ang(*TIE[tie]); n = 16; line, rad = [], []
    for i in range(n + 1):
        t = i / n; p = p0 + Vector((0, d.y * out * 1.6 * math.sin(min(1, t * 1.5) * PI / 2) + .02 * math.sin(t * PI), d.z * .055 * math.sin(min(1, t * 3) * PI / 2) - drop * smooth(.02, 1, t) ** 1.0))
        p.y = max(p.y, max((h[0].y for h in [NB.ray_cast(Vector((0, .6, p.z)), Vector((0, -1, 0)))] if h[0]), default=-1) + .022 + r * .7) if p.z < J['Head'].z + .04 else p.y
        line.append(p); rad.append(r * (.42 + .75 * math.sin(min(1, t * 1.35 + .10) * PI) ** .8 if t < .66 else .42 + .75 * math.sin(min(1, .66 * 1.35 + .10) * PI) ** .8 * 0 + r * 0) if False else r * (.45 + .60 * smooth(0, .3, t)) * (1 - .85 * smooth(.55, 1.05, t)))
    bm = tube(line, rad, 20, .85)
    for v in bm.verts: v.co += Vector((math.sin(v.co.z * 70) * .002, 0, 0))
    return new(name, bm, ['hair'], 'Head')
join('hair_ponytail', [slick('s', 'hi'), spread(tail('hi', .27, .042), J['Head'].z + .02, J['Head'].z - .14), ring_at('hi', .008, .021)])
def bun(tie, r):
    c = at_tie(tie, r * .72); d = ang(*TIE[tie]); u = d.cross(Vector((1, 0, 0))).normalized(); w = d.cross(u); bm = ball(c, r, 40, 24)
    for v in bm.verts:
        q = v.co - c; h = q.dot(d) / r; g = math.atan2(q.dot(u), q.dot(w)); v.co = c + q * (1 + .05 * math.sin(g * 5 + h * 5)) - d * q.dot(d) * .18
    return new('b', bm, ['hair'], 'Head')
join('hair_bun', [slick('s', 'hi'), bun('hi', .050), ring_at('hi', .010, .034)])
join('hair_knot', [slick('s', 'low'), bun('low', .046), ring_at('low', .010, .031)])
join('hair_low', [slick('s', 'low'), spread(tail('low', .24, .036, out=.02), J['Head'].z + .02, J['Head'].z - .12), ring_at('low', .008, .020)])
def plait():
    parts = []; p0 = at_tie('low', .012)
    for i in range(9):
        t = i / 8; r = .026 * (1 - .42 * t); z = p0.z - .012 - i * .030 * (1 - .2 * t)
        h = NB.ray_cast(Vector((0, .6, z)), Vector((0, -1, 0))); y = max(p0.y if i < 2 else -1, (h[0].y if h[0] else -1) + .022)
        for e in (1, -1):
            bm = ball((0, 0, 0), (r * .85, r * .72, r * 1.30), 14, 10); R_ = Matrix.Rotation(e * .62, 3, 'Y')
            for v in bm.verts: v.co = R_ @ v.co + Vector((e * r * .48, y, z - (.012 if e > 0 else 0)))
            parts.append(new('b', bm, ['hair'], 'Head'))
    end = parts[-1].data.vertices[0].co; b = new('b', ball((0, y, z - .040), (.013, .012, .030), 14, 10), ['hair'], 'Head'); tie_ = new('b', ball((0, y, z - .022), (.015, .014, .008), 14, 8), ['tie'], 'Head')
    return spread(join('p', parts + [b, tie_]), J['Head'].z + .02, J['Head'].z - .12)
join('hair_plait', [slick('s', 'low'), plait()])
def flowing(name, end, thick, wave, part=.35): # loose hair, down to a height, open round the face
    N, R1, R2 = 128, 26, 22; side = 1.18; rows = []; st = tree_of(SHIRTS['top_jumper'])
    pt = lambda a, e: math.exp(-((ang(a, e).x - .018) / .012) ** 2) * smooth(.45, .75, e) * (1 if abs(a) < 1.6 else .0) * .008
    def reach(a): return smooth(side - .30, side + .16, abs(a)) # how much of the full length there is this way round
    for k in range(1, R1 + 1):
        t = k / R1; row = []
        for i in range(N):
            a = i * math.tau / N - PI; hl = hairline(a) if abs(a) < 1.15 else hairline(1.15) + (-.25 - hairline(1.15)) * smooth(1.15, 1.5, abs(a)); e = PI / 2 + (hl - PI / 2) * t; d = ang(a, e)
            h = thick * (.55 + .45 * smooth(1.3, .3, e)) + strand(a, e, 11, .0022) - pt(a, e); ed = 1 - reach(a)
            h *= math.sqrt(max(.0, 1 - ed * max(0, (t - .80) / .20) ** 2.2))
            row.append(C + d * (max(skull(a, e), look_up(full, a, e) * smooth(1.2, 1.4, abs(a))) + h + wave * math.sin(e * 16 + abs(a) * 3) * smooth(.8, .2, e)))
        rows.append(row)
    base = rows[-1]
    for k in range(1, R2 + 1):
        t = k / R2; row = []
        for i in range(N):
            a = i * math.tau / N - PI; w = reach(a); b = base[i]; stop = max(end, SH + .035) + (end - max(end, SH + .035)) * smooth(1.75, 2.35, abs(a)); z = b.z + (stop + .006 * math.cos(a * 9) - b.z) * t; out = Vector((math.sin(a), -math.cos(a), 0)); r = Vector((b.x - C.x, b.y - C.y, 0)).length
            zc = z; want = r * (1 - .22 * smooth(.0, .55, t)) ; near = 0
            for tr in (NB, st):
                q = tr.ray_cast(Vector((C.x, C.y, zc)) + out * .5, -out, .5)
                if q[0] and .5 - q[3] < .20: near = max(near, .5 - q[3] + .014)
            rr = max(want, near) + strand(a, z * 12, 11, .003) + wave * 1.6 * math.sin(z * 62 + abs(a) * 3) * smooth(0, .2, t)
            rr = min(rr, .125 + .10 * smooth(1.9, 2.5, abs(a))); rr *= 1 - .12 * smooth(.82, 1, t); aa, ee, qq = polar(b); inn = C + ang(aa, ee) * (skull(aa, ee) - .012 * min(1, t * 4)); row.append(inn.lerp(Vector((C.x, C.y, 0)) + out * rr + Vector((0, 0, z)), smooth(.0, .55, w)))
        rows.append(row)
    for _ in range(4): # even it out
        for k in range(R1 + 1, len(rows) - 1): rows[k] = [(rows[k][i - 1] + rows[k][(i + 1) % N] + rows[k - 1][i] + rows[k + 1][i] + rows[k][i] * 2) / 6 for i in range(N)]
    bm = loft(rows); top = bm.verts.new(C + Vector((0, 0, skull(0, PI / 2) + thick * .5))); bm.verts.ensure_lookup_table()
    for i in range(N): bm.faces.new((bm.verts[i], bm.verts[(i + 1) % N], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, dist=.0002, edges=bm.edges); o = new(name, bm, ['hair'], 'Head'); apply(o, 'SOLIDIFY', thickness=.010, offset=-1); return spread(o, J['Head'].z + .03, J['Head'].z - .14, .85)
SH = J['upperarm_l'].z
flowing('hair_long', SH - .11, .022, .0)
flowing('hair_waves', SH - .02, .028, .0052)
over(mapped('Hair_Long', 'hair_bob', not MAN))

# ---- beards
bd = hairpiece('Hair_Beard', 'beard_beard')
if not MAN:
    ra = [0, 0, 0]; pm = [v.co for v in bd.data.vertices]; a = [(min(p[i] for p in pm), max(p[i] for p in pm)) for i in range(3)]
    b = [(-.0555, .0555), (-.090, .012), (MOUTH - .050, MOUTH + .062)]
    for v in bd.data.vertices: v.co = Vector([b[i][0] + (v.co[i] - a[i][0]) / (a[i][1] - a[i][0]) * (b[i][1] - b[i][0]) for i in range(3)])
restyle(bd, True); bm = bmesh.new(); bm.from_mesh(bd.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0003)
if not MAN:
    for v in bm.verts:
        n = NB.find_nearest(v.co)
        if n[0] and (v.co - n[0]).dot(n[1]) < .004: v.co = n[0] + n[1] * .004
mz = head(Vector((0, 0, MOUTH))).z
bm2 = bm.copy(); bd.data.materials.clear(); bd.data.materials.append(M('hair')); bd.vertex_groups.clear(); bm.to_mesh(bd.data); bm.free(); bd.vertex_groups.new(name='Head').add(range(len(bd.data.vertices)), 1, 'REPLACE'); bd.parent = arm
for f in bd.data.polygons: f.use_smooth = True; f.material_index = 0
def on_face(x, z, out=0): h = NB.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0))); return (h[0] + h[1] * out) if h[0] else Vector((x, FRONTY, z))
def tash():
    parts = []
    for e in (1, -1):
        line = []; rad = []
        for i in range(12): t = i / 11; line.append(on_face(e * (.002 + .036 * t), mz + .0185 - .012 * t ** 1.7 + (.004 * smooth(.8, 1, t)), .003)); rad.append(.0105 * (1 - .75 * t ** 1.5))
        parts.append(new('m', tube(line, rad, 12, .8), ['hair'], 'Head'))
    return parts
join('beard_moustache', tash())
def chin():
    rows = []
    for i in range(17):
        t = i / 16; row = []; w = .034 * math.sin(max(.12, min(1, t * 1.15 + .12)) * PI / 2) * (1 - .35 * smooth(.6, 1, t))
        for k in range(25):
            s = (k / 24 - .5) * 2; z = mz - .013 - t * .040; p = on_face(s * w, z); ed = max(abs(s) ** 3, (1 - t) ** 6, t ** 8); row.append(p + Vector((0, -.012 * (1 - ed) + .003 * ed, -.010 * t * (1 - ed))))
        rows.append(row)
    bm = loft(rows, False)
    if sum(f.normal.y for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return new('g', bm, ['hair'], 'Head')
join('beard_goatee', [chin()] + tash())

# ---- glasses
EARX = max(abs(v.co.x) for v in body.data.vertices if abs(v.co.z - EZ) < .02)
def specs(name, w, h, sq, th, lens, tilt=0.0):
    parts = []; gy = EFRONT - .017; gx = max(EY[0].x, w + .007)
    def oval(e, k, y, s=1.0): q = k * math.tau / 40; cx, sz = math.cos(q), math.sin(q); f = (abs(cx) ** sq + abs(sz) ** sq) ** (-1 / sq); x = cx * f * w * s; z = sz * f * h * s; return Vector((e * (gx + x), y + ((gx + x) ** 2) * 1.9, EZ - .001 + z + x * tilt))
    for e in (1, -1):
        rows = []
        for k in range(40):
            c0 = oval(e, k, gy); cc = Vector((e * gx, c0.y, EZ)); n = (c0 - cc).normalized(); rows.append([c0 + n * th * math.cos(q * math.tau / 8) + Vector((0, 1, 0)) * th * math.sin(q * math.tau / 8) for q in range(8)])
        bm = bmesh.new(); r_ = [[bm.verts.new(p) for p in row] for row in rows]
        for i in range(40):
            for k in range(8): bm.faces.new((r_[i][k], r_[i][(k + 1) % 8], r_[(i + 1) % 40][(k + 1) % 8], r_[(i + 1) % 40][k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); parts.append(new('r', bm, ['frame'], 'Head'))
        bm = bmesh.new(); bm.faces.new([bm.verts.new(oval(e, k, gy, .98)) for k in range(40)]); bm.normal_update()
        if sum(f.normal.y for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        parts.append(new('l', bm, [lens], 'Head'))
        p0 = oval(e, 1, gy); ear = Vector((e * (skull(PI / 2, -.1) + .008), C.y + .008, EZ + .004)); mid = Vector((e * (abs(p0.x) + .006), p0.y + .012, EZ + .004)); parts.append(new('t', tube([p0, mid, mid.lerp(ear, .5) + Vector((e * .003, 0, 0)), ear, ear + Vector((-e * .002, .018, -.014))], [th] * 5, 8), ['frame'], 'Head'))
    a, b = oval(1, 19, gy), oval(-1, 19, gy); parts.append(new('b', tube([a, (a + b) / 2 + Vector((0, -.003, .004)), b], [th] * 3, 8), ['frame'], 'Head'))
    return join(name, parts)
specs('glasses_clear', .0245, .0215, 2.6, .0024, 'lens')
specs('glasses_sun', .0275, .0210, 3.4, .0036, 'shade', .10)

# ---- hats. They sit on a ring round the head, a little higher in front
HT = Matrix.Rotation(-.10, 3, 'X'); HM = Vector((0, C.y, EZ + .051)); HN = HT @ Vector((0, 0, 1))
def hat_rad(dz, a, room=.009):
    best = .05; d = Vector((math.sin(a), -math.cos(a), 0)); q = HM + HT @ (d * .5 + Vector((0, 0, dz))); h = NB.ray_cast(q, -(HT @ d), .5); return max(best, .5 - h[3] + room) if h[0] else best
NA = 96; BR = [max(hat_rad(dz, i * math.tau / NA) for dz in (-.012, 0, .012)) for i in range(NA)]
for _ in range(10): BR = [max((BR[i - 1] + BR[i] * 2 + BR[(i + 1) % NA]) / 4, BR[i] - .001) for i in range(NA)]
def brad(a): x = (a / math.tau * NA) % NA; i = int(x); return BR[i] + (BR[(i + 1) % NA] - BR[i]) * (x - i)
def HP(a, r, z): return HM + HT @ Vector((math.sin(a) * r, -math.cos(a) * r, z))
CROWN = max((v.co - HM).dot(HN) for v in body.data.vertices) + .012
def dome(rows_, N=NA, mats=('hat',), pick=None, lid=True, thick=.004): # rows of (share of the ring's radius as a function or number, extra, height)
    rows = [[HP(i * math.tau / N, (f(i * math.tau / N) if callable(f) else f) * brad(i * math.tau / N) + x, z(i * math.tau / N) if callable(z) else z) for i in range(N)] for f, x, z in rows_]
    bm = loft(rows)
    if lid:
        bm.verts.ensure_lookup_table(); n = len(bm.verts); c = sum((v.co for v in bm.verts[n - N:]), Vector()) / N; top = bm.verts.new(c + HN * .001); bm.verts.ensure_lookup_table()
        for i in range(N): bm.faces.new((bm.verts[n - N + i], bm.verts[n - N + (i + 1) % N], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); up_ = sum(f.normal.dot(f.calc_center_median() - HM) for f in bm.faces)
    if up_ < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    o = new('d', bm, list(mats), 'Head', pick)
    return apply(o, 'SOLIDIFY', thickness=thick, offset=-1) if thick else o
def curve(h, low_=-.016, n=16, p=2.3, x=.003, taper=0): # the side of a round crown
    out = [(1, x, low_)]
    for i in range(n + 1): t = i / n * .985; out.append(((1 - t ** p) ** (1 / p) if t > 0 else 1, x * (1 - t), t * h))
    return out
hz = lambda c: (c - HM).dot(HN)
def peak(length, m='hat2', turn=0.0, wide=2.35, curl=1.6, z0=-.010, drop=.020, th=.005):
    rows = []; K = 32
    for j in range(10):
        t = j / 9; row = []
        for i in range(K + 1):
            a = (i / K - .5) * wide; L = length * math.sqrt(max(0, 1 - (a / (wide / 2)) ** 2)) ** .8; d = Vector((math.sin(a), -math.cos(a), 0)); p = d * (brad(a + turn) + .001) + Vector((d.x * .25, d.y, 0)) * L * t
            p.z = z0 - drop * t * t - curl * p.x * p.x * (.5 + .5 * t); row.append(HM + HT @ (Matrix.Rotation(turn, 3, 'Z') @ p))
        rows.append(row)
    bm = loft(rows, False)
    if sum(f.normal.z for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return apply(new('p', bm, [m], 'Head'), 'SOLIDIFY', thickness=th, offset=0)
def seams(z1, n=6, m='hat', h=None, off=.0045, turn=0.0): # raised lines from the button down
    out = []
    for i in range(n):
        a = i * math.tau / n + turn; line = []
        for k in range(15): t = .985 * k / 14; f = (1 - t ** 2.3) ** (1 / 2.3) if t else 1; line.append(HP(a, f * brad(a) + off * (1 - t) - .001, t * z1 + .0012 + .001 * t))
        out.append(new('s', tube(line, [.0014] * 15, 6), [m], 'Head'))
    return out
top_at = lambda z, r, m, sq=.6: new('t', ball(HP(0, 0, z), (r, r, r * sq), 16, 10), [m], 'Head')
CH = CROWN + .012
def cap_hat(name, turn): return join(name, [dome(curve(CH)), peak(.088, 'hat2', turn), top_at(CH + .002, .009, 'hat2')] + seams(CH))
cap_hat('hat_cap', 0); cap_hat('hat_back', PI)
join('hat_visor', [dome([(1, .003, -.017), (1, .007, -.014), (1, .007, .014), (1, .003, .017)], lid=False), peak(.092, 'hat2')])
join('hat_bucket', [dome([(1, .060, -.050), (1, .042, -.034), (1, .022, -.012), (1, .006, .002), (1, .004, .010), (1, .003, .026), (1, .002, .034), (.985, .002, .06), (.95, .001, CH - .028), (.90, 0, CH - .010), (.80, 0, CH), (.5, 0, CH + .004), (.1, 0, CH + .005)], mats=('hat', 'hat2'), pick=lambda c: 1 if .008 < hz(c) < .029 else 0)])
rib = lambda a: 1 + .014 * math.sin(a * 32)
bz = CH + .022
o = dome([(rib, .006, -.022), (rib, .013, -.018), (rib, .014, 0), (rib, .013, .020), (rib, .008, .026)], N=192, mats=('hat2',), lid=False)
bm = ball(HP(0, 0, bz + .022), .030, 28, 18)
for v in bm.verts: v.co += (v.co - HP(0, 0, bz + .022)) * (.16 * noise3(v.co, 90))
join('hat_beanie', [dome([(1, .004, -.010)] + curve(bz, .0, x=.005)[1:]), o, new('p', bm, ['hat2'], 'Head')])
def flat_cap():
    rows = []
    for i in range(18):
        t = i / 17; row = []
        for k in range(NA):
            a = k * math.tau / NA; f = max(0, math.cos(a)); s = (1 - t ** 2.6) ** (1 / 2.6) if t < 1 else .03; s = max(s, .03); bulge = math.sin(min(1, t * 2.4) * PI) * .016
            p = Vector((math.sin(a) * (brad(a) * s + .004 + bulge), -math.cos(a) * (brad(a) * s + .004 + bulge) - f ** 2 * .030 * smooth(0, .25, t) * s, -.014 + t * (CROWN + .020) - f * .012 * smooth(.1, .8, t) * s))
            row.append(HM + HT @ p)
        rows.append(row)
    bm = loft(rows); bm.verts.ensure_lookup_table(); n = len(bm.verts); top = bm.verts.new(sum((v.co for v in bm.verts[n - NA:]), Vector()) / NA); bm.verts.ensure_lookup_table()
    for i in range(NA): bm.faces.new((bm.verts[n - NA + i], bm.verts[n - NA + (i + 1) % NA], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return apply(new('f', bm, ['hat'], 'Head'), 'SOLIDIFY', thickness=.004, offset=-1)
join('hat_flat', [flat_cap(), peak(.055, 'hat', 0, 2.1, 1.4, -.012, .016, .007), top_at(CROWN + .008, .010, 'hat')])
# the silly ones
def big_eyes(z, y, x, r, out=.7): # a frog's
    parts = []
    for e in (1, -1):
        c = HM + HT @ Vector((e * x, y, z)); parts.append(new('e', ball(c, (r, r * .95, r), 24, 16), ['green'], 'Head')); f = HT @ Vector((e * .25, -1, .18)).normalized()
        parts.append(new('e', ball(c + f * r * .42, r * .74, 24, 16), ['white'], 'Head')); parts.append(new('e', ball(c + f * r * .92, (r * .36, r * .26, r * .42), 20, 12), ['black'], 'Head')); parts.append(new('e', ball(c + f * r * 1.14 + Vector((-.004, 0, .006)), r * .10, 10, 8), ['white'], 'Head'))
    return parts
def smile(z, w, drop, m='dark', th=.0028, tr=None):
    line = []
    for i in range(21):
        s = (i / 20 - .5) * 2; a = s * w; p = HP(a, .3, z + drop * s * s); d = (HP(0, 0, z + drop * s * s) - p).normalized(); h = tr.ray_cast(p, d, .3); line.append((h[0] if h[0] else HP(a, brad(a) + .008, z)) - d * .001)
    return new('s', tube(line, [th * (.5 + .5 * math.sqrt(max(0, 1 - ((i / 20 - .5) * 2) ** 6))) for i in range(21)], 8), [m], 'Head')
fd = dome([(1, .006, -.026), (1, .012, -.020), (1, .012, -.012)] + [(f, x + .006, z) for f, x, z in curve(CH + .012, x=.006)[1:]], mats=('green', 'pale'), pick=lambda c: 1 if hz(c) < -.011 else 0); tf = tree_of(fd)
def blush(z, a, tr, m='pink'):
    out = []
    for e in (1, -1):
        p = HP(e * a, .3, z); d = (HP(0, 0, z) - p).normalized(); h = tr.ray_cast(p, d, .3); bm = ball((0, 0, 0), (.013, .013, .003), 16, 8); q = (-d).to_track_quat('Z', 'Y')
        for v in bm.verts: v.co = q @ v.co + (h[0] or p)
        out.append(new('b', bm, [m], 'Head'))
    return out
join('hat_frog', [fd, smile(.022, .62, .016, tr=tf)] + blush(.034, .82, tf) + big_eyes(CH - .006, -.050, .050, .031))
def horn(e):
    line, rad = [], []
    for i in range(18): t = i / 17; line.append(HM + HT @ Vector((e * (brad(PI / 2) + .000 + .085 * math.sin(t * 1.75)), -.012 * t, .030 + .135 * t ** 1.6 + .01 * t))); rad.append(.026 * (1 - t) ** .75 + .0025)
    return [new('h', tube(line, rad, 18), ['horn'], 'Head'), new('h', tube(line[:3], [.030] * 3, 18), ['gold'], 'Head')]
band_ = lambda m, z0, z1, x: dome([(1, x - .003, z0), (1, x, z0 + .003), (1, x, z1 - .003), (1, x - .003, z1)], mats=(m,), lid=False)
strap = []
for q in (0, PI / 2):
    line = [HP(q if s < 0 else q + PI, (1 - abs(s) ** 1 * 0) * 0 + ((1 - (1 - abs(s)) ** 2.3) ** (1 / 2.3)) * brad(q if s < 0 else q + PI) + .005, (1 - abs(s)) * CH + .002) for s in [(i / 32 - .5) * 1.96 for i in range(33)]]
    strap.append(new('s', tube(line, [.0095] * 33, 10, .45), ['gold'], 'Head'))
rivets = [new('r', ball(HP(i * math.tau / 12 + .26, brad(i * math.tau / 12 + .26) + .011, -.002), .0055, 10, 8), ['metal'], 'Head') for i in range(12)]
join('hat_viking', [dome(curve(CH, x=.005), mats=('metal',)), band_('gold', -.018, .014, .011)] + strap + rivets + horn(1) + horn(-1) + [new('k', ball(HP(0, 0, CH + .008), (.010, .010, .016), 14, 10), ['gold'], 'Head')])
wedge = lambda c: int(((math.atan2(*(HT.transposed() @ (c - HM)).xy) + PI) / math.tau * 8)) % 4
def blades():
    parts = []; c = HP(0, 0, CH + .050)
    for e in (1, -1):
        bm = ball((0, 0, 0), (.047, .0135, .0030), 24, 10)
        for v in bm.verts: v.co = c + HT @ (Matrix.Rotation(e * .45, 3, 'X') @ v.co + Vector((e * .048, 0, 0)))
        parts.append(new('b', bm, ['red' if e > 0 else 'yellow'], 'Head'))
    return join('hat_propeller_spin', parts + [new('b', ball(c, .009, 14, 10), ['blue'], 'Head')])
blades()
join('hat_propeller', [dome(curve(CH), mats=('red', 'yellow', 'blue', 'green'), pick=wedge), peak(.060, 'red', 0, 2.1), band_('white', -.016, -.002, .007), new('s', tube([HP(0, 0, CH - .004), HP(0, 0, CH + .048)], [.0042] * 2, 10), ['metal'], 'Head'), top_at(CH + .002, .012, 'blue')])
def cone():
    H_ = .36; r0 = max(BR) + .022; rows = [(0, r0 + .004, .004)]; pr = []
    for i in range(25): t = i / 24; pr.append((r0 * (1 - t) + .022 * t, .008 + t * H_))
    bm = loft([[HP(k * math.tau / 48, r, z) for k in range(48)] for r, z in pr]); bm.verts.ensure_lookup_table(); n = len(bm.verts); bm.faces.new(bm.verts[n - 48:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.dot(f.calc_center_median() - HP(0, 0, .1)) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    for z in (.10, .165, .225, .275): cut(bm, HP(0, 0, z), HN, False)
    c = apply(new('c', bm, ['orange', 'white'], 'Head', lambda c_: 1 if .10 < hz(c_) < .165 or .225 < hz(c_) < .275 else 0), 'SOLIDIFY', thickness=.004, offset=-1)
    S = r0 + .024; bm = bmesh.new(); ins = [bm.verts.new(HP(k * math.tau / 48, r0 - .004, 0)) for k in range(48)]; sq = []
    for k in range(48):
        a = k * math.tau / 48; d = Vector((math.sin(a), -math.cos(a))); f = S / (abs(d.x) ** 7 + abs(d.y) ** 7) ** (1 / 7); sq.append(bm.verts.new(HP(a, f, 0)))
    for k in range(48): bm.faces.new((ins[k], ins[(k + 1) % 48], sq[(k + 1) % 48], sq[k]))
    bm.normal_update()
    if sum(f.normal.z for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    b = apply(new('b', bm, ['orange'], 'Head'), 'SOLIDIFY', thickness=.014, offset=0); return join('hat_cone', [c, apply(b, 'BEVEL', width=.003, segments=2, limit_method='ANGLE')])
cone()