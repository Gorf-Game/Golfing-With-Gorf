extends Node
## The shape of the course. The ball, the mesh and the ground shader all use this, so what you see is what the ball rolls on.
## If you change a shape here, change the same line in shaders/course.gdshaderinc.

const PIN := Vector2(48, -333)
const GREEN := Vector2(45, -330)
const WATER := -1.3
const BUNKERS := [Vector3(-13, -212, 8.5), Vector3(27, -322, 5.5), Vector3(62, -338, 6), Vector3(40, -309, 4.5)]

const X0 := -230.0
const Z0 := -480.0
const CELL := 1.5
const NX := 340
const NZ := 366

const YD := 1.0936

## Bounce, grip on landing, and rolling drag (m/s2) for each kind of ground.
const SURFACE := {
	"green": {e = .34, g = .75, a = .6}, "fairway": {e = .36, g = .66, a = 3.0}, "rough": {e = .26, g = .5, a = 5.0},
	"deep": {e = .18, g = .4, a = 9.0}, "sand": {e = .04, g = .2, a = 16.0}, "water": {e = 0.0, g = 0.0, a = 9.0}}
## How much of a full shot you get from each lie.
const LIE := {"green": 1.0, "fairway": 1.0, "rough": .88, "deep": .74, "sand": .72, "water": 1.0}

## Trees. tr: trunk radius, th: height of bare trunk the ball can hit, y0 and y1: canopy, cr: canopy radius.
const SPECIES := [
	{n = "pine", tr = .23, th = 9.0, y0 = 6.8, y1 = 13.8, cr = 3.0, cone = false, cy = 10.3},
	{n = "spruce", tr = .2, th = 2.5, y0 = 1.2, y1 = 14.5, cr = 2.7, cone = true, cy = 4.6},
	{n = "birch", tr = .13, th = 5.0, y0 = 3.4, y1 = 11.8, cr = 2.2, cone = false, cy = 7.6},
	{n = "oak", tr = .36, th = 3.6, y0 = 2.8, y1 = 10.6, cr = 4.5, cone = false, cy = 6.7}]

var grid := PackedFloat64Array()
var trees: Array[Dictionary] = []
var plants := {}

func _init() -> void:
	grid.resize((NX + 1) * (NZ + 1))
	for j in NZ + 1:
		for i in NX + 1:
			grid[j * (NX + 1) + i] = height(X0 + i * CELL, Z0 + j * CELL)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/plants.json"))
	plants = d.inst
	for t: Array in d.trees:
		trees.append({x = float(t[0]), z = float(t[1]), y = float(t[2]), s = float(t[3]), k = int(t[4]), tr = float(t[5]), quiet = 0.0})

static func ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)

static func fair_x(z: float) -> float:
	return 45 * ss(110, 320, -z)

static func blob(x: float, z: float, cx: float, cz: float, r: float) -> float:
	var a := atan2(z - cz, x - cx)
	return sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz)) - r * (1 + .1 * sin(2 * a + .6) + .05 * sin(3 * a))

static func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

static func d_fair(x: float, z: float) -> float:
	return hyp(maxf(absf(x - fair_x(z)) - (15 + 3 * sin(z * .03) - 8), 0), maxf(absf(-z - 182) - 114, 0)) - 8

static func d_green(x: float, z: float) -> float:
	return blob(x, z, GREEN.x, GREEN.y, 13.5)

static func d_tee(x: float, z: float) -> float:
	return maxf(absf(x) - 4, absf(z) - 5)

static func d_bunker(x: float, z: float) -> float:
	var d := 1e9
	for b: Vector3 in BUNKERS:
		d = minf(d, blob(x, z, b.x, b.y, b.z))
	return d

static func d_lake(x: float, z: float) -> float:
	return (hyp((x - 66) / 29, (z + 205) / 58) - 1) * 30

static func height(x: float, z: float) -> float:
	var fx := fair_x(z)
	var off := absf(x - fx)
	var h := 4.3 + 1.5 * sin(x * .021 + 1) * cos(z * .017) + .7 * sin(x * .05 + z * .043)
	h += 1.25 * sin(z * .062 + x * .03 + .8) + .42 * sin(x * .16 - z * .05 + 2) + .3 * sin(z * .17 + x * .06) # rolls and hollows
	h += (x - fx) * -.03 # the whole fairway leans towards the lake
	h += (11 + 4 * sin(z * .021 + x * .01)) * ss(55, 190, off) + 13 * ss(372, 470, -z) + 4 * ss(20, 80, z)
	h = lerpf(-3.6, h, ss(-7, 17, d_lake(x, z)))
	var gx := x - GREEN.x
	var gz := z - GREEN.y
	# two-tier green: a ridge behind the pin, and a swale that drains it front right
	var g := 5.2 - .02 * gz - .01 * gx + .34 * ss(1.4, 9.8, -gz * .8 - gx * .5) + .085 * sin(.24 * gx - .19 * gz + .4) - .2 * ss(4, 14, gx * .7 + gz * .7)
	h = lerpf(g, h, ss(-.5, 13, d_green(x, z)))
	h = lerpf(8.2, h, ss(0, 34, d_tee(x, z)))
	return h - .95 * (1 - ss(-2.6, .4, d_bunker(x, z)))

static func surface(x: float, z: float) -> String:
	if d_lake(x, z) < 11 and height(x, z) < WATER:
		return "water"
	if d_bunker(x, z) < 0:
		return "sand"
	var g := d_green(x, z)
	if g < 0:
		return "green"
	var f := d_fair(x, z)
	if d_tee(x, z) < 0 or f < 0 or g < 1.8:
		return "fairway"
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

static func slope(x: float, z: float) -> Vector2:
	return Vector2((height(x + .3, z) - height(x - .3, z)) / .6, (height(x, z + .3) - height(x, z - .3)) / .6)

static func is_wet(x: float, z: float) -> bool:
	return d_lake(x, z) < 11 and height(x, z) < WATER - .15

static func canopy(k: int, y: float) -> float:
	var q: Dictionary = SPECIES[k]
	if y < q.y0 or y > q.y1:
		return 0
	if q.cone:
		return q.cr * (1 - (y - q.y0) / (q.y1 - q.y0))
	return q.cr * sqrt(maxf(0, 1 - pow((y - q.cy) / (q.y1 - q.cy), 2)))

## Metres in, yards out, and feet once you are close.
static func dist_text(m: float) -> String:
	return "%d ft" % roundi(m * 3.2808) if m < 18 else "%d yd" % roundi(m * YD)
