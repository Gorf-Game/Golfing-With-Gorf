extends Node3D
## The hands of HeroArm by themselves, large: man above, woman below; grip, pinch, hold; seen from the front and from behind. godot tests/hands.tscn -- <file>
func _ready() -> void:
	get_window().size = Vector2i(1500, 900)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color.WHITE; env.ambient_light_energy = .6
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .5, 0); add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = .9; cam.position.z = 3; add_child(cam)
	for s in 2:
		var l := Look.new(); l.v.sex = s; l.v.glove = 0; if s: l.v.face = 12; l.v.hair = 10
		var x := 0
		for pose: String in ["grip", "pinch", "hold"]:
			for back in 2:
				var n := Node3D.new(); add_child(n); n.position = Vector3(-.62 + .25 * x, .22 - .44 * s, 0); n.rotation.y = PI * back; x += 1
				var w := HeroArm.hand(n, pose, l, false)
				var arm := Node3D.new(); n.add_child(arm); var to := (Figure.UP_ARM).normalized() if pose == "grip" else (Vector3(.118, -.142, .110) - Vector3(.0849, -.0814, .0572)).normalized()
				arm.transform = HeroArm.along(w.origin + to, w); HeroArm.bend(n, arm.transform); HeroArm.arm(arm, l, false)
				var c := MeshInstance3D.new(); c.mesh = Golfer.tube(.012, .012, .3) if pose == "grip" else null; n.add_child(c)
				if back == 0: print(s, " ", pose, " wrist ", w.origin, " knuckle ", HeroArm._models[s]._pos["middle_01_r"], " thumb ", HeroArm._models[s]._pos["thumb_04_leaf_r"], " index ", HeroArm._models[s]._pos["index_04_leaf_r"], " k ", HeroArm._models[s]._k)
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); HeroArm.free_models(); get_tree().quit()