class_name Town extends Node3D
## Stone houses beside a course: Course.about.houses, each its middle, half width, half depth, turn, floors and kind.
## Nobody can get to them, so they are only walls and roofs, in one piece. town.gdshader draws the windows.
enum {HOUSE, FLAT, SPIRE, STAND, CASTLE}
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
	if h.size() > 6 and h[6] == CASTLE: return h[5] * FLOOR + 12
	var low := minf(h[2], h[3])
	return base(h) - _ground(h[0], h[1]) + h[5] * FLOOR + .5 + (0.0 if h.size() > 6 else low * .6 if low <= WIDE else _slope(low) * .3)

const WIDE := 12.0 ## half the depth of a building that is too deep for a simple gabled roof
const SUNK := 3.0 ## how deep the ground floor may lie in a hillside, in metres

## The height of the ground floor. On a slope that is where the ground is highest, unless the building would stand too far out of the hill below it.
static func base(h: Array) -> float:
	var g := _corners(h)
	return maxf(g.max() - maxf(g.max() - g.min() - SUNK, 0) * .7, g.min()) + .3

## The height of the ground at the four corners, in the order in which _block goes round.
static func _corners(h: Array) -> Array[float]:
	var out: Array[float] = []
	for s: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var p := Vector3(s.x * h[2], 0, s.y * h[3]).rotated(Vector3.UP, h[4])
		out.append(_ground(h[0] + p.x, h[1] + p.z))
	return out

## How far in from the eaves the roof of a deep building slopes, before it is flat on top.
static func _slope(d: float) -> float: return d if d < 20 else 11.0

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
	st.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT)
	st.set_custom(0, Color(0, 0, 0))
	for i in houses.size():
		if i % 20 == 0: Loading.of(i, houses.size())
		var h: Array = houses[i]
		_house(h, int(h[6]) if h.size() > 6 else HOUSE)
	if not Course.about.get("models", []).any(func(q: Array) -> bool: return q[0] == "club"): _club(world) # a course may bring its own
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

## A block with windows, from this far down to its eaves. ground: how high the ground is at its corners, for windows and doors to go by.
func _block(at: Transform3D, w: float, d: float, high: float, c: Color, windows := true, down := 5.0, ground: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	var k := 0
	for s: Array in [[Vector3(-w, 0, d), Vector3(w, 0, d)], [Vector3(w, 0, d), Vector3(w, 0, -d)], [Vector3(w, 0, -d), Vector3(-w, 0, -d)], [Vector3(-w, 0, -d), Vector3(-w, 0, d)]]:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var long := a.distance_to(b)
		var up := Vector3(0, high, 0)
		var low := Vector3(0, -down, 0)
		st.set_custom(0, Color(ground[k], ground[(k + 1) % 4], 0))
		k += 1
		_face(at, [a + low, a + up, b + up, b + low], [Vector2(0, -down), Vector2(0, high), Vector2(long, high), Vector2(long, -down)], Color(c, 1), Vector2(long, high) if windows else Vector2.ZERO)
	st.set_custom(0, Color(0, 0, 0))

func _house(h: Array, kind: int) -> void:
	var w: float = h[2]
	var d: float = h[3]
	var turn: float = h[4]
	if kind == STAND:
		_stand(Transform3D(Basis(Vector3.UP, turn), Vector3(h[0], _ground(h[0], h[1]), h[1])), w, d, int(h[5]))
		return
	if kind == CASTLE:
		_castle(Transform3D(Basis(Vector3.UP, turn), Vector3(h[0], _ground(h[0], h[1]) - .5, h[1])), w, d, int(h[5]))
		return
	if d > w: # the roof runs along the longer side
		var t := w; w = d; d = t
		turn += PI / 2
	var as_is := [h[0], h[1], w, d, turn]
	var y := base(as_is)
	var ground := _corners(as_is).map(func(g: float) -> float: return g - y)
	var at := Transform3D(Basis(Vector3.UP, turn), Vector3(h[0], y, h[1]))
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
	_block(at, w, d, high, wall, true, 3 - ground.min(), ground)
	if kind == HOUSE and d > WIDE:
		_deep(at, w, d, high, slate, wall)
		return
	if kind == FLAT: # a flat roof behind a low wall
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

## The roof of a deep building: it slopes up from all four sides, to a ridge or, on the deepest, to a flat top. Its eaves hang over a pale board.
func _deep(at: Transform3D, w: float, d: float, high: float, slate: Color, wall: Color) -> void:
	const OVER := .7
	var run := _slope(d)
	var rise := run * .62 * lerpf(1, pitch, .5)
	var low := high - .12
	var out := [Vector3(-w - OVER, low, d + OVER), Vector3(w + OVER, low, d + OVER), Vector3(w + OVER, low, -d - OVER), Vector3(-w - OVER, low, -d - OVER)]
	var top := [Vector3(run - w, high + rise, d - run), Vector3(w - run, high + rise, d - run), Vector3(w - run, high + rise, run - d), Vector3(run - w, high + rise, run - d)]
	var up := Vector3(0, .28, 0)
	var steep := Vector2(run + OVER, rise).length()
	for k in 4:
		var n := (k + 1) % 4
		var long: float = out[k].distance_to(out[n])
		_face(at, [out[k], out[k] + up, out[n] + up, out[n]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color(wall.lightened(.35), 0))
		_face(at, [out[k] + up, top[k], top[n], out[n] + up], [Vector2.ZERO, Vector2(run, steep), Vector2(long - run, steep), Vector2(long, 0)], Color(slate, .5))
	_face(at, [out[0], out[1], out[2], out[3]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color(wall.darkened(.25), 0)) # what one sees of it from under the eaves
	if d > run: _face(at, [top[0], top[3], top[2], top[1]], [Vector2.ZERO, Vector2(0, 2 * (d - run)), Vector2(2 * (w - run), 2 * (d - run)), Vector2(2 * (w - run), 0)], Color(slate.lightened(.08), 0))
	for i in int(w / 14): # chimneys and vents along the top
		var x := (i - (int(w / 14) - 1) / 2.0) * 22
		_stack(at * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), .55, .9, high + rise - .8, high + rise + 1.2, wall.darkened(.1))

## A grand hotel like a castle: a great tower in the middle, two long wings, a lesser tower at either end, and turrets at the corners, all with steep roofs. Its front looks along its own +z.
func _castle(at: Transform3D, w: float, d: float, floors: int) -> void:
	var wall := Color("c9b99b")
	var slate := Color("4a5a50")
	var place := func(x: float, z: float) -> Transform3D: return at * Transform3D(Basis.IDENTITY, Vector3(x, 0, z))
	var tower := func(x: float, z: float, half: float, deep: float, storeys: int, rise: float) -> void:
		var c: Transform3D = place.call(x, z)
		var high := storeys * FLOOR + .5
		_block(c, half, deep, high, wall, true, 24)
		_hip(c, half + .4, deep + .4, high, rise, slate)
		for sx: float in [-1, 1]:
			for sz: float in [-1, 1]:
				var t: Transform3D = place.call(x + sx * half, z + sz * deep)
				_round(t, 1.9, high - 10, high + 2.2, wall, slate, 6.5)
			_stack(place.call(x + sx * half * .55, z), .8, 1.3, high + rise * .4, high + rise + 2.2, wall.darkened(.1)) # chimneys
	for s: float in [-1, 1]:
		var from := w * .19
		var to := w * .84
		var mid: Transform3D = place.call(s * (from + to) / 2, -d * .08)
		var half := (to - from) / 2
		var high := (floors - 3) * FLOOR + .5
		_block(mid, half, d * .62, high, wall, true, 24)
		_roof(mid, half, d * .62, high, d * .95, wall, slate)
		for i in int(half * 2 / 7.0): # gabled bays that break through the roof, and dormers between them
			var x := -half + 3.6 + i * 7.0
			for z: float in [-1, 1]:
				var bay := mid * Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3(x, 0, z * d * .60))
				if i % 2 == 0:
					var side := bay * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -1.2))
					_block(side, 2.6, 2.1, high + 2.8, wall, true, 24)
					_roof(side, 2.6, 2.1, high + 2.8, 3.6, wall, slate)
				else:
					_stack(bay * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.6)), .8, 1.4, high + 1.5, high + 3.6, Color("2a3034"))
					_hip(bay * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.6)), 1.1, 1.7, high + 3.6, 1.8, slate)
		tower.call(s * w * .91, 0.0, w * .10, d * .80, floors - 1, 9.0)
	tower.call(0.0, 0.0, w * .20, d * .95, floors + 2, 13.0)
	_block(place.call(0, d * 1.15), w * .30, d * .55, FLOOR + 1.2, wall, true, 24) # the terrace
	_stack(place.call(0, d * 1.15), w * .30 + .3, d * .55 + .3, FLOOR + 1.2, FLOOR + 2.1, wall.darkened(.08))

## A roof that slopes up from all four sides, to a short ridge.
func _hip(at: Transform3D, w: float, d: float, high: float, rise: float, slate: Color) -> void:
	var r := maxf(w - d, 0) + minf(w, d) * .18
	var e := maxf(d - w, 0) + minf(w, d) * .10
	var c := [Vector3(-w, high, d), Vector3(w, high, d), Vector3(w, high, -d), Vector3(-w, high, -d)]
	var t := [Vector3(-r, high + rise, e), Vector3(r, high + rise, e), Vector3(r, high + rise, -e), Vector3(-r, high + rise, -e)]
	for k in 4:
		var n := (k + 1) % 4
		var long: float = c[k].distance_to(c[n])
		_face(at, [c[k], t[k], t[n], c[n]], [Vector2.ZERO, Vector2(long * .4, rise * 1.2), Vector2(long * .6, rise * 1.2), Vector2(long, 0)], Color(slate, .5))
	_face(at, [t[0], t[3], t[2], t[1]], [Vector2.ZERO, Vector2(0, 1), Vector2.ONE, Vector2(1, 0)], Color(slate, .5))

## A round turret with a pointed roof.
func _round(at: Transform3D, r: float, from: float, to: float, wall: Color, slate: Color, rise: float) -> void:
	const N := 8
	for k in N:
		var a := Vector3(cos(-k * TAU / N), 0, sin(-k * TAU / N))
		var b := Vector3(cos(-(k + 1) * TAU / N), 0, sin(-(k + 1) * TAU / N))
		var y := Vector3(0, from, 0)
		var z := Vector3(0, to, 0)
		_face(at, [a * r + y, a * r + z, b * r + z, b * r + y], [Vector2(0, from), Vector2(0, to), Vector2(1.5, to), Vector2(1.5, from)], Color(wall, 1))
		_face(at, [y - Vector3(0, 2.2, 0), a * r + y, b * r + y], [Vector2.ZERO, Vector2(0, 2), Vector2(1, 2)], Color(wall, 1))
		_face(at, [a * (r + .35) + z, z + Vector3(0, rise, 0), b * (r + .35) + z], [Vector2.ZERO, Vector2(.8, rise), Vector2(1.6, 0)], Color(slate, .5))

func _stack(at: Transform3D, w: float, d: float, from: float, to: float, c: Color) -> void:
	var p := [Vector3(-w, 0, d), Vector3(w, 0, d), Vector3(w, 0, -d), Vector3(-w, 0, -d)]
	var a := Vector3(0, from, 0)
	var b := Vector3(0, to, 0)
	var uv := [Vector2.ZERO, Vector2(0, 1), Vector2.ONE, Vector2(1, 0)]
	for k in 4: _face(at, [p[k] + a, p[k] + b, p[(k + 1) % 4] + b, p[(k + 1) % 4] + a], uv, Color(c, 0))
	_face(at, [p[0] + b, p[3] + b, p[2] + b, p[1] + b], uv, Color(c, 0))

static func _ground(x: float, z: float) -> float:
	return Course.ground(x, z) if x > Course.X0 and x < Course.X1 and z > Course.Z0 and z < Course.Z1 else Course.beyond(x, z)
