class_name Other extends Node3D
## Another golfer as you see them: the body, the club, their ball, their buggy and a name tag, all posed from the news they send.
const COL := [Color("c2903f"), Color("4f7391"), Color("8a5570"), Color("ddd5c3")]
enum {X, LIFT, Z, YAW, PITCH, BX, BY, BZ, CX, CY, CZ, CYAW, STEER, A, HAND, STEP, AIM, OFF, OX, OZ, SIZE} ## what v holds
const ANGLES := [YAW, CYAW, AIM]
const LATE := .13 ## seconds behind, so there is always a next position to move towards
var slot := 0
var title := ""
var news := {} ## the last news, checked: r h c s d hl hand o
var raw: Variant ## the same news as it came
var hits := -1
var sunk := false ## their ball is in the water
var v: Array = []
var buggy := Buggy.new()
var ball: MeshInstance3D
var _buf: Array = [] ## [time, v]
var _t := 0.0
var _walk := 0.0
var _speed := 0.0
var _was := Vector2.INF
var _trunk: Node3D
var _head: Node3D
var _limbs := {} ## each a pair, left then right: [bone, joint]
var _hands: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _shaft: MeshInstance3D
var _grip: MeshInstance3D
var _clubs: Array[Node3D] = []
var _mark: Sprite3D
var _tag: Label3D
var _dir := Vector3.DOWN
var _right := Vector3.RIGHT
static var _dot: Texture2D

func _init(place: int, called: String) -> void:
	slot = place
	title = called

func _part(m: Mesh, mat: Material, to: Node3D = self, at := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mat
	o.position = at
	o.scale = size
	to.add_child(o)
	return o

static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r; s.height = r * 2; s.radial_segments = 20; s.rings = 12
	return s

## Turns an outline (distance from the middle, height) round the upright axis.
static func _turned(line: PackedVector2Array, deep := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 28
	for p in line:
		for i in N + 1:
			var a := i * TAU / N
			st.set_smooth_group(0)
			st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x * deep))
	for k in line.size() - 1:
		for i in N:
			var a := k * (N + 1) + i
			for j: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]: st.add_index(j)
	st.generate_normals()
	return st.commit()

static func _dome(r: float, down: float) -> ArrayMesh:
	var line: PackedVector2Array = []
	for i in 13: line.append(Vector2(sin(down * (12 - i) / 12), cos(down * (12 - i) / 12)) * r)
	return _turned(line)

func _ready() -> void:
	var shirt := World.plain(COL[slot], .88)
	var skin := World.plain([Color("c99c7e"), Color("8d6248"), Color("dab195"), Color("a97a5c")][slot], .72)
	var trousers := World.plain([Color("3a4047"), Color("57503f"), Color("3f4238"), Color("4a4e58")][slot], .92)
	var shoe := World.plain(Color("e6e2d8"), .6)
	var cloth := World.plain([Color("f0ebdf"), Color("e8e2d4"), Color("39464a"), Color("4d5a45")][slot], .85)
	var hair := World.plain([Color("4b3626"), Color("231b16"), Color("7a5a3a"), Color("2c241f")][slot])
	for m: StandardMaterial3D in [shirt, trousers, cloth, hair]: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trunk = Node3D.new()
	add_child(_trunk)
	_part(_turned([Vector2(0, -.13), Vector2(.10, -.12), Vector2(.158, -.03), Vector2(.160, .06), Vector2(.150, .10)], .64), trousers, _trunk)
	_part(_turned([Vector2(.152, .07), Vector2(.162, .10), Vector2(.150, .20), Vector2(.166, .31), Vector2(.182, .41), Vector2(.176, .48), Vector2(.128, .545), Vector2(.06, .575), Vector2(.052, .60)], .64), shirt, _trunk)
	var belt := TorusMesh.new()
	belt.inner_radius = .143; belt.outer_radius = .166
	_part(belt, hair, _trunk, Vector3(0, .075, 0), Vector3(1, 1, .66))
	_head = Node3D.new()
	add_child(_head)
	_part(Golfer.tube(.045, .052, .12), skin, _head, Vector3(0, -.10, 0))
	_part(_ball(.1), skin, _head, Vector3.ZERO, Vector3(.80, 1.14, .96))
	_part(_ball(.062), skin, _head, Vector3(0, -.066, -.030), Vector3(.95, .85, 1))
	_part(_ball(.014), skin, _head, Vector3(0, -.012, -.100))
	for e: float in [-1, 1]:
		_part(_ball(.018), skin, _head, Vector3(e * .081, -.008, .008), Vector3(.5, 1.2, .8))
		_part(_ball(.0075), World.plain(Color("1d1a18"), .3), _head, Vector3(e * .031, .012, -.090))
	var h := _part(_dome(.103, 1.9), hair, _head, Vector3(0, 0, .006))
	h.basis = Basis(Vector3.RIGHT, .55) * Basis.from_scale(Vector3(.84, 1.08, .98))
	_part(_dome(.109, 1.45), cloth, _head, Vector3(0, .030, 0), Vector3(.84, .98, 1))
	_part(Golfer.tube(.072, .072, .007), cloth, _head, Vector3(0, .040, -.082), Vector3(1, 1, .95))
	for q: Array in [["upper", .053, .045, shirt], ["fore", .040, .029, skin], ["thigh", .084, .060, trousers], ["shin", .060, .043, trousers]]:
		_limbs[q[0]] = []
		for i in 2: _limbs[q[0]].append([_part(Golfer.tube(q[2], q[1]), q[3]), _part(_ball(q[1] * 1.01), q[3])])
	for i in 2:
		_hands.append(_part(_ball(.043), World.plain(Color("f1efe8"), .8) if i == 0 else skin, self, Vector3.ZERO, Vector3(.8, 1.15, .9)))
		_feet.append(_part(_ball(1), shoe))
	var steel := World.plain(Color("c9cccb"), .24, 1.0)
	_shaft = _part(Golfer.tube(.0078, .0047), steel)
	_grip = _part(Golfer.tube(.0148, .0106, .28), World.plain(Color("1b1d1e"), .92))
	for i in Ball.CLUBS.size():
		var c: Node3D = load("res://assets/meshes/club_%d.scn" % i).instantiate()
		add_child(c)
		_clubs.append(c)
	ball = _part(_ball(Ball.RADIUS), World.plain(Color.WHITE, .4))
	add_child(buggy)
	buggy.paint(COL[slot])
	if not _dot:
		var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32: im.set_pixel(x, y, Color(1, 1, 1, clampf(12.5 - Vector2(x - 15.5, y - 15.5).length(), 0, 1)))
		im.generate_mipmaps()
		_dot = ImageTexture.create_from_image(im)
	_mark = Sprite3D.new()
	_mark.texture = _dot
	_mark.modulate = COL[slot]
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.fixed_size = true
	_mark.no_depth_test = true
	_mark.pixel_size = .0006
	add_child(_mark)
	_tag = Label3D.new()
	_tag.text = title
	_tag.font = Hud.font(600)
	_tag.font_size = 40
	_tag.outline_size = 12
	_tag.modulate = Color("fbf8ef")
	_tag.outline_modulate = Color("20281fcc")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.fixed_size = true
	_tag.no_depth_test = true
	_tag.pixel_size = .0006
	add_child(_tag)
	visible = false

## Takes in the news. It comes from someone else's computer, so nothing in it is trusted.
static func check(p: Variant) -> Dictionary:
	if not p is Dictionary or not p.get("v") is Array or p.v.size() < SIZE: return {}
	var num := func(x: Variant, lo: float, hi: float) -> float: return clampf(x, lo, hi) if x is float and is_finite(x) else 0.0
	var o: Array[int] = []
	if p.get("o") is Array:
		for x: Variant in p.o.slice(0, 18): o.append(int(num.call(x, 0, 99)))
	var hit: Array = []
	if p.get("k") is Array and p.k.size() == 6: hit = p.k.map(func(x: Variant) -> float: return num.call(x, -1e6, 1e6))
	return {r = int(num.call(p.get("r"), 0, 1e6)), h = int(num.call(p.get("h"), 0, 3)), c = clampi(int(num.call(p.get("c"), 0, 99)), 0, Ball.PUTTER), s = int(num.call(p.get("s"), 0, 99)),
		d = p.get("d") == 1.0, hl = int(num.call(p.get("hl"), 0, 17)), hand = p.get("t") == 1.0, k = hit, o = o, v = p.v.slice(0, SIZE).map(func(x: Variant) -> float: return num.call(x, -2000, 2000))}

func hear(p: Dictionary) -> void:
	news = p
	_buf.append([_t, p.v])
	if _buf.size() > 12: _buf.pop_front()

func _sample(at: float) -> Array:
	while _buf.size() > 2 and _buf[1][0] <= at: _buf.pop_front()
	var a: Array = _buf[0]
	if _buf.size() < 2 or at <= a[0]: return a[1]
	var b: Array = _buf[1]
	var k := clampf((at - a[0]) / maxf(b[0] - a[0], .001), 0, 1)
	var out: Array = []
	for i in SIZE:
		var d: float = b[1][i] - a[1][i]
		if i in ANGLES: d = Buggy.turned(d)
		out.append(b[1][i] if absf(d) > 25 else a[1][i] + d * k)
	return out

func tick(dt: float, cam: Camera3D, plain_view: bool) -> void:
	_t += dt
	if _buf.is_empty(): return
	v = _sample(_t - LATE)
	visible = true
	_drive(dt)
	_pose(dt)
	var at := Vector3(v[BX], v[BY], v[BZ])
	ball.position = at
	ball.visible = not news.hand and v[BY] > -30
	_mark.position = at
	_mark.visible = ball.visible and plain_view and at.distance_to(cam.position) > 9
	var far := _head.position.distance_to(cam.position)
	_tag.position = _head.position + Vector3(0, .30 + far * .012, 0)
	_tag.visible = plain_view and far < 400

func _drive(dt: float) -> void:
	var b := buggy
	var d: float = (v[CX] - b.x) * sin(v[CYAW]) - (v[CZ] - b.z) * cos(v[CYAW])
	if absf(d) < 4: b.roll += d / .235
	else: b.snap = true
	b.x = v[CX]; b.z = v[CZ]; b.yaw = v[CYAW]; b.steer = v[STEER]
	b.pose(dt, false)
	b.position.y = maxf(b.position.y, v[CY])

static func _frame(x: Vector3, u: Vector3) -> Basis:
	var z := x.cross(u).normalized()
	return Basis(u.cross(z), u, z).orthonormalized()

static func _rod(q: Array, a: Vector3, b: Vector3) -> void:
	Golfer.between(q[0], a, b)
	q[1].position = a

## A limb of two bones: finds the knee or elbow, and returns where the end really gets to.
static func _limb(upper: Array, lower: Array, a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := b - a
	var l := clampf(d.length(), .05, l1 + l2 - .002)
	d = d.normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2 * l1 * l), -1, 1)
	var p := (pole - d * pole.dot(d)).normalized()
	var j := a + d * c * l1 + p * sqrt(1 - c * c) * l1
	_rod(upper, a, j)
	_rod(lower, j, a + d * l)
	return a + d * l

func _pose(dt: float) -> void:
	var how: int = news.h
	var club: int = news.c
	var putt: bool = Ball.CLUBS[club].putt
	var px: float = v[X]
	var pz: float = v[Z]
	var yaw: float = v[YAW]
	var tilt: float = v[PITCH]
	var up := Vector3.UP
	var ground := func(x: float, z: float) -> float: return maxf(Course.ground(x, z), Course.WATER)
	var g0: float = ground.call(px, pz)
	var moved := 0.0 if _was == Vector2.INF else Vector2(px, pz).distance_to(_was)
	_was = Vector2(px, pz)
	if moved < 4: _speed += (moved / maxf(dt, .001) - _speed) * (1 - exp(-dt * 8))
	var hip: Vector3
	var lean: Vector3
	var x: Vector3
	var f: Vector3
	var feet: Array[Vector3] = []
	var hands: Array[Vector3] = []
	var gaze := Vector3(sin(yaw) * cos(tilt), sin(tilt), -cos(yaw) * cos(tilt))
	var held := Vector3.INF
	var tip := Vector3.ZERO
	if how == 3: # sitting in the buggy
		var m := buggy.transform
		hip = m * Vector3(-.27, .88, .42)
		lean = (m * Vector3(-.27, 1.38, .50) - hip).normalized()
		x = m.basis.x.normalized()
		f = lean.cross(x)
		feet = [m * Vector3(-.38, .47, -.36), m * Vector3(-.16, .47, -.36)]
		var w := m * _within(buggy.wheel)
		hands = [w * Vector3(-.165, .02, .01), w * Vector3(.165, .02, .01)]
	elif how == 1: # over the ball, with the same club arc the player sees
		var am: float = v[AIM]
		var a: float = v[A]
		var hand: float = v[HAND]
		var F := Vector3(sin(am), 0, -cos(am))
		var R := Vector3(cos(am), 0, sin(am))
		var o := Vector3(v[OX], Course.ground(v[OX], v[OZ]), v[OZ])
		var rc := 1.0 if Ball.CLUBS[club].h == "wood" else .62 if putt else .82
		var s := o - R * (rc - .17) + up * (1.33 if putt else 1.37)
		hip = o - R * (rc + .13) + up * .90 + F * clampf(-a, -1, 2) * .03
		lean = (s - hip).normalized()
		var tr := clampf(hand, -3, 3.4) * (.18 if putt else .42)
		f = R * cos(tr) - F * sin(tr)
		x = f.cross(up)
		for k: float in [1, -1]:
			var p := o - R * (rc + .02) + F * k * (.15 if putt else .23)
			p.y = Course.ground(p.x, p.z) + .075
			feet.append(p)
		var hd: Vector3 = o + R * (-.035 + v[OFF]) - F * .055 + up * .012
		var r0: Vector3 = hd - s
		var length: float = r0.length()
		r0 = r0.normalized()
		var back: Vector3 = (-F + r0 * r0.dot(F)).normalized()
		var at := func(t: float) -> Vector3: return r0 * cos(t) + back * sin(t)
		var hn: Vector3 = s + at.call(clampf(lerpf(a, hand, .35) * (.95 if putt else .62), -2.3, 2.2)) * .50
		_dir = at.call(a)
		_right = R
		held = hn
		tip = hn + _dir * (length - .50)
		hands = [hn - _dir * .03, hn + _dir * .05]
		gaze = F if a < -1.2 else (o - s).normalized()
	else:
		f = Vector3(sin(yaw), 0, -cos(yaw))
		x = Vector3(cos(yaw), 0, sin(yaw))
		var k := clampf(_speed / 3.2, 0, 1)
		var run := clampf((_speed - 4.5) / 3, 0, 1)
		_walk += moved * (1.9 if run > .5 else 2.35)
		var off := clampf(v[LIFT], 0, 6) # in the air: legs tucked, not stepping
		if off > .05: _walk = .9
		hip = Vector3(px, g0 + off + .925 - .035 * k - run * .03 + absf(sin(_walk)) * .03 * k, pz)
		lean = (up + f * (.04 * k + .16 * run)).normalized()
		var s := hip + lean * .47
		for i in 2:
			var e := -1.0 if i == 0 else 1.0
			var w := _walk + i * PI
			var p := Vector3(px, 0, pz) + x * e * .095 + f * sin(w) * (.33 + run * .13) * k
			p.y = ground.call(p.x, p.z) + off + .075 + maxf(0, cos(w)) * (.09 + run * .16) * k + minf(off, .22) * (.6 if i == 0 else 1.0)
			feet.append(p)
			var sw := -sin(w) * (.24 + run * .1) * k
			hands.append(s + x * e * .27 + up * (-.50 + run * .2 + absf(sw) * .12) + f * (.07 + sw + run * .1))
		held = hands[1]
		_dir = (f * .42 - up).normalized()
		_right = x
		tip = held + _dir * minf(.92, (held.y - g0 - off - .03) / -_dir.y)
	_trunk.transform = Transform3D(_frame(x, lean), hip)
	var s := hip + lean * .485
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		var foot := _limb(_limbs.thigh[i], _limbs.shin[i], hip + x * e * .088 - lean * .03, feet[i], .44, .44, up if how == 3 else f)
		_feet[i].transform = Transform3D(_frame(x, up) * Basis.from_scale(Vector3(.046, .042, .135)), foot + f * .055 - up * .030)
		var pole := -up + x * e * .5 if how == 1 else -up * .5 - f + x * e * .4
		_hands[i].position = _limb(_limbs.upper[i], _limbs.fore[i], s + x * e * .185, hands[i], .29, .27, pole)
	var lx := gaze.cross(up).normalized()
	if lx.length_squared() < .5: lx = x
	_head.transform = Transform3D(_frame(lx, lx.cross(gaze).normalized()), s + lean * .255)
	var on := held != Vector3.INF
	_shaft.visible = on
	_grip.visible = on
	for i in _clubs.size(): _clubs[i].visible = on and i == club
	if not on: return
	Golfer.between(_shaft, tip, held - _dir * .12)
	_grip.transform = Transform3D(Golfer.along(-_dir), held + _dir * .01)
	var u := -_dir
	var out := (_right - u * _right.dot(u)).normalized()
	var turned := Basis(out, u, out.cross(u))
	if how == 1:
		turned = Basis(u, Golfer.open(v[A], putt)) * turned
		turned = turned.slerp(_frame(_right, up), clampf(1 - absf(v[A]) * 5, 0, 1))
	_clubs[club].transform = Transform3D(turned.orthonormalized(), tip)

func _within(o: Node3D) -> Transform3D: # where a part of the buggy sits inside it
	var t := o.transform
	var p := o.get_parent() as Node3D
	while p != buggy:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t.orthonormalized()
