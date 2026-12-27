class_name Banks extends Node3D
## What stands in the cuts in the ground: the turf walls and sand of the pot bunkers, and the sides, bed and water of the streams.
## Course.cut_at says where they are, and Course._floor how deep.

const ROOM := 1.7 ## a cell whose middle is this close to a cut is drawn by ground_cut.gdshader
var waters: Array[ShaderMaterial] = []
var world: World

func _init(w: World) -> void:
	world = w

func _ready() -> void:
	var turf := world.on_land("wall")
	var stone := world.on_land("wall", {stone = 1.0})
	var sand := world.turf("ground_floor")
	world._cups.append(sand)
	for p in Course.pots: _pot(p, turf, sand)
	for i in Course.streams.size():
		Loading.of(i, Course.streams.size())
		_stream(Course.streams[i], stone)

## The cells of a square of the ground, counted from its corner, that a cut touches: true if part of the cell is left, false if it is all inside.
static func cells(i0: int, j0: int, n: int) -> Dictionary:
	var out := {}
	var c := Course.CELL
	var look := func(from: Vector2, to: Vector2) -> void:
		for j in range(maxi(0, floori((from.y - Course.Z0) / c) - j0), mini(n - 1, floori((to.y - Course.Z0) / c) - j0) + 1):
			for i in range(maxi(0, floori((from.x - Course.X0) / c) - i0), mini(n - 1, floori((to.x - Course.X0) / c) - i0) + 1):
				if out.has(Vector2i(i, j)): continue
				var x: float = Course.X0 + (i0 + i + .5) * c
				var z: float = Course.Z0 + (j0 + j + .5) * c
				var d := minf(Course.d_pot(x, z), Course.d_stream(x, z))
				if d < ROOM: out[Vector2i(i, j)] = d > -ROOM
	for p in Course.pots:
		var r: Vector2 = Vector2.ONE * (p.r * p.long * 1.2 + ROOM + c)
		look.call(Vector2(p.x, p.z) - r, Vector2(p.x, p.z) + r)
	for q in Course.streams:
		for k in q.pts.size():
			var r: Vector2 = Vector2.ONE * (q.half[k] + Course.STEP + ROOM + c)
			look.call(q.pts[k] - r, q.pts[k] + r)
	return out

## Tells a material which pots and bits of stream are near a square.
static func tell(m: ShaderMaterial, mid: Vector2, half: float) -> void:
	var a := PackedVector4Array()
	var turns := PackedVector2Array()
	for p in Course.pots:
		var far: float = half + p.r * p.long * 1.2 + 4
		if absf(p.x - mid.x) > far or absf(p.z - mid.y) > far: continue
		a.append(Vector4(p.x, p.z, p.r, p.long))
		turns.append(Vector2(p.c, p.s))
	var seg := PackedVector4Array()
	var broad := PackedVector2Array()
	for q in Course.streams:
		for k in q.pts.size() - 1:
			var far: float = half + q.half[k] + Course.STEP + 4
			if absf(q.pts[k].x - mid.x) > far or absf(q.pts[k].y - mid.y) > far: continue
			seg.append(Vector4(q.pts[k].x, q.pts[k].y, q.pts[k + 1].x, q.pts[k + 1].y))
			broad.append(Vector2(q.half[k], q.half[k + 1]))
	if a.size() > 12 or seg.size() > 128: push_error("too many cuts in one square of the ground: %d pots, %d of stream" % [a.size(), seg.size()])
	m.set_shader_parameter("many_pots", mini(a.size(), 12))
	m.set_shader_parameter("many_brook", mini(seg.size(), 128))
	a.resize(12); turns.resize(12); seg.resize(128); broad.resize(128)
	m.set_shader_parameter("pots", a)
	m.set_shader_parameter("turns", turns)
	m.set_shader_parameter("brook", seg)
	m.set_shader_parameter("breadth", broad)

## The edge of a pot at an angle, and `in_` metres inside it.
static func _edge(p: Dictionary, a: float, in_: float) -> Vector2:
	var r: float = p.r * (1 + .1 * sin(2 * a + .6) + .05 * sin(3 * a)) - in_
	var u := cos(a) * r * p.long as float
	var v := sin(a) * r
	return Vector2(p.x + u * p.c - v * p.s, p.z + u * p.s + v * p.c)

func _pot(p: Dictionary, wall: Material, sand: Material) -> void:
	var n := clampi(int(p.r * p.long * 14), 36, 120)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round_ := 0.0
	const LEAN := .16 # how far its foot stands in from its top
	for i in n:
		var c: Array[Vector2] = []
		var foot: Array[Vector2] = []
		var h: Array[float] = []
		for k in 2:
			var a := (i + k) * TAU / n
			c.append(_edge(p, a, -.03))
			foot.append(_edge(p, a, LEAN))
			h.append(Course._mesh(c[k].x, c[k].y))
		var step := c[0].distance_to(c[1])
		var low: float = p.y + .10
		var out := Vector3(p.x - c[0].x, 0, p.z - c[0].y).normalized()
		for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var at: Vector2 = foot[v[0]] if v[1] else c[v[0]]
			st.set_normal((Vector3(p.x - c[v[0]].x, 0, p.z - c[v[0]].y).normalized() + Vector3(0, .12, 0)).normalized())
			st.set_uv(Vector2(round_ + step * v[0], (h[v[0]] - low) * v[1]))
			st.add_vertex(Vector3(at.x, low if v[1] else h[v[0]] + .012, at.y))
		round_ += step
	var o := world.put(st.commit(), wall)
	o.visibility_range_end = 700
	# the sand, in rings
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [0.0, .25, .5, .7, .85, .95, 1.0]
	var at := func(i: int, k: int) -> void:
		var a := i * TAU / n
		var e := _edge(p, a, 0.0)
		var q := Vector2(p.x, p.z).lerp(e, rings[k])
		var y := func(x: float, z: float) -> float: return p.y + .22 * Course.ss(-p.r * .75, 0, minf(0, Course._pot(p, x, z)))
		st.set_normal(Vector3(y.call(q.x - .1, q.y) - y.call(q.x + .1, q.y), .2, y.call(q.x, q.y - .1) - y.call(q.x, q.y + .1)).normalized())
		st.set_color(Color(clampf(-Course._pot(p, q.x, q.y) / 4, 0, 1), 0, 0))
		st.add_vertex(Vector3(q.x, y.call(q.x, q.y), q.y))
	for i in n:
		for k in rings.size() - 1:
			for v: Array in ([[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]] if k else [[i, 0], [i, 1], [i + 1, 1]]): at.call(v[0], v[1])
	world.put(st.commit(), sand, Vector3.ZERO, false)

func _stream(q: Dictionary, stone: Material) -> void:
	var n: int = q.pts.size()
	if q.wall: # it comes out from under the ground, through a block of stone
		var out: Vector2 = (q.pts[1] - q.pts[0]).normalized()
		var root := Node3D.new()
		var top: float = Course._mesh(q.pts[0].x, q.pts[0].y) + .45
		root.position = Vector3(q.pts[0].x, top, q.pts[0].y)
		root.rotation.y = atan2(out.x, out.y)
		add_child(root)
		var deep: float = q.half[0] + 1.0
		world._box(Vector3(q.half[0] * 2 + 1.4, 3.0, deep), Vector3(0, -1.5, -deep / 2), World.plain(Color("85806f")), root)
		var gap: float = top - q.y[0] - .75
		world._box(Vector3(q.half[0] * 1.3, gap + .6, .1), Vector3(0, -.75 - (gap + .6) / 2, .0), World.plain(Color("0b0c0a")), root)
	var way: Array[Vector2] = []
	for k in n: way.append((q.pts[mini(k + 1, n - 1)] - q.pts[maxi(k - 1, 0)]).normalized())
	var water := world.on_land("brook", {ripples = world.ripples, stones = world.tex("gravel"), deep = q.deep})
	waters.append(water)
	const PIECE := 24 # points to a mesh, so that only the ones in sight are drawn
	for from in range(0, n - 1, PIECE):
		var to := mini(from + PIECE, n - 1)
		var w := SurfaceTool.new()
		w.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(from, to):
			if k >= q.meets: continue
			if q.y[k] - q.y[k + 1] > FALL: _fall(w, q, way, k)
			else: for v: Array in [[0, -1.0], [1, -1.0], [1, 1.0], [0, -1.0], [1, 1.0], [0, 1.0]]: # the water
				var i: int = k + v[0]
				var side := way[i].orthogonal() * -1
				var p: Vector2 = q.pts[i] + side * v[1] * (q.half[i] + .06)
				var fall: float = (q.y[maxi(i - 2, 0)] - q.y[mini(i + 2, n - 1)]) / (Course.STEP * 4)
				w.set_normal(Vector3.UP)
				var froth := 0.0 # below a fall it is still white
				for o in 3: if i - o > 0 and q.y[i - o - 1] - q.y[i - o] > FALL: froth = maxf(froth, 1 - o * .4)
				w.set_color(Color(way[i].x * .5 + .5, way[i].y * .5 + .5, froth))
				w.set_uv(Vector2(q.s[i], v[1] * (q.half[i] + .06)))
				w.set_uv2(Vector2(q.pace * (.75 + clampf(fall * 14, 0, 2.2)), q.half[i]))
				w.add_vertex(Vector3(p.x, q.y[i], p.y))
			for side: float in [-1, 1]:
				if q.wall: _wall(s, q, way, k, side)
				else: _slope(s, q, way, k, side)
		world.put(w.commit(), water, Vector3.ZERO, false).layers = 2
		world.put(s.commit(), stone if q.wall else _grassy(), Vector3.ZERO, q.wall)

const FALL := .5 ## a drop this high from one point to the next is a little waterfall

## The water going over a fall: it bends over the edge, which is not quite straight, and drops.
func _fall(w: SurfaceTool, q: Dictionary, way: Array[Vector2], k: int) -> void:
	const DOWN := 9
	const OVER := 10
	var high: float = q.y[k] - q.y[k + 1]
	var at := func(i: int, j: int) -> Array:
		var t := float(i) / DOWN
		var v := float(j) / OVER * 2 - 1
		var side := way[k].lerp(way[k + 1], t).normalized().orthogonal() * -1
		var half: float = lerpf(q.half[k], q.half[k + 1], t) + .06
		var lip := .12 + .13 * sin(j * 2.1 + k) + .10 * sin(j * 4.7 + k * 1.3) # where it leaves the edge
		var gone := clampf((t - lip) / (.92 - lip), 0, 1)
		var p: Vector2 = q.pts[k].lerp(q.pts[k + 1], t) + side * v * half
		return [Vector3(p.x, q.y[k] - high * pow(gone, 1.7), p.y), Vector2(q.s[k] + Course.STEP * t + high * pow(gone, 1.7), v * half), t, gone]
	for i in DOWN:
		for j in OVER:
			for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p: Array = at.call(i + v[0], j + v[1])
				w.set_normal(Vector3.UP)
				w.set_color(Color(way[k].x * .5 + .5, way[k].y * .5 + .5, smoothstep(.7, 1.0, p[2]), 1 - smoothstep(0.0, .22, p[3])))
				w.set_uv(p[1])
				w.set_uv2(Vector2(q.pace * 2.6, q.half[k]))
				w.add_vertex(p[0])

## One stretch of an upright side: a coping stone along its top, and the face down into the water.
func _wall(s: SurfaceTool, q: Dictionary, way: Array[Vector2], k: int, side: float) -> void:
	var c: Array[Vector3] = []
	var over: Array[float] = []
	const CUTS := 2
	for e in CUTS: # so that its top follows the ground
		var line: Array = []
		for t: float in [float(e) / CUTS, float(e + 1) / CUTS]:
			var out := (way[k].lerp(way[k + 1], t).orthogonal() * -side).normalized()
			var mid: Vector2 = q.pts[k].lerp(q.pts[k + 1], t)
			var half: float = lerpf(q.half[k], q.half[k + 1], t)
			var y: float = lerpf(q.y[k], q.y[k + 1], t)
			var rim := mid + out * (half + .04)
			var top := Course._mesh(rim.x, rim.y) + .03
			var back := mid + out * (half + .34)
			line.append([Vector3(rim.x, top, rim.y), Vector3(rim.x, y - q.deep, rim.y), Vector3(back.x, maxf(Course._mesh(back.x, back.y) + .015, top - .1), back.y), Vector3(back.x, Course._mesh(back.x, back.y) - .1, back.y), lerpf(q.s[k], q.s[k + 1], t), Vector3(-out.x, 0, -out.y), y])
		for face: Array in [[0, 1, 0.0, line[0][5]], [2, 0, .10, Vector3.UP], [3, 2, .3, -line[0][5]]]:
			for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var l: Array = line[v[0]]
				var p: Vector3 = l[face[v[1]]]
				s.set_normal(face[3])
				var down: float = l[0].y - p.y if face[0] == 0 else .3 * v[1] + face[2] + 5.0
				s.set_uv(Vector2(l[4] + 300 * maxf(side, 0), down))
				s.set_uv2(Vector2(p.y - l[6], 0))
				s.add_vertex(p)

## One stretch of a grassy side, sloping down into the water.
func _slope(s: SurfaceTool, q: Dictionary, way: Array[Vector2], k: int, side: float) -> void:
	var wide: float = q.bank * Course.SIDE + .5
	var at := func(i: int, e: int) -> Vector3:
		var in_ := wide * e / 5 - .08 if e >= 0 else -.45 # a hem under the turf, so that no gap shows between them
		var out := way[i].orthogonal() * -side
		var p: Vector2 = q.pts[i] + out * (q.half[i] - in_)
		var edge: Vector2 = q.pts[i] + out * q.half[i]
		var y: float = Course._mesh(p.x, p.y) - (.01 if e == 0 else .10) if e <= 0 else Course._floor([-1, q, q.y[i], "stream", 0.0], -in_) + (Course._mesh(edge.x, edge.y) - q.y[i] - q.bank) * (1 - Course.ss(0, Course.STEEP if q.step else wide, in_))
		if q.step and e > 0 and e < 5: # rough rock, standing out here and there
			var much: float = minf(.42, q.over[i] * .3)
			var bulge := much * (sin(q.s[i] * 1.9 + e * 2.3 + side) * .5 + sin(q.s[i] * .83 + e * 1.1) * .5 + .35)
			p -= out * bulge
			y += bulge * .5
		return Vector3(p.x, y, p.y)
	var n: int = q.pts.size() - 1
	var to: Vector2 = way[k].orthogonal() * side
	var open_ := Vector3(to.x, .8, to.y) # over the water, and up
	var normal := func(i: int, e: int) -> Vector3: # as the bank really lies, so that the light falls on it as on the ground
		e = maxi(e, 0)
		var up: Vector3 = (at.call(mini(i + 1, n), e) - at.call(maxi(i - 1, 0), e)).cross(at.call(i, mini(e + 1, 5)) - at.call(i, maxi(e - 1, 0)))
		return (up if up.dot(open_) > 0 else -up).normalized()
	for e in range(-1, 5):
		for three: Array in [[[0, 0], [1, 0], [1, 1]], [[0, 0], [1, 1], [0, 1]]]:
			var p: Array = three.map(func(v: Array) -> Vector3: return at.call(k + v[0], e + v[1]))
			if (p[2] - p[0]).cross(p[1] - p[0]).dot(open_) < 0: three.reverse() # the lit side is the upper one
			for v: Array in three:
				s.set_normal(normal.call(k + v[0], e + v[1]))
				s.set_color(Color(0, clampf(q.over[k + v[0]] / 1.5, 0, 1), 0))
				s.add_vertex(at.call(k + v[0], e + v[1]))

## A small old bridge of rough stone: a hump over a single arch, with low walls.
func bridge(q: Dictionary) -> void:
	const N := 48
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := .5 # where the water is
	var least := 1e9
	for i in N + 1:
		var p: Vector2 = q.a.lerp(q.b, float(i) / N)
		if Course.d_stream(p.x, p.y) < least: least = Course.d_stream(p.x, p.y); mid = float(i) / N
	var at: Vector2 = q.a.lerp(q.b, mid)
	var water: float = Course._stream(at.x, at.y)[2]
	var span: float = -least + .35 # half the arch
	var n: Vector2 = q.dir.orthogonal()
	var up := func(t: float) -> float: return Course.over(q, t)
	var under := func(t: float) -> float: # the arch, or the foot of the wall
		var off: float = (t - mid) * q.long / span
		if absf(off) >= 1: return water - .8
		return maxf(water - .8, water - .15 + (up.call(mid) - .42 - water + .15) * sqrt(1 - off * off))
	var quad := func(p: Array, normal: Vector3, uv: Array) -> void:
		s.set_normal(normal)
		for i: int in [0, 1, 2, 0, 2, 3]:
			s.set_uv(uv[i]); s.set_uv2(Vector2(p[i].y - water, 0)); s.add_vertex(p[i])
	var spot := func(t: float, side: float, y: float) -> Vector3:
		var p: Vector2 = q.a.lerp(q.b, t) + n * side
		return Vector3(p.x, y, p.y)
	var wide: float = q.wide
	const THICK := .32
	var out3 := Vector3(n.x, 0, n.y)
	for i in N + 4:
		var t0 := float(i - 2) / N
		var t1 := float(i - 1) / N
		var x0: float = t0 * q.long
		var x1: float = t1 * q.long
		var y0: float = up.call(clampf(t0, 0, 1))
		var y1: float = up.call(clampf(t1, 0, 1))
		for side: float in [-1, 1]:
			var w0: float = y0 + q.wall * (.55 + .45 * Course.ss(-.04, .12, minf(t0, 1 - t0)))
			var w1: float = y1 + q.wall * (.55 + .45 * Course.ss(-.04, .12, minf(t1, 1 - t1)))
			quad.call([spot.call(t0, side * wide, w0), spot.call(t1, side * wide, w1), spot.call(t1, side * wide, y1 - .1), spot.call(t0, side * wide, y0 - .1)], -out3 * side, [Vector2(x0, .2), Vector2(x1, .2), Vector2(x1, .2 + w1 - y1), Vector2(x0, .2 + w0 - y0)])
			quad.call([spot.call(t0, side * wide, w0), spot.call(t1, side * wide, w1), spot.call(t1, side * (wide + THICK), w1), spot.call(t0, side * (wide + THICK), w0)], Vector3.UP, [Vector2(x0, 5.3), Vector2(x1, 5.3), Vector2(x1, 5.3 + THICK), Vector2(x0, 5.3 + THICK)])
			quad.call([spot.call(t0, side * (wide + THICK), w0), spot.call(t1, side * (wide + THICK), w1), spot.call(t1, side * (wide + THICK), under.call(t1)), spot.call(t0, side * (wide + THICK), under.call(t0))], out3 * side, [Vector2(x0, up.call(.5) - w0), Vector2(x1, up.call(.5) - w1), Vector2(x1, up.call(.5) - under.call(t1)), Vector2(x0, up.call(.5) - under.call(t0))])
		quad.call([spot.call(t0, -wide, y0), spot.call(t1, -wide, y1), spot.call(t1, wide, y1), spot.call(t0, wide, y0)], Vector3.UP, [Vector2(0, x0 + 9), Vector2(0, x1 + 9), Vector2(wide * 2, x1 + 9), Vector2(wide * 2, x0 + 9)])
		if absf((t0 + t1) / 2 - mid) * q.long < span + .2:
			quad.call([spot.call(t0, -wide - THICK, under.call(t0)), spot.call(t1, -wide - THICK, under.call(t1)), spot.call(t1, wide + THICK, under.call(t1)), spot.call(t0, wide + THICK, under.call(t0))], Vector3.DOWN, [Vector2(0, x0), Vector2(0, x1), Vector2(4, x1), Vector2(4, x0)])
	world.put(s.commit(), world.on_land("wall", {stone = 1.0}))

var _bank: ShaderMaterial
func _grassy() -> ShaderMaterial:
	if not _bank:
		_bank = world.turf("ground_bank")
		world._cups.append(_bank)
	return _bank
