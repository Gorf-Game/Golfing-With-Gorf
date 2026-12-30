extends Node3D
## Friends who look at their scorecard or through their rangefinder: godot --headless tests/reading.tscn, or in a window with "-- <folder> [names of pictures]" for pictures.
var bad := 0
var a := OS.get_cmdline_user_args()
var cam := Camera3D.new()
var w: World
var at: Vector2
var f: Vector2 ## the way they look
var all: Array[Other] = []
const KINDS := [{lefty = 0}, {lefty = 0, sex = 1, hat = 3, hat_c = 13, top = 7, legs = 4, hair = 8, height = 0}, {lefty = 1, height = 40, weight = 40, hat = 1, glasses = 2, top_c = 5}, {lefty = 0, weight = 0, height = 40, costume = 2}]

func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

func one(kind: int, side: float, how := 2, along := 0.0) -> Other:
	var o := Other.new(kind, "Sam"); add_child(o); all.append(o)
	var l := Look.new(); l.v.merge(KINDS[kind], true); o.dress(l.pack())
	var p := at + Vector2(-f.y, f.x) * side + f * along
	tell(o, p, how, 0)
	o.set_process(false)
	return o

func tell(o: Other, p: Vector2, how: int, u: int, tilt := .05, q := "", low := 0.0) -> void:
	var g := Course.ground(p.x, p.y); var yaw := atan2(f.x, -f.y)
	var v := [p.x, low, p.y, yaw, tilt, p.x + 40, g, p.y, p.x, g, p.y, yaw, 0, 0, 0, 1, yaw, 0, p.x + 40, p.y].map(func(x: Variant) -> float: return float(x))
	o._buf.clear()
	o.hear(Other.check({"r": 1.0, "h": float(how), "c": 6.0, "q": q, "u": float(u), "v": v}))

func run(o: Other, secs: float) -> void:
	for i in int(secs * 60): o.tick(1.0 / 60, cam, false)
	o._tag.visible = false; o._mark.visible = false; o.ball.visible = false

func shot(name: String, back: float, up: float, to: float, fov: float, turn := 0.0, mid := 0.0) -> void:
	if a and (a.size() < 2 or name in a[1].split(",")):
		var p := at + f.rotated(turn) * back; var g := Course.ground(at.x, at.y); var c := at + Vector2(-f.y, f.x) * mid
		cam.fov = fov; cam.position = Vector3(p.x, g + up, p.y); cam.look_at(Vector3(c.x, g + to, c.y)); w.follow(cam, Vector3(at.x, 0, at.y), 0)
		for o in all: o.buggy.visible = o.news.h == 3
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], name]); print("SNAP ", name)

func clear() -> void:
	for o in all: o.queue_free()
	all.clear()

func _ready() -> void:
	Course.use(0)
	add_child(cam); cam.near = .06; cam.far = 2500; cam.cull_mask &= ~World.MIRRORED
	if a: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1600, 900); w = World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	var h: Dictionary = Course.holes[0]; at = Vector2(h.tx, h.tz) + Vector2(h.dx, h.dz) * 60; f = Vector2(-h.dx, -h.dz)
	cam.position = Vector3(at.x, Course.ground(at.x, at.y) + 1.6, at.y) + Vector3(f.x, 0, f.y) * 3
	fail(Other.check({"v": range(Other.SIZE).map(func(x: int) -> float: return x)}).u == 0, "a friend with an older game holds nothing")
	fail(Other.check({"u": 9.0, "v": range(Other.SIZE).map(func(x: int) -> float: return x)}).u == 2, "and nonsense is kept in bounds")
	for u in [1, 2]:
		var name: String = ["", "card", "finder"][u]
		for k in 4:
			var o := one(k, k * 1.0 - 1.5); var hero := o.body as Hero; var p := Vector2(o.news.v[0], o.news.v[2])
			run(o, .5); fail(not o._card and not o._finder, "%s %d: nothing in the hands at first" % [name, k])
			tell(o, p, 2, u); var was := hero.hands[0].position; var jump := 0.0; var wrist := {}
			for i in 60:
				o.tick(1.0 / 60, cam, false)
				for n: String in ["hand_l", "hand_r"]: jump = maxf(jump, hero._pos[n].distance_to(wrist.get(n, hero._pos[n]))); wrist[n] = hero._pos[n]
			var thing := o._card if u == 1 else o._finder
			fail(thing and thing.visible, "%s %d: it is out" % [name, k]); fail(jump < .07, "%s %d: no hand jumps, %.3f m a frame at most" % [name, k, jump])
			var free := 0 if o.body.look.lefty() else 1
			if u == 1: fail(hero.missed.max() < .004, "%s %d: both hands reach it, off by %.4f" % [name, k, hero.missed.max()])
			else: fail(hero.missed[1 - free] < .004, "%s %d: the free hand reaches it, off by %.4f" % [name, k, hero.missed[1 - free]])
			if u == 2:
				var e: AABB = hero._parts["eyes"].mesh.get_aabb(); var eye: Vector3 = hero._pos["Head"] + hero._rot["Head"] * ((Vector3(e.size.x * .29 * (1 if free == 1 else -1), e.get_center().y, e.end.z) - hero._at["Head"]) * hero._k)
				var piece := thing.transform * Vector3(0, .016, .072); fail(piece.distance_to(eye) < .03, "%s %d: it is at the eye, %.3f m" % [name, k, piece.distance_to(eye)])
				var way := Vector3(f.x * cos(.05), sin(.05), f.y * cos(.05)); fail((-thing.transform.basis.z).angle_to(way) < .02, "%s %d: and points where they look" % [name, k])
			run(o, .1)
		await shot(name, 4.6, 1.5, 1.05, 48); await shot(name + "_side", 4.0, 1.5, 1.1, 48, 1.0); await shot(name + "_behind", 4.0, 1.9, 1.1, 48, 2.7)
		await shot(name + "_near", 1.7, 1.55, 1.3, 40, .35, -.5)
		for o in all: tell(o, Vector2(o.news.v[0], o.news.v[2]), 2, 0); run(o, .30)
		await shot(name + "_away", 4.6, 1.5, 1.05, 48)
		for o in all: run(o, .6); fail(o._reads + o._looks == 0 and not (o._card if u == 1 else o._finder).visible, "%s: put away again" % name)
		clear()
	# in the buggy, crouched, and swapping one for the other
	var d := one(0, 0.0, 3); tell(d, at, 3, 1); run(d, 1.0); fail(d._card.visible and (d.body as Hero).missed.max() < .02, "a driver reads with one hand, off by %.4f" % (d.body as Hero).missed.max()); await shot("driver", 4.2, 1.9, 1.1, 40, .9)
	tell(d, at, 3, 2); run(d, 1.3); fail(not d._card.visible and d._finder.visible, "then takes the rangefinder instead"); await shot("driver_finder", 4.2, 1.9, 1.1, 40, .9)
	clear(); d = one(2, 0.0, 3); d.cart = d.buggy; tell(d, at, 3, 1, .05, Net.PRE + "p" + "1".repeat(24)); run(d, 1.0); fail(d.news.q != "" and (d.body as Hero).missed.max() < .02, "a passenger uses both, off by %.4f" % (d.body as Hero).missed.max()); await shot("passenger", 4.2, 1.9, 1.1, 40, -.9)
	clear(); d = one(0, 0.0); tell(d, at, 2, 2, .05, "", -.6); run(d, 1.0); fail(d._finder.visible, "crouched"); await shot("crouch", 4.2, 1.5, .9, 40, .6)
	tell(d, at, 1, 2); run(d, 1.0); fail(not d._finder.visible, "and nobody swings with it at their eye")
	print("problems %d" % bad); get_tree().quit(bad)
