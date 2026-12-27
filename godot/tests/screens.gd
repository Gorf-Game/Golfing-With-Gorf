extends Node
## Pictures of the game being played. godot tests/screens.tscn -- <folder> [names]
var a := OS.get_cmdline_user_args()
var g: Node3D
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func want(n: String) -> bool: return a.size() < 2 or n in a
func snap(n: String) -> void:
	if not want(n): return
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png"); print(n)
func at(x: float, z: float, hole := 0) -> void:
	g._timers.clear(); g.hole = hole; g.new_hole(); g.phase = "aim"; g.ball.moving = false; g.in_hand = false; g.ball.x = x; g.ball.z = z; g.setup(); t(30)
func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole()
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660); g._scale(); g.quality = 1; g._options()
	t(3); await snap("title")
	if want("picker"): g._menu("courses"); await snap("picker"); g.hud.close_courses()
	g._menu("go"); g.set_wind(Vector2(2, 1)); t(40); await snap("aim")
	at(5, -150); g.set_club(6); g.press(); t(90); await snap("address")
	for q: Array in [["back1", .5], ["back2", 1.1], ["back3", 1.7], ["top", 3.1]]:
		while g.sw.a < q[1]: g.move(9, 0); t(1)
		await snap(q[0])
	while not g.sw.done: g.move(-45, 0); t(1)
	t(2); await snap("struck")
	at(-13, -212); g.set_club(11); await snap("bunker"); g.press(); t(80)
	for i in 30: g.move(12, 0); t(1)
	while not g.sw.done: g.move(-34, 0); t(1)
	t(5); await snap("blast")
	at(-32, -150); await snap("deep")
	at(45, -322); await snap("putt")
	g.pause(true); await snap("menu"); g._menu("sound"); await snap("sound"); g.hud.options.close(); g.pause(false)
	g.scores.assign([4, 3, 5, 6, 2, 4, 5]); at(515, 140, 7); g.hole = 7; g.new_hole(); g.strokes = 0; g.P = Vector3(330, 14, 366); g.roam(false); g.P = Vector3(322, 14, 385); g.yaw = -1.2; g.tilt = -.05; g.buggy.park(326, 382, -1.2); t(30); await snap("next")
	g.P = Vector3(g.buggy.x - 1.3, 14, g.buggy.z); g.ride(); t(20); await snap("drive")
	g.toggle_card(); t(40); await snap("card"); g.toggle_card(); t(30)
	g.hud.chart.visible = true; t(2); await snap("chart"); g.hud.chart.visible = false
	at(5, -150); g.scope(true); t(7); await snap("lifting"); t(60); await snap("scope"); g.scope(false); t(40)
	g.hole = 2; g.new_hole(); g.roam(false); g.P = Vector3(95, 6, -384); g.yaw = 1.5; t(20); g.press(); t(5); await snap("wrong")
	if want("side"): # the swing from the side, to see what the face does
		var pics := []
		at(5, -150); g.set_club(6); g.press(); t(90); g.hud.visible = false
		var c := Camera3D.new(); c.cull_mask &= ~World.MIRRORED; add_child(c); c.fov = 42
		for n in 6:
			var stop: float = [0.0, .8, 1.6, 3.2, -.02, -1.5][n]
			if n < 4:
				while g.sw.a < stop: g.move(6, 0); t(1)
			else:
				while g.sw.a > stop: g.move(-30, 0); t(1)
			var o: Vector3 = Vector3(5, Course.ground(5, -150), -150); g.me.visible = true
			c.position = o + g.R * 2.6 + Vector3(0, 1.0, 0); c.look_at(o - g.R * .5 + Vector3(0, .95, 0)); c.make_current()
			for i in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			pics.append(get_viewport().get_texture().get_image()); g.cam.make_current()
		var all := Image.create(1100, 660, false, pics[0].get_format())
		for n in 6: pics[n].resize(550, 330); all.blit_rect(pics[n], Rect2i(92, 0, 366, 330), Vector2i(n % 3 * 366, n / 3 * 330))
		all.save_png(a[0] + "/side.png")
	get_tree().quit()
