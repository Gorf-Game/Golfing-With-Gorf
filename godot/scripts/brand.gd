class_name Brand
## The made-up clothing brands and where each puts its marks. tools/brands.py draws them: a badge above, the name below.
const NAMES := ["None", "Gorf", "Thistlewick", "Skelpit"]
const INK: Array[Color] = [Color.WHITE, Color("5d9a3c"), Color("7a5cab"), Color("cf3a22")]
const DEEP: Array[Color] = [Color.WHITE, Color("2c5722"), Color("46336b"), Color("b52a16")] ## the name, on pale cloth
const LIGHT: Array[Color] = [Color.WHITE, Color("f2efe6"), Color("f2efe6"), Color("f0c33c")] ## and on dark cloth
## Marks by the thing and the brand: is it the name, its middle, the way it faces, which way is up, half its size. Standing still, looking along -z.
const FRONT := Vector3(0, .1, -1)
const BACK := Vector3(0, .1, 1)
const ON := {
	"top": [[], [[false, Vector3(-.075, 1.305, -.11), FRONT, Vector3.UP, .027], [true, Vector3(0, 1.335, .10), BACK, Vector3.UP, .085]],
		[[false, Vector3(-.075, 1.305, -.11), FRONT, Vector3.UP, .025], [false, Vector3(0, 1.385, .09), BACK, Vector3.UP, .022]],
		[[true, Vector3(0, 1.265, -.11), FRONT, Vector3.UP, .125], [false, Vector3(0, 1.285, .10), BACK, Vector3.UP, .095]]],
	"cap": [[], [[false, Vector3(0, .088, -.09), Vector3(0, .35, -1), Vector3.UP, .027]], [[false, Vector3(0, .088, -.09), Vector3(0, .35, -1), Vector3.UP, .024]], [[true, Vector3(0, .083, -.09), Vector3(0, .3, -1), Vector3.UP, .046]]],
	"low": [[], [[false, Vector3(0, .066, -.10), FRONT, Vector3.UP, .017]], [[false, Vector3(0, .066, -.10), FRONT, Vector3.UP, .016]], [[true, Vector3(0, .062, -.10), FRONT, Vector3.UP, .036]]],
	"beanie": [[], [[false, Vector3(0, .053, -.11), FRONT, Vector3.UP, .018]], [[false, Vector3(0, .053, -.11), FRONT, Vector3.UP, .017]], [[true, Vector3(0, .053, -.11), FRONT, Vector3.UP, .034]]],
	"shoes": [[], [[true, Vector3(.145, .052, -.050), Vector3(1, .25, 0), Vector3.UP, .030], [true, Vector3(-.145, .052, -.050), Vector3(-1, .25, 0), Vector3.UP, .030]],
		[[false, Vector3(.143, .050, -.055), Vector3(1, .25, 0), Vector3.UP, .018], [false, Vector3(-.143, .050, -.055), Vector3(-1, .25, 0), Vector3.UP, .018]],
		[[true, Vector3(.145, .052, -.055), Vector3(1, .25, 0), Vector3.UP, .036], [true, Vector3(-.145, .052, -.055), Vector3(-1, .25, 0), Vector3.UP, .036]]],
	"saddles": [[], [[true, Vector3(.138, .052, -.004), Vector3(1, .25, 0), Vector3.UP, .025], [true, Vector3(-.138, .052, -.004), Vector3(-1, .25, 0), Vector3.UP, .025]],
		[[false, Vector3(.143, .050, -.004), Vector3(1, .25, 0), Vector3.UP, .018], [false, Vector3(-.143, .050, -.004), Vector3(-1, .25, 0), Vector3.UP, .018]],
		[[true, Vector3(.138, .052, -.004), Vector3(1, .25, 0), Vector3.UP, .027], [true, Vector3(-.138, .052, -.004), Vector3(-1, .25, 0), Vector3.UP, .036]]]} ## a golf shoe has a band across the middle, so they go behind it
## On the back of the hand, for each way it is held: middle, the way it faces, towards the fingers.
const HAND := {"grip": [Vector3(-.0431, .0144, .0105), Vector3(-.974, -.05, .222), Vector3(-.191, -.623, -.759)], "rest": [Vector3(-.0431, .0144, .0105), Vector3(-.974, -.05, .222), Vector3(-.191, -.623, -.759)], "carry": [Vector3(-.0431, .0144, .0105), Vector3(-.974, -.05, .222), Vector3(-.191, -.623, -.759)], "pinch": [Vector3(.0705, -.0423, -.0037), Vector3(.868, -.133, -.478), Vector3(-.32, .48, -.817)], "hold": [Vector3(.0771, -.0001, -.0003), Vector3(.968, .244, .066), Vector3(-.203, .97, .131)]} ## printed by tools/hands.py

static func put(m: ShaderMaterial, what: String, which: int, cloth: Color) -> void:
	if which > 0: _lay(m, ON[what][which], which, cloth)

## A glove. The left hand is a reflection, so its mark is turned round to be read the right way. You see your own hands from above, and everybody else's hanging down.
static func glove(m: ShaderMaterial, pose: String, which: int, cloth: Color, left: bool, own: bool) -> void:
	if which > 0: _lay(m, [[false, HAND[pose][0], HAND[pose][1], HAND[pose][2] * (1 if own else -1), .015]], which, cloth, left)

static func _lay(m: ShaderMaterial, marks: Array, which: int, cloth: Color, flip := false) -> void:
	var box: Array[Projection] = []
	var cell: Array[Vector4] = []
	var ink: Array[Color] = []
	for q: Array in marks:
		var z: Vector3 = q[2].normalized()
		var x: Vector3 = q[3].cross(z).normalized()
		var b := Basis(x * (-1.0 if flip else 1.0), z.cross(x), z) * Basis.from_scale(Vector3(q[4], q[4], q[5] if q.size() > 5 else .045))
		box.append(Projection(Transform3D(b, q[1]).affine_inverse()))
		cell.append(Vector4((which - 1) / 3.0, .5 if q[0] else 0.0, 1 / 3.0, .5))
		ink.append((DEEP[which] if cloth.get_luminance() > .55 else LIGHT[which]) if q[0] else INK[which])
	m.set_shader_parameter("marks", load("res://assets/textures/brands.png"))
	m.set_shader_parameter("many", box.size())
	while box.size() < 3: box.append(Projection.IDENTITY); cell.append(Vector4.ZERO); ink.append(Color.WHITE)
	m.set_shader_parameter("box", box)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("ink", PackedColorArray(ink))
