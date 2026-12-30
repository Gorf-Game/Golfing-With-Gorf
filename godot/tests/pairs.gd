extends Node
## One player of a team game that plays by itself, started by tests/pairs.sh: -- <server> <name> <host|join> <code file> <holes> <format> <leave on this hole, or 0>
var g: Node3D
var a := OS.get_cmdline_user_args()
var t := 0.0
var bad := 0
var both := 0 ## shots begun while somebody else was playing one
var hits := 0
var apart := 0.0 ## how long your team's balls or scores have not been the same
var picks := 0
var drives := 0 ## how often you took the wheel of the team's buggy, once on each hole while you wait
var _out := 0.0
var saw := [0, 0] ## frames in which somebody else drove the buggy of each team
var _plan := {}
var _hosted := false
var _stop := false
var _seen := {} ## hole: who of the team has hit, in order
func say(s: String) -> void: print("%5.1f %s: %s" % [t, a[1], s])
func fail(ok: bool, what: String) -> void: if not ok: bad += 1; say("FAIL " + what)
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func _ready() -> void:
	Net.server = a[0]; Net.ice = {}; seed(hash(a[1]))
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.hud.nick.text = a[1]; Sfx.muted = true
	g.party.over.connect(func(why: String) -> void: say("out: " + why))
	if a[2] == "host": g.hud.join_game.emit("", true)
func _process(dt: float) -> void:
	t += dt
	if not g or not is_instance_valid(g) or _stop: return
	if t > 170: fail(false, "ran out of time in %s on hole %d, waiting: %s" % [g.phase, g.hole + 1, g.party.wait_words()]); end(); return
	if a[2] == "join" and not _hosted and FileAccess.file_exists(a[3]):
		_hosted = true; g.hud.join_game.emit(FileAccess.get_file_as_string(a[3]).strip_edges(), false)
	if a[2] == "host" and not _hosted and g.party.net and g.party.net.up and g.party.g:
		_hosted = true; var f := FileAccess.open(a[3], FileAccess.WRITE); f.store_string(g.party.code); f.close()
	if a[2] == "host" and g.phase == "menu" and g.party.g and g.party.g.pl.size() == 4: g._choose("format", int(a[5])); g._choose("scoring", 1); say("teams %s" % str(g.party.g.tm.values())); g._menu("start_game")
	for i in 8: step()
	if g.phase == "menu" or not g.party.on: return
	var s: Sides = g.party.sides # partners must agree, once the news is in
	var same := true
	for id: String in s.members(s.mine()):
		if s._busy(id): continue # in the middle of a shot nobody takes a ball over, and who left in one is listed until their line is given up, not everywhere at once
		var b := s.told(id)
		if id != g.party.net.me and b and b.by and (b.n != s.ball.n or b.o != s.ball.o or absf(b.x - s.ball.x) > .01): same = false
	apart = 0.0 if same or not s._free() else apart + dt
	if apart > 3: fail(false, "partners do not agree where the ball lies"); apart = -999
func step() -> void:
	g.tick(1.0 / 60)
	if g.phase == "menu" or _stop: return
	var h: int = g.hole
	var s: Sides = g.party.sides
	if h >= int(a[4]) or g.phase == "done": end(); return
	if int(a[6]) and h + 1 >= int(a[6]) and g.phase == "swing" and _plan.n > 60: say("leaves in the middle of a swing"); end(); return
	if g.relief: g.take_drop(randi() % 2); return
	if s.ready() and s._free(): picks += 1; key(KEY_1); return
	if a[1] == "Bob" and h == 0 and g.may_concede(): # gives up the first hole they can
		if not Input.is_physical_key_pressed(Keys.now.concede): say("concedes"); _hold(true)
		return
	if a[1] == "Bob" and h > 0 and Input.is_physical_key_pressed(Keys.now.concede): _hold(false)
	var f: Fleet = g.party.fleet
	if f.on:
		for i in 2: if f.driver(i) not in ["", g.party.net.me]: saw[i] += 1; if s.of(f.driver(i)) != i and s.members(i): fail(false, "%s drives the wrong buggy" % g.party.named(f.driver(i)))
		if g.phase == "roam" and drives <= h and not g.party.my_turn() and g.strokes and f.driver(s.mine()) == "":
			var c := f.carts[s.mine()]; g.P = Vector3(c.x - 1.2, g.P.y, c.z); g.buggy = c; g.ride(); drives += 1; _out = g.time + 1.5
		if g.phase == "drive": # your partner may have been at the wheel first
			if not g.aboard: g.buggy.drive(1.0 / 60, 1, .2, false)
			if g.time > _out: g.buggy.halt(); g._get_off() if g.aboard else g._step_out()
	match g.phase:
		"roam": if g.party.open(h) and g.party.my_turn(): key(KEY_F)
		"aim":
			if g.time < _plan.get("next", 0.0) or not g.party.my_turn(): return
			if g.party.players.keys().any(func(id: String) -> bool: return g.party._here(id) and s._busy(id) and g.party.players[id].news.hl == h and s.newest(s.of(id)).o.size() == h): both += 1; say("two at once on hole %d: %s, turn %s, all %s" % [h + 1, g.party.players.values().map(func(o: Other) -> Array: return [o.title, o.news.b, o.news.hl, o.news.s, o.news.h]), g.party.turn(), g.party._playing()])
			var d: float = g.ball.to_pin()
			if d < 215: g.aim = atan2(Course.pin.x - g.ball.x, -(Course.pin.y - g.ball.z))
			g.dirs(); var full: float = g.metres(g.sw.max_back())
			_plan = {share = clampf(d * 1.12 / full if g.sw.club.putt else pow(clampf(d * .95 / full, 0, 1), 1 / .78), .1, 1), n = 0}
			hits += 1; key(KEY_SPACE)
		"swing":
			_plan.n += 1
			var u := Swing.PUTT if g.sw.club.putt else Swing.FULL
			if _plan.n > 80 and _plan.n <= 110: g.move(g.sw.max_back() * _plan.share / u / 30 * g.sw.way, 0)
			elif _plan.n > 122 and not g.sw.done: g.move(-g.sw.ref_speed() * 1.02 / 60 / u * g.sw.way, 0)
			elif g.sw.done: key(KEY_SPACE, false); _plan.next = g.time + .2
func _hold(down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = Keys.now.concede; e.keycode = Keys.now.concede; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
func end() -> void:
	_stop = true
	fail(both == 0, "played at the same time as someone else %d times" % both); fail(hits > (0 if int(a[6]) else 2), "hit only %d times" % hits)
	fail(g.party.sides.mode == int(a[5]), "in another kind of game")
	fail((g.party.fleet.carts.size() == 2 and g.party.fleet.on) == (int(a[5]) == 1), "the wrong number of buggies")
	if g.party.fleet.on: say("buggies %s, drove %d times, saw others drive %s" % [g.party.fleet.say.map(func(q: Array) -> Array: return [q[0], roundi(q[2]), roundi(q[3])]), drives, saw])
	say("scores %s, card %s, %d hits, %d picks, problems %d" % [g.scores, g.party.rows().map(func(r: Dictionary) -> String: return r.n + str(r.s)), hits, picks, bad])
	for i in 60: await get_tree().process_frame # let the last news out
	g.party.net.quit(); get_tree().quit()
