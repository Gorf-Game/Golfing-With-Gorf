class_name Wild extends Node3D
## The animals: rabbits, squirrels and birds near you, ducks and fish in the lakes, a hawk or a flock overhead, and now and then some deer at the edge of the trees.
## They are only there to be looked at: a ball goes past them, and every player in a group sees their own. tools/wild.py models them.

## many: how many there may be. from, to: how far from you they turn up. keep: they are gone beyond this. shy: how near you can come. small: too far off to see one appear, even in front of you
const KINDS := {
	"rabbit": {many = 7, from = 14.0, to = 65.0, keep = 90.0, shy = 11.0, small = 55.0, each = [1, 3]},
	"squirrel": {many = 5, from = 12.0, to = 55.0, keep = 80.0, shy = 8.0, small = 45.0, each = [1, 2]},
	"robin": {many = 8, from = 14.0, to = 60.0, keep = 85.0, shy = 10.0, small = 45.0, each = [2, 4]},
	"crow": {many = 5, from = 25.0, to = 110.0, keep = 140.0, shy = 15.0, small = 80.0, each = [1, 3]},
	"duck": {many = 8, from = 10.0, to = 130.0, keep = 170.0, shy = 7.0, small = 90.0, each = [2, 5]},
	"deer": {many = 3, from = 70.0, to = 170.0, keep = 300.0, shy = 38.0, small = 150.0, each = [1, 3]}}
const DEER := .20 ## the chance of deer on a hole
const FISH := 6 ## how many swim where you can see them, near the bank
const SOON := .25 ## seconds between looks at who is missing

class Beast:
	var kind := ""
	var root: Node3D
	var forms: Array[Skeleton3D] = [] ## for a bird: on the ground, and with its wings out
	var rig: Skeleton3D
	var at := Vector3.ZERO
	var yaw := 0.0
	var want := 0.0 ## the way it is turning to
	var v := 0.0
	var state := ""
	var left := 0.0 ## seconds until it does something else
	var beat := 0.0 ## where it is in its stride
	var goal := Vector3.ZERO
	var tree := {}
	var trunk := Transform3D() ## the tree it climbs, and the middle and thickness of its trunk at each metre
	var rings := []
	var size := 1.0
	var mood := 0.0 ## 0 to 1: how low the head of a deer is, or how far a rabbit sits up
	var climb := 0.0
	var pace := 1.0
	var gone := false
	var waited := 0.0

var all: Array[Beast] = []
var fishes: Array[Dictionary] = []
var seen := {} ## how many of each have been about, for the tests
var few := false ## on low graphics
var _spare := {}
var _look := 0.0
var _hole := -1
var _deer_in := -1.0
var _over := 12.0
var _jump := 6.0
var _leap: Beast
var _leap_v := Vector3.ZERO
var _mat: StandardMaterial3D
var _was := Vector2.INF
var _fast := 0.0
var _world: World
var _sent := PackedVector4Array()

func _init(w: World) -> void:
	_world = w

func _ready() -> void:
	_mat = World.plain(Color.WHITE, .92)
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_sent.resize(FISH)
	for k: String in KINDS: # so that nothing has to be fetched while you play
		for i: int in KINDS[k].many: _give(_take(k))
	_give(_take("hawk")); _give(_take("fish"))

# ---------- who is about ----------
func _names(kind: String) -> Array:
	match kind:
		"squirrel": return ["squirrel_grey" if Course.about.season in ["spring", "south", "desert", "savanna"] else "squirrel"]
		"robin": return ["robin", "robin_fly"]
		"crow": return ["crow", "crow_fly"]
		"hawk": return ["hawk_fly"]
		"duck": return ["drake", "drake_fly"] if randf() < .5 else ["duck", "duck_fly"]
		"deer": return ["stag" if randf() < .34 else "deer"]
	return [kind]

func _take(kind: String) -> Beast:
	var list: Array = _spare.get_or_add(kind, [])
	var b: Beast
	if list: b = list.pop_at(randi() % list.size())
	else:
		b = Beast.new()
		b.kind = kind
		b.root = Node3D.new()
		add_child(b.root)
		for n: String in _names(kind):
			var s: Skeleton3D = load("res://assets/wild/%s.scn" % n).instantiate()
			(s.get_child(0) as MeshInstance3D).material_override = _mat
			b.root.add_child(s)
			b.forms.append(s)
	b.root.visible = true
	b.gone = false
	b.state = ""
	b.mood = 0
	b.climb = 0
	b.v = 0
	b.beat = randf() * TAU
	b.pace = randf_range(.9, 1.1)
	b.size = randf_range(.9, 1.1)
	b.waited = 0
	_wear(b, 0)
	return b

## Shows it with its wings in or out.
func _wear(b: Beast, form: int) -> void:
	for i in b.forms.size(): b.forms[i].visible = i == form
	b.rig = b.forms[form]

func _give(b: Beast) -> void:
	b.root.visible = false
	b.gone = true
	_spare.get_or_add(b.kind, []).append(b)

func count(kind: String) -> int:
	var n := 0
	for b in all: n += int(b.kind == kind and b.state != "off")
	return n

static func fits(kind: String, x: float, z: float) -> bool:
	if Course.is_out(x, z): return false
	if kind == "duck": return Course.is_wet(x, z) and not Course.cut_at(x, z) and Course.height(x, z) < Course.WATER - .45
	if Course.d_lake(x, z) < 6 or Course.d_bunker(x, z) < .6 or Course.d_house(x, z) < 3 or Course.d_green(x, z) < 2 or Course.d_tee(x, z) < 2: return false
	if Course.slope(x, z).length() > .32: return false
	for t: Dictionary in Course.trees_near(x, z): if Vector2(t.x - x, t.z - z).length() < t.tr + .5: return false
	var f := Course.d_fair(x, z)
	match kind:
		"rabbit": return f > 1 and f < 45
		"squirrel": return f > 6 and _tree_by(x, z, 7) != {}
		"deer": return f > 8 and f < 40
		"robin": return f > -30 and f < 30
	return f < 15

static func _tree_by(x: float, z: float, r: float) -> Dictionary:
	var best := {}
	for t: Dictionary in Course.trees_near(x, z):
		var d := Vector2(t.x - x, t.z - z).length()
		if d < r and t.k != 5 and t.k != 7 and not Course.SPECIES[t.k].cone:
			r = d
			best = t
	return best

## Finds a place for some of a kind and puts them there. Nothing appears where you would see it happen.
func bring(kind: String, cam: Camera3D, me: Vector2, tries := 10) -> int:
	var k: Dictionary = KINDS[kind]
	for i in tries:
		var p := me + Vector2.from_angle(randf() * TAU) * randf_range(k.from, k.to)
		if kind == "duck": # on a lake, wherever there is one
			if not Course.waters: return 0
			var l: Array = Course.waters[randi() % Course.waters.size()]
			p = Vector2(l[0], l[1]) + (Vector2(randf_range(-.7, .7) * l[2], randf_range(-.7, .7) * l[3])).rotated(l[4])
			var far := p.distance_to(me)
			if far < k.from or far > k.to: continue
		if not fits(kind, p.x, p.y) or _in_view(cam, p, k.small): continue
		var n := mini(randi_range(k.each[0], k.each[1]), int(k.many * (.5 if few else 1.0) + .5) - count(kind))
		var got := 0
		for j in n * 4:
			if got == n: break
			var q := p + Vector2.from_angle(randf() * TAU) * randf_range(.8, 5 if kind != "deer" else 9) * float(j > 0)
			if not fits(kind, q.x, q.y) or _in_view(cam, q, k.small): continue
			var b := _take(kind)
			b.at = Vector3(q.x, Course.WATER if kind == "duck" else Course.ground(q.x, q.y), q.y)
			b.yaw = randf() * TAU
			b.want = b.yaw
			_calm(b)
			b.left *= randf()
			all.append(b)
			got += 1
		seen[kind] = seen.get(kind, 0) + got
		return got
	return 0

func _in_view(cam: Camera3D, p: Vector2, small: float) -> bool:
	var at := Vector3(p.x, Course.ground(p.x, p.y) + .3, p.y)
	return cam.position.distance_to(at) < small and cam.is_position_in_frustum(at)

## What it does when nothing is the matter.
func _calm(b: Beast) -> void:
	b.v = 0
	var a := randf()
	match b.kind:
		"rabbit":
			b.state = "eat" if a < .5 else "look" if a < .65 else "go"
			b.left = randf_range(2, 6) if b.state == "eat" else randf_range(1.5, 3) if b.state == "look" else randf_range(.6, 1.8)
			b.v = 1.1 if b.state == "go" else 0.0
		"squirrel":
			b.state = "eat" if a < .45 else "look" if a < .55 else "go"
			b.left = randf_range(1.2, 4) if b.state != "go" else randf_range(.5, 1.4)
			b.v = 2.4 if b.state == "go" else 0.0
			if a > .94: _to_tree(b)
		"robin", "crow":
			b.state = "eat" if a < .4 else "look" if a < .6 else "go"
			b.left = randf_range(.8, 2.5) if b.state != "go" else randf_range(.5, 1.5)
			b.v = (.9 if b.kind == "robin" else .55) if b.state == "go" else 0.0
			if a > .96: scare(b, Vector2(b.at.x, b.at.z) + Vector2.from_angle(randf() * TAU)) # off somewhere else
		"duck":
			b.state = "dip" if a < .10 else "go"
			b.left = randf_range(2, 4) if b.state == "dip" else randf_range(3, 9)
			b.v = 0.0 if b.state == "dip" else randf_range(.12, .42)
		"deer":
			b.state = "eat" if a < .62 else "look" if a < .8 else "go"
			b.left = randf_range(5, 12) if b.state == "eat" else randf_range(2, 5)
			b.v = .85 if b.state == "go" else 0.0
	if b.state == "go": b.want = b.yaw + randf_range(-1.4, 1.4)

func _to_tree(b: Beast) -> void:
	b.tree = _tree_by(b.at.x, b.at.z, 8)
	if b.tree.is_empty(): return
	b.state = "tree"
	b.left = 6

## It has had a fright, and is off the other way.
func scare(b: Beast, from: Vector2) -> void:
	if b.state in ["run", "fly", "up", "off"]: return
	var away := (Vector2(b.at.x, b.at.z) - from).angle()
	b.want = -away - PI / 2 + randf_range(-.5, .5)
	b.left = randf_range(5, 7)
	match b.kind:
		"robin", "crow", "duck":
			b.state = "fly"
			b.left = 14
			b.yaw = b.want
			b.v = 2.5
			b.climb = randf_range(2.6, 3.6)
			_wear(b, 1)
			b.goal.x = randf_range(9, 11.5) # how fast it will fly
			var d := b.at.distance_to(_ear)
			if d < 45: Sfx.play("flutter", .26 * (1 - d / 48), {"robin": 1.25, "crow": .8, "duck": .9}[b.kind])
			if b.kind == "duck" and d < 60: _world.ring(Vector2(b.at.x, b.at.z), .55)
		"squirrel":
			b.state = "run"
			_to_tree(b)
			b.v = 4.6
		"rabbit":
			b.state = "run"
			b.v = 7.0
		"deer":
			b.state = "run"
			b.v = 9.5
			b.left = 12

var _ear := Vector3.ZERO

# ---------- every frame ----------
## me: where you stand. ball: where a moving ball is, or INF. hole: which one you are playing.
func tick(dt: float, cam: Camera3D, me: Vector2, ball: Vector3, hole: int, fx: Fx) -> void:
	_ear = cam.position
	if _was != Vector2.INF: _fast = lerpf(_fast, minf(me.distance_to(_was) / maxf(dt, 1e-4), 20), 1 - exp(-dt * 4))
	_was = me
	_missing(dt, cam, me, hole)
	for b in all:
		var p := Vector2(b.at.x, b.at.z)
		var far := p.distance_to(me)
		if b.state != "over":
			if KINDS.has(b.kind) and far > KINDS[b.kind].keep: b.gone = true; continue
			var shy: float = KINDS[b.kind].shy * (.6 + clampf(_fast / 7, 0, 1.5) * .7)
			if far < shy: scare(b, me)
			elif ball.is_finite() and Vector2(ball.x, ball.z).distance_to(p) < (12.0 if b.kind == "deer" else 5.0) and ball.y - b.at.y < 5: scare(b, Vector2(ball.x, ball.z))
		# those far off move in larger steps
		b.waited += dt
		var eye := b.at.distance_to(cam.position)
		if b.waited < (.0 if eye < 40 else .032 if eye < 90 else .05): continue
		_move(b, b.waited)
		_pose(b, eye)
		b.waited = 0
	for i in range(all.size() - 1, -1, -1):
		if all[i].gone: _give(all[i]); all.remove_at(i)
	_fish_leap(dt, cam, me, fx)
	_fish_swim(dt, me)

func _missing(dt: float, cam: Camera3D, me: Vector2, hole: int) -> void:
	if hole != _hole:
		_hole = hole
		_deer_in = randf_range(2, 25) if randf() < DEER else -1.0
	if _deer_in > 0:
		_deer_in -= dt
		if _deer_in <= 0 and bring("deer", cam, me, 60) == 0: _deer_in = 3
	_look -= dt
	if _look < 0:
		_look = SOON
		var k: String = ["rabbit", "squirrel", "robin", "crow", "duck"][randi() % 5]
		if count(k) < KINDS[k].many * (.5 if few else 1.0) * (1.0 if k in ["rabbit", "squirrel"] else .5): # the birds come a few at a time
			if randf() < {"rabbit": .5, "squirrel": .5, "robin": .25, "crow": .15, "duck": .6}[k] * (.6 if Course.bare else 1.0): bring(k, cam, me)
	_over -= dt
	if _over < 0:
		_over = randf_range(25, 55)
		if randf() < .35: _hawk(me)
		else: _flock(me)

## Some birds on their way somewhere, high over you.
func _flock(me: Vector2) -> void:
	var kind: String = "duck" if randf() < .5 else "crow"
	var way := randf() * TAU
	var go := Vector2(-sin(way), -cos(way))
	var start := me - go * 190 + go.orthogonal() * randf_range(-60, 60)
	var up := Course.ground(clampf(me.x, Course.X0, Course.X1), clampf(me.y, Course.Z0, Course.Z1)) + randf_range(26, 44)
	for i in (3 if few else randi_range(4, 7)):
		var b := _take(kind)
		_wear(b, 1)
		var side := (i + 1) / 2 * (1 if i % 2 else -1)
		var q := start - go * absf(side) * 2.6 + go.orthogonal() * side * 2.2
		if kind == "crow": q += Vector2(randf_range(-4, 4), randf_range(-4, 4))
		b.at = Vector3(q.x, up + randf_range(-.6, .6) * (4 if kind == "crow" else 1), q.y)
		b.yaw = way
		b.want = way
		b.state = "over"
		b.v = 11.5 if kind == "duck" else 8.5
		b.left = 400 / b.v
		all.append(b)
	seen.flock = seen.get("flock", 0) + 1

func _hawk(me: Vector2) -> void:
	var b := _take("hawk")
	b.state = "over"
	b.goal = Vector3(me.x + randf_range(-50, 50), Course.ground(me.x, me.y) + randf_range(28, 40), me.y + randf_range(-50, 50))
	b.left = randf_range(40, 70)
	b.v = 8
	b.climb = 1.0 if randf() < .5 else -1.0
	b.beat = 0
	b.yaw = randf() * TAU
	b.at = b.goal + Vector3(cos(b.yaw), 0, sin(b.yaw)) * 160
	all.append(b)
	seen.hawk = seen.get("hawk", 0) + 1

static func ahead(yaw: float) -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

func _move(b: Beast, dt: float) -> void:
	b.left -= dt
	if b.kind == "hawk":
		_soar(b, dt)
		return
	match b.state:
		"over":
			b.at += ahead(b.yaw) * b.v * dt
			b.beat += dt * (17 if b.kind == "duck" else 11) * b.pace
			if b.left < 0: b.gone = true
			return
		"fly":
			b.v = minf(b.v + dt * 7, b.goal.x)
			var low := b.at.y - Course.ground(clampf(b.at.x, Course.X0, Course.X1), clampf(b.at.z, Course.Z0, Course.Z1))
			b.climb = lerpf(b.climb, 2.4 if low < 18 else .3, 1 - exp(-dt))
			b.yaw += sin(b.left * .8 + b.pace * 40) * .35 * dt
			b.at += (ahead(b.yaw) * b.v + Vector3(0, b.climb, 0)) * dt
			b.beat += dt * {"robin": 44, "crow": 20, "duck": 34}[b.kind] * b.pace
			if b.left < 0: b.gone = true
			return
		"up": # up the trunk, round to the far side of it
			b.climb += 2.6 * dt
			b.beat += dt * 26
			var top: float = Course.SPECIES[b.tree.k].y0 * b.tree.s
			if b.climb > minf(top, (b.rings.size() - 1) * b.tree.s): b.gone = true
			return
		"tree":
			var to := Vector2(b.tree.x - b.at.x, b.tree.z - b.at.z)
			b.want = atan2(-to.x, -to.y)
			b.v = 4.6
			if to.length() < b.tree.tr + .22:
				b.state = "up"
				b.climb = .1
				_know_trunk(b)
				if b.rings.size() < 2: b.gone = true
				b.goal = Vector3(-to.x, 0, -to.y).normalized()
				return
	if b.left < 0:
		if b.state == "run" and b.at.distance_to(_ear) < 60 and b.kind != "squirrel": b.left = 2
		else: _calm(b)
	var turn := angle_difference(b.yaw, b.want)
	b.yaw += turn * (1 - exp(-dt * (9.0 if b.state in ["run", "tree"] else 1.2 if b.kind == "duck" else 4.0)))
	if b.v == 0: return
	var go := ahead(b.yaw) * b.v * dt
	var n := b.at + go
	var stuck := false
	if b.kind == "duck":
		stuck = not fits("duck", n.x + go.x / b.v / dt * .8, n.z + go.z / b.v / dt * .8)
		n.y = Course.WATER
	else:
		var look := ahead(b.yaw) * (1.0 if b.v < 3 else 2.5)
		stuck = Course.is_out(n.x + look.x, n.z + look.z) or Course.d_lake(n.x + look.x, n.z + look.z) < 4 or Course.is_wet(n.x + look.x, n.z + look.z) or Course.d_house(n.x + look.x, n.z + look.z) < 1
		if not stuck and b.state != "tree":
			for t: Dictionary in Course.trees_near(n.x + look.x * .5, n.z + look.z * .5):
				if Vector2(t.x - n.x - look.x * .5, t.z - n.z - look.z * .5).length() < t.tr + (.55 if b.kind == "deer" else .25): stuck = true
	if stuck:
		b.want = b.yaw + (1.3 if b.pace > 1 else -1.3)
		if b.kind == "duck": b.yaw += (.9 if b.pace > 1 else -.9) * dt; return
		b.yaw = lerp_angle(b.yaw, b.want, .3)
		return
	b.at = n
	if b.kind != "duck": b.at.y = Course.ground(n.x, n.z)
	var stride: float = {"rabbit": .40 if b.v < 3 else 1.15, "squirrel": .34, "robin": .16, "crow": .30, "duck": .5, "deer": 1.15 if b.v < 3 else 3.1}[b.kind]
	var was := b.beat
	b.beat += b.v * dt / stride * TAU
	if b.kind == "duck" and floori(was / TAU / 2) != floori(b.beat / TAU / 2) and b.at.distance_to(_ear) < 40: _world.ring(Vector2(b.at.x, b.at.z), .14)

func _soar(b: Beast, dt: float) -> void:
	b.beat += dt
	var out := Vector2(b.at.x - b.goal.x, b.at.z - b.goal.z)
	var r := 30.0 + 8 * sin(b.beat * .13)
	# round and round in rising air, and off again in the end
	var round := out.orthogonal().normalized() * -b.climb
	var go := (round - out.normalized() * clampf((out.length() - r) / 30, -1, 1)).normalized() if b.left > 0 else out.normalized()
	var was := b.yaw
	b.yaw = lerp_angle(b.yaw, atan2(-go.x, -go.y), 1 - exp(-dt * 1.2))
	b.mood = lerpf(b.mood, clampf(angle_difference(was, b.yaw) / maxf(dt, 1e-4) * 1.1, -.6, .6), 1 - exp(-dt * 2))
	b.at += ahead(b.yaw) * b.v * dt
	b.at.y = lerpf(b.at.y, b.goal.y + 3 * sin(b.beat * .21), 1 - exp(-dt * .5))
	if b.left < -22: b.gone = true

# ---------- how they hold themselves ----------
func _turn(b: Beast, bone: String, x: float, y := 0.0, z := 0.0) -> void:
	var i := b.rig.find_bone(bone)
	if i >= 0: b.rig.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x, y, z)))

func _pose(b: Beast, eye: float) -> void:
	var m: MeshInstance3D = b.rig.get_child(0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if eye < (90 if b.kind == "deer" else 35) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var basis := Basis(Vector3.UP, b.yaw)
	var at := b.at
	var s := sin(b.beat)
	var flying := b.state in ["fly", "over"]
	if flying: # wings
		var up := .75
		var glide := b.kind == "hawk"
		if glide:
			var flap := maxf(0, sin(b.beat * .55) - .93) / .07
			s = sin(b.beat * 13) * flap * .6 + .16
			up = 1
		elif b.kind == "crow": up = .6
		var tip := (sin(b.beat - 1.0) * .55 + .1) if not glide else .10 + s * .3
		for q: Array in [["_l", -1.0], ["_r", 1.0]]:
			_turn(b, "wing" + q[0], 0, 0, q[1] * (s * up + .08))
			_turn(b, "hand" + q[0], 0, 0, q[1] * tip * up)
		basis = basis * Basis(Vector3.RIGHT, clampf(b.climb / maxf(b.v, 4), -.3, .55) if not glide else 0.0) * Basis(Vector3.BACK, b.mood if glide else 0.0)
		at.y += -s * .02 if not glide else 0.0
	else:
		match b.kind:
			"rabbit": basis = _hop(b, basis, .07 if b.v < 3 else .20, .30 if b.v < 3 else .55); at.y += b.goal.y
			"squirrel": basis = _scurry(b, basis); at = _on_trunk(b, at)
			"deer": basis = _walk(b, basis); at.y += b.goal.y
			"duck":
				var tip := 0.0
				if b.state == "dip": tip = -1.25 * minf(1, minf(b.left, 1.0) * 1.6) # upside down after something on the bottom
				b.mood = lerpf(b.mood, tip, .12)
				basis = basis * Basis(Vector3.RIGHT, b.mood) * Basis(Vector3.BACK, .03 * sin(b.beat * .5 + b.pace * 9))
				at.y += .012 * sin(b.beat * .7) + b.mood * .05
				_turn(b, "head", .06 * s * float(b.v > 0), .5 * sin(b.left * .9) * float(b.v < .2))
				_turn(b, "tail", 0, .25 * sin(b.left * 11) * float(fmod(b.left, 3) < .5))
			_: # birds on the ground
				var hop := absf(s) if b.v > 0 else 0.0
				if b.kind == "robin": at.y += hop * .035
				var peck := -1.15 * pow(maxf(0, sin(b.left * 5)), 3) if b.state == "eat" else 0.0
				b.mood = lerpf(b.mood, peck, .4)
				_turn(b, "body", b.mood * .62)
				_turn(b, "head", b.mood * .5, .7 * signf(sin(b.left * 2.3)) * smoothstep(.2, .5, absf(sin(b.left * 2.3))) if b.state == "look" else 0.0)
				_turn(b, "tail", .18 * sin(b.left * 9) * float(b.state == "look"))
				for q: Array in [["leg_l", 1.0], ["leg_r", -1.0]]:
					_turn(b, q[0], -b.mood * .62 + (s * .5 * (q[1] if b.kind == "crow" else 1.0) if b.v > 0 else 0.0))
	if not flying and not b.state == "up" and b.kind not in ["duck"]: # lies along the slope
		var g := Course.slope(b.at.x, b.at.z)
		var f := ahead(b.yaw)
		var tilt := atan(g.x * f.x + g.y * f.z) * (1.0 if b.kind in ["rabbit", "squirrel"] else .75 if b.kind == "deer" else .0)
		basis = Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, -b.yaw) * basis
	if b.kind in ["rabbit", "squirrel"] and b.v == 0 and b.mood > 0 and b.state != "up": # sits up on its hind feet, not on its middle
		var heel := Vector3(0, 0, .10 if b.kind == "rabbit" else .065) * b.size
		at += Basis(Vector3.UP, b.yaw) * heel - basis * heel
	b.root.transform = Transform3D(basis.scaled(Vector3.ONE * b.size), at)

## A rabbit. Each beat is one leap: the hind feet push off together and land in front of where the fore feet were.
func _hop(b: Beast, basis: Basis, high: float, bend: float) -> Basis:
	var u := fposmod(b.beat / TAU, 1.0)
	var air := 0.0
	var pitch := 0.0
	if b.v > 0:
		air = maxf(0, sin(u * PI))
		pitch = cos(u * PI) * bend * .55
		_turn(b, "legs", -.9 * bend * 2 * cos(u * PI)); _turn(b, "feet", .9 * bend * cos(u * PI))
		_turn(b, "arms", .9 * bend * 2 * -cos(u * PI + .5))
		_turn(b, "rump", -.35 * bend * cos(u * TAU))
		b.mood = lerpf(b.mood, 0, .2)
	else:
		for q: String in ["legs", "feet", "arms", "rump"]: _turn(b, q, 0)
		b.mood = lerpf(b.mood, 1.0 if b.state == "look" else 0.0, .10)
	b.goal.y = air * high
	# up on its haunches to look round, or down to the grass
	pitch += b.mood * .45
	if b.mood > .02: _turn(b, "arms", -b.mood * .5)
	var eat := float(b.state == "eat")
	_turn(b, "head", -.55 * eat + .05 * eat * sin(b.left * 21) - pitch * .7, .35 * sin(b.left * 1.3) * (1 - eat) * float(b.v == 0))
	var flat := .9 if b.state == "run" else 0.0
	_turn(b, "ear_l", -flat - .25 * maxf(0, sin(b.left * 1.9 + 1)) + eat * .2, 0, .10)
	_turn(b, "ear_r", -flat - .25 * maxf(0, sin(b.left * 1.4)) + eat * .2, 0, -.10)
	return basis * Basis(Vector3.RIGHT, pitch)

func _scurry(b: Beast, basis: Basis) -> Basis:
	var s := sin(b.beat)
	var run := float(b.v > 0 or b.state == "up")
	_turn(b, "arms", (.75 * s) * run); _turn(b, "legs", (-.7 * s) * run)
	var bend := s * run * (.35 if b.state == "up" else 1.0)
	_turn(b, "body", .22 * bend); _turn(b, "chest", -.30 * bend)
	var sit := float(b.state in ["eat", "look"])
	b.mood = lerpf(b.mood, sit, .14)
	var up := b.mood * .75
	_turn(b, "head", -up * .8 + .06 * sin(b.left * 24) * float(b.state == "eat"), .5 * signf(sin(b.left * 1.7)) * float(b.state == "look"))
	if run == 0: _turn(b, "arms", up * .4); _turn(b, "legs", -up)
	var flick := .30 * maxf(0, sin(b.left * 7)) * sit
	# the tail stands up when it sits, and streams out behind when it runs
	_turn(b, "tail1", .20 * run - up * .85 + flick); _turn(b, "tail2", .62 * run + .12 * s * run + flick); _turn(b, "tail3", .70 * run + .3 * b.mood)
	if b.state == "up": return Basis(b.goal.cross(Vector3.DOWN), b.goal, Vector3.DOWN) # its back to you and its nose to the sky
	return basis * Basis(Vector3.RIGHT, up)

func _on_trunk(b: Beast, at: Vector3) -> Vector3:
	if b.state != "up": return at + Vector3(0, .03 * absf(sin(b.beat)) * float(b.v > 0), 0)
	var t: Transform3D = b.trunk
	var s := t.basis.y.length()
	var up := clampf(b.climb / s, 0, b.rings.size() - 1.001)
	var low: Array = b.rings[floori(up)]
	var high: Array = b.rings[floori(up) + 1]
	var u := up - floorf(up)
	return t * Vector3(lerpf(low[0], high[0], u), up, lerpf(low[1], high[1], u)) + b.goal * (lerpf(low[2], high[2], u) * s - .004)

## Finds how the trunk of its tree goes, since hardly any stands quite straight.
func _know_trunk(b: Beast) -> void:
	if _trunks.is_empty(): _trunks = JSON.parse_string(FileAccess.get_file_as_string("res://assets/wild/trunks.json"))
	var kind: String = Course.SPECIES[b.tree.k].n
	b.rings = []
	if b.tree.has("stands"): # one from the woods of Far
		b.trunk = b.tree.stands
		b.rings = _trunks[b.tree.name]
		return
	for name: String in Course.plants:
		if name.get_slice("_", 0) != kind: continue
		var m: Array = Course.plants[name].m
		for i in range(0, m.size(), 16):
			if absf(m[i + 12] - b.tree.x) > .1 or absf(m[i + 14] - b.tree.z) > .1: continue
			b.trunk = Transform3D(Vector3(m[i], m[i + 1], m[i + 2]), Vector3(m[i + 4], m[i + 5], m[i + 6]), Vector3(m[i + 8], m[i + 9], m[i + 10]), Vector3(m[i + 12], m[i + 13], m[i + 14]))
			b.rings = _trunks["bare_" + name if _world.look.bare and kind in ["oak", "birch"] else name]
			return

var _trunks := {}

func _walk(b: Beast, basis: Basis) -> Basis:
	var run := b.v > 3
	b.goal.y = 0
	var low := 1.0 if b.state == "eat" else 0.0
	b.mood = lerpf(b.mood, low, .045)
	var pitch := -.07 * b.mood
	if run: # bounding: hind legs together, then fore legs together
		var u := b.beat
		b.goal.y = .36 * maxf(0, sin(u))
		pitch = .16 * cos(u)
		for q: String in ["_l", "_r"]:
			var lag := .25 if q == "_l" else 0.0
			_turn(b, "arm" + q, .15 + .85 * sin(u - 1.9 - lag)); _turn(b, "fore" + q, -.95 * maxf(0, sin(u - .5 - lag)))
			_turn(b, "thigh" + q, -.1 - .75 * sin(u - 1.5 - lag)); _turn(b, "shin" + q, -.55 * maxf(0, sin(u + .4 - lag))); _turn(b, "foot" + q, .65 * maxf(0, sin(u + .4 - lag)))
		_turn(b, "tail", 1.9)
	else:
		var go := float(b.v > 0)
		for q: Array in [["_l", 0.0], ["_r", PI]]:
			var f: float = b.beat + q[1]
			var h: float = f - 1.4
			_turn(b, "arm" + q[0], .38 * sin(f) * go); _turn(b, "fore" + q[0], -.75 * maxf(0, cos(f)) * go)
			_turn(b, "thigh" + q[0], .32 * sin(h) * go); _turn(b, "shin" + q[0], -.45 * maxf(0, cos(h)) * go); _turn(b, "foot" + q[0], .45 * maxf(0, cos(h)) * go)
		_turn(b, "tail", .2 + .5 * maxf(0, sin(b.left * 6)) * float(fmod(b.left, 4) < 1))
	var look := (.55 * sin(b.left * .7)) if b.state == "look" else 0.0
	_turn(b, "neck", -1.62 * b.mood - (.25 if run else 0.0), look * .5, 0)
	_turn(b, "head", .62 * b.mood + .05 * b.mood * sin(b.left * 9), look * .6)
	_turn(b, "ear_l", 0, .5 * maxf(0, sin(b.left * 1.7)), 0); _turn(b, "ear_r", 0, -.5 * maxf(0, sin(b.left * 1.3 + 2)), 0)
	return basis * Basis(Vector3.RIGHT, pitch)

# ---------- fish ----------
## A place in deep water that you can see from the bank, or INF.
func _water_by(me: Vector2, near: float, far: float) -> Vector2:
	for i in 8 if Course.waters else 0:
		var l: Array = Course.waters[randi() % Course.waters.size()]
		if Vector2(l[0], l[1]).distance_to(me) - maxf(l[2], l[3]) > far: continue
		var p := me + Vector2.from_angle(randf() * TAU) * randf_range(near, far)
		if randf() < .5: p = Vector2(l[0], l[1]) + Vector2(randf_range(-.8, .8) * l[2], randf_range(-.8, .8) * l[3]).rotated(l[4])
		if p.distance_to(me) < far and not Course.is_out(p.x, p.y) and fits("duck", p.x, p.y): return p
	return Vector2.INF

func _fish_leap(dt: float, cam: Camera3D, me: Vector2, fx: Fx) -> void:
	if _leap == null:
		_jump -= dt
		if _jump > 0: return
		_jump = randf_range(3, 9)
		var p := Vector2.INF
		for i in 6: if p == Vector2.INF or not cam.is_position_in_frustum(Vector3(p.x, Course.WATER, p.y)): p = _water_by(me, 5, 55)
		if p == Vector2.INF or not cam.is_position_in_frustum(Vector3(p.x, Course.WATER, p.y)): _jump = .7; return
		var way := Vector2.from_angle(randf() * TAU)
		if not fits("duck", p.x + way.x * 1.6, p.y + way.y * 1.6): return
		_leap = _take("fish")
		_leap.size = randf_range(1.1, 1.9)
		_leap.at = Vector3(p.x, Course.WATER - .15, p.y)
		_leap_v = Vector3(way.x * 1.5, randf_range(3.0, 4.1), way.y * 1.5)
		_leap.yaw = atan2(-way.x, -way.y)
		_plop(fx, .30)
		seen.leap = seen.get("leap", 0) + 1
	_leap.beat += dt
	_leap_v.y -= 9.8 * dt
	_leap.at += _leap_v * dt
	var tilt := atan2(_leap_v.y, 1.5)
	_leap.rig = _leap.forms[0]
	_turn(_leap, "back", 0, .35 * sin(_leap.beat * 24)); _turn(_leap, "fin", 0, .6 * sin(_leap.beat * 24 - .9))
	_leap.root.transform = Transform3D((Basis(Vector3.UP, _leap.yaw) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, .5 * sin(_leap.beat * 5))).scaled(Vector3.ONE * _leap.size), _leap.at)
	if _leap_v.y < 0 and _leap.at.y < Course.WATER - .2:
		_leap.at.y = Course.WATER
		_plop(fx, .55)
		_give(_leap)
		_leap = null

func _plop(fx: Fx, how: float) -> void:
	var p := Vector2(_leap.at.x, _leap.at.z)
	_world.ring(p, how * _leap.size)
	if fx: fx.splash(Vector3(p.x, Course.WATER, p.y), Vector2(_leap_v.x, _leap_v.z), how * .3)
	var d := _leap.at.distance_to(_ear)
	if how > .4: Sfx.play("splash", .16 * maxf(0, 1 - d / 60), 1.5)

## Fish under the surface, which the lake draws itself.
func _fish_swim(dt: float, me: Vector2) -> void:
	if few: return
	if fishes.is_empty():
		for i in FISH: fishes.append({p = Vector2.INF, yaw = 0.0, want = 0.0, v = .3, left = 0.0, long = 0.0})
	for i in FISH:
		var f := fishes[i]
		if f.p == Vector2.INF or f.p.distance_to(me) > 32:
			f.p = Vector2.INF
			_sent[i] = Vector4.ZERO
			if randf() > dt * 2: continue
			f.p = _water_by(me, 3, 20)
			if f.p == Vector2.INF: continue
			f.long = randf_range(.45, .85) * (-1 if randf() < .45 else 1) # less than 0: a golden one
			f.yaw = randf() * TAU
		f.left -= dt
		if f.p.distance_to(me) < 2.6: f.v = 2.6; f.want = (f.p - me).angle(); f.left = 1.0
		elif f.left < 0:
			f.left = randf_range(1, 4)
			f.want = f.yaw + randf_range(-1.2, 1.2)
			f.v = randf_range(.08, .5)
		f.yaw = lerp_angle(f.yaw, f.want, 1 - exp(-dt * 2.5))
		var n: Vector2 = f.p + Vector2.from_angle(f.yaw) * f.v * dt
		var on := n + Vector2.from_angle(f.yaw) * .7
		if Course.is_wet(on.x, on.y) and Course.height(on.x, on.y) < Course.WATER - .3 and not Course.cut_at(on.x, on.y): f.p = n
		else: f.want = f.yaw + 2.0; f.yaw += dt * 2
		_sent[i] = Vector4(f.p.x, f.p.y, f.yaw, f.long)
	_world.lake_fish(_sent)
