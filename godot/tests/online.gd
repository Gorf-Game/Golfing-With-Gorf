extends Node
## The leaderboards, against tests/servers/talo.py: python3 tests/servers/talo.py 8123 &, then godot --headless tests/online.tscn -- 8123, or with a folder behind it in a window for pictures.
## It uses the player in user://, so give it an XDG_DATA_HOME of its own.
var g: Node3D
var bad := 0
var to := ""
func ok(yes: bool, what: String) -> void:
	print("ok   " if yes else "FAIL ", what); bad += int(not yes)
func settle(secs := 6.0) -> void:
	var until := Time.get_ticks_msec() + secs * 1000
	await get_tree().process_frame
	while (g.online._sending or g.hud.board._busy or g.hud.board._foot.text == "" and g.hud.board._list_page.is_visible_in_tree()) and Time.get_ticks_msec() < until: await get_tree().process_frame
	await get_tree().process_frame
func snap(n: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, n]); RenderingServer.render_loop_enabled = false
func shown(b: Board) -> Array:
	return b._rows.get_children().filter(func(c: Node) -> bool: return c is PanelContainer and not c.is_queued_for_deletion()).map(func(c: Node) -> String: return " ".join(c.get_child(0).get_children().map(func(l: Label) -> String: return l.text)))
## Plays a round of these many strokes a hole, or as good as.
func play(each: int, again := false) -> void:
	g._timers.clear(); g._menu("fresh"); g._timers.clear()
	for i in 17: g.scores.append(each)
	g.hole = 17; g.new_hole(); g.phase = "aim"; g.strokes = 2
	if again: g._menu("restart"); g._timers.clear(); g.new_hole()
	g.strokes = each; g.phase = "wait"; g._holed(); g._timers.clear(); g._finish(); g.hud.round_end.visible = true
	await settle()
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args.size() > 1: to = args[1]
	Online.key = "test"; Online.base = "http://127.0.0.1:" + args[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Online.FILE))
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options(); g.hud.offer(11, 2); await snap("title"); g.hud.offer(0)
	var o: Online = g.online; var b: Board = g.hud.board; var tail := str(randi() % 90000 + 10000); var mine := "Tess " + tail
	g._invite(); ok(b.visible and b._none.is_visible_in_tree() and b._done.text == "Not now", "it asks whether you want to join"); await snap("invite")
	b._done.pressed.emit(); g._invite(); ok(not b.visible, "Not now closes it, and it does not ask again"); o.asked = false; o._load(); ok(o.asked, "nor the next time you play")
	o.asked = false; g._invite(); g._unhandled_input(_esc()); ok(not b.visible and o.asked, "Esc is Not now as well"); var k := Online.key; Online.key = ""; o.asked = false; g._invite(); ok(not b.visible, "without the leaderboards it does not ask"); Online.key = k
	g._invite(); b._nick.text = "Invited " + tail; b._make.pressed.emit(); await settle(); ok(o.known() and b._have.is_visible_in_tree() and b._done.text == "Done", "joining there shows your code"); await snap("invited"); b._done.pressed.emit(); ok(not b.visible, "and Done closes it")
	ok(await o.leave() == "", "(that player is deleted)"); g._invite(); ok(not b.visible, "someone who deleted their player is not asked"); b._nick.text = ""
	g.hud._start_b.board.pressed.emit(); await settle()
	ok(b.visible and b._foot.text.begins_with("Join"), "the leaderboards open without a player: " + b._foot.text); var before := shown(b).size()
	await snap("empty"); b.close()
	await play(5); ok(o.waiting.has("Low Sun") and g.hud.round_end._note.text.contains("Join"), "a round waits until you join: " + g.hud.round_end._note.text)
	g.hud.round_end.lists.pressed.emit(); b._you.pressed.emit(); await snap("join")
	b._nick.text = "x"; b._make.pressed.emit(); await settle(); ok(b._said.text != "" and not o.known(), "too short a name: " + b._said.text)
	b._nick.text = mine; b._make.pressed.emit(); await settle()
	ok(o.known() and o.name_ == mine and b._have.visible, "a player is made: " + b._said.text); ok(o.waiting.is_empty(), "and the round that waited is sent"); ok(not b._secret.text.contains(o.code), "the code is hidden at first")
	b._show.pressed.emit(); ok(b._secret.text == o.code and Online.tidy_code("Tess  " .right(0) + o.code.to_lower()) == o.code, "Show shows it"); await snap("player")
	b._turn(false); await settle(); var l := shown(b); ok(l.size() == before + 1 and " ".join(l).contains(mine + " 90"), "it is on the list: %s | %s" % [l, b._foot.text]); await snap("list"); b.close()
	await play(6); ok(g.hud.round_end._note.text.contains("Sent"), "a worse round is sent as well"); ok((await o.best(0)).rows.filter(func(q: Dictionary) -> bool: return q.me)[0].s == 90, "but the best stays")
	await play(4); ok((await o.best(0)).rows.filter(func(q: Dictionary) -> bool: return q.me)[0].s == 72, "a better one takes its place"); await snap("round")
	await play(3, true); ok(not g.fair and (await o.best(0)).rows.filter(func(q: Dictionary) -> bool: return q.me)[0].s == 72, "a round with a hole played again does not count: " + g.hud.round_end._note.text)
	g._save(); g.fair = true; g._load(); ok(g.rounds[0].fair == false, "and that is remembered")
	o.finished(3, 80); await settle(); ok((await o.best(3)).rows.any(func(q: Dictionary) -> bool: return q.me and q.s == 80) and (await o.best(0)).rows.any(func(q: Dictionary) -> bool: return q.me and q.s == 72), "each course has its own best")
	# conceded holes
	var sat := func(what: int, n: int, par: int, feet: float, green: bool) -> int: return Tally.stand_in(what, n, par, feet * .3048, green)
	ok(sat.call(Tally.GAVE, 2, 4, 9, true) == 7 and sat.call(Tally.GAVE, 5, 4, 9, true) == 7 and sat.call(Tally.GAVE, 8, 4, 9, true) == 10, "conceding is a triple bogey, or two more if that is worse")
	ok(sat.call(Tally.GIVEN, 3, 4, 3, true) == 4 and sat.call(Tally.GIVEN, 2, 4, 3, true) == 3 and sat.call(Tally.GIVEN, 3, 4, 20, true) == 5 and sat.call(Tally.GIVEN, 3, 4, 90, true) == 6, "a hole given to you is what you would have taken from there")
	ok(sat.call(Tally.GIVEN, 0, 5, 1500, false) == 5 and sat.call(Tally.GIVEN, 4, 4, 300, false) == 7, "but never better than par from off the green")
	for what: int in [Tally.GAVE, Tally.GIVEN]:
		g._timers.clear(); g._menu("fresh"); g._timers.clear(); g.stood.clear(); g.scores.assign([4, 4, Tally.GAVE, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4]); g.stood[2] = 7
		g.hole = 17; g.new_hole(); g.in_hand = false; g.ball.x = Course.pin.x + 1; g.ball.z = Course.pin.y; g.strokes = 2; g._without_score(what); g._timers.clear(); g.hud.round_end.visible = true; await settle()
		var due: int = 64 + 7 + (Course.holes[17].par + 3 if what == Tally.GAVE else 3)
		ok(g.board_total() == due and g.hud.round_end._note.text.contains("as %d" % due) and not o.waiting.has("Low Sun"), "a round with conceded holes is sent: " + g.hud.round_end._note.text)
		if what == Tally.GAVE: await snap("conceded")
	ok(g.scores[-1] == Tally.GIVEN and g.scores[2] == Tally.GAVE, "and the scorecard still has no score for them"); g.stood.clear(); ok(g.board_total() == 0, "a hole you were not there for does not count")
	# another computer
	var p := Online.new(); add_child(p); p.forget(); var first := o.code
	ok(await p.join(mine.to_upper()) != "", "nobody else gets the name"); ok(await p.come_back(mine, "ABCD-EFGH-JKLM-NPQR") != "" and not p.known(), "nor with a wrong code")
	ok(await p.come_back(mine, " " + first.to_lower().replace("-", " ")) == "" and p.id == o.id, "the code brings the player back")
	o.finished(3, 79); await settle(); ok(o.waiting.is_empty(), "the first computer logs in again by itself")
	# no internet
	var was := Online.base; Online.base = "http://127.0.0.1:9"; o.finished(4, 88); await settle(); ok(o.waiting.has("Palmwater"), "without internet a round waits")
	b.open(4); await settle(); ok(shown(b).is_empty() and (b._rows.get_child(-1) as Label).text.contains("internet"), (b._rows.get_child(-1) as Label).text); Online.base = was
	var q := Online.new(); add_child(q); await get_tree().process_frame; while q._sending: await get_tree().process_frame
	ok(q.waiting.is_empty() and q.known(), "and goes when the game starts again"); o._load()
	o.waiting["Low Sun"] = {s = 60, m = "2020-01"}; o.send(); await settle(); ok(o.waiting.is_empty() and (await o.best(0)).rows.filter(func(w: Dictionary) -> bool: return w.me)[0].s == 72, "a round from an earlier month is not sent")
	# what others may send
	var found := {}
	for s: Variant in [5.0, 70.5, -3.0, "70", 1e9]: o._read({score = s, props = [{key = "course", value = "Low Sun"}], playerAlias = {identifier = "Bad", player = {id = "9"}}}, "Low Sun", found)
	for e: Variant in [null, 3, {}, {score = 70.0, playerAlias = {}}]: o._read(e, "Low Sun", found)
	ok(found.is_empty(), "nonsense is left out")
	# deleting
	b.open(0); b._turn(true); b._delete.pressed.emit(); ok(o.known() and b._delete.text.begins_with("Yes"), "deleting asks first: " + b._said.text); await snap("delete")
	b._delete.pressed.emit(); await settle(); ok(not o.known() and b._none.visible, b._said.text)
	ok(await p.come_back(mine, first) != "", "and the player is gone")
	g._unhandled_input(_esc()); ok(b.visible and b._list_page.visible, "Esc goes back to the list"); g._unhandled_input(_esc()); ok(not b.visible, "and then out")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Online.FILE))
	print("problems: ", bad); get_tree().quit(bad)
func _esc() -> InputEventAction:
	var e := InputEventAction.new(); e.action = "ui_cancel"; e.pressed = true
	return e
