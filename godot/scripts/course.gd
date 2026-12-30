extends Node
## The shape of the course being played: eighteen holes on one piece of land. The ball, the ground you see and the buggy all use this.
## scripts/courses.gd lists the courses; use() changes to another. Heights and distances are worked out once by tools/bake.tscn and stored
## in assets/course.bin (course_1.bin and so on for the others). If you change anything that alters the ground, run: godot --headless tools/bake.tscn -- <which course>

const CELL := 1.5
# The land: its corner, and how many cells it is wide and deep. A course may have land of its own shape: "land" in Courses.ALL, x, z, and cells in multiples of 64.
var X0 := -575.0
var Z0 := -576.0
var NX := 768
var NZ := 704
var X1 := X0 + NX * CELL
var Z1 := Z0 + NZ * CELL
const EDGE := 14.0 ## this close to the end of the land is out of bounds

const WATER := -1.3
const YD := 1.0936
const FT := 3.2808

## How a ball takes to the ground. e: bounce, against firm turf. mu: grip on a skidding ball. dig: how easily it dents. hold: forward speed the grass or sand swallows at each bounce.
## a, c: what slows a rolling ball, metres a second each second, always and for each metre a second of speed. On a green c is only for a ball that came from the air: a putt rolls true. prop: how much of a downhill pull the grass holds.
const SURFACE := {
	"green": {e = .92, mu = .37, dig = .80, hold = .11, a = .6, c = .34, prop = 0.0}, "fairway": {e = .97, mu = .35, dig = .66, hold = .13, a = 1.05, c = .6, prop = .3},
	"rough": {e = .8, mu = .42, dig = .95, hold = .24, a = 2.0, c = 1.1, prop = .3}, "deep": {e = .45, mu = .6, dig = 1.2, hold = .5, a = 6.0, c = 2.0, prop = 3.0},
	"sand": {e = .12, mu = .7, dig = 1.6, hold = .6, a = 12.0, c = 4.0, prop = 4.0}, "water": {e = 0.0, mu = 0.0, dig = 0.0, hold = 0.0, a = 9.0, c = 0.0, prop = 0.0},
	"desert": {e = 1.05, mu = .42, dig = .55, hold = .22, a = 2.6, c = .9, prop = 1.0},
	"path": {e = 1.5, mu = .3, dig = 0.0, hold = 0.0, a = 1.4, c = 0.0, prop = 0.0}}
## How much of a full shot you get from each lie.
const LIE := {"green": 1.0, "fairway": 1.0, "rough": .88, "deep": .74, "sand": .72, "water": 1.0, "path": .94, "desert": .86}

## What a club loses in long grass or sand: the less loft, the more the ground grabs it. k is 0 for a wedge, 1 for a driver.
static func share(lie: String, loft: float) -> float:
	var k := clampf((31 - loft) / 18.5, 0, 1)
	match lie:
		"rough": return .90 - .12 * k
		"deep": return .76 - .34 * k
		"sand": return .62 - .24 * k
		"desert": return .90 - .16 * k
	return LIE[lie]

## Trees. tr: trunk radius, th: height of bare trunk the ball can hit, y0 and y1: canopy, cr: canopy radius.
const SPRIGS := {heather = 95.0, marram = 120.0, mound = 450.0, bluebell = 80.0} ## small plants made in Blender, and how far off they are drawn
const SPECIES := [
	{n = "pine", tr = .23, th = 9.0, y0 = 6.8, y1 = 13.8, cr = 3.0, cone = false, cy = 10.3},
	{n = "spruce", tr = .2, th = 2.5, y0 = 1.2, y1 = 14.5, cr = 2.7, cone = true, cy = 4.6},
	{n = "birch", tr = .13, th = 5.0, y0 = 3.4, y1 = 11.8, cr = 2.2, cone = false, cy = 7.6},
	{n = "oak", tr = .36, th = 3.6, y0 = 2.8, y1 = 10.6, cr = 4.5, cone = false, cy = 6.7},
	{n = "palm", tr = .17, th = 8.6, y0 = 7.4, y1 = 11.4, cr = 2.5, cone = false, cy = 9.4},
	{n = "saguaro", tr = .27, th = 6.4, y0 = 2.6, y1 = 5.6, cr = 1.0, cone = false, cy = 4.0},
	{n = "cherry", tr = .28, th = 2.2, y0 = 2.5, y1 = 7.6, cr = 4.0, cone = false, cy = 4.9},
	{n = "kuro", tr = .24, th = 6.6, y0 = 3.2, y1 = 8.9, cr = 3.0, cone = false, cy = 6.0}, # black pine
	{n = "acacia", tr = .25, th = 1.9, y0 = 4.7, y1 = 7.1, cr = 4.5, cone = false, cy = 6.0},
	{n = "fever", tr = .25, th = 2.6, y0 = 5.4, y1 = 11.2, cr = 3.1, cone = false, cy = 8.3},
	{n = "post", tr = 1.0, th = 1.0, y0 = 0.0, y1 = .01, cr = 0.0, cone = true, cy = 0.0}] # part of a gate and the like, as high as its size

## Made in Blender, on the land one plays on: how far to the side the solid parts of each stand, how thick they are and how high.
const PIECES := {phone = [[0.0, .65, 2.6]], torii = [[-3.1, .36, 6.4], [3.1, .36, 6.4]], pagoda = [[0.0, 5.7, 30.0]], lantern = [[0.0, .36, 2.4]], pump = [[0.0, .7, 9.0]], lighthouse = [[0.0, 3.2, 18.0]], cabin_0 = [[-2.4, 3.0, 9.0], [2.4, 3.0, 9.0]], cabin_1 = [[-1.9, 2.8, 9.0], [1.9, 2.8, 9.0]], cabin_2 = [[-3.2, 3.0, 9.0], [0.0, 3.0, 9.0], [3.2, 3.0, 9.0]], baobab_0 = [[0.0, 2.1, 6.4]], baobab_1 = [[0.0, 2.4, 5.4]]}

## Where they stand: name, x, z, which way they look, how far they are sunk, and their size. A lantern beside each tee, where the course has them.
func pieces() -> Array:
	var all: Array = about.get("models", []).map(func(q: Array) -> Array: return q if q.size() > 5 else q + [1.0])
	if about.has("lanterns"): for h: Dictionary in holes: all.append(["lantern", h.tx + h.dz * h.side * -5.2 - h.dx * .6, h.tz + h.dx * h.side * 5.2 - h.dz * .6, atan2(h.dx, h.dz), 0.0, 1.0])
	if about.has("lodge"): for h: Array in about.houses: # and smaller ones for the houses there
		var turned: bool = h[3] > h[2]
		all.append([about.lodge[0], h[0], h[1], h[4] + (PI / 2 if turned else 0.0), ground(h[0], h[1]) - Town.base(h) + .3, maxf(h[2], h[3]) / about.lodge[1]])
	return all

## How high one of them stands: boats float, and cabins on stilts stay clear of the waves.
func stands(q: Array) -> float:
	var y: float = ground(q[1], q[2]) if q[1] > X0 and q[1] < X1 and q[2] > Z0 and q[2] < Z1 else beyond(q[1], q[2])
	return WATER if q[0].begins_with("boat") else maxf(y, WATER + 1.3) - q[4] if q[0].begins_with("cabin") else y - q[4]

const TILE := 36.0
var TX := 33
var TZ := 30

var id := 0 ## which course this is
var about: Dictionary ## its entry in Courses.ALL
var lakes: Array
var ponds: Array[PackedVector2Array] = [] ## lakes with the outline they have on a map
var waters: Array ## all of them, each about as an oval the way lakes has them: for finding water, not for its edge
var mats: Array[Vector2] = [] ## where you hit from on the driving range. Empty on a course
var marks: Array[Vector2] = [] ## flags out there without a green
var bare := false ## the broad trees have no leaves to stop a ball
var hollow := 62.0 ## how far from a lake the land is still low
var house: Array ## the clubhouse: centre, half width, half depth, turn, height
var grid := PackedFloat32Array() ## height of every corner of the ground
var field := PackedFloat32Array() ## distance to short grass, green, sand and path; four for every corner
var paths: Array[PackedVector2Array] = []
var decks: Array[Dictionary] = [] ## the same once they can be stood on
var links: Array[Dictionary] = [] ## narrow ways over water: from a to b, half as wide as half, at the heights ya and yb. stone: a bridge
var holes: Array[Dictionary] = []
var bunkers: Array[Array] = []
var trees: Array[Dictionary] = []
var plants := {}
var pin := Vector2(48, -333) ## the hole being played
var pots: Array[Dictionary] = [] ## deep bunkers with an upright wall: x, z, size r, how many times longer than wide, c and s: the turn, how deep, and y: their floor
var streams: Array[Dictionary] = [] ## running water: pts, half (its width), y (its level) and s (how far along) for each point, bank: how high the land stands over it, deep, wall: whether its sides are upright, step: how high its falls are where it is steep, flat: the level of a pond, meets: from which point on it lies in another stream, pace
var cuts := false ## there are pots or streams. They are cut out of the ground sharply, finer than its cells could show
var _near: Array[Dictionary] = []
var _yard := 0.0 ## how high the ground is by the clubhouse
var _wood := {} ## trees by 16 m square

func _init() -> void:
	use(0)

var drawn := false ## its fairways and greens have the shapes they have on a map (tools/maps.py), kept in field. Elsewhere they are worked out from its holes
var shape := PackedFloat32Array() ## those shapes, for tools/bake.tscn, before there is a stored course
var seas: Array[PackedVector2Array] = [] ## the open sea, as outlines that reach far beyond the land
var shore := {} ## how its edge lies: sand: how wide the beach is, rise: over how far the land comes up from it, dunes: how high they stand behind it, bed: how steeply the bottom falls away
var relief: Array[Dictionary] = [] ## how high the real land lies, where a course is made after it: a fine net of the course, and a wide one of the country round it. See tools/maps.py
var _outside := PackedVector2Array() ## what is out of bounds, besides the end of the land

var _kept := {} ## the stored ground, between the two times that it is asked for
func _ground() -> Dictionary:
	if not _kept: _kept = Stored.read(file("course", "bin"), NX + 1, NZ + 1)
	return _kept

func _growing() -> String: # what grows there
	if FileAccess.file_exists(file("plants", "json")): return FileAccess.get_file_as_string(file("plants", "json"))
	return FileAccess.open_compressed(file("plants", "bin"), FileAccess.READ, FileAccess.COMPRESSION_ZSTD).get_as_text()

## Changes to another course. Whoever shows the old one has to be made anew.
func use(which: int) -> void:
	id = clampi(which, 0, Courses.ALL.size() - 1)
	about = Courses.ALL[id]
	lakes = about.lakes
	house = about.house
	hollow = about.get("hollow", 62.0)
	mats.clear()
	for m: Array in about.get("mats", []): mats.append(Vector2(m[0], m[1]))
	marks.clear()
	for m: Array in about.get("marks", []): marks.append(Vector2(m[0], m[1]))
	bare = Courses.LOOKS[about.season].bare
	var land: Array = about.get("land", [-575.0, -576.0, 768, 704])
	X0 = land[0]; Z0 = land[1]; NX = land[2]; NZ = land[3]
	X1 = X0 + NX * CELL; Z1 = Z0 + NZ * CELL
	TX = ceili(NX * CELL / TILE) + 1; TZ = ceili(NZ * CELL / TILE)
	_forget()
	loaded = false
	_kept = {}
	for a: Array in [paths, links, holes, bunkers, trees, _near, pots, streams]: a.clear()
	drawn = about.has("twins")
	_outside.clear()
	for q: Array in about.get("out", []): _outside.append(Vector2(q[0], q[1]))
	ponds.clear()
	waters = lakes
	for a: Array in about.get("ponds", []):
		var p := PackedVector2Array()
		for q: Array in a: p.append(Vector2(q[0], q[1]))
		ponds.append(p)
		var r := Rect2(p[0], Vector2.ZERO)
		for q in p: r = r.expand(q)
		waters = waters + [[r.get_center().x, r.get_center().y, r.size.x / 2, r.size.y / 2, 0.0, minf(r.size.x, r.size.y) / 2]]
	seas.clear()
	shore = about.get("shore", {})
	for a: Array in about.get("sea", []):
		var p := PackedVector2Array()
		for q: Array in a: p.append(Vector2(q[0], q[1]))
		for turn in 1 if about.has("relief") else 2: # round its corners
			var o := PackedVector2Array()
			for k in p.size(): o.append(p[k].lerp(p[(k + 1) % p.size()], .25)); o.append(p[k].lerp(p[(k + 1) % p.size()], .75))
			p = o
		seas.append(p)
	_shores.clear()
	for j in TZ if seas else 0:
		var row := PackedVector2Array()
		var top_ := Z0 + j * TILE - .1
		for a in seas:
			var from := a[-1]
			for to in a:
				if minf(from.y, to.y) < top_ + TILE + .2 and maxf(from.y, to.y) > top_: row.append_array([from, to])
				from = to
		_shores.append(row)
	relief.clear()
	if about.has("relief"):
		var f := FileAccess.open(file("relief", "bin"), FileAccess.READ)
		for part in 2:
			var n := {x = f.get_float(), z = f.get_float(), step = f.get_float(), w = int(f.get_float()), h = int(f.get_float())}
			var raw := f.get_buffer(n.w * n.h * 2)
			n.y = PackedFloat32Array(); n.y.resize(n.w * n.h)
			for i: int in n.w * n.h: n.y[i] = raw.decode_s16(i * 2) / 20.0
			if part: n.sea = f.get_buffer(n.w * n.h)
			relief.append(n)
	if drawn: field = shape if shape else _ground().field
	_wood.clear()
	wooded = false
	decks = []
	_plan()
	if not shape and FileAccess.file_exists(file("course", "bin")): _load()

## The name of a file that every course has its own of.
func file(what: String, ending: String) -> String:
	return "res://assets/%s%s.%s" % [what, "_%d" % id if id else "", ending]

func _plan() -> void:
	var rng := RandomNumberGenerator.new()
	for i: int in about.plan.size():
		var p: Dictionary = about.plan[i]
		var first: bool = i == 0 and id == 0 # it keeps the exact shape it had when it was the only hole
		rng.seed = 100 + i * 17 + id * 1000
		var a: Array = p.at
		var line := []
		if first:
			for k in 23: line.append([fair_x(-15.0 * k), -15.0 * k])
		elif a.size() == 2: line = a.duplicate(true)
		elif about.has("fall") or drawn and a.size() > 3: # straight from bend to bend, with the corners rounded off
			line = a.duplicate(true)
			for turn in 3:
				var o := [line[0]]
				for k in line.size() - 1:
					for t: float in [.25, .75]: o.append([lerpf(line[k][0], line[k + 1][0], t), lerpf(line[k][1], line[k + 1][1], t)])
				o.append(line[-1])
				line = o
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
		var h := {n = i + 1, old = first, par = p.par, line = line, s = s, length = s[-1], tx = float(a[0][0]), tz = float(a[0][1]), gx = float(a[-1][0]), gz = float(a[-1][1]), r = float(p.r), side = p.path, tw = 17.0 if mats else 4.0, td = 4.0 if mats else 5.0}
		var d := Vector2(line[1][0] - line[0][0], line[1][1] - line[0][1]).normalized()
		if mats: d = Vector2(0, -1)
		h.dx = 0.0 if first else float(d.x)
		h.dz = -1.0 if first else float(d.y)
		var e := Vector2(line[-1][0] - line[-2][0], line[-1][1] - line[-2][1]).normalized()
		h.ex = float(e.x)
		h.ez = float(e.y)
		h.wide = 10.0 if p.par == 3 else float(p.get("wide", about.get("wide", 15)))
		h.from = maxf(h.length - 38, 30) if p.par == 3 else float(p.get("from", 66))
		h.to = h.length - 13.0
		h.wave = rng.randf() * TAU
		if p.get("island"): # the green stands alone in the water, this far across from its middle
			h.island = h.r * 1.15 + 4.5
			h.from = h.length
			h.to = h.length
		# how the green lies: higher at the back, a shoulder one way and a swale the other
		var a1 := rng.randf() * TAU
		h.green = [rng.randf_range(.012, .022), rng.randf_range(-.012, .012), rng.randf_range(.12, .34), cos(a1), sin(a1), rng.randf_range(.08, .2), rng.randf() * TAU, rng.randf() * TAU]
		h.humps = _shape(h)
		holes.append(h)
		if first:
			for b: Array in Courses.BUNKERS_1: bunkers.append(b)
			continue
		if p.has("traps"): # bunkers where the map has them: x, z and how big
			bunkers.append_array(p.traps)
			continue
		if p.has("sand"): # bunkers of its own: which way from the green, measured from the way you come in, and how big
			for b: Array in p.sand:
				var out: float = h.r * 1.13 + b[1] * (.55 if p.get("island") else 1.13) + .4
				bunkers.append([h.gx + (h.ex * cos(b[0] + PI) - h.ez * sin(b[0] + PI)) * out, h.gz + (h.ez * cos(b[0] + PI) + h.ex * sin(b[0] + PI)) * out, b[1]])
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
	_cut_out()
	for j in TZ:
		Loading.of(j, TZ)
		for i in TX:
			var x := X0 + (i + .5) * TILE
			var z := Z0 + (j + .5) * TILE
			var n := {h = [], b = [], l = [], p = [], s = []}
			if seas: # the bits of shore within COAST, or else only whether it is all sea or all land
				n.c = PackedVector2Array()
				for a in seas if not relief or absf(_wide_sea(x, z)) < 126 else []:
					for k in a.size():
						if Geometry2D.get_closest_point_to_segment(Vector2(x, z), a[k], a[(k + 1) % a.size()]).distance_to(Vector2(x, z)) < 26 + COAST: n.c.append_array([a[k], a[(k + 1) % a.size()]])
				n.dry = -COAST if at_sea(Vector2(x, z)) else COAST
			if ponds: # their banks near by, by twos: from, to
				n.q = PackedVector2Array()
				for a in ponds:
					for k in a.size():
						if Geometry2D.get_closest_point_to_segment(Vector2(x, z), a[k], a[(k + 1) % a.size()]).distance_to(Vector2(x, z)) < 26 + 70: n.q.append_array([a[k], a[(k + 1) % a.size()]])
			for p in pots:
				if hyp(p.x - x, p.z - z) < 26 + 12 + p.r * 1.2 * p.long: n.p.append(p)
			for q in streams:
				for k in q.pts.size() - 1:
					if Geometry2D.get_closest_point_to_segment(Vector2(x, z), q.pts[k], q.pts[k + 1]).distance_to(Vector2(x, z)) < 26 + 3 + q.reach + q.half[k]: n.s.append(_reach(q, k))
			if about.has("houses"): n.w = about.houses.filter(func(h: Array) -> bool: return hyp(h[0] - x, h[1] - z) < 26 + 8 + hyp(h[2], h[3]))
			for h in holes:
				if mats: # only what is near its green or the mats: the field between them is no hole's own
					if minf(hyp(x - h.gx, z - h.gz), hyp(maxf(absf(x - h.tx) - h.tw, 0), z - h.tz)) < 26 + 40: n.h.append(h)
				elif line_at(h, x, z)[0] < 26 + 62: n.h.append(h)
			for b in bunkers:
				if hyp(b[0] - x, b[1] - z) < 26 + 34: n.b.append(b)
			for l: Array in lakes:
				if _lake(l, x, z) < hollow + 2 + 26 * l[5] / minf(l[2], l[3]) or about.has("fall") and _off(l, x, z) < hollow + 28: n.l.append(l)
			_near.append(n)
	for q in streams: _levels(q)
	for q in streams: # one that runs into another comes down to it
		if not q.step: continue
		var end: Vector2 = q.pts[-1]
		for r in streams:
			if r == q or r.flat != null: continue
			for k in r.pts.size():
				if r.pts[k].distance_to(end) > r.half[k] + 1: continue
				for e in q.pts.size():
					var up: float = maxf(0, q.s[-1] - q.s[e] - r.half[k] - 1) * .25
					var land: float = minf(q.y[e] + q.over[e], r.y[k] + r.over[k] + up)
					q.y[e] = minf(q.y[e], r.y[k] + up)
					q.over[e] = maxf(0, land - q.y[e])
				while q.meets > q.pts.size() or q.meets > 1 and range(r.pts.size()).any(func(o: int) -> bool: return r.pts[o].distance_to(q.pts[q.meets - 1]) < r.half[o]): q.meets = mini(q.meets, q.pts.size()) - 1
				break
	_forget() # the levels of the streams have only now been settled
	_yard = _wide(house[0], house[1]) - .4 if id else 0.0
	_bridges()
	# the level each green and tee sits at
	for h in holes:
		if h.old:
			h.gy = 5.2
			h.ty = 8.2
			continue
		h.gy = _land(h.gx, h.gz) + .9
		h.ty = _land(h.tx, h.tz) + 1.3 + float(about.plan[h.n - 1].get("up", 0))
	for t: Array in about.get("twins", []): # two holes, one green
		var both: Array = t.map(func(n: int) -> Dictionary: return holes[n - 1])
		both[0].gy = (both[0].gy + both[1].gy) / 2
		both[1].gy = both[0].gy
	for p in pots: p.y = _raw(p.x, p.z) - p.deep
	for h in holes: h.pin = Vector2(48, -333) if h.old else _pin(h)

# ---------- the sea ----------
const COAST := 110.0 ## further from the shore than this, it makes no difference

var _shores: Array[PackedVector2Array] = [] ## for each row of tiles the bits of shore at its height, by twos: from, to. A coast has hundreds of others

func at_sea(p: Vector2) -> bool:
	var wet := false
	if p.y >= Z0 and p.y < Z1: # the same sum as within, without the bits that cannot count
		var row := _shores[int((p.y - Z0) / TILE)]
		for k in range(0, row.size(), 2):
			var a := row[k]
			var b := row[k + 1]
			if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y): wet = not wet
		return wet
	for a in seas: if within(p, a): wet = not wet # a ring inside another is an island
	return wet

## Whether a point is in an outline. (Geometry2D's own now and then gives a wrong answer for a point level with a corner.)
static func within(p: Vector2, outline: PackedVector2Array) -> bool:
	var in_ := false
	var a := outline[-1]
	for b in outline:
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y): in_ = not in_
		a = b
	return in_

## How far from the sea a place is. Less than 0 in it. Never more than COAST. Also right for places beyond the land.
func d_sea(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if x >= X0 and x <= X1 and z >= Z0 and z <= Z1:
		var n := near(x, z)
		var c: PackedVector2Array = n.c
		if c.is_empty(): return n.dry
		var d := COAST
		for k in range(0, c.size(), 2): d = minf(d, Geometry2D.get_closest_point_to_segment(p, c[k], c[k + 1]).distance_to(p))
		return -d if at_sea(p) else d
	if relief: return clampf(_wide_sea(x, z), -COAST, COAST)
	var d := COAST
	for a in seas:
		for k in a.size(): d = minf(d, Geometry2D.get_closest_point_to_segment(p, a[k], a[(k + 1) % a.size()]).distance_to(p))
	return -d if at_sea(p) else d

## The same for a course with a relief, as near as its wide net knows.
func _wide_sea(x: float, z: float) -> float:
	var n: Dictionary = relief[1]
	var u := clampf((x - n.x) / n.step, 0, n.w - 1.001)
	var v := clampf((z - n.z) / n.step, 0, n.h - 1.001)
	var k: int = int(v) * n.w + int(u)
	var a: PackedByteArray = n.sea
	return lerpf(lerpf(a.decode_s8(k), a.decode_s8(k + 1), u - int(u)), lerpf(a.decode_s8(k + n.w), a.decode_s8(k + n.w + 1), u - int(u)), v - int(v))

## How high the real land is, with the corners of the net rounded off.
func _real(n: Dictionary, x: float, z: float) -> float:
	var u := clampf((x - n.x) / n.step, 1, n.w - 2.001)
	var v := clampf((z - n.z) / n.step, 1, n.h - 2.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var y: PackedFloat32Array = n.y
	var p := [(1 - a) * (1 - a) * (1 - a) / 6, (4 - 6 * a * a + 3 * a * a * a) / 6, 0.0, a * a * a / 6]
	p[2] = 1 - p[0] - p[1] - p[3]
	var q := [(1 - b) * (1 - b) * (1 - b) / 6, (4 - 6 * b * b + 3 * b * b * b) / 6, 0.0, b * b * b / 6]
	q[2] = 1 - q[0] - q[1] - q[3]
	var h := 0.0
	for e in 4:
		var k: int = (j + e - 1) * n.w + i - 1
		h += q[e] * (p[0] * y[k] + p[1] * y[k + 1] + p[2] * y[k + 2] + p[3] * y[k + 3])
	return h

## The land brought down to the sea.
func _coast(h: float, x: float, z: float) -> float:
	var d := d_sea(x, z)
	if d >= COAST: return h
	if shore.has("cliff"): # it breaks off, and more or less steeply from place to place
		d += 2.2 * sin(x * .19 + 1.3 * sin(z * .11)) * sin(z * .23 + x * .07) + 1.0 * sin(x * .53 - z * .47)
		var bed := maxf(WATER + minf(d, 0) * float(shore.bed) - .9, -9.0)
		h = maxf(h, WATER + 1.4)
		var foot := lerpf(bed, WATER + minf(1.6, (h - WATER) * .25), ss(-3.0, 1.5, d)) # rocks at its foot
		return lerpf(foot, h, ss(.5, 1.5 + shore.cliff, d))
	var low := WATER + d * .045 if d > 0 else maxf(WATER + d * float(shore.bed), -9.0)
	h += shore.dunes * exp(-pow((d - shore.sand - 22) / 13, 2)) * (.55 + .45 * sin(x * .071 + z * .053) * cos(z * .037 - x * .029))
	return lerpf(low, h, ss(shore.sand * .4, shore.sand * .4 + shore.rise, d))

## How far outside the sand of the beach a place is.
func d_beach(x: float, z: float) -> float:
	return d_sea(x, z) - shore.sand * (1 + .22 * sin(x * .05 + z * .067) + .12 * sin(z * .19 - x * .13))

## The country beyond the land you play on, which is only there to be seen.
func beyond(x: float, z: float) -> float:
	var u := clampf(x, X0, X1 - .01)
	var v := clampf(z, Z0, Z1 - .01)
	var out := hyp(x - u, z - v)
	if relief:
		var y := lerpf(_mesh(u, v), _real(relief[1], x, z), ss(0, 120, out))
		if not seas: return y
		var d := d_sea(x, z)
		return lerpf(-9.0, maxf(y, WATER + 2), ss(-20, 12, d)) if d < 20 and out > .5 else y
	var h := lerpf(_mesh(u, v), 7.0 + about.hills * 9 * (sin(x * .0061 + 1) * cos(z * .0052) + .5 * sin(x * .013 - z * .011)) + .004 * out, ss(0, 160, out))
	return _coast(h, x, z) if seas and out > .5 else h

# ---------- pots and streams ----------
func _cut_out() -> void:
	for a: Array in about.get("pots", []): # x, z, size, how deep, how many times longer than wide, turn
		pots.append({x = float(a[0]), z = float(a[1]), r = float(a[2]), deep = float(a[3]), long = float(a[4]) if a.size() > 4 else 1.0, c = cos(a[5]) if a.size() > 5 else 1.0, s = sin(a[5]) if a.size() > 5 else 0.0, y = 0.0})
	for a: Dictionary in about.get("streams", []):
		var p := PackedVector2Array()
		for q: Array in a.at: p.append(Vector2(q[0], q[1]))
		for turn in 2: # round its bends
			var o := PackedVector2Array([p[0]])
			for k in p.size() - 1: o.append(p[k].lerp(p[k + 1], .25)); o.append(p[k].lerp(p[k + 1], .75))
			o.append(p[-1]); p = o
		var line := PackedVector2Array([p[0]]) # a point every STEP metres
		var left := STEP
		for k in p.size() - 1:
			var from := p[k]
			while from.distance_to(p[k + 1]) > left:
				from = from.move_toward(p[k + 1], left)
				line.append(from)
				left = STEP
			left -= from.distance_to(p[k + 1])
		line.append(p[-1])
		var q := {pts = line, half = PackedFloat32Array(), y = PackedFloat32Array(), over = PackedFloat32Array(), s = PackedFloat32Array(), bank = a.get("bank", .8), deep = a.get("deep", .5), wall = a.get("wall", false), pace = a.get("pace", 1.0), reach = a.get("reach", 14.0), step = float(a.get("step", 0)), flat = a.get("flat"), meets = 1 << 20}
		for k in line.size():
			q.s.append(0.0 if not k else q.s[-1] + line[k].distance_to(line[k - 1]))
			q.half.append(a.wide / 2 * (1 + a.get("vary", .12) * (sin(q.s[-1] * .11) + .6 * sin(q.s[-1] * .27 + 1))))
			q.y.append(0.0)
			q.over.append(0.0)
		if a.has("broad"): # a pond: half its width at so many places, evenly spaced along it
			for k in line.size():
				var at: float = q.s[k] / q.s[-1] * (a.broad.size() - 1)
				var e := mini(int(at), a.broad.size() - 2)
				q.half[k] = lerpf(a.broad[e], a.broad[e + 1], ss(0, 1, at - e)) * (1 + .10 * sin(q.s[k] * .13) * (1 - absf(q.s[k] / q.s[-1] * 2 - 1)))
		streams.append(q)
	cuts = not pots.is_empty() or not streams.is_empty()
	_cut_near.clear()
	if not cuts: return
	_cut_w = ceili((X1 - X0) / PATCH)
	_cut_near.resize(_cut_w * ceili((Z1 - Z0) / PATCH))
	for p in pots: _mark_cut(Rect2(p.x, p.z, 0, 0).grow(p.r * 1.2 * maxf(p.long, 1) + .5))
	for q in streams:
		for k in q.pts.size() - 1: _mark_cut(Rect2(q.pts[k], Vector2.ZERO).expand(q.pts[k + 1]).grow(maxf(q.half[k], q.half[k + 1]) + .5), _reach(q, k))
const PATCH := 4.0
var _cut_near := [] ## for every patch of the land the stretches of stream that reach into it, or null where there is no pot either. That is most of it, which is then quickly known
var _cut_w := 0

func _mark_cut(r: Rect2, stretch := []) -> void:
	var rows := _cut_near.size() / _cut_w
	for j in range(maxi(0, floori((r.position.y - Z0) / PATCH)), mini(rows - 1, floori((r.end.y - Z0) / PATCH)) + 1):
		for i in range(maxi(0, floori((r.position.x - X0) / PATCH)), mini(_cut_w - 1, floori((r.end.x - X0) / PATCH)) + 1):
			var k := j * _cut_w + i
			if _cut_near[k] == null: _cut_near[k] = []
			if stretch: _cut_near[k].append(stretch)

func _cuts_near(x: float, z: float) -> Variant:
	if x < X0 or x >= X1 or z < Z0 or z >= Z1: return near(x, z).s
	return _cut_near[int((z - Z0) / PATCH) * _cut_w + int((x - X0) / PATCH)]

## What was last worked out is only right for the course it was worked out on.
func _forget() -> void:
	_was_x = INF
	_beside_x = INF
	_leans_x = INF
const STEP := 2.5

## Water only runs down: each point lies as low as the land there allows, and never higher than the one before it.
func _levels(q: Dictionary) -> void:
	if q.flat != null: q.y.fill(q.flat); return # a pond
	_dry = true
	var low := INF
	var y := PackedFloat32Array()
	for p: Vector2 in q.pts:
		low = minf(low, _wide(p.x, p.y) - q.bank)
		y.append(maxf(low, WATER))
	_dry = false
	for k in y.size(): # eased, so that it does not come down in steps
		var sum := 0.0
		for e in range(-6, 7): sum += y[clampi(k + e, 0, y.size() - 1)]
		q.y[k] = sum / 13
	if q.step: # where it is steep it goes from pool to pool, over little falls
		var even: PackedFloat32Array = q.y.duplicate()
		var least := INF
		for k in y.size():
			var steep := (even[maxi(k - 5, 0)] - even[mini(k + 5, y.size() - 1)]) / (STEP * 10)
			least = minf(least, lerpf(even[k], even[k] - fposmod(even[k], q.step), ss(.07, .13, steep)))
			q.y[k] = least
			q.over[k] = even[k] - least # the land comes down evenly: under each fall the water lies in a gully, which grows shallower towards the next
var _dry := false

## How far outside a pot a point is.
static func _pot(p: Dictionary, x: float, z: float) -> float:
	return blob(((x - p.x) * p.c + (z - p.z) * p.s) / p.long, (z - p.z) * p.c - (x - p.x) * p.s, 0, 0, p.r)

## One stretch of a stream, with what it takes to tell how far off it is.
static func _reach(q: Dictionary, k: int) -> Array:
	var ab: Vector2 = q.pts[k + 1] - q.pts[k]
	return [q, k, q.pts[k].x, q.pts[k].y, ab.x, ab.y, ab.length_squared(), q.half[k], q.half[k + 1]]

## The nearest stream: how far outside it a point is, the stream, its level, how far along, and how much higher than usual its banks are. Only for places near one.
func _stream(x: float, z: float) -> Array:
	if _beside_x == x and _beside_z == z: return _beside
	_beside_x = x; _beside_z = z
	_beside = _nearest(near(x, z).s, x, z)
	return _beside
var _beside := [] ## the last answer, and where it was for: the same place is asked about several times over
var _beside_x := INF
var _beside_z := INF

static func _nearest(all: Array, x: float, z: float) -> Array:
	var least := 1e3
	var on := []
	var part := 0.0
	for e: Array in all:
		var ax: float = e[2]
		var az: float = e[3]
		var bx: float = e[4]
		var bz: float = e[5]
		var t := clampf((x - ax) * bx / e[6] + (z - az) * bz / e[6], 0, 1)
		var d := hyp(ax + bx * t - x, az + bz * t - z) - lerpf(e[7], e[8], t)
		if d < least: least = d; on = e; part = t
	if not on: return [1e3, null, WATER, 0.0, 0.0]
	var q: Dictionary = on[0]
	var k: int = on[1]
	return [least, q, lerpf(q.y[k], q.y[k + 1], part), lerpf(q.s[k], q.s[k + 1], part), lerpf(q.over[k], q.over[k + 1], part)]

func d_stream(x: float, z: float) -> float:
	return _stream(x, z)[0] if streams else 1e3

## How loud the nearest stream is where you are, 0 to 1.
func heard(ear: Vector3) -> float:
	var best := 0.0
	for q in streams:
		for k in range(0, q.pts.size(), 2):
			var p: Vector2 = q.pts[k]
			if absf(p.x - ear.x) > 40 or absf(p.y - ear.z) > 40: continue
			best = maxf(best, (1 - Vector3(p.x, q.y[k], p.y).distance_to(ear) / 40) * minf(1.3, .7 + q.pace * .3))
	if about.has("river") and best < .6: # a big one murmurs, and its falls roar
		var d := d_sea(ear.x, ear.z)
		if d < 45: best = maxf(best, .6 * (1 - maxf(d, 0) / 45))
		var f: Array = about.get("falls", [])
		if f: best = maxf(best, 1.3 * (1 - Vector2((f[0] + f[2]) / 2, f[1]).distance_to(Vector2(ear.x, ear.z)) / 260))
	return minf(best, 1)

func d_pot(x: float, z: float) -> float:
	var d := 1e3
	for p: Dictionary in near(x, z).p: d = minf(d, _pot(p, x, z))
	return d

var _was_x := INF ## the place cut_at was last asked about. Kept apart, as a Vector2 would round them and never match a ball
var _was_z := INF
var _cut := []
## The pot or stream a point is in: how far inside (less than 0), which one, its floor or water level, and "pot" or "stream". Empty on ordinary ground.
func cut_at(x: float, z: float) -> Array:
	if not cuts: return []
	var here: Variant = _cuts_near(x, z)
	if here == null: return []
	if _was_x == x and _was_z == z: return _cut
	_was_x = x; _was_z = z
	_cut = []
	for p: Dictionary in near(x, z).p:
		var d := _pot(p, x, z)
		if d < 0: _cut = [d, p, p.y, "pot"]; return _cut
	if streams:
		var q := _nearest(here, x, z)
		if q[0] < 0: _cut = [q[0], q[1], q[2], "stream", q[4]]
	return _cut

const STEEP := 1.5 ## how wide the rocky side of a gully is
const SIDE := 2.0 ## how much wider than high a grassy bank is

## How high the ground is this far inside a pot or stream.
static func _floor(c: Array, d: float) -> float:
	if c[3] == "pot": return c[2] + .22 * ss(-c[1].r * .75, 0, d) # the sand is swept up a little towards the wall
	var q: Dictionary = c[1]
	if q.wall: return c[2] - .10 - (q.deep - .10) * ss(.1, 1.1, -d)
	var side: float = q.bank * SIDE
	return lerpf(c[2] + q.bank, c[2] - .06, ss(0, side, -d)) - (q.deep - .06) * ss(side * .9, side + 1.4, -d) + (c[4] * (1 - ss(0, STEEP, -d)) if q.step else 0.0)

## The level of the water at a place: a stream has its own.
func level(x: float, z: float) -> float:
	var c := cut_at(x, z)
	return c[2] if c and c[3] == "stream" else WATER

## Whether a place is in running water, not over it on a bridge. You can jump into a stream, but not into a lake or the sea.
func wading(x: float, z: float) -> bool:
	var c := cut_at(x, z)
	return not c.is_empty() and c[3] == "stream" and is_wet(x, z)

## What you stand on: the bed of a stream, or else the ground. By a lake you never go lower than its water.
func tread(x: float, z: float) -> float:
	return ground(x, z) if wading(x, z) else top(x, z)

## What you see from above: the ground, or water over it.
func top(x: float, z: float) -> float:
	return maxf(ground(x, z), level(x, z))

func _bridges() -> void:
	var all: Array[Dictionary] = []
	for h in holes:
		if not h.has("island"): continue
		var side: Vector2 = Vector2(-h.ez, h.ex) * h.side
		var a: Vector2 = Vector2(h.gx, h.gz) + side * (h.island - 1.0)
		var b := a
		while d_lake(b.x, b.y) < 15: b += side * .5
		all.append({a = a, b = b, half = 1.4, ya = ISLE, yb = _wide(b.x, b.y), stone = false})
	for q: Array in about.get("bridges", []):
		all.append({a = Vector2(q[0], q[1]), b = Vector2(q[2], q[3]), half = q[4] if q.size() > 4 else 1.8, hump = q[5] if q.size() > 5 else 0.0, ya = _wide(q[0], q[1]) + .1, yb = _wide(q[2], q[3]) + .1, stone = true, span = q.size() > 6, level = q.size() > 7})
	links = all
const ISLE := WATER + 1.15 ## how high an island lies

## The land with its islands and bridges.
func _raised(x: float, z: float, h: float) -> float:
	for q in links:
		if q.get("level"): # flat ground to get on and off it
			h = lerpf(q.ya - .1, h, ss(3.0, 8.0, hyp(x - q.a.x, z - q.a.y)))
			h = lerpf(q.yb - .1, h, ss(3.0, 8.0, hyp(x - q.b.x, z - q.b.y)))
		if q.get("span"): continue # it stands on piers, with the water running under it
		var ab: Vector2 = q.b - q.a
		var t: float = (Vector2(x, z) - q.a).dot(ab) / ab.length_squared()
		if t < 0 or t > 1: continue
		var off: float = absf((Vector2(x, z) - q.a).cross(ab.normalized()))
		if off < q.half + 1.6: h = maxf(h, lerpf(lerpf(q.ya, q.yb, t), -3.6, ss(q.half + .1, q.half + 1.6, off)))
	for q: Dictionary in near(x, z).h:
		if not q.has("island"): continue
		var d := hyp(x - q.gx, z - q.gz) - float(q.island)
		if d < 3: h = maxf(h, lerpf(ISLE, -3.6, ss(.3, 1.4, d)))
	return h

## What gives each green its own shape: a lean, a step across it, and humps and hollows.
## All of it is added when a course is loaded, on top of the ground that is stored (see _load).
func _shape(h: Dictionary, which := -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + h.n * 13 + id * 1000 + (ANOTHER.get(id * 100 + h.n, 0) if which < 0 else which) * 331
	var way := rng.randf() * TAU
	var bumps := []
	var turn := rng.randf() * TAU
	for i in 4: # spread round the green, up and down by turns
		var a := turn + i * TAU / 4 + rng.randf_range(-.45, .45)
		var out: float = h.r * rng.randf_range(.35, .85)
		bumps.append([cos(a) * out, sin(a) * out, rng.randf_range(.20, .36) * (1 if i % 2 else -1), 1 / (2 * pow(rng.randf_range(3.6, 5.0), 2))])
	if mats: # small greens, gentler with it
		for b: Array in bumps: b[2] *= .45
		return {back = .024, side = rng.randf_range(-.008, .008), step = .08, x = cos(way), z = sin(way), at = 0.0, bumps = bumps}
	return {back = rng.randf_range(.006, .014), side = rng.randf_range(-.014, .014), step = rng.randf_range(.20, .38), x = cos(way), z = sin(way), at = rng.randf_range(-3.0, 1.0), bumps = bumps}

## Greens (course times 100 and hole) whose first shape came out too steep or too flat, and which one they have instead.
const ANOTHER := {1: 1, 2: 2, 3: 4, 5: 6, 12: 6, 104: 6, 105: 6, 109: 3, 113: 7, 204: 1, 206: 5, 208: 6, 211: 8, 302: 6, 303: 2, 309: 5, 310: 4, 312: 8, 314: 4, 406: 5, 417: 4, 602: 1, 604: 3, 605: 2, 611: 1, 613: 1, 616: 3, 617: 7, 702: 11, 703: 7, 705: 13, 707: 9, 708: 8, 709: 2, 710: 8, 711: 5, 712: 3, 713: 11, 714: 10, 715: 2, 716: 4, 717: 3, 718: 11, 804: 13, 806: 1, 809: 4, 810: 2, 814: 13, 815: 7, 816: 8, 902: 1, 904: 10, 906: 4, 909: 4, 910: 3, 914: 2, 1017: 9, 917: 9, 918: 6, 1101: 1, 1102: 7, 1103: 6, 1104: 33, 1105: 1, 1106: 10, 1107: 1, 1108: 9, 1110: 1, 1111: 13, 1112: 7, 1113: 3, 1115: 13, 1116: 4, 1117: 1, 1118: 1, 1201: 3, 1202: 13, 1203: 6, 1204: 11, 1206: 4, 1207: 4, 1210: 4, 1211: 8, 1212: 13, 1213: 4, 1214: 1, 1216: 5, 1217: 3, 1218: 6, 1301: 12, 1302: 5, 1303: 5, 1304: 9, 1305: 10, 1306: 5, 1307: 1, 1308: 3, 1309: 5, 1310: 6, 1311: 1, 1312: 5, 1313: 13, 1314: 2, 1315: 9, 1316: 6, 1317: 3, 1318: 9, 1401: 8, 1402: 1, 1403: 11, 1404: 8, 1405: 11, 1406: 2, 1407: 3, 1408: 13, 1409: 4, 1410: 1, 1411: 9, 1412: 1, 1414: 7, 1415: 2, 1416: 2, 1417: 10, 1418: 1, 1501: 1, 1502: 3, 1503: 12, 1504: 2, 1505: 5, 1506: 13, 1507: 9, 1508: 2, 1509: 4, 1510: 2, 1512: 8, 1513: 1, 1514: 8, 1515: 2, 1516: 2, 1517: 4}

func humps(q: Dictionary, x: float, z: float, e: float) -> float:
	var k := 1 - ss(-1.5, 3.0 if q.has("island") else 6.0, e)
	if k <= 0: return 0
	var s: Dictionary = q.humps
	var u: float = x - q.gx
	var v: float = z - q.gz
	var h: float = s.back * (u * q.ex + v * q.ez) + s.side * (v * q.ex - u * q.ez) + s.step * (ss(-4.2, 4.2, u * s.x + v * s.z - s.at) - .5)
	for b: Array in s.bumps: h += b[2] * exp(-((u - b[0]) * (u - b[0]) + (v - b[1]) * (v - b[1])) * b[3])
	return h * k

func _pin(h: Dictionary) -> Vector2: # a fairly level spot on the green
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + h.n + id * 1000
	var best := Vector2(h.gx, h.gz)
	var least := 1e9
	for i in 60:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf()) * (float(h.r) - 5)
		var p := Vector2(h.gx + cos(a) * q, h.gz + sin(a) * q)
		if q < 3 or drawn and d_green(p.x, p.y) > -4: continue
		var s := slope(p.x, p.y).length() # a putt that just misses has to come to rest near by
		for k in 12:
			var out := 1.8 if k % 2 else 3.6
			s = maxf(s, slope(p.x + out * cos(k * TAU / 12), p.y + out * sin(k * TAU / 12)).length() * (.75 if k % 2 else .6))
		if s < .042: return p
		if s < least: least = s; best = p
	return best

func _load() -> void:
	var stored := _ground()
	_kept = {}
	grid = stored.grid
	field = stored.field
	for q in holes: # the shape of the greens is worked out here, so it can change without storing the ground again
		var far: float = q.r * 1.2 + 9
		for j in range(maxi(0, floori((q.gz - far - Z0) / CELL)), mini(NZ, ceili((q.gz + far - Z0) / CELL)) + 1):
			for i in range(maxi(0, floori((q.gx - far - X0) / CELL)), mini(NX, ceili((q.gx + far - X0) / CELL)) + 1):
				var x := X0 + i * CELL
				var z := Z0 + j * CELL
				if drawn or blob(x, z, q.gx, q.gz, q.r) < 6: grid[j * (NX + 1) + i] = _raw(x, z)
	paths.assign(stored.paths)
	_decks()
	var d: Dictionary = JSON.parse_string(_growing())
	plants = d.inst
	for t: Array in d.trees: add_tree({x = float(t[0]), z = float(t[1]), y = float(t[2]), s = float(t[3]), k = int(t[4]), tr = float(t[5]), quiet = 0.0})
	for q in pieces(): # what a ball, a buggy and a walker run into
		for p: Array in PIECES.get(q[0], []):
			var at := Vector2(q[1], q[2]) + Vector2(p[0], 0).rotated(-q[3])
			grow({x = at.x, z = at.y, y = ground(at.x, at.y) - .1, s = p[2] * q[5], k = SPECIES.size() - 1, tr = p[1] * q[5], quiet = 0.0})
	for one in 3: # and termite mounds
		var m: Array = plants.get("mound_%d" % one, {}).get("s", [])
		for i in range(0, m.size(), 4): grow({x = float(m[i]), z = float(m[i + 1]), y = ground(m[i], m[i + 1]) - .1, s = [2.3, 1.5, 1.9][one] * m[i + 3], k = SPECIES.size() - 1, tr = .6 * m[i + 3], quiet = 0.0})
	_forget()
	loaded = true

func add_tree(t: Dictionary) -> void:
	trees.append(t)
	grow(t)

var wooded := false ## whether the woods of Far stand in it too

## One that counts for whatever runs into it, but is not among the course's own.
func grow(t: Dictionary) -> void:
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

## The field of the driving range: how far outside it a point is. It widens away from the mats.
func _field_edge(x: float, z: float) -> float:
	var out := 312.0 - z
	var a := absf(x) - lerpf(46, 92, ss(-20, 330, out)) - 4 * sin(z * .035 + signf(x))
	var b := maxf(-out, out - 385)
	return hyp(maxf(a + 20, 0), maxf(b + 20, 0)) + minf(maxf(a, b) + 20, 0) - 20

func d_fair(x: float, z: float) -> float:
	if mats: return _field_edge(x, z)
	if drawn: return _sample(field, 4, 0, x, z)
	var d := 1e3
	for h: Dictionary in near(x, z).h:
		if h.old:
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
	if drawn: return _sample(field, 4, 1, x, z)
	var d := 1e3
	for h: Dictionary in near(x, z).h: d = minf(d, blob(x, z, h.gx, h.gz, h.r))
	return d

## Along and across a tee, from its middle.
static func tee_xy(h: Dictionary, x: float, z: float) -> Vector2:
	return Vector2((x - h.tx) * -h.dz + (z - h.tz) * h.dx, (x - h.tx) * h.dx + (z - h.tz) * h.dz)

static func d_tee_of(h: Dictionary, x: float, z: float) -> float:
	return maxf(absf((x - h.tx) * -h.dz + (z - h.tz) * h.dx) - h.tw, absf((x - h.tx) * h.dx + (z - h.tz) * h.dz) - h.td)

## Where on a tee you may play from, as tee_xy has it: between the markers with room for your feet, and level with them or behind. World._flags puts the markers.
const TEE_SIDE := 2.4
const TEE_FRONT := .3
const TEE_BACK := -4.2

## The place nearest to a point where a ball can be teed up on this hole: level tee ground, and clear as far as that function says, which is given a place.
func tee_spot(h: Dictionary, want: Vector2, clear: Callable) -> Vector2:
	var q := tee_xy(h, want.x, want.y)
	var c := Vector2(clampf(q.x, -TEE_SIDE, TEE_SIDE), clampf(q.y, TEE_BACK, TEE_FRONT))
	var place := func(t: Vector2) -> Vector2: return Vector2(h.tx - h.dz * t.x + h.dx * t.y, h.tz + h.dx * t.x + h.dz * t.y)
	var first: Vector2 = place.call(c)
	if _tee_flat(first) and clear.call(first): return first
	var best := first
	var least := INF
	for i in 25:
		for j in 23:
			var t := Vector2(lerpf(-TEE_SIDE, TEE_SIDE, i / 24.0), lerpf(TEE_BACK, TEE_FRONT, j / 22.0))
			var d := t.distance_squared_to(q)
			if d >= least: continue
			var at: Vector2 = place.call(t)
			if not _tee_flat(at) or not clear.call(at): continue
			least = d
			best = at
	return best

func _tee_flat(p: Vector2) -> bool:
	return surface(p.x, p.y) == "fairway" and slope(p.x, p.y).length() < .05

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
	var d := minf(_sand(x, z), d_pot(x, z)) if pots else _sand(x, z)
	if not seas or not shore.get("sand", 0): return d
	var beach := d_beach(x, z)
	return minf(d, beach if beach > 1 else maxf(beach, 1 - d_tee(x, z))) # a tee by the sea stays grass

func _sand(x: float, z: float) -> float:
	if about.has("sandy"): return _sample(field, 4, 2, x, z) # they have the shapes they have on a map
	var d := 1e9
	for b: Array in near(x, z).b: d = minf(d, blob(x, z, b[0], b[1], b[2]))
	return d

static func _lake(l: Array, x: float, z: float) -> float:
	if l[4] == 0.0: return (hyp((x - l[0]) / l[2], (z - l[1]) / l[3]) - 1) * l[5]
	var c := cos(l[4])
	var s := sin(l[4])
	return (hyp(((x - l[0]) * c + (z - l[1]) * s) / l[2], ((z - l[1]) * c - (x - l[0]) * s) / l[3]) - 1) * l[5]

## How far a lake really is, also from the end of a long thin one.
static func _off(l: Array, x: float, z: float) -> float:
	return hyp(x - l[0], z - l[1]) * (1 - 1 / maxf(_lake(l, x, z) / l[5] + 1, .01))

## How far outside a lake with an outline a point is. Less than 0 in it, never more than 70.
func d_pond(x: float, z: float) -> float:
	var near_: PackedVector2Array = near(x, z).q
	var p := Vector2(x, z)
	var d := 70.0
	for k in range(0, near_.size(), 2): d = minf(d, Geometry2D.get_closest_point_to_segment(p, near_[k], near_[k + 1]).distance_to(p))
	for a in ponds: if within(p, a): return -d
	return d

func d_lake(x: float, z: float) -> float:
	var d := d_stream(x, z)
	if ponds: d = minf(d, d_pond(x, z))
	if seas: d = minf(d, d_sea(x, z))
	for l: Array in near(x, z).l: d = minf(d, _lake(l, x, z))
	return d

func d_path(x: float, z: float) -> float:
	return _sample(field, 4, 3, x, z)

func _sample(a: PackedFloat32Array, n: int, o: int, x: float, z: float) -> float:
	var u := clampf((x - X0) / CELL, 0, NX - .001)
	var v := clampf((z - Z0) / CELL, 0, NZ - .001)
	var k := (int(v) * (NX + 1) + int(u)) * n + o
	return lerpf(lerpf(a[k], a[k + n], u - int(u)), lerpf(a[k + (NX + 1) * n], a[k + (NX + 2) * n], u - int(u)), v - int(v))

func _rolls(x: float, z: float) -> float:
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
	h = lerpf(-3.6, h, ss(-7, 17, _lake(Courses.LAKES[0], x, z)))
	var gx := x - 45.0
	var gz := z + 330.0
	# two-tier green: a ridge behind the pin, and a swale that drains it front right
	var g := 5.2 - .02 * gz - .01 * gx + .34 * ss(1.4, 9.8, -gz * .8 - gx * .5) + .085 * sin(.24 * gx - .19 * gz + .4) - .2 * ss(4, 14, gx * .7 + gz * .7)
	h = lerpf(g, h, ss(-.5, 13, blob(x, z, 45, -330, 13.5)))
	return lerpf(8.2, h, ss(0, 34, maxf(absf(x) - 4, absf(z) - 5)))

## 1 where the ground is the first hole's own, 0 where it is the rest of the course.
func first_share(x: float, z: float) -> float:
	if id: return 0
	var o := x - fair_x(z)
	return 1 - ss(0, 35, hyp(maxf(maxf(-50 - o, o - 95), 0), maxf(maxf(-358 - z, z - 40), 0)))

func _wide(x: float, z: float) -> float: # the land away from the first hole, before greens and tees are cut into it
	var h: float
	if id == 0: h = _rolls(x, z) + 4.2 + 3.4 * sin(x * .0083 + .6) * cos(z * .0071 - .4) + 2.2 * sin(x * .0047 - z * .0059 + 1)
	else: # the same kind of country somewhere else, with hills and hollows of its own
		var o: Vector2 = about.at
		var u := x * .96 + z * .28 + o.x
		var v := z * .96 - x * .28 + o.y
		h = 4.3 + (_rolls(u, v) - 4.3) * about.rolls + 5.4 + about.hills * (3.4 * sin(u * .0083 + .6) * cos(v * .0071 - .4) + 2.2 * sin(u * .0047 - v * .0059 + 1))
	if mats: # you look down on it from the mats, and its far end rises, so that every green shows. Banks round it
		var d_edge := _field_edge(x, z)
		h = lerpf(2.9 + .25 * (h - 9.7) + 8 * ss(110, 350, 300 - z) + 4 * ss(281, 296, z), h + 3 * ss(10, 70, d_edge), ss(-6, 46, d_edge))
	if relief: h = _real(relief[0], x, z) + (_rolls(x, z) - 4.3) * about.rolls
	var e := minf(minf(x - X0, X1 - x), minf(z - Z0, Z1 - z))
	if not relief: h += about.get("rim", 13) * (1 - ss(0, 80, e))
	if about.has("fall"): h += about.fall * (1 - ss(-460, 60, z)) # the whole course falls away from the clubhouse
	if h < 2.5 and not relief: h = 2.5 - (2.5 - h) * .25
	if seas: h = _coast(h, x, z)
	var d := 1e3
	for l: Array in near(x, z).l: d = minf(d, _lake(l, x, z))
	var out := d
	if about.has("fall"): # how far it really is, also from the end of a long thin creek
		out = 1e3
		for l: Array in near(x, z).l: out = minf(out, _off(l, x, z))
	h = lerpf(minf(h, 2.2), h, ss(8, hollow, out)) # lakes lie in hollows
	h = lerpf(-3.6, h, ss(-7, 17, d))
	if ponds:
		d = d_pond(x, z)
		if d < 14: h = lerpf(-3.8, lerpf(minf(h, .5), h, ss(3, 14, d)), ss(-5.5, 4, d))
	if streams and not _dry: # and comes down to its streams
		var q := _stream(x, z)
		if q[0] < 60 and q[0] < q[1].reach: h = lerpf(h, lerpf(q[2] + q[4] + q[1].bank, h, ss(0, q[1].reach, q[0])), ss(2, 24, d_sea(x, z)) if seas else 1.0) # but not across the beach
	return h

func _land(x: float, z: float) -> float:
	if id: # level ground round the clubhouse
		var o := hyp(x - house[0], z - house[1])
		if links: return _raised(x, z, _wide(x, z)) if o > 42 else lerpf(_yard, _wide(x, z), ss(4, 26, _box(house, x, z)))
		return _wide(x, z) if o > 42 else lerpf(_yard, _wide(x, z), ss(4, 26, _box(house, x, z)))
	var k := first_share(x, z)
	return _first(x, z) if k >= 1 else _wide(x, z) if k <= 0 else lerpf(_wide(x, z), _first(x, z), k)

func height(x: float, z: float) -> float:
	var c := cut_at(x, z)
	return _raw(x, z) if not c else _floor(c, c[0])

## The land as it is before pots and streams are cut out of it, which is what the bake stores.
func _raw(x: float, z: float) -> float:
	var h := _land(x, z)
	var n := near(x, z)
	if id > 2 and not mats: # on a short hole you see the green from the tee, so the ground between stays under that line
		for q: Dictionary in n.h:
			if q.par > 3: continue
			var at := line_at(q, x, z)
			if at[0] >= 40: continue
			var open: float = ss(13, 40, at[0])
			var cap: float = lerpf(q.ty - 1.8, q.gy - 1.2, at[1] / q.length if q.gy > q.ty else ss(0, .55, at[1] / q.length))
			var creek: float = about.plan[q.n - 1].get("creek", 0) # how far from the tee: down to its bank, so that you see the water
			if creek:
				cap = lerpf(q.ty - 1.8, WATER + .8, minf(1, at[1] / (creek - 12)))
				open = maxf(open, ss(creek - 9, creek, at[1]))
			if streams:
				var s := _stream(x, z)
				if s[0] < 60 and (s[1].step or s[1].flat != null): cap = maxf(cap, lerpf(s[2] + s[4] + s[1].bank, cap, ss(0, s[1].reach + 8, s[0]))) # nor under the stream
			h = lerpf(minf(h, cap), h, open)
	if drawn:
		var e := d_green(x, z)
		if e < 13: # a green may belong to two holes: it passes from the lie of the one to the lie of the other
			var sum := 0.0
			var g := 0.0
			for q: Dictionary in n.h:
				var w := exp(-hyp(x - q.gx, z - q.gz) / 7)
				sum += w
				g += w * (_plane(q, x, z) + (humps(q, x, z, e) if hyp(x - q.gx, z - q.gz) < 45 else 0.0))
			if sum: h = lerpf(g / sum, h, ss(-.5, 13, e))
	for q: Dictionary in n.h:
		if drawn:
			var t := d_tee_of(q, x, z)
			if t < 16: h = lerpf(q.ty, h, ss(0, 16, t))
			continue
		var e := blob(x, z, q.gx, q.gz, q.r)
		if q.old:
			if e < 6: h += humps(q, x, z, e)
			continue
		if e < 13:
			h = lerpf(_plane(q, x, z), h, ss(-.5, 13, e)) + humps(q, x, z, e)
		e = d_tee_of(q, x, z)
		if e < 16: h = lerpf(q.ty, h, ss(0, 16 if not mats else 11, e))
	for p: Dictionary in n.p: # the ground gathers a ball towards a pot
		var d := _pot(p, x, z)
		if d < 4.5: h -= .35 * (1 - ss(0, 4.5, d)) * ss(0, 3, d_green(x, z))
	return h - .95 * (1 - ss(-2.6, .4, _sand(x, z)))

## How a green lies, before its humps.
static func _plane(q: Dictionary, x: float, z: float) -> float:
	var f: float = (x - q.gx) * q.ex + (z - q.gz) * q.ez # towards the back
	var r: float = (z - q.gz) * q.ex - (x - q.gx) * q.ez
	var a: Array = q.green
	var w: float = f * a[3] + r * a[4]
	return q.gy + a[0] * f + a[1] * r + a[2] * ss(1.4, 9.8, w) + .075 * sin(.24 * f - .19 * r + a[6]) - a[5] * ss(4, 14, f * sin(a[7]) + r * cos(a[7]))

const RAMP := 2.2

## Makes the bridges something to stand on. The stored ground has a point every 1.5 m, too few for something this narrow.
## top: how high the deck is over the line from ya to yb. wide: from its middle to the inside of its walls. ramps: how long a slope each end needs to reach the ground.
func _decks() -> void:
	for q in links:
		q.dir = (q.b - q.a).normalized()
		q.long = q.a.distance_to(q.b)
		q.top = .05 if q.stone else .09
		q.wide = q.half + (.99 if q.stone else 1.02)
		q.wall = .55 if q.stone else .12
		q.ramps = [0.0, 0.0]
	for q in links:
		for e in 2:
			var at: Vector2 = [q.a - q.dir * .2, q.b + q.dir * .2][e]
			var up: float = [q.ya, q.yb][e] + q.top
			var off: Vector2 = q.dir.orthogonal() * q.wide * .6
			if up - _mesh(at.x, at.y) > .06 or up - minf(_mesh(at.x + off.x, at.y + off.y), _mesh(at.x - off.x, at.y - off.y)) > .14: q.ramps[e] = RAMP
	decks = links

## The bridge at a place, if there is one: how high you stand on it. Otherwise far below everything.
func deck(x: float, z: float) -> float:
	for q in decks:
		if absf(x - q.a.x) > q.long + 5 or absf(z - q.a.y) > q.long + 5: continue
		var p := Vector2(x, z) - q.a as Vector2
		var t: float = p.dot(q.dir)
		if t < -q.ramps[0] - .01 or t > q.long + q.ramps[1] + .01 or absf(p.cross(q.dir)) > q.wide + .2: continue
		if t < 0:
			var end: Vector2 = q.a - q.dir * RAMP
			return lerpf(q.ya + q.top, _mesh(end.x, end.y), -t / RAMP)
		if t > q.long:
			var end: Vector2 = q.b + q.dir * RAMP
			return lerpf(q.yb + q.top, _mesh(end.x, end.y), (t - q.long) / RAMP)
		return over(q, t / q.long)
	return -1e3

## How high you stand on a bridge, this share of the way over it.
static func over(q: Dictionary, t: float) -> float:
	return lerpf(q.ya, q.yb, t) + q.top + q.get("hump", 0.0) * sin(PI * t) ** 2

## Keeps whatever goes from one place to another on its own side of a bridge's walls. room: how far its middle stays from them.
func railed(from: Vector2, to: Vector2, room: float) -> Vector2:
	for q in decks:
		var p: Vector2 = to - q.a
		var t: float = p.dot(q.dir)
		if t <= 0 or t >= q.long or absf(p.cross(q.dir)) > q.wide + 2: continue
		var n: Vector2 = q.dir.orthogonal()
		var s := p.dot(n)
		var was: float = (from - q.a).dot(n)
		if absf(was) < q.wide + .2: s = clampf(s, room - q.wide, q.wide - room)
		else: s = signf(was) * maxf(signf(was) * s, q.wide + .45 + room)
		to = q.a + q.dir * t + n * s
	return to

var loaded := false ## the stored ground is there, and belongs to this course as it is planned. The bake cannot rely on it

## Whether the stored ground all round a place is so far above the lakes and the sea that it cannot be in them. Quickly told, unlike how far off they are.
func _high(x: float, z: float) -> bool:
	if not loaded or x < X0 or x >= X1 or z < Z0 or z >= Z1: return false
	var k := int((z - Z0) / CELL) * (NX + 1) + int((x - X0) / CELL)
	return minf(minf(grid[k], grid[k + 1]), minf(grid[k + NX + 1], grid[k + NX + 2])) > WATER + 1.5

func surface(x: float, z: float) -> String:
	if decks and deck(x, z) > -1e2: return "path"
	var c := cut_at(x, z)
	if c: return "sand" if c[3] == "pot" else "water" if _floor(c, c[0]) < c[2] - .03 else "rough"
	if not _high(x, z) and d_lake(x, z) < 11 and height(x, z) < WATER:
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
	var cut: float = about.get("rough", 13)
	return "rough" if f < cut or g < cut else "deep" if not about.has("desert") else "desert"

## Height of what you stand on: a bridge, or the ground mesh, triangle by triangle.
func ground(x: float, z: float) -> float:
	if mats and mat_at(x, z) >= 0: return _mesh(x, z) + Bays.LIFT
	var c := cut_at(x, z)
	var h := _floor(c, c[0]) if c else _mesh(x, z)
	return maxf(h, deck(x, z)) if decks else h

## The mat that a place on the driving range is on, or -1.
func mat_at(x: float, z: float, room := 0.0) -> int:
	if absf(z - mats[0].y) > Bays.MAT.y + room: return -1
	for i in mats.size():
		if absf(x - mats[i].x) < Bays.MAT.x + room: return i
	return -1

func _mesh(x: float, z: float) -> float:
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
	if _leans_x == x and _leans_z == z: return _leans
	_leans = _slope(x, z)
	_leans_x = x; _leans_z = z
	return _leans
var _leans := Vector2.ZERO ## the last answer, and where it was for: a ball at rest is asked about in every frame
var _leans_x := INF
var _leans_z := INF

func _slope(x: float, z: float) -> Vector2:
	if decks and deck(x, z) > -1e2: return Vector2(ground(x + .15, z) - ground(x - .15, z), ground(x, z + .15) - ground(x, z - .15)) / .3
	if not cuts: return Vector2((height(x + .3, z) - height(x - .3, z)) / .6, (height(x, z + .3) - height(x, z - .3)) / .6)
	var c := cut_at(x, z) # never across the edge of a pot or stream
	var at := func(u: float, v: float) -> float:
		if not c: return _raw(u, v)
		return _floor(c, minf(_pot(c[1], u, v) if c[3] == "pot" else _stream(u, v)[0], 0))
	return Vector2((at.call(x + .3, z) - at.call(x - .3, z)) / .6, (at.call(x, z + .3) - at.call(x, z - .3)) / .6)

func is_wet(x: float, z: float) -> bool:
	var c := cut_at(x, z)
	if c: return c[3] == "stream" and _floor(c, c[0]) < c[2] - .05 and (not decks or deck(x, z) < -1e2)
	return not _high(x, z) and d_lake(x, z) < 11 and height(x, z) < WATER - .15 and (not decks or deck(x, z) < -1e2)

func is_out(x: float, z: float) -> bool:
	return past_end(x, z) or _outside and within(Vector2(x, z), _outside)

## Past the end of the land, where even a ball in the air is lost. It may fly over the rest of what is out of bounds.
func past_end(x: float, z: float) -> bool:
	return x < X0 + EDGE or x > X1 - EDGE or z < Z0 + EDGE or z > Z1 - EDGE

## Where in a building's own directions a point is, and how far outside its walls.
static func house_xy(h: Array, x: float, z: float) -> Vector2:
	var c := cos(h[4])
	var s := sin(h[4])
	return Vector2((x - h[0]) * c - (z - h[1]) * s, (x - h[0]) * s + (z - h[1]) * c)

static func _box(h: Array, x: float, z: float) -> float:
	var p := house_xy(h, x, z)
	return maxf(absf(p.x) - h[2], absf(p.y) - h[3])

## How far outside the walls of the clubhouse, or of any other house near by.
func d_house(x: float, z: float) -> float:
	var d := _box(house, x, z)
	if about.has("houses"): for h: Array in near(x, z).w: d = minf(d, _box(h, x, z))
	return d

## The building a place is in: middle, half width, half depth, turn and how high it is over the ground. Empty if it is in none.
func building(x: float, z: float, room := 0.0) -> Array:
	if absf(x - house[0]) < 18 and absf(z - house[1]) < 18 and _box(house, x, z) <= room: return house
	if about.has("houses"): for h: Array in near(x, z).w: if _box(h, x, z) <= room: return [h[0], h[1], h[2], h[3], h[4], Town.tall(h)]
	return []

static func canopy(k: int, y: float) -> float:
	var q: Dictionary = SPECIES[k]
	if y < q.y0 or y > q.y1:
		return 0
	if q.cone:
		return q.cr * (1 - (y - q.y0) / (q.y1 - q.y0))
	return q.cr * sqrt(maxf(0, 1 - pow((y - q.cy) / (q.y1 - q.cy), 2)))

func yards(i: int) -> int:
	return roundi(PLAN_1_YARDS if holes[i].old else holes[i].length * YD)
const PLAN_1_YARDS := 368.0

## Metres in, yards out, or feet for a putt: a ball on the green, however far it is.
static func dist_text(m: float, putt := false) -> String:
	return "%d ft" % roundi(m * FT) if putt else "%d yd" % roundi(m * YD)

## How far a ball there is from the pin, in words.
func pin_text(x: float, z: float) -> String:
	return dist_text(pin.distance_to(Vector2(x, z)), surface(x, z) == "green")
