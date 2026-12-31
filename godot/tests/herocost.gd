extends Node3D
## How long the golfers take: to dress, to pose, and to draw four of them close by. godot tests/herocost.tscn
func ms(what: String, n: int, do: Callable) -> void:
	var t := Time.get_ticks_usec(); for i in n: do.call(i)
	print("%s: %.2f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0 / n])
func _ready() -> void:
	for old in 2:
		var f: Figure = Figure.new() if old else Hero.new(); add_child(f); var n := "old " if old else "new "
		var l := Look.new(); ms(n + "first dress", 1, func(_i: int) -> void: f.wear(l))
		ms(n + "dress again", 30, func(i: int) -> void: l.v.top = i % 9; l.v.hat = i % 7; f.wear(l))
		ms(n + "other sex", 6, func(i: int) -> void: l.v.sex = i % 2; f.wear(l))
		f.queue_free()
		var list: Array[Other] = []
		for i in 4:
			var o := Other.new(0, "x"); if old: o.body.free(); o.body = Figure.new()
			add_child(o); var k := Look.new(); k.v.top_c = i; k.v.sex = i % 2; o.dress(k.pack()); list.append(o)
		for how: int in [1, 2, 3]:
			ms(n + "pose, " + ["", "over the ball", "walking", "in the buggy"][how], 200, func(i: int) -> void:
				var v := range(Other.SIZE).map(func(_i: int) -> float: return 0.0); v[Other.A] = i * .01; v[Other.HAND] = i * .01; v[Other.X] = i * .02
				var o := list[i % 4]; o.hear(Other.check({"r": 1.0, "h": float(how), "c": 6.0, "v": v})); o.v = o.news.v; o._pose(.02))
		if DisplayServer.get_name() != "headless":
			var cam := Camera3D.new(); add_child(cam); cam.current = true
			var we := WorldEnvironment.new(); we.environment = Environment.new(); add_child(we); var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; sun.rotation.x = -.8; add_child(sun)
			for i in 4: list[i].set_process(false); list[i].buggy.visible = false; list[i].ball.visible = false; list[i].body.position = Vector3.ZERO; list[i].visible = true; list[i].body.ease(i); list[i].body.position = Vector3(i - 1.5, -1, -4)
			var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
			for i in 60: await get_tree().process_frame
			var gpu := 0.0; for i in 60: await get_tree().process_frame; gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 60
			print(n, "four drawn: graphics card %.2f ms, draw calls %d, triangles %d" % [gpu, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			cam.free(); we.free(); sun.free()
		for o in list: o.queue_free()
		var g := Golfer.new(); add_child(g)
		if not old: var sw := Swing.new(); g.wear(l); ms("your own shadow, over the ball", 200, func(i: int) -> void: sw.a = i * .01; sw.hand = i * .01; g.shade.swing(6, sw, Vector3.ZERO, Vector3.FORWARD)); ms("your own shadow, walking", 200, func(i: int) -> void: g.shade.stand(i * .02, 0, 0, 0, i * .01))
		if not old: ms("your own arms", 6, func(i: int) -> void: l.v.top = i; g.wear(l)); var h := Held.new(); add_child(h); ms("card and rangefinder", 4, func(_i: int) -> void: h.wear(l)); h.free()
		g.free()
	get_tree().quit()