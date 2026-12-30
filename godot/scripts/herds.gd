class_name Herds extends Node3D
## Elephants, giraffes, zebras and hippos, each herd in a place of its own (Course.about.herds): kind, x, z, how far they wander, how many.
## Like the animals of Wild they are only there to be looked at: a ball goes past them, and every player in a group sees their own.

## speed: metres a second. stride: metres. neck: its root, height and how far ahead. bend: how far the head goes down. shy: how near you can come. room: how far they keep from trees. long: from the fore to the hind legs
const KINDS := {
	"elephant": {n = 0, speed = 1.0, stride = 2.7, neck = Vector2(2.5, 1.2), bend = .16, shy = 16.0, room = 2.6, long = 2.1},
	"giraffe": {n = 1, speed = 1.15, stride = 3.3, neck = Vector2(2.8, .8), bend = .45, shy = 24.0, room = 2.0, long = 1.5},
	"zebra": {n = 2, speed = .85, stride = 1.55, neck = Vector2(1.05, .5), bend = 1.45, shy = 22.0, room = 1.5, long = 1.0},
	"hippo": {n = 3, speed = .22, stride = 1.4, neck = Vector2(1.0, 1.1), bend = .20, shy = 12.0, room = 0.0, long = 1.8},
	"sheep": {n = 4, speed = .55, stride = .75, neck = Vector2(.74, .34), bend = 1.25, shy = 9.0, room = .8, long = .6}}

class Beast:
	var kind := {}
	var body: MeshInstance3D
	var home := Vector3.ZERO ## x, z and how far it may go
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var yaw := 0.0
	var size := 1.0
	var left := 0.0 ## seconds it goes on standing there
	var walked := 0.0
	var going := 0.0
	var mood := 0.0
	var down := 0.0 ## what its mood is on its way to
	var hurry := 1.0
	var deep := 0.0 ## a hippo: how far it is under

var all: Array[Beast] = []
var _turn := 0

func _init(world: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var made := {}
	for h: Array in Course.about.herds:
		var kind: Dictionary = KINDS[h[0]]
		if not made.has(h[0]):
			made[h[0]] = [World._plain_far(load("res://assets/meshes/beast_%s.res" % h[0])), world.on_land("beast", {kind = kind.n, stride = kind.stride, bend = kind.bend, pivot = Vector3(0, kind.neck.x, -kind.neck.y)})]
		for i: int in h[4]:
			var b := Beast.new()
			b.kind = kind
			b.home = Vector3(h[1], h[2], h[3])
			b.size = rng.randf_range(.88, 1.08) if i % 4 != 3 or kind.n == 3 else rng.randf_range(.50, .62) # some of them young
			b.at = Vector2.INF
			for k in 300:
				var p := Vector2(h[1], h[2]) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(h[3])
				if fits(b, p) and not all.any(func(o: Beast) -> bool: return o.at.distance_to(p) < 3.0 + o.kind.long): b.at = p; break
			if b.at == Vector2.INF: continue
			b.goal = b.at
			b.yaw = rng.randf() * TAU
			b.left = rng.randf_range(0, 30)
			b.down = rng.randf()
			b.body = world.put(made[h[0]][0], made[h[0]][1])
			b.body.reparent(self) if b.body.is_inside_tree() and is_inside_tree() else b.body.get_parent().remove_child(b.body)
			if not b.body.get_parent(): add_child(b.body)
			b.body.visibility_range_end = 1100
			b.body.set_instance_shader_parameter("own_time", rng.randf() * 60)
			all.append(b)
			_pose(b)

## Whether this one can stand here.
static func fits(b: Beast, p: Vector2, more := 0.0) -> bool:
	if p.x < Course.X0 + 8 or p.x > Course.X1 - 8 or p.y < Course.Z0 + 8 or p.y > Course.Z1 - 8: return false
	if b.kind.n == 3: return Course.is_wet(p.x, p.y) and Course.height(p.x, p.y) < Course.WATER - .9
	if Course.d_fair(p.x, p.y) < 17 or Course.d_green(p.x, p.y) < 20 or Course.d_tee(p.x, p.y) < 14 or Course.d_lake(p.x, p.y) < 3 or Course.d_path(p.x, p.y) < 3.5 or Course.d_house(p.x, p.y) < 9 or Course.d_bunker(p.x, p.y) < 5: return false
	if Course.slope(p.x, p.y).length() > .30: return false
	return not Course.trees_near(p.x, p.y).any(func(t: Dictionary) -> bool: return Vector2(t.x, t.z).distance_to(p) < t.tr + b.kind.room * b.size + more)

static func clear(b: Beast, to: Vector2) -> bool:
	var n := int(b.at.distance_to(to) / .6) + 1
	for i in range(1, n + 1): if not fits(b, b.at.lerp(to, float(i) / n), .08): return false # a little more, for what lies between two looks
	return true

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var eye := Vector2(cam.global_position.x, cam.global_position.z)
	_turn += 1
	for i in all.size():
		var b := all[i]
		var far := b.at.distance_to(eye)
		if far > 1150: continue
		var often := 1 if far < 250 else 4
		if (_turn + i) % often: continue
		_live(b, minf(dt * often, .2), eye, far)

func _live(b: Beast, dt: float, eye: Vector2, far: float) -> void:
	var k := b.kind
	var near: bool = far < k.shy
	if b.goal == b.at or near and b.hurry == 1.0:
		b.left -= dt
		if b.left < 0 or near and (_turn + int(b.yaw * 50)) % 12 == 0:
			b.left = .2 # two tries a turn: looking along a way costs
			for n in 2:
				var way := Vector2.from_angle(randf() * TAU) if not near else (b.at - eye).normalized().rotated(randf_range(-1.1, 1.1))
				var p := b.at + way * randf_range(5, 26)
				if p.distance_to(Vector2(b.home.x, b.home.y)) > b.home.z * (1.0 if not near else 1.6) or all.any(func(o: Beast) -> bool: return o != b and o.goal.distance_to(p) < 2.5 + o.kind.long) or not clear(b, p): continue
				b.goal = p; b.hurry = 1.0 if not near else 2.0
				b.left = randf_range(8, 40)
				b.down = randf() if randf() < .7 else 0.0
				break
	var to := b.goal - b.at
	var step := 0.0
	if to.length() > .05:
		var want := atan2(-to.x, -to.y) # ahead is -z
		var turn := wrapf(want - b.yaw, -PI, PI)
		b.yaw += clampf(turn, -dt * .8 * b.hurry, dt * .8 * b.hurry)
		if absf(turn) < .5:
			step = minf(k.speed * b.hurry * b.size * dt, to.length())
			var next := b.at + to.normalized() * step
			if all.any(func(o: Beast) -> bool: return o != b and absf(o.at.x - next.x) < 6 and o.at.distance_to(next) < (o.kind.long * o.size + k.long * b.size) * .62 + .5 and o.at.distance_to(next) < o.at.distance_to(b.at)): # someone is in the way
				step = 0; b.goal = b.at; b.left = randf_range(1, 5)
			else: b.at = next
	else: b.goal = b.at; b.hurry = 1.0
	b.going = move_toward(b.going, 1.0 if step else 0.0, dt * 1.6)
	b.walked += step / b.size
	b.mood = lerpf(b.mood, b.down if not step else 0.0, 1 - exp(-dt * 1.3))
	if k.n == 3: b.deep = lerpf(b.deep, .22 if b.down > .72 else 0.0, 1 - exp(-dt * .5))
	_pose(b)

func _pose(b: Beast) -> void:
	var on := Vector2(-sin(b.yaw), -cos(b.yaw)) * float(b.kind.long) / 2 * b.size
	var y := Course.WATER - (1.12 + b.deep) * b.size
	var tilt := 0.0
	if b.kind.n != 3:
		var f := Course.ground(b.at.x + on.x, b.at.y + on.y)
		var h := Course.ground(b.at.x - on.x, b.at.y - on.y)
		y = (f + h) / 2 - .03
		tilt = atan2(f - h, b.kind.long * b.size) * .8
	b.body.transform = Transform3D(Basis.from_euler(Vector3(tilt, b.yaw, 0)).scaled_local(Vector3.ONE * b.size), Vector3(b.at.x, y, b.at.y))
	b.body.set_instance_shader_parameter("walked", b.walked)
	b.body.set_instance_shader_parameter("going", b.going if b.kind.n != 3 else 0.0)
	b.body.set_instance_shader_parameter("mood", b.mood)
