extends Node3D
## Takes a picture from anywhere on any course: godot tests/view.tscn -- <folder> <course> name=x,z,height,to x,to z,to height ...
## Heights are over the ground there. Add size=1600x900 for a larger one, contour for the net on the greens.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Course.use(int(a[1]))
	var size := Vector2i(960, 540); var net := 0.0
	for q in a.slice(2):
		if q.begins_with("size="): size = Vector2i(int(q.get_slice("=", 1).get_slice("x", 0)), int(q.get_slice("=", 1).get_slice("x", 1)))
		if q == "contour": net = 1
	get_window().mode = Window.MODE_WINDOWED; get_window().size = size
	var w := World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	var cam := Camera3D.new(); cam.fov = 62; cam.near = .06; cam.far = 9000 if Course.relief else 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	for q in a.slice(2):
		if not "," in q: continue
		var n := q.get_slice("=", 1).split_floats(",")
		cam.position = Vector3(n[0], Course.ground(n[0], n[1]) + n[2], n[1]); cam.look_at(Vector3(n[3], Course.ground(n[3], n[4]) + n[5], n[4]))
		w.follow(cam, Vector3(n[3], 0, n[4]), net)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + q.get_slice("=", 0) + ".png")
	get_tree().quit()
