class_name Golfer extends Node3D
## Your sleeves, hands and club as you see them, and an invisible body that throws your shadow.
var arms: Array[Node3D] = []
var hands: Array[Node3D] = []
var heads: Array[Node3D] = []
var shaft: MeshInstance3D
var grip: MeshInstance3D
var ghosts: Array[MeshInstance3D] = []
const NECK := .045 ## how far above the ground the shaft of the putter ends, in the neck of the head
var _wrists: Array[Transform3D] = [Transform3D(), Transform3D()] ## how each hand lies on its grip, with the wrist at the origin
var _steers: Array[Node3D] = [] ## your hands on the wheel
var _steer: Array[Transform3D] = [Transform3D(), Transform3D()]
var _look: Look
var _tall := 1.0
var _lefty := false
var _steel: Material
var _graphite: Material

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mat
	add_child(o)
	return o

static func tube(top: float, bottom: float, h := 1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top; c.bottom_radius = bottom; c.height = h; c.radial_segments = 20; c.rings = 1
	return c

func _ready() -> void:
	for list: Array[Node3D] in [arms, hands, _steers]:
		for i in 2:
			list.append(Node3D.new())
			add_child(list[i])
	for i in Ball.CLUBS.size():
		var h: Node3D = load("res://assets/meshes/club_%d.scn" % i).instantiate()
		add_child(h)
		heads.append(h)
	var st := World.plain(Color("c9cccb"), .24, 1.0)
	st.albedo_texture = load("res://assets/textures/shaft.png")
	_steel = st
	_graphite = World.plain(Color("17191b"), .28, .15)
	shaft = _mesh(tube(.0078, .0047), _steel)
	var gm := World.plain(Color.WHITE, .92)
	gm.albedo_texture = load("res://assets/textures/grip.png")
	grip = _mesh(tube(.0148, .0106, .28), gm)
	for q: Array in [[.2, .95], [.14, 1.08], [.12, .24]]:
		var c := CapsuleMesh.new()
		c.radius = q[0]; c.height = q[1]
		var g := _mesh(c, null)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		ghosts.append(g)

## Puts on the sleeves and gloves of a look. Your own arms are not in the lakes, so they are on a layer of their own.
func wear(l: Look) -> void:
	_look = l
	for n: Node3D in arms + hands + _steers:
		for c in n.get_children():
			n.remove_child(c)
			c.queue_free()
	_tall = l.tall()
	_lefty = l.lefty()
	for i in 3: ghosts[i].scale = Vector3(_tall * [(.88 if l.woman() else 1.0) + l.fat() * .2, l.thick(), 1.0][i], _tall, _tall * [1 + l.fat() * .35, l.thick(), 1.0][i])
	for i in 2:
		HeroArm.arm(arms[i], l, i == 0)
		_steer[i] = HeroArm.hand(_steers[i], "grip", l, i == 0)
		_wrists[i] = HeroArm.hand(hands[i], "grip", l, i == 0, Vector3(.155 * (1 if i == 0 else -1), .66, .18)) # where your shoulders are at the ball, seen from the grip
	for n: Node3D in arms + hands + _steers:
		for m: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false): m.layers = 2

func _exit_tree() -> void: HeroArm.free_models()

## Runs an arm from the wrist of a hand towards the shoulder.
func _reach(i: int, shoulder: Vector3, hand: Node3D, wrist: Transform3D) -> void:
	arms[i].transform = HeroArm.along(shoulder, hand.transform * wrist)
	HeroArm.bend(hand, hand.transform.affine_inverse() * arms[i].transform)

static func along(d: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().dot(Vector3.UP) > -.99999 else Basis(Vector3.RIGHT, PI)

static func between(o: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	o.transform = Transform3D(along(d) * Basis.from_scale(Vector3(1, d.length(), 1)), a + d * .5)

func show_club(i: int) -> void:
	for k in heads.size(): heads[k].visible = k == i
	shaft.material_override = _graphite if Ball.CLUBS[i].h == "wood" else _steel

func holding(on: bool) -> void:
	for o: Node3D in arms + hands + [shaft, grip]: o.visible = on
	for o in _steers: o.visible = false
	for g in ghosts: g.visible = true
	if not on:
		for h in heads: h.visible = false

## Only the shadow is visible while you walk.
func stand(x: float, z: float, yaw: float, up := 0.0) -> void:
	holding(false)
	_body(Vector3(x - sin(yaw) * .12, Course.ground(x, z) + up, z + cos(yaw) * .12), Vector3.ZERO)

## At the wheel: hands on it, arms back to your shoulders.
func sit(b: Buggy, steering: bool) -> void:
	holding(false)
	for g in ghosts: g.visible = false
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		_steers[i].visible = steering
		arms[i].visible = steering
		var w := b.wheel.global_transform.orthonormalized()
		_steers[i].global_transform = w * Transform3D(Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK), Vector3(e * .165, .02, .012))
		_reach(i, b.transform * Vector3(-.27 + e * .27, 1.0, .62), _steers[i], _steer[i])

const SPREAD := Vector2(.0, .20) ## how far each hand is turned outwards round the grip, as the arms come from both sides
const AWAY := .20 ## how much further from your eyes than that your hands are at the ball: the club lies flatter there, so your wrists are straight and your thumbs on top
const SHOULDER := Vector3(.24, .20, .20) ## where the shoulders you see your arms come from are: to the side, down, and back
const SHOULDER_UP := Vector3(.24, .42, .24) ## and with the club up, so that you never see where your arms end
const BUTT := .075 ## how much of the grip is above the middle of the hands
const HIGH := .028 ## how far up the grip the upper hand is, and how far down it the lower one, close enough to cover the thumb of the other
const LOW := .034

## How a hand sits on the club: the club points along dir, and swings in the plane of r0 and back. The forearms turn as the club goes round.
static func on_club(dir: Vector3, r0: Vector3, back: Vector3, a: float, putt: bool) -> Basis:
	var n := back.cross(r0).normalized() # out of the plane, up and away from you
	var b := Basis((-dir).cross(n), -dir, n)
	return Basis(-dir, Golfer.open(a, putt) * .8) * b

## How far the face has turned open (or shut, after the ball) with the club this far round.
static func open(a: float, putt: bool) -> float:
	return -1.8 * sin(clampf(a * 1.35, -PI / 2, PI / 2)) * (.04 if putt else 1.0)

func _body(at: Vector3, lean: Vector3) -> void:
	ghosts[0].position = at + Vector3(0, 1.12 * _tall, 0)
	ghosts[1].position = at + Vector3(0, .5 * _tall, 0)
	ghosts[2].position = at + Vector3(0, 1.62 * _tall, 0) + lean

## org: ground under the ball. eye: where your eyes are. F: towards the target, R: to the right of that. see: from where your eyes will be over the ball to where they are, while you step up.
func pose(club: int, sw: Swing, org: Vector3, eye: Vector3, F: Vector3, R: Vector3, see := Transform3D.IDENTITY) -> void:
	holding(true)
	show_club(club)
	var m := mirror(org, R)
	if _lefty: eye = m * eye # everything below is for a right-hander, and turned into its mirror image at the end
	var putt: bool = Ball.CLUBS[club].putt
	const ARM := .6
	var c := eye - Vector3(0, .20, 0) - R * .27 if putt else eye - Vector3(0, .46, 0) + R * .04 # where your shoulders are
	var hd := org + Vector3(0, .012, 0) + R * (-.035 + sw.off) - F * .055
	var r0 := hd - c
	var length := r0.length()
	r0 = r0.normalized()
	var back := -F
	back = (back - r0 * back.dot(r0)).normalized()
	var at := func(t: float) -> Vector3: return r0 * cos(t) + back * sin(t)
	# the hands turn less than the club, so the wrists hinge
	var hg := lerpf(sw.a, sw.hand, .35)
	var hp: Vector3 = c + at.call(clampf(hg * (.95 if putt else .6), -2.1, 2.15)) * ARM - back.cross(r0).normalized() * (.07 if putt else .15) # the arms hang: the hands are nearer to you than the line from the shoulders to the ball, and in sight past the forearms
	hp += (hp - eye).normalized() * AWAY * (1 - smoothstep(.3, 1.4, absf(hg)))
	var tip: Vector3 = c + at.call(sw.a) * length
	var dir := (tip - hp).normalized()
	between(shaft, tip - dir * NECK if putt else tip, hp - dir * BUTT)
	var turned := along(-dir)
	grip.transform = Transform3D(turned, hp + dir * (.135 - BUTT))
	var turn := on_club(dir, r0, back, sw.a, putt)
	hands[0].transform = Transform3D(Basis(dir, -SPREAD.x) * turn, hp - dir * HIGH)
	hands[1].transform = Transform3D(Basis(dir, SPREAD.y) * turn, hp + dir * LOW)
	var tr := clampf(hg, -2.2, 2.6) * .2
	var from := SHOULDER.lerp(SHOULDER_UP, smoothstep(.5, 1.6, absf(hg)))
	var drop := Vector3(0, from.y, 0)
	var sl := c + F * from.x * cos(tr) + R * (-from.z + from.x * sin(tr)) - drop
	var sr := c - F * from.x * cos(tr) + R * (-from.z - from.x * sin(tr)) - drop
	# head: x away from you, y up the shaft, flat on the ground at rest
	var up := -dir
	var x := (R - up * R.dot(up)).normalized()
	var held := Basis(x, up, x.cross(up))
	var flat := Basis(R, Vector3.UP, -F)
	# the forearms turn as the club goes back, so the toe points up at waist height, square at the ball, and turns over after it
	var roll := Golfer.open(sw.a, putt)
	held = Basis(up, roll) * held
	heads[club].transform = Transform3D(held.slerp(flat, clampf(1 - absf(sw.a) * 7, 0, 1)), tip)
	var b := .46 if putt else .12
	_body(Vector3(eye.x - R.x * b, org.y, eye.z - R.z * b), R * (.40 if putt else .12))
	if _lefty:
		var h := swapped(m, [hands[0].transform, hands[1].transform])
		for i in 2: hands[i].transform = h[i]
		for n: Node3D in [shaft, grip, heads[club], ghosts[0], ghosts[1], ghosts[2]]: n.transform = m * n.transform
		var s := sl
		sl = m * sr
		sr = m * s
	if see != Transform3D.IDENTITY: # they come up into your view, wherever you are
		for n: Node3D in [hands[0], hands[1], shaft, grip, heads[club]]: n.transform = see * n.transform
		sl = see * sl; sr = see * sr
	for i in 2:
		var side := sl if i == 0 else sr
		hands[i].transform = HeroArm.on_grip(_look, i, hands[i].transform, side) * _wrists[i].affine_inverse()
		_reach(i, side, hands[i], _wrists[i])

## The mirror that stands along the line of a shot.
static func mirror(at: Vector3, r: Vector3) -> Transform3D:
	var b := Basis(Vector3.RIGHT - 2 * r.x * r, Vector3.UP - 2 * r.y * r, Vector3.BACK - 2 * r.z * r)
	return Transform3D(b, at - b * at)

## Two hands seen in a mirror: the left becomes the right. The hands themselves are already modelled as a pair.
static func swapped(m: Transform3D, h: Array[Transform3D]) -> Array[Transform3D]:
	var x := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	return [m * h[1] * x, m * h[0] * x]
