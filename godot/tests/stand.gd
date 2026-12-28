extends Node3D
## Golfers standing at ease with a club: whole, and the hand that holds it from four sides. godot tests/stand.tscn -- <folder>
const WHO := {"man": {sex = 0, face = 0, hair = 3}, "woman": {sex = 1, face = 12, hair = 9}, "lefty": {sex = 0, face = 0, hair = 3, lefty = 1}, "big": {sex = 0, face = 1, hair = 3, weight = 20, height = 46, top = 5}, "small": {sex = 1, face = 3, hair = 8, weight = 0, height = 0}, "vest": {sex = 0, face = 0, hair = 3, top = 4, top_p = 3, legs = 3}, "vestwoman": {sex = 1, face = 12, hair = 9, top = 4, top_p = 3}}
var cam := Camera3D.new()

func _snap(to: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(700, 700)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("aebccb"); env.ambient_light_energy = .7; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6; env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for q: Array in [[Vector3(-1.2, -1.1, 1.0), 2.0], [Vector3(1.6, -.4, .5), .9]]:
		var l := DirectionalLight3D.new(); l.basis = Basis.looking_at(q[0]); l.light_energy = q[1]; add_child(l)
	if a.size() > 1: for how: String in ["carry", "grip"]: _solve(how)
	if a.size() > 1: get_tree().quit(); return
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.near = .01; add_child(cam)
	for n: String in WHO:
		var l := Look.new(); l.v.merge(WHO[n].merged({hat = 0, legs_c = 4, top_c = 5, top_2 = 0, glove = 0}), true)
		var h := Hero.new(); add_child(h); h.wear(l)
		var held := h.ease(1.0); var y := held.basis.y; var tip := held.origin - y * minf(.86, (held.origin.y - .02) / y.y)
		var shaft := MeshInstance3D.new(); shaft.mesh = Golfer.tube(.0065, .0065, 1.0); h.add_child(shaft); Golfer.between(shaft, tip, held.origin + y * .12)
		var grip := MeshInstance3D.new(); grip.mesh = Golfer.tube(.0148, .0106, .28); grip.material_override = World.plain(Color("1b1d1e"), .92); h.add_child(grip); grip.transform = Transform3D(Golfer.along(y), held.origin)
		var c := 0 if l.lefty() else 1; var sd := Hero.SIDE[c]; var j: Vector3 = h._pos["lowerarm_" + sd]; var o := 1.0 if c == 1 else -1.0
		for i in 2: print("STAND %s %s elbow %d missed %.1f mm" % [n, Hero.SIDE[i], rad_to_deg((h._pos["upperarm_" + Hero.SIDE[i]] - h._pos["lowerarm_" + Hero.SIDE[i]]).angle_to(h._pos["hand_" + Hero.SIDE[i]] - h._pos["lowerarm_" + Hero.SIDE[i]])), h.missed[i] * 1000])
		print("STAND %s wrist %d, club to arm %d" % [n, rad_to_deg((h._pos["hand_" + sd] - j).angle_to(h._rot["hand_" + sd] * Vector3(-o, 0, 0))), rad_to_deg((-y).angle_to(h._pos["hand_" + sd] - j))])
		for q: Array in [["whole", Vector3(.6 * o, .1, -1), Vector3(0, .95, 0), 2.1], ["side", Vector3(o, 0, 0), Vector3(0, .95, 0), 2.1], ["front", Vector3(.25 * o, 0, -1), held.origin, .34], ["out", Vector3(o, .1, -.1), held.origin, .34], ["in", Vector3(-o, .1, -.3), held.origin, .34], ["below", Vector3(.3 * o, -1, -.5), held.origin, .34]]:
			cam.near = .01 if q[3] > 1 else 2.0 - (.16 if q[0] == "in" else .4) # past the legs
			cam.position = q[2] + q[1].normalized() * 2; cam.look_at(q[2]); cam.size = q[3]
			await _snap("%s/%s_%s.png" % [a[0], n, q[0]])
		h.free()
	get_tree().quit()

## Finds how far each finger bends to lie round the club: prints the angles for Hero.CURL.
func _solve(how: String) -> void:
	for s in 2:
		var l := Look.new(); l.v.sex = s; var m := Hero.new(); add_child(m); m.wear(l); m._k = 1.0; m._grips = [true, true]; m._how = how
		var h := m._hand(0, Transform3D.IDENTITY); var want := .0125 + (.0095 if s == 0 else .0080)
		for k in 4:
			var n: String = Hero.FINGERS[k]; var best := [60.0, 80.0, 50.0]; var least := INF
			var cost := func(c: Array) -> float:
				var r: Basis = h.basis; var p: Vector3 = h.origin + r * (m._at[n + "_01_l"] - m._at["hand_l"]); var sum := 0.0
				for q in 3:
					r = r * Basis(Vector3.UP, deg_to_rad(Hero.SPLAY[how] + Hero.FAN[k]) if q == 0 else 0.0) * Basis(Vector3.BACK, -deg_to_rad(c[q]))
					var b: Vector3 = m._at[n + ("_0%d_l" % (q + 2) if q < 2 else "_04_leaf_l")] - m._at[n + "_0%d_l" % (q + 1)]
					for z: float in [.35, .6, .85]:
						var o := p + r * (b * z); var d := Vector2(o.x, o.z).length() - want; sum += d * d * (4.0 if d < 0 else 1.0)
					p += r * b
				return sum
			for step: float in [10.0, 4.0, 1.0]:
				for go in 60:
					var was := least
					for q in 3:
						for d: float in [-step, step, 0.0]:
							var c := best.duplicate(); c[q] = clampf(c[q] + d, 10, [92, 105, 75][q]); var v: float = cost.call(c)
							if v < least - 1e-12: least = v; best = c
					if least >= was: break
			print("STAND solve ", how, " ", s, " ", n, " ", best, " off by %.1f mm" % (sqrt(least / 9) * 1000), " length ", m._at[n + "_01_l"].distance_to(m._at[n + "_04_leaf_l"]))
		_thumb(m, h, s, how)
		if how == "grip": m.free(); continue
		var b: AABB = m._parts["top_vest"].mesh.get_aabb(); print("STAND vest ", b, " knuckle ", m._at["middle_01_l"] - m._at["hand_l"], " thumb ", m._at["thumb_01_l"] - m._at["hand_l"], m._at["thumb_02_l"] - m._at["hand_l"], m._at["thumb_04_leaf_l"] - m._at["hand_l"])
		m.free()
## Finds how the thumb lies along the club, on the side of the wrist, for Hero.THUMB. In the hand of a left-hander's grip: x along the fingers, -y out of the palm, z towards the thumb.
func _thumb(m: Hero, h: Transform3D, s: int, how: String) -> void:
	var to := h.affine_inverse(); var c := to * Vector3.ZERO; var axis := (to.basis * Vector3.DOWN).normalized(); var want := .0125 + (.0050 if s == 0 else .0040)
	var top := (Vector3(-1, -.25, 0) - axis * axis.dot(Vector3(-1, -.25, 0))).normalized(); var len := []
	for q in 3: len.append(m._at["thumb_0%d_l" % (q + 1)].distance_to(m._at["thumb_0%d%s_l" % [q + 2, "_leaf" if q == 2 else ""]]))
	var dir := func(u: float, v: float) -> Vector3: return Vector3(cos(u) * cos(v), sin(v), sin(u) * cos(v))
	var cost := func(p: Array) -> float:
		var at: Vector3 = m._at["thumb_01_l"] - m._at["hand_l"]; var sum := 0.0; var was := Vector3.ZERO
		for q in 3:
			var d: Vector3 = dir.call(p[q * 2], p[q * 2 + 1])
			if q: sum += 3e-4 * pow(maxf(0, was.angle_to(d) - .75), 2) + 2e-5 * was.angle_to(d)
			for z: float in ([.5, 1.0] if q else [1.0]):
				var o: Vector3 = at + d * len[q] * z - c; o -= axis * axis.dot(o); var short: float = want - o.length()
				if q == 2: sum += pow(o.distance_to(top * want), 2)
				elif q == 1: sum += pow(o.distance_to(top * want), 2) * .25 + pow(maxf(0, short), 2) * 4
				elif short > 0: sum += short * short * 4
			at += d * len[q]; was = d
		return sum + 2e-4 * pow(was.angle_to(axis), 2)
	var best := []; var least := INF; var rng := RandomNumberGenerator.new(); rng.seed = 7
	for start in 12:
		var p := []; for i in 3: p.append(rng.randf_range(0, 1.3)); p.append(rng.randf_range(-.8, .3))
		var v: float = cost.call(p); var step := .3
		while step > .004:
			var was := v
			for i in 6:
				for d: float in [-step, step]:
					var n := p.duplicate(); n[i] += d; var w: float = cost.call(n)
					if w < v: v = w; p = n
			if v >= was - 1e-12: step *= .5
		if v < least: least = v; best = p
	var say := "STAND thumb %s %d off %.1f mm" % [how, s, sqrt(least) * 1000]
	for q in 3: say += " Vector3%s" % (dir.call(best[q * 2], best[q * 2 + 1]) as Vector3).snapped(Vector3.ONE * .01)
	print(say, " knuckles ", [0, 1, 2, 3].map(func(k: int) -> Vector3: return ((m._at[Hero.FINGERS[k] + "_01_l"] - m._at["hand_l"]) as Vector3).snapped(Vector3.ONE * .001)))