
# ======== the wardrobe. Every part is an object of its own, named as scripts/hero.gd asks for it: top_polo, legs_shorts, hair_bun, hat_cap ...
from mathutils.bvhtree import BVHTree
MATS = {}
def M(name): # what a part is made of. The colours are given in the game
    if name not in MATS: MATS[name] = mat(name, {'skin': 'e0a37e'}.get(name.split('_')[0], 'c8c8c8'))
    return MATS[name]
WAIST = 1.035 if MAN else 1.075
NECK = J['neck_01'].z + (.004 if MAN else -.012)
SLEEVE = .375 if MAN else .275
WRIST = J['hand_l'].x
ARM_Z = J['upperarm_l'].z
SHOULDER = .222 if MAN else .165
nn = Vector((0, -.60, 1)).normalized() # the neck opening slopes forward
npt = Vector((0, .02, NECK + .012))
STRETCH = J['neck_01'].z - J['pelvis'].z

def finish(o, bm, name, mats, pick, thick=.005, lining=.035):
    """Like done(), but the inside of the cloth is only made near its edges, where it can be seen."""
    o.data.materials.clear()
    for m in mats: o.data.materials.append(M(m))
    for f in bm.faces: f.smooth = True; f.material_index = pick(f.calc_center_median()) if pick else 0
    n = len(bm.verts); bm.verts.index_update(); far = {}
    todo = [v for v in bm.verts if v.is_boundary]
    for v in todo: far[v.index] = 0
    while todo:
        nxt = []
        for v in todo:
            for e in v.link_edges:
                u = e.other_vert(v); d = far[v.index] + e.calc_length()
                if d < lining and d < far.get(u.index, 9): far[u.index] = d; nxt.append(u)
        todo = nxt
    bm.to_mesh(o.data); bm.free(); o.name = name; o.data.name = name; o.parent = arm
    if thick:
        s = o.modifiers.new('S', 'SOLIDIFY'); s.thickness = thick; s.offset = -1; s.use_rim = True
        bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='S')
        if len(o.data.vertices) == 2 * n:
            b2 = bmesh.new(); b2.from_mesh(o.data)
            bmesh.ops.delete(b2, geom=[f for f in b2.faces if all(v.index >= n for v in f.verts) and any(v.index - n not in far for v in f.verts)], context='FACES')
            b2.to_mesh(o.data); b2.free()
        else: print('LINING', name, n, len(o.data.vertices))
    return o
def new(name, bm, mats, bone=None, pick=None):
    me = bpy.data.meshes.new(name); o = bpy.data.objects.new(name, me); scene.collection.objects.link(o)
    for m in mats: me.materials.append(M(m))
    bm.normal_update()
    for f in bm.faces:
        f.smooth = True
        if pick: f.material_index = pick(f.calc_center_median())
    bm.to_mesh(me); bm.free(); o.parent = arm
    if bone: o.vertex_groups.new(name=bone).add(range(len(me.vertices)), 1, 'REPLACE')
    return o
def join(name, parts):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1: bpy.ops.object.join()
    parts[0].name = name; parts[0].data.name = name; return parts[0]
def apply(o, kind, **how):
    m = o.modifiers.new('T', kind)
    for k, v in how.items(): setattr(m, k, v)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='T'); return o
def tree_of(*objs):
    b = bmesh.new()
    for o in objs: b.from_mesh(o.data)
    return BVHTree.FromBMesh(b)
def loft(rows, closed=True, caps=False): # rows of points into a skin
    bm = bmesh.new(); r = [[bm.verts.new(p) for p in row] for row in rows]; n = len(rows[0])
    for i in range(len(r) - 1):
        for k in range(n if closed else n - 1): bm.faces.new((r[i][k], r[i][(k + 1) % n], r[i + 1][(k + 1) % n], r[i + 1][k]))
    if caps: bm.faces.new(r[0][::-1]); bm.faces.new(r[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return bm
def tube(line, rads, n=12, flat=1.0, caps=True): # a round rope along a line of points
    rows = []; up = Vector((0, 0, 1))
    for i, p in enumerate(line):
        d = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        a = d.cross(up); a = d.cross(Vector((0, 1, 0))) if a.length < .1 else a; a.normalize(); b = a.cross(d).normalized(); up = b
        rows.append([p + a * math.cos(q * math.tau / n) * rads[i] + b * math.sin(q * math.tau / n) * rads[i] * flat for q in range(n)])
    return loft(rows, True, caps)
def ball(c, r, seg=20, ring=12):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1)
    r = r if hasattr(r, '__len__') else (r, r, r)
    for v in bm.verts: v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])) + Vector(c)
    return bm

# ---- tops
def shaped(roomy, blouse, hem, waistline):
    def f(v):
        p = v.co; x = abs(p.x)
        if x > .16: v.co += v.normal * smooth(.20 if MAN else .16, SLEEVE, x) * .016 * roomy
        if x < .24:
            k = smooth(WAIST - .02, WAIST + .035, p.z) * (1 - smooth(WAIST + .05, WAIST + .17, p.z))
            v.co += Vector((v.normal.x, v.normal.y, 0)) * k * .007 * blouse
            v.co += v.normal * math.sin(p.z * 95 + x * 40) * (1 - smooth(WAIST + .02, WAIST + .13, p.z)) * smooth(.05, .13, x) * .0022
            g = smooth(WAIST - .01, WAIST + .11, p.z) * (1 - smooth(WAIST + .15, WAIST + .34, p.z)); v.co.x *= 1 + (.21 if MAN else .13) * g * waistline; v.co.y = .02 + (v.co.y - .02) * (1 + .05 * g * waistline)
            if hem < WAIST - .03: # worn over the trousers
                v.co += Vector((v.normal.x, v.normal.y, 0)) * (1 - smooth(WAIST - .02, WAIST + .07, p.z)) * .013
    return f
SHIRTS = {}
PL = NECK - (.115 if MAN else .10)
def cloth(name, sleeve, hem, off=.009, rounds=26, roomy=1.0, blouse=1.0, waistline=1.0, cuff=.026, rib=0.0, placket=False, cuffm='trim', arms=None, thick=.005, deep=0.0):
    o, bm = base_copy(rounds, off, shaped(roomy, blouse, hem, waistline))
    q = npt - nn * deep
    cut(bm, (0, 0, hem), (0, 0, -1)); cut(bm, q, nn, False); keep(bm, lambda c: abs(c.x) > .125 or (c - q).dot(nn) < 0)
    sl = .12
    for e in (1, -1): cut(bm, (e * sleeve, 0, ARM_Z), (e, 0, sl))
    for e in (1, -1): cut(bm, (e * (sleeve - cuff), 0, ARM_Z), (e, 0, sl), False)
    if arms:
        for e in (1, -1): cut(bm, (e * arms, 0, ARM_Z), (e, 0, .12), False)
        for e in (1, -1): cut(bm, (e * (arms + .014), 0, ARM_Z), (e, 0, .12), False)
    if rib: cut(bm, (0, 0, hem + rib), (0, 0, 1), False)
    if placket:
        for e in (1, -1): cut(bm, (e * .015, 0, 0), (1, 0, 0), False)
        cut(bm, (0, 0, PL), (0, 0, 1), False)
    side = lambda c, x, s: abs(c.x) + (c.z - ARM_Z) * s - x
    def pick(c):
        if side(c, sleeve - cuff, sl) > 0: return 1
        if rib and c.z < hem + rib: return 1
        if arms and side(c, arms + .014, .12) > 0: return 2
        if arms and side(c, arms, .12) > 0: return 1
        if placket and abs(c.x) < .015 and c.y < 0 and c.z > PL: return 3
        return 0
    SHIRTS[name] = finish(o, bm, name, ['main', cuffm, 'second', 'trim'], pick, thick); return SHIRTS[name]
def weigh(o, like):
    for g in like.vertex_groups:
        if g.name not in o.vertex_groups: o.vertex_groups.new(name=g.name)
    apply(o, 'DATA_TRANSFER', object=like, use_vert_data=True, data_types_verts={'VGROUP_WEIGHTS'}, vert_mapping='POLYINTERP_NEAREST')
NB = tree_of(body); PI_ = math.pi
def around_neck(shirt, profile, name, m, gap=.20, thick=.004, point=.75, deep=0.0, on=()):
    st = tree_of(shirt, *on); ax = Vector((1, 0, 0)); ay = nn.cross(ax).normalized(); cen = npt - nn * deep; N = 72; rad = []
    ang = [gap + (math.tau - 2 * gap) * k / N for k in range(N + 1 if gap else N)]
    for a in ang:
        d = ax * math.sin(a) - ay * math.cos(a); far = .05
        for h in (0, .012, .024):
            q = NB.ray_cast(cen + nn * h + d * .11, -d, .11)
            if q[0]: far = max(far, .11 - q[3])
        rad.append(min(far, .092 + deep * .5))
    L = len(rad)
    for _ in range(8): rad = [rad[k] if gap and k in (0, L - 1) else (rad[k - 1] + rad[k] * 2 + rad[(k + 1) % L]) / 4 for k in range(L)]
    global collar_rad; collar_rad = lambda b, r_=list(rad), L_=L: r_[int(round(((PI_ - b) % math.tau) / math.tau * L_)) % L_]
    rows = []
    for dr, h in profile:
        row = []
        for k, a in enumerate(ang):
            d = ax * math.sin(a) - ay * math.cos(a); pt = 1 + point * smooth(.45, 1, max(0, math.cos(a)))
            p = cen + d * (rad[k] + dr * (pt if h is None else 1)) + nn * (h or 0)
            if h is None:
                q = st.ray_cast(p + nn * .08, -nn, .25); f_ = q[0] + nn * .0065 if q[0] else p; u = smooth(.35, -.05, math.cos(a)) # at the back it hangs down, on the outside of the cloth
                if u > 0:
                    t_ = cen + d * (rad[k] + dr) + nn * (.012 - (dr - .026) * 2.6); h_ = st.find_nearest(t_); n_ = h_[1] if h_[1].dot(d) + h_[1].dot(nn) > 0 else -h_[1]; f_ = f_.lerp(h_[0] + n_ * .0085, u)
                p = f_
            row.append(p)
        rows.append(row)
    bm = loft(rows, not gap)
    if sum(f.normal.z for f in bm.faces if f.calc_center_median().y > 0) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    o = new(name, bm, [m]); weigh(o, shirt) # it goes with the shirt it is sewn to
    return apply(o, 'SOLIDIFY', thickness=thick, offset=-1) if thick else o
FOLD = ((.006, -.016), (.007, .006), (.009, .022), (.013, .026), (.019, .022), (.026, .010), (.034, None), (.041, None))
THICK = ((.004, -.014), (.006, .002), (.010, .013), (.017, .017), (.025, .013), (.036, None), (.046, None))
CREW = ((.004, -.014), (.006, .000), (.009, .006), (.014, .007), (.019, .001), (.022, -.010), (.020, -.018))
def buttons(shirt, n=2):
    st = tree_of(shirt); out = []
    for i in range(n):
        h = st.ray_cast(Vector((0, -1, PL + .022 + i * .036)), Vector((0, 1, 0)))
        if h[0]: out.append(new('b', ball(h[0], (.0062, .0028, .0062), 12, 6), ['button'], 'spine_03'))
    return out
HEM, OVER = WAIST - .02, WAIST - .075
s = cloth('top_polo', SLEEVE, HEM, placket=True); join('top_polo', [s, around_neck(s, FOLD, 'c', 'trim')] + buttons(s))
s = cloth('top_tee', SLEEVE, OVER, cuff=.010, rib=.010, cuffm='main'); join('top_tee', [s, around_neck(s, CREW, 'c', 'trim', 0, 0)])
s = cloth('top_long', WRIST - .022, OVER, cuff=.024, rib=.014, blouse=.4); join('top_long', [s, around_neck(s, CREW, 'c', 'trim', 0, 0)])
s = cloth('top_jumper', WRIST - .022, OVER + .01, off=.015, rounds=30, roomy=1.4, cuff=.045, rib=.045, blouse=1.6, cuffm='rib'); join('top_jumper', [s, around_neck(s, THICK, 'c', 'rib', 0, .004, .12)])
s = cloth('top_vest', SLEEVE, OVER + .01, off=.012, cuff=.012, rib=.040, arms=SHOULDER + .012, cuffm='trim'); vc = around_neck(s, [(a + .012, b - .006) for a, b in CREW], 'v', 'trim', 0, 0); join('top_vest', [s, around_neck(s, FOLD, 'c', 'second', on=(vc,)), vc])
ELBOW = J['lowerarm_l'].x; CUFF = WRIST - .022 - .045
def crease(x): return max(0, 1 - abs(((x / math.tau) % 1) * 2 - 1) * 1.5) ** 1.5 # a soft ridge now and then
def heavy(v): # thick cloth: it bunches at the elbow, over the cuffs and over the waistband
    p = v.co; x = abs(p.x); o = 0
    if x > SHOULDER:
        q = math.atan2(p.z - ARM_Z, p.y - J['lowerarm_l'].y); e = 1 if p.x > 0 else -1
        o += .0085 * crease((x - ELBOW) * 150 + 1.3 * math.sin(q + .6 * e)) * math.exp(-((x - ELBOW) / .050) ** 2) * (.35 + .65 * smooth(-.4, .9, math.sin(q - .8)))
        o += .0095 * crease((x - CUFF) * 190 + 1.1 * math.sin(q * 1 + 2)) * smooth(CUFF - .105, CUFF - .030, x) * smooth(CUFF + .004, CUFF - .008, x)
        o += .010 * smooth(CUFF - .060, CUFF - .012, x) * smooth(CUFF + .004, CUFF - .008, x) - .0045 * smooth(CUFF - .004, CUFF + .006, x)
        o += .0050 * crease((x - SHOULDER) * 100 + 2.2 * math.sin(q)) * smooth(SHOULDER + .14, SHOULDER + .04, x) * smooth(SHOULDER, SHOULDER + .03, x)
    else:
        lo_ = OVER + .045; q = math.atan2(p.x, -(p.y - .02))
        o += .0100 * smooth(lo_ + .075, lo_ + .014, p.z) * smooth(lo_ - .004, lo_ + .008, p.z) - .0030 * smooth(lo_ + .004, lo_ - .006, p.z)
        o += .0075 * crease((p.z - lo_) * 120 + 1.7 * math.sin(q * 2 + .5)) * smooth(lo_ + .130, lo_ + .045, p.z) * smooth(lo_, lo_ + .015, p.z) * (.4 + .6 * abs(math.sin(q)))
        s_ = smooth(.07, .13, x) * smooth(SHZ_ - .28, SHZ_ - .16, p.z) * smooth(SHZ_ - .05, SHZ_ - .10, p.z) # from the arm across the side
        o += .0060 * crease((p.z + x * 1.1) * 85) * s_
    v.co += v.normal * o
SHZ_ = J['upperarm_l'].z
_shaped = shaped
def shaped(*q):
    f = _shaped(*q)
    def both(v): f(v); heavy(v)
    return both
s = cloth('top_hoodie', WRIST - .022, OVER, off=.017, rounds=30, roomy=1.6, cuff=.045, rib=.045, blouse=1.6, cuffm='rib'); shaped = _shaped
def hood(collar): # it lies down the back, open at the top, and its two sides come round to meet under the chin
    st = tree_of(s); ct = tree_of(s, collar); big = 1.0 if MAN else .84; N, R = 73, 26; rows = []
    base = [collar_rad(a) for a in [(k / (N - 1) * 2 - 1) * PI_ for k in range(N)]]
    for i in range(R + 1):
        t = i / R; row = []
        for k in range(N):
            b = (k / (N - 1) * 2 - 1) * PI_; w = max(0, math.cos(b / 2)) ** 1.6; d = Vector((math.sin(b), math.cos(b), 0)) # b is 0 at the back
            r0 = base[k]; dn = d - nn * d.dot(nn); dn.normalize()
            P0 = npt + dn * (r0 + .010) + nn * .004; P1 = npt + dn * (r0 + .020 + .026 * w * big) + nn * (.016 + .004 * w) # inside, and the edge of the opening
            T = P1 + d * (.018 + .070 * w * big) + Vector((0, 0, -.022 - .125 * w * big)); h = st.find_nearest(T); n_ = h[1] if h[1].dot(T - Vector((0, .02, T.z))) + h[1].z * .05 > 0 else -h[1]
            Q = h[0] + n_ * .006; O = (P1 + Q) / 2 + (d + Vector((0, 0, .55))).normalized() * (.016 + .070 * w * big) # how far it stands out
            if t < .16: u = t / .16; p = P0.lerp(P1, u) + nn * .005 * math.sin(u * 3.14)
            else:
                u = (t - .16) / .84; p = P1 * (1 - u) ** 3 + (P1 + (O - P1) * 1.10 + nn * .012) * 3 * u * (1 - u) ** 2 + (O * 1.0 + (Q - O) * .35 + d * .018 * w) * 3 * u * u * (1 - u) + Q * u ** 3
                f_ = math.sin(u * 3.14) * w; out = (p - (P1 + Q) / 2); out = out.normalized() if out.length > 1e-5 else d
                p += out * f_ * (.0048 * smooth(.20, .50, u) * crease(u * 15 + 1.5 * math.sin(b * 2.0) + abs(b) * 2.2) - .004 - .006 * math.exp(-(b / .05) ** 2)) # creases, and the seam down the middle
            if t > .1:
                g = ct.find_nearest(p, .08)
                if g[0]:
                    m_ = g[1] if g[1].dot(d) + g[1].z > 0 else -g[1]; e_ = .007 if t < .97 else -.004
                    if (p - g[0]).dot(m_) < e_ or t >= .97: p = g[0] + m_ * e_
            row.append(p + Vector((0, 0, .0035 * smooth(2.9, PI_, abs(b)) * (1 if b > 0 else -.3))))
        rows.append(row)
    for _ in range(4): rows = [rows[0]] + [[rows[i][k] if k in (0, N - 1) else (rows[i][k] * 4 + rows[i - 1][k] + rows[i + 1][k] + rows[i][k - 1] + rows[i][k + 1]) / 8 for k in range(N)] for i in range(1, R)] + [rows[R]]
    bm = loft(rows, False)
    if sum(f.normal.z for f in bm.faces if f.calc_center_median().y > 0) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table(); edge_ = {f.index for f in bm.faces if f.index < 4 * (N - 1)}
    h_ = new('h', bm, ['main', 'rib']); 
    for f in h_.data.polygons: f.material_index = 1 if f.index in edge_ else 0
    weigh(h_, s); global HOOD_; HOOD_ = h_.copy(); HOOD_.data = h_.data.copy(); return h_
def stitched(line, r=.0021, m='rib'): # a raised seam along the cloth
    st = tree_of(s); pts = []
    for p in line:
        h = st.find_nearest(p); 
        if h[0]: pts.append(h[0] + (h[1] if h[1].dot(p - h[0]) >= 0 else -h[1]) * .0008)
    o = new('s', tube(pts, [r] * len(pts), 6), [m]); weigh(o, s); return o
def ring_cast(at, ax_, n=40): # points round the cloth where a plane goes through it
    st = tree_of(s); u = ax_.orthogonal().normalized(); w = ax_.cross(u); out = []
    for k in range(n + 1):
        d = u * math.cos(k * math.tau / n) + w * math.sin(k * math.tau / n); h = st.ray_cast(at + d * .30, -d, .30); out.append((h[0] or at) + d * .004)
    return out
def pouch(shirt):
    st = tree_of(shirt); rows = []
    for i in range(13):
        t = i / 12; z = OVER + .055 + .115 * t; w = .085 if t < .35 else .085 - .035 * (t - .35) / .65; row = []
        for k in range(25):
            x = (k / 24 - .5) * 2 * w; h = st.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0))); edge = min(k, 24 - k, i, 12 - i); row.append((h[0] or Vector((x, -.1, z))) + Vector((0, -.0085 if edge else .002, 0)))
        rows.append(row)
    o = new('p', loft(rows, False), ['main'])
    if sum(f.normal.y for f in o.data.polygons) > 0: o.data.flip_normals()
    weigh(o, shirt); return o
hs = tree_of(s); cords = []
for e in (1, -1):
    line = []
    for i in range(9):
        z = PL + .060 - i * .013; h = hs.ray_cast(Vector((e * (.030 + .002 * i), -1, z)), Vector((0, 1, 0))); line.append((h[0] or Vector((e * .03, -.1, z))) + Vector((0, -.004, 0)))
    cords.append(new('s', tube(line, [.0035] * 8 + [.005], 8), ['trim'], 'spine_03'))
hc_ = around_neck(s, THICK, 'c', 'rib', 0, .004, .12); HCOL_ = hc_.copy(); HCOL_.data = hc_.data.copy()
sm_ = [stitched(ring_cast(Vector((e * (SHOULDER + .012), J['upperarm_l'].y, ARM_Z)), Vector((1, 0, .10 * e)).normalized())) for e in (1, -1)]
join('top_hoodie', [s, hc_, hood(hc_), pouch(s)] + sm_ + cords)
s = cloth('top_sleeveless', SHOULDER, HEM, cuff=.012, placket=True, blouse=.5); join('top_sleeveless', [s, around_neck(s, FOLD, 'c', 'trim')] + buttons(s))
s = cloth('top_fitted', SLEEVE - .07, HEM, off=.006, rounds=20, roomy=.5, blouse=.3, waistline=.45, cuff=.018, placket=True); join('top_fitted', [s, around_neck(s, FOLD, 'c', 'trim')] + buttons(s))

# ---- bottoms
leg_y = lambda z: J['thigh_l'].y + (J['foot_l'].y - J['thigh_l'].y) * smooth(.62, .08, z) * .8
def legs(wide, folds=1.0):
    def f(v):
        p = v.co
        if p.z < .86:
            e = 1 if p.x > 0 else -1; c = Vector((e * (J['thigh_l'].x + .004), leg_y(p.z), p.z)); d = p - c; r = d.length; z = p.z
            fold = math.sin(z * 105 + math.atan2(d.y, d.x * e) + e) * smooth(.36, .20, z) * smooth(.12, .17, z) * .0075 + math.sin(z * 80 + d.x * 30) * smooth(.60, .55, z) * smooth(.44, .49, z) * .004
            w = min(wide(z), .110 if d.x * e < 0 and abs(p.x) < .02 else 9)
            v.co = c + d.normalized() * (r + (max(r, w) - r) * smooth(.86, .66, z) + fold * folds)
    return f
def bottom(name, shape, low, cuff, off=.010, stripe=True, rounds=16, cuffm='legs2'):
    o, bm = base_copy(rounds, off, shape); cut(bm, (0, 0, WAIST), (0, 0, 1)); cut(bm, (0, 0, low), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30)
    if cuff: cut(bm, (0, 0, cuff), (0, 0, 1), False)
    if stripe:
        for d in (-.012, .012): cut(bm, (0, .040 + d, 0), (0, 1, 0), False)
    seat = [v for v in bm.verts if abs(v.co.x) < .10 and .80 < v.co.z < WAIST - .015 and v.co.y > .03 and not v.is_boundary]
    was = {v: v.co.copy() for v in seat}
    for _ in range(45): bmesh.ops.smooth_vert(bm, verts=seat, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in seat: v.co = Vector((was[v].x, max(was[v].y, v.co.y + .010 * smooth(.10, .05, abs(v.co.x)) * smooth(WAIST - .015, WAIST - .05, v.co.z)), was[v].z))
    return finish(o, bm, name, ['legs', cuffm, 'stripe'], lambda c: 1 if c.z < cuff else 2 if stripe and .028 < c.y < .052 and abs(c.x) > J['thigh_l'].x else 0)
k = 1.0 if MAN else .94
bottom('legs_trousers', legs(lambda z: k * (.098 - .016 * smooth(.55, .12, z)) * (1 - .22 * smooth(.165, .125, z))), .085, .135)
bottom('legs_slim', legs(lambda z: k * (.080 - .022 * smooth(.62, .16, z)), .45), .085, .100, .006, False, 12)
bottom('legs_shorts', legs(lambda z: k * (.104 + .012 * smooth(.62, .52, z)), 0), .545, .565)
bottom('legs_plus', legs(lambda z: k * (.100 + .026 * smooth(.62, .46, z) * smooth(.36, .43, z) - .034 * smooth(.40, .365, z)), .5), .345, .375, .010, False)
def skirt(name, hem, mats, top_z=WAIST, flare=.040):
    N, R = 144, 22; rows = []; run = [0] * N; rings = []
    for i in range(R + 1):
        t = i / R; z = top_z + (hem - top_z) * t; row = []
        for q in range(N):
            a = q * math.tau / N; d = Vector((math.sin(a), -math.cos(a), 0)); far = 0
            for zz in (z, z + .02, z + .05):
                if zz <= top_z + .01:
                    h = NB.ray_cast(Vector((0, .035, zz)) + d * .6, -d, .6)
                    if h[0] and abs(h[0].x) < .28: far = max(far, .6 - h[3])
            row.append(far)
        run = [max(a, b) for a, b in zip(run, row)]; sm = run
        for _ in range(int(3 + t * 14)): sm = [(sm[q - 1] + sm[q] * 2 + sm[(q + 1) % N]) / 4 for q in range(N)]
        ring = []
        for q in range(N):
            a = q * math.tau / N; pl = (q % 6) / 6.0; r = max(sm[q], run[q] - .002) + .010 + t * flare + (pl - .4) * .017 * smooth(.12, .6, t); ring.append(Vector((math.sin(a) * r, .035 - math.cos(a) * r, z)))
        rings.append(ring)
    bm = loft(rings)
    if sum(f.normal.dot(Vector((f.calc_center_median().x, f.calc_center_median().y - .035, 0))) for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    o = bpy.data.objects.new(name, bpy.data.meshes.new(name)); scene.collection.objects.link(o); finish(o, bm, name, mats, lambda c: 1 if c.z < hem + .024 else 0, .004)
    g = {n: o.vertex_groups.new(name=n) for n in ('pelvis', 'thigh_l', 'thigh_r')}
    for v in o.data.vertices:
        t = (top_z - v.co.z) / (top_z - hem); w = smooth(.05, .75, t) * .92; sd = smooth(-.07, .07, v.co.x)
        for n, x in (('pelvis', 1 - w), ('thigh_l', w * sd), ('thigh_r', w * (1 - sd))): g[n].add([v.index], x, 'REPLACE')
    return o
def under(v):
    if v.co.z < .90: v.co += v.normal * .004
def pants(): 
    o, bm = base_copy(10, .006, under); cut(bm, (0, 0, .84), (0, 0, 1)); cut(bm, (0, 0, .73), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30); return finish(o, bm, 'u', ['legs2'], None)
join('legs_skort', [skirt('k', .755, ['legs', 'trim']), pants()])
s = cloth('top_dress', SHOULDER, HEM, cuff=.012, placket=True, blouse=0); join('top_dress', [s, around_neck(s, FOLD, 'c', 'trim'), skirt('k', .735, ['main', 'trim'], WAIST + .004, .050), pants()] + buttons(s))
def snug(v): v.co += Vector((v.normal.x, v.normal.y, 0)) * .005
o, bm = base_copy(20, .016, snug); cut(bm, (0, 0, WAIST + .014), (0, 0, 1)); cut(bm, (0, 0, WAIST - .024), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30)
front = min(v.co.y for v in bm.verts); belt = finish(o, bm, 'belt', ['belt'], None, .008)
def box(c, s, m, bone, bev=.004):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + Vector(c)
    return apply(new('x', bm, [m], bone), 'BEVEL', width=bev, segments=3)
join('belt', [belt, box((0, front - .003, WAIST - .005), (.052, .012, .044), 'gold', 'pelvis'), box((0, front - .0085, WAIST - .005), (.030, .006, .022), 'belt', 'pelvis', .002)])

# ---- gloves, wristbands, socks
def puff(v):
    x = abs(v.co.x)
    if x > WRIST - .06: v.co += v.normal * (.0008 + .0045 * (1 - smooth(WRIST, WRIST + .035, x)))
def band(v): v.co += v.normal * .006
for e, sd in ((1, 'l'), (-1, 'r')):
    o, bm = base_copy(0, .0022, puff); cut(bm, (e * (WRIST - .012), 0, 0), (-e, 0, 0)); cut(bm, (e * (WRIST + .016), 0, 0), (e, 0, 0), False)
    finish(o, bm, 'glove_' + sd, ['glove', 'glove2'], lambda c: 1 if abs(c.x) < WRIST + .016 else 0, .002, .02)
    o, bm = base_copy(6, .004, band); cut(bm, (e * (WRIST - .015), 0, 0), (e, 0, 0)); cut(bm, (e * (WRIST - .062), 0, 0), (-e, 0, 0))
    finish(o, bm, 'band_' + sd, ['trim'], None, .006)
def sock(v): v.co += v.normal * (.003 + .003 * smooth(.40, .43, v.co.z))
o, bm = base_copy(5, .003, sock); cut(bm, (0, 0, .445), (0, 0, 1)); cut(bm, (0, 0, .06), (0, 0, -1))
for z in (.385, .400, .415, .430): cut(bm, (0, 0, z), (0, 0, 1), False)
finish(o, bm, 'socks_long', ['sock', 'trim'], lambda c: 1 if .385 < c.z < .400 or .415 < c.z < .430 else 0, .003)
o, bm = base_copy(5, .003, lambda v: setattr(v, 'co', v.co + v.normal * .003)); cut(bm, (0, 0, .225), (0, 0, 1)); cut(bm, (0, 0, .06), (0, 0, -1)); cut(bm, (0, 0, .205), (0, 0, 1), False)
finish(o, bm, 'socks_short', ['sock', 'trim'], lambda c: 1 if c.z > .205 else 0, .003)

# ---- shoes: a rounded shell round each foot on a thick sole
def shoe_for(s, kind):
    e = 1 if s == 'l' else -1; G = 1.24 if MAN else 1.18; c = Vector((e * J['foot_l'].x, .02, 0)); me = bpy.data.meshes.new('shoe'); o = bpy.data.objects.new('shoe', me); scene.collection.objects.link(o); whole = bmesh.new()
    low_back = lambda y: .118 - .058 * smooth(-.025, .035, y) # it stops at the ankle behind, so that trousers go into it
    for lo, hi in ((0, .118),) + (((.06, .236),) if kind == 'boot' else ()):
        bm = bmesh.new()
        for v in body.data.vertices:
            p = v.co
            if lo < p.z < hi and p.x * e > 0 and abs(p.x) < .3 and (p.z < low_back(p.y) if lo == 0 else p.y > -.01):
                q = c + (p - c) * G if lo == 0 else p + Vector((v.normal.x, v.normal.y, 0)) * (.0135 + .006 * smooth(.185, .225, p.z) + .007 * smooth(.125, .085, p.z)); q.z = max(.022, p.z * 1.10 + .024); q.z += smooth(-.05, -.15, p.y) * .012 if p.z > .025 else 0; bm.verts.new(q)
        bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); t = bpy.data.meshes.new('t'); bm.to_mesh(t); bm.free(); whole.from_mesh(t)
    whole.to_mesh(me); whole.free()
    apply(o, 'REMESH', mode='VOXEL', voxel_size=.0068); apply(o, 'SMOOTH', iterations=14, factor=.5)
    bm = bmesh.new(); bm.from_mesh(me)
    for v in bm.verts: v.co.z -= smooth(.075, .0, v.co.y) * smooth(-.13, -.05, v.co.y) * max(0, v.co.z - .070) * (.18 if kind != 'boot' else .10)
    sole = .040
    for z in (sole - .004, sole + .006): cut(bm, (0, 0, z), (0, 0, 1), False)
    seams = {'trainer': (-.100, .098), 'golf': (-.062, .012), 'boot': (-.100, .110)}[kind]
    for y in seams: cut(bm, (0, y, 0), (0, 1, .25 if kind != 'golf' else -.25), False)
    if kind == 'boot': cut(bm, (0, 0, .185), (0, 0, 1), False)
    bm.normal_update()
    low = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        if v.co.z < sole - .0035:
            k = Vector((v.normal.x, v.normal.y, 0)); v.co += k.normalized() * .008 if k.length > .2 else Vector(); v.co.z = (v.co.z - low) / (sole - .004 - low) * (sole - .004)
    def pick(c):
        y = c.y + c.z * (.25 if kind != 'golf' else -.25)
        if c.z < sole - .004: return 2
        if kind == 'golf': return 1 if seams[0] < y < seams[1] else 0
        if c.z < sole + .006: return 1
        return 1 if y < seams[0] or y > seams[1] or (kind == 'boot' and c.z > .185) else 0
    for f in bm.faces: f.smooth = True; f.material_index = pick(f.calc_center_median())
    bm.to_mesh(me); bm.free()
    for m in ('shoe', 'shoe2', 'sole'): me.materials.append(M(m))
    st = tree_of(o); parts = [o]; cx = e * J['foot_l'].x; o.parent = arm; o.vertex_groups.new(name='foot_' + s).add(range(len(me.vertices)), 1, 'REPLACE')
    for i in range(4 if kind != 'boot' else 6): # laces
        y = -.078 + .020 * i if i < 4 else -.022; z0 = .40; line = []
        for q in range(9):
            x = cx + (q / 8 - .5) * .052
            if i < 4: h = st.ray_cast(Vector((x, y, z0)), Vector((0, 0, -1)))
            else: h = st.ray_cast(Vector((x, -.4, .125 + .026 * (i - 4))), Vector((0, 1, 0)))
            line.append((h[0] or Vector((x, y, .06))) + (h[1] or Vector((0, 0, 1))) * .001)
        parts.append(new('l', tube(line, [.0052] * 9, 8), ['shoe2' if kind != 'golf' else 'sole'], 'foot_' + s))
    toe = J['ball_' + s].y
    for p in parts: # it bends where the toes do
        gs = [p.vertex_groups.get(n + s) or p.vertex_groups.new(name=n + s) for n in ('foot_', 'ball_')]
        for v in p.data.vertices:
            w = smooth(toe + .030, toe - .030, v.co.y); up_ = smooth(.085, .135, v.co.z) if kind == 'boot' and w == 0 else 0; gs[0].add([v.index], (1 - w) * (1 - up_), 'REPLACE'); gs[1].add([v.index], w, 'REPLACE')
            if up_: (p.vertex_groups.get('calf_' + s) or p.vertex_groups.new(name='calf_' + s)).add([v.index], up_, 'REPLACE') # a high top goes with the leg
    return parts
for kind in ('golf', 'trainer', 'boot'): join('shoes_' + kind, shoe_for('l', kind) + shoe_for('r', kind))
def over_shoes(name, gap=.0095): # long trousers go outside the socks and the high tops
    o = bpy.data.objects[name]; inner = tree_of(bpy.data.objects['shoes_boot'], bpy.data.objects['socks_short']); mine = tree_of(o); A, Z = 48, 30; z0, z1 = .085, .320; most = 0
    for e in (1, -1):
        mid = lambda z: Vector((e * J['foot_l'].x, leg_y(z), z)); f_ = []
        for j in range(Z):
            z = z0 + (z1 - z0) * j / (Z - 1); c = mid(z); row = []
            for i in range(A):
                d = Vector((math.sin(i * math.tau / A), -math.cos(i * math.tau / A), 0)); a_ = inner.ray_cast(c + d * .16, -d, .16); b_ = mine.ray_cast(c + d * .16, -d, .16)
                row.append(min(.030 if d.y > -.3 else .014, max(0, b_[3] - a_[3] + gap)) * smooth(.086, .104, z) if a_[0] and b_[0] else 0)
            f_.append(row)
        for r_ in range(8): f_ = [[max(f_[j][i] if r_ < 6 else 0, (f_[j][i - 1] + f_[j][(i + 1) % A] + f_[max(0, j - 1)][i] + f_[min(Z - 1, j + 1)][i]) / 4) for i in range(A)] for j in range(Z)]
        most = max(most, max(map(max, f_)))
        for v in o.data.vertices:
            if v.co.x * e <= 0 or not z0 < v.co.z < z1: continue
            c = mid(v.co.z); d = v.co - c; x = (math.atan2(d.x, -d.y) / math.tau * A) % A; i = int(x); u = x - i; y = (v.co.z - z0) / (z1 - z0) * (Z - 1); j = min(int(y), Z - 2); t = y - j
            v.co += d.normalized() * ((f_[j][i % A] * (1 - u) + f_[j][(i + 1) % A] * u) * (1 - t) + (f_[j + 1][i % A] * (1 - u) + f_[j + 1][(i + 1) % A] * u) * t)
    print('NOTE', name, 'let out by', round(most, 4))
over_shoes('legs_trousers'); over_shoes('legs_slim')
