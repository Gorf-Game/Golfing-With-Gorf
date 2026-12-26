extends Node
## Close pictures of golfers in the light of the character screen, for judging skin, cloth, hair, hats and hands.
## godot tests/closeup.tscn -- <folder> <file.json>, a list of [name, {what they wear}, turn, [x, y, z looked at], how wide the view is in metres, width, height, camera height (optional)]
## or with "hats" for every hat on every head of hair, from the side and from behind.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(320, 200)
	var hud := Hud.new(); add_child(hud); hud.start.visible = false
	var w := Wardrobe.new(hud); hud.add_child(w)
	w.open(Look.new()); w.set_process(false)
	var shots: Array = []
	if a[1] == "hats":
		for hat in Look.new().many("hat"):
			for hair in Look.new().many("hair"):
				for side: float in [1.57, -2.6]: shots.append(["hat%d_hair%d_%s" % [hat, hair, "side" if side > 0 else "back"], {hat = hat, hair = hair, hair_c = 4, glasses = 1 if side > 0 else 0, face = (hat + hair) % 12, hat_c = 5}, side, [0, 1.66, 0], .40, 220, 220])
	else: shots = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	var worn := {}
	for q: Array in shots:
		if q[1] != worn or w._t == 0:
			w.look = Look.new(); w.look.v.merge(q[1], true)
			for k: String in q[1]: w.look.v[k] = int(q[1][k])
			w.figure.wear(w.look); worn = q[1]
		w._view.size = Vector2i(int(q[5]), int(q[6]))
		w.turn = q[2]; w._t = 1.0; w._process(0.0); w._view.size = Vector2i(int(q[5]), int(q[6]))
		var at := Vector3(q[3][0], q[3][1], q[3][2])
		var far: float = q[4] * q[6] / q[5] / tan(deg_to_rad(15)) * .5
		w._cam.position = at + Vector3(0, q[7] if q.size() > 7 else far * .05, far); w._cam.look_at(at)
		for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		w._view.get_texture().get_image().save_png("%s/%s.png" % [a[0], q[0]])
	get_tree().quit()
