
# ======== silly costumes: worn instead of a top and bottoms
def suit(name, mats, off=.008, rounds=14, shape=None, low_=.085, hole=None):
    o, bm = base_copy(rounds, off, shape); q = npt - nn * .004
    cut(bm, q, nn, False); keep(bm, lambda c: abs(c.x) > .125 or (c - q).dot(nn) < 0); cut(bm, (0, 0, low_), (0, 0, -1))
    for e in (1, -1): cut(bm, (e * (WRIST - .020), 0, 0), (e, 0, 0))
    seat = [v for v in bm.verts if abs(v.co.x) < .10 and .80 < v.co.z < 1.02 and v.co.y > .03]; was = {v: v.co.copy() for v in seat}
    for _ in range(45): bmesh.ops.smooth_vert(bm, verts=seat, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    for v in seat: v.co = Vector((was[v].x, max(was[v].y, v.co.y + .010 * smooth(.10, .05, abs(v.co.x)) * smooth(1.02, .98, v.co.z)), was[v].z))
    if hole: keep(bm, lambda c: not (abs(c.x) < SHOULDER + hole[2] and hole[0] < c.z < hole[1])) # nothing under the costume to poke through
    bm.normal_update(); return finish(o, bm, name, mats, None)
def patch(on, z, rx, rz, m, out=.004): # an oval piece of cloth sewn on to the front
    tr = tree_of(on); rows = []
    for i in range(1, 15):
        s = i / 14; row = []
        for k in range(48):
            a = k * math.tau / 48; x, zz = math.cos(a) * rx * s, z + math.sin(a) * rz * s; h = tr.ray_cast(Vector((x, -1, zz)), Vector((0, 1, 0))); row.append((h[0] or Vector((x, -.1, zz))) + Vector((0, -out if i < 14 else .002, 0)))
        rows.append(row)
    bm = loft(rows); bm.verts.ensure_lookup_table(); mid_ = bm.verts.new(sum((v.co for v in bm.verts[:48]), Vector()) / 48); bm.verts.ensure_lookup_table()
    for k in range(48): bm.faces.new((bm.verts[k], bm.verts[(k + 1) % 48], mid_))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.y for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    o = new('p', bm, [m]); weigh(o, on); return o
CHAIN = ['pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'Head']
def along_spine(o, stiff=None):
    g = {n: o.vertex_groups.get(n) or o.vertex_groups.new(name=n) for n in CHAIN}; zs = [J[n].z for n in CHAIN]; zs[-1] += .03
    for v in o.data.vertices:
        z = v.co.z; i = max([0] + [k for k in range(6) if z >= zs[k]]); w = smooth(zs[i], zs[i + 1], z) if i < 5 else 0
        g[CHAIN[i]].add([v.index], 1 - w, 'REPLACE')
        if w > 0: g[CHAIN[i + 1]].add([v.index], w, 'REPLACE')
    th = [o.vertex_groups.get(n) or o.vertex_groups.new(name=n) for n in ('thigh_l', 'thigh_r')]
    for v in o.data.vertices: # the hem goes along with the legs
        w = smooth(.98, .74, v.co.z) * .85; sd = smooth(-.09, .09, v.co.x)
        if w > 0: g['pelvis'].add([v.index], 1 - w, 'REPLACE'); th[0].add([v.index], w * sd, 'REPLACE'); th[1].add([v.index], w * (1 - sd), 'REPLACE')
    return o
SHZ = J['upperarm_l'].z; W_ = 1.0 if MAN else .90
# the golf ball
def golf_ball():
    lo, hi = .83, SHZ + .055; c = Vector((0, .020, (lo + hi) / 2)); R_ = Vector((.350 * W_, .245 * W_, (hi - lo) / 2)); n = 300; pts = []
    for i in range(n): z = 1 - 2 * (i + .5) / n; a = i * 2.399963; s = math.sqrt(1 - z * z); pts.append(Vector((math.cos(a) * s, math.sin(a) * s, z)))
    from mathutils.kdtree import KDTree
    kd = KDTree(n); [kd.insert(p, i) for i, p in enumerate(pts)]; kd.balance(); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1)
    for v in bm.verts:
        d = v.co.normalized(); q = kd.find(d)[2]; k = 1 - .040 * (1 - smooth(.035, .085, q)); v.co = c + Vector((d.x * R_.x, d.y * R_.y, d.z * R_.z)) * k
    o = new('b', bm, ['ball']); g = o.vertex_groups.new(name='spine_02'); g.add(range(len(o.data.vertices)), 1, 'REPLACE'); apply(o, 'DECIMATE', ratio=.35)
    for f in o.data.polygons: f.use_smooth = True
    return o
bs = suit('u', ['white'], hole=(.98, SHZ - .07, -.05)); join('costume_ball', [bs, around_neck(bs, CREW, 'c', 'white', 0, 0), golf_ball()])
# the banana
def banana():
    fz = EZ - .012; top_ = TOPZ + .26; pro = [(.72, .196 / W_, .0), (.76, .216 / W_, .0), (.90, .224 / W_, .0), (1.10, .222, .0), (SHZ - .10, .228, .0), (SHZ + .02, .215, .0), (SHZ + .10, .176, .0), (EZ - .06, .148, .0), (EZ + .06, .140, .0), (TOPZ + .02, .108, .0), (TOPZ + .10, .072, .012), (TOPZ + .17, .042, .034), (TOPZ + .20, .032, .048), (top_, .030, .078), (top_ + .012, .022, .084)]
    def prof(z):
        for a, b in zip(pro, pro[1:]):
            if z <= b[0]: u = (z - a[0]) / (b[0] - a[0]); u = max(0, u); return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u
        return pro[-1][1:]
    rows = []; N = 120; R_ = 110; prs = [prof(.72 + (top_ + .012 - .72) * k / R_) for k in range(R_ + 1)]
    for _ in range(6): prs = [prs[k] if k in (0, R_) else tuple((prs[k - 1][i] + prs[k][i] * 2 + prs[k + 1][i]) / 4 for i in (0, 1)) for k in range(R_ + 1)]
    for k in range(R_ + 1):
        z = .72 + (top_ + .012 - .72) * k / R_; r, dy = prs[k]; cy = .020 + (C.y - .020) * smooth(SHZ - .1, EZ, z) - dy; rows.append([Vector((math.sin(i * math.tau / N) * r * W_ * (1 + .035 * math.cos(5 * i * math.tau / N)), cy - math.cos(i * math.tau / N) * r * W_ * ((.86 + .20 * smooth(1.05, .80, z)) if z < SHZ else .86 + .14 * smooth(SHZ, EZ, z)) * (1 + .035 * math.cos(5 * i * math.tau / N)), z)) for i in range(N)])
    bm = loft(rows); bm.verts.ensure_lookup_table(); n = len(bm.verts); bm.faces.new(bm.verts[n - N:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.dot(f.calc_center_median() - Vector((0, .02, 1.2))) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    A, B_ = .068, .090; ins = lambda p: (p.x / A) ** 2 + ((p.z - fz) / B_) ** 2; low_ = {v for v in bm.verts if v.is_boundary}
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < C.y and ins(f.calc_center_median()) < 1], context='FACES')
    edge = [v for v in bm.verts if v.is_boundary and v not in low_]
    for v in edge: s = 1 / math.sqrt(max(ins(v.co), 1e-6)); v.co.x *= s; v.co.z = fz + (v.co.z - fz) * s
    ring_ = sorted((v.co.copy() for v in edge), key=lambda p: math.atan2(p.x / A, (p.z - fz) / B_)); bm.normal_update()
    o = new('b', bm, ['yellow', 'brown'], None, lambda c: 1 if c.z > TOPZ + .205 else 0); apply(o, 'SOLIDIFY', thickness=.010, offset=-1); rr = []
    for i, p in enumerate(ring_):
        nxt = ring_[(i + 1) % len(ring_)]; d = (nxt - ring_[i - 1]).normalized(); u = d.cross(Vector((0, 1, 0))).normalized(); w = d.cross(u); rr.append([p + (u * math.cos(q * math.tau / 8) + w * math.sin(q * math.tau / 8)) * .0065 for q in range(8)])
    b2 = bmesh.new(); r_ = [[b2.verts.new(p) for p in row] for row in rr]
    for i in range(len(rr)):
        for k in range(8): b2.faces.new((r_[i][k], r_[i][(k + 1) % 8], r_[(i + 1) % len(rr)][(k + 1) % 8], r_[(i + 1) % len(rr)][k]))
    bmesh.ops.recalc_face_normals(b2, faces=b2.faces); return along_spine(join('b', [o, new('r', b2, ['cream'])]))
join('costume_banana', [suit('u', ['cream'], hole=(.84, SHZ - .02, -.085 if MAN else -.050)), banana()])
# the frog
def baggy(v):
    p = v.co; x = abs(p.x)
    if x > .16: v.co += v.normal * smooth(.20 if MAN else .16, .34, x) * .012 * smooth(WRIST - .02, WRIST - .07, x)
    if p.z < .86: v.co += Vector((v.normal.x, v.normal.y, 0)) * .014 * smooth(.86, .70, p.z) * smooth(.10, .17, p.z)
    if x < .24: v.co += Vector((v.normal.x, v.normal.y, 0)) * .012 * smooth(.90, 1.0, p.z) * smooth(1.30, 1.15, p.z)
fs = suit('u', ['green'], .014, 26, baggy)
FL = [(0, 36), (25, 31), (42, 15), (54, -12), (60, -38), (68, -56), (80, -62), (180, -62)]
def face_line(a):
    x = abs(math.degrees((a + PI) % math.tau - PI))
    for (x0, y0), (x1, y1) in zip(FL, FL[1:]):
        if x <= x1 + 1e-6: return math.radians(y0 + (y1 - y0) * smooth(0, 1, (x - x0) / (x1 - x0)))
    return math.radians(-62)
fullx = lambda a, e: max(0, look_up(full, a, e) - skull(a, e))
def frog_hood():
    rows = []; N = 128; R_ = 34; lim = lambda r, e: min(r, .150)
    for k in range(1, R_ + 1):
        row = []
        for i in range(N): a = i * math.tau / N - PI; e = PI / 2 + (face_line(a) - PI / 2) * k / R_; row.append(C + ang(a, e) * lim(skull(a, e) + .016 + fullx(a, e) * .8, e))
        rows.append(row)
    for _ in range(3): rows = [rows[k] if k in (0, R_ - 1) else [(rows[k][i - 1] + rows[k][(i + 1) % N] + rows[k - 1][i] + rows[k + 1][i] + rows[k][i] * 2) / 6 for i in range(N)] for k in range(R_)]
    rim = [rows[-1][i] for i in range(N) if abs(i * math.tau / N - PI) < 1.35]
    bm = loft(rows); top = bm.verts.new(C + Vector((0, 0, skull(0, PI / 2) + .016))); bm.verts.ensure_lookup_table()
    for i in range(N): bm.faces.new((bm.verts[i], bm.verts[(i + 1) % N], top))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); h = new('h', bm, ['green'], 'Head'); apply(h, 'SOLIDIFY', thickness=.007, offset=-1)
    g = [h.vertex_groups.get('Head'), h.vertex_groups.new(name='neck_01')]
    for v in h.data.vertices: w = smooth(J['Head'].z + .02, J['Head'].z - .06, v.co.z); g[0].add([v.index], 1 - w, 'REPLACE'); g[1].add([v.index], w, 'REPLACE')
    return [h, new('r', tube(rim, [.0075] * len(rim), 10), ['pale'], 'Head')]
join('costume_frog', [fs, patch(fs, 1.12, .125 * W_, .20, 'pale'), around_neck(fs, THICK, 'c', 'green', 0, 0)] + frog_hood() + big_eyes(CH - .002, -.030, .052, .034))