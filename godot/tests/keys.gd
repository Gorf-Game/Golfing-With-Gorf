extends Node
## Changes keys on the Controls screen and checks the game obeys the new ones, the hints name them and they are saved. godot --headless tests/keys.tscn   With -- <folder> in a window it also takes pictures.
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame
func tap(k: Key) -> void: await key(k); await key(k, false)
func choose(what: String, k: Key) -> void: g.hud.controls.keys[what].pressed.emit(); await tap(k)
func snap(n: String) -> void:
	var a := OS.get_cmdline_user_args()
	if not a: return
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	if OS.get_cmdline_user_args(): get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 800); g._scale(); g.quality = 0; g._options()
	var c: Controls = g.hud.controls
	await snap("keys_title"); g._menu("keys"); fail(c.visible, "opens from the title screen"); await snap("keys")
	fail(c.keys.values().all(func(b: Button) -> bool: return b.text != ""), "every key has a name"); fail(c.keys.jump.text == "Space" and c.keys.card.text == "Tab" and c.keys.run.text == "Shift", "Space, Tab, Shift")
	await choose("map", KEY_V); fail(Keys.now.map == KEY_V and c.keys.map.text == "V", "map is V")
	await choose("call", KEY_F); fail(Keys.now.call == KEY_F and Keys.now.go == KEY_B, "taking F from another swaps the two: " + c._said.text)
	await choose("ride", KEY_Q); fail(Keys.now.ride == KEY_Q and Keys.now.prev == KEY_Q, "driving and club keys may be the same")
	await choose("card", KEY_ENTER); fail(Keys.now.card == KEY_ENTER, "Enter can be chosen"); await choose("jump", KEY_CTRL); fail(Keys.now.jump == KEY_CTRL, "so can Ctrl")
	await choose("map", KEY_5); fail(Keys.now.map == KEY_V and c._asking == "map", "a number is refused: " + c._said.text); await snap("keys_ask"); await tap(KEY_ESCAPE); fail(c._asking == "" and c.visible and Keys.now.map == KEY_V, "Esc leaves the key alone")
	await choose("ride", KEY_Z); await choose("spin", KEY_E); fail(Keys.now.spin == KEY_E and Keys.now.next == KEY_C, "and swaps with a club key: " + c._said.text)
	await choose("ride", KEY_E); fail(Keys.now.ride == KEY_E and Keys.now.spin == KEY_E, "one for walking and one for a shot may share a key"); await choose("shot", KEY_E); fail(Keys.now.shot == KEY_E and Keys.now.spin == KEY_X, "no two that count at once do"); await choose("spin", KEY_E); await choose("shot", KEY_X)
	for a: String in Keys.ALL:
		for b: String in Keys.ALL: if a < b and Keys.now[a] == Keys.now[b] and Keys.ALL[a][2] & Keys.ALL[b][2]: fail(false, a + " and " + b + " share a key")
	await tap(KEY_ESCAPE); fail(not c.visible and g.phase == "menu", "Esc closes the screen")
	fail("{" not in g.hud._how.text + g.hud._cheat.text and "V for the full map" in g.hud._how.text, "the hints name the new keys")
	# in the game
	g._menu("go"); for i in 5: g.tick(.016)
	await tap(KEY_M); fail(not g.hud.chart.visible, "M no longer opens it"); await tap(KEY_V); fail(g.hud.chart.visible, "V opens the map"); await tap(KEY_V)
	await tap(KEY_ENTER); fail(g.held.card_up, "Enter takes out the card"); await tap(KEY_ENTER)
	await key(KEY_CTRL); fail(g.phase == "swing", "Ctrl steps up to the ball"); await key(KEY_CTRL, false)
	g.setup(); await tap(KEY_5); fail(g.club == 4, "the number keys still pick clubs"); await tap(KEY_C); fail(g.club == 5, "C is the next club")
	g.pause(true); await get_tree().process_frame; await snap("keys_menu"); g._menu("keys"); await choose("forward", KEY_I); await tap(KEY_ESCAPE); fail(g.paused and not c.visible, "Esc goes back to the menu"); g.pause(false)
	g.roam(false); var p: Vector3 = g.P; await key(KEY_I); for i in 40: g._stroll(.016)
	fail((g.P - p).length() > 1, "I walks forward"); await key(KEY_I, false)
	# saved
	Keys.reset(); g._load(); fail(Keys.now.map == KEY_V and Keys.now.forward == KEY_I and Keys.now.jump == KEY_CTRL, "they are saved")
	var f := ConfigFile.new(); f.set_value("keys", "map", "nonsense"); f.set_value("keys", "go", KEY_1); Keys.from(f); fail(Keys.now.map == KEY_M and Keys.now.go == KEY_F, "a damaged file does no harm")
	f = ConfigFile.new(); f.set_value("keys", "map", KEY_N); f.set_value("keys", "mute", KEY_M); Keys.from(f); fail(Keys.now.map == KEY_M and Keys.now.mute == KEY_N, "keys saved before build 32: the map moves to M")
	Keys.now.map = KEY_N; Keys.now.mute = KEY_M; Keys.to(f); Keys.from(f); fail(Keys.now.map == KEY_N and Keys.now.mute == KEY_M, "and changing it back holds")
	f = ConfigFile.new(); f.set_value("keys", "map", KEY_V); f.set_value("keys", "mute", KEY_M); Keys.from(f); fail(Keys.now.map == KEY_V and Keys.now.mute == KEY_M, "a key you chose yourself stays")
	Keys.reset(); c.open(); await choose("map", KEY_V); c.find_children("*", "Button", true, false)[-2].pressed.emit(); fail(Keys.ALL.keys().all(func(k: String) -> bool: return Keys.now[k] == Keys.ALL[k][1]) and c.keys.map.text == "M", "reset puts them all back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	g.quality = 0; g._options(); fail(not g.world.sun.shadow_enabled, "low graphics draw no shadows"); g.quality = 1; g._options(); fail(g.world.sun.shadow_enabled, "medium graphics do")
	print("problems: ", bad); get_tree().quit()
