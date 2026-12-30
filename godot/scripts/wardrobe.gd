class_name Wardrobe extends ColorRect
## The character screen: choices on the left, your golfer on the right. Drag to turn, scroll to come closer.
signal done(look: Look)
const TABS := {
	"Body": ["height", .95, 2.35], "Face": ["face", 1.70, .56], "Hair": ["hair", 1.67, .66], "Hats": ["hat", 1.76, .80], "Top": ["top", 1.22, 1.45], "Legs": ["legs", .62, 1.75], "Gloves": ["glove", .98, 1.05], "Shoes": ["shoes", .16, .85], "Glasses": ["glasses", 1.70, .52], "Extras": ["ears", 1.48, 1.10], "Costumes": ["costume", 1.08, 2.75]}
const ROWS := {
	"Body": [["sex", "Golfer"], ["height", "Height"], ["weight", "Weight"], ["lefty", "Swing"]],
	"Face": [["face", "Person"], ["skin", "Skin"], ["eyes", "Eyes"], ["beard", "Beard"]],
	"Hair": [["hair", "Style"], ["hair_c", "Colour"]],
	"Hats": [["hat", "Style"], ["hat_c", "Colour"], ["hat_2", "Second colour"], ["hat_b", "Brand"]],
	"Top": [["top", "Style"], ["top_c", "Colour"], ["top_p", "Pattern"], ["top_2", "Second colour"], ["top_b", "Brand"]],
	"Legs": [["legs", "Style"], ["legs_c", "Colour"], ["legs_2", "Stripe"]],
	"Gloves": [["glove", "Wear"], ["glove_c", "Colour"], ["glove_b", "Brand"]],
	"Shoes": [["shoes", "Style"], ["shoes_c", "Colour"], ["shoes_2", "Second colour"], ["shoes_b", "Brand"]],
	"Glasses": [["glasses", "Style"], ["glasses_c", "Frame"]],
	"Extras": [["ears", "Ears"], ["neck", "Neck"], ["wrist", "Wrists"], ["extra_c", "Colour"]],
	"Costumes": [["costume", "Dress up"]]}
var look := Look.new()
var figure: Figure = Hero.new()
var tab := "Face"
var turn := .45
var near := 1.0
var _hud: Hud
var _was := {0: {face = 0, hair = 3, beard = 0, height = 23}, 1: {face = 12, hair = 10, beard = 0, height = 12}} ## what a golfer of the other sex gets, or had before
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _pic := TextureRect.new()
var _tabs := {}
var _rows: VBoxContainer
var _t := 0.0
var _eye := Vector3(0, 1.0, 3.6) ## height looked at, and how far away
var _shaft: MeshInstance3D
var _grip: MeshInstance3D
var _head: Node3D

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color("2c352d")
	visible = false

func _ready() -> void:
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_4X
	_view.gui_disable_input = true
	add_child(_view)
	_pic.texture = _view.get_texture()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pic.mouse_filter = Control.MOUSE_FILTER_STOP
	_pic.gui_input.connect(_drag)
	add_child(_pic)
	_studio()
	var side := MarginContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	for s: String in ["left", "top", "bottom"]: side.add_theme_constant_override("margin_" + s, 40)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 540
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(v)
	var head := _hud._label(36, 600, Hud.PALE)
	head.text = "Your golfer"
	v.add_child(head)
	var t := HFlowContainer.new()
	t.add_theme_constant_override("h_separation", 3)
	v.add_child(t)
	for n: String in TABS:
		var b := _choice(n, func() -> void: open_tab(n))
		for s: String in ["normal", "hover", "pressed", "focus"]:
			var x: StyleBoxFlat = b.get_theme_stylebox(s)
			x.content_margin_left = 8; x.content_margin_right = 8
		t.add_child(b)
		_tabs[n] = b
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_rows)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	v.add_child(low)
	var ok := _hud._button("Done", Hud.MAIN)
	ok.pressed.connect(close)
	low.add_child(ok)
	var any := _hud._button("Surprise me")
	any.pressed.connect(func() -> void:
		look.shuffle()
		_changed())
	low.add_child(any)
	var tip := _hud._label(15, 500, Hud.PALE)
	tip.text = "Drag to turn, scroll to zoom"
	tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	tip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip.offset_right = -30; tip.offset_bottom = -24
	add_child(tip)

func _studio() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("77836f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aebccb")
	env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6
	env.ssao_enabled = true
	env.ssao_radius = .25
	env.ssao_intensity = 2
	var we := WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	for q: Array in [[Vector3(-1.2, -1.1, -1.0), Color(1, .90, .76), 2.0, true], [Vector3(1.6, -.4, -.5), Color(.72, .84, 1), .55, false], [Vector3(.3, -.7, 1.5), Color(1, .88, .7), 1.3, false]]:
		var l := DirectionalLight3D.new()
		l.basis = Basis.looking_at(q[0])
		l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		l.directional_shadow_max_distance = 7
		l.shadow_bias = .01; l.shadow_normal_bias = 1.6
		_view.add_child(l)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = .85; floor_mesh.bottom_radius = .88; floor_mesh.height = .05; floor_mesh.radial_segments = 64
	var o := MeshInstance3D.new()
	o.mesh = floor_mesh
	var turf := World.plain(Color("5d7d45"), 1)
	turf.albedo_texture = load("res://assets/textures/turf_mown.png")
	turf.uv1_scale = Vector3(3, 3, 3)
	o.material_override = turf
	o.position.y = -.026
	_view.add_child(o)
	_view.add_child(_cam)
	_cam.fov = 30
	_view.add_child(figure)
	_shaft = MeshInstance3D.new(); _shaft.mesh = Golfer.tube(.0078, .0047); _shaft.material_override = World.plain(Color("c9cccb"), .24, .8)
	_grip = MeshInstance3D.new(); _grip.mesh = Golfer.tube(.0148, .0106, .28); _grip.material_override = World.plain(Color("1b1d1e"), .92)
	_head = load("res://assets/meshes/club_6.scn").instantiate()
	for n: Node3D in [_shaft, _grip, _head]: figure.add_child(n)

func _choice(text: String, then: Callable) -> Button:
	var b := _hud._button(text)
	b.add_theme_font_size_override("font_size", 16)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var x: StyleBoxFlat = b.get_theme_stylebox(s)
		x.content_margin_left = 12; x.content_margin_right = 12; x.content_margin_top = 7; x.content_margin_bottom = 7
	b.pressed.connect(then)
	return b

## Shows which one of a row is chosen.
func _mark(b: Button, on: bool) -> void:
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Hud.PALE if on else Color(Hud.PALE, .10)
	b.add_theme_color_override("font_color", Hud.INK if on else Hud.PALE)
	b.add_theme_color_override("font_focus_color", Hud.INK if on else Hud.PALE)

func open(l: Look) -> void:
	look = Look.from(l.pack())
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_viewport().disable_3d = true # the course behind it is covered, and is most of the work
	turn = .45
	near = 1
	_eye = Vector3(0, .95, 4.4)
	figure.wear(look)
	open_tab("Face")
	_tabs.Face.grab_focus()

func close() -> void:
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d = false
	done.emit(look)

func _changed() -> void:
	figure.wear(look)
	open_tab(tab)

func open_tab(n: String) -> void:
	if tab != n: near = 1
	tab = n
	for k: String in _tabs: _mark(_tabs[k], k == n)
	var was := get_viewport().gui_get_focus_owner()
	var spot: Array = was.get_meta("spot", []) if was else []
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for r: Array in ROWS[n]:
		var k: String = r[0]
		if look.v.costume and (n in ["Top", "Legs"] and k in ["top", "legs"] or n in ["Hair", "Hats"] and k in ["hair", "hat"] and look.v.costume > 1):
			var why := _hud._label(16, 500, Hud.PALE)
			why.text = "Covered by your costume"
			_rows.add_child(why)
		if k == "legs" and look.mesh("top") == "dress":
			var say := _hud._label(16, 500, Hud.PALE)
			say.text = "The golf dress has its own shorts"
			_rows.add_child(say)
			break
		if k == "glasses_c" and not look.v.glasses in [1, 2, 6, 7, 8] or k == "extra_c" and not (look.v.neck > 1 or look.v.wrist): continue
		if k == "hat_2" and not look.v.hat in [1, 2, 3, 4, 5] or k in ["hat_c", "hat_b"] and (not look.v.hat or look.v.hat > 6) or k == "legs_2" and look.v.legs in [1, 3] or k in ["glove_c", "glove_b"] and not look.v.glove: continue # nothing to colour
		var l := _hud._label(16, 600, Hud.PALE)
		l.text = r[1]
		_rows.add_child(l)
		if k in ["height", "weight"]:
			_body_row(k, l, r[1], spot == [k])
			continue
		var f := HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 5)
		f.add_theme_constant_override("v_separation", 6)
		_rows.add_child(f)
		if k == "wrist" and look.v.wrist and look.long() and not look.v.costume or k == "neck" and look.v.costume and (look.v.neck or look.v.wrist) or k == "ears" and look.v.ears and look.v.costume > 1:
			var hid := _hud._label(16, 500, Hud.PALE)
			hid.text = "Covered by your sleeves" if k == "wrist" else "Covered by your costume"
			_rows.add_child(hid)
		var some: Array = look.faces() if k == "face" else look.styles() if k == "hair" else range(look.many(k))
		for i: int in some:
			var pick := func() -> void:
				if k == "sex" and look.v.sex != i:
					for part: String in _was[i]: _was[look.v.sex][part] = look.v[part]
					look.v.merge(_was[i], true)
				look.v[k] = i
				_changed()
			var b: Button
			if Look.ALL[k][0][i] is Color: b = _swatch(Look.ALL[k][0][i], look.v[k] == i, pick)
			else:
				b = _choice(str(some.find(i) + 1) if k == "face" else Look.ALL[k][0][i], pick)
				_mark(b, look.v[k] == i)
			b.set_meta("spot", [k, i])
			f.add_child(b)
			if spot == [k, i]: b.grab_focus()

## Height or weight: a slider, with what it comes to above it.
func _body_row(k: String, l: Label, title: String, focus: bool) -> void:
	var s := _hud._slider(look.many(k) - 1, 1)
	s.set_value_no_signal(look.v[k])
	s.set_meta("spot", [k])
	s.custom_minimum_size = Vector2(420, 40)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rows.add_child(s)
	l.set_meta("say", func() -> void: l.text = "%s: %s" % [title, look.height_text() if k == "height" else look.weight_text()])
	l.get_meta("say").call()
	s.focus_entered.connect(func() -> void: l.modulate = Color("e8c069"))
	s.focus_exited.connect(func() -> void: l.modulate = Color.WHITE)
	s.value_changed.connect(func(to: float) -> void:
		look.v[k] = int(to)
		figure.shape(look)
		for c in _rows.get_children(): if c.has_meta("say"): c.get_meta("say").call()) # somebody taller weighs more
	s.drag_ended.connect(func(_moved: bool) -> void: figure.wear(look)) # the hands are made to measure
	if focus: s.grab_focus()

func _swatch(c: Color, on: bool, then: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(28, 28)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var x := StyleBoxFlat.new()
		x.bg_color = c
		x.draw_center = s != "focus"
		x.set_corner_radius_all(14)
		x.set_border_width_all(3 if on else 2 if s != "normal" else 0)
		x.border_color = Color("e8c069") if on else Hud.PALE
		b.add_theme_stylebox_override(s, x)
	b.pressed.connect(then)
	return b

func _drag(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: turn += e.relative.x * .01
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		near = clampf(near * (.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), .5, 2.4)

func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	var size_now := Vector2i(Vector2(get_window().size))
	if _view.size != size_now: _view.size = size_now
	var want: Array = TABS[tab]
	var far: float = want[2] * near / tan(deg_to_rad(15)) * .5
	var low := clampf((near - 1) / 1.4, 0, 1)
	_eye = _eye.lerp(Vector3(0, lerpf(want[1] * (1.0 if tab == "Body" else figure.tall), .95, low), far), 1 - exp(-dt * 7))
	# the golfer stands in the middle of what the choices leave free
	var room := size.x if size.x > 0 else 1.0
	var aside := (570 / room) * tan(deg_to_rad(15)) * _view.size.aspect() * _eye.z
	_cam.position = Vector3(-aside, _eye.y + _eye.z * .05, _eye.z)
	_cam.look_at(Vector3(-aside, _eye.y, 0))
	figure.rotation.y = PI + turn
	var held := figure.ease(_t, Vector3(sin(_t * .23) * .15, -.02, -1).normalized())
	var y := held.basis.y
	var tip := held.origin - y * minf(.86, (held.origin.y - .02) / y.y)
	Golfer.between(_shaft, tip, held.origin + y * .12)
	_grip.transform = Transform3D(Golfer.along(y), held.origin)
	_head.transform = Transform3D(Figure.frame(Vector3(0, 0, -1), y) * Basis.from_scale(Vector3(1, 1, -1 if look.lefty() else 1)), tip)
