extends Node
## Changes between the courses on the title screen: each keeps a round of its own, over a restart too, and a round from before there were several is still there. godot --headless tests/courses.tscn
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func game() -> Node3D: return get_tree().current_scene
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	if get_tree().current_scene == self: # the game replaces this scene, so the test goes on beside it
		var d := Node.new(); d.set_script(get_script()); get_tree().root.add_child.call_deferred(d); return
	var c := ConfigFile.new() # as build 17 left it: on the fifth, two strokes played
	var old: Dictionary = Course.holes[4]
	var at := Course.along(old, old.length * .9)
	c.set_value("game", "scores", [4, 3, 5, 6]); c.set_value("game", "mid", [4, 2, at[0], at[1]]); c.set_value("game", "totals", [80, 91])
	c.set_value("course_3", "scores", [4, 5]); c.set_value("course_3", "mid", [2, 1, 0.0, 0.0]); c.set_value("course_3", "totals", [90]) # from before Pinebloom was laid out anew
	c.save("user://settings.cfg")
	get_tree().change_scene_to_file("res://main.tscn"); await wait(3)
	var g := game()
	fail(Course.id == 0 and g.scores == [4, 3, 5, 6] and g.strokes == 2 and absf(g.ball.x - at[0]) < .01 and g.totals == [80, 91], "the round from build 17 is still there")
	fail(g.hud._start_b.go.text == "Carry on at hole 5", g.hud._start_b.go.text)
	for i: int in Courses.played():
		var t := Time.get_ticks_msec()
		g.hud.course_list.cards[i].pressed.emit(); await wait(.3)
		while g._moving: await wait(.1)
		print("     course %d in %d ms" % [i, Time.get_ticks_msec() - t])
		var par := 0; for h: Dictionary in Course.holes: par += h.par
		fail(g.world.find_children("*", "MultiMeshInstance3D", true, false).filter(func(o: MultiMeshInstance3D) -> bool: return o.layers == World.GRASS).all(func(o: MultiMeshInstance3D) -> bool: return o.custom_aabb.encloses(AABB(Vector3(Course.X0, -20, Course.Z0), Vector3(Course.X1 - Course.X0, 60, Course.Z1 - Course.Z0)))), "grass wherever you stand and look")
		fail(Course.id == i and par == (70 if Course.about.name == "Skerneside" else 71 if Course.about.name in ["Emberrock", "Greyspire", "Heatherdune", "Northlight", "Shearwater"] else 72) and Course.holes.size() == 18 and g.hud.course_list.cards.map(func(b: Button) -> bool: return b.button_pressed).count(true) == 1 and g.hud.course_list.cards[i].button_pressed, "on %s: %s" % [Course.about.name, g.hud.start.get_child(0).get_child(1).text])
		if i: fail(g.scores.is_empty() and g.strokes == 0 and g.totals == ([90] if i == 3 else []) and g.hud._start_b.go.text == "Tee off", "with a clean card" if i != 3 else "a round part played on the old holes is dropped, the finished ones are kept")
		if i: g._menu("go"); await wait(.5); g.scores.assign([3 + i]); g.hole = 1; g.new_hole(); g._menu("title"); await wait(3); g = game(); fail(Course.id == i and g.scores == [3 + i] and g.hud._start_b.go.text == "Carry on at hole 2", "left part way, and it comes back to the same course")
	g.hud.course_list.cards[0].pressed.emit(); await wait(2)
	fail(Course.id == 0 and g.scores == [4, 3, 5, 6] and g.strokes == 2 and g.totals == [80, 91], "and the first course's round is as it was")
	for i: int in Courses.played().slice(1): g.hud.course_list.cards[i].pressed.emit(); await wait(2); fail(g.scores == [3 + i], "so is the one on " + Course.about.name)
	g.hud.course_list.cards[1].pressed.emit(); g.hud.course_list.cards[0].pressed.emit(); await wait(3); fail(Course.id == 1 and g.hud.course_list.cards[1].button_pressed, "a second press while one is being put up changes nothing")
	g._menu("courses"); var offers := []
	for i: int in Courses.played():
		g.hud.course_list.cards[i].pressed.emit(); await wait(.3)
		while g._moving: await wait(.1)
		offers.append(g.hud.pick_on.text if g.hud.pick_on.visible else "")
	fail(g.hud.picker.visible and offers == ["Carry on at hole 5"] + Courses.played().slice(1).map(func(_i: int) -> String: return "Carry on at hole 2"), "the course screen offers every round")
	g.hud.course_list.cards[2].pressed.emit(); await wait(3); g.hud.pick_on.pressed.emit(); await wait(3); fail(Course.id == 2 and g.phase == "aim" and g.hole == 1 and g.scores == [5], "carries on with the third")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	print("problems: ", bad); get_tree().quit()
