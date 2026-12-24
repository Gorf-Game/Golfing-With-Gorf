extends Node
## Pictures of the game being played. godot tests/screens.tscn -- <folder> [names]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(960, 576); g._scale(); g.quality = 1; g._options()
	var t := func(n: int) -> void: for i in n: g.tick(1.0 / 60)
	var snap := func(n: String) -> void:
		if a.size() > 1 and not n in a: return
		for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png"); print(n)
	t.call(3); await snap.call("title")
	g._menu("go"); g.set_wind(Vector2(2, 1)); t.call(40); await snap.call("aim")
	g.press(); t.call(80); await snap.call("address")
	for i in 30: g.move(12, 0); t.call(1)
	t.call(8); await snap.call("back")
	g.release(); g.phase = "aim"; g.ball.x = 5; g.ball.z = -150; g.setup(); g.set_club(3); t.call(30); g.press(); t.call(80); await snap.call("iron")
	for i in 30: g.move(12, 0); t.call(1)
	while not g.sw.done: g.move(-45, 0); t.call(1)
	t.call(7); await snap.call("struck")
	t.call(110); await snap.call("flight")
	while g.phase != "roam" and g.phase != "aim": t.call(1)
	g.ball.x = 45; g.ball.z = -322; g.setup(); t.call(60); await snap.call("putt")
	g.press(); t.call(80); await snap.call("putting")
	g.pause(true); await snap.call("menu"); g.pause(false); g.toggle_card(); await snap.call("card")
	get_tree().quit()
