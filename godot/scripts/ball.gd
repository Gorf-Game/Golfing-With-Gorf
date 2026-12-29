class_name Ball extends RefCounted
## Clubs and ball physics. The flight is kept in plain 64-bit floats, so it matches the first version of the game.

signal bounced(surface: String, speed: float, pos: Vector3, dir: float)
signal hit_tree(leaves: bool)
signal hit_bank(speed: float) ## the side of a pot bunker or a stream
signal hit_pole(speed: float, going: Vector2)
signal splashed
signal holed
signal stopped
signal went_out

const RADIUS := .03
const BRUSH := .35 ## a ball that was putted brushes over longer grass, which holds it less than one that falls into it

## b: short name. y: full-swing carry in yards (change this to retune a club), l: launch in degrees, s: backspin in rpm. Ball speed v is worked out from the carry.
static var CLUBS: Array[Dictionary] = [
	{n = "Driver", b = "Dr", y = 253.0, l = 10.5, s = 2700.0, h = "wood", putt = false},
	{n = "3 wood", b = "3W", y = 232.0, l = 11.5, s = 3400.0, h = "wood", putt = false},
	{n = "5 wood", b = "5W", y = 217.0, l = 12.6, s = 4000.0, h = "wood", putt = false},
	{n = "4 iron", b = "4i", y = 192.0, l = 15.3, s = 4500.0, h = "iron", putt = false},
	{n = "5 iron", b = "5i", y = 183.0, l = 16.2, s = 5000.0, h = "iron", putt = false},
	{n = "6 iron", b = "6i", y = 173.0, l = 17.2, s = 5700.0, h = "iron", putt = false},
	{n = "7 iron", b = "7i", y = 163.0, l = 18.4, s = 6500.0, h = "iron", putt = false},
	{n = "8 iron", b = "8i", y = 151.0, l = 20.6, s = 7300.0, h = "iron", putt = false},
	{n = "9 iron", b = "9i", y = 139.0, l = 23.0, s = 8000.0, h = "iron", putt = false},
	{n = "Pitching wedge", b = "PW", y = 126.0, l = 27.0, s = 8400.0, h = "iron", putt = false},
	{n = "Gap wedge", b = "GW", y = 108.0, l = 31.0, s = 8800.0, h = "iron", putt = false},
	{n = "Sand wedge", b = "SW", y = 87.0, l = 36.0, s = 9200.0, h = "iron", putt = false},
	{n = "Lob wedge", b = "LW", y = 67.0, l = 42.0, s = 9500.0, h = "iron", putt = false},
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
var curl := 0.0 ## how much a slice (right, above nought) or a hook bends it, until it lands
var wind := Vector2.ZERO
var rolling := false
var landed := false ## it came down from the air, so it still chatters over the turf as it rolls
var gripped := true ## rolling without skidding, as a putt does from the start
var moving := false
var time := 0.0
var still := 0.0
var rolled := 0.0 ## for how long it has been rolling
var dry := Vector2.ZERO

static func _static_init() -> void:
	for c in CLUBS:
		if c.putt: c.d = c.v * c.v / (2 * Course.SURFACE.green.a)
		else: _fit(c)

## Works out the ball speed, and the carry in metres, from the carry in yards.
static func _fit(c: Dictionary) -> void:
	c.d = c.y / Course.YD
	var a := 5.0
	var b := 90.0
	for i in 26:
		var m := (a + b) / 2
		if _carry(c, m) < c.d: a = m
		else: b = m
	c.v = (a + b) / 2

## The other ways to use a club. y: share of its full carry, l: what its launch is multiplied by, more: degrees on top, s: share of its backspin.
const SHOTS := {
	normal = {n = "Normal"},
	splash = {n = "Splash", y = .5, l = 1.0, more = 5.0, s = .9},
	flop = {n = "Flop", y = .55, l = 1.0, more = 17.0, s = 1.0},
	punch = {n = "Punch", y = .8, l = .5, more = 0.0, s = .6},
	bump = {n = "Bump and run", y = .3, l = .6, more = 0.0, s = .35},
	deck = {n = "Off the deck", y = .94, l = .8, more = 0.0, s = .85},
	texas = {n = "Texas wedge"}}
## What is left of the driver without a tee, on top of what the lie takes from any club: its deep face has no room under a ball that sits down.
const DECK := {"rough": .74, "deep": .7, "sand": .7, "desert": .8, "path": .9}
const TEXAS := 11.0 ## how fast the putter can send it when it has longer grass to get through, in metres a second

## What you can play with a club from a lie. The first is what you get unless you choose. teed: the ball is on a peg, which the driver is made for.
static func shots(club: int, lie: String, teed := false) -> Array[String]:
	if club == 0 and not teed: return ["deck"]
	var out: Array[String] = ["texas" if club == PUTTER and lie in ["fairway", "rough", "path"] else "normal"]
	if club == PUTTER: return out
	if lie == "sand":
		if club >= WEDGE: out.append("splash")
		if club > WEDGE: out.append("flop")
		return out
	if club > WEDGE: out.append("flop")
	if club >= 4 and lie != "deep": out.append("bump")
	if club > 0 and club <= WEDGE: out.append("punch")
	return out

static var _made := {}
## A club as it behaves for one of those shots.
static func shaped(club: int, shot: String) -> Dictionary:
	if shot == "normal": return CLUBS[club]
	var key := "%d %s" % [club, shot]
	if _made.has(key): return _made[key]
	var c := CLUBS[club].duplicate()
	var q: Dictionary = SHOTS[shot]
	c.shot = shot
	c.n += ", " + q.n.to_lower()
	if shot == "texas":
		c.v = TEXAS
		var g: Dictionary = Course.SURFACE.fairway
		var k: float = g.c * BRUSH
		c.d = TEXAS / k - g.a / (k * k) * log(1 + TEXAS * k / g.a) # rolling to a stop on the fairway
	else:
		c.y *= q.y; c.l = minf(c.l * q.l + q.more, 62); c.s *= q.s
		_fit(c)
	_made[key] = c
	return c

## How much of a shot is left after what the ball lies in. A splash takes sand on purpose, so it is made for it.
static func share(c: Dictionary, lie: String) -> float:
	if c.get("shot") == "splash" and lie == "sand": return 1.0
	return Course.share(lie, c.l) * (DECK.get(lie, 1.0) if c.get("shot") == "deck" else 1.0)

static func _carry(c: Dictionary, speed: float) -> float:
	return flight(c, speed).y

## A straight shot in still air, until it is back at the height it left: how far it ends up right of the line, and how far it goes. effect: see Swing.effect.
static func flight(c: Dictionary, speed: float, effect := Vector4(1, 0, 0, 1)) -> Vector2:
	var b := Ball.new()
	var a: float = (c.l + effect.z) * PI / 180
	speed *= effect.w
	b.vy = speed * sin(a)
	b.vz = -speed * cos(a)
	var s: float = c.s * PI / 30 * effect.x
	b.wx = cos(deg_to_rad(effect.y)) * s
	b.wy = -sin(deg_to_rad(effect.y)) * s
	b.fly(1.0 / 120)
	while b.y > 0:
		b.fly(1.0 / 120)
	return Vector2(b.x, -b.z)

func pos() -> Vector3:
	return Vector3(x, y, z)

func to_pin() -> float:
	return Course.hyp(x - Course.pin.x, z - Course.pin.y)

const TAIL := .5 ## how much of a wind from behind the ball feels. Real golfers reckon with about half a yard for each mph behind them and a whole one against, and a full tailwind here gave twice that
## The wind as the ball feels it: all of it from the front and the sides, less from behind.
func _felt() -> Vector2:
	var way := Vector2(vx, vz).normalized()
	return wind - way * maxf(wind.dot(way), 0) * (1 - TAIL)

## Quadratic drag, plus lift from spin, through the wind.
func fly(dt: float) -> void:
	var air := _felt()
	var ux := vx - air.x
	var uy := vy
	var uz := vz - air.y
	var sp := sqrt(ux * ux + uy * uy + uz * uz)
	if sp == 0: sp = 1e-6
	var wl := sqrt(wx * wx + wy * wy + wz * wz)
	var r := .0213 * wl / sp
	r = minf(r, .5)
	var cd := .2336 + .279 * r # these two are fitted to the averages Trackman measured on the PGA and LPGA tours: carry, height and how steeply each club comes down
	var cl := .4406 * pow(r, .3454)
	const K := .0187
	var lift := K * cl * sp / wl if wl > 0 else 0.0
	var drag := -K * cd * sp
	vx += (drag * ux + lift * (wy * uz - wz * uy)) * dt
	vy += (-9.81 + drag * uy + lift * (wz * ux - wx * uz)) * dt
	vz += (drag * uz + lift * (wx * uy - wy * ux)) * dt
	if curl: # across the way it goes, so it bends more and more without falling out of the air
		var pull := curl * sp * dt
		var flat := maxf(sqrt(vx * vx + vz * vz), 1e-6)
		var ox := vx
		vx -= vz / flat * pull
		vz += ox / flat * pull
	x += vx * dt
	y += vy * dt
	z += vz * dt
	var d := 1 - dt / 22
	wx *= d
	wy *= d
	wz *= d

func step(dt: float) -> void:
	time += dt
	var was := pos()
	if not rolling:
		fly(dt)
		if Course.cuts: _banks(was)
		_trees(dt)
		var g := _ground(x, z) + RADIUS
		var name := _surface(x, z)
		if name != "water":
			dry = Vector2(x, z)
		elif y < Course.level(x, z):
			_end(splashed)
			return
		if y <= g:
			_bounce(g, name)
	if rolling:
		if _roll(dt):
			return
	else:
		var d := to_pin()
		var top := _ground(Course.pin.x, Course.pin.y)
		if d < .1 and y < top + .1 and Course.hyp(vx, vz) < 4:
			_end(holed)
			return
	_pole(was)
	if Course.decks: _rails(was)
	_walls()
	if Course.is_out(x, z) if rolling or y < Course.ground(x, z) + .1 else Course.past_end(x, z) or time > 90:
		_end(went_out)
	elif time > 60 and y < Course.ground(x, z) + .5: # it has had long enough, and lies where it is
		vx = 0; vy = 0; vz = 0
		_end(stopped)

# what is under the ball; the tests put it on flat ground
func _ground(px: float, pz: float) -> float: return Course.ground(px, pz)
func _surface(px: float, pz: float) -> String: return Course.surface(px, pz)
func _slope(px: float, pz: float) -> Vector2: return Course.slope(px, pz)

func vel() -> Vector3:
	return Vector3(vx, vy, vz)

func _end(what: Signal) -> void:
	moving = false
	what.emit()

const POLE := .013 ## how thick the flagstick is, from its middle
const POLE_TOP := 2.15 ## how far it stands above the green

## Comes off the flagstick. It looks along the whole way since the last step, or a fast ball would pass straight through.
## The stick bends and swallows much of the blow, so a putt that hits it squarely may be slow enough to drop, and a glancing one runs on to the side.
func _pole(was: Vector3) -> void:
	var a := Vector2(was.x - Course.pin.x, was.z - Course.pin.y)
	var go := Vector2(x, z) - Vector2(was.x, was.z)
	const NEAR := POLE + RADIUS
	var q := go.length_squared()
	if q < 1e-12 or a.dot(go) >= 0: return # going away from it
	var in_root := a.dot(go) ** 2 - q * (a.length_squared() - NEAR * NEAR)
	if in_root < 0: return
	var t := maxf((-a.dot(go) - sqrt(in_root)) / q, 0)
	if t > 1: return
	var h := lerpf(was.y, y, t)
	if h > _ground(Course.pin.x, Course.pin.y) + POLE_TOP: return
	var n := (a + go * t).normalized()
	var v := Vector2(vx, vz)
	var into := -v.dot(n)
	if into <= 0: return
	x = Course.pin.x + n.x * (NEAR + .0005)
	z = Course.pin.y + n.y * (NEAR + .0005)
	y = h
	var along := (v + n * into) * .9
	var out := along + n * into * .55 / (1 + .03 * into)
	vx = out.x; vz = out.y; vy *= .9
	wx *= .5; wy *= .5; wz *= .5
	gripped = false # it skids until its spin has caught up
	hit_pole.emit(into, v.normalized())

## Bounces off the walls of a bridge, from inside or outside.
func _rails(was: Vector3) -> void:
	var to := Course.railed(Vector2(was.x, was.z), Vector2(x, z), RADIUS)
	var off := Vector2(x, z) - to
	if off.length_squared() < 1e-10 or off.length_squared() > .25: return
	for q in Course.decks:
		var p: Vector2 = to - q.a
		if absf(p.cross(q.dir)) < q.wide + 1 and p.dot(q.dir) > 0 and p.dot(q.dir) < q.long and y > Course.over(q, p.dot(q.dir) / q.long) - q.top + q.wall: return # over the top
	var n := -off.normalized()
	var into := vx * n.x + vz * n.y
	x = to.x; z = to.y
	if into >= 0: return
	vx -= 1.5 * into * n.x; vz -= 1.5 * into * n.y
	if into < -1: hit_tree.emit(false)

## Comes off the upright side of a pot or a stream, from inside it.
func _banks(was: Vector3) -> void:
	var c := Course.cut_at(was.x, was.z)
	if not c or c[3] == "stream" and not c[1].wall: return
	var now := Course.cut_at(x, z)
	if now and is_same(now[1], c[1]): return
	if y > Course.ground(x, z) + RADIUS * .5 and not rolling: return # over the lip
	if Course.decks and Course.deck(was.x, was.z) > -1e2: return
	var d := func(u: float, v: float) -> float: return Course._pot(c[1], u, v) if c[3] == "pot" else Course.d_stream(u, v)
	var n := -Vector2(d.call(was.x + .05, was.z) - d.call(was.x - .05, was.z), d.call(was.x, was.z + .05) - d.call(was.x, was.z - .05)).normalized() # back in
	x = was.x; z = was.z
	var into := vx * n.x + vz * n.y
	if into >= 0: return
	var e := 1.25 if c[3] == "pot" else 1.5 # turf gives, stone does not
	vx = (vx - e * into * n.x) * .7
	vz = (vz - e * into * n.y) * .7
	if into < -1.5: hit_bank.emit(-into)

## Bounces off the clubhouse, and any other.
func _walls() -> void:
	var h: Array = Course.building(x, z, RADIUS)
	if not h: return
	var p := Course.house_xy(h, x, z)
	if y > Course.ground(h[0], h[1]) + h[5]: # on the roof: slide off
		vy = maxf(vy, 2)
		return
	var c := cos(h[4])
	var s := sin(h[4])
	var side: bool = absf(p.x) - h[2] > absf(p.y) - h[3]
	var nx: float = (c if side else s) * signf(p.x if side else p.y)
	var nz: float = (-s if side else c) * signf(p.x if side else p.y)
	var vn := vx * nx + vz * nz
	var out := RADIUS * 1.5 - maxf(absf(p.x) - h[2], absf(p.y) - h[3])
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
			var k := exp(-dt * (3.5 if Course.bare and t.k > 1 else 11.0)) # twigs hold it up less than leaves
			vx *= k
			vz *= k
			vy *= exp(-dt * 5)
			if time > t.quiet or time < t.quiet - 1:
				t.quiet = time + .9
				hit_tree.emit(true)

## Landing on turf, after A. R. Penner, "The run of a golf ball". The faster and flatter the ball comes in, the more it digs in and rebounds off the front of its own dent,
## which takes away most of its forward speed. Friction then turns what is left into roll, and backspin fights it.
const R := .0213
func _bounce(g: float, name: String) -> void:
	var s: Dictionary = Course.SURFACE[name]
	var sl := _slope(x, z)
	var n := Vector3(-sl.x, 1, -sl.y).normalized()
	var v := vel()
	var w := Vector3(wx, wy, wz)
	y = g
	var down := -v.dot(n)
	if down <= 0:
		return
	var speed := v.length()
	var along := v + n * down
	if along.length() > .01:
		var flat := rad_to_deg(acos(clampf(down / speed, 0, 1))) # 0 straight down, 90 skimming
		var tilt := deg_to_rad(minf(15.4 * speed / 18.6 * flat / 44.4, 24) * minf(1, down / 11) * s.dig) # a skimming ball hardly dents it
		n = (n * cos(tilt) - along.normalized() * sin(tilt)).normalized()
	var vn := -v.dot(n)
	var hard := minf(vn, 20)
	var e: float = s.e * (.51 - .0375 * hard + .000903 * hard * hard)
	var t := v + n * vn
	var slip := t + w.cross(-n * R)
	var size := slip.length()
	if size > .001:
		var push := minf(s.mu * (1 + e) * vn, size * 2 / 7) # enough to stop the slip, or as much as the turf can give
		slip /= size
		t -= slip * push
		w += n.cross(slip) * push / (.4 * R)
	t *= 1 - s.hold
	v = t + n * e * vn
	vx = v.x; vy = v.y; vz = v.z
	wx = w.x; wy = w.y; wz = w.z
	var up := v.dot(Vector3(-sl.x, 1, -sl.y).normalized())
	if up < .6:
		rolling = true
		gripped = false
	landed = true
	curl = 0
	bounced.emit(name, down, pos(), atan2(vx, -vz))

const TIRED := 14.0 ## after so many seconds of rolling the grass holds a ball more and more

## Returns true when the ball has finished. It skids first, until its spin matches its speed, and then rolls.
func _roll(dt: float) -> bool:
	var name := _surface(x, z)
	if name == "water":
		_end(splashed)
		return true
	dry = Vector2(x, z)
	var s: Dictionary = Course.SURFACE[name]
	if not gripped:
		var slip := Vector2(vx + R * wz, vz - R * wx)
		var push: float = s.mu * 9.81 * dt
		if slip.length() <= 3.5 * push: gripped = true
		else:
			slip = slip.normalized() * push
			vx -= slip.x
			vz -= slip.y
			wz -= slip.x / (.4 * R)
			wx += slip.y / (.4 * R)
	var sl := _slope(x, z)
	var sp := Course.hyp(vx, vz)
	var drag: float = s.a + (s.c * sp if landed else s.c * sp * BRUSH if name != "green" else 0.0) # long grass holds a fast ball harder
	rolled += dt
	drag *= 1 + .25 * maxf(0, rolled - TIRED) # or it could swing to and fro in a hollow for a minute
	var gx := -7.0 * sl.x
	var gz := -7.0 * sl.y
	var pull := Course.hyp(gx, gz)
	if pull > 0 and vx * gx + vz * gz >= 0: # the grass props a ball up on a gentle downslope, or it would never stop
		var free := maxf(0, 1 - s.prop / pull)
		gx *= free
		gz *= free
	if sp > .03:
		var k := minf(drag * dt / sp, 1)
		vx -= vx * k
		vz -= vz * k
	if sp > .03 or Course.hyp(gx, gz) > drag:
		vx += gx * dt
		vz += gz * dt
	var was := pos()
	x += vx * dt
	z += vz * dt
	if Course.cuts: _banks(was)
	if gripped:
		wx = vz / R
		wy = 0
		wz = -vx / R
	var g := _ground(x, z) + RADIUS
	if Course.cuts and g < y - .12 and Course.cut_at(x, z): # over the edge of a pot or a stream
		rolling = false
		vy = 0
		return false
	vy = (g - y) / dt
	y = g
	var px := x - Course.pin.x
	var pz := z - Course.pin.y
	var d := Course.hyp(px, pz)
	var q := Course.hyp(vx, vz)
	if d < .095:
		if q < 1.75:
			if q > .4 and absf(px * vz - pz * vx) / q < POLE + RADIUS and px * vx + pz * vz < 0: hit_pole.emit(q, Vector2(vx, vz) / q) # it taps the stick on its way down
			_end(holed)
			return true
		vx -= px / d * dt * 9
		vz -= pz / d * dt * 9
	still = still + dt if q < (.05 if rolled < TIRED else .12) else 0.0
	if still > .25:
		vx = 0
		vy = 0
		vz = 0
		_end(stopped)
		return true
	return false
