extends Node
## Sends real mouse and key events through the window, to check the screens let them through. godot --headless tests/clicks.tscn
var g: Node3D
func ev(e: InputEvent) -> void:
	Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame; await get_tree().process_frame
func click(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; await ev(e)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; await ev(e)
func check(n: String, ok: bool) -> void: print("ok   " if ok else "FAIL ", n)
func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g)
	if OS.get_cmdline_user_args(): g.quality = 0; g._options(); g.world.visible = false
	for i in 5: await get_tree().process_frame
	g.scores.clear(); g.hole = 0; g.new_hole(); g.hud.offer(0); await get_tree().process_frame; var b: Button = g.hud._start_b.go; var k := get_window().content_scale_factor
	var at := (b.global_position + b.size / 2) * k
	print(get_window().size, " ", k, " button at ", at, " under it: ", get_viewport().gui_get_hovered_control())
	await click(at, true); await click(at, false); check("tee off button", g.phase == "aim")
	var mid := Vector2(get_window().size) / 2
	await click(mid, true); check("hold to step up", g.phase == "swing"); await click(mid, false); check("let go cancels", g.phase in ["back", "aim"])
	g.setup(); await key(KEY_Q); check("Q changes club", g.club == Ball.PUTTER); await key(KEY_Q, false)
	for q: Array in [[KEY_1, 0], [KEY_3, 1], [KEY_5, 4], [KEY_5, 2], [KEY_4, 3], [KEY_6, 5], [KEY_7, 6], [KEY_8, 7], [KEY_9, 8], [KEY_0, 9], [KEY_0, 10], [KEY_0, 11], [KEY_0, 12], [KEY_0, 9], [KEY_P, 13]]:
		await key(q[0]); check("key gives " + Ball.CLUBS[q[1]].n, g.club == q[1]); await key(q[0], false)
	await key(KEY_TAB); check("Tab opens card", g.held.card_up); await key(KEY_TAB, false)
	await key(KEY_ESCAPE); check("Esc closes card", not g.held.card_up and not g.paused); await key(KEY_ESCAPE, false)
	await key(KEY_ESCAPE); check("Esc opens menu", g.paused); await key(KEY_ESCAPE, false); await key(KEY_ESCAPE); check("Esc closes menu", not g.paused); await key(KEY_ESCAPE, false)
	await key(KEY_W); for i in 20: g.tick(.016)
	check("W walks", g.phase == "roam" and Vector2(g.vel).length() > 1); await key(KEY_W, false)
	await key(KEY_N); check("N opens the map", g.hud.chart.visible); await key(KEY_N, false); await key(KEY_N); await key(KEY_N, false)
	await key(KEY_G); check("G lifts the rangefinder", g.held.scope_up); await key(KEY_G, false); await key(KEY_G); await key(KEY_G, false); check("G lowers it", not g.held.scope_up)
	g.P.x = g.buggy.x - 1.5; g.P.z = g.buggy.z; await key(KEY_E); check("E gets in", g.phase == "drive"); await key(KEY_E, false); await key(KEY_E); check("E gets out", g.phase == "roam"); await key(KEY_E, false)
	g.phase = "done"; await click(mid, true); check("click plays again", g.phase == "fading")
	get_tree().quit()
