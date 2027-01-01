extends Node3D
## Pictures of the light on a course, and how long the graphics card takes over each, as on Quality High: godot tests/light.tscn -- <folder> <course> [size=2560x1440] [quality=2]
## From a tee with the sun on the left, one towards the sun, one with it behind you, a fairway and a green.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Course.use(int(a[1]))
	var size := Vector2i(2560, 1440); var quality := 2
	for q in a.slice(2):
		if q.begins_with("size="): size = Vector2i(int(q.get_slice("=", 1).get_slice("x", 0)), int(q.get_slice("=", 1).get_slice("x", 1)))
		if q.begins_with("quality="): quality = int(q.get_slice("=", 1))
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	get_window().mode = Window.MODE_WINDOWED; get_window().borderless = true; get_window().size = size; get_window().position = Vector2i.ZERO
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var w := World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	var v := get_viewport(); v.msaa_3d = Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if quality > 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	(w.env.sky.sky_material as ShaderMaterial).set_shader_parameter("steps", [20, 40, 60][quality]); w.mirrors = quality; w.shadows(quality > 0)
	RenderingServer.directional_shadow_atlas_set_size(4096 if quality else 2048, true)
	var rid := v.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true)
	var cam := Camera3D.new(); cam.fov = 62; cam.near = .06; cam.far = 9000 if Course.relief else 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	var s := Vector2(w.sun_dir.x, w.sun_dir.z).normalized()
	var best := {into = [-2.0, 0], side = [-2.0, 0], away = [-2.0, 0]}
	for i in 18:
		var h: Dictionary = Course.holes[i]; var p: Array = Course.along(h, 0.0); var d := (Vector2(h.gx, h.gz) - Vector2(p[0], p[1])).normalized().dot(s)
		for q: Array in [["into", d], ["side", -absf(d)], ["away", -d]]: if q[1] > best[q[0]][0]: best[q[0]] = [q[1], i]
	var views := []
	for k: String in best: views.append([k, best[k][1], 0.0])
	var mid: Dictionary = Course.holes[best.side[1]]
	views.append(["fairway", best.side[1], mid.length * .5]); views.append(["green", best.away[1], Course.holes[best.away[1]].length - 22])
	for q: Array in views:
		var h: Dictionary = Course.holes[q[1]]; var p: Array = Course.along(h, q[2])
		cam.position = Vector3(p[0], Course.ground(p[0], p[1]) + 1.7, p[1]); var to := Vector3(h.gx, Course.ground(h.gx, h.gz) + 1, h.gz)
		cam.look_at(to)
		w.follow(cam, Vector3(h.gx, 0, h.gz), 0)
		for i in (8 if "quick" in a else 30): await get_tree().process_frame
		var gpu := 0.0; var t := Time.get_ticks_usec()
		if not "quick" in a: for i in 150: await get_tree().process_frame; gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		if not "quick" in a: print("%s %s hole %d: %.2f ms a frame, %.2f ms on the graphics card" % [Course.about.name, q[0], q[1] + 1, (Time.get_ticks_usec() - t) / 150000.0, gpu / 150])
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], Course.about.name, q[0]], .93)
	get_tree().quit()
