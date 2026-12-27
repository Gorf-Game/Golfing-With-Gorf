class_name Held extends Node3D
## The things you take out and hold: the scorecard, and the rangefinder that comes up to your eye.
const THUMB := .0101 ## how far a thumb reaches over the card, from the middle of its hand
var card := Card.new()
var card_up := false
var scope_up := false
var _c := 0.0 ## how far the card is up, 0 to 1
var _s := 0.0
var _view: SubViewport
var _paper: Node3D
var _finder: Node3D
var _sway := 0.0
var _hands: Array[Node3D] = []

func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(Card.SIZE)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.gui_disable_input = true
	add_child(_view)
	_view.add_child(card)
	_paper = Node3D.new()
	add_child(_paper)
	var p := MeshInstance3D.new()
	p.mesh = _sheet(Card.SIZE.x * Card.DOT, .282)
	var m := World.plain(Color.WHITE, .95)
	m.albedo_texture = _view.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.emission_enabled = true # paper glows a little so you can read it in the shade
	m.emission_texture = _view.get_texture()
	m.emission_energy_multiplier = .42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper.add_child(p)
	_finder = Node3D.new()
	add_child(_finder)
	var body := World.plain(Color("20262a"), .5)
	var trim := World.plain(Color("b5362c"), .5)
	var glass := World.plain(Color("0d2230"), .05, .6)
	var rubber := World.plain(Color("111415"), .9)
	_box(Vector3(.046, .078, .105), Vector3.ZERO, body)
	_box(Vector3(.0475, .012, .106), Vector3(0, .012, 0), trim)
	_box(Vector3(.018, .007, .024), Vector3(0, .042, -.012), rubber)
	for y: float in [.020, -.020]: # the lenses that look out
		_tube(.0165, .012, Vector3(0, y, -.056), rubber)
		_tube(.0135, .013, Vector3(0, y, -.0565), glass)
	_tube(.0165, .022, Vector3(0, .016, .061), rubber) # and the eyepiece
	_tube(.011, .023, Vector3(0, .016, .0612), glass)
	_paper.visible = false
	_finder.visible = false

## A card with a slight curl.
func _sheet(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	for i in N:
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := (i + q.x) / N
			st.set_uv(Vector2(u, q.y))
			st.set_normal(Vector3((u - .5) * -.25, 0, 1).normalized())
			st.add_vertex(Vector3((u - .5) * w, (.5 - q.y) * h, pow(u * 2 - 1, 2) * .014))
	return st.commit()

func _add(mesh: Mesh, at: Vector3, mat: Material, to: Node3D) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = mat
	o.position = at
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(o)
	return o

func _box(s: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = s
	_add(b, at, mat, _finder)

func _tube(r: float, l: float, at: Vector3, mat: Material) -> void:
	_add(Golfer.tube(r, r, l), at, mat, _finder).rotation.x = PI / 2

## Your hands, in the sleeves and gloves of a look: a thumb on each side of the card, and the right hand round the rangefinder.
func wear(l: Look) -> void:
	for h in _hands: h.queue_free()
	_hands.clear()
	var x := Card.FULL / 2 * Card.DOT + THUMB * l.hand() + .002 # beside what is written, however big the hand is
	_hand(_paper, "pinch", l, true, Vector3(-x, -.062, .0085), Vector3(.118, -.142, .110))
	_hand(_paper, "pinch", l, false, Vector3(x, -.062, .0085), Vector3(.118, -.142, .110))
	_hand(_finder, "hold", l, false, Vector3(-.012, -.010, .004), Vector3(.112, -.140, .030))

func _hand(to: Node3D, pose: String, l: Look, left: bool, at: Vector3, stub: Vector3) -> void:
	var h := Node3D.new()
	h.position = at
	if pose == "pinch": h.rotation.y = .11 if left else -.11 # with the curl of the card
	to.add_child(h)
	_hands.append(h)
	Figure.make_hand(h, pose, l, left)
	var arm := Node3D.new()
	var wrist := Vector3(.0849, -.0814, .0572) if pose == "pinch" else Vector3(.0849, -.0716, -.0164) # printed by tools/hands.py
	wrist *= l.hand()
	var flip := Vector3(-1 if left else 1, 1, 1)
	arm.transform = Transform3D(Figure._along((wrist - stub) * flip, Vector3.DOWN), wrist * flip)
	h.add_child(arm)
	Figure.make_arm(arm, l)
	if l.gloved(0 if left else 1): Figure.make_cuff(arm, l)
	for m: GeometryInstance3D in h.find_children("*", "GeometryInstance3D", true, false):
		m.layers = 2
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func refresh() -> void:
	card.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE

## True once the rangefinder is at your eye.
func looking() -> bool:
	return scope_up and _s > .92

## Called every frame, after the camera has been placed.
func follow(cam: Camera3D, dt: float, moving: float) -> void:
	_c = move_toward(_c, 1.0 if card_up else 0.0, dt / .28)
	_s = move_toward(_s, 1.0 if scope_up else 0.0, dt / .24)
	_paper.visible = _c > 0
	_finder.visible = _s > 0 and _s < .97
	if _c <= 0 and _s <= 0: return
	global_transform = cam.global_transform
	_sway += dt * (1.2 + moving)
	# the same size on screen however wide the lens is
	var k := tan(deg_to_rad(31)) / tan(deg_to_rad(cam.fov / 2))
	var wide := minf(1, cam.get_viewport().get_visible_rect().size.aspect() / 1.45)
	var e := smoothstep(0, 1, _c)
	_paper.position = Vector3(sin(_sway * 1.1) * .003, lerpf(-.52, -.035, e) + sin(_sway * 2.2) * .003, -.40 * k / wide)
	_paper.rotation = Vector3(lerpf(-1.1, -.10, e), 0, sin(_sway) * .006 + lerpf(.25, 0, e))
	e = smoothstep(0, 1, _s)
	_finder.position = Vector3(lerpf(.26, .0, e), lerpf(-.34, -.016, e), lerpf(-.42, -.125, e) * k)
	_finder.rotation = Vector3(lerpf(.5, 0, e), lerpf(.5, 0, e), lerpf(-.3, 0, e))
