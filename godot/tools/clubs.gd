extends Node
## Models the driver, the fairway woods, the blade putter, and the bag of clubs on the buggy. Run: godot --headless tools/clubs.tscn
## A club head stands with its shaft along y through 0, 0. x runs out to the toe, and the face looks along -z.

var mats := {}
var _parts := {} ## what is being built: material: [corners, normals, places on the texture]

func _ready() -> void:
	_materials()
	for w: Array in [[0, .122, .114, .060, 10.5], [1, .107, .088, .043, 15.0], [2, .100, .080, .041, 18.0]]:
		_parts = {}
		wood(Transform3D.IDENTITY, w[1], w[2], w[3], w[4], 26, 56)
		_save("club_%d" % w[0])
	_parts = {}
	putter(Transform3D.IDENTITY, 8)
	_save("club_13")
	_parts = {}
	bag()
	_save("bag")
	# the old bag came with the buggy
	var b: Node3D = load("res://assets/meshes/buggy.scn").instantiate()
	for i in range(53, 65):
		var o := b.find_child("Mesh%d" % i, true, false)
		if o: o.free()
	var p := PackedScene.new()
	p.pack(b)
	ResourceSaver.save(p, "res://assets/meshes/buggy.scn", ResourceSaver.FLAG_COMPRESS)
	b.free()
	get_tree().quit()

func _save(name: String) -> void:
	var mesh := ArrayMesh.new()
	var tris := 0
	for m: String in _parts:
		var q: Array = _parts[m]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in q[0].size():
			st.set_normal(q[1][i])
			st.set_uv(q[2][i])
			st.add_vertex(q[0][i])
		tris += q[0].size() / 3
		st.index()
		st.set_material(mats[m])
		st.commit(mesh)
	var root := Node3D.new()
	root.name = name
	var o := MeshInstance3D.new()
	o.name = "Mesh"
	o.mesh = mesh
	root.add_child(o)
	o.owner = root
	var p := PackedScene.new()
	p.pack(root)
	ResourceSaver.save(p, "res://assets/meshes/%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
	root.free()
	print(name, " ", tris, " triangles, ", mesh.get_aabb())

# ---------- what things are made of ----------
func _mat(name: String, color: Color, rough: float, metal := 0.0, tex: Image = null, coat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if tex:
		tex.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(tex)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if coat > 0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = .08
	mats[name] = m
	return m

func _materials() -> void:
	_mat("crown", Color.WHITE, .42, .0, _crown(), .7)
	_mat("sole", Color.WHITE, .36, .55, _sole())
	_mat("face", Color.WHITE, .38, .8, _face())
	_mat("black", Color("121416"), .35, .1, null, .5)
	_mat("ferrule", Color("0e0f10"), .3)
	_mat("steel", Color("c4c8c9"), .3, 1)
	_mat("satin", Color("aeb3b5"), .42, .9)
	_mat("dark", Color("2b2f32"), .5, .6)
	_mat("red", Color("b3261e"), .45)
	_mat("white", Color("f1eee4"), .6)
	_mat("shaft", Color("c9cccb"), .26, 1)
	_mat("graphite", Color("1a1c1f"), .3, .15)
	_mat("cloth", Color.WHITE, .9, 0, _cloth(Color("1f4a38")))
	_mat("panel", Color.WHITE, .82, 0, _cloth(Color("181c1d")))
	_mat("rim", Color("101213"), .7)
	_mat("strap", Color("26292a"), .9)
	_mat("towel", Color("e9e6dc"), 1)
	_mat("name", Color("f3f1ea"), .7, 0, _word()).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

func _word() -> Image: # GORF, out of the clothing brands
	var a: Image = Image.load_from_file("res://assets/textures/brands.png")
	var o := Image.create(384, 128, false, Image.FORMAT_RGBA8)
	for j in 128:
		for i in 384: o.set_pixel(i, j, Color(1, 1, 1, a.get_pixel(i, 512 + j).r * a.get_pixel(i, 512 + j).a))
	o.resize(192, 64, Image.INTERPOLATE_LANCZOS)
	return o

func _cloth(c: Color) -> Image: # a coarse weave
	var o := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for j in 64:
		for i in 64: o.set_pixel(i, j, c * (1.0 + (.16 if (i / 2 + j / 2) % 2 else -.10)) * Color(1, 1, 1))
	return o

## Seen from above, across from heel to toe and down from the face to the back.
func _crown() -> Image:
	var n := 384
	var o := Image.create(n, n, false, Image.FORMAT_RGB8)
	for j in n:
		for i in n:
			var u := (i + .5) / n
			var v := (j + .5) / n
			var edge := .20 + .16 * pow(absf(u - .52) * 2, 2.2) # where the painted front ends and the carbon begins
			var c := Color("0f1113")
			if v > edge + .010: # carbon: threads going over and under each other
				var a := i / 5
				var b := j / 5
				var over := posmod(a + b, 4) < 2
				var along: float = (i % 5 if over else j % 5) / 4.0
				c = Color(.075, .080, .086) * (1.35 - 1.0 * absf(along - .5)) if over else Color(.040, .043, .047) * (1.3 - .8 * absf(along - .5))
			elif v > edge: c = Color("b3261e")
			# the mark you line the ball up with
			var x := absf(u - .47)
			var y := v - .165
			if y > -.050 and y < 0 and x < .038 and absf(x * 1.1 - (y + .046)) < .008: c = Color("f1eee4")
			o.set_pixel(i, j, c)
	return o

func _sole() -> Image:
	var n := 256
	var o := Image.create(n, n, false, Image.FORMAT_RGB8)
	var word := _word()
	for j in n:
		for i in n:
			var u := (i + .5) / n
			var v := (j + .5) / n
			var c := Color("8d9396") * (1 + .05 * sin(j * 2.4 + sin(i * .7))) # brushed
			var wing := absf(u - .5) - .10 - v * .30
			if v > .30 and wing < 0: c = Color("16191b")
			elif v > .29 and wing < .018: c = Color("b3261e")
			if u > .30 and u < .70 and v > .12 and v < .253:
				var a := word.get_pixel(clampi(int((u - .30) / .40 * 192), 0, 191), clampi(int((.253 - v) / .133 * 64), 0, 63)).a
				c = c.lerp(Color("16191b"), a)
			o.set_pixel(i, j, Color(c, 1))
	return o

## The face from in front, x from heel to toe and y down from the top.
func _face() -> Image:
	var o := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for j in 128:
		for i in 256:
			var c := Color("6f7579") * (1 + .04 * sin(i * 2.1 + sin(j * .9)))
			var x := absf(i - 122)
			if j > 22 and j < 108:
				if j % 9 < 2 and x > 34 and x < 78 - absf(j - 62) * .35: c = Color("d8dbda")
				if x < 27 and absf(j - 64) < 27 and (x > 25 or absf(j - 64) > 25): c = Color("d8dbda")
			if hyp(x, (j - 64) * 2) > 112: c = Color("1b1e20")
			o.set_pixel(i, j, Color(c, 1))
	return o

static func hyp(a: float, b: float) -> float: return sqrt(a * a + b * b)

# ---------- shapes ----------
func tri(m: String, x: Transform3D, p: Array, n: Array, uv: Array) -> void:
	var a: Vector3 = x * p[0]
	var b: Vector3 = x * p[1]
	var c: Vector3 = x * p[2]
	var f := (b - a).cross(c - a)
	if f.length() < 1e-10: return
	var s: Array = _parts.get_or_add(m, [[], [], []])
	var v := []
	for k in 3: v.append((x.basis * (n[k] as Vector3)).normalized())
	for k: int in [0, 2, 1] if f.dot(v[0] + v[1] + v[2]) > 0 else [0, 1, 2]:
		s[0].append(x * (p[k] as Vector3)); s[1].append(v[k]); s[2].append(uv[k])

func quad(m: String, x: Transform3D, p: Array, n: Array, uv: Array) -> void:
	tri(m, x, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
	tri(m, x, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])

## Something turned on a lathe round y: a list of [radius, height]. flat: how deep it is for its width. The ends are closed.
func turned(m: String, x: Transform3D, l: Array, seg := 16, flat := 1.0, uvs := 1.0) -> void:
	for k in l.size() - 1:
		var d := Vector2(l[k + 1][0] - l[k][0], l[k + 1][1] - l[k][1]).normalized()
		for i in seg:
			var p := []
			var n := []
			var uv := []
			for q: Array in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i + 1]]:
				var a: float = q[1] * TAU / seg
				p.append(Vector3(cos(a) * l[q[0]][0], l[q[0]][1], sin(a) * l[q[0]][0] * flat))
				n.append(Vector3(cos(a) * d.y * flat, -d.x * flat, sin(a) * d.y))
				uv.append(Vector2(q[1] / float(seg) * roundf(uvs * 8), l[q[0]][1] * 10 * uvs))
			quad(m, x, p, n, uv)
	for e: Array in [[0, -1.0], [-1, 1.0]]:
		if l[e[0]][0] < 1e-4: continue
		for i in seg:
			var p := [Vector3(0, l[e[0]][1], 0)]
			for j in 2: p.append(Vector3(cos((i + j) * TAU / seg) * l[e[0]][0], l[e[0]][1], sin((i + j) * TAU / seg) * l[e[0]][0] * flat))
			var up := Vector3(0, e[1], 0)
			tri(m, x, p, [up, up, up], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

## A flat piece: this outline in x and y, from z0 to z1, with its edges taken off.
func slab(m: String, x: Transform3D, line: PackedVector2Array, z0: float, z1: float, b := .001, uvs := 8.0) -> void:
	if Geometry2D.is_polygon_clockwise(line): line.reverse()
	var c := line.size()
	var out: Array[Vector2] = [] # which way each side looks
	for i in c:
		var d := (line[(i + 1) % c] - line[i]).normalized()
		out.append(Vector2(d.y, -d.x))
	var small := PackedVector2Array()
	for i in c:
		var n := (out[i - 1] + out[i]).normalized()
		small.append(line[i] - n * b / maxf(n.dot(out[i]), .5))
	for i in c:
		var j := (i + 1) % c
		var na: Vector2 = (out[i - 1] + out[i]).normalized() if out[i - 1].dot(out[i]) > .7 else out[i]
		var nb: Vector2 = (out[i] + out[j]).normalized() if out[i].dot(out[j]) > .7 else out[i]
		var sa := Vector3(na.x, na.y, 0)
		var sb := Vector3(nb.x, nb.y, 0)
		var ring := func(k: PackedVector2Array, at: int, z: float) -> Vector3: return Vector3(k[at].x, k[at].y, z)
		var strip := func(p: Array, tilt: float) -> void:
			var t := Vector3(0, 0, tilt)
			quad(m, x, p, [sa + t, sb + t, sb + t, sa + t], p.map(func(q: Vector3) -> Vector2: return Vector2(q.x + q.z, q.y) * uvs))
		strip.call([ring.call(line, i, z0 + b), ring.call(line, j, z0 + b), ring.call(line, j, z1 - b), ring.call(line, i, z1 - b)], 0.0)
		strip.call([ring.call(small, i, z0), ring.call(small, j, z0), ring.call(line, j, z0 + b), ring.call(line, i, z0 + b)], -1.0)
		strip.call([ring.call(small, i, z1), ring.call(small, j, z1), ring.call(line, j, z1 - b), ring.call(line, i, z1 - b)], 1.0)
	var t := Geometry2D.triangulate_polygon(small)
	for e: Array in [[z0, Vector3(0, 0, -1)], [z1, Vector3(0, 0, 1)]]:
		for i in t.size() / 3:
			var p := []
			var uv := []
			for k in 3:
				p.append(Vector3(small[t[i * 3 + k]].x, small[t[i * 3 + k]].y, e[0]))
				uv.append(small[t[i * 3 + k]] * uvs)
			tri(m, x, p, [e[1], e[1], e[1]], uv)

## An oblong with round corners.
static func oblong(x0: float, y0: float, x1: float, y1: float, r: float, steps := 4) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Array in [[x1 - r, y1 - r, 0], [x0 + r, y1 - r, 1], [x0 + r, y0 + r, 2], [x1 - r, y0 + r, 3]]:
		for i in steps + 1: o.append(Vector2(q[0], q[1]) + Vector2.from_angle((q[2] + i / float(steps)) * PI / 2) * r)
	return o

# ---------- heads ----------
## A driver or a fairway wood: a pear shape that is widest just behind the face and runs out low at the back.
func wood(x: Transform3D, wide: float, deep: float, high: float, loft: float, rings: int, seg: int) -> void:
	var lean := tan(deg_to_rad(loft))
	var front := -.0150
	var mid := wide / 2 - .0125
	# how far back, and how much of its full size it has there
	var at := func(u: float, a: float) -> Vector3:
		var full := (.93 + .07 * Course.ss(0, .3, u)) * pow(maxf(1 - pow(u, 2.7), 0), .52)
		var edge: float = .90 + .10 * sqrt(clampf(u / .045, 0, 1)) # the rounded edge of the face
		var fall := pow(u, 1.55)
		var rim := high * (.43 - .02 * fall)
		var top := (high * (1 - .50 * fall) - rim) * pow(maxf(1 - pow(u, 5), 0), .5)
		var low := (rim - high * .20 * u * u * u) * pow(maxf(1 - pow(u, 7), 0), .5)
		var c := cos(a)
		var s := sin(a)
		var px: float = signf(c) * pow(absf(c), .84) * wide / 2 * full * edge
		px += .06 * wide * u * u * (1 - u) # the back is a little out towards the toe
		var py: float = rim + (pow(s, .90) * top if s > 0 else -pow(-s, .74) * low) * edge
		# near the heel the crown is lower
		if s > 0: py -= high * .10 * s * Course.ss(.1, 1, -px / (wide / 2)) * (1 - u)
		var pz := front + deep * u + (py - high * .5) * lean * pow(1 - u, 3)
		pz += .10 * px * px / wide * (1 - u) * (1 - u) * 4 # the face bulges
		return Vector3(px + mid, py, pz)
	var us := [0.0, .004, .012, .025, .045]
	for i in rings: us.append(lerpf(.045, 1, 1 - pow(1 - (i + 1.0) / rings, 1.5)))
	var nrm := func(u: float, a: float) -> Vector3:
		var uu := clampf(u, .003, .985)
		var q: Vector3 = at.call(uu + .003, a) - at.call(uu - .003, a)
		var r: Vector3 = at.call(uu, a + .02) - at.call(uu, a - .02)
		var n := q.cross(r).normalized()
		var from := Vector3(mid, high * .43, front + deep * uu)
		return n if n.dot((at.call(uu, a) as Vector3) - from) > 0 else -n
	var flat := func(p: Vector3) -> Vector2: return Vector2((p.x - mid) / wide + .5, (p.z - front + .004) / (deep + .004))
	for k in us.size() - 1:
		for i in seg:
			var a0 := i * TAU / seg
			var a1 := (i + 1) * TAU / seg
			var p := [at.call(us[k], a0), at.call(us[k + 1], a0), at.call(us[k + 1], a1), at.call(us[k], a1)]
			quad("crown" if i < seg / 2 else "sole", x, p, [nrm.call(us[k], a0), nrm.call(us[k + 1], a0), nrm.call(us[k + 1], a1), nrm.call(us[k], a1)], p.map(flat))
	# the face
	var m := Vector3(mid, high * .47, 0)
	m.z = front + (m.y - high * .5) * lean
	var on := func(t: float, a: float) -> Vector3:
		var e: Vector3 = at.call(0.0, a)
		var p := m.lerp(e, t)
		return Vector3(p.x, p.y, front + (p.y - high * .5) * lean + .4 * (p.x - mid) * (p.x - mid) / wide)
	var look := Vector3(0, lean, -1).normalized()
	for k in 4:
		for i in seg:
			var a0 := i * TAU / seg
			var a1 := (i + 1) * TAU / seg
			var p := [on.call(k / 4.0, a0), on.call((k + 1) / 4.0, a0), on.call((k + 1) / 4.0, a1), on.call(k / 4.0, a1)]
			var n := p.map(func(q: Vector3) -> Vector3: return (look + Vector3((q.x - mid) * .8 / wide, 0, 0)).normalized())
			quad("face", x, p, n, p.map(func(q: Vector3) -> Vector2: return Vector2((q.x - mid) / (wide * .86) + .5, 1 - q.y / high)))
	# a weight in the sole, low at the back
	var u := .80
	var w: Vector3 = at.call(u, -PI / 2)
	var down: Vector3 = nrm.call(u, -PI / 2)
	var on_sole := x * Transform3D(Basis(Quaternion(Vector3.UP, down)), w - down * .0006)
	turned("steel", on_sole, [[.0088, 0], [.0088, .0010], [.0078, .0016]], 20)
	turned("dark", on_sole, [[.0030, .0015], [.0030, .0019]], 6)
	# the neck, with the sleeve that turns to change the loft
	turned("black", x, [[.0070, high * .36], [.0104, high * .55], [.0090, high * .80], [.0082, high * .98], [.0078, high * .98 + .006]], 20)
	turned("steel", x, [[.0080, high * .98 + .006], [.0080, high * .98 + .0095]], 20)
	turned("ferrule", x, [[.0078, high * .98 + .0095], [.0074, high * .98 + .017], [.0056, high * .98 + .031]], 20)

## A blade putter: a thin blade from heel to toe with weight at both ends, a low shelf behind it, and a neck that steps the shaft forward.
func putter(x: Transform3D, round: int) -> void:
	var z := -.0165 # the face
	# the blade, a little higher at the toe
	var o := PackedVector2Array()
	for p in oblong(-.031, .0012, .086, .0262, .0065, round): o.append(Vector2(p.x, p.y + (.0012 * (p.x - .027) / .06 if p.y > .014 else 0.0)))
	slab("satin", x, o, z, z + .0085, .0011)
	slab("dark", x, oblong(-.019, .0045, .074, .0215, .003, round), z - .0002, z + .001, .0002) # the insert the ball meets
	# the shelf behind, and the weights at heel and toe
	var flat := x * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO) # for pieces lying down: x along, y back, z down
	slab("satin", flat, oblong(-.030, z + .006, .085, .0165, .0075, round), -.0088, -.0012, .0011)
	for e: Array in [[-.031, -.006], [.061, .086]]: slab("satin", flat, oblong(e[0], z + .006, e[1], .0155, .0065, round), -.0185, -.0040, .0014)
	slab("white", flat, oblong(.0267, z + .0095, .0283, .0158, .0006, 2), -.0092, -.0085, .0001) # the line you aim with
	for i in 2: turned("red", x * Transform3D(Basis(), Vector3(-.0185 + i * .092, .0184, .0045)), [[.0026, 0], [.0026, .0003]], 14)
	# the neck
	slab("satin", x, oblong(-.0055, .020, .0055, .0385, .002, 3), z + .0006, z + .0095, .0008)
	slab("satin", x, oblong(-.0055, .0300, .0055, .0405, .002, 3), z + .0006, .0056, .0008)
	turned("satin", x, [[.0055, .0385], [.0062, .0405], [.0062, .058]], 18)
	turned("ferrule", x, [[.0062, .058], [.0050, .070]], 18)

## An iron, only as good as it has to be for a club in the bag.
func iron(x: Transform3D, loft: float, big: float) -> void:
	var o := PackedVector2Array()
	for p: Array in [[-.004, .002], [.02, -.003], [.055, -.004], [.074, -.001], [.085, .010], [.089, .030], [.087, .046], [.079, .055], [.068, .055], [.040, .042], [.008, .026], [-.004, .022]]: o.append(Vector2(p[0], p[1]) * big)
	var tilt := x * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(loft)), Vector3.ZERO)
	slab("satin", tilt, o, -.0015, .0045, .0010)
	slab("steel", tilt, oblong(.002, -.002, .078 * big, .017, .006, 2), .003, .0125, .002)
	slab("dark", tilt, oblong(.024, .004, .066, .032, .003, 2), -.0018, -.0010, .0002)
	turned("satin", x, [[.0074, -.002], [.0072, .052]], 10)
	turned("ferrule", x, [[.0070, .052], [.0056, .070]], 10)

# ---------- the bag ----------
func bag() -> void:
	var tall := .84
	var i := Transform3D.IDENTITY
	const D := .94
	turned("rim", i, [[.118, 0], [.128, .012], [.128, .060], [.122, .066]], 28, D)
	turned("cloth", i, [[.121, .055], [.124, .30], [.124, .60], [.128, tall - .07]], 28, D, 6.0)
	turned("rim", i, [[.130, tall - .085], [.137, tall - .075], [.139, tall - .010], [.133, tall], [.121, tall], [.119, tall - .012], [.119, tall - .06], [.0, tall - .06]], 28, D)
	for y: float in [.21, .60]: turned("strap", i, [[.128, y - .017], [.1305, y - .014], [.1305, y + .014], [.128, y + .017]], 28, D) # what holds it to the buggy
	for a: float in [-.45, PI + .45]: # piping down the sides
		turned("white", Transform3D(Basis(), Vector3(cos(a) * .124, 0, sin(a) * .124 * D)), [[.0022, .07], [.0026, tall - .085]], 6)
	# dividers across the top
	for z: float in [-.045, .035]: slab("rim", Transform3D(Basis(), Vector3(0, 0, z)), oblong(-.112, tall - .07, .112, tall - .004, .004, 1), -.005, .005, .001)
	for q: float in [-.04, .04]: slab("rim", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(q, 0, 0)), oblong(-.108, tall - .07, .108, tall - .004, .004, 1), -.004, .004, .001)
	# pockets. The big ones look back, where you stand to take a club
	var back := Transform3D(Basis(), Vector3(0, 0, .100))
	slab("panel", back, oblong(-.085, .085, .085, .335, .028, 5), 0, .068, .014, 30)
	slab("cloth", back, oblong(-.070, .100, .070, .285, .020, 5), .060, .076, .006, 30)
	slab("panel", back, oblong(-.078, .375, .078, .560, .024, 5), 0, .046, .012, 30)
	slab("cloth", back, oblong(-.078, .650, .078, .745, .018, 5), .0, .030, .008, 30)
	for q: Array in [[-.060, .306, .060, .070], [-.058, .530, .058, .048]]: # zips, each with its puller
		slab("steel", back, oblong(q[0], q[1], q[2], q[1] + .004, .0018, 2), q[3] - .006, q[3], .0006)
		slab("white", back, oblong(q[2] - .010, q[1] - .026, q[2] - .003, q[1] + .003, .003, 2), q[3] - .002, q[3] + .002, .0008)
	for s: float in [-1, 1]:
		var side := Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * .108, 0, -.005))
		slab("panel", side, oblong(-.060, .10, .060, .52, .026, 5), 0, .046, .014, 30)
		slab("steel", side, oblong(-.0018, .14, .0018, .48, .0015, 2), .044, .0475, .0005)
	for q: Array in [[Vector3(0, .197, .1764), .118], [Vector3(0, .698, .1304), .110]]: # its name
		var w: float = q[1]
		var c: Vector3 = q[0]
		var n := Vector3(0, 0, 1)
		quad("name", i, [c + Vector3(-w / 2, w / 6, 0), c + Vector3(w / 2, w / 6, 0), c + Vector3(w / 2, -w / 6, 0), c + Vector3(-w / 2, -w / 6, 0)], [n, n, n, n], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	# a handle, and a towel on a ring
	for y: float in [tall - .055, tall - .20]: slab("rim", Transform3D(Basis(Vector3.UP, 2.5), Vector3(sin(2.5) * .126, y, cos(2.5) * .120)), oblong(-.014, -.010, .014, .010, .004, 2), -.004, .030, .002)
	slab("strap", Transform3D(Basis(Vector3.UP, 2.5), Vector3(sin(2.5) * .126, 0, cos(2.5) * .120)), oblong(-.011, tall - .21, .011, tall - .045, .006, 3), .022, .034, .004)
	var hang := Transform3D(Basis(Vector3.UP, 1.05), Vector3(sin(1.05) * .150, tall - .36, cos(1.05) * .142))
	turned("steel", hang * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, .285, 0)), [[.011, -.0015], [.013, 0], [.011, .0015]], 14)
	slab("towel", hang, PackedVector2Array([Vector2(-.012, .275), Vector2(.012, .275), Vector2(.040, .235), Vector2(.052, .10), Vector2(.050, 0), Vector2(-.048, .004), Vector2(-.050, .11), Vector2(-.036, .235)]), 0, .012, .004)
	slab("red", hang, PackedVector2Array([Vector2(-.047, .030), Vector2(.049, .027), Vector2(.049, .038), Vector2(-.047, .041)]), -.001, .013, .001)
	# the clubs, longest at the front: [which, across, back, how far the head stands out, which way the toe points]
	for q: Array in [["d", -.066, -.076, .40, 2.6], ["w3", .0, -.080, .355, .35], ["w5", .070, -.072, .325, .25],
			["i", -.092, -.020, .245, 3.3, 24], ["i", -.066, .012, .235, 3.0, 27], ["i", -.018, -.020, .238, 3.4, 30], ["i", .016, .012, .228, -.2, 34], ["i", .064, -.022, .222, .2, 38], ["i", .092, .010, .212, -.1, 42],
			["i", -.076, .062, .188, 3.1, 46], ["i", -.052, .088, .180, 2.8, 52], ["i", -.012, .062, .176, 3.3, 56], ["i", .022, .088, .170, -.3, 60], ["p", .070, .066, .215, -.5]]:
		var foot := Vector3(q[1] * .75, tall - .10, q[2] * .75)
		var head := Vector3(q[1] * 1.12, tall + q[3], q[2] * 1.12)
		var dir := (head - foot).normalized()
		# upside down: the shaft runs down from the head into the bag
		var turn := Basis(Vector3.UP, q[4]) * Basis(Vector3.RIGHT, PI)
		var at := Transform3D(Basis(Quaternion(Vector3.UP, dir)) * turn, head)
		turned("graphite" if q[0] in ["d", "w3", "w5"] else "shaft", at, [[.0050, .035 if q[0] == "p" else .0], [.0066, head.distance_to(foot)]], 8)
		match q[0]:
			"d": wood(at, .122, .114, .060, 10.5, 9, 20)
			"w3": wood(at, .107, .088, .043, 15, 9, 20)
			"w5": wood(at, .100, .080, .041, 18, 9, 20)
			"p": putter(at, 2)
			_: iron(at, q[5], 1.0 + (q[5] - 24) * .0018)
