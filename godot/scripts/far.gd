class_name Far extends Node3D
## What lies beyond the land you play on, for the courses with an open view: country out to the hills, and the sea. None of it can be reached.
## Course.beyond says how high it stands and Course.d_sea where the shore is.

const OUT := 1500.0 ## how far beyond the land the country reaches
const BIG := 48.0
var sea: ShaderMaterial

func _init(world: World) -> void:
	name = "Far"
	world.put(_country(), world.on_land("far", {long_t = world.tex("turf_long"), plots = world.look.get("plots", 0.0)}), Vector3.ZERO, false)
	if Course.seas:
		var sky: Dictionary = world.look.sky
		sea = world.on_land("sea", {ripples = world.ripples, sun_dir = world.sun_dir, low = sky.low, mid = sky.mid})
		sea.set_shader_parameter("shoal", world.look.get("shoal", Vector3(.10, .17, .15)))
		sea.set_shader_parameter("depths", world.look.get("depths", Vector3(.018, .045, .062)))
		world.put(_sea(), sea, Vector3(0, Course.WATER, 0), false)

## A ring round the land. It starts a little inside it and lower, so that no gap shows where the two meet.
func _country() -> ArrayMesh:
	var xs := _steps(Course.X0, Course.X1)
	var zs := _steps(Course.Z0, Course.Z1)
	var w := xs.size()
	var pts := PackedVector3Array()
	var tint := PackedColorArray()
	for z in zs:
		for x in xs:
			var in_ := minf(minf(x - Course.X0, Course.X1 - x), minf(z - Course.Z0, Course.Z1 - z))
			pts.append(Vector3(x, Course.beyond(x, z) if in_ < .1 else Course.WATER - 8, z))
			var d := Course.d_beach(x, z) if Course.seas and in_ < .1 else 99.0
			tint.append(Color(clampf(d / 100 + .5, 0, 1), clampf(-in_ / 200, 0, 1), 0))
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	var idx := PackedInt32Array()
	for j in zs.size():
		for i in w:
			var k := j * w + i
			var l := pts[maxi(i - 1, 0) + j * w]
			var r := pts[mini(i + 1, w - 1) + j * w]
			var u := pts[maxi(j - 1, 0) * w + i]
			var d := pts[mini(j + 1, zs.size() - 1) * w + i]
			nrm[k] = Vector3(-(r.y - l.y) / (r.x - l.x), 1, -(d.y - u.y) / (d.z - u.z)).normalized() if absf(r.y - l.y) + absf(d.y - u.y) < 30 else Vector3.UP
			if i == w - 1 or j == zs.size() - 1: continue
			var x := (xs[i] + xs[i + 1]) / 2
			var z := (zs[j] + zs[j + 1]) / 2
			if x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1: continue
			if maxf(maxf(pts[k].y, pts[k + 1].y), maxf(pts[k + w].y, pts[k + w + 1].y)) < Course.WATER - 4: continue # deep under the sea
			idx.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	for k in nrm.size(): if nrm[k].y < .4: nrm[k] = Vector3.UP
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = tint
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Where the lines of the ring run: close together by the land, and exactly along its edges.
func _steps(from: float, to: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var out := OUT
	while out > 1:
		o.append(from - out)
		out -= clampf(out * .13, 9, 60)
	var n := roundi((to - from) / 24)
	for i in n + 1: o.append(lerpf(from, to, float(i) / n))
	var back := o.duplicate()
	for i in range(back.size() - n - 2, -1, -1): o.append(to + from - back[i])
	return o

## The sea is flat: large squares far out, small ones along the shore, where every corner has to know how far it is.
func _sea() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var far := 0.0
	for a in Course.seas: for p in a: far = maxf(far, maxf(absf(p.x), absf(p.y)))
	const N := 8
	var n := ceili(far / 96)
	for j in range(-n, n):
		for i in range(-n, n):
			var c := Vector2(i + .5, j + .5) * 96
			var near := absf(c.x) < 2400 and absf(c.y) < 3200
			var d := Course.d_sea(c.x, c.y) if near else -200.0 if Course.at_sea(c) else 200.0
			if d > 70: continue
			if d < -108:
				_square(st, c - Vector2.ONE * 48, 96, [1.0, 1.0, 1.0, 1.0])
				continue
			var e := []
			for b in N + 1: for a in N + 1: e.append(clampf(-Course.d_sea(c.x - 48 + a * 96.0 / N, c.y - 48 + b * 96.0 / N) / 100, 0, 1) if near else 1.0)
			for b in N: for a in N: _square(st, c + Vector2(a * 96.0 / N - 48, b * 96.0 / N - 48), 96.0 / N, [e[b * (N + 1) + a], e[b * (N + 1) + a + 1], e[(b + 1) * (N + 1) + a], e[(b + 1) * (N + 1) + a + 1]])
	st.index()
	return st.commit()

func _square(st: SurfaceTool, at: Vector2, size: float, d: Array) -> void:
	for k: int in [0, 1, 2, 1, 3, 2]:
		st.set_color(Color(d[k], 0, 0))
		st.add_vertex(Vector3(at.x + size * (k & 1), 0, at.y + size * (k >> 1)))
