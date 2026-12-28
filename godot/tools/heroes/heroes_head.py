# Builds one stylised golfer (body from the CC0 Quaternius pack, clothes made here) in the rest pose.
# blender -b -P build.py -- <pack folder> <work folder> man|woman
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix, noise
from bpy_extras import image_utils
PACK, OUT, WHO, STAGE = (sys.argv[sys.argv.index('--') + 1:] + ['all'])[:4]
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
