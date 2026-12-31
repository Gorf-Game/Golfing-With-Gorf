extends Node3D
## A friend on foot, at every speed and in every direction: feet that are down stay where they are, nothing jumps, and no leg is pulled too long.
## godot --headless tests/gait.tscn, or in a window with "-- <folder> <names> [strip or film]" for pictures (names: see SHOTS).
var bad := 0
const DT := 1.0 / 60
const SHOTS := {"walk": [2.0, 0.0], "stroll": [1.0, 0.0], "jog": [3.9, 0.0], "sprint": [7.2, 0.0], "back": [3.9, PI], "side": [3.9, PI / 2], "slant": [3.9, PI / 4], "crouch": [2.0, 0.0, -1.0], "jump": [0.0, 0.0, 1.0], "leap": [7.2, 0.0, 1.0], "slide": [7.0, 0.0, -1.0], "turn": [0.0, 0.0], "stop": [7.2, 0.0], "show": [0.0, 0.0]}
static var SHOW_AT: Array = []
var a := OS.get_cmdline_user_args()
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

func friend(kind: Dictionary) -> Other:
	var o := Other.new(0, ""); add_child(o); o.set_process(false)
	var l := Look.new(); l.v.merge(kind, true); o.dress(l.pack()); o.visible = true
	o.news = {h = 2, c = 6, hand = true, q = "", r = 1, hl = 0}
	o.v = range(Other.SIZE).map(func(_i: int) -> float: return 0.0); o.v[Other.BY] = -50.0
	for n: Node3D in [o.buggy, o.ball, o._mark, o._tag]: n.visible = false
	return o

## Where they are, which way they look and how high they are at a time, for each of the SHOTS.
func at(name: String, t: float) -> Array: # [how far along, yaw, lift]
	if name == "show": return SHOW_AT[clampi(roundi(t / DT), 1, 720)]
	var q: Array = SHOTS[name]
	var far: float = q[0] * (t - (1 - exp(-7 * t)) / 7); var lift := 0.0; var yaw := 0.0
	match name:
		"jump", "leap":
			var u := fmod(t, 1.3) - .35
			lift = maxf(0, Main_HOP * u - 8.5 * u * u) if u > 0 else 0.0
		"crouch": lift = -minf(t / .22, 1)
		"slide": lift = -clampf((t - .5) / .22, 0, 1)
		"turn": yaw = clampf(t - .3, 0, 1.2) * 2.6
		"stop":
			var e := maxf(0, t - .9); far = 7.2 * (minf(t, .9) - (1 - exp(-7 * minf(t, .9))) / 7 + (1 - exp(-7 * e)) / 7) # as the player's own speed fades
	return [far, yaw, lift]
const Main_HOP := 6.0
var wire := false ## as a friend's news brings it: fifteen times a second, with straight lines between

func pose(o: Other, name: String, t: float, dt: float, from: Vector2) -> void:
	var q := at(name, t)
	if wire: var n := floorf(t * 15); q = [0, 1, 2].map(func(i: int) -> float: return snappedf(lerpf(at(name, n / 15)[i], at(name, (n + 1) / 15)[i], t * 15 - n), .0001))
	var dir: float = SHOTS[name][1]
	o.v[Other.X] = from.x + sin(dir) * q[0]; o.v[Other.Z] = from.y - cos(dir) * q[0]; o.v[Other.YAW] = q[1]; o.v[Other.LIFT] = q[2]
	o._pose(dt)

func measure(name: String, kind: Dictionary) -> void:
	var o := friend(kind); var b := o.body as Hero; var from := Vector2.ZERO
	var slip := 0.0; var jump := 0.0; var jerk := 0.0; var drop := 0.0; var deep := 0.0; var short := 0.0; var where := ""; var n := 0; var was := {}; var gone := {}
	for i in 240:
		pose(o, name, i * DT, DT, from)
		var root := Vector3(o.v[Other.X], 0, o.v[Other.Z])
		for sd: String in ["l", "r"]:
			var k := 0 if sd == "l" else 1
			var ball: Vector3 = b._pos["ball_" + sd]; var st: Dictionary = o.gait.steps[k]
			if i > 30 and st.down and st.up < .002 and absf(st.pitch) < .02 and o.gait._air == 0 and was.has(sd): slip += Vector2(ball.x - was[sd].x, ball.z - was[sd].z).length(); n += 1
			if st.down and st.up < .002 and absf(st.pitch) < .02: was[sd] = ball
			else: was.erase(sd)
			for part: String in ["foot_", "hand_", "calf_", "lowerarm_"]:
				var p: Vector3 = b._pos[part + sd] - root
				if gone.has(part + sd) and i > 3:
					jump = maxf(jump, p.distance_to(gone[part + sd][0])); var j: float = (p - gone[part + sd][0] - gone[part + sd][1]).length()
					if j > jerk: jerk = j; where = "%s%s at %.2f s, step %.2f, lift %.2f" % [part, sd, i * DT, fposmod(o.gait.phase + k * .5, 1), o.v[Other.LIFT]]
				gone[part + sd] = [p, p - gone[part + sd][0] if gone.has(part + sd) else Vector3.ZERO]
			deep = minf(deep, (ball.y - (b._at["ball_" + sd].y - b._sole) * b._k))
			if st.down: short = maxf(short, b._plant[k].ankle.distance_to(b._pos["foot_" + sd]))
		drop = maxf(drop, (o.v[Other.LIFT] if o.v[Other.LIFT] > 0 else 0.0) + o.gait.hip.y * b._k - b._pos["pelvis"].y)
	var slid := slip / maxi(n, 1) * 60
	fail(slid < .25 and jump < .34 and jerk < .18 and drop < .07 and deep > -.03 and short < .02, "%-7s %s: planted feet slide %.2f m/s, limbs move %.2f m a frame at most, change by %.2f (%s), hips pulled down %.3f, toes %.3f under, legs %.3f short" % [name, "her" if kind.get("sex") else "him", slid, jump, jerk, where, drop, deep, short])
	o.free()

func _ready() -> void:
	Course.use(0)
	var gr := func(_x: float, _z: float) -> float: return 0.0
	SHOW_AT.resize(1); var fast := 0.0; var far := 0.0 # a bit of everything, for a film
	for i in 720:
		var t := i * DT; var to: float = 1.5 if t < 2 else 3.9 if t < 4 else 7.2 if t < 9.2 else 0.0
		fast += (to - fast) * (1 - exp(-7 * DT)); far += fast * DT; var lift := 0.0
		for u: float in [t - 6.0, t - 10.4]: if u > 0 and u < .706: lift = Main_HOP * u - 8.5 * u * u
		if t > 7.7 and t < 8.9: lift = -minf((t - 7.7) / .22, 1) * minf((8.9 - t) / .22, 1)
		SHOW_AT.append([far, clampf(t - 11.0, 0, .5) * 2.4, lift])
	if a.is_empty():
		Other.floor_ = gr
		for kind: Dictionary in [{sex = 0, height = 28, wire = true}, {sex = 0, height = 28}, {sex = 1, height = 0}, {sex = 0, height = Look.TALL.size() - 1, weight = 20, lefty = 1}].map(func(d: Dictionary) -> Dictionary: return d.duplicate()):
			wire = kind.has("wire"); kind.erase("wire"); if wire: print("over the net:")
			for name: String in SHOTS: measure(name, kind)
		Other.floor_ = Callable(); print("problems %d" % bad); get_tree().quit(bad); return
	Other.floor_ = gr
	var film := a.size() > 2 and a[2] == "film"
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1500, 520) if not film else Vector2i(960, 540)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("a9c4d6"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("c3cedb"); env.ambient_light_energy = .7
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.9, .8, 0); sun.shadow_enabled = true; add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); fl.mesh = pm; add_child(fl)
	var sh := Shader.new(); sh.code = "shader_type spatial; varying vec3 w; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; } void fragment(){ vec2 c = floor(w.xz * 2.); ALBEDO = mix(vec3(.20,.33,.14), vec3(.25,.39,.17), mod(c.x + c.y, 2.)); ROUGHNESS = 1.; }"
	var m := ShaderMaterial.new(); m.shader = sh; fl.material_override = m
	var cam := Camera3D.new(); add_child(cam); cam.fov = 30
	var kinds := [{sex = 0, height = 28, hat = 1, lefty = 0}, {sex = 1, height = 14, face = 12, hair = 11, lefty = 0, legs = 4}]
	for name: String in a[1].split(","):
		if film:
			var all: Array[Other] = []; for k: Dictionary in kinds: all.append(friend(k))
			var secs := 12.0 if name == "show" else 2.6; var part := int(a[3]) if a.size() > 3 else -1 # the film in four parts, or all of it
			for i in int(secs * 30):
				for s in 2:
					for k in 2: pose(all[k], name, (i + s / 2.0) / 30, DT, Vector2(k * 1.5 - .75, 0))
				var c := Vector3(all[0].v[Other.X] + .75, .9, all[0].v[Other.Z]); cam.position = c + Vector3(3.9, .55, -4.2); cam.look_at(c + Vector3(0, .12 + maxf(0, all[0].v[Other.LIFT]) * .4, 0))
				if name == "show": fl.position = Vector3(0, 0, snappedf(c.z, 1.0))
				if part >= 0 and int(i / secs / 30 * 4) != part: continue
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [a[0], name, i], .9)
			for o in all: o.free()
			continue
		# a strip: the same golfer at eight moments, side by side
		var all: Array[Other] = []; var many := 8
		var v: float = SHOTS[name][0]; var span: float = Gait.pace(v).cycle / maxf(v, .1) if name in ["walk", "stroll", "jog", "sprint", "back", "side", "slant", "crouch"] else {"jump": .85, "leap": .85, "slide": .5, "turn": 1.3, "stop": .9}[name]
		var first: float = {"jump": .33, "leap": 1.63, "slide": .45, "turn": .3, "stop": .8}.get(name, 1.5)
		for k in many:
			var o := friend(kinds[int(a[3]) if a.size() > 3 else 0]); all.append(o); var t1: float = first + span * k / many; var n := roundi(t1 / DT)
			for i in n + 1: pose(o, name, t1 - (n - i) * DT, DT, Vector2.ZERO)
			o.position = Vector3(-o.v[Other.X], 0, -o.v[Other.Z] + (k - (many - 1) / 2.0) * -1.35)
		cam.position = Vector3(20, 1.1, 0); cam.fov = 11.5; cam.look_at(Vector3(0, .85 if not name in ["jump", "leap"] else 1.25, 0))
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], name]); print("SNAP ", name)
		for o in all: o.free()
	Other.floor_ = Callable(); get_tree().quit()
