extends Node
## The shape of the whole course: eighteen holes on one piece of land. The ball, the ground you see and the buggy all use this.
## Heights and distances are worked out once by tools/bake.tscn and stored in assets/course.bin. If you change anything here that
## alters the ground, run: godot --headless tools/bake.tscn

const X0 := -575.0
const Z0 := -576.0
const CELL := 1.5
const NX := 768
const NZ := 704
const X1 := X0 + NX * CELL
const Z1 := Z0 + NZ * CELL
const EDGE := 14.0 ## this close to the end of the land is out of bounds

const WATER := -1.3
const YD := 1.0936

## How a ball takes to the ground. e: bounce, against firm turf. mu: grip on a skidding ball. dig: how easily it dents. hold: forward speed the grass or sand swallows at each bounce.
## a, c: what slows a rolling ball, metres a second each second, always and for each metre a second of speed. On a green c is only for a ball that came from the air: a putt rolls true. prop: how much of a downhill pull the grass holds.
const SURFACE := {
	"green": {e = .92, mu = .37, dig = .80, hold = .11, a = .6, c = .34, prop = 0.0}, "fairway": {e = .97, mu = .35, dig = .66, hold = .13, a = 1.05, c = .6, prop = 1.7},
	"rough": {e = .8, mu = .42, dig = .95, hold = .24, a = 2.0, c = 1.1, prop = 2.2}, "deep": {e = .45, mu = .6, dig = 1.2, hold = .5, a = 6.0, c = 2.0, prop = 3.0},
	"sand": {e = .12, mu = .7, dig = 1.6, hold = .6, a = 12.0, c = 4.0, prop = 4.0}, "water": {e = 0.0, mu = 0.0, dig = 0.0, hold = 0.0, a = 9.0, c = 0.0, prop = 0.0},
	"path": {e = 1.5, mu = .3, dig = 0.0, hold = 0.0, a = 1.4, c = 0.0, prop = 0.0}}
## How much of a full shot you get from each lie.
const LIE := {"green": 1.0, "fairway": 1.0, "rough": .88, "deep": .74, "sand": .72, "water": 1.0, "path": .94}

## What a club loses in long grass or sand: the less loft, the more the ground grabs it. k is 0 for a wedge, 1 for a driver.
static func share(lie: String, loft: float) -> float:
	var k := clampf((31 - loft) / 18.5, 0, 1)
	match lie:
		"rough": return .90 - .12 * k
		"deep": return .76 - .34 * k
		"sand": return .62 - .24 * k
	return LIE[lie]

## Trees. tr: trunk radius, th: height of bare trunk the ball can hit, y0 and y1: canopy, cr: canopy radius.
const SPECIES := [
	{n = "pine", tr = .23, th = 9.0, y0 = 6.8, y1 = 13.8, cr = 3.0, cone = false, cy = 10.3},
	{n = "spruce", tr = .2, th = 2.5, y0 = 1.2, y1 = 14.5, cr = 2.7, cone = true, cy = 4.6},
	{n = "birch", tr = .13, th = 5.0, y0 = 3.4, y1 = 11.8, cr = 2.2, cone = false, cy = 7.6},
	{n = "oak", tr = .36, th = 3.6, y0 = 2.8, y1 = 10.6, cr = 4.5, cone = false, cy = 6.7}]

## Each hole: par, the tee, a bend (or none), the green, the green's size, and which side the buggy path runs (1 is right).
## The first hole keeps the exact shape it had when it was the only one.
const PLAN := [
	{par = 4, at = [[0, 0], [45, -330]], r = 13.5, path = -1},
	{par = 3, at = [[95, -384], [205, -404]], r = 12.5, path = 1},
	{par = 4, at = [[205, -352], [165, -160], [185, 20]], r = 14.0, path = 1},
	{par = 5, at = [[238, 62], [292, -150], [285, -418]], r = 15.0, path = 1},
	{par = 3, at = [[332, -446], [470, -412]], r = 14.5, path = -1},
	{par = 4, at = [[488, -360], [425, -190], [452, -40]], r = 13.0, path = 1},
	{par = 5, at = [[498, 5], [520, 250], [330, 372]], r = 15.0, path = -1},
	{par = 3, at = [[285, 392], [165, 352]], r = 12.0, path = 1},
	{par = 4, at = [[215, 290], [178, 120], [48, 104]], r = 14.0, path = 1},
	{par = 4, at = [[-80, 24], [-108, -160], [-78, -334]], r = 13.5, path = -1},
	{par = 3, at = [[-112, -392], [-238, -404]], r = 13.0, path = 1},
	{par = 5, at = [[-222, -348], [-180, -130], [-192, 116]], r = 14.5, path = 1},
	{par = 4, at = [[-238, 160], [-292, 0], [-284, -186]], r = 13.0, path = 1},
	{par = 4, at = [[-322, -226], [-318, -400], [-432, -478]], r = 13.5, path = 1},
	{par = 5, at = [[-478, -440], [-452, -220], [-396, 8]], r = 15.0, path = -1},
	{par = 4, at = [[-398, 58], [-408, 240], [-292, 352]], r = 13.0, path = 1},
	{par = 4, at = [[-246, 382], [-110, 398], [22, 386]], r = 13.5, path = 1},
	{par = 4, at = [[74, 372], [62, 210], [-62, 128]], r = 15.0, path = 1}]

## Lakes: centre, half width, half length, turn, and a scale that keeps the first one as it was.
const LAKES := [
	[66.0, -205.0, 29.0, 58.0, 0.0, 30.0], [402.0, -425.0, 34.0, 22.0, .25, 24.0], [425.0, 200.0, 32.0, 62.0, -.15, 36.0],
	[-142.0, -40.0, 15.0, 46.0, .1, 18.0], [-20.0, 292.0, 42.0, 34.0, .3, 36.0], [-502.0, -150.0, 22.0, 56.0, -.1, 26.0],
	[-176.0, -432.0, 26.0, 13.0, -.1, 16.0], [-338.0, 212.0, 17.0, 30.0, .2, 20.0]]
const BUNKERS_1 := [[-13.0, -212.0, 8.5], [27.0, -322.0, 5.5], [62.0, -338.0, 6.0], [40.0, -309.0, 4.5]]
## The clubhouse: centre, half width, half depth, turn, height.
const HOUSE := [-22.0, 72.0, 13.0, 6.0, .25, 4.2]

const TILE := 36.0
const TX := 33
const TZ := 30

var grid := PackedFloat32Array() ## height of every corner of the ground
var field := PackedFloat32Array() ## distance to short grass, green, sand and path; four for every corner
var paths: Array[PackedVector2Array] = []
var holes: Array[Dictionary] = []
var bunkers: Array[Array] = []
var trees: Array[Dictionary] = []
var plants := {}
var pin := Vector2(48, -333) ## the hole being played
var _near: Array[Dictionary] = []
var _wood := {} ## trees by 16 m square

func _init() -> void:
	_plan()
	if ResourceLoader.exists("res://assets/course.bin") or FileAccess.file_exists("res://assets/course.bin"): _load()

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	for i in PLAN.size():
		var p: Dictionary = PLAN[i]
		rng.seed = 100 + i * 17
		var a: Array = p.at
		var line := []
		if i == 0:
			for k in 23: line.append([fair_x(-15.0 * k), -15.0 * k])
		elif a.size() == 2: line = a.duplicate(true)
		else: # a smooth bend that passes close to the middle point
			var mx: float = 2.0 * a[1][0] - .5 * (a[0][0] + a[2][0])
			var mz: float = 2.0 * a[1][1] - .5 * (a[0][1] + a[2][1])
			mx = lerpf(a[1][0], mx, .6)
			mz = lerpf(a[1][1], mz, .6)
			for k in 25:
				var t := k / 24.0
				line.append([(1 - t) * (1 - t) * a[0][0] + 2 * t * (1 - t) * mx + t * t * a[2][0], (1 - t) * (1 - t) * a[0][1] + 2 * t * (1 - t) * mz + t * t * a[2][1]])
		var s := [0.0]
		for k in range(1, line.size()): s.append(s[-1] + hyp(line[k][0] - line[k - 1][0], line[k][1] - line[k - 1][1]))
		var h := {n = i + 1, par = p.par, line = line, s = s, length = s[-1], tx = float(a[0][0]), tz = float(a[0][1]), gx = float(a[-1][0]), gz = float(a[-1][1]), r = float(p.r), side = p.path}
		var d := Vector2(line[1][0] - line[0][0], line[1][1] - line[0][1]).normalized()
		h.dx = 0.0 if i == 0 else float(d.x)
		h.dz = -1.0 if i == 0 else float(d.y)
		var e := Vector2(line[-1][0] - line[-2][0], line[-1][1] - line[-2][1]).normalized()
		h.ex = float(e.x)
		h.ez = float(e.y)
		h.wide = 10.0 if p.par == 3 else 15.0
		h.from = maxf(h.length - 38, 30) if p.par == 3 else 66.0
		h.to = h.length - 13.0
		h.wave = rng.randf() * TAU
		# how the green lies: higher at the back, a shoulder one way and a swale the other
		var a1 := rng.randf() * TAU
		h.green = [rng.randf_range(.012, .022), rng.randf_range(-.012, .012), rng.randf_range(.12, .34), cos(a1), sin(a1), rng.randf_range(.08, .2), rng.randf() * TAU, rng.randf() * TAU]
		holes.append(h)
		if i == 0:
			for b: Array in BUNKERS_1: bunkers.append(b)
			continue
		# bunkers by the green, never straight in front, and beside where a good drive ends
		var ang := [1.25, -1.35, 2.7] if rng.randf() < .5 else [-1.2, 1.4, -2.6]
		for k in (3 if p.par != 4 or rng.randf() < .6 else 2):
			var r: float = rng.randf_range(4.2, 6.4)
			var t: float = ang[k] + rng.randf_range(-.25, .25) + PI # measured from the way you come in
			var out: float = h.r * 1.13 + r * 1.13 + rng.randf_range(1.2, 2.6)
			bunkers.append([h.gx + (h.ex * cos(t) - h.ez * sin(t)) * out, h.gz + (h.ez * cos(t) + h.ex * sin(t)) * out, r])
		if p.par > 3:
			for k in (1 if p.par == 4 else 2):
				var q := along(h, 192.0 + rng.randf_range(-12, 14) + k * 105)
				var sd: float = -h.side * (h.wide + rng.randf_range(1, 5)) # away from the path
				bunkers.append([q[0] - q[3] * sd, q[1] + q[2] * sd, rng.randf_range(5.5, 8.0)])
	for j in TZ:
		for i in TX:
			var x := X0 + (i + .5) * TILE
			var z := Z0 + (j + .5) * TILE
			var n := {h = [], b = [], l = []}
			for h in holes:
				if line_at(h, x, z)[0] < 26 + 62: n.h.append(h)
			for b in bunkers:
				if hyp(b[0] - x, b[1] - z) < 26 + 34: n.b.append(b)
			for l: Array in LAKES:
				if _lake(l, x, z) < 64 + 26 * l[5] / minf(l[2], l[3]): n.l.append(l)
			_near.append(n)
	# the level each green and tee sits at
	for h in holes:
		if h.n == 1:
			h.gy = 5.2
			h.ty = 8.2
			continue
		h.gy = _land(h.gx, h.gz) + .9
		h.ty = _land(h.tx, h.tz) + 1.3
	for h in holes: h.pin = Vector2(48, -333) if h.n == 1 else _pin(h)

func _pin(h: Dictionary) -> Vector2: # a fairly level spot on the green
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + h.n
	var best := Vector2(h.gx, h.gz)
	var least := 1e9
	for i in 40:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf()) * (float(h.r) - 5)
		var p := Vector2(h.gx + cos(a) * q, h.gz + sin(a) * q)
		var s := slope(p.x, p.y).length()
		if s < .03 and q > 3: return p
		if s < least: least = s; best = p
	return best

func _load() -> void:
	var f := FileAccess.open_compressed("res://assets/course.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var n := (NX + 1) * (NZ + 1)
	grid = f.get_buffer(n * 4).to_float32_array()
	field = f.get_buffer(n * 16).to_float32_array()
	for i in f.get_32(): paths.append(f.get_var())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/plants.json"))
	plants = d.inst
	for t: Array in d.trees: add_tree({x = float(t[0]), z = float(t[1]), y = float(t[2]), s = float(t[3]), k = int(t[4]), tr = float(t[5]), quiet = 0.0})

func add_tree(t: Dictionary) -> void:
	trees.append(t)
	var r := 7
	for i in range(floori((t.x - r) / 16), floori((t.x + r) / 16) + 1):
		for j in range(floori((t.z - r) / 16), floori((t.z + r) / 16) + 1):
			_wood.get_or_add(Vector2i(i, j), []).append(t)

## Every tree that reaches within a few metres of here.
func trees_near(x: float, z: float) -> Array:
	return _wood.get(Vector2i(floori(x / 16), floori(z / 16)), [])

func near(x: float, z: float) -> Dictionary:
	return _near[clampi(int((z - Z0) / TILE), 0, TZ - 1) * TX + clampi(int((x - X0) / TILE), 0, TX - 1)]

static func ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)

static func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

static func fair_x(z: float) -> float:
	return 45 * ss(110, 320, -z)

static func blob(x: float, z: float, cx: float, cz: float, r: float) -> float:
	var a := atan2(z - cz, x - cx)
	return sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz)) - r * (1 + .1 * sin(2 * a + .6) + .05 * sin(3 * a))

## How far from the middle of a hole, and how far along it.
static func line_at(h: Dictionary, x: float, z: float) -> Array:
	var best := 1e18
	var at := 0.0
	var l: Array = h.line
	for k in l.size() - 1:
		var ax: float = l[k][0]
		var az: float = l[k][1]
		var bx: float = l[k + 1][0] - ax
		var bz: float = l[k + 1][1] - az
		var t := clampf(((x - ax) * bx + (z - az) * bz) / (bx * bx + bz * bz), 0, 1)
		var ex := ax + bx * t - x
		var ez := az + bz * t - z
		var d := ex * ex + ez * ez
		if d < best:
			best = d
			at = lerpf(h.s[k], h.s[k + 1], t)
	return [sqrt(best), at]

## The point this far along a hole, and the way it runs there: x, z, dx, dz.
static func along(h: Dictionary, s: float) -> Array:
	var l: Array = h.line
	var k := 0
	while k < l.size() - 2 and h.s[k + 1] < s: k += 1
	var dx: float = l[k + 1][0] - l[k][0]
	var dz: float = l[k + 1][1] - l[k][1]
	var n := hyp(dx, dz)
	var t := (s - float(h.s[k])) / n
	return [l[k][0] + dx * t, l[k][1] + dz * t, dx / n, dz / n]

func d_fair(x: float, z: float) -> float:
	var d := 1e3
	for h: Dictionary in near(x, z).h:
		if h.n == 1:
			d = minf(d, hyp(maxf(absf(x - fair_x(z)) - (15 + 3 * sin(z * .03) - 8), 0), maxf(absf(-z - 182) - 114, 0)) - 8)
			continue
		var q := line_at(h, x, z)
		var s := clampf(q[1], h.from, h.to)
		var e: float = q[0]
		if s != q[1]:
			var p := along(h, s)
			e = hyp(p[0] - x, p[1] - z)
		d = minf(d, e - h.wide - (3 * sin(s * .03 + h.wave) if h.par > 3 else 0.0))
	return d

func d_green(x: float, z: float) -> float:
	var d := 1e3
	for h: Dictionary in near(x, z).h: d = minf(d, blob(x, z, h.gx, h.gz, h.r))
	return d

## Along and across a tee, from its middle.
static func tee_xy(h: Dictionary, x: float, z: float) -> Vector2:
	return Vector2((x - h.tx) * -h.dz + (z - h.tz) * h.dx, (x - h.tx) * h.dx + (z - h.tz) * h.dz)

static func d_tee_of(h: Dictionary, x: float, z: float) -> float:
	return maxf(absf((x - h.tx) * -h.dz + (z - h.tz) * h.dx) - 4, absf((x - h.tx) * h.dx + (z - h.tz) * h.dz) - 5)

func d_tee(x: float, z: float) -> float:
	var d := 1e3
	for h: Dictionary in near(x, z).h: d = minf(d, d_tee_of(h, x, z))
	return d

## Which hole's tee this is, or -1.
func tee_here(x: float, z: float) -> int:
	for h: Dictionary in near(x, z).h:
		if d_tee_of(h, x, z) < .6: return h.n - 1
	return -1

func d_bunker(x: float, z: float) -> float:
	var d := 1e9
	for b: Array in near(x, z).b: d = minf(d, blob(x, z, b[0], b[1], b[2]))
	return d

static func _lake(l: Array, x: float, z: float) -> float:
	if l[4] == 0.0: return (hyp((x - l[0]) / l[2], (z - l[1]) / l[3]) - 1) * l[5]
	var c := cos(l[4])
	var s := sin(l[4])
	return (hyp(((x - l[0]) * c + (z - l[1]) * s) / l[2], ((z - l[1]) * c - (x - l[0]) * s) / l[3]) - 1) * l[5]

func d_lake(x: float, z: float) -> float:
	var d := 1e3
	for l: Array in near(x, z).l: d = minf(d, _lake(l, x, z))
	return d

func d_path(x: float, z: float) -> float:
	return _sample(field, 4, 3, x, z)

func _sample(a: PackedFloat32Array, n: int, o: int, x: float, z: float) -> float:
	var u := clampf((x - X0) / CELL, 0, NX - .001)
	var v := clampf((z - Z0) / CELL, 0, NZ - .001)
	var k := (int(v) * (NX + 1) + int(u)) * n + o
	return lerpf(lerpf(a[k], a[k + n], u - int(u)), lerpf(a[k + (NX + 1) * n], a[k + (NX + 2) * n], u - int(u)), v - int(v))

static func _rolls(x: float, z: float) -> float:
	var h := 4.3 + 1.5 * sin(x * .021 + 1) * cos(z * .017) + .7 * sin(x * .05 + z * .043)
	return h + (1.25 * sin(z * .062 + x * .03 + .8) + .42 * sin(x * .16 - z * .05 + 2) + .3 * sin(z * .17 + x * .06)) # rolls and hollows

## The first hole, exactly as it was.
func _first(x: float, z: float) -> float:
	var fx := fair_x(z)
	var off := absf(x - fx)
	var h := 4.3 + 1.5 * sin(x * .021 + 1) * cos(z * .017) + .7 * sin(x * .05 + z * .043)
	h += 1.25 * sin(z * .062 + x * .03 + .8) + .42 * sin(x * .16 - z * .05 + 2) + .3 * sin(z * .17 + x * .06)
	h += (x - fx) * -.03 # the whole fairway leans towards the lake
	h += (11 + 4 * sin(z * .021 + x * .01)) * ss(55, 190, off) + 13 * ss(372, 470, -z) + 4 * ss(20, 80, z)
	h = lerpf(-3.6, h, ss(-7, 17, _lake(LAKES[0], x, z)))
	var gx := x - 45.0
	var gz := z + 330.0
	# two-tier green: a ridge behind the pin, and a swale that drains it front right
	var g := 5.2 - .02 * gz - .01 * gx + .34 * ss(1.4, 9.8, -gz * .8 - gx * .5) + .085 * sin(.24 * gx - .19 * gz + .4) - .2 * ss(4, 14, gx * .7 + gz * .7)
	h = lerpf(g, h, ss(-.5, 13, blob(x, z, 45, -330, 13.5)))
	return lerpf(8.2, h, ss(0, 34, maxf(absf(x) - 4, absf(z) - 5)))

## 1 where the ground is the first hole's own, 0 where it is the rest of the course.
static func first_share(x: float, z: float) -> float:
	var o := x - fair_x(z)
	return 1 - ss(0, 35, hyp(maxf(maxf(-50 - o, o - 95), 0), maxf(maxf(-358 - z, z - 40), 0)))

func _wide(x: float, z: float) -> float: # the land away from the first hole, before greens and tees are cut into it
	var h := _rolls(x, z) + 4.2 + 3.4 * sin(x * .0083 + .6) * cos(z * .0071 - .4) + 2.2 * sin(x * .0047 - z * .0059 + 1)
	var e := minf(minf(x - X0, X1 - x), minf(z - Z0, Z1 - z))
	h += 13 * (1 - ss(0, 80, e))
	if h < 2.5: h = 2.5 - (2.5 - h) * .25
	var d := 1e3
	for l: Array in near(x, z).l: d = minf(d, _lake(l, x, z))
	h = lerpf(minf(h, 2.2), h, ss(8, 62, d)) # lakes lie in hollows
	return lerpf(-3.6, h, ss(-7, 17, d))

func _land(x: float, z: float) -> float:
	var k := first_share(x, z)
	return _first(x, z) if k >= 1 else _wide(x, z) if k <= 0 else lerpf(_wide(x, z), _first(x, z), k)

func height(x: float, z: float) -> float:
	var h := _land(x, z)
	var n := near(x, z)
	for q: Dictionary in n.h:
		if q.n == 1: continue
		var e := blob(x, z, q.gx, q.gz, q.r)
		if e < 13:
			var f: float = (x - q.gx) * q.ex + (z - q.gz) * q.ez # towards the back
			var r: float = (z - q.gz) * q.ex - (x - q.gx) * q.ez
			var a: Array = q.green
			var w: float = f * a[3] + r * a[4]
			var g: float = q.gy + a[0] * f + a[1] * r + a[2] * ss(1.4, 9.8, w) + .075 * sin(.24 * f - .19 * r + a[6]) - a[5] * ss(4, 14, f * sin(a[7]) + r * cos(a[7]))
			h = lerpf(g, h, ss(-.5, 13, e))
		e = d_tee_of(q, x, z)
		if e < 16: h = lerpf(q.ty, h, ss(0, 16, e))
	return h - .95 * (1 - ss(-2.6, .4, d_bunker(x, z)))

func surface(x: float, z: float) -> String:
	if d_lake(x, z) < 11 and height(x, z) < WATER:
		return "water"
	if d_bunker(x, z) < 0:
		return "sand"
	var g := d_green(x, z)
	if g < 0:
		return "green"
	var f := d_fair(x, z)
	if f < 0 or g < 1.8 or d_tee(x, z) < 0:
		return "fairway"
	if d_path(x, z) < 0:
		return "path"
	return "rough" if f < 13 or g < 13 else "deep"

## Height of the ground mesh, triangle by triangle.
func ground(x: float, z: float) -> float:
	var u := clampf((x - X0) / CELL, 0, NX - .001)
	var v := clampf((z - Z0) / CELL, 0, NZ - .001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var k := j * (NX + 1) + i
	var p := grid[k]
	var q := grid[k + 1]
	var r := grid[k + NX + 1]
	var s := grid[k + NX + 2]
	return p + (q - p) * a + (r - p) * b if a + b < 1 else s + (r - s) * (1 - a) + (q - s) * (1 - b)

func slope(x: float, z: float) -> Vector2:
	return Vector2((height(x + .3, z) - height(x - .3, z)) / .6, (height(x, z + .3) - height(x, z - .3)) / .6)

func is_wet(x: float, z: float) -> bool:
	return d_lake(x, z) < 11 and height(x, z) < WATER - .15

static func is_out(x: float, z: float) -> bool:
	return x < X0 + EDGE or x > X1 - EDGE or z < Z0 + EDGE or z > Z1 - EDGE

## Where in the clubhouse's own directions a point is, and how far outside its walls.
static func house_xy(x: float, z: float) -> Vector2:
	var c := cos(HOUSE[4])
	var s := sin(HOUSE[4])
	return Vector2((x - HOUSE[0]) * c - (z - HOUSE[1]) * s, (x - HOUSE[0]) * s + (z - HOUSE[1]) * c)

static func d_house(x: float, z: float) -> float:
	var p := house_xy(x, z)
	return maxf(absf(p.x) - HOUSE[2], absf(p.y) - HOUSE[3])

static func canopy(k: int, y: float) -> float:
	var q: Dictionary = SPECIES[k]
	if y < q.y0 or y > q.y1:
		return 0
	if q.cone:
		return q.cr * (1 - (y - q.y0) / (q.y1 - q.y0))
	return q.cr * sqrt(maxf(0, 1 - pow((y - q.cy) / (q.y1 - q.cy), 2)))

func yards(i: int) -> int:
	return roundi(PLAN_1_YARDS if i == 0 else holes[i].length * YD)
const PLAN_1_YARDS := 368.0

## Metres in, yards out, and feet once you are close.
static func dist_text(m: float) -> String:
	return "%d ft" % roundi(m * 3.2808) if m < 18 else "%d yd" % roundi(m * YD)
