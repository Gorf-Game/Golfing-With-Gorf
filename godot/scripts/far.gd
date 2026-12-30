class_name Far extends Node3D
## What lies beyond the land you play on, for the courses with an open view: country out to the hills, and the sea. None of it can be reached.
## Course.beyond says how high it stands and Course.d_sea where the shore is.

var OUT := 1500.0 ## how far beyond the land the country reaches
const BIG := 48.0
var sea: ShaderMaterial

func _init(world: World) -> void:
	name = "Far"
	_world = world
	if Course.relief: OUT = Course.about.get("seen", 4900.0)
	world.put(_country(), world.on_land("far", {long_t = world.tex("turf_long"), plots = world.look.get("plots", 0.0), forest = world.look.get("forest", 0.0), cherries = world.look.get("cherries", 0.0), stones = world.tex("gravel")}), Vector3.ZERO, false)
	if world.look.get("arid", 0) or world.look.get("veld", 0): _boulders(world)
	if Course.seas:
		var sky: Dictionary = world.look.sky
		sea = world.on_land("sea", {ripples = world.ripples, sun_dir = world.sun_dir, low = sky.low, mid = sky.mid})
		sea.set_shader_parameter("shoal", world.look.get("shoal", Vector3(.10, .17, .15)))
		sea.set_shader_parameter("depths", world.look.get("depths", Vector3(.018, .045, .062)))
		world.put(_sea(), sea, Vector3(0, Course.WATER, 0), false)
		if Course.shore.has("cliff"): _rocks(world)
		if Course.about.has("river"):
			sea.set_shader_parameter("river", 1.0)
			_falls(world)
	if world.look.get("alp", 0): _wood(world)
	if world.look.get("jungle", 0):
		_threads(world)
		_jungle(world)
		_boulder_banks(world)
	Course.wooded = true

## A ring round the land. It starts a little inside it and lower, so that no gap shows where the two meet.
func _country() -> ArrayMesh:
	var xs := _steps(Course.X0, Course.X1)
	var zs := _steps(Course.Z0, Course.Z1)
	var w := xs.size()
	var pts := PackedVector3Array()
	var tint := PackedColorArray()
	for z in zs:
		Loading.of(zs.find(z), zs.size())
		for x in xs:
			var in_ := minf(minf(x - Course.X0, Course.X1 - x), minf(z - Course.Z0, Course.Z1 - z))
			pts.append(Vector3(x, Course.beyond(x, z) if in_ < .1 else Course.WATER - 8, z))
			var d := Course.d_beach(x, z) if Course.seas and Course.shore.get("sand", 0) and in_ < .1 else 99.0
			tint.append(Color(clampf(d / 100 + .5, 0, 1), clampf(-in_ / 200, 0, 1), 0))
	var nrm := PackedVector3Array()
	var chalk := _chalk() # white cliffs are lit by the way they face
	nrm.resize(pts.size())
	var idx := PackedInt32Array()
	for j in zs.size():
		for i in w:
			var k := j * w + i
			var l := pts[maxi(i - 1, 0) + j * w]
			var r := pts[mini(i + 1, w - 1) + j * w]
			var u := pts[maxi(j - 1, 0) * w + i]
			var d := pts[mini(j + 1, zs.size() - 1) * w + i]
			nrm[k] = Vector3(-(r.y - l.y) / (r.x - l.x), 1, -(d.y - u.y) / (d.z - u.z)).normalized() if absf(r.y - l.y) + absf(d.y - u.y) < 30 or chalk else Vector3.UP
			if i == w - 1 or j == zs.size() - 1: continue
			var x := (xs[i] + xs[i + 1]) / 2
			var z := (zs[j] + zs[j + 1]) / 2
			if x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1: continue
			if maxf(maxf(pts[k].y, pts[k + 1].y), maxf(pts[k + w].y, pts[k + w + 1].y)) < Course.WATER - 4: continue # deep under the sea
			idx.append_array([k, k + 1, k + w, k + 1, k + w + 1, k + w])
	if not chalk: for k in nrm.size(): if nrm[k].y < .4: nrm[k] = Vector3.UP
	if Course.relief: # a hem hanging from the inner edge: the land has finer steps than this ring, and the sky would show between
		var x0 := xs.find(Course.X0)
		var x1 := xs.find(Course.X1)
		var z0 := zs.find(Course.Z0)
		var z1 := zs.find(Course.Z1)
		var round_ := []
		for i in range(x0, x1): round_.append_array([[z0 * w + i, z0 * w + i + 1], [z1 * w + i, z1 * w + i + 1]])
		for j in range(z0, z1): round_.append_array([[j * w + x0, j * w + w + x0], [j * w + x1, j * w + w + x1]])
		for e: Array in round_:
			var n := pts.size()
			for k: int in [e[0], e[1], e[0], e[1]]:
				pts.append(pts[k] - Vector3(0, 3.0 if pts.size() - n > 1 else 0.0, 0))
				nrm.append(nrm[k])
				tint.append(tint[k])
			idx.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2, n, n + 2, n + 1, n + 1, n + 2, n + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = tint
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func _chalk() -> bool: return Courses.LOOKS[Course.about.season].get("chalk", 0.0) > 0

## Where the lines of the ring run: close together by the land, and exactly along its edges.
func _steps(from: float, to: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var out := OUT
	while out > 1:
		o.append(from - out)
		out -= clampf(out * .055, 9, 60) if _chalk() else clampf(out * .13, 9, 60 if not Course.relief else 100 if Course.about.season == "mountain" else 150)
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
			if Course.about.has("river"): _flows = _runs(c)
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
		if Course.about.get("herds", []).any(func(h: Array) -> bool: return at.distance_to(Vector2(h[1], h[2])) < h[3] + 12) or Course.about.has("herds") and rng.randf() < .4: continue # the animals walk there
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
			for i in int(p.distance_to(q) / (1.2 if not Course.about.has("river") else 2.6) + rng.randf()):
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
		var tiles := {}
		for t: Transform3D in all[v]: _sort(tiles, t)
		_many(tiles, _rock(v), mat)

const TILE := 200.0
## Things of one kind are drawn a square at a time, so that those out of sight cost nothing.
func _sort(into: Dictionary, t: Transform3D) -> void:
	var key := Vector2i(floori(t.origin.x / TILE), floori(t.origin.z / TILE))
	if not into.has(key): into[key] = []
	into[key].append(t)

## Draws each tree of o only from near to far metres away, 0 for no limit. The engine goes by the middle of the whole square, which
## can be hundreds of metres from a tree at the edge of it, so it gets room to spare and the shader looks at every tree by itself.
## The shader has to have `seen` (STANDIN in course.gdshaderinc).
static func only(o: MultiMeshInstance3D, stand: Array, near: float, far: float) -> void:
	var room := spread(stand)
	o.visibility_range_begin = maxf(0, near - room)
	o.visibility_range_end = far + room if far else 0.0
	o.set_instance_shader_parameter("seen", Vector2(near, far if far else 1e6))

## How far from the middle of them all the furthest of these trees can be.
static func spread(stand: Array) -> float:
	var box := AABB(stand[0].origin, Vector3.ZERO)
	for t: Transform3D in stand: box = box.expand(t.origin)
	return box.size.length() / 2 + 25

## near and far: seen only from as many metres away as that, 0 for no limit.
func _many(tiles: Dictionary, mesh: Mesh, mat: Material, near := 0.0, far := 0.0) -> void:
	for key: Vector2i in tiles:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = mesh
		m.instance_count = tiles[key].size()
		for i: int in tiles[key].size(): m.set_instance_transform(i, tiles[key][i])
		var o := MultiMeshInstance3D.new()
		o.multimesh = m
		o.material_override = mat
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mat in _plain: only(o, tiles[key], near, far)
		else: o.visibility_range_end = far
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
			for q: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]: st.add_vertex(at.call(i + q[0], j + q[1]))
	st.generate_normals()
	return st.commit()

var _flows: Array[PackedVector2Array] = [] ## the stretches of the river near the square being made

func _square(st: SurfaceTool, at: Vector2, size: float, d: Array) -> void:
	for k: int in [0, 1, 2, 1, 3, 2]:
		var p := at + Vector2(size * (k & 1), size * (k >> 1))
		st.set_color(Color(d[k], 0, 0) if not _flows else _current(p, d[k]))
		st.add_vertex(Vector3(p.x, 0, p.y))

## The river's own lines within reach of a square, each from one bend to the next.
func _runs(c: Vector2) -> Array[PackedVector2Array]:
	var o: Array[PackedVector2Array] = []
	var reach := 160.0
	while not o and reach < 2000:
		for l: Array in Course.about.river:
			for k in l.size() - 1:
				var a := Vector2(l[k][0], l[k][1])
				var b := Vector2(l[k + 1][0], l[k + 1][1])
				if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < reach: o.append(PackedVector2Array([a, b]))
		reach *= 2
	return o

## What the water shader wants to know of a place on a river: how far from the bank, which way it runs, and how white it is.
func _current(p: Vector2, d: float) -> Color:
	var way := Vector2.ZERO
	for q in _flows: way += (q[1] - q[0]).normalized() / (pow(Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p), 2) + 60)
	way = way.normalized() * .5 + Vector2(.5, .5)
	var f: Array = Course.about.falls
	return Color(d, way.x, way.y, exp(-Vector2((f[0] + f[2]) / 2, f[1]).distance_to(p) / 70))

## The river above its falls, and the falls: a few great steps, white from bank to bank.
func _falls(world: World) -> void:
	var f: Array = Course.about.falls
	var top := Course.WATER + float(f[4])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for a: Array in Course.about.upper:
		var p := PackedVector2Array()
		for q: Array in a: p.append(Vector2(q[0], q[1]))
		_flows = _runs(Vector2(f[0], f[1] - 60))
		for k in Geometry2D.triangulate_polygon(p):
			st.set_color(_current(p[k], .2))
			st.add_vertex(Vector3(p[k].x, 0, p[k].y))
	world.put(st.commit(), sea, Vector3(0, top, 0), false)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.frequency = .06
	const LONG := 34.0
	var n := int((f[2] - f[0] + 10) / 1.5)
	var at := func(i: int, j: int) -> Vector3:
		var x: float = f[0] - 5 + (f[2] - f[0] + 10) * i / float(n)
		var s := j / 30.0
		var wave := noise.get_noise_1d(x) * .12
		var y := lerpf(top, Course.WATER - .1, smoothstep(0, 1, clampf(s + wave * sin(s * PI), 0, 1)) * .55 + .45 * (floorf(s * 4) + smoothstep(.55, 1, s * 4 - floorf(s * 4))) / 4 if s < 1 else 1.0)
		return Vector3(x, y + .5 * noise.get_noise_2d(x * 5, s * 200) * sin(s * PI), f[1] - 9 + s * LONG + 5 * noise.get_noise_1d(x * .7 + 90))
	for i in n:
		for j in 30:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var v: Vector3 = at.call(i + q[0], j + q[1])
				st.set_uv(Vector2(v.x, (j + q[1]) / 30.0 * LONG * 1.15))
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	world.put(st.commit(), world.on_land("falls", {}), Vector3.ZERO, false)

const CLUMP := [[0, 0, 1.0], [8, 3, .9], [-7, 6, 1.1], [2, -9, .85], [-9, -5, .95], [10, -8, 1.05], [4, 11, 1.0], [-3, 13, .8]]

## The forest where you do not go: simple spruces, one by one at the edge of it and in clumps further in. None of them stands in a ball's way.
func _wood(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var one := {}
	var many := {}
	var gold := {} # the aspens among them, in the same way
	var golds := {}
	var put := func(into: Dictionary, x: float, z: float, s: float) -> void:
		var y := Town._ground(x, z)
		if world.look.autumn > 0 and y < 420 and rng.randf() < (.80 if sin(x * .021 + 2) + sin(z * .026 + x * .008) > .95 else .05): into = gold if into == one else golds # in groves, as tools/bake.gd plants them
		if y > 560 + 60 * sin(x * .01) or y < Course.WATER + 1.2 or _by_castle(x, z): return
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.85, 1.2), s)), Vector3(x, y - .3, z))
		if not _in_the_way(x, z, 14.0 * s if is_same(into, many) or is_same(into, golds) else 0.0): _sort(into, t)
	var clear := func(x: float, z: float) -> bool: return Course.d_path(x, z) > 7 and Course.d_lake(x, z) > 9 and Course.d_house(x, z) > 24 and Course.d_tee(x, z) > 26 and Course.d_green(x, z) > 40
	const NEAR := 8.6
	for j in int((Course.Z1 - Course.Z0) / NEAR):
		for i in int((Course.X1 - Course.X0) / NEAR):
			var x := Course.X0 + (i + rng.randf()) * NEAR
			var z := Course.Z0 + (j + rng.randf()) * NEAR
			var d := Course.d_fair(x, z)
			if d < 52 or d >= 60 and rng.randf() < .35: continue # d_fair says 60 for all that is further
			if d >= 60 and not _edge(x, z): continue
			if clear.call(x, z) and not Course.trees_near(x, z).any(func(t: Dictionary) -> bool: return absf(t.x - x) + absf(t.z - z) < 5): put.call(one, x, z, rng.randf_range(.75, 1.3))
	const WIDE := 27.0
	const REACH := 700.0
	for j in range(-int(REACH / WIDE), int((Course.Z1 - Course.Z0 + REACH) / WIDE)):
		for i in range(-int(REACH / WIDE), int((Course.X1 - Course.X0 + REACH) / WIDE)):
			var x := Course.X0 + (i + .5 + rng.randf_range(-.3, .3)) * WIDE
			var z := Course.Z0 + (j + .5 + rng.randf_range(-.3, .3)) * WIDE
			var inside := x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1
			if inside and (Course.d_fair(x, z) < 60 or _edge(x, z) or not clear.call(x, z) or Course.d_lake(x, z) < 22 or Course.d_path(x, z) < 20): continue
			if not inside and Course.d_sea(x, z) < 26: continue
			put.call(many, x, z, rng.randf_range(.85, 1.25))
	var mat := world.on_land("wood", {})
	var plain := world.on_land("woods", {})
	const SWAP := 300.0
	if gold or golds:
		var leafy := world.on_land("wood", {gold = Vector3(.45, .345, .055)})
		var plainer := world.on_land("woods", {gold = Vector3(.45, .345, .055)})
		_plain.append_array([leafy, plainer])
		for key: Vector2i in gold: for t: Transform3D in gold[key]: _stands("birch", t)
		for key: Vector2i in golds: for t: Transform3D in golds[key]: for q: Array in CLUMP: _stands("birch", t * Transform3D(Basis.from_scale(Vector3.ONE * q[2]), Vector3(q[0], 0, q[1])))
		_many(gold, _aspen([[0, 0, 1.0]], 7, 6), leafy, 0.0, SWAP)
		_many(gold, _aspen([[0, 0, 1.0]], 5, 4), plainer, SWAP)
		_many(golds, _aspen(CLUMP, 5, 3), plainer)
	_plain.append_array([mat, plain])
	for key: Vector2i in one: for t: Transform3D in one[key]: _stands("spruce", t)
	for key: Vector2i in many: for t: Transform3D in many[key]: for q: Array in CLUMP: _stands("spruce", t * Transform3D(Basis.from_scale(Vector3.ONE * q[2]), Vector3(q[0], 0, q[1])))
	_many(one, _spruce([[0, 0, 1.0]], 7, 6), mat, 0.0, SWAP)
	_many(one, _spruce([[0, 0, 1.0]], 5, 3), plain, SWAP)
	_many(many, _spruce(CLUMP, 5, 2), plain)

## Whether a tree would stand where you hit over from the tee of a par 3. No grass is mown there, so nothing else says so. The planted trees keep to the same 17 m (tools/bake.gd).
func _in_the_way(x: float, z: float, wide: float) -> bool:
	return Course.holes.any(func(h: Dictionary) -> bool: return h.par == 3 and Course.line_at(h, x, z)[0] < 17 + wide)

## Whether open ground is near by, so that you may see single trees there.
func _edge(x: float, z: float) -> bool:
	for a in 6:
		var p := Vector2(x, z) + Vector2.from_angle(a * TAU / 6) * 75
		if Course.d_fair(p.x, p.y) < 45: return true
	return false

func _by_castle(x: float, z: float) -> bool:
	return Course.about.houses.any(func(h: Array) -> bool: return h.size() > 6 and h[6] == Town.CASTLE and Vector2(x - h[0], z - h[1]).length() < (170 if x > h[0] else h[2] + 12))

## Spruces about 14 m high: a few ragged skirts, one over the other. at: where each stands and how large.
static func _spruce(at: Array, sides: int, skirts: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in at:
		var turn := rng.randf() * TAU
		for k in skirts:
			var low := lerpf(.8, 11.6, k / float(skirts))
			var high := minf(low + 14.0 / skirts * 1.7, 14.5) if k < skirts - 1 else 14.5
			var r := lerpf(2.9, 1.0, k / float(skirts))
			for i in sides:
				var a := turn + k * .5 + i * TAU / sides
				var b := a + TAU / sides
				var out := func(u: float) -> Vector3: return Vector3(cos(u) * r, low - .5 * sin(u * 3 + k), sin(u) * r)
				for v: Array in [[Vector3(0, high, 0), a + .5 * TAU / sides, 1.0], [out.call(a), a, 0.0], [out.call(b), b, 0.0]]:
					st.set_normal(Vector3(cos(v[1]), .55, sin(v[1])).normalized())
					st.set_color(Color(v[2], (low + (high - low) * v[2]) / 14.5, rng.randf()))
					st.set_uv2(Vector2(q[0], q[1]))
					st.add_vertex((v[0] as Vector3) * q[2] + Vector3(q[0], 0, q[1]))
	return st.commit()

## Aspens about 12 m high: a long crown on a pale trunk.
static func _aspen(at: Array, sides: int, rise: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in at:
		var foot := Vector3(q[0], 0, q[1])
		var turn := rng.randf() * TAU
		var lump := range(sides * (rise + 1)).map(func(_i: int) -> float: return rng.randf_range(.75, 1.2))
		var crown := func(i: int, j: int) -> Vector3:
			var up := j / float(rise)
			var r: float = 2.3 * pow(sin(PI * lerpf(.10, .95, up)), .6) * float(lump[j * sides + i % sides])
			return Vector3(cos(turn + i * TAU / sides) * r, lerpf(2.0, 12.0, up), sin(turn + i * TAU / sides) * r)
		for i in sides:
			for j in rise:
				for v: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					var p: Vector3 = crown.call(i + v[0], j + v[1])
					st.set_normal(Vector3(p.x, (p.y - 6) * .25 + .4, p.z).normalized())
					st.set_color(Color(.27, p.y / 12.6, 0, 1))
					st.set_uv2(Vector2(q[0], q[1]))
					st.add_vertex(p * q[2] + foot)
		for i in 3:
			for v: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var a: float = (i + v[0]) * TAU / 3
				st.set_normal(Vector3(cos(a), .2, sin(a)).normalized())
				st.set_color(Color(1, .5, 0, 0))
				st.set_uv2(Vector2(q[0], q[1]))
				st.add_vertex(Vector3(cos(a) * .14, v[1] * 4.0, sin(a) * .14) * q[2] + foot)
	return st.commit()

## The rainforest where you do not go: the tops of its trees, in clumps. None of them stands in a ball's way.
func _jungle(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var all := [{}, {}]
	const WIDE := 19.0
	const REACH := 560.0
	for j in range(-int(REACH / WIDE), int((Course.Z1 - Course.Z0 + REACH) / WIDE)):
		for i in range(-int(REACH / WIDE), int((Course.X1 - Course.X0 + REACH) / WIDE)):
			var x := Course.X0 + (i + .5 + rng.randf_range(-.3, .3)) * WIDE
			var z := Course.Z0 + (j + .5 + rng.randf_range(-.3, .3)) * WIDE
			var inside := x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1
			var s := rng.randf_range(.9, 1.4)
			if inside and (Course.d_fair(x, z) < 57 or Course.d_green(x, z) < 45 or Course.d_tee(x, z) < 42 or Course.d_path(x, z) < 30 or Course.d_stream(x, z) < 24 or Course.d_house(x, z) < 45): continue
			if inside and Course.trees_near(x, z).any(func(t: Dictionary) -> bool: return absf(t.x - x) + absf(t.z - z) < 7): continue
			if Array(_white).any(func(p: Vector2) -> bool: return p.distance_to(Vector2(x, z)) < 17): continue
			var y := Town._ground(x, z)
			var low := minf(minf(Town._ground(x - 6, z), Town._ground(x + 6, z)), minf(Town._ground(x, z - 6), Town._ground(x, z + 6)))
			if y - low > 6.5: continue # too steep to stand on
			var into: Dictionary = all[rng.randi() % 2]
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.8, 1.35), s)), Vector3(x, low - .5, z))
			if not _in_the_way(x, z, 6.0 * s): _sort(into, t)
	var mat := world.on_land("canopy", {})
	var leafy := world.on_land("canopy_near", {leaves = world.tex("leaf_oak")})
	const SWAP := 240.0
	_plain.append_array([mat, leafy])
	for k in 2:
		for key: Vector2i in all[k]: for t: Transform3D in all[k][key]:
			for n in 3: # two or three trees carry all those tops
				var at := Vector3.ZERO if not n else Vector3(cos(n * PI + k), 0, sin(n * PI + k)) * 6.0
				_stands("oak", Transform3D(t.basis * Basis.from_scale(Vector3.ONE * (1.25 if not n else 1.05)), t * at), t.origin)
		_many(all[k], _canopy(k), leafy, 0.0, SWAP)
		_many(all[k], _canopy(k, 3, 6, 3), mat, SWAP, 620.0)
		_many(all[k], _canopy(k, 2, 5, 2), mat, 620.0)

## A few round tree tops close together, about 12 m high.
static func _canopy(which: int, tops := 5, ROUND := 8, RISE := 4) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8 + which
	var noise := FastNoiseLite.new()
	noise.frequency = .22
	noise.seed = which
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in tops:
		var c := Vector3(0, 8.2, 0) if not n else Vector3(cos(n * TAU / maxi(tops - 1, 1) + which) * rng.randf_range(5, 7), rng.randf_range(5.0, 7.5), sin(n * TAU / maxi(tops - 1, 1) + which) * rng.randf_range(5, 7))
		var r := rng.randf_range(4.0, 5.6) * (1.0 if tops > 3 else 1.3 if tops != 2 else 1.6)
		var shade := rng.randf()
		var at := func(i: int, j: int) -> Vector3:
			var up := lerpf(-1.15 if tops > 3 else -.5, PI / 2, j / float(RISE))
			var d := Vector3(cos(i * TAU / ROUND) * cos(up), sin(up) * .8, sin(i * TAU / ROUND) * cos(up))
			return c + d * r * (1 + .5 * noise.get_noise_3dv(c + d * r))
		for i in ROUND:
			for j in RISE:
				for q: Array in ([[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] if j < RISE - 1 else [[0, 0], [1, 0], [0, 1]]):
					var p: Vector3 = at.call(i + q[0], j + q[1])
					st.set_normal((p - c + Vector3(0, 1.5, 0)).normalized())
					st.set_color(Color(shade, clampf(p.y / 13, 0, 1), 0))
					st.set_uv2(Vector2(0, 0))
					st.add_vertex(p)
	return st.commit()

## The thin white falls that come down the cliffs after rain. Each finds its own way down from where Course.about.threads says.
var _white := PackedVector2Array() ## where they are, so that no tree stands before them
func _threads(world: World) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in Course.about.get("threads", []): # x, z, how wide, how long
		var p := Vector2(q[0], q[1])
		var line := [p]
		var way := Vector2.ZERO
		while line.size() * 9.0 < q[3]:
			var down := Vector2(Town._ground(p.x - 9, p.y) - Town._ground(p.x + 9, p.y), Town._ground(p.x, p.y - 9) - Town._ground(p.x, p.y + 9))
			way = (way * .5 + down.normalized()).normalized()
			p += way * 9
			line.append(p)
		_white.append_array(PackedVector2Array(line))
		var far := 0.0
		for k in line.size() - 1:
			var a: Vector2 = line[k]
			var b: Vector2 = line[k + 1]
			var side: Vector2 = (b - a).normalized().orthogonal() * q[2] / 2 * (.7 + .3 * sin(k * 1.7) * sin(k * .6))
			var lift := func(v: Vector2) -> Vector3: return Vector3(v.x, Town._ground(v.x, v.y) + 3.0, v.y)
			var u: Vector3 = lift.call(a)
			var v: Vector3 = lift.call(b)
			var next: float = far + u.distance_to(v)
			for e: Array in [[u, -1, far], [u, 1, far], [v, 1, next], [u, -1, far], [v, 1, next], [v, -1, next]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(e[1] * q[2] / 2, e[2]))
				st.add_vertex((e[0] as Vector3) + Vector3(side.x, 0, side.y) * e[1])
			far = next
	st.index()
	var m: ShaderMaterial = world.on_land("falls", {})
	world.put(st.commit(), m, Vector3.ZERO, false)

## Dark boulders along the streams, and most of them where the water falls.
func _boulder_banks(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var all: Array[Dictionary] = [{}, {}, {}]
	for q in Course.streams:
		if not q.step: continue
		for k in range(1, q.pts.size() - 1):
			var out: Vector2 = (q.pts[k + 1] - q.pts[k - 1]).normalized().orthogonal()
			var drop: float = q.y[k - 1] - q.y[k + 1]
			var put := func(at: Vector2, y: float, s: float, tall: float) -> void:
				if Course.deck(at.x, at.y) > -1e2: return
				_sort(all[rng.randi() % 3], Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.3, .3), rng.randf() * TAU, rng.randf_range(-.3, .3))).scaled(Vector3(s * rng.randf_range(.9, 1.3), s * tall, s * rng.randf_range(.9, 1.2))), Vector3(at.x, y, at.y)))
			if drop > .5 or q.y[k] - q.y[k + 1] > .5: # a fall: rock on both sides of it, set well into the banks, and some in the water at its foot
				if q.y[k] - q.y[k + 1] <= .5: continue
				var high: float = q.y[k] - q.y[k + 1]
				var on := -out.orthogonal() if (-out.orthogonal()).dot(q.pts[k + 1] - q.pts[k]) > 0 else out.orthogonal()
				for side: float in [-1, 1]:
					var from: Vector2 = q.pts[k] + out * side * (q.half[k] - 1.15)
					put.call(from + on * rng.randf_range(-.5, .3), q.y[k] - .15, rng.randf_range(.8, 1.15), .75)
					put.call(from + on * Course.STEP * .6 + out * side * rng.randf_range(.1, .6), q.y[k] - high * rng.randf_range(.55, .75), rng.randf_range(1.2, 1.6), minf(1.15, high * .4))
					put.call(q.pts[k + 1] + out * side * (q.half[k] - rng.randf_range(1.3, 1.9)) + on * rng.randf_range(.3, 1.4), q.y[k + 1] - .15, rng.randf_range(.45, .85), .8)
				if rng.randf() < .6: put.call(q.pts[k] + out * rng.randf_range(-.6, .6), q.y[k] - .12, rng.randf_range(.3, .5), .8)
				continue
			for i in 2:
				var side := -1.0 if rng.randf() < .5 else 1.0
				var s := .22 + .75 * rng.randf() ** 2.5
				var at: Vector2 = q.pts[k] + out * side * (q.half[k] - rng.randf_range(1.0, 2.0)) + out.orthogonal() * rng.randf_range(-1.2, 1.2)
				if Course.d_fair(at.x, at.y) < 2: continue
				put.call(at, Course.ground(at.x, at.y) - s * .2, s, rng.randf_range(.6, 1.0))
	var mat := world.on_land("rock", {stones = world.tex("gravel"), lift = 1.0})
	for v in 3: _many(all[v], _rock(v), mat, 0.0, 420.0)

# ---------- the forest from close by ----------
## You can walk into the woods, and there the simple trees would show for what they are: no trunk, and ragged paper for branches.
## So round the camera real ones stand in their place, and the shaders leave the simple ones out (HERE in course.gdshaderinc).
var REAL := 120.0 if Courses.LOOKS[Course.about.season].get("jungle", 0) else 46.0 ## how near a tree is a real one. The round tops of the jungle look like boulders until they are well away, simple spruces do not
const MOVE := 5.0 ## how far the camera goes before it is looked at again
var _world: World
var _plain: Array[ShaderMaterial] = [] ## what the simple ones are drawn with
var _spots := {} ## for each square of REAL metres: the real tree's name, where it stands, and the middle of the clump the shader goes by
var _real: Array[MultiMeshInstance3D] = []
var _here := Vector2(1e6, 1e6)
var _again: bool = Course.wooded ## the course has them already

func _stands(kind: String, t: Transform3D, mid := Vector3.INF) -> void:
	if t.origin.x < Course.X0 - 60 or t.origin.x > Course.X1 + 60 or t.origin.z < Course.Z0 - 60 or t.origin.z > Course.Z1 + 60: return # nobody gets there
	var by := t.origin if mid == Vector3.INF else mid
	t.origin.y = Town._ground(t.origin.x, t.origin.z) - .1
	var names: Array = Course.plants.keys().filter(func(n: String) -> bool: return n.get_slice("_", 0) == kind)
	var name_: String = names[int(absf(t.origin.x * 7)) % names.size()]
	if not _again and t.origin.x > Course.X0 and t.origin.x < Course.X1 and t.origin.z > Course.Z0 and t.origin.z < Course.Z1: # it stops a ball, a buggy and a walker like any other tree
		var k: int = range(Course.SPECIES.size()).filter(func(n: int) -> bool: return Course.SPECIES[n].n == kind)[0]
		var s := t.basis.y.length()
		Course.grow({x = t.origin.x, z = t.origin.z, y = t.origin.y, s = s, k = k, tr = Course.SPECIES[k].tr * s, quiet = 0.0, name = name_, stands = t})
	_spots.get_or_add(Vector2i(floori(by.x / REAL), floori(by.z / REAL)), []).append([name_, t, Vector2(by.x, by.z)])

func _process(_dt: float) -> void:
	if not _spots: return
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var at := Vector2(cam.global_position.x, cam.global_position.z)
	if at.distance_to(_here) < MOVE: return
	_here = at
	for m in _plain:
		m.set_shader_parameter("here", at)
		m.set_shader_parameter("about", REAL)
	var now := {}
	var key := Vector2i((at / REAL).floor())
	for j in range(-1, 2):
		for i in range(-1, 2):
			for q: Array in _spots.get(key + Vector2i(i, j), []):
				if at.distance_to(q[2]) >= REAL: continue
				if _world.grown.has(q[0]): now.get_or_add(q[0], []).append(q[1])
	for o in _real: o.visible = false
	var n := 0
	for name_: String in now:
		for part: Array in _world.grown[name_]: # mesh, material, colours
			if n == _real.size():
				var o := MultiMeshInstance3D.new()
				add_child(o)
				_real.append(o)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = part[2].size() > 0
			mm.mesh = part[0]
			mm.instance_count = now[name_].size()
			for i in mm.instance_count:
				var t: Transform3D = now[name_][i]
				mm.set_instance_transform(i, t)
				if part[2]:
					var c: int = int(absf(t.origin.z * 11)) % (part[2].size() / 3) * 3
					mm.set_instance_color(i, Color(part[2][c], part[2][c + 1], part[2][c + 2]))
			_real[n].multimesh = mm
			_real[n].material_override = part[1]
			_real[n].visible = true
			n += 1
