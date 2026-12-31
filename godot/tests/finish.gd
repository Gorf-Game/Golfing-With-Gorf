extends Node3D
## A friend's golfer with the club and the hands at given points of a swing (as a friend sends them), from the front and along the line. Pictures: godot tests/finish.tscn -- <folder> <club> <name> <a:hand,a:hand...> [<look as numbers, or -> [<how far the ground falls towards the ball, metres per metre>]]
func _ready() -> void:
	var o := OS.get_cmdline_user_args(); var list := Array(o[3].split(",")); var club := int(o[1])
	Course.use(0)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(260 * list.size(), 760)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("aebccb"); env.ambient_light_energy = .7
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .7, 0); add_child(sun)
	var h: Dictionary = Course.holes[0]
	var at := Vector2(h.tx, h.tz)
	if o.size() > 5: # the steepest there is up to that, on any hole
		var most := -1.0
		for i in 60000:
			var q: Dictionary = Course.holes[i % 18]
			var t := Vector2(lerpf(q.tx, q.gx, randf()), lerpf(q.tz, q.gz, randf())) + Vector2(randf_range(-60, 60), randf_range(-60, 60))
			if Course.is_wet(t.x, t.y) or Course.is_out(t.x, t.y): continue
			var fall := (Course.ground(t.x - .8, t.y) - Course.ground(t.x, t.y)) / .8 * signf(float(o[5]))
			if fall <= absf(float(o[5])) and fall > most: most = fall; at = t
		print("falls ", most)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 0); row.size = get_window().size; add_child(row)
	for i in list.size():
		var q: PackedStringArray = list[i].split(":"); var x := at.x; var z := at.y
		var p := Other.new(0, ""); add_child(p); p.set_process(false)
		var am := 0.0
		var v := [x, 0, z, am, 0, x, Course.ground(x, z) + .02, z, 900, 0, 900, 0, 0, float(q[0]), float(q[1]), 1, am, 0, x, z]
		p.news = {h = 1, c = club, hand = false, q = "", r = 1, hl = 0}; p.v = v; p.visible = true
		if o.size() > 4 and o[4] != "-": p.dress(Array(o[4].split(",")).map(func(s: String) -> float: return float(s)))
		for k in 40: p._pose(1.0 / 60)
		p._tag.visible = false; p._mark.visible = false; p.buggy.visible = false
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 0); row.add_child(col)
		for side in 2:
			var c := SubViewportContainer.new(); var sv := SubViewport.new(); sv.size = Vector2i(260, 380); c.add_child(sv); col.add_child(c)
			var cam := Camera3D.new(); sv.add_child(cam); cam.fov = 40
			var mid := Vector3(x - .45, Course.ground(x, z) + 1.05, z)
			cam.look_at_from_position(mid + (Vector3(4.0, .3, 0) if side == 0 else Vector3(0, .3, 4.0)), mid)
			cam.current = true
			await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image(); im.save_png("%s/%s_%d_%02d.png" % [o[0], o[2], side, i])
			sv.queue_free(); c.queue_free()
		p.free()
	get_tree().quit()
