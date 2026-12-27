class_name Town extends Node3D
## Stone houses beside a course: Course.about.houses, each its middle, half width, half depth, turn, floors and kind.
## Nobody can get to them, so they are only walls and roofs, in one piece. town.gdshader draws the windows.
enum {HOUSE, FLAT, SPIRE, STAND}
const FLOOR := 3.1
const WALLS := [Color("a89a80"), Color("b5a78c"), Color("9d937f"), Color("beb399"), Color("8f8778"), Color("c4bcab")]
const ROOFS := [Color("4a4e54"), Color("565a5e"), Color("5e5650"), Color("70564a")]
var walls: Array = WALLS
var roofs: Array = ROOFS
var pitch := 1.0
var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

## How high a ball has to be to pass over a house: over the middle of its roof.
static func tall(h: Array) -> float:
	if h.size() > 6 and h[6] == STAND: return h[5] * STEP + 1.5
	return h[5] * FLOOR + .5 + (0.0 if h.size() > 6 or minf(h[2], h[3]) > 12 else minf(h[2], h[3]) * .6)

const STEP := .62 ## how much higher each row of a stand is than the one before it

## A grandstand full of people. Its rows look along its own +z. h[5]: how many rows.
func _stand(at: Transform3D, w: float, d: float, rows: int) -> void:
	var deep := (2 * d - 1.4) / rows
	var steel := Color("cfd2d2")
	var cloth: Color = [Color("1f4f3a"), Color("20395e"), Color("8c3b24")][rng.randi() % 3]
	var face := func(a: Vector3, b: Vector3, up: Vector3, c: Color, uv := Vector2.ZERO) -> void:
		_face(at, [a, a + up, b + up, b], [Vector2.ZERO, Vector2(0, up.length()), Vector2(a.distance_to(b), up.length()), Vector2(a.distance_to(b), 0)], c, uv)
	face.call(Vector3(-w, -4, d), Vector3(w, -4, d), Vector3(0, 5.6, 0), Color(cloth, 0)) # the board in front
	for i in rows:
		var z := d - .8 - i * deep
		var y := 1.0 + i * STEP
		face.call(Vector3(-w, y - STEP, z), Vector3(w, y - STEP, z), Vector3(0, STEP, 0), Color(steel.darkened(.35), 0))
		_face(at, [Vector3(-w, y, z), Vector3(-w, y, z - deep), Vector3(w, y, z - deep), Vector3(w, y, z)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color(steel.darkened(.25), 0))
		face.call(Vector3(-w + .3, y, z - deep * .6), Vector3(w - .3, y, z - deep * .6), Vector3(0, 1.25, 0), Color(cloth, .2), Vector2(rng.randf() * 90 + 1, 0))
	var top := 1.0 + rows * STEP
	face.call(Vector3(w, -4, -d), Vector3(-w, -4, -d), Vector3(0, top + 5, 0), Color(cloth, 0)) # its back and its sides
	for s: float in [-1, 1]:
		for i in rows:
			var z := d - .8 - i * deep
			var a := Vector3(s * w, -4, z)
			var b := Vector3(s * w, -4, z - deep)
			face.call(a if s > 0 else b, b if s > 0 else a, Vector3(0, 5.0 + i * STEP + .9, 0), Color(steel.darkened(.12 + .05 * (i % 2)), 0))
	for i in 5: # flags along the back
		var pole := at * Transform3D(Basis.IDENTITY, Vector3((i - 2) * w * .45, 0, -d + .2))
		_stack(pole, .04, .04, top, top + 3.2, steel)
		_stack(pole * Transform3D(Basis.IDENTITY, Vector3(.55, 0, 0)), .5, .02, top + 2.4, top + 3.1, [Color("c9a227"), Color("e9e6da"), cloth.lightened(.2)][i % 3])

## The clubhouse, of dressed stone: a long front with a gabled wing at either end, and a balcony between them.
func _club(world: World) -> void:
	var h: Array = Course.house
	var w: float = h[2]
	var d: float = h[3]
	var y := _ground(h[0], h[1])
	var at := Transform3D(Basis(Vector3.UP, h[4]), Vector3(h[0], y + .3, h[1]))
	var wall: Color = world.look.wall
	var slate: Color = world.look.roof
	const HIGH := 2 * FLOOR + .6
	_block(at, w - 4.5, d - .8, HIGH, wall)
	_roof(at, w - 4.5, d - .8, HIGH, 3.4, wall, slate)
	for s: float in [-1, 1]:
		var wing := at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(s * (w - 3), 0, 0))
		_block(wing, d, 3, HIGH, wall)
		_roof(wing, d, 3, HIGH, 3.8, wall, slate)
		_stack(at * Transform3D(Basis.IDENTITY, Vector3(s * (w - 7.6), 0, 0)), .5, 1.1, HIGH + 2, HIGH + 4.6, wall.darkened(.1))
		var front := at * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * (d - .1)))
		_stack(front, w - 6, .75, FLOOR + .25, FLOOR + .5, wall) # the balcony, on columns, with a rail
		_stack(front * Transform3D(Basis.IDENTITY, Vector3(0, 0, s * .7)), w - 6, .04, FLOOR + 1.35, FLOOR + 1.42, Color("20262a"))
		for i in 7:
			var post := front * Transform3D(Basis.IDENTITY, Vector3((i - 3) * (w - 6.2) / 3, 0, s * .68))
			_stack(post, .16, .16, -1, FLOOR + .25, wall)
			_stack(post, .03, .03, FLOOR + .5, FLOOR + 1.4, Color("20262a"))

func _init(world: World, houses: Array) -> void:
	rng.seed = 5
	walls = world.look.get("walls", WALLS)
	roofs = world.look.get("roofs", ROOFS)
	pitch = world.look.get("pitch", 1.0)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h: Array in houses: _house(h, int(h[6]) if h.size() > 6 else HOUSE)
	_club(world)
	world.put(st.commit(), world.on_land("town", {stone = 1.0 if walls == WALLS else 0.0}), Vector3.ZERO)

## A flat face from four corners going round it, seen from outside. size: metres across and up, for the windows.
func _face(at: Transform3D, p: Array, uv: Array, c: Color, size := Vector2.ZERO) -> void:
	var n: Vector3 = ((p[2] - p[0]) as Vector3).cross(p[1] - p[0]).normalized()
	st.set_normal(at.basis * n)
	st.set_color(c)
	st.set_uv2(size)
	for k: int in ([0, 1, 2, 0, 2, 3] if p.size() == 4 else [0, 1, 2]):
		st.set_uv(uv[k])
		st.add_vertex(at * (p[k] as Vector3))

## A block with windows, from this far down to its eaves.
func _block(at: Transform3D, w: float, d: float, high: float, c: Color, windows := true) -> void:
	const DOWN := 5.0
	for s: Array in [[Vector3(-w, 0, d), Vector3(w, 0, d)], [Vector3(w, 0, d), Vector3(w, 0, -d)], [Vector3(w, 0, -d), Vector3(-w, 0, -d)], [Vector3(-w, 0, -d), Vector3(-w, 0, d)]]:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var long := a.distance_to(b)
		var up := Vector3(0, high, 0)
		var low := Vector3(0, -DOWN, 0)
		_face(at, [a + low, a + up, b + up, b + low], [Vector2(0, -DOWN), Vector2(0, high), Vector2(long, high), Vector2(long, -DOWN)], Color(c, 1), Vector2(long, high) if windows else Vector2.ZERO)

func _house(h: Array, kind: int) -> void:
	var w: float = h[2]
	var d: float = h[3]
	var turn: float = h[4]
	if kind == STAND:
		_stand(Transform3D(Basis(Vector3.UP, turn), Vector3(h[0], _ground(h[0], h[1]), h[1])), w, d, int(h[5]))
		return
	if d > w: # the roof runs along the longer side
		var t := w; w = d; d = t
		turn += PI / 2
	var y := 1e9
	for a: float in [-1, 1]:
		for b: float in [-1, 1]:
			var p := Vector3(a * w, 0, b * d).rotated(Vector3.UP, turn)
			y = minf(y, _ground(h[0] + p.x, h[1] + p.z))
	var at := Transform3D(Basis(Vector3.UP, turn), Vector3(h[0], y + .5, h[1]))
	var wall: Color = walls[rng.randi() % walls.size()]
	wall = wall.lerp(walls[rng.randi() % walls.size()], .4)
	var slate: Color = roofs[mini(int(rng.randf() ** 1.3 * 4), 3)]
	var high: float = h[5] * FLOOR + .5
	if kind == SPIRE:
		_block(at, w, w, high, wall, false)
		var top := Vector3(0, high + w * 6.5, 0)
		var c := [Vector3(-w, high, w), Vector3(w, high, w), Vector3(w, high, -w), Vector3(-w, high, -w)]
		for k in 4: _face(at, [c[k], top, c[(k + 1) % 4]], [Vector2.ZERO, Vector2(w, w * 6), Vector2(w * 2, 0)], Color(wall.darkened(.12), 1))
		return
	_block(at, w, d, high, wall)
	if kind == FLAT or d > 12: # a flat roof behind a low wall
		_face(at, [Vector3(-w, high - .1, d), Vector3(-w, high - .1, -d), Vector3(w, high - .1, -d), Vector3(w, high - .1, d)], [Vector2.ZERO, Vector2(0, 2 * d), Vector2(2 * w, 2 * d), Vector2(2 * w, 0)], Color(.36, .36, .35, 0))
		return
	var rise := d * (.80 + rng.randf() * .2) * pitch
	_roof(at, w, d, high, rise, wall, slate)
	for s: float in [1, -1]:
		if rng.randf() < .85: # a chimney
			var c := at * Transform3D(Basis.IDENTITY, Vector3((w - .5) * s, 0, 0))
			_stack(c, .42, .9, high + rise - .8, high + rise + 1.1, wall.darkened(.1))
	for i in int(w / 2.6) if rng.randf() < .55 else 0: # windows in the roof
		var x := -w + 2.6 + i * 5.2
		var b := at * Transform3D(Basis.IDENTITY, Vector3(x, high + .2, d * .62))
		if x > w - 1.5: break
		_stack(b, .75, .9, 0, 1.5, Color("2a3034"))
		_stack(b, .95, .85, 1.5, 1.75, slate)

## A pitched roof along the longer side, and the gables under its ends.
func _roof(at: Transform3D, w: float, d: float, high: float, rise: float, wall: Color, slate: Color) -> void:
	var e := .35 # how far the roof hangs over
	var low := high - rise / d * e
	var ridge := high + rise
	for s: float in [1, -1]:
		_face(at, [Vector3(-w * s, low, (d + e) * s), Vector3(-w * s, ridge, 0), Vector3(w * s, ridge, 0), Vector3(w * s, low, (d + e) * s)],
			[Vector2.ZERO, Vector2(0, rise * 1.35), Vector2(2 * w, rise * 1.35), Vector2(2 * w, 0)], Color(slate, .5))
		_face(at, [Vector3(w * s, high, d * s), Vector3(w * s, ridge - .02, 0), Vector3(w * s, high, -d * s)], [Vector2(0, high), Vector2(d, ridge), Vector2(2 * d, high)], Color(wall, 1))

func _stack(at: Transform3D, w: float, d: float, from: float, to: float, c: Color) -> void:
	var p := [Vector3(-w, 0, d), Vector3(w, 0, d), Vector3(w, 0, -d), Vector3(-w, 0, -d)]
	var a := Vector3(0, from, 0)
	var b := Vector3(0, to, 0)
	var uv := [Vector2.ZERO, Vector2(0, 1), Vector2.ONE, Vector2(1, 0)]
	for k in 4: _face(at, [p[k] + a, p[k] + b, p[(k + 1) % 4] + b, p[(k + 1) % 4] + a], uv, Color(c, 0))
	_face(at, [p[0] + b, p[3] + b, p[2] + b, p[1] + b], uv, Color(c, 0))

static func _ground(x: float, z: float) -> float:
	return Course.ground(x, z) if x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1 else Course.beyond(x, z)
