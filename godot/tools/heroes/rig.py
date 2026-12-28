# Writes a built golfer with its bones, for scripts/hero.gd: blender -b man.blend -P rig.py -- <out.glb> <who>
# Upper arms and forearms get a second bone each, so that a turn of the wrist is spread along the arm instead of wringing it.
import bpy, bmesh, sys
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
out, who = sys.argv[sys.argv.index('--') + 1:][:2]
arm = bpy.data.objects['Rig']; scene = bpy.context.scene
rest = {b.name: b.head_local.copy() for b in arm.data.bones}
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for sd in 'lr':
    for n in ('upperarm_', 'lowerarm_'):
        a = arm.data.edit_bones[n + sd]; b = arm.data.edit_bones.new(n + 'tw_' + sd); b.head = a.head; b.tail = a.tail; b.roll = a.roll; b.parent = a.parent if n[0] == 'u' else a; b.use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')
# the badge: a patch that lies on the shirt
shirt = bpy.data.objects['Shirt']; bm = bmesh.new(); bm.from_mesh(shirt.data); tree = BVHTree.FromBMesh(bm)
S = .033; c = V((.082 if who == 'man' else .070, 0, rest['spine_03'].z + (.105 if who == 'man' else .100))); N = 12
me = bpy.data.meshes.new('Badge'); bd = bpy.data.objects.new('Badge', me); scene.collection.objects.link(bd); q = bmesh.new(); uv = q.loops.layers.uv.new('UVMap'); at = {}; w = {}
for j in range(N + 1):
    for i in range(N + 1):
        h = tree.ray_cast(V((c.x + (i / N - .5) * 2 * S, -1, c.z + (j / N - .5) * 2 * S)), V((0, 1, 0))); at[i, j] = q.verts.new(h[0] + h[1] * .0016 * (1 if h[1].y < 0 else -1))
for j in range(N):
    for i in range(N):
        ks = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; f = q.faces.new([at[k] for k in ks]); f.smooth = True
        for l, k in zip(f.loops, ks): l[uv].uv = (k[0] / N, k[1] / N)
q.normal_update(); q.to_mesh(me); m = bpy.data.materials.new('badge'); m.use_nodes = True; me.materials.append(m); bd.parent = arm; bd.modifiers.new('Armature', 'ARMATURE').object = arm
t = bd.modifiers.new('W', 'DATA_TRANSFER'); t.object = shirt; t.use_vert_data = True; t.data_types_verts = {'VGROUP_WEIGHTS'}; t.vert_mapping = 'POLYINTERP_NEAREST'
for g in shirt.vertex_groups: bd.vertex_groups.new(name=g.name)
bpy.context.view_layer.objects.active = bd; bpy.ops.object.modifier_move_to_index(modifier='W', index=0); bpy.ops.object.modifier_apply(modifier='W')
objs = [o for o in scene.objects if o.type == 'MESH' and any(m.type == 'ARMATURE' for m in o.modifiers)]
for o in objs:
    gs = {g.name: g for g in o.vertex_groups}
    for sd in 'lr':
        for n, end, first in (('upperarm_', 'lowerarm_', True), ('lowerarm_', 'hand_', False)):
            if n + sd not in gs: continue
            g = gs[n + sd]; tw = o.vertex_groups.new(name=n + 'tw_' + sd); a, b = rest[n + sd], rest[end + sd]
            for v in o.data.vertices:
                x = next((e.weight for e in v.groups if e.group == g.index), 0)
                if x <= 0: continue
                t = max(0, min(1, (v.co - a).dot(b - a) / (b - a).length_squared)); k = 1 - t if first else t
                tw.add([v.index], x * k, 'REPLACE'); g.add([v.index], x * (1 - k), 'REPLACE')
    while len(o.data.uv_layers) > 1: o.data.uv_layers.remove(o.data.uv_layers[-1])
    if o.data.uv_layers: o.data.uv_layers[0].name = 'UVMap'
for o in scene.objects: o.select_set(o in objs or o == arm)
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_animations=False, export_skins=True, export_all_influences=False, export_normals=True, export_def_bones=False)
print('RIGGED', who, len(objs), 'parts')
