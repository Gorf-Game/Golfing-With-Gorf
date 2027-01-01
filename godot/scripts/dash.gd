class_name Dash extends Node
## What stands in every buggy: a little scorecard on the dashboard and a screen under the roof with the hole you are on.
## All buggies show the same two pictures, each drawn once, and only again when something on it has changed while you are near enough to see.
const NEAR := 9.0 ## metres from a buggy within which they are kept up to date
const EVERY := .2 ## seconds between looks at whether anything has changed
const SCREEN := Vector2(.36, .225) ## metres
const SHEET := Vector2(.44, .264)
static var _lit: StandardMaterial3D
static var _paper: StandardMaterial3D
var map := HoleMap.new()
var card := DashCard.new()
var drawn := 0 ## how often either was drawn, for the tests
var _views: Array[SubViewport] = []
var _wait := 0.0
var _was := [[], []]

static func _made() -> void:
	if _lit: return
	_lit = World.plain(Color(.92, .92, .92))
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paper = World.plain(Color.WHITE, .95)
	_paper.emission_enabled = true # as with the card you hold: it glows a little, or you could not read it under the roof
	_paper.emission_energy_multiplier = .3
	for m: StandardMaterial3D in [_lit, _paper]: m.disable_fog = true

const LIT := Color("ffb454") ## the radio's display, on and off
const UNLIT := Color("5a4a34")
## Puts them into a buggy, and the radio between them and the wheel. Returns what stands on its display.
static func fit(to: Node3D) -> Label3D:
	_made()
	var black := World.plain(Color("15191a"), .55)
	var steel := World.plain(Color("c4c7c4"), .35, .8)
	var top := Node3D.new(); to.add_child(top)
	top.transform = Transform3D(Basis(Vector3.RIGHT, .22), Vector3(0, 1.735, -.70)) # looks a little down, at both seats
	_box(top, Vector3(SCREEN.x + .03, SCREEN.y + .03, .03), Vector3(0, 0, -.017), black)
	_quad(top, SCREEN, _lit)
	for x: float in [-.11, .11]: _box(to, Vector3(.022, .06, .022), Vector3(x, 1.862, -.725), black)
	var low := Node3D.new(); to.add_child(low)
	low.transform = Transform3D(Basis(Vector3.UP, -.10) * Basis(Vector3.RIGHT, -.56), Vector3(.245, 1.0, -.615)) # leans back against the dashboard
	_box(low, Vector3(SHEET.x + .024, SHEET.y + .03, .012), Vector3(0, .004, -.0075), black)
	_quad(low, SHEET, _paper)
	_box(low, Vector3(.10, .018, .012), Vector3(0, SHEET.y / 2 + .006, .003), steel) # the clip
	for x: float in [-.13, .13]: _box(low, Vector3(.02, .13, .02), Vector3(x, -.10, -.022), black)
	var set_ := Node3D.new(); to.add_child(set_)
	set_.transform = Transform3D(Basis(Vector3.RIGHT, -.35), Vector3(.245, .81, -.475))
	_box(set_, Vector3(.30, .075, .05), Vector3(0, 0, -.026), black)
	_box(set_, Vector3(.19, .045, .002), Vector3.ZERO, World.plain(Color("0c0f10"), .2))
	for x: float in [-.122, .122]:
		var knob := CylinderMesh.new(); knob.top_radius = .016; knob.bottom_radius = .018; knob.height = .018
		_put(set_, knob, Vector3(x, 0, .008), steel)
		(set_.get_child(-1) as Node3D).rotation.x = PI / 2
	var l := Label3D.new(); set_.add_child(l)
	l.font = Hud.font(600); l.font_size = 48; l.pixel_size = .00045; l.outline_size = 0; l.position.z = .003
	l.text = "Radio"; l.modulate = UNLIT; l.visibility_range_end = 12
	return l

static func _box(to: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new(); b.size = size
	_put(to, b, at, mat)

static func _quad(to: Node3D, size: Vector2, mat: Material) -> void:
	var q := QuadMesh.new(); q.size = size
	_put(to, q, Vector3.ZERO, mat)

static func _put(to: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> void:
	var o := MeshInstance3D.new()
	o.mesh = mesh; o.material_override = mat; o.position = at
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visibility_range_end = 60
	to.add_child(o)

func _ready() -> void:
	_made()
	for c: Control in [map, card]:
		var v := SubViewport.new()
		v.size = Vector2i(c.size); v.disable_3d = true; v.gui_disable_input = true
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(v); v.add_child(c); _views.append(v)
	_lit.albedo_texture = _views[0].get_texture()
	_paper.albedo_texture = _views[1].get_texture()
	_paper.emission_texture = _views[1].get_texture()

func _exit_tree() -> void: # the pictures go with this, the materials stay for the next game
	if _lit.albedo_texture != _views[0].get_texture(): return
	_lit.albedo_texture = null; _paper.albedo_texture = null; _paper.emission_texture = null

## Called every frame. near: whether a buggy is close enough to read. tell: asked for what they should say, only when it is time to look.
func follow(dt: float, near: bool, tell: Callable) -> void:
	_wait -= dt
	if not near: _wait = 0
	if not near or _wait > 0: return
	_wait = EVERY
	tell.call()
	for i in 2:
		var now: Array = [map, card][i].says()
		if now == _was[i]: continue
		_was[i] = now.duplicate(true)
		[map, card][i].queue_redraw()
		_views[i].render_target_update_mode = SubViewport.UPDATE_ONCE
		drawn += 1
