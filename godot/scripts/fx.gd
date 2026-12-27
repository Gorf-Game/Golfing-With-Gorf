class_name Fx extends MultiMeshInstance3D
## Turf, sand and water thrown up by the club and the ball.
const N := 520
signal touched(p: Vector3) ## a drop has fallen back in the water
const COLORS := {"soil": ["4a3423", "6b4d34", "38281b"], "grass": ["6f8248", "8a9455", "5b6e3d"], "dust": ["b98a62", "a8764f", "c79c74"], "sand": ["d8c59c", "c9b388", "e4d5b2"], "water": ["dfe8ea", "a9bec4", "f4f8f8"]}
var _p: Array[Dictionary] = []
var _next := 0
var _live := 0.0
var _mist: Array[MeshInstance3D] = []
var _mist_at := [] ## each: age, size, how it moves
var _next_mist := 0

func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 1; s.height = 2; s.radial_segments = 6; s.rings = 3
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = s
	multimesh.instance_count = N
	custom_aabb = AABB(Vector3.ZERO, Vector3.ONE)
	var m := World.plain(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	material_override = m
	var g := Gradient.new()
	g.colors = [Color(1, 1, 1, .8), Color(1, 1, 1, .35), Color(1, 1, 1, 0)]
	g.offsets = [0, .4, 1]
	var t := GradientTexture2D.new()
	t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5)
	for i in 8:
		var o := MeshInstance3D.new()
		o.mesh = QuadMesh.new()
		var a := StandardMaterial3D.new()
		a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		a.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		a.billboard_keep_scale = true
		a.albedo_texture = t
		a.albedo_color = Color("e4ecee")
		a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		o.material_override = a
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visible = false
		add_child(o)
		_mist.append(o); _mist_at.append([9.0, 1.0, Vector3.ZERO])
	for i in N:
		_p.append({l = 0.0})
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1e-5), Vector3.ZERO))

func burst(kind: String, n: int, at: Vector3, dir: float, out: float, up: float, size: float) -> void:
	for i in n:
		var a := dir + (randf() - .5) * (TAU if kind == "water" else 1.1)
		var k := out * (.25 + randf() * .9)
		_p[_next] = {l = 1.6 if kind == "water" else 3.2, p = at + Vector3((randf() - .5) * .07, .01, (randf() - .5) * .07), v = Vector3(sin(a) * k, up * (.35 + randf() * .8), -cos(a) * k),
			s = size * (.5 + randf()), f = 3.4 if kind == "grass" else 1.0, r = randf() * 6, w = (randf() - .5) * 24, wet = kind == "water"}
		multimesh.set_instance_color(_next, Color(COLORS[kind][randi() % 3]))
		_next = (_next + 1) % N
	_live = 4

## Something goes into the water: a crown of drops all round, a column up the middle, and mist. going: how it was moving.
func splash(at: Vector3, going: Vector2, how: float) -> void:
	var push := going.limit_length(9) * .16
	for i in int(90 + 170 * how):
		var a := randf() * TAU
		var jet := i % 5 < 2
		var out := randf_range(.05, .5) if jet else randf_range(.7, 2.2) * (.5 + how * .7)
		var up := randf_range(2.0, 7.4) * (.35 + .65 * how) if jet else randf_range(1.2, 3.8) * (.45 + .55 * how)
		_p[_next] = {l = 2.4, p = at + Vector3(cos(a), 0, sin(a)) * randf() * .12 * how, v = Vector3(cos(a) * out + push.x, up, sin(a) * out + push.y),
			s = randf_range(.008, .030) * (.55 + how * .6), f = 1.0, r = 0.0, w = 0.0, wet = true}
		multimesh.set_instance_color(_next, Color(COLORS.water[randi() % 3]))
		_next = (_next + 1) % N
	for i in 3:
		_mist_at[_next_mist] = [0.0, (.5 + i * .25) * (.4 + how), Vector3(push.x * .4, (.9 + i * .9) * how, push.y * .4)]
		_mist[_next_mist].position = at + Vector3(0, .1 + i * .3 * how, 0)
		_next_mist = (_next_mist + 1) % _mist.size()
	_live = 4

func _fade_mist(dt: float) -> void:
	for i in _mist.size():
		var q: Array = _mist_at[i]
		q[0] += dt
		_mist[i].visible = q[0] < 1.3
		if not _mist[i].visible: continue
		_mist[i].position += q[2] * dt * exp(-q[0] * 2)
		_mist[i].scale = Vector3.ONE * q[1] * (.5 + 1.6 * (1 - exp(-q[0] * 2.5)))
		(_mist[i].material_override as StandardMaterial3D).albedo_color.a = .55 * minf(1, q[0] * 14) * pow(1 - q[0] / 1.3, 1.6)

func tick(dt: float) -> void:
	if _live <= 0: return
	_live -= dt
	_fade_mist(dt)
	var box := AABB() # round what is in the air now, wherever on the course that is
	for i in N:
		var p := _p[i]
		if p.l <= 0: continue
		p.l -= dt
		p.v.y -= 9.8 * dt
		var k := exp(-dt * 1.1)
		p.v.x *= k
		p.v.z *= k
		p.p += p.v * dt
		p.r += p.w * dt
		box = box.expand(p.p) if box.size != Vector3.ZERO else AABB(p.p, Vector3.ONE * .01)
		var g: float = Course.level(p.p.x, p.p.z) if p.wet else Course.ground(p.p.x, p.p.z) + p.s * .5
		if p.p.y < g:
			p.p.y = g
			p.v = Vector3.ZERO
			p.w = 0
			if p.wet:
				p.l = 0
				if i % 16 == 0: touched.emit(p.p)
		var e: float = maxf(1e-5, p.s * minf(1, p.l * 2))
		if p.wet: # stretched the way it flies
			var y: Vector3 = p.v.normalized() if p.v.length_squared() > .01 else Vector3.UP
			var x := y.cross(Vector3(.3, .1, .95)).normalized()
			multimesh.set_instance_transform(i, Transform3D(Basis(x * e * .55, y * e * (1 + minf(p.v.length() * .35, 2)), x.cross(y) * e * .55), p.p))
			continue
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(p.r, p.r * .7, 0)) * Basis.from_scale(Vector3(e, e * (.35 if p.f > 1 else .8), e * p.f)), p.p))
	if box.size != Vector3.ZERO: custom_aabb = box.grow(.5)
