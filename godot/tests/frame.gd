extends Node3D
## How long a frame takes to draw from three tees and three greens of a course, to compare one course with another on the same machine: godot tests/frame.tscn -- <course>
## On a software renderer the numbers are only good for that comparison.
func _ready() -> void:
	Course.use(int(OS.get_cmdline_user_args()[0]))
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(640, 360)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var w := World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	var cam := Camera3D.new(); cam.fov = 62; cam.near = .06; cam.far = 9000 if Course.relief else 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	var tees := []; var greens := []
	for i in range(0, 18, 6):
		var h: Dictionary = Course.holes[i]
		for near in 2:
			var a: Array = Course.along(h, h.length - 25 if near else 0.0)
			cam.position = Vector3(a[0], Course.ground(a[0], a[1]) + 1.7, a[1]); cam.look_at(Vector3(h.gx, Course.ground(h.gx, h.gz) + 1, h.gz))
			w.follow(cam, Vector3(h.gx, 0, h.gz), 0)
			for k in 2: await get_tree().process_frame
			var t := Time.get_ticks_usec()
			for k in 3: await get_tree().process_frame
			(greens if near else tees).append((Time.get_ticks_usec() - t) / 3000.0)
	var mean := func(l: Array) -> float: return l.reduce(func(x: float, y: float) -> float: return x + y) / l.size()
	print("%s: %.0f ms from the tees (%s), %.0f ms by the greens" % [Course.about.name, mean.call(tees), ", ".join(tees.map(func(x: float) -> String: return "%.0f" % x)), mean.call(greens)])
	get_tree().quit()
