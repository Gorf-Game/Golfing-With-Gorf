class_name World extends Node3D
## Everything you see on the course that is not the player: ground, lake, trees, grass, sky, flag.

var look: Dictionary ## the season: light, colours and what grows, see Courses.LOOKS
var sun_dir: Vector3
var ground_mat: ShaderMaterial
var grass: Array[Dictionary] = []
var mirrors := 1 ## 0: none, 1: half size, 2: finer
var env: Environment
var sun: DirectionalLight3D
var flags: Array[MeshInstance3D] = []
var poles: Array[MeshInstance3D] = []
var _heights: ImageTexture
var _field: ImageTexture
var _woods: ImageTexture
var divots := PackedVector4Array()
var next_divot := 0
var mirror: SubViewport ## what the lakes reflect
var _mirror_cam: Camera3D
var _mirror_sun: DirectionalLight3D
var _lake: ShaderMaterial
const RINGS := 16
var _rings: PackedVector4Array = [] ## x, z, age, size
var _next_ring := 0
var _fish := 1.0
var _cups: Array[ShaderMaterial] = []
var leaves: GPUParticles3D
var _breeze := Vector2(2, 1)
const CUP := .078
const GRASS := 8 ## the layer of the blades, which only your own eyes need to see
const MIRRORED := 32 ## the layer of what only the lakes see: no other camera may look at it
const DEEP := .15 ## how deep the cup is

static func shader_mat(name: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

static func plain(color: Color, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func put(mesh: Mesh, mat: Material, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = mat
	o.position = at
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o

func tex(name: String) -> Texture2D:
	return load("res://assets/textures/%s.png" % name)

## The block of billows the clouds are carved from, put back together from its slices.
static func lumps() -> ImageTexture3D:
	var all: Image = (load("res://assets/textures/lumps.png") as Texture2D).get_image()
	all.decompress()
	all.convert(Image.FORMAT_L8)
	var cut: Array[Image] = []
	for i in 64: cut.append(all.get_region(Rect2i(i % 8 * 64, i / 8 * 64, 64, 64)))
	var o := ImageTexture3D.new()
	o.create(Image.FORMAT_L8, 64, 64, 64, false, cut)
	return o

var wild: Wild
var tall := 1.0 ## the flags, against an ordinary one
var bays: Bays ## on the driving range
var banks: Banks ## pots and streams
var _shape: Array[ShaderMaterial] = [] ## whatever has to know where the ground is

## A material that knows the land of this course.
func on_land(name: String, params := {}) -> ShaderMaterial:
	var m := shader_mat(name, params)
	m.set_shader_parameter("CORNER", Vector2(Course.X0, Course.Z0))
	m.set_shader_parameter("CELLS", Vector2(Course.NX, Course.NZ))
	_shape.append(m)
	return m

func turf(kind: String) -> ShaderMaterial:
	return on_land(kind, {mown = tex("turf_mown"), long_t = tex("turf_long"), stones = tex("gravel"), grains = tex("sand"), sun_dir = sun_dir, dvt = divots, heights = _heights, field = _field})

func _ready() -> void:
	divots.resize(12)
	look = Courses.LOOKS[Course.about.season]
	sun_dir = (look.sun as Vector3).normalized()
	_heights = ImageTexture.create_from_image(Image.create_from_data(Course.NX + 1, Course.NZ + 1, false, Image.FORMAT_RF, Course.grid.to_byte_array()))
	var f := Image.create_from_data(Course.NX + 1, Course.NZ + 1, false, Image.FORMAT_RGBAF, Course.field.to_byte_array())
	f.convert(Image.FORMAT_RGBAH) # every graphics card can blend between these
	_field = ImageTexture.create_from_image(f)
	if look.autumn > 0 or look.get("straw", 0) or look.get("petals", 0) or look.get("bells", 0): _woods = _under_trees()
	_light()
	Loading.part(.22, .6)
	_ground()
	if not Course.relief: _ridges()
	_lakes()
	Loading.part(.6, .68)
	if Course.seas or Course.relief or look.has("plots"): add_child(Far.new(self))
	Loading.part(.68, .8)
	if Course.about.has("houses") and not Course.about.has("lodge"): add_child(Town.new(self, Course.about.houses))
	Loading.part(.8, .95)
	if Course.cuts:
		banks = Banks.new(self)
		add_child(banks)
	Loading.part(.95, 1)
	_plants()
	_models()
	Loading.of(1, 3)
	_grass()
	Loading.of(2, 3)
	_flags()
	if not Course.about.has("houses"): _house()
	_bridges()
	if Course.mats:
		bays = Bays.new(self)
		add_child(bays)
	_leaves()
	if Course.about.has("herds"): add_child(Herds.new(self))
	wild = Wild.new(self)
	add_child(wild)
	for m in _shape:
		m.set_shader_parameter("autumn", look.autumn)
		m.set_shader_parameter("frost", look.frost)
		m.set_shader_parameter("straw", look.get("straw", 0.0))
		m.set_shader_parameter("lush", look.get("lush", 0.0))
		m.set_shader_parameter("dry", look.get("dry", 0.0))
		m.set_shader_parameter("bells", look.get("bells", 0.0))
		m.set_shader_parameter("petals", look.get("petals", 0.0))
		m.set_shader_parameter("veld", look.get("veld", 0.0))
		m.set_shader_parameter("heath", look.get("heath", 0.0))
		m.set_shader_parameter("rocky", look.get("rocky", 0.0))
		m.set_shader_parameter("arid", look.get("arid", 0.0))
		m.set_shader_parameter("alp", look.get("alp", 0.0))
		m.set_shader_parameter("chalk", look.get("chalk", 0.0))
		m.set_shader_parameter("polar", look.get("polar", 0.0))
		m.set_shader_parameter("jungle", look.get("jungle", 0.0))
		if look.has("stone"): m.set_shader_parameter("stone_c", look.stone)
		m.set_shader_parameter("first", float(Course.about.get("rough", 13)))
		if look.has("sand"): m.set_shader_parameter("sand_c", look.sand)
		if _woods: m.set_shader_parameter("woods", _woods)

## Where leaves would fall: 1 under a tree, fading out a few metres beyond it. One dot is 3 m.
func _under_trees() -> ImageTexture:
	const D := 3.0
	var w := int(Course.NX * Course.CELL / D)
	var h := int(Course.NZ * Course.CELL / D)
	var a := PackedFloat32Array()
	a.resize(w * h)
	for t: Dictionary in Course.trees:
		var r: float = Course.SPECIES[t.k].cr * t.s
		var much: float = float(t.k == 6) if look.get("petals", 0) else 1.0 if look.get("bells", 0) else (1.0 if t.k == 0 else .35) if look.get("straw", 0) else .2 if t.k < 2 or t.k > 3 else 1.0 # evergreens drop little
		var x: float = (t.x - Course.X0) / D - .5
		var z: float = (t.z - Course.Z0) / D - .5
		var far := (r + 5) / D
		for j in range(maxi(0, ceili(z - far)), mini(h - 1, floori(z + far)) + 1):
			for i in range(maxi(0, ceili(x - far)), mini(w - 1, floori(x + far)) + 1):
				var k := j * w + i
				a[k] = minf(1, a[k] + much * (1 - smoothstep(r * .5, r + 5, Vector2(i - x, j - z).length() * D)))
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, a.to_byte_array())
	img.convert(Image.FORMAT_R8)
	return ImageTexture.create_from_image(img)

const SUN := 1.15 ## more sun and less light in the shade than LOOKS says: that gives the land its shape
const SHADE := .82
static var _clock := false
static var _shade := Vector2.ZERO ## how far the shade of the clouds has moved
static var _seen := 0.0
func _light() -> void:
	if not _clock:
		_clock = true
		RenderingServer.global_shader_parameter_add("passed", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
		RenderingServer.global_shader_parameter_add("clouded", RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2.ZERO)
	var dir := sun_dir
	sun = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-dir)
	sun.light_color = look.colour
	sun.light_energy = look.energy * SUN
	sun.light_angular_distance = 0
	sun.shadow_blur = 1.1
	sun.layers = 2 # not in the lakes
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY # the sky paints its own sun. Two suns taking turns would have the light from the whole sky worked out again every frame
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260
	sun.directional_shadow_split_1 = .022
	sun.directional_shadow_split_2 = .09
	sun.directional_shadow_split_3 = .38
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .03
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	# the lakes have a sun of their own, with one plain set of shadows instead of four fine ones: the ripples hide the difference
	_mirror_sun = sun.duplicate()
	_mirror_sun.layers = MIRRORED
	_mirror_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_mirror_sun.directional_shadow_blend_splits = false
	_mirror_sun.directional_shadow_max_distance = 150
	add_child(_mirror_sun)
	env = Environment.new()
	var sky := Sky.new()
	sky.sky_material = shader_mat("sky", {sun_dir = dir, heaps = tex("clouds"), lumps = lumps()})
	for k: String in look.sky: (sky.sky_material as ShaderMaterial).set_shader_parameter(k, look.sky[k])
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = look.ambient * SHADE
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = .74
	env.fog_enabled = true
	env.fog_light_color = look.haze.linear_to_srgb()
	env.fog_density = look.fog
	env.fog_sky_affect = 0.0
	if look.has("low_mist"): env.fog_height = Course.WATER + look.low_mist[0]; env.fog_height_density = look.low_mist[1] # it lies in the hollows
	env.fog_aerial_perspective = .5
	env.fog_sun_scatter = .4
	# no shading of nooks (SSAO): it showed next to nothing here, and has everything drawn twice
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = look.rich * 1.08
	env.glow_enabled = true
	env.glow_intensity = .5
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

## The ground is one flat square, used over and over and lifted to its height on the graphics card.
func _ground() -> void:
	const N := 64
	var pts := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in N + 1:
		for i in N + 1: pts.append(Vector3(i * Course.CELL, 0, j * Course.CELL))
	for j in N:
		for i in N:
			var k := j * (N + 1) + i
			idx.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	nrm.fill(Vector3.UP)
	var far := {.12: _coarse(N, 2), .3: _coarse(N, 4), .8: _coarse(N, 8)}
	var m := _cells(pts, nrm, idx, far)
	ground_mat = turf("ground")
	for j in Course.NZ / N:
		Loading.of(j, Course.NZ / N)
		for i in Course.NX / N:
			var low := 1e9
			var high := -1e9
			for b in range(0, N + 1, 2):
				for a in range(0, N + 1, 2):
					var y := Course.grid[(j * N + b) * (Course.NX + 1) + i * N + a]
					low = minf(low, y)
					high = maxf(high, y)
			# the four cells round a pin are drawn apart, with the cup cut out of them
			var mine: Mesh = m
			var corner := Vector3(Course.X0 + i * N * Course.CELL, 0, Course.Z0 + j * N * Course.CELL)
			var holed := Banks.cells(i * N, j * N, N) if Course.cuts else {}
			if holed: # the cells round a pot or a stream are drawn apart as well, with a sharp edge
				var gone := {}
				for q: Vector2i in holed: gone[q] = true
				var levels := {}
				for step: int in [2, 4, 8]: levels[far.keys()[[2, 4, 8].find(step)]] = _coarse(N, step, gone)
				mine = _cells(pts, nrm, _coarse(N, 1, gone), levels)
				var edge := PackedInt32Array()
				for q: Vector2i in holed:
					if not holed[q]: continue
					var k := q.y * (N + 1) + q.x
					edge.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
				if edge:
					var cut := turf("ground_cut")
					Banks.tell(cut, Vector2(corner.x, corner.z) + Vector2.ONE * N * Course.CELL / 2, N * Course.CELL / 2)
					_cups.append(cut)
					var rim := put(_cells(pts, nrm, edge), cut, corner, false)
					rim.custom_aabb = AABB(Vector3(0, low - 1, 0), Vector3(N * Course.CELL, high - low + 2, N * Course.CELL))
			for h: Dictionary in Course.holes:
				var c := Vector2i(((h.pin - Vector2(Course.X0, Course.Z0)) / Course.CELL).round()) - Vector2i(1, 1) - Vector2i(i * N, j * N)
				if c.x < -1 or c.y < -1 or c.x >= N or c.y >= N: continue
				var out := PackedInt32Array()
				var cut := PackedInt32Array()
				for y in 2:
					for x in 2:
						var e := c + Vector2i(x, y)
						if e.x < 0 or e.y < 0 or e.x >= N or e.y >= N: continue
						var k := e.y * (N + 1) + e.x
						cut.append((e.y * N + e.x) * 6)
						out.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
				if cut.is_empty(): continue
				var rest: PackedInt32Array = mine.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				for k in cut:
					if holed: # they are not where they would be
						var first := pts.find(Vector3(k / 6 % N * Course.CELL, 0, k / 6 / N * Course.CELL))
						k = -1
						for t in range(0, rest.size(), 6): if rest[t] == first and rest[t + 1] == first + 1: k = t; break
						if k < 0: continue
					for t in 6: rest[k + t] = rest[k] # flattened to nothing
				mine = _cells(pts, nrm, rest)
				var cm := turf("ground_cup")
				cm.set_shader_parameter("pin", h.pin)
				_cups.append(cm)
				var near := put(_cells(pts, nrm, out), cm, Vector3(Course.X0 + i * N * Course.CELL, 0, Course.Z0 + j * N * Course.CELL), false)
				near.custom_aabb = AABB(Vector3(c.x * Course.CELL, Course.ground(h.pin.x, h.pin.y) - 1, c.y * Course.CELL), Vector3(4, 2, 4))
			var o := put(mine, ground_mat, Vector3(Course.X0 + i * N * Course.CELL, 0, Course.Z0 + j * N * Course.CELL))
			o.custom_aabb = AABB(Vector3(0, low - 1, 0), Vector3(N * Course.CELL, high - low + 2, N * Course.CELL))

## The same square in fewer, larger pieces, for when it is far away. Its rim keeps every point, so squares always meet without gaps.
## gone: cells that are left out. The pieces round them stay small.
func _coarse(n: int, step: int, gone := {}) -> PackedInt32Array:
	var out := PackedInt32Array()
	var fine := {}
	for q: Vector2i in gone: fine[q / step] = true
	for j in range(0, n, step):
		for i in range(0, n, step):
			var b := Vector2i(i, j) / step
			if fine.has(b):
				for y in step:
					for x in step:
						if gone.has(Vector2i(i + x, j + y)): continue
						var k := (j + y) * (n + 1) + i + x
						out.append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1])
				continue
			if step == 1:
				var k := j * (n + 1) + i
				out.append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1])
				continue
			var rim: Array[Vector2i] = []
			for q: Array in [[Vector2i(i, j), Vector2i(1, 0), j == 0 or fine.has(b + Vector2i(0, -1))], [Vector2i(i + step, j), Vector2i(0, 1), i + step == n or fine.has(b + Vector2i(1, 0))], [Vector2i(i + step, j + step), Vector2i(-1, 0), j + step == n or fine.has(b + Vector2i(0, 1))], [Vector2i(i, j + step), Vector2i(0, -1), i == 0 or fine.has(b + Vector2i(-1, 0))]]:
				for t in range(0, step, 1 if q[2] else step): rim.append(q[0] + q[1] * t)
			var at := func(p: Vector2i) -> int: return p.y * (n + 1) + p.x
			if rim.size() == 4: out.append_array([at.call(rim[0]), at.call(rim[1]), at.call(rim[3]), at.call(rim[1]), at.call(rim[2]), at.call(rim[3])])
			else:
				for t in rim.size(): out.append_array([at.call(Vector2i(i, j) + Vector2i.ONE * (step / 2)), at.call(rim[t]), at.call(rim[(t + 1) % rim.size()])])
	return out

## far: lighter versions, each with the size of the detail it leaves out.
func _cells(pts: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array, far := {}) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], far)
	return m

var ripples: NoiseTexture2D
func _lakes() -> void:
	var n := FastNoiseLite.new()
	n.frequency = .02
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256; t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 6
	t.generate_mipmaps = true
	t.noise = n
	ripples = t
	_rings.resize(RINGS)
	mirror = SubViewport.new()
	mirror.use_hdr_2d = true # plain light values, so the main picture does the colouring once
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror.gui_disable_input = true
	mirror.positional_shadow_atlas_size = 0
	add_child(mirror)
	_mirror_cam = Camera3D.new()
	_mirror_cam.cull_mask = 1 | MIRRORED
	var e: Environment = env.duplicate()
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1
	e.glow_enabled = false
	e.adjustment_enabled = false
	_mirror_cam.environment = e
	mirror.add_child(_mirror_cam)
	_lake = on_land("lake", {heights = _heights, field = _field, ripples = t, sun_dir = sun_dir, mirror = mirror.get_texture()})
	var disc := _disc()
	for l: Array in Course.lakes:
		var o := put(disc, _lake, Vector3(l[0], Course.WATER, l[1]), false)
		o.rotation.y = -l[4]
		o.scale = Vector3(l[2] * 1.46, 1, l[3] * 1.46)
		o.layers = 2 # not in its own reflection
	for p in Course.ponds:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		for a in Geometry2D.offset_polygon(p, 5): # a little under the banks
			for k in Geometry2D.triangulate_polygon(a): st.add_vertex(Vector3(a[k].x, 0, a[k].y))
		put(st.commit(), _lake, Vector3(0, Course.WATER, 0), false).layers = 2

## The fish under the surface: x, z, which way, and how long.
func lake_fish(f: PackedVector4Array) -> void:
	_lake.set_shader_parameter("fish", f)

## Rings on the water, from something that lands in it. size: a drop is .1, a well hit ball about 1.
func ring(at: Vector2, size: float) -> void:
	if size < .3 and _rings[_next_ring].w > .3: _next_ring = (_next_ring + 1) % RINGS # a drop must not wipe out the big ring
	_rings[_next_ring] = Vector4(at.x, at.y, 0, size)
	_next_ring = (_next_ring + 1) % RINGS

## Lets the rings spread. Now and then a fish or a fly makes one near you.
func water(dt: float, eye: Vector3) -> void:
	_fish -= dt
	if _fish < 0:
		_fish = randf_range(.5, 2.2)
		var a := randf() * TAU
		var p := Vector2(eye.x + cos(a) * randf_range(5, 45), eye.z + sin(a) * randf_range(5, 45))
		if Course.is_wet(p.x, p.y): ring(p, randf_range(.12, .28))
	for i in RINGS:
		if _rings[i].w == 0: continue
		_rings[i].z += dt
		if _rings[i].z > 3 + 5 * _rings[i].w: _rings[i] = Vector4.ZERO
	_lake.set_shader_parameter("rings", _rings)
	if banks: for m in banks.waters: m.set_shader_parameter("rings", _rings)

var _look := 0
var _wet := false
var _from := Vector3.INF
var _house_top := -1e9
## Whether some of a lake is in the picture and not behind a hill. Tried at points all over it.
func _lake_seen(l: Array, cam: Camera3D) -> bool:
	var mid := Vector3(l[0], Course.WATER, l[1])
	var r: float = maxf(l[2], l[3]) * 1.5
	var eye := cam.position
	var sides := cam.get_frustum()
	if eye.distance_to(mid) > r + 420 or not sides.all(func(p: Plane) -> bool: return p.distance_to(mid) < r): return false
	if eye.distance_to(mid) < r + 15: return true
	var along := Vector2(cos(l[4]), sin(l[4]))
	for ring: float in [0.0, .6, 1.15]:
		for i in (1 if ring == 0 else 10):
			var a := i * TAU / 10
			var p: Vector2 = Vector2(l[0], l[1]) + (along * cos(a) * l[2] + along.orthogonal() * sin(a) * l[3]) * ring
			if Course.ground(p.x, p.y) > Course.WATER + .2: continue
			if sides.any(func(q: Plane) -> bool: return q.distance_to(Vector3(p.x, Course.WATER, p.y)) > 4): continue # out of the picture
			var far := Vector2(eye.x, eye.z).distance_to(p)
			var steps := clampi(int(far / 5), 4, 60)
			var clear := true
			for k in range(1, steps):
				var t := float(k) / steps
				var x := lerpf(eye.x, p.x, t)
				var z := lerpf(eye.z, p.y, t)
				var y := lerpf(eye.y, Course.WATER, t)
				if Course.ground(x, z) > y + .4 or y < _house_top and Course.d_house(x, z) < -.3:
					clear = false
					break
			if clear: return true
	return false

## Takes the picture the lakes show: the same view, flipped to under the water. Only while a lake is in sight.
func _reflect(cam: Camera3D) -> void:
	_look -= 1
	if _look <= 0 or cam.position.distance_to(_from) > 3:
		_look = 8
		_from = cam.position
		_in_sight = Course.waters.filter(_lake_seen.bind(cam)) if mirrors > 0 and cam.position.y > Course.WATER else []
		_wet = not _in_sight.is_empty()
	var seen := _wet and mirrors > 0
	var was := mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	_lake.set_shader_parameter("mirrored", 1.0 if seen else 0.0) # a sliver that was missed shows the colours of the sky
	if not seen: return
	var full := Vector2(get_window().size)
	if not was: _crop = Rect2()
	_crop_to(_lake_rect(cam, full))
	var size := Vector2i((full * _crop.size * (.6 if mirrors > 1 else .45)).round())
	if mirror.size != size: mirror.size = size
	_lake.set_shader_parameter("crop", Vector4(_crop.position.x, _crop.position.y, _crop.size.x, _crop.size.y))
	var b := cam.global_basis
	var flip := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_mirror_cam.global_transform = Transform3D(Basis(flip.call(b.x), -flip.call(b.y), flip.call(b.z)), Vector3(cam.position.x, 2 * Course.WATER - cam.position.y, cam.position.z))
	# only the part of the picture that a lake can show
	const NEAR := .3
	var high := 2 * NEAR * tan(deg_to_rad(cam.fov) / 2)
	var mid := _crop.get_center() - Vector2(.5, .5)
	_mirror_cam.set_frustum(high * _crop.size.y, Vector2(mid.x * high * full.x / full.y, -mid.y * high), NEAR, cam.far)

var _in_sight := [] ## the lakes that are in sight
var _crop := Rect2(0, 0, 1, 1) ## which part of the picture in the lakes is drawn, from its top left
var _roomy := 0 ## for how many frames a smaller part would have done

## The part of the picture in the lakes that is needed for the ones in sight, with room for the ripples to push it about.
func _lake_rect(cam: Camera3D, full: Vector2) -> Rect2:
	const ALL := Rect2(0, 0, 1, 1)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var to := cam.global_transform.affine_inverse()
	var tall := tan(deg_to_rad(cam.fov) / 2)
	for l: Array in _in_sight:
		var turn := Vector2(cos(l[4]), sin(l[4]))
		var rim: Array[Vector3] = []
		for i in 24:
			var a := i * TAU / 24
			var p: Vector2 = Vector2(l[0], l[1]) + (turn * cos(a) * l[2] + turn.orthogonal() * sin(a) * l[3]) * 1.5
			rim.append(to * Vector3(p.x, Course.WATER, p.y))
		for i in 24:
			var q := rim[i]
			var r := rim[(i + 1) % 24]
			for v: Vector3 in [q] if q.z < -.5 else [] if r.z >= -.5 else [q.lerp(r, (-.5 - q.z) / (r.z - q.z))]: # what is beside or behind you ends where the picture does
				var u := Vector2(v.x * full.y / full.x, -v.y) / (-v.z * tall) * .5 + Vector2(.5, .5)
				lo = lo.min(u); hi = hi.max(u)
			if q.z < -.5 and r.z >= -.5:
				var v := q.lerp(r, (-.5 - q.z) / (r.z - q.z))
				var u := Vector2(v.x * full.y / full.x, -v.y) / (-v.z * tall) * .5 + Vector2(.5, .5)
				lo = lo.min(u); hi = hi.max(u)
	if lo.x > hi.x: return ALL
	var out := Rect2(lo.x, 1 - hi.y, hi.x - lo.x, hi.y - lo.y).intersection(ALL)
	out = out.grow_individual(.05, .09, .05, .09)
	var from := (out.position * 8).floor() / 8
	return Rect2(from, ((out.end * 8).ceil() / 8) - from).intersection(ALL)

## Takes more of the picture at once when it is needed, and less only after a while, since every new size costs a moment.
func _crop_to(want: Rect2) -> void:
	if not want.has_area(): want = Rect2(0, 0, 1, 1)
	if not _crop.encloses(want):
		_crop = want
		_roomy = 0
	elif _crop != want:
		_roomy += 1
		if _roomy > 90: _crop = want; _roomy = 0
	else: _roomy = 0

## A cup in the ground: a cut edge of soil, then the white liner.
func _cup(at: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := Course.ground(at.x, at.y)
	const N := 40
	var ring := func(i: int, k: int) -> Vector3:
		var a := i * TAU / N
		var p := Vector2(cos(a), sin(a)) * CUP
		return Vector3(p.x, [Course.ground(at.x + p.x, at.y + p.y) - g + .001, -.022, -.024, -DEEP][k], p.y) * (Vector3(.985, 1, .985) if k > 1 else Vector3.ONE)
	for q: Array in [[0, 1, Color("4b3524")], [1, 2, Color("cfcabd")], [2, 3, Color("d9d5ca")]]:
		for i in N:
			for v: Array in [[i, q[0]], [i + 1, q[0]], [i + 1, q[1]], [i, q[0]], [i + 1, q[1]], [i, q[1]]]:
				var p: Vector3 = ring.call(v[0], v[1])
				st.set_color(q[2] if v[1] < 3 else Color("7d7a70"))
				st.set_normal(Vector3(-p.x, .15, -p.z).normalized())
				st.add_vertex(p)
	for i in N:
		for p: Vector3 in [Vector3(0, -DEEP, 0), ring.call(i, 3), ring.call(i + 1, 3)]:
			st.set_color(Color("6a675e"))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var m := plain(Color.WHITE, .7)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var o := put(st.commit(), m, Vector3(at.x, g, at.y), false)
	o.visibility_range_end = 60

## Leaves on the wind, round wherever you are.
func _leaves() -> void:
	leaves = GPUParticles3D.new()
	leaves.amount = maxi(1, look.leaves)
	leaves.visible = look.leaves > 0
	leaves.lifetime = 9
	leaves.preprocess = 9
	leaves.local_coords = false
	leaves.visibility_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 50, 120))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(18, 4.5, 18)
	m.gravity = Vector3(0, -.55, 0)
	m.damping_min = .1
	m.damping_max = .3
	m.particle_flag_rotate_y = false
	m.scale_min = 1.0
	m.scale_max = 1.9
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.6
	m.turbulence_noise_scale = 3.5
	m.turbulence_influence_min = .06
	m.turbulence_influence_max = .16
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, .3, .6, 1])
	g.colors = PackedColorArray(look.falling)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	leaves.process_material = m
	# a leaf: pointed at both ends and folded along the middle
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side: Array[Vector2] = [Vector2(0, -.034), Vector2(.013, -.016), Vector2(.018, .002), Vector2(.012, .020), Vector2(0, .036)]
	for e: float in [-1, 1]:
		for i in 4:
			for p: Vector2 in [Vector2(0, side[i].y), side[i], side[i + 1], Vector2(0, side[i].y), side[i + 1], Vector2(0, side[i + 1].y)]:
				st.set_normal(Vector3(-e * .35, 1, 0).normalized())
				st.add_vertex(Vector3(p.x * e, p.x * .45, p.y))
	leaves.draw_pass_1 = st.commit()
	leaves.material_override = shader_mat("leaf")
	leaves.layers = 2
	add_child(leaves)

func _disc() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 64:
		for a: float in [-1.0, i / 64.0 * TAU, (i + 1) / 64.0 * TAU]:
			st.add_vertex(Vector3.ZERO if a < 0 else Vector3(cos(a), 0, sin(a)))
	return st.commit()

func _ridges() -> void:
	var mid := Vector2(Course.X0 + Course.X1, Course.Z0 + Course.Z1) / 2
	var more := maxf(1, Vector2(Course.X1, Course.Z1).distance_to(mid) / 780) # further off round a longer course
	for q: Array in [[930.0, 62.0, look.hills[0]], [1350.0, 135.0, look.hills[1]]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 161:
			var a := i / 160.0 * TAU
			var y: float = q[1] * (.55 + .25 * sin(a * 3 + q[0]) + .15 * sin(a * 7 + 1) + .06 * sin(a * 17))
			y *= look.get("high", 1.0) * more
			var x: float = mid.x + cos(a) * q[0] * more
			var z: float = mid.y + sin(a) * q[0] * more
			if Course.seas and Course.at_sea(Vector2(x, z)): y = -10 # only the open horizon
			st.add_vertex(Vector3(x, -20, z))
			st.add_vertex(Vector3(x, y, z))
		var m := plain(q[2])
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		put(st.commit(), m, Vector3.ZERO, false)

## Trees and bushes, in squares so that only the ones near your view are drawn.
var grown := {} ## the trees as they are drawn, for the woods of Far: for each its leaves and its wood, as mesh, material and colours

func _plants() -> void:
	const SQUARE := 160.0
	const ROUND_TOP := 240.0
	const ROUND_SHADE := 130.0
	var tops: Array = [Far._canopy(0, 1, 7, 3), Far._canopy(1, 1, 7, 3)] if look.get("jungle", 0.0) else []
	var canopy: Array = [on_land("canopy_near", {leaves = tex("leaf_oak")}), on_land("canopy", {})] if tops else []
	for name: String in Course.plants:
		var d: Dictionary = Course.plants[name]
		var kind := name.get_slice("_", 0)
		if d.has("s"):
			_sprigs(name, d.s)
			continue
		var squares := {}
		for i in d.m.size() / 16:
			squares.get_or_add(Vector2i(floori(d.m[i * 16 + 12] / SQUARE), floori(d.m[i * 16 + 14] / SQUARE)), []).append(i)
		for part: String in ["leaf", "wood"]:
			var changes: bool = kind in ["oak", "birch", "gorse"] # sheds its leaves
			var bare: bool = changes and look.bare
			if not ResourceLoader.exists("res://assets/meshes/%s_%s.res" % [name, part]): continue # a cactus is all of a piece
			var mat := shader_mat("bark", {tex = tex("bark_" + {fern = "palm", cherry = "oak", kuro = "pine", acacia = "oak", fever = "birch"}.get(kind, kind))}) if not kind in ["saguaro", "pear"] else on_land("cactus")
			if part == "leaf":
				if bare: mat = shader_mat("twigs", {tex = tex("twigs"), frost = look.frost})
				else: mat = shader_mat("leaves", {tex = tex("leaf_" + {fern = "palm", kuro = "pine", fever = "acacia"}.get(kind, kind)), sun_dir = sun_dir, turned = 1.0 if changes and (look.autumn > 0 or look.has("polar")) else 0.0, bloom = look.get("bloom", 1.0) if kind in look.get("blooms", []) else 0.0, frost = look.frost, edge = {cherry = .30, kuro = .30, acacia = .14, fever = .25}.get(kind, 0.0)})
			var mesh: ArrayMesh = load("res://assets/meshes/%s_%s.res" % ["bare_" + name if bare and kind != "gorse" else name, part])
			if part == "wood": mesh = _plain_far(mesh)
			elif kind == "palm" and look.get("jungle", 0.0): mesh = _fewer(mesh)
			elif not kind in ["palm", "fern"]: mesh = _sparse(mesh, 2.4 if kind == "spruce" else .5 if look.get("jungle", 0.0) else 1.0)
			if kind in ["spruce", "oak", "birch"]: grown.get_or_add(name, []).append([mesh, mat, d.c if part == "leaf" else []])
			for sq: Vector2i in squares:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = part == "leaf"
				mm.mesh = mesh
				mm.instance_count = squares[sq].size()
				for n in mm.instance_count:
					var i: int = squares[sq][n]
					var m: Array = d.m.slice(i * 16, i * 16 + 16)
					mm.set_instance_transform(n, Transform3D(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10]), Vector3(m[12], m[13], m[14])))
					if part == "leaf": mm.set_instance_color(n, Color(d.c[i * 3], d.c[i * 3 + 1], d.c[i * 3 + 2]))
				var o := MultiMeshInstance3D.new()
				o.multimesh = mm
				o.material_override = mat
				if kind in ["gorse", "pear"]: o.visibility_range_end = 420
				if kind == "fern":
					o.visibility_range_end = 150
					o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if look.get("jungle", 0.0):
					if kind == "gorse": o.visibility_range_end = 300
					if kind == "oak": # further off a tree is one round top, like those of the jungle behind it
						var stand := range(mm.instance_count).map(func(n: int) -> Transform3D: return mm.get_instance_transform(n))
						var room := Far.spread(stand)
						o.visibility_range_end = ROUND_TOP + room
						if part == "leaf":
							var top := MultiMesh.new()
							top.transform_format = MultiMesh.TRANSFORM_3D
							top.mesh = tops[int(name.right(1)) % 2]
							top.instance_count = mm.instance_count
							for n in mm.instance_count: top.set_instance_transform(n, mm.get_instance_transform(n).scaled_local(Vector3(.82, .84, .82)))
							o.visibility_range_end = ROUND_SHADE # near by it throws a shadow of leaves, and beyond that a round one, which costs far less
							var bright: MultiMeshInstance3D = o.duplicate()
							bright.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							bright.visibility_range_begin = ROUND_SHADE
							bright.visibility_range_end = ROUND_TOP + room
							bright.set_instance_shader_parameter("gone", ROUND_TOP)
							add_child(bright)
							var shade := MultiMeshInstance3D.new()
							shade.multimesh = top
							shade.material_override = canopy[1]
							shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
							shade.visibility_range_begin = ROUND_SHADE
							shade.visibility_range_end = 360
							add_child(shade)
							for plain_ in 2:
								var far := MultiMeshInstance3D.new()
								far.multimesh = top
								far.material_override = canopy[plain_]
								far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
								Far.only(far, stand, [ROUND_TOP, 480.0][plain_], [480.0, 0.0][plain_])
								add_child(far)
				add_child(o)

## Small plants made in Blender: only drawn near by, where the colour of the ground does not do for them, and without shadows.
func _sprigs(name: String, all: Array) -> void: # x, z, how far it is turned, its size
	const SQUARE := 48.0
	var mesh: ArrayMesh = load("res://assets/meshes/%s_leaf.res" % name)
	var till: float = Course.SPRIGS[name.get_slice("_", 0)]
	var solid := name.begins_with("mound")
	var mat := on_land("sprig", {till = till}) if not solid else shader_mat("model", {brick = 0.0})
	var squares := {}
	for i in all.size() / 4: squares.get_or_add(Vector2i(floori(all[i * 4] / SQUARE), floori(all[i * 4 + 1] / SQUARE)), []).append(i * 4)
	for sq: Vector2i in squares:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = squares[sq].size()
		var mid := Vector3((sq.x + .5) * SQUARE, 0, (sq.y + .5) * SQUARE)
		mid.y = Course.ground(mid.x, mid.z)
		for n in mm.instance_count:
			var i: int = squares[sq][n]
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, all[i + 2]).scaled(Vector3.ONE * float(all[i + 3])), Vector3(all[i], Course.ground(all[i], all[i + 1]) - .03, all[i + 1]) - mid))
		var o := MultiMeshInstance3D.new()
		o.multimesh = mm
		o.material_override = mat
		o.position = mid
		if not solid: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visibility_range_end = till + SQUARE * .75
		add_child(o)

## Buildings and the like made in Blender (Course.pieces), and a mountain across the sea: x, z and how high.
func _models() -> void:
	var built := shader_mat("model", {boards = look.get("boards", 0.0)})
	var grown_ := shader_mat("model", {brick = 0.0})
	for q: Array in Course.pieces():
		var o := put(load("res://assets/meshes/%s.res" % q[0]), built if not q[0].begins_with("baobab") else grown_, Vector3(q[1], Course.stands(q), q[2]), true)
		o.rotation.y = q[3]
		o.scale = Vector3.ONE * float(q[5])
		if q[0] == "lantern": o.visibility_range_end = 260
	if Course.about.has("volcano"):
		var v: Array = Course.about.volcano
		put(load("res://assets/meshes/volcano.res"), shader_mat("volcano", {haze = look.sky.low, sun_dir = sun_dir}), Vector3(v[0], Course.WATER - .12 * v[2], v[1]), false).scale = Vector3.ONE * float(v[2])

## The same leaves, with fewer and larger squares of them for trees further off: half at 70 m, a quarter at 150 m, an eighth at 300 m.
## later: how many times further off for a tree whose outline is made by a few of them.
## They cover about as much, so from there the tree looks the same.
static func _sparse(mesh: ArrayMesh, later := 1.0) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var full: int = a[Mesh.ARRAY_VERTEX].size()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var lods := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for q: Array in [[2, 70.0], [4, 150.0], [8, 300.0]]:
		var few := PackedInt32Array()
		for n in full / 4 / int(q[0]): # each square is four corners. One stays of every few that follow each other, so no part of the tree goes bare
			var c := n * int(q[0]) + rng.randi_range(0, q[0] - 1)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var at := v.size()
			var mid := (v[c * 4] + v[c * 4 + 1] + v[c * 4 + 2] + v[c * 4 + 3]) / 4
			for i in 4: v.append(mid + (v[c * 4 + i] - mid) * sqrt(q[0]))
			a[Mesh.ARRAY_VERTEX] = v
			for k: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if a[k] == null: continue
				var each: int = a[k].size() / at
				a[k].append_array(a[k].slice(c * 4 * each, (c * 4 + 4) * each))
			for i in 6: few.append(at + idx[c * 6 + i] - c * 4)
		lods[q[1] * later / LOOKS_SAME] = few
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return out

const LOOKS_SAME := 900.0 ## the engine takes a simpler shape once its error is under a pixel, which for an error of e metres is about this many times e away

## Palms with straighter fronds further off, then every other frond, and then every third.
static func _fewer(mesh: ArrayMesh) -> ArrayMesh:
	const FROND := 6 * 2 * 6
	var a := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var lods := {}
	for q: Array in [[1, 2, 45.0], [2, 3, 110.0], [3, 3, 190.0]]: # one frond in so many, so many of its joints made one, from how far
		var few := PackedInt32Array()
		for f in range(0, idx.size() / FROND, q[0]):
			for j in range(0, 6, q[1]):
				for side in 2:
					var a0 := f * FROND + (j * 2 + side) * 6
					var a1: int = a0 + (q[1] - 1) * 12
					few.append_array([idx[a0], idx[a1 + 1], idx[a1 + 2], idx[a0], idx[a1 + 2], idx[a0 + 5]])
		lods[q[2] / LOOKS_SAME] = few
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return out

## Trunks and branches with fewer sides, further off. The engine is careful with thin things, so they may be three times nearer than it says.
static func _plain_far(mesh: ArrayMesh) -> ArrayMesh:
	var m := ImporterMesh.new()
	var a := mesh.surface_get_arrays(0)
	m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	m.generate_lods(60, 25, [])
	var lods := {}
	for i in m.get_surface_lod_count(0): lods[m.get_surface_lod_size(0, i) / 3] = m.get_surface_lod_indices(0, i)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	return out

func _grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# size of the patch round the camera, clumps, blades in a clump, joints, width, spread
	for q: Array in [[15.0, 26000, 7, 3, .0042, .075], [56.0, 26000, 7, 2, .013, .2], [210.0, 24000, 6, 1, .05, .55]]:
		var pts := PackedVector3Array()
		var bl := PackedFloat32Array()
		var idx := PackedInt32Array()
		var seg: int = q[3]
		for b: int in q[2]:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * float(q[5])
			var face := floorf(rng.randf() * 62.8)
			var n := pts.size()
			for i in seg + 1:
				var h := float(i) / seg
				for sd: int in ([-1, 1] if i < seg else [0]):
					pts.append(Vector3(0, h, 0))
					bl.append_array([cos(a) * r, sin(a) * r, sd * (1 - h * h * .75), h * .999 + face])
			for i in seg - 1:
				var k := n + i * 2
				idx.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
			idx.append_array([n + seg * 2 - 2, n + seg * 2 - 1, n + seg * 2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_CUSTOM0] = bl
		arr[Mesh.ARRAY_INDEX] = idx
		var nr := PackedVector3Array()
		nr.resize(pts.size())
		nr.fill(Vector3.UP)
		arr[Mesh.ARRAY_NORMAL] = nr
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = q[1]
		var buf := PackedFloat32Array()
		buf.resize(int(q[1]) * 16)
		for i: int in q[1]:
			var k := i * 16
			buf[k] = 1
			buf[k + 5] = 1
			buf[k + 10] = 1
			for e in 4: buf[k + 12 + e] = rng.randf()
		mm.buffer = buf
		var o := MultiMeshInstance3D.new()
		o.multimesh = mm
		o.custom_aabb = AABB(Vector3(Course.X0, -100, Course.Z0), Vector3(Course.X1 - Course.X0, 400, Course.Z1 - Course.Z0)) # all the land: outside of it there would be no grass whenever this box is out of the picture
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.layers = GRASS
		var mat := on_land("grass", {heights = _heights, field = _field, size = q[0], wide = q[4], kind = grass.size(), sun_dir = sun_dir, dvt = divots})
		var over := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])
		for i in mini(2, Course.links.size()):
			var l: Dictionary = Course.links[i]
			over[i] = Vector4(l.a.x, l.a.y, l.b.x, l.b.y)
			mat.set_shader_parameter("deck_half", l.half + 1.2)
		mat.set_shader_parameter("decks", over)
		o.material_override = mat
		add_child(o)
		grass.append({mat = mat, size = q[0], node = o})

func _flags() -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = .012
	pole.bottom_radius = .014
	tall = 1.5 if Course.mats else 1.0 # to be seen from the mats
	pole.height = 2.3 * tall
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(.62, .4) * tall
	cloth.center_offset = Vector3(.31 * tall, 0, 0)
	cloth.subdivide_width = 14
	var s := SphereMesh.new()
	s.radius = .085
	s.height = .17
	var post := BoxMesh.new()
	post.size = Vector3(.09, 1.0, .09)
	var board := BoxMesh.new()
	board.size = Vector3(.86, .56, .05)
	var white := plain(Color("f1ede2"))
	var red := shader_mat("flag", {cloth = look.flag} if look.has("flag") else {})
	var knob := plain(Color("eee9dc"))
	var wood := plain(Color("5a4432"))
	var green := plain(Color("26382c"), .7)
	for h: Dictionary in Course.holes:
		var y := Course.ground(h.pin.x, h.pin.y)
		_cup(h.pin)
		poles.append(put(pole, white, Vector3(h.pin.x, y + 1.15 * tall - DEEP, h.pin.y)))
		flags.append(put(cloth, red, Vector3(h.pin.x, y + 2.08 * tall - DEEP, h.pin.y)))
		if Course.mats: continue
		var across := Vector2(-h.dz, h.dx)
		var on := Vector2(h.dx, h.dz)
		for x: float in [-3.0, 3.0]:
			var p: Vector2 = Vector2(h.tx, h.tz) + across * x + on * .6
			put(s, knob, Vector3(p.x, Course.ground(p.x, p.y) + .07, p.y))
		# the sign beside the tee, facing you as you come up from behind
		var at: Vector2 = Vector2(h.tx, h.tz) + across * (-h.side * 5.6) + on * 1.5
		var g := Course.ground(at.x, at.y)
		var turn := atan2(-h.dx, -h.dz)
		put(post, wood, Vector3(at.x, g + .425, at.y)).rotation.y = turn # up to the board and no further, or it covers the writing
		put(board, green, Vector3(at.x, g + 1.2, at.y)).rotation.y = turn
		for side: float in [1, -1]:
			for t: Array in [[str(h.n), 96, .06], ["Par %d   %d yd" % [h.par, Course.yards(h.n - 1)], 30, -.17]]:
				var l := Label3D.new()
				l.text = t[0]
				l.font = Hud.font(600)
				l.font_size = t[1]
				l.pixel_size = .0036
				l.outline_size = 0
				l.modulate = Color("f4f1e8")
				l.double_sided = false
				l.visibility_range_end = 90
				l.rotation.y = turn + (PI if side < 0 else 0.0)
				l.position = Vector3(at.x, g + 1.2 + t[2], at.y) + l.basis.z * .03
				add_child(l)

func _box(size: Vector3, at: Vector3, mat: Material, to: Node3D) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var o := MeshInstance3D.new()
	o.mesh = b
	o.material_override = mat
	o.position = at
	to.add_child(o)
	return o

## The clubhouse, between the first tee and the last green.
func _house() -> void:
	var h: Array = Course.house
	var root := Node3D.new()
	var floor_y := -1e9
	for x: float in [-1, 1]:
		for z: float in [-1, 1]: floor_y = maxf(floor_y, Course.ground(h[0] + x * h[2], h[1] + z * h[3]))
	root.position = Vector3(h[0], floor_y + .1, h[1])
	_house_top = floor_y + 3.1
	root.rotation.y = h[4]
	add_child(root)
	var wall := plain(look.get("wall", Color("d9cfb8")))
	var stone := plain(Color("8d8577"))
	var dark := plain(Color("1c2427"), .12, .3)
	var trim := plain(Color("f1ece0"))
	var w: float = h[2]
	var d: float = h[3]
	_box(Vector3(w * 2 + .6, 5, d * 2 + .6), Vector3(0, -2.5, 0), stone, root)
	_box(Vector3(w * 2, 3.2, d * 2), Vector3(0, 1.6, 0), wall, root)
	for side: float in [-1, 1]:
		for i in 7:
			var x := (i - 3) * 3.5
			_box(Vector3(1.9, 1.7, .08), Vector3(x, 1.75, side * (d + .02)), trim, root)
			_box(Vector3(1.66, 1.46, .1), Vector3(x, 1.75, side * (d + .04)), dark, root)
			_box(Vector3(.06, 1.5, .12), Vector3(x, 1.75, side * (d + .05)), trim, root)
	for i in 8: _box(Vector3(.16, 2.9, .16), Vector3((i - 3.5) * 3.6, 1.45, -d - 2.6), trim, root) # a veranda looking up the first
	_box(Vector3(w * 2, .16, 3), Vector3(0, 2.95, -d - 1.4), trim, root)
	_box(Vector3(w * 2 + .6, .5, 3.2), Vector3(0, -.2, -d - 1.5), stone, root)
	# a hipped roof
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-w - .7, 3.15, -d - .7)
	var b := Vector3(w + .7, 3.15, -d - .7)
	var c := Vector3(w + .7, 3.15, d + .7)
	var e := Vector3(-w - .7, 3.15, d + .7)
	var p := Vector3(-w + d * .8, 6.4, 0)
	var q := Vector3(w - d * .8, 6.4, 0)
	for t: Vector3 in [a, b, q, a, q, p, c, e, p, c, p, q, b, c, q, e, a, p]: st.add_vertex(t)
	st.generate_normals()
	var roof := MeshInstance3D.new()
	roof.mesh = st.commit()
	var tiles := plain(look.get("roof", Color("5d3b31")))
	tiles.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = tiles
	root.add_child(roof)
	_box(Vector3(1, 2.4, .9), Vector3(4, 6.1, 1.2), stone, root)

## What holds up the islands and the ways over the water.
## A long timber bridge on stone piers: planks, and a rail of logs on either side, with braces.
func _span(q: Dictionary) -> void:
	var wood := SurfaceTool.new()
	var stone := SurfaceTool.new()
	for st: SurfaceTool in [wood, stone]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	var bar := func(st: SurfaceTool, a: Vector3, b: Vector3, wide: float, high: float) -> void: # a beam from here to there
		st.append_from(box, 0, Transform3D(Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < .95 else Vector3(q.dir.x, 0, q.dir.y)) * Basis.from_scale(Vector3(wide, high, a.distance_to(b))), (a + b) / 2))
	var side_: Vector2 = q.dir.orthogonal()
	var at := func(t: float, off: float, up: float) -> Vector3:
		var p: Vector2 = q.a + q.dir * q.long * t + side_ * off
		return Vector3(p.x, Course.over(q, t) + up, p.y)
	var w: float = q.wide + .15
	var n := int(q.long / .32)
	for i in n: # planks
		var t := (i + .5) / n
		wood.append_from(box, 0, Transform3D(Basis.looking_at(Vector3(q.dir.x, 0, q.dir.y)) * Basis.from_scale(Vector3(w * 2, .08, .29)), at.call(t, 0.0, -.04)))
	var bays_ := int(q.long / 3.0)
	for s: float in [-1, 1]:
		for i in bays_:
			var a := i / float(bays_)
			var b := (i + 1) / float(bays_)
			bar.call(wood, at.call(a, s * w, -.38), at.call(b, s * w, -.38), .34, .55)
			bar.call(wood, at.call(a, s * w, 1.02), at.call(b, s * w, 1.02), .17, .17)
			bar.call(wood, at.call(a, s * w, .52), at.call(b, s * w, .52), .10, .12)
			bar.call(wood, at.call(a, s * w, .0), at.call(b, s * w, .98), .08, .11)
		for i in bays_ + 1: bar.call(wood, at.call(i / float(bays_), s * w, -.6), at.call(i / float(bays_), s * w, 1.2), .2, .2)
	for t: float in [0.0, .33, .67, 1.0]:
		var top: Vector3 = at.call(t, 0.0, -.6)
		var foot := minf(Course.WATER - 4, top.y - 3)
		stone.append_from(box, 0, Transform3D(Basis.looking_at(Vector3(q.dir.x, 0, q.dir.y)) * Basis.from_scale(Vector3(w * 2 + .7, top.y - foot, 1.5)), Vector3(top.x, (top.y + foot) / 2, top.z)))
	for e in 2: # a short slope up to each end that stands clear of the ground
		if not q.ramps[e]: continue
		var end: Vector3 = at.call(float(e), 0.0, -.12)
		var out: Vector2 = ([q.a, q.b][e] as Vector2) + q.dir * (q.ramps[e] if e else -q.ramps[e])
		bar.call(wood, end, Vector3(out.x, Course.ground(out.x, out.y) - .12, out.y), w * 2, .24)
	put(wood.commit(), plain(Color("5d4a37")))
	put(stone.commit(), on_land("rock", {stones = tex("gravel"), lift = 1.0}))

func _bridges() -> void:
	var stone := plain(Color("9a9384"))
	var timber := plain(Color("6b543c"))
	var dark := plain(Color("14130f"))
	for q: Dictionary in Course.links:
		if q.get("span"):
			_span(q)
			continue
		if q.get("hump"):
			banks.bridge(q)
			continue
		var a := Vector3(q.a.x, q.ya, q.a.y)
		var b := Vector3(q.b.x, q.yb, q.b.y)
		var root := Node3D.new()
		add_child(root)
		root.look_at_from_position((a + b) / 2, b, Vector3.UP)
		var long := a.distance_to(b)
		# the deck lies a little above the ground under it, and its walls hide where that falls away
		if q.stone: _box(Vector3(q.half * 2 + 2.2, .3, long), Vector3(0, -.10, 0), plain(Color("b3a88f")), root)
		else:
			for i in int(long / .3): _box(Vector3(q.half * 2 + 2.2, .08, .27), Vector3(0, .05, (i + .5) * .3 - long / 2), timber if i % 3 else plain(Color("7b6349")), root)
		for side: float in [-1, 1]:
			var high := .55 if q.stone else .12
			_box(Vector3(.42 if q.stone else .16, 7 + high, long), Vector3(side * (q.half + (1.2 if q.stone else 1.1)), high - (7 + high) / 2, 0), stone if q.stone else timber, root)
			if q.stone: _box(Vector3(.56, .12, long + .2), Vector3(side * (q.half + 1.2), high + .05, 0), plain(Color("b1aa9a")), root)
			if q.stone: # a broader foot, which also covers the corners of the land that stick out under the deck
				var foot := (a.y + b.y) / 2 - Course.WATER
				for step: Array in [[1.15, 1.5], [.62, 2.4]]:
					_box(Vector3(step[0], 5, long), Vector3(side * (q.half + 1.2 + step[0] / 2), step[1] - foot - 2.5, 0), stone, root)
					_box(Vector3(step[0] + .08, .14, long), Vector3(side * (q.half + 1.2 + step[0] / 2), step[1] - foot, 0), plain(Color("b1aa9a")), root)
		for e in 2: # a short slope up to each end that stands clear of the ground
			if not q.ramps[e]: continue
			var end := [a, b][e] as Vector3 + Vector3(0, q.top, 0)
			var out: Vector2 = ([q.a, q.b][e] as Vector2) + q.dir * (q.ramps[e] if e else -q.ramps[e])
			var foot := Vector3(out.x, Course.ground(out.x, out.y), out.y)
			var slab := Node3D.new()
			add_child(slab)
			slab.look_at_from_position((end + foot) / 2, foot, Vector3.UP)
			_box(Vector3(q.half * 2 + 2.2, .5, end.distance_to(foot) + .04), Vector3(0, -.25, 0), plain(Color("b3a88f")) if q.stone else timber, slab)
		if q.stone: # the arch, where the water is
			var at: Vector2 = q.a
			for i in 41:
				var p: Vector2 = q.a.lerp(q.b, i / 40.0)
				if Course.d_lake(p.x, p.y) < Course.d_lake(at.x, at.y): at = p
			var arch := CylinderMesh.new()
			arch.top_radius = 2.7
			arch.bottom_radius = 2.7
			arch.height = q.half * 2 + 4.76
			arch.radial_segments = 40
			var o := MeshInstance3D.new()
			o.mesh = arch
			o.material_override = dark
			add_child(o)
			o.global_transform = Transform3D(Basis(Vector3(0, 0, 1).rotated(Vector3.UP, root.rotation.y), root.global_basis.x, Vector3.DOWN), Vector3(at.x, Course.WATER - .5, at.y))
	for h: Dictionary in Course.holes:
		if not h.has("island"): continue
		# a wall of planks round the island
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r: float = h.island + 1.55
		const N := 420
		for i in N:
			var tone := Color("5a4a38").lerp(Color("74624a"), fposmod(sin(i * 12.98) * 437.5, 1))
			for w: Array in [[0.0, .13], [.13, 1.0]]: # a dark joint, then the plank
				var c: Array[Vector3] = []
				for t: float in [w[0], w[1]]:
					var e: float = (i + t) * TAU / N
					c.append(Vector3(cos(e) * r, 0, sin(e) * r))
				st.set_color(tone if w[1] == 1 else tone * .35)
				var up := Vector3(0, Course.ISLE + .10 + .05 * sin(i * 7.7), 0)
				var low := Vector3(0, -3.0, 0)
				st.set_normal((c[0] + c[1]).normalized())
				for p: Vector3 in [c[0] + low, c[1] + low, c[1] + up, c[0] + low, c[1] + up, c[0] + up]: st.add_vertex(p)
				st.set_normal(Vector3.UP) # its top, broad enough to cover where the ground falls away
				var inner: Array = c.map(func(p: Vector3) -> Vector3: return p * ((r - 1.2) / r))
				for p: Vector3 in [c[0] + up, c[1] + up, inner[1] + up, c[0] + up, inner[1] + up, inner[0] + up]: st.add_vertex(p)
		var m := plain(Color.WHITE)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		put(st.commit(), m, Vector3(h.gx, 0, h.gz))

## The flagstick shivers when a ball hits it. going: the way the ball went.
func shake(hole: int, going: Vector2, speed: float) -> void:
	var foot := Vector3(Course.holes[hole].pin.x, Course.ground(Course.holes[hole].pin.x, Course.holes[hole].pin.y) - DEEP, Course.holes[hole].pin.y)
	var axis := Vector3(going.y, 0, -going.x).normalized()
	var hard := clampf(speed * .008, .006, .07)
	if _shiver: _shiver.kill()
	_shiver = create_tween()
	_shiver.tween_method(func(t: float) -> void:
		var b := Basis(axis, hard * exp(-3.5 * t) * sin(t * 34) if t < 1.6 else 0.0)
		poles[hole].transform = Transform3D(b, foot + b * Vector3(0, 1.15 * tall, 0))
		flags[hole].position = foot + b * Vector3(0, 2.08 * tall, 0), 0.0, 1.6, 1.6)
var _shiver: Tween

func set_wind(w: Vector2) -> void:
	for f in flags: f.rotation.y = -atan2(w.y, w.x)
	for f in flags: (f.material_override as ShaderMaterial).set_shader_parameter("blow", w.length())
	for g in grass:
		g.mat.set_shader_parameter("wind", w.limit_length(6) * .22) # any harder and the blades lie flat
	_breeze = w
	for m in _shape: m.set_shader_parameter("drift", w * 1.6)
	_lake.set_shader_parameter("blow", w.length())
	var p: ParticleProcessMaterial = leaves.process_material
	p.direction = Vector3(w.x, .05, w.y).normalized()
	p.spread = 14
	p.initial_velocity_min = w.length() * .55
	p.initial_velocity_max = w.length() * 1.25
	leaves.amount_ratio = clampf(w.length() / 4.5, .15, 1)

## Called every frame: keeps the grass round the camera, a little ahead of where you look.
func follow(cam: Camera3D, ball: Vector3, contour: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	RenderingServer.global_shader_parameter_set("passed", now)
	# added up bit by bit, so that the shade changes course with a new wind instead of jumping to another place
	_shade += _breeze * 1.6 * minf(now - _seen, .25)
	_seen = now
	RenderingServer.global_shader_parameter_set("clouded", _shade)
	var d := -cam.global_basis.z
	for g in grass:
		g.mat.set_shader_parameter("mid", Vector2(cam.position.x + d.x * g.size * .3, cam.position.z + d.z * g.size * .3))
		g.mat.set_shader_parameter("ball", ball)
	for m: ShaderMaterial in [ground_mat] + _cups: m.set_shader_parameter("contour", contour)
	# they start upwind, so they blow past you
	cam.far = maxf(2500 if not Course.relief else 9000, 2 * Vector2(Course.X1 - Course.X0, Course.Z1 - Course.Z0).length())
	leaves.position = Vector3(cam.position.x, Course.ground(cam.position.x, cam.position.z) + 6.5, cam.position.z) - Vector3(_breeze.x, 0, _breeze.y) * 3 + Vector3(d.x, 0, d.z) * 11
	_reflect(cam)

## Evenly soft. Softer the further they fall would take three times the work.
func shadows(on: bool) -> void:
	sun.shadow_enabled = on
	Shade.on = on
	_mirror_sun.shadow_enabled = on

## Where the net over a green goes: a point it passes through, and which way. Tells whether it lies there; it only moves when it may.
func lay_net(at: Vector2, way: Vector2, may: bool) -> bool:
	if _net == [at, way]: return true
	if not may: return false
	_net = [at, way]
	for m: ShaderMaterial in [ground_mat] + _cups: m.set_shader_parameter("lines", Vector4(at.x, at.y, way.x, way.y))
	return true
var _net := []

func scar(x: float, z: float, dir: float, length: float) -> void:
	divots[next_divot] = Vector4(x, z, dir, length)
	next_divot = (next_divot + 1) % 12
	_show_divots()

func clear_scars() -> void:
	divots.fill(Vector4.ZERO)
	next_divot = 0
	_show_divots()

func _show_divots() -> void:
	for m: ShaderMaterial in [ground_mat] + _cups: m.set_shader_parameter("dvt", divots)
	for g in grass:
		g.mat.set_shader_parameter("dvt", divots)
