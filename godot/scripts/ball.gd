class_name Ball extends RefCounted
## Clubs and ball physics. Numbers are kept as plain 64-bit floats so results match the first version of the game shot for shot.

signal bounced(surface: String, speed: float, pos: Vector3, dir: float)
signal hit_tree(leaves: bool)
signal hit_pole
signal splashed
signal holed
signal stopped
signal went_out

const RADIUS := .03

## b: short name. y: full-swing carry in yards (change this to retune a club), l: launch in degrees, s: backspin in rpm. Ball speed v is worked out from the carry.
static var CLUBS: Array[Dictionary] = [
	{n = "Driver", b = "Dr", y = 206.0, l = 12.5, s = 2700.0, h = "wood", putt = false},
	{n = "3 wood", b = "3W", y = 197.0, l = 13.2, s = 3400.0, h = "wood", putt = false},
	{n = "5 wood", b = "5W", y = 187.0, l = 14.0, s = 4000.0, h = "wood", putt = false},
	{n = "4 iron", b = "4i", y = 176.0, l = 14.5, s = 4500.0, h = "iron", putt = false},
	{n = "5 iron", b = "5i", y = 166.0, l = 15.5, s = 5000.0, h = "iron", putt = false},
	{n = "6 iron", b = "6i", y = 157.0, l = 17.0, s = 5700.0, h = "iron", putt = false},
	{n = "7 iron", b = "7i", y = 148.0, l = 18.5, s = 6500.0, h = "iron", putt = false},
	{n = "8 iron", b = "8i", y = 138.0, l = 21.0, s = 7300.0, h = "iron", putt = false},
	{n = "9 iron", b = "9i", y = 128.0, l = 23.5, s = 8000.0, h = "iron", putt = false},
	{n = "Pitching wedge", b = "PW", y = 114.0, l = 27.0, s = 8400.0, h = "iron", putt = false},
	{n = "Gap wedge", b = "GW", y = 100.0, l = 31.0, s = 8800.0, h = "iron", putt = false},
	{n = "Sand wedge", b = "SW", y = 84.0, l = 36.0, s = 9200.0, h = "iron", putt = false},
	{n = "Lob wedge", b = "LW", y = 66.0, l = 42.0, s = 9500.0, h = "iron", putt = false},
	{n = "Putter", b = "Pt", l = 0.0, s = 0.0, h = "putter", putt = true, v = 5.6}]
const PUTTER := 13
const IRON_7 := 6
const WEDGE := 9 ## the first of the four wedges

var x := 0.0
var y := 0.0
var z := 0.0
var vx := 0.0
var vy := 0.0
var vz := 0.0
var wx := 0.0
var wy := 0.0
var wz := 0.0
var wind := Vector2.ZERO
var rolling := false
var moving := false
var time := 0.0
var still := 0.0
var dry := Vector2.ZERO

static func _static_init() -> void:
	for c in CLUBS:
		if c.putt:
			c.d = c.v * c.v / (2 * Course.SURFACE.green.a)
			continue
		c.d = c.y / Course.YD
		var a := 15.0
		var b := 90.0
		for i in 22:
			var m := (a + b) / 2
			if _carry(c, m) < c.d: a = m
			else: b = m
		c.v = (a + b) / 2

static func _carry(c: Dictionary, speed: float) -> float:
	var b := Ball.new()
	var a: float = c.l * PI / 180
	b.vy = speed * sin(a)
	b.vz = -speed * cos(a)
	b.wx = c.s * PI / 30
	b.fly(1.0 / 120)
	while b.y > 0:
		b.fly(1.0 / 120)
	return -b.z

func pos() -> Vector3:
	return Vector3(x, y, z)

func to_pin() -> float:
	return Course.hyp(x - Course.pin.x, z - Course.pin.y)

## Quadratic drag, plus lift from spin, through the wind.
func fly(dt: float) -> void:
	var ux := vx - wind.x
	var uy := vy
	var uz := vz - wind.y
	var sp := sqrt(ux * ux + uy * uy + uz * uz)
	if sp == 0: sp = 1e-6
	var wl := sqrt(wx * wx + wy * wy + wz * wz)
	var r := .0213 * wl / sp
	var cd := .205 + .17 * minf(r, .5)
	var cl := 1 / (2.1 + 1 / r) * 1.12 if r > 0 else 0.0
	const K := .0187
	var lift := K * cl * sp / wl if wl > 0 else 0.0
	var drag := -K * cd * sp
	vx += (drag * ux + lift * (wy * uz - wz * uy)) * dt
	vy += (-9.81 + drag * uy + lift * (wz * ux - wx * uz)) * dt
	vz += (drag * uz + lift * (wx * uy - wy * ux)) * dt
	x += vx * dt
	y += vy * dt
	z += vz * dt
	var d := 1 - dt / 22
	wx *= d
	wy *= d
	wz *= d

func step(dt: float) -> void:
	time += dt
	if not rolling:
		fly(dt)
		_trees(dt)
		var g := Course.ground(x, z) + RADIUS
		var name := Course.surface(x, z)
		if name != "water":
			dry = Vector2(x, z)
		elif y < Course.WATER:
			_end(splashed)
			return
		if y <= g:
			_bounce(g, name)
	if rolling:
		if _roll(dt):
			return
	else:
		var d := to_pin()
		var top := Course.ground(Course.pin.x, Course.pin.y)
		if d < .1 and y < top + .1 and Course.hyp(vx, vz) < 4:
			_end(holed)
			return
		if d < .05 and y < top + 2.2:
			vx *= -.25
			vz *= -.25
			hit_pole.emit()
	_walls()
	if Course.is_out(x, z) or time > 45:
		_end(went_out)

func vel() -> Vector3:
	return Vector3(vx, vy, vz)

func _end(what: Signal) -> void:
	moving = false
	what.emit()

## Bounces off the clubhouse.
func _walls() -> void:
	if absf(x - Course.HOUSE[0]) > 18 or absf(z - Course.HOUSE[1]) > 18 or Course.d_house(x, z) > RADIUS: return
	var p := Course.house_xy(x, z)
	if y > Course.ground(Course.HOUSE[0], Course.HOUSE[1]) + Course.HOUSE[5]: # on the roof: slide off
		vy = maxf(vy, 2)
		return
	var c := cos(Course.HOUSE[4])
	var s := sin(Course.HOUSE[4])
	var side := absf(p.x) - Course.HOUSE[2] > absf(p.y) - Course.HOUSE[3]
	var nx: float = (c if side else s) * signf(p.x if side else p.y)
	var nz: float = (-s if side else c) * signf(p.x if side else p.y)
	var vn := vx * nx + vz * nz
	var out := RADIUS * 1.5 - Course.d_house(x, z)
	x += nx * out
	z += nz * out
	if vn >= 0: return
	vx -= 1.45 * vn * nx
	vz -= 1.45 * vn * nz
	hit_tree.emit(false)

func _trees(dt: float) -> void:
	for t: Dictionary in Course.trees_near(x, z):
		var dx: float = x - t.x
		var dz: float = z - t.z
		var d2 := dx * dx + dz * dz
		if d2 > 46:
			continue
		var h: float = (y - t.y) / t.s
		if h > 14.6:
			continue
		var l := sqrt(d2)
		if h < Course.SPECIES[t.k].th and l < t.tr:
			var n := (vx * dx + vz * dz) / l
			if n < 0:
				vx = (vx - 1.4 * n * dx / l) * .6
				vz = (vz - 1.4 * n * dz / l) * .6
				hit_tree.emit(false)
		elif l < Course.canopy(t.k, h) * .9 * t.s:
			var k := exp(-dt * 11)
			vx *= k
			vz *= k
			vy *= exp(-dt * 5)
			if time > t.quiet or time < t.quiet - 1:
				t.quiet = time + .9
				hit_tree.emit(true)

func _bounce(g: float, name: String) -> void:
	var s: Dictionary = Course.SURFACE[name]
	var sl := Course.slope(x, z)
	var a := float(sl.x)
	var b := float(sl.y)
	var l := sqrt(a * a + 1 + b * b)
	var nx := -a / l
	var ny := 1 / l
	var nz := -b / l
	var vn := vx * nx + vy * ny + vz * nz
	y = g
	if vn >= 0:
		return
	var tx := vx - vn * nx
	var ty := vy - vn * ny
	var tz := vz - vn * nz
	# speed of the point touching the ground: backspin makes it grab
	var sx := tx - .0213 * (wy * nz - wz * ny)
	var sz := tz - .0213 * (wx * ny - wy * nx)
	var k: float = 2.0 / 7 * s.g * 1.35
	tx -= sx * k
	tz -= sz * k
	ty *= 1 - k
	wx *= .45
	wy *= .45
	wz *= .45
	var e: float = s.e * clampf(1.15 - absf(vn) * .012, .45, 1)
	vx = tx - vn * e * nx
	vy = ty - vn * e * ny
	vz = tz - vn * e * nz
	if -vn * e < .55:
		rolling = true
	bounced.emit(name, -vn, pos(), atan2(vx, -vz))

## Returns true when the ball has finished.
func _roll(dt: float) -> bool:
	var name := Course.surface(x, z)
	if name == "water":
		_end(splashed)
		return true
	dry = Vector2(x, z)
	var drag: float = Course.SURFACE[name].a
	var sl := Course.slope(x, z)
	var sp := Course.hyp(vx, vz)
	var gx := -7.0 * sl.x
	var gz := -7.0 * sl.y
	if sp > .03:
		var k := minf(drag * dt / sp, 1)
		vx -= vx * k
		vz -= vz * k
	if sp > .03 or Course.hyp(gx, gz) > drag:
		vx += gx * dt
		vz += gz * dt
	x += vx * dt
	z += vz * dt
	var g := Course.ground(x, z) + RADIUS
	vy = (g - y) / dt
	y = g
	var px := x - Course.pin.x
	var pz := z - Course.pin.y
	var d := Course.hyp(px, pz)
	var q := Course.hyp(vx, vz)
	if d < .095:
		if q < 1.75:
			_end(holed)
			return true
		vx -= px / d * dt * 9
		vz -= pz / d * dt * 9
	still = still + dt if q < .05 else 0.0
	if still > .25:
		vx = 0
		vy = 0
		vz = 0
		_end(stopped)
		return true
	return false
