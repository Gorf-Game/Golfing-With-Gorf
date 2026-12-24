class_name Golfer extends Node3D
## Your sleeves, hands and club as you see them, and an invisible body that throws your shadow.
var arms: Array[MeshInstance3D] = []
var hands: Array[Node3D] = []
var heads: Array[Node3D] = []
var shaft: MeshInstance3D
var grip: MeshInstance3D
var ghosts: Array[MeshInstance3D] = []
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
	var cloth := World.plain(Color("39464a"))
	for i in 2:
		arms.append(_mesh(tube(.031, .05), cloth))
	for n: String in ["hand_a", "hand_b"]:
		var h: Node3D = load("res://assets/meshes/%s.scn" % n).instantiate()
		add_child(h)
		hands.append(h)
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
		hands[i].visible = steering
		arms[i].visible = steering
		hands[i].global_transform = b.wheel.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(e * .165, .02, .012))
		between(arms[i], b.transform * Vector3(-.27 + e * .27, 1.0, .62), hands[i].global_position)

## How far the face has turned open (or shut, after the ball) with the club this far round.
static func open(a: float, putt: bool) -> float:
	return -1.8 * sin(clampf(a * 1.35, -PI / 2, PI / 2)) * (.04 if putt else 1.0)

func _body(at: Vector3, lean: Vector3) -> void:
	ghosts[0].position = at + Vector3(0, 1.12, 0)
	ghosts[1].position = at + Vector3(0, .5, 0)
	ghosts[2].position = at + Vector3(0, 1.62, 0) + lean

## org: ground under the ball. eye: where your eyes are. F: towards the target, R: away from you. e: how far you have stepped up.
func pose(club: int, sw: Swing, org: Vector3, eye: Vector3, F: Vector3, R: Vector3, e: float) -> void:
	holding(true)
	show_club(club)
	var putt: bool = Ball.CLUBS[club].putt
	const ARM := .6
	var c := eye - Vector3(0, .46, 0) + R * (.1 if putt else .04)
	var hd := org + Vector3(0, .012, 0) + R * (-.035 + sw.off) - F * .055
	var r0 := hd - c
	var length := r0.length()
	r0 = r0.normalized()
	var back := -F
	back = (back - r0 * back.dot(r0)).normalized()
	var at := func(t: float) -> Vector3: return r0 * cos(t) + back * sin(t)
	# the hands turn less than the club, so the wrists hinge
	var hg := lerpf(sw.a, sw.hand, .35)
	c.y -= (1 - e) * .7
	var hp: Vector3 = c + at.call(clampf(hg * (.95 if putt else .6), -2.1, 2.15)) * ARM
	var dir: Vector3 = at.call(sw.a)
	var tip := hp + dir * (length - ARM)
	between(shaft, tip, hp - dir * .12)
	var turned := along(-dir)
	grip.transform = Transform3D(turned, hp + dir * .015)
	hands[0].transform = Transform3D(along(dir), hp - dir * .04)
	hands[1].transform = Transform3D(along(dir), hp + dir * .045)
	var tr := clampf(hg, -2.2, 2.6) * .2
	var drop := Vector3(0, .03, 0)
	var sl := c + F * .17 * cos(tr) + R * (-.12 + .17 * sin(tr)) - drop
	var sr := c - F * .17 * cos(tr) + R * (-.12 - .17 * sin(tr)) - drop
	# sleeves run on past the shoulder so no cut end shows
	var ha := hp - dir * .05
	var hb := hp + dir * .045
	between(arms[0], hp + (sl - hp) * 1.9, ha)
	between(arms[1], hp + (sr - hp) * 1.9, hb)
	# head: x away from you, y up the shaft, flat on the ground at rest
	var up := -dir
	var x := (R - up * R.dot(up)).normalized()
	var held := Basis(x, up, x.cross(up))
	var flat := Basis(R, Vector3.UP, -F)
	# the forearms turn as the club goes back, so the toe points up at waist height, square at the ball, and turns over after it
	var roll := Golfer.open(sw.a, putt)
	held = Basis(up, roll) * held
	hands[0].basis = Basis(up, roll * .8) * hands[0].basis
	hands[1].basis = Basis(up, roll * .8) * hands[1].basis
	heads[club].transform = Transform3D(held.slerp(flat, clampf(1 - absf(sw.a) * 7, 0, 1)), tip)
	_body(Vector3(eye.x - R.x * .12, org.y, eye.z - R.z * .12), R * .12)
