class_name Far extends Node3D
## What lies beyond the land you play on, for the courses with an open view: country out to the hills, and the sea. None of it can be reached.
## Course.beyond says how high it stands and Course.d_sea where the shore is.

var OUT := 1500.0 ## how far beyond the land the country reaches
const BIG := 48.0
var sea: ShaderMaterial

func _init(world: World) -> void:
	name = "Far"
	if Course.relief: OUT = Course.about.get("seen", 4900.0)
	world.put(_country(), world.on_land("far", {long_t = world.tex("turf_long"), plots = world.look.get("plots", 0.0), forest = world.look.get("forest", 0.0), stones = world.tex("gravel")}), Vector3.ZERO, false)
	if world.look.get("arid", 0): _boulders(world)
	if Course.seas:
		var sky: Dictionary = world.look.sky
		sea = world.on_land("sea", {ripples = world.ripples, sun_dir = world.sun_dir, low = sky.low, mid = sky.mid})
		sea.set_shader_parameter("shoal", world.look.get("shoal", Vector3(.10, .17, .15)))
		sea.set_shader_parameter("depths", world.look.get("depths", Vector3(.018, .045, .062)))
		world.put(_sea(), sea, Vector3(0, Course.WATER, 0), false)
		if Course.shore.has("cliff"): _rocks(world)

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
			var d := Course.d_beach(x, z) if Course.seas and Course.shore.get("sand", 0) and in_ < .1 else 99.0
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
		out -= clampf(out * .13, 9, 60 if not Course.relief else 150)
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
	if Course.relief: far = minf(far, 6500)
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

## Red rocks lying about in the desert, a few big ones together, well away from the holes.
func _boulders(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var all: Array[Array] = [[], [], []]
	for i in 2600:
		var at := Vector2(rng.randf_range(Course.X0 - 500, Course.X1 + 500), rng.randf_range(Course.Z0 - 500, Course.Z1 + 500))
		var inside := at.x > Course.X0 and at.x < Course.X1 and at.y > Course.Z0 and at.y < Course.Z1
		if inside and (Course.d_fair(at.x, at.y) < 20 or Course.d_path(at.x, at.y) < 5 or Course.d_lake(at.x, at.y) < 8 or Course.d_house(at.x, at.y) < 9): continue
		if not inside and rng.randf() < .4: continue
		var many := 1 if rng.randf() < .7 else rng.randi_range(5, 11)
		if many > 1 and inside and Course.d_fair(at.x, at.y) < 34: continue # nobody hits a ball through the big ones
		var grand := rng.randf_range(.8, 2.2)
		for k in many:
			var s := .25 + 1.1 * rng.randf() ** 2 if many == 1 else rng.randf_range(.8, 2.4) * grand
			var p := at + Vector2.from_angle(rng.randf() * TAU) * (rng.randf() * 4.5 * grand if many > 1 else 0.0)
			all[rng.randi() % 3].append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.4, .4), rng.randf() * TAU, rng.randf_range(-.4, .4))).scaled(Vector3(s * rng.randf_range(.8, 1.4), s * rng.randf_range(.6, 1.1), s)), Vector3(p.x, Town._ground(p.x, p.y) + s * .1, p.y)))
	_strew(world, all)

## Rocks along the foot of the cliffs, thinning out into the sea, and the little islands.
func _rocks(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var all: Array[Array] = [[], [], []]
	var add := func(x: float, z: float, y: float, size: Vector3) -> void:
		all[rng.randi() % 3].append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.4, .4), rng.randf() * TAU, rng.randf_range(-.4, .4))).scaled(size), Vector3(x, y, z)))
	for a in Course.seas:
		for k in a.size():
			var p: Vector2 = a[k]
			var q: Vector2 = a[(k + 1) % a.size()]
			if maxf(p.x, q.x) < Course.X0 - 200 or minf(p.x, q.x) > Course.X1 + 200 or maxf(p.y, q.y) < Course.Z0 - 200 or minf(p.y, q.y) > Course.Z1 + 200 or p.distance_to(q) > 200: continue
			for i in int(p.distance_to(q) / 1.2 + rng.randf()):
				var at := p.lerp(q, rng.randf())
				if sin(at.x * .037 + 1) + sin(at.y * .043 + at.x * .02) + rng.randf_range(-.9, .9) < -.35: continue # here and there none
				at += Vector2.from_angle(rng.randf() * TAU) * rng.randf() ** 2 * 26
				if Course.d_sea(at.x, at.y) > 3 or Course.about.has("sandy") and Course.d_bunker(at.x, at.y) < 9: continue
				var s := .6 + 4.2 * rng.randf() ** 3.2
				add.call(at.x, at.y, Course.WATER - s * .12, Vector3(s * rng.randf_range(.8, 1.5), s * rng.randf_range(.5, 1.0), s * rng.randf_range(.8, 1.3)))
	for q: Array in Course.about.get("islets", []):
		for i in 4 + int(q[2] / 2):
			var at: Vector2 = Vector2(q[0], q[1]) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * q[2] * .8
			var s: float = q[2] * rng.randf_range(.25, .7)
			add.call(at.x, at.y, Course.WATER - .2, Vector3(s * 1.2, s * rng.randf_range(.4, .75), s))
	_strew(world, all)

## Puts rocks where all says, for each of three shapes.
func _strew(world: World, all: Array[Array]) -> void:
	var mat := world.on_land("rock", {stones = world.tex("gravel"), lift = 1.0 if Course.relief and not Course.seas else 0.0})
	for v in 3:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = _rock(v)
		m.instance_count = all[v].size()
		for i: int in all[v].size(): m.set_instance_transform(i, all[v][i])
		var o := MultiMeshInstance3D.new()
		o.multimesh = m
		o.material_override = mat
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o)

## A lump about a metre in radius, chipped flat here and there.
static func _rock(v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + v
	var cuts: Array[Plane] = []
	for i in 9: cuts.append(Plane(Vector3(rng.randf_range(-1, 1), rng.randf_range(-.6, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(.62, .92)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var p := Vector3(cos(i * TAU / 12) * sin(j * PI / 7), cos(j * PI / 7), sin(i * TAU / 12) * sin(j * PI / 7))
		for c in cuts:
			var over := c.distance_to(p)
			if over > 0: p -= c.normal * over
		return p
	for i in 12:
		for j in 6: # its underside is never seen
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.add_vertex(at.call(i + q[0], j + q[1]))
	st.generate_normals()
	return st.commit()

func _square(st: SurfaceTool, at: Vector2, size: float, d: Array) -> void:
	for k: int in [0, 1, 2, 1, 3, 2]:
		st.set_color(Color(d[k], 0, 0))
		st.add_vertex(Vector3(at.x + size * (k & 1), 0, at.y + size * (k >> 1)))
