extends Node
## Makes the cacti: saguaros, a ribbed column with arms that turn up, and prickly pears, a heap of flat pads.
## Run: godot --headless tools/cactus.tscn   Writes assets/meshes/saguaro_<n>_wood.res and pear_<n>_wood.res.
var r := RandomNumberGenerator.new()
const RIBS := 14

func _ready() -> void:
	for n in 4:
		r.seed = 30 + n
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color(0, 0, 0))
		var high: float = [6.8, 5.6, 7.4, 4.4][n]
		_column(st, [Vector3(0, -.4, 0), Vector3(0, high * .3, 0), Vector3(.05, high * .7, .03), Vector3(.08, high, .05)], .24, .30)
		var turn := r.randf() * TAU
		for i: int in [2, 3, 5, 0][n]:
			turn += TAU * .38 + r.randf_range(-.3, .3)
			var out := Vector3(cos(turn), 0, sin(turn))
			var from := high * r.randf_range(.34, .58)
			var far := r.randf_range(.62, .90)
			var up := r.randf_range(.9, high * .92 - from)
			_column(st, [Vector3(0, from, 0), out * far * .55 + Vector3.UP * (from - .02), out * far * .93 + Vector3.UP * (from + .16), out * far + Vector3.UP * (from + .55), out * far * 1.02 + Vector3.UP * (from + up)], .15, .19)
		_save(st, "saguaro_%d_wood" % n)
	for n in 3:
		r.seed = 60 + n
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color(1, 0, 0))
		for i: int in [5, 7, 4][n]:
			var a := i * 2.4 + r.randf()
			var at := Vector3(cos(a), 0, sin(a)) * r.randf_range(.05, .42) + Vector3.DOWN * .06
			_pads(st, at, Basis.from_euler(Vector3(r.randf_range(-.35, .35), r.randf() * TAU, r.randf_range(-.35, .35))), 3)
		_save(st, "pear_%d_wood" % n)
	get_tree().quit()

func _save(st: SurfaceTool, name: String) -> void:
	st.index()
	var m := st.commit()
	print(name, " ", m.surface_get_array_index_len(0) / 3, " triangles")
	ResourceSaver.save(m, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)

## A ribbed stem along these points, rounded off at its top. thin, thick: its radius at the ends and in the middle.
func _column(st: SurfaceTool, by: Array, thin: float, thick: float) -> void:
	var c := Curve3D.new()
	for k in by.size():
		var way: Vector3 = (by[mini(k + 1, by.size() - 1)] - by[maxi(k - 1, 0)]) * .22
		c.add_point(by[k], -way, way)
	var long := c.get_baked_length()
	var rows := []
	var many := maxi(5, int(long / .55))
	for i in many + 1: rows.append([(long - thin) * i / many, 1.0])
	for q: Array in [[.55, .84], [.86, .5], [1.0, .02]]: rows.append([long - thin + thin * q[0], q[1]])
	const SIDES := 14
	var rings := []
	var side := Vector3.RIGHT
	for q: Array in rows:
		var p := c.sample_baked(q[0])
		var way := (c.sample_baked(minf(q[0] + .05, long)) - c.sample_baked(maxf(q[0] - .05, 0))).normalized()
		side = (side - way * side.dot(way)).normalized()
		if side.length() < .5: side = way.cross(Vector3.FORWARD).normalized()
		rings.append([p, side, way.cross(side), lerpf(thin, thick, sin(PI * clampf(q[0] / long, 0, 1))) * q[1], q[0], way * (1 - q[1])])
	for i in rings.size() - 1:
		for s in SIDES:
			for e: Array in [[i, s], [i + 1, s + 1], [i + 1, s], [i, s], [i, s + 1], [i + 1, s + 1]]:
				var g: Array = rings[e[0]]
				var a: float = e[1] * TAU / SIDES
				var n: Vector3 = g[1] * cos(a) + g[2] * sin(a)
				st.set_normal((n + g[5] * 1.5).normalized())
				st.set_uv(Vector2(float(e[1]) / SIDES * RIBS, g[4] + (0.0 if thick > .2 else 2.0)))
				st.add_vertex(g[0] + n * g[3])

## A flat oval pad, with smaller ones growing out of its rim.
func _pads(st: SurfaceTool, at: Vector3, turn: Basis, left: int) -> void:
	var w := r.randf_range(.13, .17)
	var h := w * 1.35
	var mid := at + turn * Vector3(0, h * .92, 0)
	const N := 10
	for s: float in [-1, 1]:
		for i in N:
			for e: int in ([0, 1, 2] if s > 0 else [0, 2, 1]):
				var a := (i + (e - 1 if e else 0)) * TAU / N
				var p := Vector3(cos(a) * w, sin(a) * h, 0) if e else Vector3(0, 0, s * .035)
				st.set_normal(turn * Vector3(cos(a) * .5 if e else 0.0, sin(a) * .5 if e else 0.0, s).normalized())
				st.set_uv(Vector2(p.x, p.y) + Vector2.ONE * 3)
				st.add_vertex(mid + turn * p)
	if left: for i in r.randi_range(1, 2 if left > 1 else 1):
		var a := PI / 2 + r.randf_range(-1.0, 1.0)
		_pads(st, mid + turn * Vector3(cos(a) * w * .9, sin(a) * h * .9, 0), turn * Basis.from_euler(Vector3(r.randf_range(-.3, .3), r.randf_range(-.9, .9), a - PI / 2)), left - 1)
