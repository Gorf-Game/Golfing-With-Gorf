extends Node
## Grows the trees that stand bare in winter, branch by branch: trunk, boughs, branches, and a card of twigs at each end. They fill the same space as the leafy
## ones in Course.SPECIES, so the ball meets them the same way. Run: godot --headless tools/bare.tscn   Writes assets/meshes/bare_<kind>_<n>_wood.res and _leaf.res.
var wood: SurfaceTool
var twig: SurfaceTool
var r := RandomNumberGenerator.new()
var tris := 0
# boughs: how many leave the trunk. rise: how steeply, 1 is straight up. reach: how long. droop: how the ends hang. twigs: how many ends carry them, 0 to 1. bend: how crooked
const KINDS := {
	"oak": [{boughs = 9, rise = .42, reach = 4.6, droop = -.02, twigs = .9, bend = .30, top = 9.4, r = .36}, {boughs = 8, rise = .50, reach = 4.4, droop = -.04, twigs = .85, bend = .36, top = 9.0, r = .38}, {boughs = 7, rise = .38, reach = 3.9, droop = .0, twigs = .12, bend = .46, top = 7.6, r = .37}],
	"birch": [{boughs = 13, rise = .72, reach = 3.0, droop = .10, twigs = 1.0, bend = .12, top = 11.2, r = .13}, {boughs = 12, rise = .66, reach = 3.1, droop = .12, twigs = 1.0, bend = .14, top = 11.0, r = .13}, {boughs = 13, rise = .70, reach = 2.9, droop = .09, twigs = .9, bend = .16, top = 10.6, r = .13}]}

func _ready() -> void:
	for kind: String in KINDS:
		for n: int in KINDS[kind].size():
			var q: Dictionary = KINDS[kind][n]
			r.seed = 40 + n * 7 + kind.length() * 100
			wood = SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES)
			twig = SurfaceTool.new(); twig.begin(Mesh.PRIMITIVE_TRIANGLES)
			tris = 0
			_tree(q, kind == "birch")
			for s: Array in [[wood, "wood"], [twig, "leaf"]]:
				(s[0] as SurfaceTool).index()
				var im := ImporterMesh.new() # with simpler versions for far away
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, (s[0] as SurfaceTool).commit_to_arrays())
				if s[1] == "wood": im.generate_lods(60, 25, [])
				print("  ", s[1], " ", range(im.get_surface_lod_count(0)).map(func(i: int) -> int: return im.get_surface_lod_indices(0, i).size() / 3))
				ResourceSaver.save(im.get_mesh(), "res://assets/meshes/bare_%s_%d_%s.res" % [kind, n, s[1]], ResourceSaver.FLAG_COMPRESS)
			print(kind, " ", n, ": ", tris, " triangles")
	get_tree().quit()

func _tree(q: Dictionary, slim: bool) -> void:
	# the trunk, crooked a little, and thick at the foot
	var line: PackedVector3Array = []
	var fat: PackedFloat32Array = []
	var p := Vector3(0, -.45, 0)
	var d := Vector3.UP
	var steps := 10
	for i in steps + 1:
		var k := float(i) / steps
		line.append(p)
		fat.append(q.r * (1 - .86 * pow(k, 1.1 if slim else .8)) * (1 + .9 * exp(-i * 1.6)))
		d = (d + Vector3(r.randf_range(-1, 1), 1.4, r.randf_range(-1, 1)) * q.bend * .35).normalized()
		p += d * (q.top + .45) / steps
	_tube(line, fat, 7, 0.0)
	var from := 5.0 if slim else 2.7
	var turn := r.randf() * TAU
	for i: int in q.boughs:
		var k: float = (i + r.randf() * .5) / q.boughs
		var h := lerpf(from, q.top * .97, k)
		var at := _on(line, fat, h)
		var a := turn + i * 2.4 + r.randf_range(-.3, .3)
		var up: float = lerpf(q.rise, q.rise + .28, k)
		var w := Vector3(cos(a) * sqrt(1 - up * up), up, sin(a) * sqrt(1 - up * up))
		var long: float = q.reach * (1 - (.5 if slim else .42) * k) * r.randf_range(.8, 1.05)
		_limb(at[0], w, long, at[1] * (.55 if slim else .62), q, 1)
	_ends(line[-1], d, 1.0 if slim else 1.5, q)

## Where the trunk is at this height, and how thick.
func _on(line: PackedVector3Array, fat: PackedFloat32Array, h: float) -> Array:
	for i in line.size() - 1:
		if line[i + 1].y >= h: return [line[i].lerp(line[i + 1], (h - line[i].y) / (line[i + 1].y - line[i].y)), fat[i] * 1.0]
	return [line[-1], fat[-1]]

func _limb(at: Vector3, way: Vector3, long: float, thick: float, q: Dictionary, deep: int) -> void:
	var steps := 5 if deep == 1 else 3 if deep == 2 else 2
	var line: PackedVector3Array = [at]
	var fat: PackedFloat32Array = [thick]
	var ways: Array[Vector3] = [way]
	var p := at
	var d := way
	for i in steps:
		var k := (i + 1.0) / steps
		d = (d + Vector3(r.randf_range(-1, 1), r.randf_range(-.8, 1), r.randf_range(-1, 1)) * q.bend * .8 + Vector3.DOWN * q.droop * k * 2).normalized()
		p += d * long / steps
		line.append(p); fat.append(thick * (1 - .72 * k)); ways.append(d)
	_tube(line, fat, 5 if deep == 1 else 3, .45 if deep == 1 else .85)
	if deep < 3 and long > .7:
		for i in range(1, steps + 1):
			for n in 1:
				var side := ways[i].cross(Vector3.UP if absf(ways[i].y) < .9 else Vector3.RIGHT).normalized().rotated(ways[i], r.randf_range(-.7, .7) + (PI if (i + n) % 2 else 0.0))
				_limb(line[i], (ways[i] + side * r.randf_range(.6, 1.1)).normalized(), long * r.randf_range(.34, .5) * (1.15 - .4 * i / steps), fat[i] * .7, q, deep + 1)
	if r.randf() < q.twigs * (.8 if deep > 1 else 1.0): _ends(p, d, clampf(long * .9, .8, 1.5), q)

## A card of twigs at the end of a branch, growing the way it points.
func _ends(at: Vector3, way: Vector3, big: float, q: Dictionary) -> void:
	way = (way + Vector3.DOWN * q.droop * 3).normalized()
	var side := way.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))).normalized()
	for s: Vector3 in [side]:
		var a := at - way * big * .06
		var pts := [a - s * big * .5, a + s * big * .5, a + s * big * .5 + way * big, a - s * big * .5 + way * big]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			twig.set_uv(uv[i]); twig.set_normal((way + Vector3.UP * .6).normalized()); twig.add_vertex(pts[i])
		tris += 2

func _tube(line: PackedVector3Array, fat: PackedFloat32Array, sides: int, dark: float) -> void:
	var rings: Array = []
	var v := 0.0
	var ref := Vector3(.31, .12, .94)
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := d.cross(ref).normalized()
		var y := d.cross(x)
		if i: v += line[i].distance_to(line[i - 1])
		var ring: Array = []
		for s in sides + 1:
			var a := s * TAU / sides
			var n := x * cos(a) + y * sin(a)
			ring.append([line[i] + n * maxf(fat[i], .012), n, Vector2(float(s) / sides, -v * .35)])
		rings.append(ring)
	wood.set_color(Color(.44, .43, .41).lerp(Color(.24, .20, .18), dark))
	for i in rings.size() - 1:
		for s in sides:
			for c: Array in [rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i][s], rings[i + 1][s + 1], rings[i + 1][s]]:
				wood.set_normal(c[1]); wood.set_uv(c[2]); wood.add_vertex(c[0])
			tris += 2
