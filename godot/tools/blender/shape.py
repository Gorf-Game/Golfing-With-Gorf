"""What the scripts beside this one share: shapes made face by face, and saved as .glb."""
import bpy, math, sys
from mathutils import Vector
OUT = sys.argv[-1]

class Shape:
    def __init__(s): s.v, s.f, s.c, s.u, s.n = [], [], [], [], []
    def face(s, pts, cols, uv=None, normals=None): # each face has corners of its own
        i = len(s.v); s.v += [tuple(p) for p in pts]; s.f.append(tuple(range(i, i + len(pts)))); s.u += uv or [(0, 0)] * len(pts); s.n += [tuple(q) for q in normals] if normals else [None] * len(pts); s.c.append([cols] * len(pts) if not isinstance(cols[0], (tuple, list)) else cols)
    def save(s, name, smooth=False):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = bpy.data.meshes.new(name); m.from_pydata(s.v, [], s.f); a = m.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); k = 0
        for c in s.c:
            for q in c: a.data[k].color = (*q[:3], q[3] if len(q) > 3 else 0.0); k += 1
        if any(q != (0, 0) for q in s.u):
            l = m.uv_layers.new(name="UV")
            for k, q in enumerate(s.u): l.data[k].uv = (q[0], 1 - q[1])
        if any(s.n):
            flat = [Vector(p.normal) for p in m.polygons for _ in p.vertices]; m.normals_split_custom_set([Vector(q).normalized() if q else f for q, f in zip(s.n, flat)])
        o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
        if smooth:
            for p in m.polygons: p.use_smooth = True
        mat = bpy.data.materials.new("m"); m.materials.append(mat)
        bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_tangents=False, export_yup=True); print(name, sum(len(f) - 2 for f in s.f), "triangles")

def mix(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
