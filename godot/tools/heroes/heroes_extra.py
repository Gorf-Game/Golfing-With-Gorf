
# ======== more of everything: hair for him, for her and for both, glasses, and small things to wear
def along_(pts, n): # a smooth line through some points
    out = []
    for i in range(n + 1):
        x = i / n * (len(pts) - 1); k = min(int(x), len(pts) - 2); u = x - k; p = [pts[max(0, k - 1)], pts[k], pts[k + 1], pts[min(len(pts) - 1, k + 2)]]
        out.append(((p[1] * 2) + (p[2] - p[0]) * u + (p[0] * 2 - p[1] * 5 + p[2] * 4 - p[3]) * u * u + (p[1] * 3 - p[0] - p[2] * 3 + p[3]) * u ** 3) / 2)
    return out
def lock(dirs, outs, rads, n=14, flat=.8): # a lock of hair over the head: which ways it passes, how far out, how thick
    ds = along_([Vector(d).normalized() for d in dirs], n); q = lambda l, t: l[min(int(t * (len(l) - 1)), len(l) - 2)] * (1 - (t * (len(l) - 1) - min(int(t * (len(l) - 1)), len(l) - 2))) + l[min(int(t * (len(l) - 1)), len(l) - 2) + 1] * (t * (len(l) - 1) - min(int(t * (len(l) - 1)), len(l) - 2))
    line = []
    for i, d in enumerate(ds): d = d.normalized(); a, e = math.atan2(d.x, -d.y), math.asin(max(-1, min(1, d.z))); line.append(C + d * (skull(a, e) + q(outs, i / n)))
    return new('k', tube(line, [q(rads, i / n) for i in range(n + 1)], 10, flat), ['hair'], 'Head')
def spike(d, tip, r, out=.004): # one tuft, from the head at d towards tip
    d = Vector(d).normalized(); a, e = math.atan2(d.x, -d.y), math.asin(d.z); p = C + d * (skull(a, e) + out); t = Vector(tip); bend = Vector((0, 0, .10 * t.length))
    return new('k', tube([p, p + t * .33 + bend * .5, p + t * .7 + bend, p + t], [r, r * .88, r * .50, r * .10], 9), ['hair'], 'Head')
def outside(o): # nowhere inside the skull
    for v in o.data.vertices:
        a, e, q = polar(v.co); lim = skull(a, e) + .004
        if q < lim and e > hairline(a) + .02: v.co = C + ang(a, e) * lim
    return o
def tufts(n, low, make): # tufts all over the head, right down to the hairline: make(d, a, e, up) with up from 0 at the hairline to 1 well above it
    out = []
    for i in range(n):
        z = 1 - (i + .5) / n * (1 - low); e = math.asin(z); a = (i * 2.399963) % math.tau - PI; m_ = e - hairline(a)
        if m_ > .035: out.append(make(ang(a, e), a, e, smooth(.03, .55, m_)))
    return [o for o in out if o]
def spiky():
    random.seed(7); parts = [cap('c', lambda a, e, t: .007 + .012 * smooth(-.2, .9, e) + strand(a, e, 21, .0012))]
    def one(d, a, e, up):
        top = smooth(.05, .80, e); L = (.013 + .005 * up + .044 * top * up) * random.uniform(.85, 1.15)
        lying = Vector((d.x * .45, .62 - .35 * smooth(.2, -.9, d.y), -.42 * (1 - top))) + d * .06 # on the sides it lies back and down, on top it stands
        stands = d * .75 + Vector((d.x * .25, -.30 * smooth(.4, -.9, d.y), .75)); w = lying.normalized().lerp(stands.normalized(), smooth(.10, .75, e)).normalized()
        return spike(d, w * L, .0095 + .0025 * up + .0065 * top * up, .002 + .003 * up)
    return outside(join('hair_spiky', [fuse(join('w', parts + tufts(250, -.62, one)), .0040, 2), cap('c', lambda a, e, t: .0060 + .010 * smooth(-.2, .9, e))]))
spiky()
def sides(a, e, t): return .0065 + .0165 * smooth(-.30, .50, e) + strand(a, e, 17, .0012) # thin at the hairline, and as thick as what is over it higher up
def combed(e_top, first=0): # locks down the sides and the back, from under what is brushed over them to the hairline
    ls = []
    for s_ in (1, -1):
        for k in range(first, 11):
            a = .92 + 2.15 * k / 10; a1 = min(PI, a + .16); lo = hairline(a1) + .05; hi = max(e_top, lo + .35)
            ls.append(lock([ang(s_ * max(.62, a - .22), hi), ang(s_ * (a - .10), hi + (lo - hi) * .38), ang(s_ * (a + .06), hi + (lo - hi) * .72), ang(s_ * a1, lo)], [.012, .013, .009, .002], [.0125, .0135, .0120, .0035], 12, .7))
    return ls
def swept(name, high, e_side, random_, front, under): # parted on one side, and brushed over to the other
    random.seed(random_); parts = combed(e_side + .12, 0 if MAN else 3)
    for j in range(13):
        t = j / 12; y = -.80 + 1.45 * t; f = 1 - smooth(0, .30, t); x1 = -.93
        a0 = Vector((.50, y * .92, .80)); mid = Vector((-.10, y * 1.04 - .10 * f, .92 - .16 * f)); a1 = Vector((x1, y * .80 - .02 * f, e_side - front * f))
        parts.append(lock([a0, a0.lerp(mid, .55) + Vector((0, 0, .10)), mid, mid.lerp(a1, .6) + Vector((-.06, 0, .10)), a1], [.010, high * .85, high * (1 + .25 * f), high * .75, .010], [.011, .0165, .0190, .0170, .0075]))
    return join(name, [fuse(join('w', parts), .0044, 3), cap('c', under)]) # the shell is too thin to be melted together with them
outside(swept('hair_swept', .026, .30, 3, .02, sides))
def slicked(a, e, t):
    d = ang(a, e); f = max(0, -d.y); return .010 + .013 * smooth(.1, .9, e) + .016 * f ** 1.5 * smooth(.30, .70, e) * smooth(1.35, .85, e) + .0024 * math.sin(d.x * 46 + d.y * 3) * smooth(.05, .35, e) + strand(a, e, 15, .0010) * smooth(.35, .05, e)
outside(cap('hair_slick', slicked, R=40, N=160))
def mohawk():
    random.seed(5); parts = []
    for j in range(17):
        e = .50 + 2.35 * j / 16; d = Vector((0, -math.cos(e), math.sin(e))); up_ = (d + Vector((0, -.10, .22))).normalized(); L = .062 * (.72 + .28 * math.sin(j / 16 * PI)) * (1 if j % 2 else .88)
        for x in (-.10, .10) if j % 2 else (0,): parts.append(spike(d + Vector((x, 0, 0)), up_ * L + Vector((x * .04, 0, 0)), .0150, -.002))
    return over(fuse(join('hair_mohawk', parts), .0040, 2))
mohawk()
_flowing_edge = EDGE
def mullet():
    global EDGE
    EDGE = 1.70; back_ = flowing('b', J['upperarm_l'].z - .005, .016, .0016); EDGE = _flowing_edge
    random.seed(9); parts = [cap('c', lambda a, e, t: .012 + .012 * smooth(.1, .9, e))]
    def one(d, a, e, up):
        if e < -.05 and abs(a) > 1.5: return None # the long hair is there
        w = (d * (.35 + .20 * up) + Vector((d.x * .3, .50, .35 * up - .25 * (1 - up)))).normalized(); return spike(d, w * (.018 + .012 * up + .014 * up * smooth(.3, .9, e)), .0085 + .0060 * up, .002 + .004 * up)
    parts += tufts(230, -.3, one)
    return join('hair_mullet', [back_, fuse(join('t', parts), .0046, 2), cap('c', lambda a, e, t: .0060 + .010 * smooth(-.2, .9, e))])
if MAN: mullet()
def pixie():
    o = swept('p', .017, .16, 8, .06, lambda a, e, t: .010 + .013 * smooth(-.35, .7, e) * (.6 + .4 * back(a)) + strand(a, e, 13, .0022)); parts = [o]; wisps = []
    for e_ in (1, -1):
        for k in range(3): wisps.append(lock([ang(e_ * (1.02 + .05 * k), .42), ang(e_ * (1.10 + .05 * k), .12), ang(e_ * (1.13 + .04 * k), -.20 - .05 * k)], [.010, .012, .004], [.010, .0085, .0020], 9))
    return outside(join('hair_pixie', parts + [fuse(join('w', wisps), .0040, 2)]))
def two_tied(name, a_, e_): # parted down the middle, and combed to a tie on each side
    poles = [ang(a_, e_), ang(-a_, e_)]
    def f(a, e, t):
        d = ang(a, e); p = poles[0 if a >= 0 else 1]; u = p.cross(Vector((0, 0, 1))).normalized(); w = p.cross(u); g = math.atan2(d.dot(u), d.dot(w)); part_ = math.exp(-(d.x / .035) ** 2)
        return .011 + .003 * smooth(-.2, 1, e) + .0022 * math.sin(g * 24) * smooth(1.0, .8, d.dot(p)) * (1 - part_) + .004 * smooth(.6, 1, d.dot(p)) - .007 * part_
    return cap(name, f, N=144)
def side_ring(a, e, out, r, th=.0055):
    TIE['x'] = (a, e); o = ring_at('x', out, r, th); return o
def pigtails():
    A_, E_ = 2.02, -.02; parts = [two_tied('s', A_, E_)]
    for s_ in (1, -1):
        a = s_ * A_; d = ang(a, E_); p0 = C + d * (skull(a, E_) + .004); z1 = COLLAR + .012; n = 18; line, rad = [], []; h = Vector((d.x, d.y, 0)).normalized()
        for i in range(n + 1):
            t = i / n; z = p0.z + .020 * math.sin(min(1, t * 3) * PI / 2) * (1 - t) - (p0.z - z1) * smooth(.04, 1, t); r_ = .036 * (.42 + .62 * smooth(0, .35, t)) * (1 - .88 * smooth(.55, 1.05, t)); base_ = Vector((p0.x, p0.y, 0)) - Vector((C.x, C.y, 0))
            o_ = max(base_.length + .055 * math.sin(min(1, t * 1.7) * PI / 2) - .010 * t, at_outline(OUT_, a, z) + r_ * .8); line.append(Vector((C.x + h.x * o_, C.y + h.y * o_, z))); rad.append(r_)
        bm = tube(line, rad, 18, .9)
        for v in bm.verts: v.co += h * math.sin(v.co.z * 80) * .0016
        parts += [with_shirt(new('t', bm, ['hair'], 'Head'), low_=NECK - .02), side_ring(a, E_, .008, .0175)]
    return join('hair_pigtails', parts)
def space_buns():
    A_, E_ = 1.75, .80; parts = [two_tied('s', A_, E_)]
    for s_ in (1, -1): TIE['x'] = (s_ * A_, E_); parts += [bun('x', .037), ring_at('x', .007, .026, .0055)]
    return join('hair_buns', parts)
def fringe(z_, n=13): # straight across, over the brows
    ls = []
    for i in range(n):
        s_ = (i / (n - 1) - .5) * 2; a = s_ * .98; ls.append(lock([ang(a * .55, 1.12), ang(a * .85, .78), ang(a * .98, .42), ang(a, z_ + .02 * math.cos(i * 2.4) - .06 * abs(s_) ** 3)], [.014, .024, .021, .010], [.012, .0150, .0140, .0070], 10, .75))
    return fuse(join('f', ls), .0042, 3)
def over_side(): # from a parting on one side, across the forehead and down past the other eye
    ls = []
    for i in range(8):
        t = i / 7; y = -.62 + .42 * t; a0 = Vector((.40, y, .82)); a1 = Vector((-.55, -.80 + .30 * t, .50 + .05 * t)); a2 = Vector((-.90, -.46 + .34 * t, .12)); a3 = Vector((-.93, -.30 + .32 * t, -.28))
        ls.append(lock([a0, a0.lerp(a1, .5) + Vector((0, -.04, .16)), a1, a2, a3], [.012, .030, .032, .026, .014], [.011, .0165, .0175, .0160, .0060], 16, .75))
    for i in range(4): t = i / 3; ls.append(lock([Vector((.42, -.62 + .3 * t, .82)), Vector((.80, -.62 + .3 * t, .42)), Vector((.95, -.32 + .22 * t, .02))], [.012, .026, .016], [.011, .0150, .0070], 10, .75))
    return fuse(join('f', ls), .0044, 3)
if not MAN:
    pixie(); pigtails(); space_buns()
    join('hair_fringe', [flowing('b', J['upperarm_l'].z - .07, .022, .0), fringe(.20)])
    join('hair_sidelong', [flowing('b', J['upperarm_l'].z - .09, .022, .0030), over_side()])
def afro(a, e, t):
    d = ang(a, e); return (.052 + .012 * smooth(-.3, .9, e)) * (.62 + .38 * smooth(1.0, .72, t)) + noise3(d, 7.5) * .0075 + noise3(d + Vector((3, 0, 0)), 17) * .0045
cap('hair_afro', afro, N=150, R=46)
if MAN: # what the other one alone can have goes
    pass
else:
    for n in ('hair_spiky', 'hair_swept', 'hair_slick', 'hair_mohawk'): bpy.data.objects.remove(bpy.data.objects[n])

# ---- glasses
def pair(name, form, lens, frame='frame', th=.0024, bridge=1, gap=.007, wide=.026, drop=0.0):
    """Two rims of any outline. form(q) is the outline of the left one as x outwards and z up, from its middle."""
    parts = []; gy = EFRONT - .017; gx = max(EY[0].x, wide + gap); K = 48
    def at(e, q, s=1.0): x, z = form(q); x = gx + x * s; return Vector((e * x, gy + x * x * 1.9, EZ - .001 - drop + z * s))
    for e in (1, -1):
        pts = [at(e, k * math.tau / K) for k in range(K)]; cen = sum(pts, Vector()) / K; rows = []
        for k in range(K):
            c0 = pts[k]; tn = (pts[(k + 1) % K] - pts[k - 1]).normalized(); n = tn.cross(Vector((0, 1, 0))).normalized(); n = -n if n.dot(c0 - cen) < 0 else n
            rows.append([c0 + n * th * math.cos(q * math.tau / 8) + Vector((0, 1, 0)) * th * math.sin(q * math.tau / 8) for q in range(8)])
        bm = bmesh.new(); r_ = [[bm.verts.new(p) for p in row] for row in rows]
        for i in range(K):
            for k in range(8): bm.faces.new((r_[i][k], r_[i][(k + 1) % 8], r_[(i + 1) % K][(k + 1) % 8], r_[(i + 1) % K][k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); parts.append(new('r', bm, [frame], 'Head'))
        bm = bmesh.new(); m_ = bm.verts.new(cen + Vector((0, -.0015, 0))); vs = [bm.verts.new(at(e, k * math.tau / K, .985)) for k in range(K)]
        for k in range(K): bm.faces.new((vs[k], vs[(k + 1) % K], m_))
        bm.normal_update()
        if sum(f.normal.y for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        parts.append(new('l', bm, [lens], 'Head'))
        out_ = max(pts, key=lambda p: abs(p.x) + .35 * (p.z - EZ)); mid = Vector((e * (abs(out_.x) + .006), out_.y + .012, max(EZ + .004, out_.z - .002)))
        parts.append(new('t', ear_piece(e, [out_, mid], th), [frame], 'Head'))
    ins = lambda e, z: min((at(e, k * math.tau / K) for k in range(K)), key=lambda p: abs(p.x) + abs(p.z - EZ - z) * .8)
    for z, up_ in ((.002, .004),) if bridge == 1 else ((.000, .002), (.0135, .001)):
        a, b = ins(1, z), ins(-1, z); parts.append(new('b', tube([a, (a + b) / 2 + Vector((0, -.003, up_)), b], [th] * 3, 8), [frame], 'Head'))
    return join(name, parts)
loop = lambda w, h, sq=2.0: (lambda q: (lambda c, s, f: (c * f * w, s * f * h))(math.cos(q), math.sin(q), (abs(math.cos(q)) ** sq + abs(math.sin(q)) ** sq) ** (-1 / sq)))
pair('glasses_round', loop(.0225, .0225), 'lens', 'gold', .0017)
pair('glasses_roundsun', loop(.0235, .0235), 'shade', 'gold', .0018)
def drop_(q): x, z = math.cos(q), math.sin(q); return (x * .0285 * (1 - .14 * smooth(0, -1, z)) + .0035 * smooth(.2, -1, z), z * (.0190 if z > 0 else .0265))
pair('glasses_aviator', drop_, 'amber', 'gold', .0016, 2, .0055, .0285)
def cat_(q): x, z = loop(.0265, .0190, 2.7)(q); return (x + .004 * smooth(.3, 1, x / .0265) * smooth(-.2, 1, z / .019), z + .0105 * smooth(.25, 1, x / .0265) * smooth(-.3, .8, z / .019))
pair('glasses_cat', cat_, 'lens', 'frame', .0031)
def heart_(q): s = math.sin(q); x = 16 * s ** 3; z = 13 * math.cos(q) - 5 * math.cos(2 * q) - 2 * math.cos(3 * q) - math.cos(4 * q); return (x * .00182, (z + 2.2) * .00178)
pair('glasses_heart', heart_, 'rose', 'frame', .0034, 1, .004, .0291)
def wrap(): # one lens right round, as cyclists wear
    X_ = skull(PI / 2, 0) + .011; y0 = EFRONT - .027; D_ = C.y - y0 - .030; M_ = 49; rows = []; edge = []
    def at(s, z, out=0.0): t = s * 1.22; f = Vector((math.sin(t), -math.cos(t) * .9, 0)).normalized(); return Vector((X_ * math.sin(t) / math.sin(1.22) * .985, y0 + D_ * (1 - math.cos(t)) / (1 - math.cos(1.22)), z)) + f * out
    hi = lambda s: EZ + .0190 - .0030 * smooth(.45, 1, abs(s)); lo = lambda s: EZ - .0205 + .0170 * math.exp(-(s / .10) ** 2) + .0270 * smooth(.42, 1, abs(s))
    for j in range(9):
        u = j / 8; rows.append([at((i / (M_ - 1) - .5) * 2, hi((i / (M_ - 1) - .5) * 2) * (1 - u) + lo((i / (M_ - 1) - .5) * 2) * u, .0035 * math.sin(u * PI)) for i in range(M_)])
    bm = loft(rows, False)
    if sum(f.normal.y for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    parts = [apply(new('l', bm, ['mirror'], 'Head'), 'SOLIDIFY', thickness=.002, offset=-1)]
    line = [at((i / 48 - .5) * 2, hi((i / 48 - .5) * 2)) for i in range(49)]; parts.append(new('b', tube(line, [.0030] * 49, 8), ['frame'], 'Head'))
    for e in (1, -1):
        p = at(e, hi(1)); parts.append(new('t', ear_piece(e, [p], .0030), ['frame'], 'Head'))
    return join('glasses_wrap', parts)
wrap()

# ---- on the ears
def lobe(e): # its lowest part
    ps = [v.co for v in body.data.vertices if v.co.x * e > 0 and 1.0 < abs(polar(v.co)[0]) < 2.2 and abs(v.co.z - EZ) < .09 and polar(v.co)[2] > skull(*polar(v.co)[:2]) + .006]
    z = min(p.z for p in ps); q = [p for p in ps if p.z < z + .010]; return Vector((e * max(abs(p.x) for p in q), sum(p.y for p in q) / len(q), z + .006)), max(p.z for p in ps)
def ear_bottom(e): # seen from the side the ear stands out from what is behind it: its lowest part is where that begins
    ys = [C.y - .034 + .002 * k for k in range(35)]; hit = lambda y, z: (lambda h: h[0].x * e if h[0] else 0)(NB.ray_cast(Vector((e * .3, y, z)), Vector((-e, 0, 0))))
    def at_(z):
        xs = [hit(y, z) for y in ys]; r_ = next((k for k in range(len(ys) - 1, 4, -1) if xs[k - 1] - xs[k] > .007), 0)
        if not r_: return None
        f_ = r_ - 1
        while f_ > 0 and xs[f_] - xs[f_ - 1] < .005 and r_ - f_ < 12: f_ -= 1
        return ys[f_], ys[r_ - 1], xs[(f_ + r_) // 2]
    z = EZ - .100
    while not (at_(z) and at_(z + .002)): z += .001
    z += .0065; a, b, _ = at_(z); y = (a + b) / 2; return Vector((e * hit(y, z), y, z))
LOBE = {e: (ear_bottom(e), lobe(e)[1]) for e in (1, -1)}
print('NOTE lobes', LOBE[1], 'line of the eyes', round(EZ, 3))
join('ears_studs', [new('e', ball(LOBE[e][0] + Vector((e * .0012, -.001, 0)), .0046, 14, 10), ['gold'], 'Head') for e in (1, -1)])
def hoop(e):
    c = LOBE[e][0] + Vector((e * .001, 0, -.0145)); return new('e', tube([c + Vector((0, math.sin(k * math.tau / 32) * .0150, math.cos(k * math.tau / 32) * .0150)) for k in range(33)], [.0017] * 33, 8, 1, False), ['gold'], 'Head')
join('ears_hoops', [hoop(1), hoop(-1)])
def pencil():
    z = LOBE[1][1]; x = lambda y: max(NB.ray_cast(Vector((-.3, y, z + dz)), Vector((1, 0, 0)))[0].x * -1 for dz in (0, .004)); ys = (C.y - .058, C.y + .040)
    p1 = Vector((-(skull(-1.05, .1) * math.sin(1.05) + .010), ys[0], z + .001)); p0 = Vector((-(skull(-1.95, .1) * math.sin(1.95) + .009), ys[1], z + .010)); mid = (p0 + p1) / 2; k = max(0, x(mid.y) * 1 + 0) if False else 0
    d = (p1 - p0).normalized(); r = .0036
    return join('ears_pencil', [new('e', tube([p0, p1], [r, r], 6), ['yellow'], 'Head'), new('e', tube([p0 - d * .007, p0], [r, r], 10), ['pink'], 'Head'), new('e', tube([p1, p1 + d * .010], [r, r * .3], 8), ['cream'], 'Head'), new('e', tube([p1 + d * .010, p1 + d * .0135], [r * .3, r * .05], 8), ['black'], 'Head')])
pencil()

# ---- round the neck. Each has a shape for every top, as it lies on them
def lay(drop, back_, n, gap, tops, ease=1.4, wide=.004): # a loop from behind the neck down to the front, over what is there
    b2 = bmesh.new(); b2.from_mesh(body.data); keep(b2, lambda c: c.z < NECK + .075 and abs(c.x) < .30); bmesh.ops.triangulate(b2, faces=b2.faces)
    for o in tops: b2.from_mesh(o.data)
    t = BVHTree.FromBMesh(b2); b2.free(); ps, ns, ws = [], [], []
    for i in range(n):
        a = i * math.tau / n; k = ((1 + math.cos(a)) / 2) ** ease; d = Vector((math.sin(a) * (1 - .15 * k), -math.cos(a), 0)).normalized(); z = NECK + back_ - (drop + back_) * k; c = Vector((0, npt.y - .010 * k, z)); w = (d + Vector((0, 0, .62 * (1 - k) + .12))).normalized()
        h = t.ray_cast(c + w * .30, -w, .30); ps.append(h[0] if h[0] else c + d * .07); m = h[1] if h[0] else d; ns.append(m if m.dot(w) > 0 else -m); ws.append(w)
    for _ in range(4 if wide < .01 else 30): ps = [p if (q := (ps[i - 1] + ps[(i + 1) % n]) / 2 - p).dot(ns[i]) < 0 else p + q * .8 for i, p in enumerate(ps)]
    for _ in range(3 if wide < .01 else 24): ns = [(ns[i - 1] + ns[i] * 2 + ns[(i + 1) % n]).normalized() for i in range(n)] # a ribbon turns slowly
    ps = [p + m * gap for p, m in zip(ps, ns)]
    for _ in range(14): # both its edges have to be clear of the neck and of the cloth, not only its middle
        out = []
        for i, p in enumerate(ps):
            s_ = (ps[(i + 1) % n] - ps[i - 1]).normalized().cross(ns[i]).normalized(); far = 0
            for x in (-.5, -.25, 0, .25, .5):
                e_ = p + s_ * wide * x; h = t.ray_cast(e_ + ws[i] * .05, -ws[i], .05 + gap)
                if h[0]: far = max(far, .05 + gap - h[3])
            out.append(far)
        if max(out) < .0004: break
        out = [max(out[(i + k) % n] * math.exp(-(k / (.9 if wide < .01 else 3.2)) ** 2) for k in range(-7, 8)) for i in range(n)]; ps = [p + w * o for p, w, o in zip(ps, ws, out)]
    return ps, ns
def on_every_top(name, make): # make(tops) gives the parts, always with the same points
    tops = [o for o in scene.objects if o.name.startswith('top_')]; first = next(o for o in tops if o.name == 'top_polo'); o = join(name, make([first])); weigh(o, first); o.shape_key_add(name='Basis', from_mix=False)
    for t in tops:
        if t is first: continue
        q = join('q', make([t])); k = o.shape_key_add(name=t.name[4:], from_mix=False)
        for i, v in enumerate(q.data.vertices): k.data[i].co = v.co
        bpy.data.objects.remove(q)
    return o
deeper = lambda tops: .055 if tops[0].name == 'top_hoodie' else .012 if tops[0].name in ('top_jumper', 'top_vest') else 0
def chain(tops):
    ps, ns = lay(.085 + deeper(tops), .014, 132, .0030, tops); return [new('q', tube(ps + ps[:2], [.0017 + .0013 * (i % 2) for i in range(134)], 6, 1, False), ['gold'])]
weigh(on_every_top('neck_chain', chain), body)
def strip(ps, ns, wide, thick, m):
    rows = []
    for i, p in enumerate(ps):
        d = (ps[min(i + 1, len(ps) - 1)] - ps[max(0, i - 1)]).normalized(); s_ = d.cross(ns[i]).normalized(); rows.append([p + s_ * wide * x + ns[i] * thick * y for x, y in ((-.5, 0), (-.5, 1), (.5, 1), (.5, 0))])
    return new('q', loft(rows, True, True), [m])
def medal(tops):
    n = 72; ps, ns = lay(.185 + deeper(tops) * .6, .014, n, .0030, tops, 2.3, .018); p, m = ps[0], (ns[0] + Vector((0, -.4, 0))).normalized(); q = m.to_track_quat('Y', 'Z'); c = p + Vector((0, 0, -.026)) + m * .004; parts = [strip(ps[1:] + ps[:1], ns[1:] + ns[:1], .017, .0020, 'extra')]
    def disc(r, t, mm, off): 
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=r, radius2=r, depth=t)
        for v in bm.verts: v.co = c + m * off + (m.to_track_quat('Z', 'Y') @ v.co)
        return new('q', bm, [mm])
    return parts + [disc(.026, .005, 'gold', .002), disc(.0195, .003, 'horn', .0042), new('q', ball(c + m * .006, (.0075, .0075, .0075), 12, 8), ['gold'])]
weigh(on_every_top('neck_medal', medal), body)
def scarf(tops): # a folded cloth close round the neck, knotted in front, with its two ends lying on what is below
    b2 = bmesh.new(); b2.from_mesh(body.data); keep(b2, lambda c: c.z < NECK + .085 and abs(c.x) < .30); bmesh.ops.triangulate(b2, faces=b2.faces); skin_ = BVHTree.FromBMesh(b2)
    for o in tops: b2.from_mesh(o.data)
    all_ = BVHTree.FromBMesh(b2); b2.free(); n, J_ = 96, 9; mid_ = []; rad = []
    for i in range(n): # 0 is in front
        a = i * math.tau / n; d = Vector((math.sin(a), -math.cos(a), 0)); d = (d - nn * d.dot(nn)).normalized(); b = (1 - math.cos(a)) / 2; row = []
        wide = .015 + .021 * smooth(0, .22, b); h0 = .026 + .010 * b
        for j in range(J_):
            c = npt + nn * (h0 + (j / (J_ - 1) - .5) * wide); s_ = skin_.ray_cast(c + d * .16, -d, .16); r_ = .16 - s_[3] if s_[0] else .055; q = all_.ray_cast(c + d * (r_ + .034), -d, .034); row.append(max(r_, r_ + .034 - q[3]) if q[0] else r_)
        rad.append(row); mid_.append((d, h0, wide, b))
    for _ in range(10): rad = [[max(rad[i][j] if _ < 6 else 0, (rad[i - 1][j] + rad[(i + 1) % n][j] + rad[i][max(0, j - 1)] + rad[i][min(J_ - 1, j + 1)]) / 4) for j in range(J_)] for i in range(n)]
    rows = []
    for i, (d, h0, wide, b) in enumerate(mid_):
        row = []; a = i * math.tau / n
        for j in range(J_):
            x = (j / (J_ - 1) - .5) * 2; fold = .0017 * math.sin(x * 7.5 + 2.2 * math.sin(a) + 1.1 * math.sin(a * 3)) * (1 - x * x); row.append(npt + nn * (h0 + x * wide / 2) + d * (rad[i][j] + .0038 + .0062 * math.sqrt(max(0, 1 - x * x)) + fold))
        row.append(npt + nn * (h0 + wide * .38) + d * (rad[i][J_ - 1] - .002)); row.append(npt + nn * (h0 - wide * .38) + d * (rad[i][0] - .002)); rows.append(row)
    bm = loft(rows + rows[:1]); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); parts = [new('q', bm, ['extra'])]
    k0 = npt + nn * .024 + mid_[0][0] * (rad[0][J_ // 2] + .0085); parts.append(new('q', ball(k0, (.0115, .0095, .0125), 16, 12), ['extra']))
    front = lambda x, z: (lambda h: h[0].y if h[0] else C.y - .05)(all_.ray_cast(Vector((x, -.5, z)), Vector((0, 1, 0))))
    for e in (1, -1):
        T, X_ = 13, 7; g = []
        for i in range(T):
            t = i / (T - 1); cx = e * (.004 + .030 * t ** .9); cz = k0.z - .004 - .066 * t; w_ = .0055 + .0135 * math.sin(min(1, t * 1.35) * PI / 2) * (1 - smooth(.62, 1.02, t) * .93); up_ = e * .42; g.append([(cx + w_ * x, cz + w_ * x * up_) for x in [(q / (X_ - 1) - .5) * 2 for q in range(X_)]])
        ys = [[min(front(x, z), front(x + .004, z), front(x - .004, z)) - .0050 for x, z in row] for row in g]; ys[0] = [k0.y - .001] * X_
        for _ in range(8): ys = [ys[0]] + [[min(ys[i][k], (ys[i - 1][k] + ys[min(T - 1, i + 1)][k] + ys[i][max(0, k - 1)] + ys[i][min(X_ - 1, k + 1)]) / 4) for k in range(X_)] for i in range(1, T)] # it hangs over hollows
        rows = []
        for i in range(T):
            t = i / (T - 1); top_ = [Vector((x, ys[i][k] - .0022 * math.sin(k * 2.1 + e) * (1 - t * .6) - .0012, z)) for k, (x, z) in enumerate(g[i])]; rows.append(top_ + [p + Vector((0, .0030, 0)) for p in reversed(top_)])
        bm = loft(rows, True, True); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); parts.append(new('q', bm, ['extra']))
    return parts
weigh(on_every_top('neck_scarf', scarf), body) # it goes with the neck it is tied round, not with the shirt

# ---- on the wrists
def round_arm(x, e, gap, n=28): # the outline of the arm there
    ring = [v.co for v in body.data.vertices if abs(v.co.x - e * x) < (.012 if not MAN else .030)]; c = Vector((e * x, sum(p.y for p in ring) / len(ring), sum(p.z for p in ring) / len(ring))); out = []
    for k in range(n): d = Vector((0, math.sin(k * math.tau / n), math.cos(k * math.tau / n))); h = NB.ray_cast(c + d * .09, -d, .09); out.append(((h[0] - c).length if h[0] else .028, d))
    rs = [q[0] for q in out]
    for _ in range(3): rs = [(rs[i - 1] + rs[i] * 2 + rs[(i + 1) % n]) / 4 for i in range(n)]
    return c, [c + d * (r_ + gap) for r_, (_, d) in zip(rs, out)], [r_ + gap for r_ in rs]
def band(x, e, wide, thick, m, sq=.5):
    rows = []
    for j in range(9):
        t = (j / 8 - .5) * 2; c, ps, _ = round_arm(x + t * wide / 2, e, .0008 + thick * (1 - abs(t) ** 4) ** sq); rows.append(ps)
    o = new('w', loft(rows), [m]); weigh(o, body); return o
WX = WRIST - .048
def watch():
    c, ps, rs = round_arm(WX, 1, 0); top = c + Vector((0, 0, rs[0])); parts = [band(WX, 1, .017, .0030, 'extra', .25)]
    for r_, h, m, z in ((.0175, .0075, 'metal', .0050), (.0150, .0020, 'white', .0092)):
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=r_, radius2=r_ * .94, depth=h)
        for v in bm.verts: v.co += top + Vector((0, 0, z - .0015))
        parts.append(new('w', bm, [m]))
    for a, L in ((.5, .010), (2.3, .0075)): p = top + Vector((0, 0, .0090)); parts.append(new('w', tube([p, p + Vector((math.cos(a), math.sin(a), 0)) * L], [.0010, .0008], 6), ['black']))
    for o in parts[1:]: weigh(o, body)
    return join('wrist_watch', parts)
watch()
join('wrist_bands', [band(WX - .004, e, .046, .0062, 'extra') for e in (1, -1)])
def beads():
    parts = []
    for j, x in enumerate((WX + .008, WX - .006)):
        c, ps, rs = round_arm(x, -1, .0034, 22)
        for k, p in enumerate(ps): parts.append(new('w', ball(p, .0043, 10, 7), ['gold' if k % 11 == 0 else 'extra' if j == 0 else 'brown']))
    o = join('wrist_beads', parts); weigh(o, body); return o
beads()
