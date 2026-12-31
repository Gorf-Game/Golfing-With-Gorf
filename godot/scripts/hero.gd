class_name Hero extends Figure
## A golfer in the bold, simple style. It takes the same orders as a Figure (put, holding, wear), so everything that poses golfers works with it unchanged.
## The models are made by tools/heroes/build.py and rig.py from the CC0 "Universal Base Characters" of Quaternius. They look along +z at rest, with their left at +x.
const CURL := {"grip": [[35, 82, 70], [66, 84, 75], [81, 70, 75], [82, 63, 67]], "carry": [[38, 88, 63], [62, 87, 75], [68, 81, 72], [58, 80, 64]], "rest": [[14, 20, 12], [20, 26, 16], [25, 30, 18], [30, 32, 20]], "pinch": [[34, 34, 22], [38, 38, 24], [42, 40, 26], [46, 42, 28]], "hold": [[30, 52, 34], [32, 54, 34], [34, 54, 34], [38, 54, 34]]} ## how far each joint of each finger bends, in degrees
const THUMB := {"grip": [Vector3(.94, -.13, -.30), Vector3(.93, -.12, .35), Vector3(.50, 0, .87)], "grip_woman": [Vector3(.84, -.37, -.41), Vector3(.95, -.30, .09), Vector3(.60, -.05, .80)], "carry": [Vector3(.84, -.45, .30), Vector3(.97, .06, 0), Vector3(.72, .69, -.05)], "rest": [Vector3(.70, -.35, .62), Vector3(.76, -.40, .50), Vector3(.82, -.42, .38)], "carry_woman": [Vector3(.72, -.66, .35), Vector3(.93, -.36, .08), Vector3(.95, .10, .10)], "pinch": [Vector3(.72, -.52, .46), Vector3(.86, -.46, .22), Vector3(.93, -.36, .06)], "hold": [Vector3(.60, -.72, .34), Vector3(.60, -.78, .10), Vector3(.62, -.78, 0)]} ## the way each joint of a left thumb points
const SIDE: Array[String] = ["l", "r"]
const HANG := .988 ## how much of its length an arm hangs down
const ROLL_OWN := .5 ## the same for your own hands
const ROLL := Vector2(.25, .75) ## how far a hand may turn round the grip: usually, and to save a wrist that would bend too much
const FINGERS := ["index", "middle", "ring", "pinky"]
const FAN := [7.0, 2.5, -2.5, -7.0] ## closed fingers lie against each other
const SLANT := {"grip": 30.0, "carry": 20.0} ## the club lies slantwise across the fingers, by this many degrees
const PALM := {"grip": Vector3(-.016, -.030, 0), "carry": Vector3(-.010, -.029, 0)} ## where it lies in the hand, from the middle of the knuckles
const SPLAY := {"grip": 22.0, "carry": 18.0} ## and the fingers turn at the knuckles by this much, to go square round it
## How each sex holds a club to swing it, at three slants, as tests/palm.gd fits it to the skin: where the club lies, how far the fingers turn and bend, and the way the thumb points.
static var SWING := [[{slant = 20.0, palm = Vector3(-0.0260, -0.0360, 0), splay = 12.0, curl = [[52.0, 80.0, 36.0], [73.0, 80.0, 40.0], [85.0, 67.0, 51.0], [73.0, 62.0, 44.0]], thumb = [Vector3(0.963, -0.139, 0.229), Vector3(0.612, -0.182, 0.769), Vector3(0.328, 0.078, 0.942)], over = [Vector3(0.942, -0.285, 0.175), Vector3(0.692, -0.465, 0.552), Vector3(0.684, 0.058, 0.727)]}, {slant = 36.0, palm = Vector3(-0.0260, -0.0400, 0), splay = 28.0, curl = [[52.0, 77.0, 41.0], [70.0, 77.0, 53.0], [86.0, 59.0, 50.0], [79.0, 56.0, 31.0]], thumb = [Vector3(0.998, -0.041, 0.049), Vector3(0.940, 0.012, 0.340), Vector3(0.516, -0.229, 0.825)], over = [Vector3(0.964, -0.209, 0.165), Vector3(0.894, -0.236, 0.380), Vector3(0.789, -0.506, 0.349)]}, {slant = 52.0, palm = Vector3(-0.0260, -0.0420, 0), splay = 28.0, curl = [[36.0, 66.0, 45.0], [57.0, 77.0, 53.0], [82.0, 60.0, 41.0], [85.0, 54.0, 22.0]], thumb = [Vector3(0.987, -0.140, -0.075), Vector3(0.999, 0.017, 0.052), Vector3(0.763, -0.095, 0.639)], over = [Vector3(0.970, -0.233, -0.074), Vector3(0.937, -0.304, 0.172), Vector3(0.885, -0.413, 0.214)]}], [{slant = 20.0, palm = Vector3(-0.0260, -0.0265, 0), splay = 12.0, curl = [[57.0, 82.0, 41.0], [88.0, 79.0, 37.0], [90.0, 69.0, 48.0], [83.0, 69.0, 47.0]], thumb = [Vector3(0.933, -0.272, 0.238), Vector3(0.792, -0.100, 0.602), Vector3(0.272, -0.050, 0.961)], over = [Vector3(0.880, -0.385, 0.277), Vector3(0.876, -0.366, 0.315), Vector3(0.629, -0.439, 0.641)]}, {slant = 36.0, palm = Vector3(-0.0260, -0.0265, 0), splay = 28.0, curl = [[57.0, 90.0, 48.0], [77.0, 84.0, 48.0], [90.0, 70.0, 45.0], [88.0, 67.0, 35.0]], thumb = [Vector3(0.984, -0.169, -0.049), Vector3(0.914, -0.125, 0.386), Vector3(0.502, -0.130, 0.855)], over = [Vector3(0.995, -0.090, -0.050), Vector3(0.857, -0.366, 0.362), Vector3(0.534, -0.764, 0.361)]}, {slant = 52.0, palm = Vector3(-0.0260, -0.0275, 0), splay = 28.0, curl = [[-5.0, 81.0, 41.0], [54.0, 89.0, 46.0], [89.0, 67.0, 42.0], [91.0, 64.0, 21.0]], thumb = [Vector3(0.946, -0.296, -0.133), Vector3(0.988, -0.045, 0.149), Vector3(0.714, -0.000, 0.700)], over = [Vector3(0.832, -0.523, -0.186), Vector3(0.988, -0.045, 0.149), Vector3(0.715, -0.663, 0.221)]}]]
var _slant := [38.0, 38.0] ## how slantwise the club lies in each hand now: it gives a little, so that the wrist need not
static var _kept: Array[PackedScene] = [null, null] ## the two models, so that they are read only once
var skel: Skeleton3D
var _at := {} ## where each joint is at rest
var _r0 := {} ## and how its bone lies
var _parent := {}
var _id := {}
var _order: Array[String] = []
var _rot := {} ## how far each bone is turned from rest
var _pos := {}
var _k := 1.0 ## how large the golfer is, against the model
var _body: Node3D
var _grips := [true, true]
var _how := "grip" ## with the thumb down the shaft, or "carry", closed round it
var ground := Callable() ## how high the ground is at x, z, for whoever does not stand on a flat floor
var _sole := 0.0 ## how thick the soles are left out of the model
var _plant: Array[Dictionary] = [{}, {}] ## where each foot stands
var missed := [0.0, 0.0] ## how far each wrist is from where it should be
var takes: Array[Dictionary] = [{}, {}] ## what each hand takes out: pose, where it belongs (see _spot) and how far it is there, 0 to 1
var kept_at: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY] ## and where that thing is now
var steps: Array[Dictionary] = [] ## on foot: what each foot does, see Gait. Empty: both stand flat where put() says
var arms: Array[Dictionary] = [] ## and each arm, with club: how far a club it carries points above the forearm
var middle := Vector3.INF ## and the point on the ground under the golfer
var hips := Vector2.ZERO ## and how the hips turn and drop against the chest
var _tips := {} ## where the finger tips are in a hand that holds such a thing
var _last: Array = [] ## what put() was last asked, to do it again when a hand lets go

func _init() -> void:
	super()
	_bones.visible = false

const HAT_PARTS := ["", "cap", "back", "visor", "bucket", "beanie", "flat", "frog", "viking", "propeller", "cone"]
const COSTUMES := ["", "ball", "banana", "frog"]
const BEARDS := ["", "", "moustache", "goatee", "beard"]
const FIXED := {"gold": Color("e0ad42"), "metal": Color("9aa3ab"), "horn": Color("efe4c8"), "green": Color("69a848"), "pale": Color("d3e2a4"), "white": Color("f7f4ec"), "ball": Color("f7f4ec"), "black": Color("17181a"), "dark": Color("33502a"), "pink": Color("ef9d9d"),
	"orange": Color("ee6a20"), "yellow": Color("f3c92f"), "cream": Color("f3e8bd"), "red": Color("d8402f"), "blue": Color("3a6fc0"), "brown": Color("5d4022"), "belt": Color("5a3420"), "sole": Color("efece4"), "sock": Color("f2efe6"), "frame": Color("232427"), "shade": Color("121416"), "amber": Color("5b3a20"), "mirror": Color("2f74b8"), "rose": Color("c8385c")}
const GLASSES := ["", "clear", "sun", "round", "roundsun", "aviator", "wrap", "cat", "heart"]
const EAR_PARTS := ["", "studs", "hoops", "pencil"]
const ROUND_NECK := ["", "chain", "medal", "scarf"]
const ON_WRIST := ["", "watch", "bands", "beads"]
## Each face, as how much of each change to the common one: jaw, chin, nose, lips, eyes, brow, cheeks, smile, length.
const SHAPES := ["jaw", "chin", "nose", "lips", "eyes", "brow", "cheek", "smile", "long"]
const FACES := [[0, 0, 0, 0, 0, 0, 0, 0, 0], [.7, .8, .5, -.4, -.3, 1, 0, -.5, .2], [-.6, .3, .9, 0, .1, .3, -.7, .2, 1.1], [0, 0, 0, 0, 0, 0, 0, 0, 0], [1.1, -.3, .8, .5, 0, .4, 1.1, .6, -.6], [-.4, -.5, -.4, .3, .8, -.6, .4, .8, -.3],
	[-.6, .5, -.4, .5, .6, -.4, -.4, .3, .5], [.4, 1.1, -.2, -.6, -.5, .8, -.6, -.3, .7], [.6, -.4, .5, 1, .2, 0, .9, .7, -.4], [-.2, .2, 1.3, .8, .2, 0, .5, .1, -.2], [.4, .2, .6, -.6, -.4, .3, .4, .4, .3], [.8, .5, 1.1, -.7, -.7, 1.2, -.3, .3, .5],
	[-.8, -.2, -.6, .2, 1, -.6, .1, .6, -.3], [.2, .6, .1, 1.2, 0, -.2, -.3, -.2, .3], [-.3, -.6, .3, .6, .5, -.3, 1.2, 1, -.6], [-1, .8, .2, -.3, -.2, .1, -.8, 0, 1], [.8, .1, -.3, .3, .4, .2, .2, -.5, -.1], [-.2, .3, .8, .1, -.4, .5, .6, .4, .5]]
const LIT := Vector3(.617, .312, .142) ## what the picture of the skin stands for
var _spin: MeshInstance3D ## the propeller
var _parts := {}
var _sex := -1

static func soft(c: Color) -> Color: # to go with the courses
	var g := c.get_luminance()
	return Color(c.lerp(Color(g, g, g), .20).lerp(Color(.62, .60, .52), .07) * .96, 1)

func _load() -> void:
	if _body: _body.free()
	_sex = 1 if woman else 0
	if not _kept[_sex]: _kept[_sex] = load("res://assets/heroes/%s.glb" % ("woman" if woman else "man"))
	_body = _kept[_sex].instantiate()
	add_child(_body)
	skel = _body.find_children("*", "Skeleton3D", true, false)[0]
	_at.clear(); _r0.clear(); _order.clear(); _id.clear(); _parent.clear(); _parts.clear()
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i); var t := skel.get_bone_global_rest(i)
		_id[n] = i; _at[n] = t.origin; _r0[n] = t.basis; _order.append(n)
		_parent[n] = skel.get_bone_name(skel.get_bone_parent(i)) if skel.get_bone_parent(i) >= 0 else ""
	for m: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = .6
		_parts[String(m.name)] = m
	_spin = _parts["hat_propeller_spin"] # it turns by itself, so it is not bent with the rest
	_parts.erase("hat_propeller_spin")
	_spin.skin = null; _spin.skeleton = NodePath(); _spin.owner = null; _spin.reparent(self, false)

func wear(l: Look) -> void:
	look = l
	tall = l.tall(); fat = l.fat(); woman = l.woman()
	if _sex != (1 if woman else 0):
		if _spin:
			_bare()
			_spin.free()
		_load()
	var top := l.mesh("top"); var legs := l.mesh("legs") if top != "dress" else "dress"
	var costume: String = COSTUMES[l.v.costume]; var hood := costume in ["banana", "frog"]
	var on: Array[String] = ["skin_head", "eyes", "brows", "skin_wrist", "shoes_" + l.mesh("shoes")]
	if costume: on.append("costume_" + costume)
	else:
		on.append("top_" + top)
		if legs != "dress": on.append("legs_" + legs)
		if top in ["polo", "sleeveless", "fitted"] and legs != "dress": on.append("belt")
		if not l.long(): on.append("skin_arm")
		if top in ["sleeveless", "dress"]: on.append("skin_cap")
		if legs in ["shorts", "skort", "dress"]: on.append_array(["skin_thigh", "skin_shin"])
		on.append("socks_long" if legs in ["plus", "skort", "dress"] else "socks_short")
	for i in 2: on.append(("glove_" if l.gloved(i) else "skin_hand_") + SIDE[i])
	var hat: String = "" if hood else HAT_PARTS[l.v.hat]
	if hat: on.append("hat_" + hat)
	if l.mesh("hair") and not hood: on.append("hair_" + l.mesh("hair"))
	if BEARDS[l.v.beard]: on.append("beard_" + BEARDS[l.v.beard])
	if l.v.glasses: on.append("glasses_" + GLASSES[l.v.glasses])
	if l.v.ears and not hood: on.append("ears_" + EAR_PARTS[l.v.ears])
	if l.v.neck and not costume: on.append("neck_" + ROUND_NECK[l.v.neck])
	if l.v.wrist and not costume and not l.long(): on.append("wrist_" + ON_WRIST[l.v.wrist]) # a long sleeve covers it
	for n: String in _parts: _parts[n].visible = n in on
	_spin.visible = hat == "propeller"
	var where: Dictionary = HeroMarks.WOMAN if woman else HeroMarks.MAN
	for n in on:
		if n not in _parts: push_warning("no part " + n); continue
		for i in _parts[n].mesh.get_surface_count(): _parts[n].set_surface_override_material(i, _stuff(n, _parts[n].mesh.surface_get_material(i), l, where))
	for i in _spin.mesh.get_surface_count(): _spin.set_surface_override_material(i, _stuff("spin", _spin.mesh.surface_get_material(i), l, where))
	for n: String in ["skin_head", "eyes", "brows", "beard_beard", "beard_moustache", "beard_goatee"]: _shape_face(_parts[n])
	if l.mesh("hair"):
		var h: MeshInstance3D = _parts["hair_" + l.mesh("hair")]
		h.set_blend_shape_value(h.find_blend_shape_by_name("hat"), 1.0 if hat and hat != "visor" else 0.0)
		h.set_blend_shape_value(h.find_blend_shape_by_name("visor"), 1.0 if hat == "visor" else 0.0)
		var into := h.find_blend_shape_by_name("hood") # long hair goes into the hood of a hoodie
		if into >= 0: h.set_blend_shape_value(into, 1.0 if top == "hoodie" and not costume else 0.0)
	if l.v.neck: # it lies on each top in its own way
		var q: MeshInstance3D = _parts["neck_" + ROUND_NECK[l.v.neck]]
		for i in q.get_blend_shape_count(): q.set_blend_shape_value(i, 1.0 if q.mesh.get_blend_shape_name(i) == top else 0.0)
	_sole = _parts["shoes_" + l.mesh("shoes")].get_aabb().position.y
	if _last: _lay()

## How far along the arm a top reaches.
func _edge(part: String) -> float:
	var b: AABB = _parts[part].mesh.get_aabb()
	return b.end.x

func _shape_face(m: MeshInstance3D) -> void:
	var face: Array = FACES[look.v.face]
	for i in SHAPES.size():
		var k := m.find_blend_shape_by_name(SHAPES[i])
		if k >= 0: m.set_blend_shape_value(k, face[i] + (fat * (.35 if fat < 0 else .6) if SHAPES[i] in ["jaw", "cheek"] else 0.0))

## What a part is made of, from the name of its material.
func _stuff(part: String, m: BaseMaterial3D, l: Look, where: Dictionary) -> Material:
	var n := m.resource_name.get_slice(".", 0)
	var o := ShaderMaterial.new()
	if n in ["skin", "eyes"]:
		o.shader = load("res://shaders/hero_skin.gdshader")
		o.set_shader_parameter("tex", m.albedo_texture)
		if n == "eyes":
			o.set_shader_parameter("eye", true); o.set_shader_parameter("iris", l.shade("eyes"))
		else:
			var tone := l.shade("skin").srgb_to_linear()
			o.set_shader_parameter("tint", Vector3(pow(tone.r / LIT.x, .8), pow(tone.g / LIT.y, .8), pow(tone.b / LIT.z, .8)))
			if part == "skin_head": o.set_shader_parameter("stubble", .8 if l.v.beard == 1 else 0.0); o.set_shader_parameter("beard", l.shade("hair_c"))
		return o
	if n == "lens":
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass.albedo_color = Color(.80, .90, .95, .22); glass.roughness = .05
		return glass
	o.shader = load("res://shaders/hero.gdshader")
	var c: Color
	match n:
		"main": c = l.shade("top_c")
		"rib": c = l.shade("top_c").darkened(.22)
		"second", "trim", "button": c = l.shade("top_2") if not part.begins_with("legs") and not part.begins_with("sock") else l.shade("legs_2")
		"tie": c = l.shade("top_c")
		"legs": c = l.shade("legs_c")
		"legs2": c = l.shade("legs_c").darkened(.28) if part != "top_dress" else l.shade("top_c").darkened(.35)
		"stripe": c = l.shade("legs_2")
		"glove": c = l.shade("glove_c")
		"glove2": c = l.shade("glove_c").darkened(.25)
		"shoe": c = l.shade("shoes_c")
		"shoe2": c = l.shade("shoes_2")
		"hat": c = l.shade("hat_c")
		"hat2": c = l.shade("hat_2")
		"hair": c = l.shade("hair_c")
		"frame": c = l.shade("glasses_c")
		"extra": c = l.shade("extra_c")
		_: c = FIXED.get(n, Color.MAGENTA)
	if part == "top_vest" and n == "trim": c = l.shade("top_c").darkened(.22)
	o.set_shader_parameter("main", soft(c)); o.set_shader_parameter("second", soft(l.shade("top_2")))
	if part.begins_with("legs_") and l.mesh("top") in ["tee", "long", "jumper", "vest", "hoodie"]: o.set_shader_parameter("tuck", .014); o.set_shader_parameter("hem", where.hem - .062)
	if part == "costume_banana" and n == "cream": o.set_shader_parameter("tuck", .026); o.set_shader_parameter("hem", .82); o.set_shader_parameter("inside", .155 if woman else .205)
	if n == "hair": o.set_shader_parameter("rough", .62); o.set_shader_parameter("rim", .2)
	elif n in ["gold", "metal"]: o.set_shader_parameter("rough", .38); o.set_shader_parameter("metal", .65)
	elif n in ["mirror", "amber", "rose"]: o.set_shader_parameter("rough", .16); o.set_shader_parameter("metal", .35 if n == "mirror" else .1)
	elif n in ["shade", "frame", "ball"]: o.set_shader_parameter("rough", .25 if n != "ball" else .45)
	if n == "main":
		o.set_shader_parameter("pattern", l.v.top_p); o.set_shader_parameter("body", Vector3(.140, .115, 8) if woman else Vector3(.180, .130, 10))
		o.set_shader_parameter("chest", where.chest_y); o.set_shader_parameter("shoulder", where.shoulder); o.set_shader_parameter("sleeve", .235 if not woman else .175)
	var marks: Array = _marks(part, n, l, where)
	if marks: Brand._lay(o, marks, l.v[{"top": "top_b", "cos": "top_b", "hat": "hat_b", "glo": "glove_b", "sho": "shoes_b"}[part.left(3)]], c)
	return o

## The marks of a brand on a part: [is it the name, middle, the way it faces, which way is up, half its size].
func _marks(part: String, n: String, l: Look, where: Dictionary) -> Array:
	var mark := func(name_: bool, at: String, big: float) -> Array:
		var q: Array = where[at]
		return [name_, _v(q[0]), _v(q[1]), _v(q[2]), big]
	if part.begins_with("top_") and n in ["main", "trim", "second"]:
		return [[], [mark.call(false, "chest", .032), mark.call(true, "back", .095)], [mark.call(false, "chest", .030), mark.call(false, "back", .026)], [mark.call(true, "front", .125), mark.call(false, "big_back", .100)]][l.v.top_b]
	if n == "ball": return [[], [mark.call(true, "ball", .135)], [mark.call(true, "ball", .135)], [mark.call(true, "ball", .135)]][l.v.top_b]
	if part.begins_with("hat_") and n in ["hat", "hat2"]:
		var spot: String = {"hat_cap": "cap", "hat_visor": "low", "hat_bucket": "bucket", "hat_beanie": "beanie", "hat_flat": "flat"}.get(part, "")
		if not spot or not l.v.hat_b or (n == "hat2") != (spot in ["beanie", "bucket"]) and spot != "bucket": return []
		var big: float = {"cap": .036, "flat": .026, "bucket": .026}.get(spot, .017)
		return [mark.call(l.v.hat_b == 3, spot, big * (1.7 if l.v.hat_b == 3 else 1.0))]
	if part.begins_with("glove_") and n == "glove" and l.v.glove_b: return [mark.call(false, part, .019) + [.012]] # not through to the palm
	if part.begins_with("shoes_") and n in ["shoe", "shoe2"] and l.v.shoes_b:
		var spot: String = {"shoes_golf": "heel_", "shoes_trainer": "shoe_", "shoes_boot": "boot_"}[part]
		return [mark.call(l.v.shoes_b != 2, spot + "l", .036 if l.v.shoes_b != 2 else .021), mark.call(l.v.shoes_b != 2, spot + "r", .036 if l.v.shoes_b != 2 else .021)]
	return []

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _body: _bare() # or the engine asks after materials that have just gone

func _bare() -> void:
	for m: MeshInstance3D in _parts.values() + [_spin]:
		if is_instance_valid(m): for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, null)

func _process(_dt: float) -> void:
	if _spin and _spin.visible: _turn_blades()

func _turn_blades() -> void:
	var q: Array = (HeroMarks.WOMAN if woman else HeroMarks.MAN).spin
	var to := skel.global_transform * skel.get_bone_global_pose(_id["Head"]) * skel.get_bone_global_rest(_id["Head"]).affine_inverse()
	var c := _v(q[0]); var r := Basis(_v(q[1]).normalized(), fmod(Time.get_ticks_msec() * .006, TAU))
	_spin.global_transform = to * Transform3D(r, c - r * c)

func shape(l: Look) -> void:
	tall = l.tall(); fat = l.fat(); woman = l.woman()
	if _parts: for n: String in ["skin_head", "eyes", "brows", "beard_beard", "beard_moustache", "beard_goatee"]: _shape_face(_parts[n])
	if _last: _lay()

## How much wider a heavy golfer is at each bone: to the side, in front and behind, and the arms and legs all round.
const GIRTH := {"pelvis": [.17, .24], "spine_01": [.27, .44], "spine_02": [.25, .38], "spine_03": [.13, .17], "neck_01": [.10, .10], "upperarm": [.22, .22], "upperarm_tw": [.22, .22], "lowerarm": [.15, .15], "lowerarm_tw": [.12, .12], "thigh": [.24, .24], "calf": [.15, .15]}
func _wide(n: String) -> Vector3:
	var q: Array = GIRTH.get(n if n in GIRTH else n.trim_suffix("_l").trim_suffix("_r"), [0.0, 0.0])
	var f := fat if fat > 0 else fat * .55
	return Vector3(1, 1 + q[0] * f, 1 + q[1] * f) if n.contains("arm") else Vector3(1 + q[0] * f, 1, 1 + q[1] * f)
func holding(l: bool, r: bool, how := "grip") -> void:
	super(l, r, how)
	if _grips == [l, r] and _how == how: return
	_grips = [l, r]; _how = how
	if _last: _lay()

static func _triad(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized(); b = (b - a * a.dot(b)).normalized()
	return Basis(a, b, a.cross(b))

## The turn that takes one pair of directions to another.
static func _turn(a0: Vector3, b0: Vector3, a: Vector3, b: Vector3) -> Basis:
	return _triad(a, b) * _triad(a0, b0).transposed()

static func _mix(a: Basis, b: Basis, t: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), t))

## How far a turn goes round an axis.
static func _round_axis(b: Basis, axis: Vector3) -> float:
	var q := b.get_rotation_quaternion()
	return wrapf(2 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)

func _bend(n: String, r: Variant = null) -> void:
	var p: String = _parent[n]
	_rot[n] = _rot[p] if r == null else r
	_pos[n] = _pos[p] + _rot[p] * ((_at[n] - _at[p]) * _k)

func _two(a: String, b: String, end: String, target: Vector3, pole: Vector3, out: Vector3) -> void:
	var from: Vector3 = _pos[a]
	var l1: float = _at[a].distance_to(_at[b]) * _k
	var l2: float = _at[b].distance_to(_at[end]) * _k
	var d := target - from
	var l := clampf(d.length(), absf(l1 - l2) + .001, (l1 + l2) * .998)
	d = d.normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2 * l1 * l), -1, 1)
	var p := (pole - d * pole.dot(d)).normalized()
	var j := from + d * c * l1 + p * sqrt(1 - c * c) * l1
	var e := from + d * l
	var hinge0: Vector3 = (_at[end] - _at[a]).normalized().cross(out)
	var hinge := d.cross(p)
	_rot[a] = _turn(_at[b] - _at[a], hinge0, j - from, hinge)
	_rot[b] = _turn(_at[end] - _at[b], hinge0, e - j, hinge)
	_pos[b] = j; _pos[end] = e

## Where the middle of the grip is, from the wrist, in the left hand (e = 1) or the right (-1) of the model.
func _palm(sd: String, e: float) -> Vector3:
	return ((_at["middle_01_" + sd] + _at["ring_01_" + sd]) / 2 - _at["hand_" + sd] + (_hold(0 if e > 0 else 1).palm if _how == "grip" else PALM[_how]) * Vector3(e, 1, 1)) * _k

## How a hand holds the club at the slant it has now.
func _hold(i: int) -> Dictionary:
	var all: Array = SWING[1 if woman else 0]; var k := 0
	while k < all.size() - 2 and _slant[i] > all[k + 1].slant: k += 1
	var a: Dictionary = all[k]; var b: Dictionary = all[mini(k + 1, all.size() - 1)]
	var t := clampf((_slant[i] - a.slant) / maxf(b.slant - a.slant, .01), 0, 1)
	var th := "over" if (i == 1) == look.lefty() and a.has("over") else "thumb" # the thumb of the upper hand goes under the palm of the other
	var o := {palm = a.palm.lerp(b.palm, t), splay = lerpf(a.splay, b.splay, t), curl = [], thumb = []}
	for f in 4: o.curl.append(range(3).map(func(q: int) -> float: return lerpf(a.curl[f][q], b.curl[f][q], t)))
	for q in 3: o.thumb.append((a[th][q] as Vector3).slerp(b[th][q], t))
	return o

## How the hand of the model lies where the game wants a hand: its wrist, and its turn.
func _hand(i: int, h: Transform3D, from := Vector3.INF, keep := false) -> Transform3D:
	var e := 1.0 if i == 0 else -1.0
	var m := Vector3(-e, 1, 1) # the game's hands are given as right ones
	var arm := (h.basis * (UP_ARM * m)).normalized()
	if _grips[i]:
		if _how == "grip" and from != Vector3.INF and not keep: # it gives towards where the arm comes from
			var off := rad_to_deg((h.origin - from).angle_to(-h.basis.y)); var over := 52.0 - off
			_slant[i] = clampf(38 + signf(over) * maxf(0, absf(over) - 12), 20, 52)
		var t := deg_to_rad(_slant[i] if _how == "grip" else SLANT[_how])
		var at := h.origin
		if from != Vector3.INF:
			at += h.basis.y * (1 if (i == 1) == look.lefty() else -1) * (.005 if woman else .009) * _k # room for the fingers of both hands
			var y := h.basis.y # a hand may lie round the grip where the arm comes from, but not turn all the way
			var usual := (arm - y * y.dot(arm)).normalized()
			var best := from - at; best = (best - y * y.dot(best)).normalized()
			var by := usual.signed_angle_to(best, y); var flat := arm; var line := (from - at).normalized()
			var hand := func(to: float) -> Vector3: # the way the hand lies then
				return _turn(Vector3(e * sin(t), 0, cos(t)), Vector3(-e, 0, 0), -y, flat.rotated(y, to)) * Vector3(-e, 0, 0)
			var some := clampf(by, -ROLL.x, ROLL.x)
			arm = arm.rotated(y, clampf(by, -ROLL_OWN, ROLL_OWN) if keep else lerpf(some, clampf(by, -ROLL.y, ROLL.y), smoothstep(.45, .75, (hand.call(some) as Vector3).angle_to(line))))
		var r := _turn(Vector3(e * sin(t), 0, cos(t)), Vector3(-e, 0, 0), -h.basis.y, arm)
		return Transform3D(r, at - r * _palm(SIDE[i], e))
	return Transform3D(_turn(Vector3(-e, 0, 0), Vector3.UP, arm, h.basis * (BACK * m)), h * (WRIST * m * look.hand()))

func _reach(i: int) -> float:
	return (_at["upperarm_" + SIDE[i]].distance_to(_at["lowerarm_" + SIDE[i]]) + _at["lowerarm_" + SIDE[i]].distance_to(_at["hand_" + SIDE[i]])) * _k

## Stands so that the arms hang straight to the club: both of them over the ball, the one nearer the target while it goes back, the other one while it goes through.
func _arms(hip: Vector3, lean: Vector3, x: Vector3, front: Vector3, toes: Vector3, gaze: Vector3, rise: float, holds: Array[Transform3D], way: float) -> void:
	var on := (holds[0].origin + holds[1].origin) / 2
	var gone := (on - hip).dot(Vector3.UP.cross(toes)) * way / tall # how far the hands are towards the target
	var want := [1 - smoothstep(.34, .60, gone), smoothstep(-.26, -.02, gone)]
	if way < 0: want.reverse()
	var much := [.45, .22, .16, .07, .05] # how freely it turns, tilts, bows, and moves its hips back and up
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
	for go in 10:
		_trunk(hip, lean, x, front, toes, gaze, rise, holds, HOLD)
		if go == 9: break
		if go > 4: # whatever else, the hands stay on the club
			var near := Vector3.ZERO
			for i in 2:
				var d: Vector3 = _hand(i, holds[i], _pos["upperarm_" + SIDE[i]]).origin - _pos["upperarm_" + SIDE[i]]
				near += d.normalized() * maxf(0, d.length() - _reach(i) * .994)
			hip = _down(hip + near)
			continue
		var from: Array[Vector3] = []; var to: Array[Vector3] = []; var miss: Array[float] = []
		for i in 2:
			from.append(_pos["upperarm_" + SIDE[i]]); to.append(_hand(i, holds[i], from[i]).origin)
			var d := _reach(i) * .99 - from[i].distance_to(to[i])
			miss.append(d * want[i] if d > 0 else d)
		var flat := Vector3(toes.x, 0, toes.z).normalized()
		var axes: Array[Vector3] = [lean, front, x]
		var j := [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]
		for i in 2:
			var u: Vector3 = (from[i] - to[i]).normalized() * float(want[i] if miss[i] > 0 else 1.0)
			for k in 3: j[i][k] = u.dot(axes[k].cross(from[i] - hip)) * much[k]
			j[i][3] = -u.dot(flat) * much[3]; j[i][4] = u.y * much[4]
		var aa := 2e-4; var bb := 2e-4; var ab := 0.0
		for k in 5: aa += j[0][k] * j[0][k]; bb += j[1][k] * j[1][k]; ab += j[0][k] * j[1][k]
		var det := aa * bb - ab * ab
		var p := (bb * miss[0] - ab * miss[1]) / det; var q := (aa * miss[1] - ab * miss[0]) / det
		var step := [0.0, 0.0, 0.0, 0.0, 0.0]
		for k in 5:
			var was: float = sum[k]
			sum[k] = clampf(was + j[0][k] * p + j[1][k] * q, -1, 1); step[k] = (sum[k] - was) * much[k]
		var r := Basis(lean, step[0]) * Basis(front, step[1]) * Basis(x, step[2])
		lean = (r * lean).normalized(); x = r * x; x = (x - lean * x.dot(lean)).normalized(); front = lean.cross(x)
		hip = _down(hip - flat * step[3] + Vector3.UP * step[4]) # no higher than the legs reach
func put(hip: Vector3, lean: Vector3, x: Vector3, gaze: Vector3, feet: Array[Vector3], toes: Vector3, holds: Array[Transform3D], knees: Vector3, elbows: Array[Vector3], mode := HOLD) -> void:
	_last = [hip, lean, x, gaze, feet, toes, holds.duplicate(), knees, elbows, mode]
	var got := _lay()
	for i in 2: holds[i].origin = got[i]

## Lays every bone, and returns where the hands hold.
func _lay() -> Array[Vector3]:
	var hip: Vector3 = _last[0]; var lean: Vector3 = _last[1].normalized(); var x: Vector3 = _last[2]; var gaze: Vector3 = _last[3].normalized(); var feet: Array[Vector3] = _last[4].duplicate(); var toes: Vector3 = _last[5].normalized()
	var holds: Array[Transform3D] = _last[6].duplicate(); var mode: int = _last[9]
	_k = tall
	var up := Vector3.UP
	x = (x - lean * x.dot(lean)).normalized()
	var front := lean.cross(x) # the way the chest looks
	if mode != SEAT:
		var on := (feet[0] + feet[1]) / 2 - Vector3(0, .075, 0) if middle == Vector3.INF else middle
		var was := hip
		hip = on + (hip - on) * tall
		for i in 2:
			var lifted: float = feet[i].y - .075 - (ground.call(feet[i].x, feet[i].z) if ground else on.y)
			feet[i] = on + (feet[i] - on) * tall
			if ground: feet[i].y = ground.call(feet[i].x, feet[i].z) + .075 + lifted * tall
			_plant[i] = {lifted = maxf(lifted, 0) * tall}
		if arms and mode == FREE:
			var b := _turn(Vector3.BACK, up, front, lean)
			for i in 2: holds[i] = _swung(i, hip + b * ((_at["upperarm_" + SIDE[i]] - _at["pelvis"]) * _k), front, lean)
		elif mode == FREE:
			for i in 2: holds[i].origin = hip + (holds[i].origin - was) * tall + x * (-1 if i == 0 else 1) * ((.045 if woman else .065) * tall)
	# through the ball the hips turn on, and the heel behind comes up
	var way := -1.0 if look.lefty() else 1.0
	var flat := Vector3(front.x, 0, front.z).normalized()
	var turned := toes.signed_angle_to(flat, up) * way if mode == HOLD else 0.0
	var rise := smoothstep(.30, 1.15, turned)
	for i in 2: _stand(i, feet[i], toes, rise if (1.0 if i == 0 else -1.0) * way < 0 else 0.0, way, mode)
	if mode == HOLD: _arms(hip, lean, x, front, toes, gaze, rise, holds, way)
	else:
		for go in 4:
			_trunk(hip, lean, x, front, toes, gaze, rise, holds, mode)
			if mode == FREE:
				var low := _down(hip)
				if low == hip: break
				hip = low; _trunk(hip, lean, x, front, toes, gaze, rise, holds, mode); break
			var want := Vector3.ZERO # too far to reach? then bend to it
			for i in 2:
				var d: Vector3 = _hand(i, holds[i]).origin - _pos["upperarm_" + SIDE[i]]
				want += d.normalized() * maxf(0, d.length() - _reach(i) * .99) * .6
			if want.length() < .002: break
			hip += Vector3(want.x, 0, want.z) * .5
			lean = (lean * .5 * tall + want * .5).normalized()
			x = (x - lean * x.dot(lean)).normalized(); front = lean.cross(x)
	hip = _pos["pelvis"]
	for i in 2:
		var sd := SIDE[i]
		var e := 1.0 if i == 0 else -1.0
		if arms and mode == FREE: holds[i] = _swung(i, _pos["upperarm_" + sd], front, lean)
		var h := _hand(i, holds[i])
		var pole: Vector3 = _last[8][i]
		if arms and mode == FREE: pole = arms[i].elbow
		elif mode == FREE: # an arm that hangs is nearly straight, and what bend it has goes back, not out
			var d: Vector3 = h.origin - _pos["upperarm_" + sd]; var part := d.length() / _reach(i)
			var loose := smoothstep(.80, .90, part)
			holds[i].origin += (d - front * (.085 * loose * _k)).normalized() * lerpf(part, HANG, loose) * _reach(i) - d; h = _hand(i, holds[i])
			pole -= x * pole.dot(x) * .7
		if mode == HOLD: # the forearm and the hand in one line, as far as the club lets them
			h = _hand(i, holds[i], _pos["upperarm_" + sd])
			for go in 2:
				_two("upperarm_" + sd, "lowerarm_" + sd, "hand_" + sd, h.origin, _last[8][i], Vector3.FORWARD)
				h = _hand(i, holds[i], _pos["lowerarm_" + sd])
		var t := takes[i]
		if t: # from wherever the hand was, round in front of the body, to where the thing is held
			var thing := _spot(t, front, lean); var there: Transform3D = thing * t.get("at", Transform3D.IDENTITY) * _on_thing(i, t.pose)
			h = Transform3D(_mix(h.basis, there.basis, t.much), h.origin.lerp(there.origin, t.much) + front * sin(t.much * PI) * .10 * _k)
			kept_at[i] = h * there.affine_inverse() * thing
			pole = -up - front * .25 + x * (-1 if i == 0 else 1) * (.55 if t.pose == "hold" else .30)
		_two("upperarm_" + sd, "lowerarm_" + sd, "hand_" + sd, h.origin, pole, Vector3.FORWARD)
		_rot["hand_" + sd] = h.basis
		missed[i] = h.origin.distance_to(_pos["hand_" + sd])
		var u: Vector3 = (_pos["lowerarm_" + sd] - _pos["upperarm_" + sd]).normalized()
		var cl: Basis = _rot["clavicle_" + sd]
		var free := Basis(Quaternion((cl * Vector3(e, 0, 0)).normalized(), u)) * cl
		_rot["upperarm_tw_" + sd] = free; _pos["upperarm_tw_" + sd] = _pos["upperarm_" + sd]
		var f: Vector3 = (_pos["hand_" + sd] - _pos["lowerarm_" + sd]).normalized()
		_rot["lowerarm_tw_" + sd] = Basis(f, clampf(_round_axis(h.basis * _rot["lowerarm_" + sd].transposed(), f), -1.9, 1.9)) * _rot["lowerarm_" + sd]; _pos["lowerarm_tw_" + sd] = _pos["lowerarm_" + sd]
		_fingers(i, h, _how if _grips[i] else "rest", t.get("pose", ""), t.get("much", 0.0))
		# the legs
		var st := _plant[i]
		_bend("thigh_" + sd)
		_two("thigh_" + sd, "calf_" + sd, "foot_" + sd, st.ankle, st.knee if "knee" in st else (_last[7] as Vector3).lerp(st.foot * Vector3.BACK, .35 + .4 * st.lift) if mode != SEAT else _last[7], Vector3.BACK)
		_rot["foot_" + sd] = st.foot
		_bend("ball_" + sd, st.toes); _bend("ball_leaf_" + sd)
	_body.position = hip
	for n in _order: skel.set_bone_global_pose(_id[n], Transform3D(_rot[n] * Basis.from_scale(_wide(n) * _k) * _r0[n], _pos[n] - hip))
	for i in 2: hands[i].transform = Transform3D(holds[i].basis, holds[i].origin)
	head.transform = Transform3D(_rot["Head"] * Basis(up, PI), _pos["Head"] + _rot["Head"] * Vector3(0, .10, .02) * _k)
	for i in 2: _last[6][i].basis = holds[i].basis
	return [holds[0].origin, holds[1].origin]

## Where an arm that swings has its hand, seen from its shoulder, and how the hand lies there.
func _swung(i: int, from: Vector3, front: Vector3, lean: Vector3) -> Transform3D:
	var a := arms[i]; var e := -1.0 if i == 0 else 1.0; var right := front.cross(lean).normalized()
	var down := -(lean * .6 + Vector3.UP * .4).normalized(); var f := (front - down * front.dot(down)).normalized()
	var way := func(t: float) -> Vector3: return down * cos(t) + f * sin(t)
	var aside: float = a.out + maxf(fat, 0) * .10
	var upper: Vector3 = ((way.call(a.swing) as Vector3) * cos(aside) + right * e * sin(aside)).normalized()
	var fore: Vector3 = ((way.call(a.swing + a.bend) as Vector3) + right * e * (sin(aside) * .5 - a.across)).normalized()
	var l1: float = _at["upperarm_" + SIDE[i]].distance_to(_at["lowerarm_" + SIDE[i]]) * _k; var l2: float = _at["lowerarm_" + SIDE[i]].distance_to(_at["hand_" + SIDE[i]]) * _k
	a.elbow = upper - fore * .5
	var wrist := from + upper * l1 + fore * l2
	var h: Transform3D
	if _grips[i]:
		var club: Vector3 = ((way.call(a.swing + a.bend + a.get("club", .9)) as Vector3) + right * e * .10).normalized()
		h = Figure.grip(-club, -fore, wrist)
	else: h = Figure.hang(-fore, right * e + front * .25, e, wrist)
	h.origin += wrist - _hand(i, h).origin
	return h

## Where a thing is held: the rangefinder at the eye on its side, the card in front of the chest, turned up to the face. It looks along -z, as in your own hands.
func _spot(t: Dictionary, front: Vector3, lean: Vector3) -> Transform3D:
	var eyes: AABB = _parts["eyes"].mesh.get_aabb(); var eye := Vector3(0, eyes.get_center().y, eyes.end.z)
	if t.pose == "hold":
		eye.x = eyes.size.x * .29 * t.side
		return Transform3D(_rot["Head"] * Basis(Vector3.UP, PI), _pos["Head"] + _rot["Head"] * ((eye - _at["Head"] + Vector3(0, -.016, .086)) * _k))
	var left := lean.cross(front)
	var from: Vector3 = _pos["neck_01"] + _turn(Vector3.BACK, Vector3.UP, front, lean) * ((eye - _at["neck_01"]) * _k)
	var mid: Vector3 = from + (front * (.33 + maxf(fat, 0) * .05) - lean * .34 + left * t.side) * _k
	var z: Vector3 = (from - mid).normalized()
	return Transform3D(Basis(-left, z.cross(-left), z), mid)

## How a hand lies on a thing it holds, seen from that thing: as your own does, with its finger tips in the same place whatever its size.
func _on_thing(i: int, pose: String) -> Transform3D:
	var f := Vector3(-1 if i == 0 else 1, 1, 1); var q: Array = HeroArm.WRISTS[pose]; var sd := SIDE[i]
	var r := _turn(Vector3(-f.x, 0, 0), Vector3.UP, q[1] * f, q[2] * f)
	var key := [pose, i, woman, _k]
	if not key in _tips:
		_rot["hand_" + sd] = r; _pos["hand_" + sd] = Vector3.ZERO
		_fingers(i, Transform3D(r, Vector3.ZERO), pose)
		_tips[key] = _pos["thumb_04_leaf_" + sd] if pose == "pinch" else (_pos["thumb_04_leaf_" + sd] + _pos["index_04_leaf_" + sd]) / 2
	return Transform3D(r, HeroArm.TIPS[pose] * f + (Vector3(-.012, -.010, .004) * f if pose == "hold" else Vector3.ZERO) - _tips[key])

## The armpit on a side, where a club can be tucked, and the way the chest faces.
func armpit(i: int) -> Transform3D:
	var b: Basis = _rot["spine_03"]
	return Transform3D(b, _pos["upperarm_" + SIDE[i]] + b * Vector3(-.035 if i == 0 else .035, -.17, .0) * _k)

func _fingers(i: int, h: Transform3D, how: String, to := "", much := 0.0) -> void:
	var sd := SIDE[i]
	var e := 1.0 if i == 0 else -1.0
	var hold := _hold(i) if how == "grip" else {splay = SPLAY.get(how, 0.0), curl = CURL[how], thumb = THUMB[how + "_woman" if woman and how + "_woman" in THUMB else how]}
	var fan := 1.0 if how in SPLAY else 0.0
	if to: # on their way to hold something else
		var a := hold; hold = {splay = a.splay * (1 - much), curl = [], thumb = []}; fan *= 1 - much
		for k in 4: hold.curl.append(range(3).map(func(q: int) -> float: return lerpf(a.curl[k][q], CURL[to][k][q], much)))
		for q in 3: hold.thumb.append((a.thumb[q] as Vector3).normalized().slerp((THUMB[to][q] as Vector3).normalized(), much))
	for k in 4:
		for q in 3: _bend("%s_0%d_%s" % [FINGERS[k], q + 1, sd], _rot[_parent["%s_0%d_%s" % [FINGERS[k], q + 1, sd]]] * Basis(Vector3.UP, e * deg_to_rad(hold.splay + FAN[k]) * fan if q == 0 else 0.0) * Basis(Vector3.BACK, -e * deg_to_rad(hold.curl[k][q])))
		_bend(FINGERS[k] + "_04_leaf_" + sd)
	for q in 3:
		var n := "thumb_0%d_%s" % [q + 1, sd]; var next := "thumb_0%d%s_%s" % [q + 2, "_leaf" if q == 2 else "", sd]
		_bend(n, h.basis * Basis(Quaternion((_at[next] - _at[n]).normalized(), (hold.thumb[q] * Vector3(e, 1, 1)).normalized())))
	_bend("thumb_04_leaf_" + sd)

## Where a foot stands: flat on the ground, however that slopes, or up on its toes behind the swing.
func _stand(i: int, at: Vector3, toes: Vector3, lift: float, way: float, mode: int) -> void:
	var sd := SIDE[i]
	var up := Vector3.UP
	var go: Dictionary = steps[i] if steps else {}
	var yaw := _turn(Vector3.BACK, up, go.get("toes", toes), up) * Basis(up, (1.0 if i == 0 else -1.0) * float(go.get("out", .20)))
	var under := at - up * .075 # the point of the ground below the ankle
	var lean := Basis.IDENTITY
	var off: float = _plant[i].get("lifted", 0.0)
	if ground and mode != SEAT and off < .06:
		var f := yaw.z; var s := yaw.x
		var toe: float = ground.call(under.x + f.x * .16 * _k, under.z + f.z * .16 * _k); var heel: float = ground.call(under.x - f.x * .07 * _k, under.z - f.z * .07 * _k)
		var one: float = ground.call(under.x + s.x * .05, under.z + s.z * .05); var other: float = ground.call(under.x - s.x * .05, under.z - s.z * .05)
		var n := (f * .23 * _k + up * clampf(toe - heel, -.1, .1)).cross(s * .10 + up * clampf(one - other, -.04, .04)).normalized()
		lean = Basis.IDENTITY.slerp(Basis(Quaternion(up, n)), 1 - off / .06)
		under.y += (heel + (toe - heel) * .07 / .23 - (under.y - off)) * (1 - off / .06)
	var flat := lean * yaw
	var swivel := lean * Basis(up, way * lift * .75) * lean.inverse()
	var foot := swivel * flat * Basis(Vector3.RIGHT, lift * .85)
	var ankle: Vector3 = under + flat * Vector3(0, _at["foot_" + sd].y - _sole, 0) * _k
	var ball: Vector3 = (_at["ball_" + sd] - _at["foot_" + sd]) * _k
	ball.y = -(_at["foot_" + sd].y - _sole) * _k
	if lift > 0: ankle += flat * ball - foot * ball # it turns on the ball of the foot
	_plant[i] = {ankle = ankle, foot = foot, toes = swivel * flat * Basis(Vector3.RIGHT, lift * .1), lift = lift}
	if go: # heel and toes: it rolls over the end that is on the ground
		foot = flat * Basis(Vector3.RIGHT, go.pitch)
		if go.pitch < 0: ball = Vector3(0, ball.y, -.055 * _k)
		_plant[i] = {ankle = ankle + flat * ball - foot * ball, foot = foot, toes = flat * Basis(Vector3.RIGHT, go.pitch * (1 - .9 * go.flat) if go.pitch > 0 else go.pitch), lift = 0.0, knee = go.knee, loose = not go.down}

## Lets the hips down as far as the legs need to reach the ground.
func _down(hip: Vector3) -> Vector3:
	for go in 3:
		for i in 2:
			var sd := SIDE[i]
			if _plant[i].get("loose", false): continue # that one is in the air
			var from: Vector3 = hip + _rot["pelvis"] * ((_at["thigh_" + sd] - _at["pelvis"]) * _k)
			var d: Vector3 = _plant[i].ankle - from
			var most: float = (_at["thigh_" + sd].distance_to(_at["calf_" + sd]) + _at["calf_" + sd].distance_to(_at["foot_" + sd])) * _k * .995
			if d.length() > most:
				var flat := Vector2(d.x, d.z).length() # straight down if that is enough
				hip.y -= -d.y - sqrt(maxf(most * most - flat * flat, .01))
	return hip

func _trunk(hip: Vector3, lean: Vector3, x: Vector3, front: Vector3, toes: Vector3, gaze: Vector3, rise: float, holds: Array[Transform3D], mode: int) -> void:
	var up := Vector3.UP
	var chest := _turn(Vector3.BACK, up, front, lean)
	var low := _turn(Vector3.BACK, up, toes, up) if mode != SEAT else chest
	var pelvis := _mix(low, chest, lerpf(.50, .85, rise))
	if hips: pelvis = Basis(up, hips.x) * Basis(front, hips.y) * pelvis
	_rot["root"] = Basis.IDENTITY; _pos["root"] = hip
	_rot["pelvis"] = pelvis; _pos["pelvis"] = hip
	for q: Array in [["spine_01", .3], ["spine_02", .65], ["spine_03", 1.0]]: _bend(q[0], _mix(pelvis, chest, q[1]))
	var side := up.cross(gaze) # the golfer's left
	if side.length_squared() < .05: side = -x
	var hd := _turn(Vector3.BACK, Vector3.RIGHT, gaze, side)
	var q := (chest.transposed() * hd).get_rotation_quaternion() # a neck only goes so far
	var far := q.get_angle() if q.get_angle() <= PI else TAU - q.get_angle()
	if far > 1.25: hd = _mix(chest, hd, 1.25 / far)
	_bend("neck_01", _mix(chest, hd, .45)); _bend("Head", hd)
	for i in 2:
		var sd := "l" if i == 0 else "r"
		var e := 1.0 if i == 0 else -1.0
		_bend("clavicle_" + sd, chest); _bend("upperarm_" + sd)
		var d: Vector3 = chest.transposed() * (holds[i].origin - _pos["upperarm_" + sd]).normalized() # the shoulder goes some of the way
		var ahead := .32 * maxf(0, d.z) + .30 * maxf(0, -d.x * e)
		_bend("clavicle_" + sd, chest * Basis(up, -e * ahead) * Basis(Vector3.BACK, e * .30 * maxf(0, d.y)))
		_bend("upperarm_" + sd)
