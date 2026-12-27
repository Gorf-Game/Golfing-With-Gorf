class_name Figure extends Node3D
## A golfer's body, dressed in a Look. The parts are made by tools/figure.py; they hang on simple bones, which put() lays out from where the hips, hands and feet should be.
enum {TRUNK, HEAD, UPPER_L, FORE_L, UPPER_R, FORE_R, THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R}
const HIP_Y := .941
const HEAD_Y := 1.663
const POKE := .036 ## how far the head is ahead of the shoulders: the neck leans that much
const ARM := Vector3(.4226, -.9063, 0)
const UPPER := .29
const FORE := .215 ## elbow to wrist
const LEG := .418
const WRIST := Vector3(-.0231, .0648, .0603) ## in a right hand that grips, or hangs loose; printed by tools/hands.py
const UP_ARM := Vector3(.191, .623, .759) ## the way its forearm comes from
const BACK := Vector3(-.974, -.05, .222) ## the way the back of it faces
const BROWS := [1.0, 1.0, 1.0, .75, 1.1, 1.0, .8, 1.0, .75, 1.0, .6, .7, .70, .85, .70, .75, .80, .70] ## how heavy they are on each face
const AGE := [.25, .45, .60, .05, .45, .30, .05, .20, .10, .25, .85, 1.0, .03, .05, .05, .25, .30, .45] ## how lined each face is
const EYES := [.0294, .0294, .0294, .0287, .0294, .0294, .0287, .0293, .0278, .0294, .0288, .0293, .0288, .0288, .0278, .0285, .0288, .0288] ## how far each face's eyes are from the middle
const EARS: Array[Vector3] = [Vector3(0.0794, 0.0127, 0.0146), Vector3(0.0818, 0.0134, 0.015), Vector3(0.0801, 0.0141, 0.0152), Vector3(0.081, 0.0088, 0.0033), Vector3(0.0791, 0.0133, 0.0149), Vector3(0.0796, 0.0114, 0.0139), Vector3(0.0793, 0.0004, 0.0081), Vector3(0.078, 0.0134, 0.0102), Vector3(0.0803, 0.009, -0.0017), Vector3(0.0792, 0.0129, 0.014), Vector3(0.0797, 0.0062, 0.0114), Vector3(0.0811, 0.015, 0.0152), Vector3(0.0788, 0.012, 0.0044), Vector3(0.0794, 0.008, 0.0047), Vector3(0.0799, 0.005, 0.0063), Vector3(0.0801, 0.0075, 0.0078), Vector3(0.0783, 0.0056, 0.0045), Vector3(0.0802, 0.0079, 0.0052)] ## where glasses rest on each face's ears; EYES, EARS and WIDE are printed by tools/heads.py
const WIDE := [0.0695, 0.078, 0.0711, 0.0754, 0.0708, 0.0707, 0.0751, 0.075, 0.0769, 0.0706, 0.0745, 0.0713, 0.0812, 0.0788, 0.0761, 0.0745, 0.0791, 0.075] ## how wide each head is on the way there
const LAYERS := 14
var look := Look.new()
var tall := 1.0 ## against the standard golfer
var fat := 0.0 ## -1 slim, 1 heavy
var woman := false
const TIES := {ponytail = Vector3(0, .045, .121), low = Vector3(0, -.026, .112), plait = Vector3(0, -.022, .110)} ## where tools/hair.py ties a tail
var _tail: ShaderMaterial ## hair that hangs down the back
var _round: Array[ShaderMaterial] = [] ## the clothes that go over the belly
var head := Node3D.new()
var hands: Array[Node3D] = [Node3D.new(), Node3D.new()] ## left, right
var _cuffs: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _bones := Skeleton3D.new()
var _skin: Skin
var _worn: Array[Node] = []
static var _meshes := {}

static func part(name: String) -> Mesh:
	if not _meshes.has(name):
		var m: ArrayMesh = load("res://assets/figure/%s.res" % name)
		_meshes[name] = _thinner(m) if name.begins_with("beard") or name.begins_with("hair") and name != "hair_buzz" else _plainer(m)
	return _meshes[name]

## With simpler versions for further away, which the engine changes to by itself.
static func _plainer(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var how := mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var m := ImporterMesh.new()
	m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", how)
	m.generate_lods(60, 25, [])
	var lods := {}
	for i in m.get_surface_lod_count(0): lods[m.get_surface_lod_size(0, i)] = m.get_surface_lod_indices(0, i)
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, how)
	return o

## Hair, with fewer and fewer of its ribbons further away. shaders/strands.gdshader makes those that are left wider: the distances are there too.
static func _thinner(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var starts := PackedInt32Array() # where each ribbon begins: they share no points
	var top := -1
	for i in range(0, idx.size(), 3):
		if idx[i] > top and idx[i + 1] > top and idx[i + 2] > top: starts.append(i)
		top = maxi(top, maxi(idx[i], maxi(idx[i + 1], idx[i + 2])))
	starts.append(idx.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lods := {}
	for q: Array in [[2, 5.0], [4, 11.0], [8, 24.0]]:
		var few := PackedInt32Array()
		for n in (starts.size() - 1) / int(q[0]): # one of every few that follow each other, so no part goes bare
			var c: int = n * q[0] + rng.randi_range(0, q[0] - 1)
			few.append_array(idx.slice(starts[c], starts[c + 1]))
		lods[q[1] / World.LOOKS_SAME] = few
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return o

static func skin(l: Look, nails := false) -> ShaderMaterial:
	return World.shader_mat("skin", {tone = l.shade("skin"), nails = 1.0 if nails else 0.0, pores = load("res://assets/textures/skin.png")})

## What things are made of: the picture of tools/weaves.py, how wide it is in metres, how strongly the threads stand out, and how much it creases.
const STUFF := {"jersey": [.016, .8, .9], "pique": [.0144, .8, .85], "wool": [.036, .8, .55], "twill": [.0128, .8, 1.0], "tweed": [.072, .9, 0.0], "leather": [.024, 1.4, 0.0], "fleece": [.030, .5, 1.1], "canvas": [.0128, .8, 0.0]}
const TOPS := {"polo": "pique", "tee": "jersey", "long": "jersey", "jumper": "wool", "vest": "wool", "hoodie": "fleece", "sleeveless": "pique", "fitted": "pique", "dress": "pique"}
const HATS := {"cap": ["twill", 3], "visor": ["twill", 3], "bucket": ["canvas", 7], "beanie": ["wool", 0], "flat": ["tweed", 4]}

## made: where its seams run, see shaders/cloth.gdshader.
static func cloth(main: Color, green := Color.WHITE, red := Color.WHITE, blue := Color.WHITE, stuff := "jersey", made := 0) -> ShaderMaterial:
	var s: Array = STUFF[stuff]
	return World.shader_mat("cloth", {"main": main, "green": green, "red": red, "blue": blue, "leather": stuff == "leather", "span": s[0], "deep": s[1], "folds": s[2], "made": made,
		"stuff": load("res://assets/textures/weave_%s.png" % ("twill" if stuff == "canvas" else stuff)), "creases": load("res://assets/textures/creases.png")})

static func top_cloth(l: Look) -> ShaderMaterial:
	var m := cloth(l.shade("top_c"), l.shade("top_2"), Color.WHITE, Color.WHITE, TOPS[l.mesh("top")], {"polo": 8, "sleeveless": 8, "fitted": 8, "dress": 8, "vest": 9, "hoodie": 10}.get(l.mesh("top"), 1))
	m.set_shader_parameter("pattern", l.v.top_p)
	Brand.put(m, "top", l.v.top_b, l.shade("top_c"))
	return m

## Puts a hand, bare or gloved, on a node. Both are modelled as right hands: the left is a reflection.
static func make_hand(to: Node3D, pose: String, l: Look, left: bool, own := true) -> void:
	var glove := l.gloved(0 if left else 1)
	var h := MeshInstance3D.new()
	h.set_meta("pose", pose)
	h.mesh = part("hand_" + pose)
	h.material_override = cloth(l.shade("glove_c"), Color.WHITE, l.shade("glove_c"), l.shade("glove_c"), "leather", 5) if glove else skin(l, true)
	if glove: Brand.glove(h.material_override, pose, l.v.glove_b, l.shade("glove_c"), left, own)
	h.scale = Vector3(-1 if left else 1, 1, 1) * l.hand()
	to.add_child(h)

static func _cuff_cloth(l: Look) -> ShaderMaterial:
	var c := l.shade("glove_c")
	return cloth(c.darkened(.25) if c.get_luminance() > .25 else c.lightened(.2), Color.WHITE, Color.WHITE, Color.WHITE, "leather")

## The end of a glove, on the forearm: the wrist is at nought.
static func make_cuff(to: Node3D, l: Look) -> void:
	_add_tube(to, [Vector2(.0205, -.018), Vector2(.0243, -.004), Vector2(.0252, .006), Vector2(.0262, .024), Vector2(.0268, .0255), Vector2(.0262, .027), Vector2(.0238, .0275)], cloth(l.shade("glove_c"), Color.WHITE, Color.WHITE, Color.WHITE, "leather"), 1.0, false)
	_add_tube(to, [Vector2(.0250, .0070), Vector2(.0268, .0076), Vector2(.0274, .0210), Vector2(.0258, .0216)], _cuff_cloth(l), 1.0, false) # the strap
	for c in to.get_children().slice(-2): c.scale = Vector3(l.hand(), 1, l.hand())

## An arm as you see your own: from the wrist, at nought, up past the shoulder. The profile is half the width at each length.
static func make_arm(to: Node3D, l: Look) -> void:
	_add_tube(to, [Vector2(.001, -.0235), Vector2(.013, -.0215), Vector2(.0205, -.013), Vector2(.0235, .0), Vector2(.0255, .04), Vector2(.034, .12), Vector2(.040, .18), Vector2(.0385, .24), Vector2(.043, .33), Vector2(.050, .46), Vector2(.052, 1.2)], skin(l), l.thick())
	var m := top_cloth(l)
	m.set_shader_parameter("made", 0)
	m.set_shader_parameter("many", 0) # the marks are on the chest and the back
	if l.long():
		_add_tube(to, [Vector2(.026, .008), Vector2(.0325, .010), Vector2(.0335, .034), Vector2(.0335, .038), Vector2(.041, .046), Vector2(.049, .16), Vector2(.053, .25), Vector2(.060, .42), Vector2(.064, 1.2)], m, l.thick())
	elif l.sleeve() > .01: # not a bare shoulder
		var up := Vector2(0, .155 - l.sleeve())
		_add_tube(to, [Vector2(.048, .325), Vector2(.061, .327), Vector2(.062, .346), Vector2(.0615, .350), Vector2(.064, .44), Vector2(.066, 1.2)].map(func(p: Vector2) -> Vector2: return p + up), cloth(l.shade("top_2"), Color.WHITE) if l.mesh("top") == "vest" else m, l.thick())

static func _add_tube(to: Node3D, line: Array, mat: Material, thick := 1.0, uneven := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA8_SNORM)
	const N := 28
	for p: Vector2 in line:
		for i in N + 1:
			var a := i * TAU / N
			var r := p.x * (1 + (thick - 1) * lerpf(.35, 1, smoothstep(0, .15, p.y))) * (1 + (.025 if uneven else .008) * sin(p.y * 47 + a * 2) * sin(a * 3 + p.y * 20)) # not quite round
			st.set_smooth_group(0)
			st.set_uv(Vector2(sin(a) * p.x, p.y)) # the same threads as on the body
			st.set_uv2(Vector2(cos(a) * p.x, 0))
			st.set_color(Color.BLACK)
			st.set_custom(0, Color(sin(a), 0, cos(a)))
			st.add_vertex(Vector3(sin(a) * r * 1.06, p.y, cos(a) * r * .94))
	for k in line.size() - 1:
		for i in N:
			var a := k * (N + 1) + i
			for j: int in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]: st.add_index(j)
	st.generate_normals()
	var o := MeshInstance3D.new()
	o.mesh = st.commit()
	o.material_override = mat
	to.add_child(o)

func _init() -> void:
	add_child(_bones)
	add_child(head)
	for h in hands + _cuffs: add_child(h)
	for i in 12:
		_bones.add_bone(["trunk", "head", "upper_l", "fore_l", "upper_r", "fore_r", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"][i])
		_bones.set_bone_rest(i, _rest(i))
	_bones.reset_bone_poses()
	_skin = _bones.create_skin_from_rest_transforms()

static func _rest(i: int) -> Transform3D:
	if i == TRUNK: return Transform3D(Basis.IDENTITY, Vector3(0, HIP_Y, 0))
	if i == HEAD: return Transform3D(Basis.IDENTITY, Vector3(0, HEAD_Y, 0))
	var right := i in [UPPER_R, FORE_R, THIGH_R, SHIN_R, FOOT_R]
	var m := Vector3(1 if right else -1, 1, 1)
	if i in [UPPER_L, UPPER_R]: return Transform3D(_along(ARM * m, Vector3.BACK), Vector3(.185, HIP_Y + .485, 0) * m)
	if i in [FORE_L, FORE_R]: return Transform3D(_along(ARM * m, Vector3.BACK), (Vector3(.185, HIP_Y + .485, 0) + ARM * UPPER) * m)
	var at := [Vector3(.088, .911, 0), Vector3(.094, .493, 0), Vector3(.100, .075, 0)]
	if i in [THIGH_L, THIGH_R]: return Transform3D(_along((at[1] - at[0]) * m, Vector3.BACK), at[0] * m)
	if i in [SHIN_L, SHIN_R]: return Transform3D(_along((at[2] - at[1]) * m, Vector3.BACK), at[1] * m)
	return Transform3D(Basis.IDENTITY, at[2] * m)

## A bone that points along d, with its back towards a given side.
static func _along(d: Vector3, back: Vector3) -> Basis:
	var y := -d.normalized()
	var x := y.cross(back).normalized()
	return Basis(x, y, x.cross(y))

func _add(name: String, mat: Material, to: Node3D = _bones) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = part(name)
	o.material_override = mat
	to.add_child(o)
	if to == _bones:
		o.skin = _skin
		o.skeleton = NodePath("..")
	_worn.append(o)
	return o

## Hair: the same shape a few times over, each a little further out. See shaders/hair.gdshader.
func _fur(name: String, how: Dictionary, layers := LAYERS) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = part(name)
	many.instance_count = layers
	for i in layers: many.set_instance_transform(i, Transform3D.IDENTITY)
	var o := MultiMeshInstance3D.new()
	o.multimesh = many
	how.layers = float(layers)
	o.material_override = World.shader_mat("hair", how)
	o.extra_cull_margin = .1
	head.add_child(o)
	_worn.append(o)

## The arms of glasses, from the frame to the top of each ear and down behind it.
func _arms_of_glasses(face: int) -> void:
	var ear: Vector3 = EARS[face]
	var line := Curve3D.new()
	line.bake_interval = .004
	line.add_point(Vector3(.0625, .0068, -.0830), Vector3.ZERO, Vector3(.0022, .0002, .014))
	line.add_point(Vector3(clampf(WIDE[face] - .0005, .0725, ear.x - .0015), .0090, -.0250), Vector3(-.0028, -.0006, -.016), Vector3(.0018, .0008, .012))
	line.add_point(ear, Vector3(0, -.0004, -.016), Vector3(-.0002, .0003, .007))
	line.add_point(ear + Vector3(-.0010, -.0200, .0150), Vector3(.0002, .008, -.003), Vector3.ZERO)
	var at := line.get_baked_points()
	var st := SurfaceTool.new()
	for e: float in [-1, 1]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in at.size():
			var d := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized()
			var u := d.cross(Vector3.RIGHT).normalized()
			var r := .0017 if i < at.size() - 1 else .0004
			for k in 9:
				var n := u * cos(k * TAU / 8) * 1.35 + Vector3.RIGHT * sin(k * TAU / 8) * .8
				st.set_normal(n.normalized() * Vector3(e, 1, 1))
				st.add_vertex((at[i] + n * r) * Vector3(e, 1, 1))
		for i in at.size() - 1:
			for k in 8:
				var a := i * 9 + k
				for j: int in ([a, a + 9, a + 1, a + 1, a + 9, a + 10] if e > 0 else [a, a + 1, a + 9, a + 1, a + 10, a + 9]): st.add_index(j)
		var o := MeshInstance3D.new()
		o.mesh = st.commit()
		var m := World.plain(Color("1d1c1b"), .3)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		o.material_override = m
		head.add_child(o)
		_worn.append(o)

## Takes on the height and weight of a look.
func shape(l: Look) -> void:
	tall = l.tall()
	fat = l.fat()
	woman = l.woman()
	for m in _round: m.set_shader_parameter("spine", tall); m.set_shader_parameter("poke", POKE * tall); m.set_shader_parameter("belly", fat); m.set_shader_parameter("woman", 1.0 if woman else 0.0)
	for m: Node in _worn:
		if m is GeometryInstance3D and m.material_override is ShaderMaterial: m.material_override.set_shader_parameter("cheeks", fat); m.material_override.set_shader_parameter("woman", 1.0 if woman else 0.0)

func wear(l: Look) -> void:
	look = l
	for o in _worn: o.queue_free()
	_worn.clear()
	_tail = null
	for h in hands + _cuffs:
		for c in h.get_children(): c.queue_free()
	_add("face_%d" % l.v.face, World.shader_mat("face", {tone = l.shade("skin"), beard = l.shade("hair_c"), brow = l.shade("hair_c").lerp(Color("2a1d15"), .4), stubble = 1.0 if l.v.beard == 1 else 0.0, brows = BROWS[l.v.face], map = load("res://assets/textures/face.png"), hairs = load("res://assets/textures/beard.png"),
		age = AGE[l.v.face], grown = maxi(0, 5 - l.v.beard) if l.v.beard > 1 else 0, lines = load("res://assets/textures/lines.png"), pores = load("res://assets/textures/skin.png")}))
	if not l.long():
		var bare := skin(l)
		bare.set_shader_parameter("sleeve", l.sleeve())
		_add("arms", bare)
	if l.v.hair:
		var under := 0.0 if not l.v.hat else .5 if l.mesh("hat") == "visor" else 1.0
		var loose := l.mesh("hair") != "buzz"
		var room := Vector3(.0905, .108, .1120) if l.mesh("hat") == "beanie" else Vector3(.0790, .092, .1000) if l.mesh("hat") == "bucket" else Vector3(.0840, .095, .1000) if l.v.hat == 2 else Vector3(.0880, .102, .1105)
		var inside := .085 if l.v.hat in [1, 2] else .066 # a cap is open at the back
		_fur("hair_buzz", {tint = l.shade("hair_c") * (.9 if loose else 1.0), pressed = under, room = room, inside = inside, len = .0012 if loose else .0022, whorl = Vector3(0, .10, .035), under = 1.0 if loose else 0.0}, 2 if loose else LAYERS)
		if loose:
			var o := _add("hair_" + l.mesh("hair"), World.shader_mat("strands", {tint = l.shade("hair_c"), pressed = under, room = room, inside = inside, hairs = load("res://assets/textures/strands.png")}), head)
			if TIES.has(l.mesh("hair")):
				_tail = o.material_override
				_tail.set_shader_parameter("tie", TIES[l.mesh("hair")])
			o.visibility_range_end = 45 # from there on only what is under it shows
			if l.mesh("hair") in ["short", "parting", "curly"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # what is under it has nearly the same shadow, for a fraction of the work
	if l.v.beard > 1:
		var how := {tint = l.shade("hair_c"), beard = 5 - l.v.beard}
		_fur("fuzz_%d" % l.v.face, how.merged({tint = how.tint * .85, len = .0030, under = 1.0, hairs = load("res://assets/textures/beard.png")}, true), 2)
		var o := _add("beard_%d" % l.v.face, World.shader_mat("strands", how.merged({hairs = load("res://assets/textures/strands.png")})), head)
		o.visibility_range_end = 15; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e: float in [-1, 1]:
		var s := SphereMesh.new()
		s.radius = .0141; s.height = .0282; s.radial_segments = 32; s.rings = 18
		var o := MeshInstance3D.new()
		o.mesh = s
		o.material_override = World.shader_mat("eye", {iris = l.shade("eyes")})
		o.position = Vector3(e * EYES[l.v.face], .004, -.0665)
		head.add_child(o)
		_worn.append(o)
	if l.v.glasses:
		_add("glasses", World.plain(Color("1d1c1b"), .3), head)
		_arms_of_glasses(l.v.face)
		var g := World.plain(Color(.05, .05, .06, .93) if l.v.glasses == 2 else Color(.9, .95, 1, .10), .04, .3 if l.v.glasses == 2 else 0.0)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_add("lenses", g, head)
	if l.v.hat:
		var h := _add("hat_" + l.mesh("hat"), cloth(l.shade("hat_c"), l.shade("hat_2"), Color.WHITE, Color.WHITE, HATS[l.mesh("hat")][0], HATS[l.mesh("hat")][1]), head)
		var kind := l.mesh("hat")
		Brand.put(h.material_override, kind if kind in ["cap", "beanie"] else "low", l.v.hat_b, l.shade("hat_c"))
		if l.v.hat == 2: h.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, .10), Vector3(0, -.004, .022))
	var top := top_cloth(l)
	_add("top_" + l.mesh("top"), top)
	_round = [top]
	var legs := "dress" if l.mesh("top") == "dress" else l.mesh("legs") # a dress has shorts of its own
	if legs == "dress": top.set_shader_parameter("skirt", true)
	else:
		var bottom := cloth(l.shade("legs_c"), Color("3a281c"), Color.WHITE, Color("3a281c"), "twill", 0 if legs == "skort" else 2)
		bottom.set_shader_parameter("skirt", legs == "skort")
		_add("bottom_" + legs, bottom)
		_round.append(bottom)
	if legs in ["shorts", "skort", "dress"]:
		var bare := skin(l)
		bare.set_shader_parameter("hem", .60 if legs == "shorts" else .67)
		_add("legs", bare)
	if legs in ["shorts", "skort", "dress", "plus"]: _add("socks_long" if legs == "plus" else "socks_short", cloth(l.shade("top_c") if legs == "plus" else Look.CLOTH[0], Color.WHITE, Color.WHITE, Color.WHITE, "wool"))
	var pale := l.shade("shoes_c").get_luminance() > .5
	var shoes := _add("shoes_" + l.mesh("shoes"), cloth(l.shade("shoes_c"), l.shade("shoes_2"), Color("f0ede4") if l.mesh("shoes") != "golf" else l.shade("shoes_2").lerp(Color("e8e2d4"), .55), l.shade("shoes_2") if l.mesh("shoes") != "golf" else Color("f0ede4") if not pale else Color("d8d2c4"), "leather", 6))
	Brand.put(shoes.material_override, "saddles" if l.mesh("shoes") == "golf" else "shoes", l.v.shoes_b, l.shade("shoes_c"))
	for i in 2:
		make_hand(hands[i], "grip", l, i == 0, false)
		make_hand(hands[i], "carry", l, i == 0, false)
		make_hand(hands[i], "rest", l, i == 0, false)
		if l.gloved(i): make_cuff(_cuffs[i], l)
	holding(true, true)
	shape(l)

func _bone(i: int, basis: Basis, at: Vector3) -> void:
	_bones.set_bone_pose(i, Transform3D(basis, at - _bones.position))

## Lays two bones from a towards b and returns where the end really gets to.
func _limb(first: int, a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3, back: float, thick: float, thin: float) -> Vector3:
	var d := b - a
	var l := clampf(d.length(), absf(l1 - l2) + .001, l1 + l2 - .001)
	d = d.normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2 * l1 * l), -1, 1)
	var p := (pole - d * pole.dot(d)).normalized()
	var j := a + d * c * l1 + p * sqrt(1 - c * c) * l1
	var end := a + d * l
	_bone(first, _along(j - a, p * back) * Basis.from_scale(Vector3(thick, tall, thick)), a)
	_bone(first + 1, _along(end - j, p * back) * Basis.from_scale(Vector3(thin, tall, thin)), j)
	return end

static func frame(x: Vector3, u: Vector3) -> Basis:
	var z := x.cross(u).normalized()
	return Basis(u.cross(z), u, z).orthonormalized()

## Whether each hand (left, right) holds something, or hangs loose. how: "grip" with the thumb down the shaft, "carry" closed round it.
func holding(l: bool, r: bool, how := "grip") -> void:
	for i in 2:
		for h: Node3D in hands[i].get_children():
			if h.has_meta("pose"): h.visible = h.get_meta("pose") == (how if [l, r][i] else "rest")

## A loose hand at the end of an arm that comes from up, with its back to one side. e: -1 the left, 1 the right.
static func hang(up: Vector3, side: Vector3, e: float, at: Vector3) -> Transform3D:
	var m := Vector3(e, 1, 1)
	var a := (UP_ARM * m).normalized()
	var b := (BACK * m - a * a.dot(BACK * m)).normalized()
	up = up.normalized()
	side = (side - up * up.dot(side)).normalized()
	return Transform3D(Basis(up, side, up.cross(side)) * Basis(a, b, a.cross(b)).transposed(), at)

## Which way an elbow goes so that the wrist of a hand that holds something is as straight as it can be. or_: where it goes otherwise.
func elbow(hold: Transform3D, i: int, from: Vector3, or_: Vector3) -> Vector3:
	var m := Vector3(-1 if i == 0 else 1, 1, 1)
	var wrist := hold * (WRIST * m * look.hand())
	var line := (wrist - from).normalized()
	var usual := (or_ - line * or_.dot(line)).normalized()
	var best := wrist + hold.basis * (UP_ARM * m).normalized() * FORE - from
	best = (best - line * best.dot(line)).normalized()
	# no further round than a shoulder turns, and hardly at all with a straight arm, where it would only twist the sleeve
	var most := deg_to_rad(30) * smoothstep(0, .12, 1 - from.distance_to(wrist) / (UPPER + FORE))
	return usual.rotated(line, clampf(usual.signed_angle_to(best, line), -most, most))

## A hand whose grip lies along y (the thumb is at the lower end), with the forearm coming from a.
static func grip(y: Vector3, a: Vector3, at: Vector3) -> Transform3D:
	var x := y.cross(a)
	if x.length_squared() < 1e-4: x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)

## hip, lean: the bottom of the trunk and which way it goes. x: to the golfer's right, across the shoulders. gaze: where the golfer looks.
## feet: the ankles. holds: how each hand grips, see grip(). All of it is given for a golfer of standard size; this fits it to how tall and heavy they are.
## mode: FREE hands go along with the body, and holds is changed to where they really are; hands that HOLD stay where they are; SEATed, the hips do too.
enum {FREE, HOLD, SEAT}
func put(hip: Vector3, lean: Vector3, x: Vector3, gaze: Vector3, feet: Array[Vector3], toes: Vector3, holds: Array[Transform3D], knees: Vector3, elbows: Array[Vector3], mode := HOLD) -> void:
	var wide := (.90 if woman else 1.0) + fat * (.025 if fat > 0 else .07 if woman else .10) # the bones. What a body gains between them is in shaders/cloth.gdshader
	var deep := (.93 if woman else 1.0) + fat * .05
	var shoulder := .185 * tall * wide
	var hips := (.090 if woman else .088 * wide) + maxf(fat, 0) * .014
	var out := maxf(fat, 0) * .045 + (.022 if woman else 0.0) # what the arms hang clear of
	var high := .478 - maxf(fat, 0) * .024 - (.008 if woman else 0.0) # heavy shoulders slope more
	if mode != SEAT:
		var on := (feet[0] + feet[1]) / 2 - Vector3(0, .075, 0)
		var was := hip
		hip = on + (hip - on) * tall
		feet = [on + (feet[0] - on) * tall, on + (feet[1] - on) * tall]
		if mode == FREE:
			for i in 2: holds[i].origin = hip + (holds[i].origin - was) * tall + x * (-1 if i == 0 else 1) * (shoulder - .185 * tall + out)
	if mode != FREE: # too far to reach? then bend to it, half from the hips and half with the knees
		for k in 4:
			var want := Vector3.ZERO
			for i in 2:
				var e := -1.0 if i == 0 else 1.0
				var d := holds[i] * (WRIST * Vector3(e, 1, 1) * look.hand()) - (hip + lean * high * tall + x * e * shoulder)
				want += d.normalized() * maxf(0, d.length() - (UPPER + FORE) * tall * .995) * .6
			hip += want * .5 if mode == HOLD else Vector3(want.x, 0, want.z) * .5 # sitting, further forward on the seat
			lean = (lean * .485 * tall + want * .5).normalized()
			x = (x - lean * x.dot(lean)).normalized() if absf(x.dot(lean)) > .3 else x
	for m in _round:
		m.set_shader_parameter("lean", lean)
		m.set_shader_parameter("seated", 1.0 if mode == SEAT else 0.0)
		m.set_shader_parameter("across", frame(x, lean).x)
	_bones.position = hip # the bones are kept close to it: far from it, the smallest error in how a point is shared between bones pulls it out into a spike
	var trunk := frame(x, lean)
	_bone(TRUNK, trunk * Basis.from_scale(Vector3(tall * wide, tall, tall * deep)), hip)
	var s := hip + lean * .485 * tall
	var lx := gaze.cross(Vector3.UP).normalized()
	if lx.length_squared() < .5: lx = x
	var hs := lerpf(1, tall, .5) * (.965 if woman else 1.0)
	var hb := frame(lx, lx.cross(gaze).normalized())
	var neck := s + (lean * .10 - trunk.z * POKE) * tall
	head.transform = Transform3D(hb * Basis.from_scale(Vector3(hs * (1 + fat * .035), hs, hs)), neck + hb * Vector3(0, .137 * hs, 0))
	if _tail: _tail.set_shader_parameter("hang", hb.transposed() * -lean)
	_bone(HEAD, head.basis, head.position)
	var thick := look.thick()
	var fore := 1 + (thick - 1) * .6
	var thigh := look.thigh()
	var shoe := .93 if woman else 1.0
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		var foot := _limb(THIGH_L if i == 0 else THIGH_R, hip + (x * e * hips - lean * .03) * tall, feet[i], LEG * tall, LEG * tall, knees, -1, thigh, (.92 if woman else 1.0) * (1 + (thigh - 1) * .6))
		var tb := frame(toes.cross(Vector3.UP).normalized(), Vector3.UP)
		_bone(FOOT_L if i == 0 else FOOT_R, tb * Basis(Vector3.UP, -e * .16) * Basis.from_scale(Vector3.ONE * tall * shoe), foot - Vector3(0, .075 * tall * (1 - shoe), 0))
		var a := hip + lean * high * tall + x * e * shoulder
		var g := holds[i]
		var w := WRIST * Vector3(e, 1, 1) * look.hand()
		var end := _limb(UPPER_L if i == 0 else UPPER_R, a, g * w, UPPER * tall, FORE * tall, elbows[i], 1, thick, fore)
		hands[i].transform = Transform3D(g.basis, end - g.basis * w)
		_cuffs[i].transform = Transform3D(_bones.get_bone_pose(FORE_L if i == 0 else FORE_R).basis.orthonormalized(), end)

## Standing at ease, facing -z, with a club in the right hand. Returns how the club is held. A left-hander has it in the left.
func ease(t: float, gaze := Vector3.FORWARD) -> Transform3D:
	var sway := sin(t * 1.1)
	var breath := sin(t * 1.7) * .003
	var hip := Vector3(.008 * sway, .932 + breath, 0)
	var lean := Vector3(-.012 * sway, 1, .012 + breath).normalized()
	var x := Vector3(1, 0, .02 * sway).normalized()
	var up := Vector3.UP
	var c := 0 if look.lefty() else 1
	var e := 1.0 if c == 1 else -1.0
	var club := Vector3(.10 * e, -1, -1.1).normalized() # a wrist that is straight holds a club about 50 degrees from the arm
	var held := hip + Vector3(.285 * e, -.080, -.045)
	var holds: Array[Transform3D] = [hang(Vector3(.10 * e, 1, .10), Vector3(-e, 0, -.25), -e, hip + Vector3(-.262 * e, -.075, -.035)), grip(-club, Vector3.FORWARD, held)]
	holding(c == 0, c == 1, "carry")
	if c == 0: holds.reverse()
	var feet: Array[Vector3] = [Vector3(-.125, .075, .01), Vector3(.125, .075, -.01)]
	var elbows: Array[Vector3] = [Vector3(-.45, -.1, 1), Vector3(.55, -.1, 1)]
	put(hip, lean, x, gaze, feet, Vector3.FORWARD, holds, Vector3.FORWARD, elbows, FREE)
	return holds[c]
