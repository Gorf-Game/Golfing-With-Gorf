extends Node
## The page after the last hole, alone and in a group of made-up friends. godot --headless tests/round_end.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var bad := 0
var to := ""
const O := [4, 3, 5, 6, 2, 4, 5, 3, 4, 5, 4, 3, 4, 7, 4, 3, 5]
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(secs: float) -> void:
	for i in int(secs * 60): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; g._unhandled_input(e)
func snap(n: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, n]); RenderingServer.render_loop_enabled = false
## A long putt drops on the last green.
func last_putt() -> void:
	g._timers.clear(); g.scores.assign(O); g.hole = 17; g.new_hole(); g.in_hand = false
	g._put_ball(Course.pin.x + 6, Course.pin.y); g.phase = "aim"; g.setup(); t(1)
	g.set_club(Ball.PUTTER); g.strokes = 4; g.phase = "wait"; g.from = Vector2(g.ball.x, g.ball.z); g.chase.on = true; g.chase.at = g.cam.position; g.ball.x = Course.pin.x; g._holed(); t(4)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options()
	g._menu("fresh"); t(1)
	var page: RoundEnd = g.hud.round_end
	fail(not page.visible, "no page while you play")
	last_putt()
	fail(g.phase == "done" and page.visible, "the page is there after the last hole")
	fail(g.hud.fade.modulate.a == 0, "and the screen has not stayed faded out"); fail(not g.held.card_up, "no second card in your hands")
	fail(page.card.players.size() == 1 and page.card.players[0].s.size() == 18, "with all your scores")
	fail(page.again.visible and page.again.text == "Play again" and not page.again.disabled, "you can play again")
	print("     ", page._title.text, " | ", page._text.text, " | ", page.card.shots, " | ", page.card.foot); await snap("alone")
	key(KEY_SPACE); key(KEY_TAB); key(KEY_M); key(KEY_R); t(.2); fail(g.phase == "done" and not g.held.card_up and not g.hud.chart.visible, "no key takes you away from it by accident")
	key(KEY_ESCAPE); t(.2); fail(g.paused and not page.visible and not g.hud._menu_b.restart.visible, "Esc opens the menu over it"); key(KEY_ESCAPE); t(.2); fail(page.visible, "and closes it again")
	page.again.pressed.emit(); t(1); fail(g.hole == 0 and g.scores.is_empty() and g.phase != "done" and not page.visible, "Play again starts a new round")
	# in a group
	var n := Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	var ids := []
	for i in 2: ids.append(Net.PRE + "p" + ["3", "7"][i].repeat(24)); n.known[ids[i]] = {pres = {n = ["Ann", "Bob"][i]}}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, pl = [n.me] + ids, tm = {}, f = 0, rf = 0, sk = []}); g.party._sync(); g.party.play(); t(2)
	var tell := func(i: int, o: Array, done: bool) -> void:
		var b := Course.pin
		n.known[ids[i]].pres.p = JSON.parse_string(JSON.stringify({r = g.party._round, h = 2, b = 0, c = 6, s = 0 if done else 2, d = int(done), hl = 17, t = 0, q = "", k = [0, 0, 0, 0, 0, 0], o = o, v = [b.x, 0, b.y, 0, 0, b.x, 0, b.y, b.x, 0, b.y, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]}))
	var ann := O.map(func(x: int) -> int: return x + 1 if x < 4 else x)
	tell.call(0, ann, false); tell.call(1, O, false); t(.2); last_putt()
	fail(page.visible and page.again.text == "Next round" and page.again.disabled, "the host waits for the others: " + page._note.text)
	fail(page._note.text.begins_with("Waiting for Ann and Bob"), "and sees who"); fail(page.card.players.size() == 3, "everyone is on the card"); await snap("waiting")
	tell.call(0, ann + [4], true); tell.call(1, O + [6], true); t(1.5)
	fail(not page.again.disabled and page._title.text == "You win by 2 strokes", page._title.text); await snap("group")
	page.again.pressed.emit(); t(1); fail(g.scores.is_empty() and g.hole == 0 and not page.visible, "the next round starts for the group")
	last_putt()
	g.party.host = false; g._round_page(); fail(not page.again.visible and page._note.text.contains("The host starts"), "a guest cannot start the next round: " + page._note.text)
	g.party.net = null
	print("problems: ", bad); get_tree().quit(bad)
