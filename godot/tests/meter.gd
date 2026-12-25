extends Node
## The frame rate counter: F3 and the menu switch it, it is remembered, and it counts. Needs a window. godot tests/meter.tscn    With -- <folder> it also takes pictures.
var bad := 0
func fail(good: bool, what: String) -> void:
	print("ok   " if good else "FAIL ", what)
	if not good: bad += 1
func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame
func snap(n: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty(): return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a[0] + "/meter_" + n + ".png")
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.counting = false; g.quality = 0; g._options()
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660); g._scale()
	g._menu("go"); fail(not g.hud.meter.visible, "off to begin with")
	await key(KEY_F3); fail(g.hud.meter.visible and g.counting, "F3 shows it")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 9000 and not "fps" in g.hud.meter.text: await get_tree().process_frame
	fail("fps" in g.hud.meter.text, "it counts: " + g.hud.meter.text)
	var c := ConfigFile.new(); c.load("user://settings.cfg"); fail(c.get_value("game", "fps") == true, "it is remembered")
	await snap("play"); g.pause(true); await get_tree().process_frame; await get_tree().process_frame; await snap("menu")
	var b: Button = g.hud._menu_b.fps; fail(b.text == "Frame rate counter: on (F3)", b.text)
	b.pressed.emit(); fail(not g.hud.meter.visible, "the menu hides it")
	fail(Meter.say(143.7, 4.26, 1.1, 9.2) == "144 fps    graphics card 4.3 ms    processor 1.1 ms    slowest frame 9 ms", "the words")
	print("problems: ", bad); get_tree().quit()
