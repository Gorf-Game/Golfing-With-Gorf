class_name World extends Node3D
## Everything you see on the course that is not the player: ground, lake, trees, grass, sky, flag.

const SUN := Vector3(-.78, .3, -.5)
var ground_mat: ShaderMaterial
var grass: Array[Dictionary] = []
var env: Environment
var sun: DirectionalLight3D
var pin_y := 0.0
var flag: MeshInstance3D
var divots := PackedVector4Array()
var next_divot := 0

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

func _ready() -> void:
	divots.resize(12)
	pin_y = Course.ground(Course.PIN.x, Course.PIN.y)
	_light()
	_ground()
	_ridges()
	put(_disc(), shader_mat("lake"), Vector3(66, Course.WATER, -205), false).scale = Vector3(42, 1, 85)
	_plants()
	_grass()
	_flag()

func _light() -> void:
	var dir := SUN.normalized()
	sun = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-dir)
	sun.light_color = Color(1.0, .80, .56)
	sun.light_energy = 1.55
	sun.light_angular_distance = .5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260
	sun.directional_shadow_split_1 = .035
	sun.directional_shadow_split_2 = .12
	sun.directional_shadow_split_3 = .38
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .03
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	env = Environment.new()
	var sky := Sky.new()
	sky.sky_material = shader_mat("sky", {sun_dir = dir})
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.tonemap_exposure = .92
	env.fog_enabled = true
	env.fog_light_color = Color(.70, .64, .52).linear_to_srgb()
	env.fog_density = .0017
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = .35
	env.fog_sun_scatter = .12
	env.ssao_enabled = true
	env.ssao_radius = .8
	env.ssao_intensity = 1.6
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_out = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = .98
	env.glow_enabled = true
	env.glow_intensity = .35
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _ground() -> void:
	var w := Course.NX + 1
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	pts.resize(w * (Course.NZ + 1))
	nrm.resize(pts.size())
	for j in Course.NZ + 1:
		for i in w:
			var k := j * w + i
			pts[k] = Vector3(Course.X0 + i * Course.CELL, Course.grid[k], Course.Z0 + j * Course.CELL)
			var l := Course.grid[k - 1 if i > 0 else k]
			var r := Course.grid[k + 1 if i < Course.NX else k]
			var u := Course.grid[k - w if j > 0 else k]
			var d := Course.grid[k + w if j < Course.NZ else k]
			nrm[k] = Vector3((l - r) / (2 * Course.CELL), 1, (u - d) / (2 * Course.CELL)).normalized()
	idx.resize(Course.NX * Course.NZ * 6)
	var n := 0
	for j in Course.NZ:
		for i in Course.NX:
			var k := j * w + i
			for v: int in [k, k + 1, k + w, k + 1, k + w + 1, k + w]:
				idx[n] = v
				n += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ground_mat = shader_mat("ground", {mown = tex("turf_mown"), long_t = tex("turf_long"), sun_dir = SUN.normalized(), dvt = divots})
	put(m, ground_mat)

func _disc() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 64:
		for a: float in [-1.0, i / 64.0 * TAU, (i + 1) / 64.0 * TAU]:
			st.add_vertex(Vector3.ZERO if a < 0 else Vector3(cos(a), 0, sin(a)))
	return st.commit()

func _ridges() -> void:
	for q: Array in [[430.0, 34.0, Color("8f9a88")], [640.0, 74.0, Color("a9aea0")]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 161:
			var a := i / 160.0 * TAU
			var y: float = q[1] * (.55 + .25 * sin(a * 3 + q[0]) + .15 * sin(a * 7 + 1) + .06 * sin(a * 17))
			var x: float = 20 + cos(a) * q[0]
			var z: float = -200 + sin(a) * q[0]
			st.add_vertex(Vector3(x, -20, z))
			st.add_vertex(Vector3(x, y, z))
		var m := plain(q[2])
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		put(st.commit(), m, Vector3.ZERO, false)

func _plants() -> void:
	for name: String in Course.plants:
		var d: Dictionary = Course.plants[name]
		var kind := name.get_slice("_", 0)
		var n: int = d.m.size() / 16
		for part: String in ["leaf", "wood"]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = part == "leaf"
			mm.mesh = load("res://assets/meshes/%s_%s.res" % [name, part])
			mm.instance_count = n
			for i in n:
				var m: Array = d.m.slice(i * 16, i * 16 + 16)
				mm.set_instance_transform(i, Transform3D(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10]), Vector3(m[12], m[13], m[14])))
				if part == "leaf":
					mm.set_instance_color(i, Color(d.c[i * 3], d.c[i * 3 + 1], d.c[i * 3 + 2]))
			var o := MultiMeshInstance3D.new()
			o.multimesh = mm
			o.material_override = shader_mat("leaves", {tex = tex("leaf_" + kind), sun_dir = SUN.normalized()}) if part == "leaf" else shader_mat("bark", {tex = tex("bark_" + kind)})
			add_child(o)

func _grass() -> void:
	var w := Course.NX + 1
	var f := PackedFloat32Array()
	f.resize(w * (Course.NZ + 1) * 4)
	for j in Course.NZ + 1:
		for i in w:
			var x := Course.X0 + i * Course.CELL
			var z := Course.Z0 + j * Course.CELL
			var k := (j * w + i) * 4
			var g := Course.d_green(x, z)
			f[k] = Course.grid[j * w + i]
			f[k + 1] = minf(minf(Course.d_fair(x, z), Course.d_tee(x, z)), g - 1.8)
			f[k + 2] = g
			f[k + 3] = Course.d_bunker(x, z)
	var map := ImageTexture.create_from_image(Image.create_from_data(w, Course.NZ + 1, false, Image.FORMAT_RGBAF, f.to_byte_array()))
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
		o.custom_aabb = AABB(Vector3(-400, -50, -600), Vector3(800, 200, 800))
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := shader_mat("grass", {map = map, size = q[0], wide = q[4], kind = grass.size(), sun_dir = SUN.normalized(), dvt = divots})
		o.material_override = mat
		add_child(o)
		grass.append({mat = mat, size = q[0], node = o})

func _flag() -> void:
	var c := CylinderMesh.new()
	c.top_radius = .012
	c.bottom_radius = .014
	c.height = 2.3
	put(c, plain(Color("f1ede2")), Vector3(Course.PIN.x, pin_y + 1.1, Course.PIN.y))
	var f := PlaneMesh.new()
	f.orientation = PlaneMesh.FACE_Z
	f.size = Vector2(.62, .4)
	f.center_offset = Vector3(.31, 0, 0)
	f.subdivide_width = 14
	flag = put(f, shader_mat("flag"), Vector3(Course.PIN.x, pin_y + 2.03, Course.PIN.y))
	var s := SphereMesh.new()
	s.radius = .085
	s.height = .17
	for x: float in [-3.0, 3.0]:
		put(s, plain(Color("eee9dc")), Vector3(x, Course.ground(x, -.6) + .07, -.6))

func set_wind(w: Vector2) -> void:
	flag.rotation.y = -atan2(w.y, w.x)
	(flag.material_override as ShaderMaterial).set_shader_parameter("blow", w.length())
	for g in grass:
		g.mat.set_shader_parameter("wind", w * .22)

## Called every frame: keeps the grass round the camera, a little ahead of where you look.
func follow(cam: Camera3D, ball: Vector3, contour: float) -> void:
	var d := -cam.global_basis.z
	for g in grass:
		g.mat.set_shader_parameter("mid", Vector2(cam.position.x + d.x * g.size * .3, cam.position.z + d.z * g.size * .3))
		g.mat.set_shader_parameter("ball", ball)
	ground_mat.set_shader_parameter("contour", contour)

func scar(x: float, z: float, dir: float, length: float) -> void:
	divots[next_divot] = Vector4(x, z, dir, length)
	next_divot = (next_divot + 1) % 12
	_show_divots()

func clear_scars() -> void:
	divots.fill(Vector4.ZERO)
	next_divot = 0
	_show_divots()

func _show_divots() -> void:
	ground_mat.set_shader_parameter("dvt", divots)
	for g in grass:
		g.mat.set_shader_parameter("dvt", divots)
