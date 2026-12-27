extends Node
## The loading screen on the way into a round and back to the title screen: that it is there, keeps what you press from the game, waits for a group, and goes. godot --headless tests/loading.tscn [-- <folder for pictures, in a window>]
## tests/loading.sh has two copies of it go into a round together
var bad := 0
var most := 0.0 ## the furthest the bar was seen
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func game() -> Node3D: return get_tree().current_scene
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(name_: String) -> void:
	var a := OS.get_cmdline_user_args()
	if not a: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], name_])
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
## Until it has gone, or how long that took.
func gone() -> float:
	var t := Time.get_ticks_msec()
	while Loading.now.visible and Time.get_ticks_msec() - t < 60000: await get_tree().process_frame
	return (Time.get_ticks_msec() - t) / 1000.0
## One of two players: <server> <Ann, who hosts, or Bob, whose computer is slow> <code file>
func group(a: PackedStringArray) -> void:
	Net.server = a[0]; Net.ice = {}; var ann := a[1] == "Ann"
	get_tree().change_scene_to_file("res://main.tscn"); await wait(2)
	var g := game(); g.introduced = true; g.hud.nick.text = a[1]; g._name = a[1]; g.scores.assign([5]); g.hole = 1; g.new_hole()
	if not ann: g.party.began.connect(func() -> void: OS.delay_msec(4000))
	while not ann and not FileAccess.file_exists(a[2]): await wait(.1)
	g.hud.join_game.emit("" if ann else FileAccess.get_file_as_string(a[2]), ann)
	while not g.party.net.up or not g.party.g: await wait(.1)
	if ann:
		await g.change_course(2); fail(not Loading.up(), "none over the lobby")
		var f := FileAccess.open(a[2] + "~", FileAccess.WRITE); f.store_string(g.party.code); f.close(); DirAccess.rename_absolute(a[2] + "~", a[2])
		while g.party.g.pl.size() < 2: await wait(.1)
		await wait(.5); g._menu("start_game")
	while not g.party.on: await get_tree().process_frame
	fail(Loading.up() and Loading.now.title == Courses.ALL[2].name and Loading.now.line == "Playing with " + ("Bob" if ann else "Ann"), "%s: %s, %s" % [a[1], Loading.now.title, Loading.now.line])
	if ann: await wait(1.5); fail(Loading.up() and Loading.now._waiting() == "Waiting for Bob to load the course", "Ann: " + Loading.now._waiting())
	while Loading.up(): await get_tree().process_frame
	fail(g.party.missing().is_empty() and g.phase in ["aim", "roam"], "%s: it goes once both are there (%s, %s)" % [a[1], g.phase, g.party.missing()]); await wait(.3); fail(g.hud.big.text == "Play away", a[1] + ": and then you are told how you play")
	if ann: await wait(1); g._menu("title")
	else: while g.phase != "menu" and g.party.on and g.party.players: await wait(.1)
	if not ann: g._menu("title")
	fail(Loading.up() and Loading.now.line == "Back to the main menu", a[1] + ": it is there on the way back"); await wait(.1); await gone()
	fail(game() != g and game().phase == "menu" and not game().party.net and game().rounds[0].scores == [5], a[1] + ": out of the group, with a round of your own as it was")
	print("%s problems: %d" % [a[1], bad]); get_tree().quit()

func _ready() -> void:
	if get_tree().current_scene == self: # the game replaces this scene, so the test goes on beside it
		var d := Node.new(); d.set_script(get_script()); get_tree().root.add_child.call_deferred(d); return
	Loading.on = true
	if OS.get_cmdline_user_args() and OS.get_cmdline_user_args()[0].begins_with("ws"): await group(OS.get_cmdline_user_args()); return
	get_tree().root.mode = Window.MODE_WINDOWED; get_tree().root.size = Vector2i(1600, 900)
	get_tree().change_scene_to_file("res://main.tscn"); await wait(2)
	var g := game(); g.introduced = true
	fail(not Loading.up(), "none on the way to the first title screen")
	g._play_course(6, true)
	fail(Loading.up() and Loading.now.line.ends_with("hole 1") and Loading.now.title == Courses.ALL[6].name, "it is there at once: %s, %s" % [Loading.now.title, Loading.now.line])
	while Course.id != 6: await get_tree().process_frame
	fail(g.phase == "aim" and Loading.up() and not g._building, "the course is up, behind it"); most = Loading.now._bar; fail(most > .9, "and the bar got there with it (%.2f)" % most)
	await get_tree().process_frame; key(KEY_ESCAPE); await get_tree().process_frame; key(KEY_ESCAPE, false); fail(not g.paused, "what you press does not reach the game")
	await snap("into"); var took := await gone(); fail(took < 30 and not get_tree().root.disable_3d and is_instance_valid(g) and g.phase == "aim", "it goes, after %.1f s" % took)
	key(KEY_ESCAPE); await get_tree().process_frame; key(KEY_ESCAPE, false); fail(g.paused, "and then the keys work"); await snap("after")
	g.scores.assign([4, 4]); g.hole = 2; g.new_hole(); g.strokes = 1; g.ball.x += 3; g.in_hand = false
	g._menu("title"); fail(Loading.up() and Loading.now.line == "Back to the main menu", "it is there on the way back"); await get_tree().process_frame; await get_tree().process_frame; await snap("back"); await gone()
	fail(game() != g and game().phase == "menu" and game().hud.start.visible, "back on the title screen"); g = game(); await snap("title")
	g._menu("go"); fail(Loading.up() and Loading.now.line.ends_with("hole 3"), "carrying on: " + Loading.now.line); took = await gone(); fail(took >= Loading.LEAST * .9, "long enough to be seen (%.1f s)" % took)
	g._building = true; g.scores.assign([9]); g._save(); g._building = false; var c := ConfigFile.new(); c.load("user://settings.cfg"); fail(c.get_value("course_6", "scores") == [4, 4], "closing the game while a course is put up leaves your rounds alone")
	Loading.cover(get_tree(), 9, Courses.ALL[9].name, "Playing with Bob and Cat"); var late := [true]; Loading.now.hold = func() -> String: return "Waiting for Bob to load the course" if late[0] else ""
	await wait(3); fail(Loading.up(), "it waits for a friend"); await snap("group"); late[0] = false; await gone()
	Loading.cover(get_tree(), 9, "", ""); Loading.now.hold = func() -> String: return "Waiting for Bob to load the course"
	took = await gone(); fail(took > Loading.GROUP and took < Loading.GROUP + 15, "but not for ever (%.1f s)" % took)
	for s: Vector2i in [Vector2i(1000, 640), Vector2i(2560, 1080)]: get_tree().root.size = s; await wait(.3); Loading.cover(get_tree(), 10, Courses.ALL[10].name, "Endless evening, hole 18"); await wait(.4); await snap("size-%d" % s.x)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	print("problems: ", bad); get_tree().quit()
