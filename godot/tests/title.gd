extends Node
## Leaves a round part way for the title screen and carries on, and checks an update that comes out meanwhile is found. godot --headless tests/title.tscn -- --update-from=<address that serves latest.json>
## Started by tests/title.sh, which publishes the update when this says "waiting".
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func game() -> Node3D: return get_tree().current_scene
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	if get_tree().current_scene == self: # the game replaces this scene, so the test goes on beside it
		var d := Node.new(); d.set_script(get_script()); get_tree().root.add_child.call_deferred(d); return
	get_tree().change_scene_to_file("res://main.tscn"); await wait(3)
	var g := game()
	fail(g.hud._check.visible, "there is a button to check for updates"); g.hud._check.pressed.emit(); fail(g.hud._check.disabled and g.hud.news.text.ends_with("checking..."), "it says it is checking"); await wait(1.5)
	fail(not g.hud._check.disabled and g.hud.news.text.contains("Could not check"), "nothing to be found: " + g.hud.news.text)
	fail(Party.tidy_code("the code is KTRW, hurry") == "KTRW" and Party.tidy_code(" ktrw ") == "KTRW" and Party.tidy_code("Code: ABCD") == "ABCD" and Party.tidy_code("ab1c") == "ABC", "a code is found in a pasted message")
	g._menu("fresh"); await wait(1)
	g.scores.assign([4, 5]); g.hole = 2; g.new_hole(); g.strokes = 2; g.in_hand = false
	var h: Dictionary = Course.holes[2]; var p := Course.along(h, h.length * .5); g.ball.x = p[0]; g.ball.z = p[1]; g.setup(); g.pause(true)
	fail(not g.hud._menu_b.update.visible, "no update offered yet"); fail(g.hud._menu_b.title.visible, "the menu has Quit to main menu")
	print("waiting"); await wait(3)
	g._menu("title"); await wait(3); var n := game()
	fail(n != g and n.phase == "menu" and n.hud.start.visible, "back on the title screen")
	fail(n.hud._start_b.go.text == "Carry on at hole 3" and n.hud._start_b.fresh.visible, "offers to carry on: " + n.hud._start_b.go.text)
	fail(Update.state == "ready" and n.hud.fetch.visible, "the new build was found without closing the game: " + Update.state)
	n._menu("go"); await wait(.5)
	fail(n.strokes == 2 and n.hole == 2 and Vector2(n.ball.x - p[0], n.ball.z - p[1]).length() < .01 and not n.in_hand, "same ball, same strokes")
	n.pause(true); fail(n.hud._menu_b.update.visible, "and it can be started from the menu too"); n.pause(false)
	n.ball.moving = true; n.from = Vector2(p[0], p[1]); n.ball.x += 50; n.strokes = 3; n._menu("title"); await wait(3); n = game()
	fail(n.strokes == 3 and absf(n.ball.x - p[0]) < .01, "leaving with the ball in the air costs the stroke")
	n._menu("fresh"); await wait(1); fail(n.hole == 0 and n.strokes == 0 and n.in_hand and n.scores.is_empty(), "a new round starts clean")
	n._menu("title"); await wait(2); fail(game().hud._start_b.go.text == "Tee off", "nothing to carry on")
	n = game(); n._menu("fresh"); await wait(1); n.scores.assign([4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]); n.hole = 17; n.new_hole(); n.strokes = 4; n.phase = "wait"; n._holed(); await wait(2)
	fail(n.hud.round_end.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the page after the round, with the pointer free"); n.hud.round_end.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Exit to main menu")[0].pressed.emit(); await wait(3)
	fail(game() != n and game().phase == "menu" and game().hud._start_b.go.text == "Tee off", "its button leads to the title screen, with nothing left to carry on"); n = game(); n._menu("fresh"); await wait(1); n._menu("title"); await wait(2)
	for arg in OS.get_cmdline_user_args(): # with a matchmaking server: leaving a group keeps your own round
		if not arg.begins_with("ws://"): continue
		Net.server = arg; Net.ice = {}; n = game(); n._menu("go"); n.strokes = 4; n.in_hand = false; n.ball.x = 5; n.ball.z = -110; n._menu("title"); await wait(2); n = game()
		n.party.start("Ann", "", true); await wait(4); n._menu("start_game"); await wait(2)
		fail(n.party.on and n.strokes == 0, "playing in a group"); n.strokes = 1; n.pause(true); fail(n.hud._menu_b.title.text.begins_with("Leave the group"), "the menu says it leaves the group")
		n._menu("title"); await wait(3); n = game(); fail(n.phase == "menu" and not n.party.net and n.strokes == 4 and absf(n.ball.z + 110) < .01, "out of the group, and your own round is still there")
	print("problems: ", bad); get_tree().quit()
