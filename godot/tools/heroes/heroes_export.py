
# ======== the skin in pieces, the shapes of the face, and out to the game
from mathutils.kdtree import KDTree
SKIN_ = mat('skin', 'e0a37e', .62, T + ('T_Superhero_Male_Ligh.png' if MAN else 'T_Superhero_Female_Light_BaseColor.png'))
acc = {}
for v in body.data.vertices: k = tuple(round(c, 4) for c in v.co); acc[k] = acc.get(k, Vector()) + v.normal
nor_ = {k: n.normalized() for k, n in acc.items()} # one surface, also where it is cut in pieces
bt = bpy.data.objects['beard_beard']; kd = KDTree(len(bt.data.vertices)); [kd.insert(v.co, i) for i, v in enumerate(bt.data.vertices)]; kd.balance()
# the arm only from a height: her toes are as far out
ZONES = {'skin_head': lambda c, x: c.z > max(1.3, NECK - .13) and x < .15 and (c - npt).dot(nn) > -.055, 'skin_cap': lambda c, x: SHOULDER - (.035 if c.z > ARM_Z - .01 else .018) < x < SLEEVE - .07 and c.z > 1.2, 'skin_arm': lambda c, x: SLEEVE - .07 <= x < WRIST - .06 and c.z > 1.1, 'skin_wrist': lambda c, x: WRIST - .06 <= x < WRIST + .004,
    'skin_hand_l': lambda c, x: c.x >= WRIST + .004, 'skin_hand_r': lambda c, x: c.x <= -WRIST - .004, 'skin_thigh': lambda c, x: .50 < c.z < .86 and x < .3, 'skin_shin': lambda c, x: .07 < c.z <= .50 and x < .3}
for n, test in ZONES.items():
    o = body.copy(); o.data = body.data.copy(); o.name = n; o.data.name = n; scene.collection.objects.link(o); o.modifiers.clear()
    bm = bmesh.new(); bm.from_mesh(o.data); keep(bm, lambda c: test(c, abs(c.x)))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(o.data); bm.free()
    for f in o.data.polygons: f.use_smooth = True; f.material_index = 0
    ns = [nor_[tuple(round(c, 4) for c in v.co)] for v in o.data.vertices]
    o.data.materials.clear(); o.data.materials.append(SKIN_)
    while len(o.data.uv_layers) > 1: o.data.uv_layers.remove(o.data.uv_layers[-1])
    while len(o.data.color_attributes): o.data.color_attributes.remove(o.data.color_attributes[0]) # the game reads the first one, and that has to be where the stubble grows
    if n == 'skin_head':
        for v in o.data.vertices: # the chest gives way a little, or it comes through the edge of the clothes
            d = (v.co - npt).dot(nn); v.co -= nor_[tuple(round(c, 4) for c in v.co)] * .015 * smooth(.004, -.014, d)
        col = o.data.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); o.data.color_attributes.active_color_index = 0; o.data.color_attributes.render_color_index = 0
        for i, v in enumerate(o.data.vertices): d = kd.find(v.co)[2]; k = 1 - smooth(.004, .017, d); col.data[i].color = (k, 0, 0, 1)
    o.data.normals_split_custom_set_from_vertices(ns)
eyes.name = 'eyes'; brows.name = 'brows'; eyes.data.materials.clear(); eyes.data.materials.append(mat('eyes', 'ffffff', .08, T + 'T_Eye_Brown.png')); brows.data.materials.clear(); brows.data.materials.append(M('hair'))
for o in (body, hair, RAW, *extra): bpy.data.objects.remove(o)
for o in [o for o in scene.objects if o.type == 'MESH']: # far more points than can be seen
    n = len(o.data.vertices); want = 7000 if o.name == 'top_hoodie' else 3800 if o.name.startswith(('top_', 'costume_')) else 5600 if o.name in ('hair_long', 'hair_waves', 'hair_fringe', 'hair_sidelong', 'hair_mullet', 'hair_spiky') else 3000 if o.name.startswith(('legs_', 'hair_')) else 3600 if o.name.startswith('shoes_') else 1800 if o.name.startswith(('hat_', 'socks')) else 9e9
    if n > want * 1.15: # but the edges between colours stay as they are
        bm = bmesh.new(); bm.from_mesh(o.data); edge = [v.index for v in bm.verts if v.is_boundary or any(len(e.link_faces) == 2 and (e.link_faces[0].material_index != e.link_faces[1].material_index or e.calc_face_angle(0) > .7) for e in v.link_edges)]; bm.free()
        kg = o.vertex_groups.new(name='less'); kg.add(range(n), 1, 'REPLACE'); kg.add(edge, 0, 'REPLACE') if edge else None
        apply(o, 'DECIMATE', ratio=max(want / n, min(.9, len(edge) / n * 1.3)), vertex_group='less', vertex_group_factor=100); o.vertex_groups.remove(o.vertex_groups['less'])
    if n > want * 1.15:
        for f in o.data.polygons: f.use_smooth = True
for n in ('p', 'u'): 
    if n in bpy.data.objects: print('NOTE left over', n)
NT = min((v.co for v in bpy.data.objects['skin_head'].data.vertices if mz + .015 < v.co.z < EZ and abs(v.co.x) < .012), key=lambda p: p.y).copy()
CP = on_face(0, mz - .040); fall = lambda p, c, r0, r1, s=(1, 1, 1): 1 - smooth(r0, r1, Vector(((p.x - c.x) * s[0], (p.y - c.y) * s[1], (p.z - c.z) * s[2])).length)
front_ = lambda p: smooth(C.y + .045, C.y - .010, p.y)
def shape_jaw(p): g = smooth(EZ - .012, mz - .005, p.z) * smooth(CP.z - .060, CP.z - .020, p.z) * front_(p); return Vector((p.x * .17 * g, 0, 0))
def shape_chin(p): k = fall(p, CP, .008, .042); return Vector((0, -.0075 * k, -.0060 * k))
def shape_nose(p): k = fall(p, NT, .004, .026, (1, .7, .8)); return Vector((p.x * .42 * k, -.0062 * k, -.0022 * k))
def shape_lips(p): c = on_face(0, mz); k = fall(p, c, .006, .030, (.8, .8, 1.5)); return Vector((0, -.0034 * k, (p.z - mz) * .30 * k))
def shape_eyes(p):
    o = Vector()
    for c in EY: k = fall(p, c, .016, .034, (1, .5, 1)); o += Vector(((p.x - c.x) * .13 * k, 0, (p.z - c.z) * .13 * k))
    return o
def shape_brow(p): k = smooth(.030, .010, abs(p.z - EZ - .026)) * smooth(.062, .035, abs(p.x)) * front_(p); return Vector((0, -.0036 * k, -.0042 * k))
def shape_cheek(p):
    o = Vector()
    for e in (1, -1): k = fall(p, Vector((e * .043, on_c.y, EZ - .032)), .006, .034); o += Vector((e * .0052 * k, -.0042 * k, .001 * k))
    return o
on_c = on_face(.043, EZ - .032)
def shape_smile(p):
    o = Vector()
    for e in (1, -1): k = fall(p, on_face(e * .026, mz), .004, .024); o += Vector((e * .0030 * k, 0, .0052 * k))
    return o
def shape_long(p): g = smooth(EZ, CP.z, p.z) * front_(p) * smooth(CP.z - .075, CP.z - .025, p.z); return Vector((0, 0, -.0125 * g))
KEYS_ = {k[6:]: f for k, f in list(globals().items()) if k.startswith('shape_')}
def add_keys(o, fs):
    o.shape_key_add(name='Basis', from_mix=False)
    for n, f in fs.items():
        k = o.shape_key_add(name=n, from_mix=False)
        for i, v in enumerate(o.data.vertices): k.data[i].co = v.co + f(v.co)
for n in ('skin_head', 'eyes', 'brows', 'beard_beard', 'beard_moustache', 'beard_goatee'): add_keys(bpy.data.objects[n], KEYS_)
def under_hat(p, lo_, hi_): # pressed flat under a hat, but not below its edge
    a, e, q = polar(p); w = smooth(-.034, -.012, hz(p)) if lo_ else smooth(.034, .020, abs(hz(p))); lim = skull(a, e) + .003; return ang(a, e) * (min(q, lim) - q) * w
for o in [o for o in scene.objects if o.name.startswith('hair_')]: add_keys(o, {'hat': lambda p: under_hat(p, True, 0), 'visor': lambda p: under_hat(p, False, 0), **({'hood': into_hood} if o.name[5:] in ('long', 'waves', 'plait', 'low', 'ponytail', 'bob', 'mullet', 'pigtails', 'fringe', 'sidelong') else {})})
# where the brand marks go: middle, the way it faces, which way is up
def spot(o, frm, to, up=(0, 0, 1)):
    t = tree_of(bpy.data.objects[o]); h = t.ray_cast(Vector(frm), Vector(to).normalized()); n = h[1] if h[0] else -Vector(to); n = -n if n.dot(Vector(to)) > 0 else n; gv = lambda v: '[%.4f, %.4f, %.4f]' % (v[0], v[2], -v[1]); return '[%s, %s, %s]' % (gv(h[0] or Vector(frm)), gv(n), gv(up))
sx = J['foot_l'].x; hy = (J['index_01_l'].y + J['ring_01_l'].y) / 2; hx = (J['index_01_l'].x + WRIST) / 2 + .008
marks = {'chest': spot('top_polo', (.080 * W_, -1, SHZ - .085), (0, 1, 0)), 'front': spot('top_polo', (0, -1, SHZ - .140), (0, 1, 0)), 'back': spot('top_polo', (0, 1, SHZ - .040), (0, -1, 0)), 'big_back': spot('top_polo', (0, 1, SHZ - .110), (0, -1, 0)),
    'cap': spot('hat_cap', HP(0, .4, .044), HT @ Vector((0, 1, 0))), 'low': spot('hat_visor', HP(0, .4, .0), HT @ Vector((0, 1, 0))), 'bucket': spot('hat_bucket', HP(0, .4, .046), HT @ Vector((0, 1, 0))), 'beanie': spot('hat_beanie', HP(0, .4, .0), HT @ Vector((0, 1, 0))), 'flat': spot('hat_flat', HP(0, .4, .050), HT @ Vector((0, 1, 0))),
    'shoe_l': spot('shoes_trainer', (1, .012, .072), (-1, 0, 0)), 'shoe_r': spot('shoes_trainer', (-1, .012, .072), (1, 0, 0)), 'heel_l': spot('shoes_golf', (1, .050, .078), (-1, 0, 0)), 'heel_r': spot('shoes_golf', (-1, .050, .078), (1, 0, 0)), 'boot_l': spot('shoes_boot', (1, .062, .150), (-1, 0, 0)), 'boot_r': spot('shoes_boot', (-1, .062, .150), (1, 0, 0)),
    'glove_l': spot('glove_l', (hx, hy, 2), (0, 0, -1), (1, 0, 0)), 'glove_r': spot('glove_r', (-hx, hy, 2), (0, 0, -1), (-1, 0, 0)), 'ball': spot('costume_ball', (0, -1, (.83 + SHZ + .055) / 2 + .02), (0, 1, 0))}
base = {'hem': WAIST, 'shoulder': SHZ, 'chest': J['spine_03'].z, 'neck': NECK, 'eye_z': EZ, 'spin': 0}
c = HP(0, 0, 0); spin = HP(0, 0, 1) - c; pv = HP(0, 0, CH + .050)
open('%s/marks_%s.txt' % (OUT, WHO), 'w').write('{' + ', '.join('"%s": %s' % (k, v) for k, v in marks.items()) + ', "spin": [[%.4f, %.4f, %.4f], [%.4f, %.4f, %.4f]], ' % (pv.x, pv.z, -pv.y, spin.x, spin.z, -spin.y) + ', '.join('"%s": %.4f' % (k, v) for k, v in base.items() if k != 'spin') + '}')
# upper arms and forearms get a second bone each, so that a turn of the wrist is spread along the arm instead of wringing it
rest = {b.name: b.head_local.copy() for b in arm.data.bones}
bpy.context.view_layer.objects.active = arm; bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for sd in 'lr':
    for n in ('upperarm_', 'lowerarm_'):
        a = arm.data.edit_bones[n + sd]; b = arm.data.edit_bones.new(n + 'tw_' + sd); b.head = a.head; b.tail = a.tail; b.roll = a.roll; b.parent = a.parent if n[0] == 'u' else a; b.use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')
objs = [o for o in scene.objects if o.type == 'MESH']; names = {b.name for b in arm.data.bones}
for o in objs:
    o.modifiers.clear(); o.parent = arm; o.modifiers.new('Armature', 'ARMATURE').object = arm; gs = {g.name: g for g in o.vertex_groups}
    for sd in 'lr':
        for n, end, first in (('upperarm_', 'lowerarm_', True), ('lowerarm_', 'hand_', False)):
            if n + sd not in gs: continue
            g = gs[n + sd]; a, b = rest[n + sd], rest[end + sd]; got_ = [(v.index, e.weight, v.co) for v in o.data.vertices for e in v.groups if e.group == g.index and e.weight > 0]
            if not got_: continue
            tw = o.vertex_groups.new(name=n + 'tw_' + sd)
            for i, x, co in got_: t = max(0, min(1, (co - a).dot(b - a) / (b - a).length_squared)); k = 1 - t if first else t; tw.add([i], x * k, 'REPLACE'); g.add([i], x * (1 - k), 'REPLACE')
    me = o.data
    if not o.name.startswith(('skin', 'eyes')): # where each point is at rest, for patterns and marks: x and height, then depth
        while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
        co = [v.co for v in me.vertices]; A_ = me.uv_layers.new(name='A'); a_ = [c for l in me.loops for c in (co[l.vertex_index].x, 1 - co[l.vertex_index].z)]; A_.data.foreach_set('uv', a_)
        B2 = me.uv_layers.new(name='B'); B2.data.foreach_set('uv', [c for l in me.loops for c in (-co[l.vertex_index].y, 1.0)])
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath='%s/%s.glb' % (OUT, WHO), use_selection=True, export_animations=False, export_skins=True, export_all_influences=False, export_normals=True, export_def_bones=False, export_morph=True, export_morph_normal=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
print('WROTE', WHO, len(objs), sum(len(o.data.vertices) for o in objs), {o.name: [m.name for m in o.data.materials] for o in objs if len(o.data.materials) > 5})