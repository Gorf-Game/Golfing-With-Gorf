extends Node
## With the putter, nothing of you may be between your eyes and the club's head or the ball: both hands, all sizes, the whole stroke.
## godot --headless tests/putting.tscn, or with "-- <folder>" in a window for pictures too.
var a := OS.get_cmdline_user_args()
var g: Node3D
var bad := 0
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)

func meshes(of: Array) -> Array:
	var list := []
	for n: Node3D in of:
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m.mesh: list.append([m, m.mesh.generate_triangle_mesh()])
	return list

## The share of the head and the ball that you cannot see.
func covered(over: Array) -> float:
	var eye: Vector3 = g.cam.global_position
	var points: Array[Vector3] = []
	var head: Node3D = g.me.heads[g.club]
	for m: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		var v: PackedVector3Array = m.mesh.get_faces()
		for i in range(0, v.size(), maxi(1, v.size() / 40)): if v[i].y < .05: points.append(m.global_transform * v[i])
	if not g.sw.done: points.append(g.ball.pos())
	var hid := 0
	for p in points:
		for o: Array in over:
			var inv: Transform3D = (o[0] as Node3D).global_transform.affine_inverse()
			if (o[1] as TriangleMesh).intersect_segment(inv * eye, inv * p): hid += 1; break
	return float(hid) / points.size()

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	if a:
		RenderingServer.render_loop_enabled = false
		get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660); g._scale(); g.quality = 1; g._options()
	for lefty in 2:
		for size: Array in [[23, 10], [0, 0], [0, 20], [46, 0], [46, 20]]:
			var l := Look.new(); l.v.height = size[0]; l.v.weight = size[1]; l.v.lefty = lefty
			g.outfit = l; g.me.wear(l); g.sw.way = -1.0 if lefty else 1.0
			g._timers.clear(); g.strokes = 0; g.phase = "aim"; g.ball.moving = false; g.in_hand = false; g.sw.done = false; g.ball.x = 45; g.ball.z = -322; g.setup(); t(30)
			if not Ball.CLUBS[g.club].putt: bad += 1; print("FAIL no putter")
			g.press(); t(90)
			var over := meshes(g.me.arms + g.me.hands)
			var worst := 0.0
			var on_screen: bool = g.cam.is_position_in_frustum(g.me.heads[g.club].global_position)
			for n in 60:
				if n % 12 == 0: worst = maxf(worst, covered(over))
				if a and n in [0, 40] and size[0] != 0: await snap("putt_%d_%d_%d_%d" % [lefty, size[0], size[1], n])
				if g.sw.a < .55: g.move(4 * g.sw.way, 0)
				t(1)
			if worst > 0 or not on_screen or over.size() < 4: bad += 1
			print("%s %s, height %d, weight %d: %.0f%% of the putter head or ball covered, back to %.2f" % ["ok  " if worst == 0 and on_screen else "FAIL", "left" if lefty else "right", size[0], size[1], worst * 100, g.sw.a])
	print("problems ", bad); get_tree().quit()

func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
