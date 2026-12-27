extends Node
## Makes the palms: a trunk with a lean and a crown of fronds, each folded along its stem and hanging by its own weight.
## Run: godot --headless tools/palm.tscn   Writes assets/meshes/palm_<n>_wood.res and _leaf.res, and the tree ferns, fern_<n>_leaf.res.
var r := RandomNumberGenerator.new()

func _ready() -> void:
	for n in 3:
		r.seed = 70 + n
		var high: float = [9.6, 8.7, 9.2][n]
		var lean: Vector2 = Vector2.from_angle(r.randf() * TAU) * [.5, 1.0, .25][n]
		var line: PackedVector3Array = []
		for i in 9:
			var k := i / 8.0
			line.append(Vector3(lean.x * k * k, -.4 + (high + .4) * k, lean.y * k * k))
		_save(_trunk(line), "palm_%d_wood" % n)
		_save(_crown(line[-1]), "palm_%d_leaf" % n)
	for n in 3: # tree ferns, which stand low and hide their stems
		r.seed = 90 + n
		_save(_crown(Vector3(0, [.35, .8, 1.5][n], 0), 15, 4, [.62, .72, .80][n], .62), "fern_%d_leaf" % n)
	get_tree().quit()

func _save(st: SurfaceTool, name: String) -> void:
	st.index()
	var m := st.commit()
	print(name, " ", m.surface_get_array_index_len(0) / 3, " triangles")
	ResourceSaver.save(m, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)

func _trunk(line: PackedVector3Array) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(.50, .48, .46))
	const SIDES := 9
	var at := func(i: int, s: int) -> void:
		var k := i / float(line.size() - 1)
		var fat := .165 - .035 * k + .13 * exp(-k * 14) + (.05 if i == line.size() - 1 else 0.0)
		var a := s * TAU / SIDES
		var n := Vector3(cos(a), 0, sin(a))
		st.set_normal(n)
		st.set_uv(Vector2(float(s) / SIDES, -line[i].y * .42))
		st.add_vertex(line[i] + n * fat)
	for i in line.size() - 1:
		for s in SIDES:
			for q: Array in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i, s + 1]]: at.call(q[0], q[1])
	return st

func _crown(top: Vector3, MANY := 30, JOINTS := 6, size := 1.0, wide := .52) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in MANY:
		var k := (f + .5) / MANY # the youngest stand up, the oldest hang down
		var a := f * 2.39996 + r.randf_range(-.2, .2)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var tilt := lerpf(1.25, -.55, pow(k, .85)) + r.randf_range(-.1, .1)
		var long := r.randf_range(2.3, 2.9) * (.8 if k < .15 else 1.0) * size
		var p := top + out * .10 + Vector3.UP * (.12 - .25 * k)
		var pts: Array = []
		for i in JOINTS + 1:
			var t := i / float(JOINTS)
			var way := out * cos(tilt) + Vector3.UP * sin(tilt)
			var up := Vector3.UP * cos(tilt) - out * sin(tilt)
			pts.append([p, side * wide - up * wide * .42, up, t])
			p += way * long / JOINTS
			tilt -= (.30 + .12 * t) * (1.0 if k < .7 else .55)
			tilt = maxf(tilt, -1.45)
		for i in JOINTS:
			for e: float in [-1, 1]:
				for q: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
					var j: Array = pts[q[0]]
					var off: Vector3 = Vector3(j[1]) if e > 0 else Vector3(j[1]) - 2 * side * wide
					st.set_uv(Vector2(.5 + .5 * e * q[1], 1 - j[3]))
					st.set_normal((Vector3(j[2]) + out * .5 + Vector3.UP * .5 + side * e * .3 * q[1]).normalized())
					st.add_vertex(j[0] + off * q[1])
	return st
