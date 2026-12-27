class_name Bays extends Node3D
## What stands on the driving range: the mats with their baskets, the boards with the yards, flags without a green, and the balls lying about.
const MAT := Vector2(1.3, .75) ## half its size
const LIFT := .018 ## how high a mat lies on the grass
const LYING := 260 ## balls that are there when you come
const BOARDS := [3.0, -12.0, 14.0, 8.0, -26.0, -6.0] ## how far to the side of the middle the boards for 50, 100 ... yards stand, clear of the greens and the sand
const YOURS := 140 ## and the last ones you hit

var _balls: MultiMesh
var _next := 0

func _init(world: World) -> void:
	var rubber := World.plain(Color("1b1e1c"), .9)
	var turf := World.plain(Color("2b5a33"), .95)
	var line := World.plain(Color("e8e6da"), .8)
	var wood := World.plain(Color("4a3826"), .95)
	var wire := World.plain(Color("23302a"), .5, .4)
	var ball := SphereMesh.new()
	ball.radius = Ball.RADIUS
	ball.height = Ball.RADIUS * 2
	ball.radial_segments = 10
	ball.rings = 5
	var white := World.plain(Color("f0efe6"), .4)
	var bucket := CylinderMesh.new()
	bucket.top_radius = .15
	bucket.bottom_radius = .12
	bucket.height = .2
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var heap: Array[Transform3D] = []
	for m in Course.mats:
		var at := Vector3(m.x, Course.ground(m.x, m.y), m.y) # which is the top of the mat
		_box(world, Vector3(MAT.x * 2 + .12, .10, MAT.y * 2 + .12), at + Vector3(0, -.054, 0), rubber)
		_box(world, Vector3(MAT.x * 2, .10, MAT.y * 2), at + Vector3(0, -.05, 0), turf)
		for x: float in [-1, 1]: _box(world, Vector3(.035, .10, MAT.y * 2 - .2), at + Vector3(x * (MAT.x - .12), -.0485, 0), line)
		var side := at + Vector3(2.0, -LIFT, 0)
		for z: float in [-.8, .8]: _box(world, Vector3(.08, .62, .08), side + Vector3(0, .31, z), wood)
		_box(world, Vector3(.045, .16, 1.7), side + Vector3(0, .50, 0), wood)
		var b := MeshInstance3D.new()
		b.mesh = bucket
		b.material_override = wire
		b.position = at + Vector3(1.66, .10 - LIFT, -.35)
		add_child(b)
		for i in 26: # heaped up in the basket
			var r := .115 * sqrt(rng.randf())
			var p := Vector2.from_angle(rng.randf() * TAU) * r
			heap.append(Transform3D(Basis.IDENTITY, b.position + Vector3(p.x, .10 + .05 * (1 - r / .125), p.y)))
	var full := MultiMesh.new()
	full.transform_format = MultiMesh.TRANSFORM_3D
	full.mesh = ball
	full.instance_count = heap.size()
	for i in heap.size(): full.set_instance_transform(i, heap[i])
	_show(full, white)
	# balls all over the field, most of them round the greens
	_balls = MultiMesh.new()
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.mesh = ball
	_balls.instance_count = LYING + YOURS
	_balls.visible_instance_count = LYING
	var n := 0
	while n < LYING:
		var h: Dictionary = Course.holes[rng.randi() % Course.holes.size()]
		var x := rng.randfn(h.gx, 13)
		var z := rng.randfn(h.gz, 15)
		if Course.d_fair(x, z) > 4 or Course.is_wet(x, z) or z > 286 or Course.hyp(x - h.pin.x, z - h.pin.y) < .4: continue
		_balls.set_instance_transform(n, _at(x, z))
		n += 1
	_show(_balls, white)
	# how far it is. The boards stand near the middle, so that the yards are right from every mat, and low, so that the greens show over them
	var green := World.plain(Color("26382c"), .7)
	for i in BOARDS.size():
		var far := (i + 1) * 50 / Course.YD
		var x: float = BOARDS[i]
		var z: float = Course.mats[0].y - sqrt(far * far - x * x)
		var big := .42 + .17 * i # further off they are larger, to be read from the mats
		var p := Vector3(x, Course.ground(x, z), z)
		for e: float in [-1.4, 1.4]: _box(world, Vector3(.14, 1.4, .14) * big, p + Vector3(e, .1, 0) * big, wood) # up to the board and no further, or they cover the figures
		_box(world, Vector3(4.2, 2.3, .08) * big, p + Vector3(0, 1.95, 0) * big, green)
		var l := Label3D.new()
		l.text = str((i + 1) * 50)
		l.font = Hud.font(700)
		l.font_size = 200
		l.pixel_size = .0098 * big
		l.outline_size = 0
		l.modulate = Color("f4f1e8")
		l.double_sided = false
		l.position = p + Vector3(0, 1.95, .05 / big + .01) * big
		add_child(l)
	var pole := CylinderMesh.new()
	pole.top_radius = .016
	pole.bottom_radius = .018
	pole.height = 3.4
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(.95, .6)
	cloth.center_offset = Vector3(.475, 0, 0)
	cloth.subdivide_width = 14
	var dyes: Array[ShaderMaterial] = []
	for c: Vector3 in [Vector3(.78, .56, .03), Vector3(.05, .20, .55), Vector3(.72, .72, .68)]: dyes.append(World.shader_mat("flag", {cloth = c}))
	for i in Course.marks.size():
		var q := Course.marks[i]
		var y := Course.ground(q.x, q.y)
		world.put(pole, line, Vector3(q.x, y + 1.6, q.y))
		world.flags.append(world.put(cloth, dyes[i % 3], Vector3(q.x, y + 3.0, q.y)))

func _box(world: World, size: Vector3, at: Vector3, mat: Material) -> void:
	world._box(size, at, mat, self)

func _show(m: MultiMesh, mat: Material) -> void:
	var o := MultiMeshInstance3D.new()
	o.multimesh = m
	o.material_override = mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-200, -20, -150), Vector3(400, 80, 480))
	add_child(o)

func _at(x: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, Course.ground(x, z) + Ball.RADIUS * (.4 if Course.d_green(x, z) > 0 else .9), z))

## Leaves a ball you hit where it came to rest.
func leave(x: float, z: float) -> void:
	_balls.set_instance_transform(LYING + _next % YOURS, _at(x, z))
	_next += 1
	_balls.visible_instance_count = LYING + mini(_next, YOURS)
