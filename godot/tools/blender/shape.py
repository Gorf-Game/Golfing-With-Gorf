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

UP = Vector((0, 0, 1)); SQUARE = [(0, 0), (1, 0), (1, 1), (0, 1)]

def tube(s, pts, radii, sides, col): # rounded, with its bark twice round it and a turn every metre and a half
    side = None; rows = []; far = 0.0
    for k, p in enumerate(pts):
        way = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized(); side = way.orthogonal().normalized() if side is None else (side - way * side.dot(way)).normalized(); other = way.cross(side); far += (p - pts[k - 1]).length if k else 0
        rows.append([(p + (side * math.cos(a) + other * math.sin(a)) * radii[k], side * math.cos(a) + other * math.sin(a), (i / sides * 2, far / 1.5)) for i in range(sides + 1) for a in [i / sides * math.tau]])
    for a, b in zip(rows, rows[1:]):
        for i in range(sides): q = [a[i], a[i + 1], b[i + 1], b[i]]; s.face([v[0] for v in q], col, [v[2] for v in q], [v[1] for v in q])

def card(s, at, out, size, r, shade, normal): # a square of leaves that looks this way
    a = out.orthogonal().normalized(); b = out.cross(a); t = r.uniform(0, math.tau); u, v = (a * math.cos(t) + b * math.sin(t)) * size / 2, (b * math.cos(t) - a * math.sin(t)) * size / 2
    s.face([at - u - v, at + u - v, at + u + v, at - u + v], (shade, shade, shade), SQUARE, [normal] * 4)
