extends Node
## The line behind a perfect shot has a faint blue glow with stars on it, and no other shot has: godot --headless tests/tracer.tscn    With -- <folder> in a window it takes pictures of a perfect drive.
var g: Node3D
var bad := 0
var a := OS.get_cmdline_user_args()
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func snap(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
## off: how far off line, in metres.
func hit(club: int, speed: float, off: float) -> void:
	g._timers.clear(); g.hole = 0; g.new_hole(); g.phase = "aim"; g.ball.moving = false; g.in_hand = false; g.setup(); g.set_club(club)
	for i in 30: g.tick(1.0 / 60)
	g.phase = "swing"; g.sw.top = g.sw.max_back(); g.sw.rate = speed; g.sw.off = off; g.sw.done = true; g._impact()
func fly(frames: int) -> void: for i in frames: g.tick(1.0 / 60)
func _ready() -> void:
	seed(3); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.introduced = true; g.hole = 0; g.new_hole(); g._menu("go"); g.sw.learns = false
	if a:
		get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
		for q: Array in [["perfect", 1.0]]:
			for follow in [true, false]:
				g.chasing = follow; seed(5); hit(0, q[1], 0); fly(70); await snap("%s_%s_1" % [q[0], "chase" if follow else "stay"]); fly(80); await snap("%s_%s_2" % [q[0], "chase" if follow else "stay"])
		get_tree().quit(); return
	for q: Array in [["a perfect drive", 0, 1.0, 0.0, true], ["a perfect 7 iron", Ball.IRON_7, 1.0, 0.0, true], ["a drive at 90%", 0, .9, 0.0, false], ["a slice", 0, 1.0, .05, false], ["a putt", Ball.PUTTER, 1.0, 0.0, false]]:
		hit(q[1], q[2], q[3]); fly(60)
		fail((g._glow.mesh != null) == q[4], "%s has %s" % [q[0], "the glow" if q[4] else "none"])
		if q[4]:
			var seen := [] # they twinkle, so look a few times
			for i in 20:
				fly(3); var kinds: PackedVector2Array = g._glow.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]; var n := 0
				for k in kinds: n += int(k.x)
				seen.append(n / 6)
			fail(seen.min() > 0 and seen.min() < seen.max(), "  and stars that twinkle: %s, over a line of %.0f m" % [seen, g._path[0].distance_to(g._path[-1])])
			var t := Time.get_ticks_usec(); for i in 50: g._draw_trail()
			print("  drawing the line takes %.2f ms" % ((Time.get_ticks_usec() - t) / 50000.0))
	hit(0, 1, 0); fly(30); g.setup(); g.tick(1.0 / 60); fail(g._glow.mesh == null, "gone when you step up to the next shot")
	print("problems: ", bad); get_tree().quit()
