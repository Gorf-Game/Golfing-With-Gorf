# Builds one stylised golfer (body from the CC0 Quaternius pack, clothes made here) in the rest pose.
# blender -b -P build.py -- <pack folder> <work folder> man|woman
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, noise
from bpy_extras import image_utils
PACK, OUT, WHO = sys.argv[sys.argv.index('--') + 1:][:3]
MAN = WHO == 'man'
B = PACK + '/Base Characters/Godot - UE/'
T = PACK + '/Base Characters/Textures/'
H = PACK + '/Hairstyles/Origin at 0/glTF (Godot)/'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c] + [1]
def mat(name, col, rough=.7, tex=None, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = srgb(col); p.inputs['Roughness'].default_value = rough; p.inputs['Metallic'].default_value = metal
    if tex:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(tex, check_existing=True)
        m.node_tree.links.new(t.outputs['Color'], p.inputs['Base Color'])
    m.diffuse_color = srgb(col)
    return m

def load(path):
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in [o for o in new if o.name.startswith('Icosphere')]: new.remove(o); bpy.data.objects.remove(o)
    return new
got = load(B + ('Superhero_Male_FullBody.gltf' if MAN else 'Superhero_Female_FullBody.gltf'))
arm = next(o for o in got if o.type == 'ARMATURE'); arm.name = 'Rig'
body = next(o for o in got if o.type == 'MESH' and 'uper' in o.name); body.name = 'Body'
eyes = next(o for o in got if o.type == 'MESH' and 'Eyes' in o.name); eyes.name = 'Eyes'
brows = next(o for o in got if o.type == 'MESH' and 'brow' in o.name); brows.name = 'Brows'
def hairpiece(f, name):
    o = load(H + f + '.gltf')[0]; o.name = name
    o.data.transform(o.matrix_world); o.matrix_world = Matrix(); return o
hair = hairpiece('Hair_SimpleParted' if MAN else 'Hair_Long', 'Hair')
extra = [hairpiece('Hair_Beard', 'Beard'), hairpiece('Hair_Buzzed', 'Under')] if MAN else [hairpiece('Hair_BuzzedFemale', 'Under')]
J = {b.name: b.head_local.copy() for b in arm.data.bones}

# ---- proportions: bigger head, hands and feet
HEAD_S, HAND_S = (1.14, 1.17) if MAN else (1.17, 1.14)
eye_c = [Vector((sum(abs(v.co.x) for v in eyes.data.vertices) / len(eyes.data.vertices) * e, 0, sum(v.co.z for v in eyes.data.vertices) / len(eyes.data.vertices))) for e in (1, -1)]
for c in eye_c: c.y = min(v.co.y for v in eyes.data.vertices) + .012
hands_w = lambda n, s: n.endswith('_' + s) and n.split('_')[0] in ('hand', 'index', 'middle', 'ring', 'pinky', 'thumb')
MOUTH = eye_c[0].z - .075
def smooth(a, b, x): t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def face(p):
    p = p.copy()
    for c in eye_c: # bigger eyes, lids and brows with them
        d = p - c; r = Vector((d.x, d.y * .6, d.z)).length
        k = (1 - smooth(.016, .040, r)) * (.0 if MAN else .0)
        p.x += d.x * k; p.z += d.z * k
    for e in (1, -1): # the corners of the mouth turn up
        d = p - Vector((e * .025, 0, MOUTH)); k = 1 - smooth(.004, .026, Vector((d.x, 0, d.z)).length)
        if p.y < -.03: p.z += k * (.0060 if MAN else .0075); p.x += e * k * .0035
    return p
def head(p): c = J['Head']; return c + (p - c) * HEAD_S
def hand(p, s): c = J['hand_' + s]; return c + (p - c) * HAND_S
def restyle(o, rigid=False):
    names = [g.name for g in o.vertex_groups]
    for v in o.data.vertices:
        w = {names[g.group]: g.weight for g in v.groups} if not rigid else {'Head': 1}
        p = v.co.copy(); h = w.get('Head', 0) + w.get('neck_01', 0) * .25
        if h > 0: p = p.lerp(head(face(p)), min(1, h))
        for s in 'lr':
            k = sum(x for n, x in w.items() if hands_w(n, s))
            if k > 0: p = p.lerp(hand(p, s), min(1, k))
        v.co = p
for v in brows.data.vertices: # friendlier: the inner ends up
    x = abs(v.co.x); v.co.z += (.0038 if MAN else .0028) * (1 - smooth(.008, .036, x)) - .002 * smooth(.04, .06, x) + .003
def soften(rounds): # the pack's arms and legs are all muscle
    bm = bmesh.new(); bm.from_mesh(body.data); dl = bm.verts.layers.deform.verify()
    ids = {g.index for g in body.vertex_groups if g.name[:-2] in ('upperarm', 'lowerarm', 'thigh', 'calf')}
    seam = {}
    for v in bm.verts: seam.setdefault(tuple(round(c, 4) for c in v.co), []).append(v)
    grp = list(seam.values()); at = {v: i for i, g in enumerate(grp) for v in g}
    near = [{at[e.other_vert(v)] for v in g for e in v.link_edges} - {i} for i, g in enumerate(grp)]
    k = [sum(w for n, w in g[0][dl].items() if n in ids) for g in grp]; co = [g[0].co.copy() for g in grp]
    for r in range(rounds):
        for f in (.6, -.62): co = [c.lerp(sum((co[j] for j in n), Vector()) / len(n), f * w) if n and w > .3 else c for c, n, w in zip(co, near, k)]
    for g, c in zip(grp, co):
        for v in g: v.co = c
    bm.to_mesh(body.data); bm.free()
soften(30 if MAN else 20)
restyle(body); restyle(eyes); restyle(brows)
for o in [hair] + extra: restyle(o, True)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for b in arm.data.edit_bones: b.use_connect = False
for b in arm.data.edit_bones:
    for s in 'lr':
        if hands_w(b.name, s): h, t = hand(b.head, s), hand(b.tail, s); b.head = h; b.tail = t
bpy.ops.object.mode_set(mode='OBJECT')
J = {b.name: b.head_local.copy() for b in arm.data.bones}
for o in [hair] + extra: # they follow the head
    o.parent = arm; g = o.vertex_groups.new(name='Head'); g.add(range(len(o.data.vertices)), 1, 'REPLACE')
    o.modifiers.new('Armature', 'ARMATURE').object = arm

# ---- clothes, cut from a smoothed and widened copy of the body, so they bend with it
def base_copy(rounds, off, shape=None, after=6):
    o = body.copy(); o.data = body.data.copy(); o.name = 'cut'; scene.collection.objects.link(o)
    o.modifiers.clear(); o.parent = None
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > .012], cuts=1, use_grid_fill=True)
    bm.normal_update(); org = [v.co.copy() for v in bm.verts]; nor = [v.normal.copy() for v in bm.verts]
    def soft(n):
        for _ in range(n):
            new = [sum((e.other_vert(v).co for e in v.link_edges), Vector()) / max(1, len(v.link_edges)) for v in bm.verts]
            for v, p in zip(bm.verts, new): v.co = v.co.lerp(p, .6)
    soft(rounds); bm.normal_update(); sn = [v.normal.copy() for v in bm.verts]
    for _ in range(3 if rounds else 0):
        for i, v in enumerate(bm.verts):
            n = (nor[i] + sn[i] * 2).normalized(); gap = (v.co - org[i]).dot(n)
            if gap < off: v.co += n * (off - gap)
        soft(2)
    if shape:
        bm.normal_update()
        for v in bm.verts: shape(v)
        soft(1)
    bm.normal_update()
    return o, bm
def cut(bm, co, no, drop=True): # keeps the side away from the normal
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(co), plane_no=Vector(no), dist=1e-5, clear_outer=drop)
def keep(bm, test):
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not test(f.calc_center_median())], context='FACES')
def done(o, bm, name, mats, pick=None, thick=.005):
    o.data.materials.clear()
    for m in mats: o.data.materials.append(m)
    for f in bm.faces: f.smooth = True; f.material_index = pick(f.calc_center_median()) if pick else 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces) if False else None
    bm.to_mesh(o.data); bm.free(); o.name = name; o.data.name = name; o.parent = arm
    if thick:
        s = o.modifiers.new('S', 'SOLIDIFY'); s.thickness = thick; s.offset = -1; s.use_rim = True
        bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='S')
    o.modifiers.new('Armature', 'ARMATURE').object = arm
    return o
SKIN = mat('skin', 'e0a37e', .62, T + ('T_Superhero_Male_Ligh.png' if MAN else 'T_Superhero_Female_Light_BaseColor.png'))
if MAN: MAIN, SECOND, TRIM, LEGS, LEG2, SHOE, SHOE2, HAIR = 'ef6a2c', '16324f', 'f6ead2', '27405e', '16283f', 'f4efe4', 'ef6a2c', '6b3a1e'
else: MAIN, SECOND, TRIM, LEGS, LEG2, SHOE, SHOE2, HAIR = '19a7a0', 'f7f1e3', 'ff5d73', '3a2f6b', '2a2150', 'f7f1e3', 'ff5d73', 'd9803a'
main, second, trim, legs, leg2 = mat('main', MAIN), mat('second', SECOND), mat('trim', TRIM), mat('legs', LEGS, .8), mat('legs2', LEG2, .8)
shoe, shoe2, sole = mat('shoe', SHOE, .5), mat('shoe2', SHOE2, .5), mat('sole', 'ffffff', .6)
glove, glove2 = mat('glove', 'fbfaf5', .55), mat('glove2', MAIN, .55)
gold, belt = mat('gold', 'f0b93a', .3, None, .8), mat('belt', '5a3420' if MAN else 'f7f1e3', .5)
hairm, browm = mat('hair', HAIR, .5), mat('brow', HAIR, .7)
WAIST = 1.035 if MAN else 1.075
NECK = J['neck_01'].z + (.004 if MAN else -.012)
SLEEVE = .375 if MAN else .275
WRIST = J['hand_l'].x
ARM_Z = J['upperarm_l'].z
nn = Vector((0, -.60, 1)).normalized() # the neck opening slopes forward
npt = Vector((0, .02, NECK + (.012 if MAN else .012)))

def loose(v): # the shirt: straight sides, open sleeves, a little blouse over the belt
    p = v.co; x = abs(p.x)
    if x > .20: v.co += v.normal * smooth(.20 if MAN else .16, SLEEVE, x) * .016
    k = smooth(WAIST - .02, WAIST + .035, p.z) * (1 - smooth(WAIST + .05, WAIST + .17, p.z))
    if x < .22: v.co += Vector((v.normal.x, v.normal.y, 0)) * k * .007
    f = math.sin(p.z * 95 + abs(p.x) * 40) * (1 - smooth(WAIST + .02, WAIST + .13, p.z)) * smooth(.05, .13, x)
    if x < .22: v.co += v.normal * f * .0022
    if x < .24:
        g = smooth(WAIST - .01, WAIST + .11, p.z) * (1 - smooth(WAIST + .15, WAIST + .34, p.z)); v.co.x *= 1 + (.21 if MAN else .13) * g; v.co.y = .02 + (v.co.y - .02) * (1 + .05 * g)
o, bm = base_copy(26, .009, loose)
cut(bm, (0, 0, WAIST - .02), (0, 0, -1)); cut(bm, npt, nn, False); keep(bm, lambda c: abs(c.x) > .125 or (c - npt).dot(nn) < 0)
for e in (1, -1): cut(bm, (e * SLEEVE, 0, ARM_Z), (e, 0, .12))
for e in (1, -1): cut(bm, (e * (SLEEVE - .026), 0, ARM_Z), (e, 0, .12), False)
# panels: a slash across the chest and a yoke over the shoulders
ch = J['spine_03'].z + (.045 if MAN else .02)
SL = Vector((.45, 0, 1)).normalized() if MAN else Vector((0, 0, 1))
bands = [ch - .055, ch + .012, ch + .030] if MAN else [ch + .055, ch + .078, 9]
for h in bands:
    if h < 5: cut(bm, (0, 0, h), SL if MAN else (0, 0, 1), False)
for e in (1, -1): cut(bm, (e * .015, 0, 0), (1, 0, 0), False)
PL = NECK - (.115 if MAN else .10)
cut(bm, (0, 0, PL), (0, 0, 1), False)
def shirt(c):
    if abs(c.x) + (c.z - ARM_Z) * .12 > SLEEVE - .026: return 2
    if abs(c.x) < .015 and c.y < 0 and c.z > PL: return 2
    s = (c - Vector((0, 0, 0))).dot(SL) / SL.z
    if MAN: return 1 if bands[0] < s < bands[1] else 2 if bands[1] < s < bands[2] else 0
    return 2 if bands[0] < c.z < bands[1] else 1 if c.z > bands[1] else 0
top = done(o, bm, 'Shirt', [main, second, trim], shirt)

# the collar: stands up round the neck, folds over and lies on the shirt, open at the front
from mathutils.bvhtree import BVHTree
nb = bmesh.new(); nb.from_mesh(body.data); neck_t = BVHTree.FromBMesh(nb); sb = bmesh.new(); sb.from_mesh(top.data); shirt_t = BVHTree.FromBMesh(sb)
ax, ay = Vector((1, 0, 0)), nn.cross(Vector((1, 0, 0))).normalized(); cen = npt + ay * -.0
M = 72; GAP = .20; rad = []
for k in range(M + 1):
    a = GAP + (math.tau - 2 * GAP) * k / M; d = ax * math.sin(a) - ay * math.cos(a); far = .05
    for h in (0, .012, .024):
        q = neck_t.ray_cast(cen + nn * h + d * .11, -d, .11)
        if q[0]: far = max(far, .11 - q[3])
    rad.append(min(far, .092))
for _ in range(8): rad = [rad[k] if k in (0, M) else (rad[k - 1] + rad[k] * 2 + rad[k + 1]) / 4 for k in range(M + 1)]
bm = bmesh.new(); rows = []
for dr, h in ((.006, -.016), (.007, .006), (.009, .022), (.013, .026), (.019, .022), (.026, .010), (.034, None), (.041, None)):
    row = []
    for k in range(M + 1):
        a = GAP + (math.tau - 2 * GAP) * k / M; d = ax * math.sin(a) - ay * math.cos(a)
        front_ = max(0, math.cos(a)); pt = 1 + .75 * smooth(.45, 1, front_)
        p = cen + d * (rad[k] + dr * (pt if h is None else 1)) + nn * (h if h is not None else 0)
        if h is None:
            q = shirt_t.ray_cast(p + nn * .08, -nn, .25); p = q[0] + nn * .0065 if q[0] else p
        row.append(bm.verts.new(p))
    rows.append(row)
for i in range(len(rows) - 1):
    for k in range(M): bm.faces.new((rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]))
for _ in range(2): bmesh.ops.smooth_vert(bm, verts=[v for r in rows[4:7] for v in r], factor=.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
bm.normal_update()
if sum(f.normal.z for f in bm.faces if f.calc_center_median().y > 0) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
collar = bpy.data.objects.new('Collar', bpy.data.meshes.new('Collar')); scene.collection.objects.link(collar)
done(collar, bm, 'Collar', [trim if MAN else second], None, .004)
collar.vertex_groups.new(name='spine_03').add(range(len(collar.data.vertices)), 1, 'REPLACE')
leg_y = lambda z: J['thigh_l'].y + (J['foot_l'].y - J['thigh_l'].y) * smooth(.62, .08, z) * .8
def trousers(v): # chunky, tapered, gathered at the ankle
    p = v.co
    if p.z < .86:
        e = 1 if p.x > 0 else -1; c = Vector((e * (J['thigh_l'].x + .004), leg_y(p.z), p.z)); d = p - c; r = d.length
        z = p.z; want = .098 - .016 * smooth(.55, .12, z); want *= 1 - .22 * smooth(.165, .125, z)
        k = smooth(.86, .66, z)
        fold = math.sin(z * 105 + math.atan2(d.y, d.x * e) * 1.0 + e) * smooth(.36, .20, z) * smooth(.12, .17, z) * .0075
        fold += math.sin(z * 80 + d.x * 30) * smooth(.60, .55, z) * smooth(.44, .49, z) * .004
        v.co = c + d.normalized() * (r + (max(r, want) - r) * k + fold)
        if d.x * e < -.09: pass
def under(v):
    if v.co.z < .90: v.co += v.normal * .004
CUFF = .135
if MAN:
    o, bm = base_copy(16, .010, trousers)
    cut(bm, (0, 0, WAIST), (0, 0, 1)); cut(bm, (0, 0, .085), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30)
    cut(bm, (0, 0, CUFF), (0, 0, 1), False)
    for e in (1, -1):
        for d in (-.012, .012): cut(bm, (0, .040 + d, 0), (0, 1, 0), False)
    bottoms = done(o, bm, 'Trousers', [legs, leg2, main], lambda c: 1 if c.z < CUFF else 2 if .028 < c.y < .052 and c.z < .90 and abs(c.x) > J['thigh_l'].x else 0)
else:
    o, bm = base_copy(10, .006, under) # shorts under the skirt
    cut(bm, (0, 0, .84), (0, 0, 1)); cut(bm, (0, 0, .73), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30)
    bottoms = done(o, bm, 'Shorts', [leg2])
    # the skirt: rings round the hips, pleated towards the hem
    src = bmesh.new(); src.from_mesh(body.data); src.verts.ensure_lookup_table()
    me = bpy.data.meshes.new('Skirt'); sk = bpy.data.objects.new('Skirt', me); scene.collection.objects.link(sk)
    N, R = 144, 22; bm = bmesh.new(); rows = []
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromBMesh(src)
    HEM = .755
    for i in range(R + 1):
        t = i / R; z = WAIST + (HEM - WAIST) * t; row = []
        for k in range(N):
            a = k * math.tau / N; d = Vector((math.sin(a), -math.cos(a), 0)); far = 0
            for zz in (z, z + .02, z + .05): # never tighter than what is above it
                if zz > WAIST + .01: continue
                for off in (0,):
                    hit = tree.ray_cast(Vector((0, .035, zz)) + d * .6, -d, .6)
                    if hit[0]: far = max(far, .6 - hit[3])
            row.append(far)
        rows.append(row)
    run = [0] * N; rings = []
    for i, row in enumerate(rows):
        t = i / R; run = [max(a, b) for a, b in zip(run, row)]
        sm = run
        for _ in range(int(3 + t * 14)): sm = [(sm[k - 1] + sm[k] * 2 + sm[(k + 1) % N]) / 4 for k in range(N)]
        ring = []
        for k in range(N):
            a = k * math.tau / N; pl = (k % 6) / 6.0
            r = max(sm[k], run[k] - .002) + .010 + t * .040 + (pl - .4) * .017 * smooth(.12, .6, t)
            ring.append(bm.verts.new((math.sin(a) * r, .035 - math.cos(a) * r, WAIST + (HEM - WAIST) * t)))
        rings.append(ring)
    for i in range(R):
        for k in range(N): bm.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][(k + 1) % N], rings[i][(k + 1) % N]))
    bm.normal_update()
    done(sk, bm, 'Skirt', [legs, trim], lambda c: 1 if c.z < HEM + .024 else 0, .004)
    names = {n: sk.vertex_groups.new(name=n) for n in ('pelvis', 'thigh_l', 'thigh_r')}
    for v in sk.data.vertices:
        t = (WAIST - v.co.z) / (WAIST - HEM); w = smooth(.05, .75, t) * .92; s = smooth(-.07, .07, v.co.x)
        for n, x in (('pelvis', 1 - w), ('thigh_l', w * s), ('thigh_r', w * (1 - s))): names[n].add([v.index], x, 'REPLACE')

def snug(v): v.co += Vector((v.normal.x, v.normal.y, 0)) * .005
o, bm = base_copy(20, .016, snug)
cut(bm, (0, 0, WAIST + .014), (0, 0, 1)); cut(bm, (0, 0, WAIST - .024), (0, 0, -1)); keep(bm, lambda c: abs(c.x) < .30)
front = min(v.co.y for v in bm.verts)
bel = done(o, bm, 'Belt', [belt], None, .008)
def box(name, c, s, m, bone, bev=.004):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.name = name
    o.data.transform(Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
    b = o.modifiers.new('B', 'BEVEL'); b.width = bev; b.segments = 3; bpy.ops.object.modifier_apply(modifier='B')
    o.data.materials.append(m); o.parent = arm
    for f in o.data.polygons: f.use_smooth = True
    o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1, 'REPLACE'); o.modifiers.new('Armature', 'ARMATURE').object = arm
    return o
box('Buckle', Vector((0, front - .003, WAIST - .005)), (.052, .012, .044), gold, 'pelvis')
box('Buckle2', Vector((0, front - .0085, WAIST - .005)), (.030, .006, .022), belt, 'pelvis', .002)

# buttons on the placket
from mathutils.bvhtree import BVHTree
tb = bmesh.new(); tb.from_mesh(top.data); tr = BVHTree.FromBMesh(tb)
for i in range(2 if MAN else 2):
    z = PL + .022 + i * .036; h = tr.ray_cast(Vector((0, -1, z)), Vector((0, 1, 0)))
    if h[0]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.0062, segments=16, ring_count=8); q = bpy.context.object; q.name = 'Button%d' % i
        q.data.transform(Matrix.Translation(h[0]) @ Matrix.Diagonal((1, .45, 1, 1))); q.data.materials.append(second if MAN else gold); q.parent = arm
        q.vertex_groups.new(name='spine_03').add(range(len(q.data.vertices)), 1, 'REPLACE'); q.modifiers.new('Armature', 'ARMATURE').object = arm
        for f in q.data.polygons: f.use_smooth = True

# ---- the glove, on the left hand
def puff(v):
    if v.co.x > WRIST - .06: v.co += v.normal * (.0008 + .0045 * (1 - smooth(WRIST + .0, WRIST + .035, v.co.x)))
o, bm = base_copy(0, .0022, puff)
cut(bm, (WRIST - .012, 0, 0), (-1, 0, 0)); cut(bm, (WRIST + .016, 0, 0), (1, 0, 0), False)
glo = done(o, bm, 'Glove', [glove, glove2], lambda c: 1 if c.x < WRIST + .016 else 0, .002)
# a sweatband on the other wrist
def band(v): v.co += v.normal * .006
o, bm = base_copy(6, .004, band)
cut(bm, (-(WRIST - .015), 0, 0), (-1, 0, 0) if False else (-1, 0, 0)); cut(bm, (-(WRIST - .062), 0, 0), (1, 0, 0)); keep(bm, lambda c: c.x < 0)
done(o, bm, 'Band', [trim], None, .006)

# ---- shoes: a rounded shell round each foot on a thick sole
def shoe_for(s):
    e = 1 if s == 'l' else -1; G = 1.24 if MAN else 1.18
    pts = [v.co.copy() for v in body.data.vertices if v.co.z < .118 and v.co.x * e > 0 and abs(v.co.x) < .3]
    c = Vector((e * J['foot_l'].x, .02, 0)); bm = bmesh.new()
    for p in pts:
        q = c + (p - c) * G; q.z = max(.022, p.z * 1.10 + .024)
        toe = smooth(-.05, -.15, p.y); q.z += toe * .012 if p.z > .025 else 0
        bm.verts.new(q)
    bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    me = bpy.data.meshes.new('Shoe_' + s); o = bpy.data.objects.new('Shoe_' + s, me); scene.collection.objects.link(o); bm.to_mesh(me); bm.free()
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new('R', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = .0055; bpy.ops.object.modifier_apply(modifier='R')
    m = o.modifiers.new('M', 'SMOOTH'); m.iterations = 14; m.factor = .5; bpy.ops.object.modifier_apply(modifier='M')
    bm = bmesh.new(); bm.from_mesh(me)
    # the instep dips between the toe and the ankle
    for v in bm.verts:
        dip = smooth(.075, .0, v.co.y) * smooth(-.13, -.05, v.co.y); v.co.z -= dip * max(0, v.co.z - .070) * .18
    for z in (.036, .046): cut(bm, (0, 0, z), (0, 0, 1), False)
    for y in (-.100, .098): cut(bm, (0, y, 0), (0, 1, .25), False)
    bm.normal_update()
    for v in bm.verts:
        if v.co.z < .0365:
            k = Vector((v.normal.x, v.normal.y, 0)); v.co += k.normalized() * .008 if k.length > .2 else Vector(); v.co.z = max(.0, (v.co.z - .012) * 1.5 if v.co.z < .03 else v.co.z)
    def pick(c):
        y = c.y + c.z * .25
        if c.z < .036: return 2
        if c.z < .046: return 1
        return 1 if y < -.100 or y > .098 else 0
    for f in bm.faces: f.smooth = True; f.material_index = pick(f.calc_center_median())
    bm.to_mesh(me); bm.free()
    for m in (shoe, shoe2, sole): me.materials.append(m)
    sb_ = bmesh.new(); sb_.from_mesh(me); st_ = BVHTree.FromBMesh(sb_); lace = bmesh.new(); cx = e * J['foot_l'].x
    for y in (-.078, -.058, -.038, -.018): # laces
        n_ = 9; rr = []
        for i in range(n_):
            x = cx + (i / (n_ - 1) - .5) * .052; h = st_.ray_cast(Vector((x, y, .4)), Vector((0, 0, -1))); p = h[0] if h[0] else Vector((x, y, .06))
            rr.append([lace.verts.new(p + Vector((0, math.cos(a) * .0055, .001 + math.sin(a) * .0050))) for a in [q * math.tau / 8 for q in range(8)]])
        for i in range(n_ - 1):
            for q in range(8): lace.faces.new((rr[i][q], rr[i][(q + 1) % 8], rr[i + 1][(q + 1) % 8], rr[i + 1][q]))
        lace.faces.new(rr[0][::-1]); lace.faces.new(rr[-1])
    for q in lace.faces: q.smooth = True; q.material_index = 1
    bmesh.ops.recalc_face_normals(lace, faces=lace.faces); tmp = bpy.data.meshes.new('t'); lace.to_mesh(tmp); sb_.from_mesh(tmp); sb_.to_mesh(me)
    o.parent = arm; o.vertex_groups.new(name='foot_' + s).add(range(len(me.vertices)), 1, 'REPLACE'); o.modifiers.new('Armature', 'ARMATURE').object = arm
for s in 'lr': shoe_for(s)
if not MAN: # long socks
    def sock(v): v.co += v.normal * (.003 + .003 * smooth(.40, .43, v.co.z))
    o, bm = base_copy(5, .003, sock)
    cut(bm, (0, 0, .445), (0, 0, 1)); cut(bm, (0, 0, .06), (0, 0, -1))
    for z in (.385, .400, .415, .430): cut(bm, (0, 0, z), (0, 0, 1), False)
    done(o, bm, 'Socks', [second, trim], lambda c: 1 if .385 < c.z < .400 or .415 < c.z < .430 else 0, .003)
    # a visor: a band round the hair and a peak
    c = J['Head']; tilt = Matrix.Rotation(-.10, 4, 'X')
    bm = bmesh.new(); hb = bmesh.new(); hb.from_mesh(hair.data); hb2 = bmesh.new(); hb2.from_mesh(body.data); t1, t2 = BVHTree.FromBMesh(hb), BVHTree.FromBMesh(hb2)
    zc = head(Vector((0, 0, 1.722))).z; mid = Vector((0, .018, zc)); N = 96; rad = []
    for k in range(N):
        a = k * math.tau / N; d = Vector((math.sin(a), -math.cos(a), 0)); far = .05
        for dz in (-.014, 0, .014):
            q = mid + (tilt @ (d * .5 + Vector((0, 0, dz))))
            for t in (t1, t2):
                h = t.ray_cast(q, (mid - q + (tilt @ Vector((0, 0, dz)))).normalized(), .5)
                if h[0]: far = max(far, .5 - h[3])
        rad.append(far)
    for _ in range(10): rad = [max((rad[k - 1] + rad[k] * 2 + rad[(k + 1) % N]) / 4, rad[k] - .001) for k in range(N)]
    ring = []
    for dz, ex in ((-.017, .003), (-.015, .008), (.015, .008), (.017, .003)):
        ring.append([bm.verts.new(mid + tilt @ Vector((math.sin(k * math.tau / N) * (rad[k] + ex), -math.cos(k * math.tau / N) * (rad[k] + ex), dz))) for k in range(N)])
    for i in range(3):
        for k in range(N): bm.faces.new((ring[i][k], ring[i][(k + 1) % N], ring[i + 1][(k + 1) % N], ring[i + 1][k]))
    peak = []; M = 28
    for j in range(9):
        t = j / 8; row = []
        for i in range(M + 1):
            a = (i / M - .5) * 2.35; k = (a / math.tau * N) % N; r0 = rad[int(k)] + (rad[(int(k) + 1) % N] - rad[int(k)]) * (k % 1)
            L = .088 * math.sqrt(max(0, 1 - (a / 1.175) ** 2)) ** .8
            d = Vector((math.sin(a), -math.cos(a), 0)); p = d * (r0 + .004) + Vector((d.x * .25, d.y, 0)) * L * t
            p.z = -.013 - .020 * t * t - 1.6 * p.x * p.x * (.5 + .5 * t); row.append(bm.verts.new(mid + tilt @ p))
        peak.append(row)
    for j in range(8):
        for i in range(M): bm.faces.new((peak[j][i], peak[j][i + 1], peak[j + 1][i + 1], peak[j + 1][i]))
    bm.normal_update(); me = bpy.data.meshes.new('Visor'); vi = bpy.data.objects.new('Visor', me); scene.collection.objects.link(vi)
    n_band = 3 * N
    for i, f in enumerate(bm.faces): f.smooth = True; f.material_index = 0
    bm.to_mesh(me); bm.free(); me.materials.append(trim)
    m = vi.modifiers.new('S', 'SOLIDIFY'); m.thickness = .004; m.offset = 0; bpy.context.view_layer.objects.active = vi; bpy.ops.object.modifier_apply(modifier='S')
    vi.parent = arm; vi.vertex_groups.new(name='Head').add(range(len(me.vertices)), 1, 'REPLACE'); vi.modifiers.new('Armature', 'ARMATURE').object = arm

# ---- skin only where it shows
bm = bmesh.new(); bm.from_mesh(body.data)
def shows(c):
    if c.x > WRIST + .004: return False
    if abs(c.x) > SLEEVE - .05: return True
    if c.z > 1.3 and (c - npt).dot(nn) > -.035 and abs(c.x) < .15: return True
    return not MAN and .40 < c.z < .80 and abs(c.x) < .3
bmesh.ops.delete(bm, geom=[f for f in bm.faces if not shows(f.calc_center_median())], context='FACES'); bm.to_mesh(body.data); bm.free()
body.data.materials.clear(); body.data.materials.append(SKIN)
eyem = mat('eyes', 'ffffff', .08, T + 'T_Eye_Brown.png'); eyes.data.materials.clear(); eyes.data.materials.append(eyem)
brows.data.materials.clear(); brows.data.materials.append(browm)
for o in [hair] + extra: o.data.materials.clear(); o.data.materials.append(hairm)
for o in (body, eyes, brows, hair, *extra):
    for f in o.data.polygons: f.use_smooth = True
bpy.ops.wm.save_as_mainfile(filepath='%s/%s.blend' % (OUT, WHO))
print('BUILT', WHO, {o.name: len(o.data.vertices) for o in scene.objects if o.type == 'MESH'})
