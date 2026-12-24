class_name Fx extends MultiMeshInstance3D
## Turf, sand and water thrown up by the club and the ball.
const N := 240
const COLORS := {"soil": ["4a3423", "6b4d34", "38281b"], "grass": ["6f8248", "8a9455", "5b6e3d"], "sand": ["d8c59c", "c9b388", "e4d5b2"], "water": ["dfe8ea", "b9cbd0", "f4f8f8"]}
var _p: Array[Dictionary] = []
var _next := 0
var _live := 0.0

func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 1; s.height = 2; s.radial_segments = 6; s.rings = 3
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = s
	multimesh.instance_count = N
	custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(1400, 200, 1400))
	var m := World.plain(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	material_override = m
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

func tick(dt: float) -> void:
	if _live <= 0: return
	_live -= dt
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
		var g: float = Course.WATER if p.wet else Course.ground(p.p.x, p.p.z) + p.s * .5
		if p.p.y < g:
			p.p.y = g
			p.v = Vector3.ZERO
			p.w = 0
			if p.wet: p.l = 0
		var e: float = maxf(1e-5, p.s * minf(1, p.l * 2))
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(p.r, p.r * .7, 0)) * Basis.from_scale(Vector3(e, e * (.35 if p.f > 1 else .8), e * p.f)), p.p))
