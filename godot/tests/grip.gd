extends Node
## Pictures of hands on the club: your own through a swing, and a friend's from close by. godot tests/grip.tscn -- <folder> [mine|theirs [which]]
var a := OS.get_cmdline_user_args()
var g: Node3D
func snap(n: String) -> void:
	g.hud.visible = false # the game pauses when its window is not in front
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png"); print(n)
	RenderingServer.render_loop_enabled = false
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(900, 600); g._scale(); g.quality = 1; g._options()
	if a.size() < 2 or a[1] == "mine": await mine()
	if a.size() < 2 or a[1] == "theirs": await theirs()
	get_tree().quit()
func mine() -> void:
	for lefty in 2:
		var l := Look.new(); l.v.lefty = lefty; l.v.glove = 1; g.outfit = l; g.me.wear(l); g.held.wear(l); g.sw.way = -1.0 if lefty else 1.0
		g._timers.clear(); g.strokes = 0; g.phase = "aim"; g.setup()
		for i in 30: g.tick(1.0 / 60)
		g.press()
		for i in 90: g.tick(1.0 / 60)
		for q: float in [0.0, 1.0, 2.2, -1.2]:
			if lefty and q in [1.0, 2.2]: continue
			g.sw.a = q; g.sw.hand = q
			var f := Vector3(sin(g.aim), 0, -cos(g.aim)); var r := Vector3(cos(g.aim), 0, sin(g.aim))
			g.me.pose(g.club, g.sw, Vector3(g.ball.x, Course.ground(g.ball.x, g.ball.z), g.ball.z), g.cam.global_position, f, r, 1.0)
			await snap("mine%d_%d" % [lefty, q * 10])
	g.pause(false); g.show_card(true)
	for i in 40: g.tick(1.0 / 60)
	await snap("card"); g.show_card(false)
func theirs() -> void:
	g.me.visible = false; g.hud.visible = false
	var cam := Camera3D.new(); cam.fov = 32; add_child(cam); cam.current = true
	var at := Vector3(g.ball.x + 6, 0, g.ball.z - 12); at.y = Course.ground(at.x, at.z)
	var only := a.slice(2)
	for q: Array in [["address", 1, 0.0, 0], ["back", 1, 1.4, 0], ["top", 1, 2.6, 0], ["through", 1, -2.2, 0], ["putt", 1, 0.0, 0], ["lefty", 1, 0.0, 1], ["walk", 2, 0.0, 0], ["run", 2, 0.0, 1]]:
		if only and not q[0] in only: continue
		var o := Other.new(0, "Sam"); add_child(o)
		var l := Look.new(); l.v.merge({lefty = q[3], beard = 4, top_p = 1 if q[3] else 0, hat = 6 if q[3] else 1}, true); o.dress(l.pack())
		o.visible = true; o._tag.visible = false; o._mark.visible = false; o.buggy.visible = false
		var yaw := .6
		for i in 30:
			var v := range(Other.SIZE).map(func(_k: int) -> float: return 0.0)
			var go := i * (.10 if q[0] == "run" else .03) if q[1] == 2 else 0.0
			v[Other.X] = at.x + sin(yaw) * go; v[Other.Z] = at.z - cos(yaw) * go; v[Other.YAW] = yaw; v[Other.OX] = at.x; v[Other.OZ] = at.z; v[Other.A] = q[2]; v[Other.HAND] = q[2]; v[Other.AIM] = 0.0; v[Other.BX] = at.x; v[Other.BY] = at.y + .02; v[Other.BZ] = at.z
			o.hear(Other.check({"r": 1.0, "h": float(q[1]), "c": float(Ball.PUTTER) if q[0] == "putt" else 6.0, "v": v})); o.v = o.news.v; o._pose(1.0 / 60)
		var c: Vector3 = (o.body.hands[0].global_position + o.body.hands[1].global_position) / 2
		if q[1] == 2: c = o.body.hands[0 if q[3] else 1].global_position + Vector3(0, .3, 0)
		cam.position = c + (Vector3(1.5, .5, -1.0) if q[1] == 1 else Vector3(1.9 * (1 - 2 * q[3]), .15, -1.2)) ; cam.look_at(c)
		await snap("their_" + q[0]); o.free()
