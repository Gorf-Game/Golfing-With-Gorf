extends Node3D
## Takes pictures of the course from a few places. godot tests/look.tscn -- <folder> [names]
const VIEWS := {tee = [Vector3(0, 9.9, 2.7), Vector3(-5, 5, -60)], fairway = [Vector3(5, 0, -120), Vector3(45, 6, -330)], lake = [Vector3(20, 0, -150), Vector3(80, 0, -215)],
	green = [Vector3(38, 0, -314), Vector3(48, 5.4, -333)], house = [Vector3(-10, 0, 30), Vector3(-22, 10, 72)], third = [Vector3(207, 0, -360), Vector3(180, 6, -250)], fifth = [Vector3(326, 0, -449), Vector3(470, 5, -412)],
	cup = [Vector3(1, 0, 2), Vector3.ZERO], shore = [Vector3(1, 0, 3), Vector3.ZERO], splash = [Vector3(1, 0, 3), Vector3.ZERO],
	bunker = [Vector3(1, 0, 1), Vector3.ZERO], gravel = [Vector3(1, 0, 1), Vector3.ZERO], sky = [Vector3(40, 0, 190), Vector3(-62, 60, 128)],
	path = [Vector3(1, 0, 1), Vector3(0, 0, 0)], tenth = [Vector3(-79, 0, 31), Vector3(-95, 8, -100)], above = [Vector3(-150, 120, 330), Vector3(0, 0, -50)], last = [Vector3(40, 0, 190), Vector3(-62, 11, 128)]}
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	var w := World.new(); add_child(w)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(800, 480)
	print("built in ", Time.get_ticks_msec() - t0, " ms")
	w.set_wind(Vector2(2, 1))
	var cam := Camera3D.new(); cam.fov = 62; cam.near = .06; cam.far = 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	for v: String in VIEWS:
		if a.size() > 1 and not v in a: continue
		var p: Vector3 = VIEWS[v][0]
		var to: Vector3 = VIEWS[v][1]
		if v == "path": var way := Course.paths[2]; p = Vector3(way[60].x, 0, way[60].y); to = Vector3(way[90].x, Course.ground(way[90].x, way[90].y), way[90].y)
		if v == "cup": to = Vector3(Course.pin.x, Course.ground(Course.pin.x, Course.pin.y), Course.pin.y); p = to + Vector3(.35, .75, .55)
		if v in ["shore", "splash"]: p = Vector3(20, 0, -150); while Course.ground(p.x, p.z) > Course.WATER + .5: p += Vector3(.6, 0, -.65)
		if v == "shore": to = p + Vector3(60, .5, -66)
		if v == "splash": to = p + Vector3(6, 0, -6.6); to.y = Course.WATER
		if v == "gravel": var way := Course.paths[2]; p = Vector3(way[60].x, 0, way[60].y); to = p.lerp(Vector3(way[64].x, 0, way[64].y), .5); to.y = Course.ground(to.x, to.z)
		if v == "bunker":
			p = Vector3(38, 0, -314)
			for i in 4000:
				var q := Vector2(45, -330) + Vector2.from_angle(i * .1) * (12 + i * .005)
				if Course.surface(q.x, q.y) == "sand": to = Vector3(q.x, Course.ground(q.x, q.y), q.y); p = to + Vector3(3.5, 0, 4); p.y = 0; break
		if p.y == 0: p.y = Course.ground(p.x, p.z) + 1.66
		cam.position = p; cam.look_at(to); w.follow(cam, Vector3.ZERO, 1.0 if v == "green" else 0.0)
		if v == "splash":
			var f := Fx.new(); add_child(f); var on := Vector2(to.x, to.z); w.ring(on, 1.1); w.ring(on + Vector2(3, -3), .2); w.ring(on + Vector2(-3.5, 1), .25)
			f.touched.connect(func(q: Vector3) -> void: w.ring(Vector2(q.x, q.z), .12)); f.splash(Vector3(on.x, Course.WATER, on.y), Vector2(5, -5), 1.0)
			for i in 20: f.tick(1.0 / 60); w.water(1.0 / 60, p)
			await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a[0] + "/splash1.png")
			for i in 80: f.tick(1.0 / 60); w.water(1.0 / 60, p)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + v + ".png")
		print(v, " ", Time.get_ticks_msec() - t0)
	get_tree().quit()
