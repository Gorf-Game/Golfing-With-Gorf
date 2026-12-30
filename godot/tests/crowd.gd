extends Node
## One of eight players in free play that play by themselves, started by tests/crowd.sh: -- <server> <name> <host|join> <code file> <players> <holes>
var g: Node3D
var a := OS.get_cmdline_user_args()
var t := 0.0
var bad := 0
var most := 0
var both := 0 ## swings begun while somebody else was in the middle of a shot
var early := 0
var waited := 0
var bytes := 0
var drove := false
var saw := {} ## buggies seen with somebody at the wheel
var _plan := {}
var _hosted := false
var _asked := false
var _since := 0.0
var _stop := false
func say(s: String) -> void: print("%5.1f %s: %s" % [t, a[1], s])
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1; say("FAIL " + what)
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func _ready() -> void:
	Net.server = a[0]; Net.ice = {}; seed(hash(a[1])); Engine.max_fps = 30
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.hud.nick.text = a[1]
	g.party.over.connect(func(why: String) -> void: say("out: " + why))
	if a[2] == "host": g._choose("format", Sides.FREE); g.hud.join_game.emit("", true)
func _process(dt: float) -> void:
	t += dt
	if not g or not is_instance_valid(g) or _stop: return
	if t > 150: fail(false, "ran out of time in %s on hole %d with %d in the group" % [g.phase, g.hole + 1, g.party.g.get("pl", []).size()]); end(); return
	if a[2] == "join" and not _hosted and FileAccess.file_exists(a[3]):
		_hosted = true; g.hud.join_game.emit(FileAccess.get_file_as_string(a[3]).strip_edges(), false)
	if a[2] == "host" and not _hosted and g.party.net and g.party.net.up and g.party.g:
		_hosted = true; var f := FileAccess.open(a[3], FileAccess.WRITE); f.store_string(g.party.code); f.close()
	if a[2] == "host" and not _asked and g.party.g and g.party.g.pl.size() == int(a[4]): _asked = true; say("starting with %d" % g.party.g.pl.size()); g._menu("start_game")
	for i in 8: step()
func step() -> void:
	g.tick(1.0 / 60)
	if g.phase == "menu" or _stop: return
	if _since == 0: _since = t
	var p: Party = g.party
	most = maxi(most, p.players.size())
	for i in Fleet.MANY: if p.fleet.driver(i) != "" and p.fleet.driver(i) != p.net.me: saw[i] = true
	var h: int = g.hole
	if h >= int(a[5]): end(); return
	if g.relief: g.take_drop(randi() % 2); return
	# all but the last two get into a buggy at the start, two after the same one, and leave it somewhere else
	var who := ["Ann", "Bob", "Cat", "Dan", "Eve", "Fay"].find(a[1])
	if not drove and who >= 0 and p.players.size() == int(a[4]) - 1 and g.phase in ["roam", "aim"]:
		drove = true; var c: Buggy = p.fleet.carts[[0, 0, 1, 1, 2, 3][who]]
		if p.fleet.driver(p.fleet.carts.find(c)) == "": g.phase = "roam"; g.P = Vector3(c.x - 1, g.P.y, c.z); g.buggy = c; g.ride(); _plan.out = g.time + 4 + who
	if g.phase == "drive": g.buggy.drive(1.0 / 60, 1, .3, false)
	if g.phase == "drive" and g.time > _plan.get("out", 0.0): g.buggy.halt(); g._step_out()
	if t - _since < 6: return # until everyone has seen that
	match g.phase:
		"roam":
			if g.in_hand and h > 0 and not p.open(h):
				waited += 1
				if waited % 40 == 1: key(KEY_F); fail(g.phase == "roam", "went on to hole %d too soon" % (h + 1))
				return
			fail(p.my_turn(), "had to wait for a turn")
			key(KEY_F)
		"aim":
			if g.time < _plan.get("next", 0.0): return
			if p.players.values().any(func(o: Other) -> bool: return o.news and o.news.hl == h and o.news.b): both += 1
			if g.in_hand and h > 0:
				for o: Other in p.players.values(): if o.news and o.news.r == p._round and o.news.hl < h: early += 1
			var d: float = g.ball.to_pin()
			if d < 215: g.aim = atan2(Course.pin.x - g.ball.x, -(Course.pin.y - g.ball.z))
			g.dirs(); var full: float = g.metres(g.sw.max_back())
			_plan.merge({share = clampf(d * 1.12 / full if g.sw.club.putt else pow(clampf(d * .95 / full, 0, 1), 1 / .78), .1, 1), n = 0}, true)
			key(KEY_SPACE)
		"swing":
			_plan.n += 1
			var u := Swing.PUTT if g.sw.club.putt else Swing.FULL
			if _plan.n > 80 and _plan.n <= 110: g.move(g.sw.max_back() * _plan.share / u / 30 * g.sw.way, 0)
			elif _plan.n > 122 and not g.sw.done: g.move(-g.sw.ref_speed() * 1.02 / 60 / u * g.sw.way, 0)
			elif g.sw.done: key(KEY_SPACE, false); _plan.next = g.time + .2
func end() -> void:
	_stop = true
	var p: Party = g.party
	for i in 90: await get_tree().process_frame; g.tick(1.0 / 60) # until the last news is in
	fail(most == int(a[4]) - 1, "saw only %d others" % most)
	fail(both > 0, "never played at the same time as somebody else")
	fail(early == 0, "teed off before the others were done %d times" % early)
	fail(p.fleet.mine < 0 and range(4).all(func(i: int) -> bool: return p.fleet.driver(i) == ""), "somebody is still driving")
	fail(saw.size() >= 2, "saw %d buggies driven" % saw.size())
	var size := JSON.stringify({"t": "s", "f": p.net.me, "q": 100, "d": {"p": p.net.mine.p}, "l": p.net.links.keys()}).length()
	say("scores %s, waited %d ticks, %d swings beside others', %d links, %d bytes a time, card %s, problems %d" % [g.scores, waited, both, p.net.links.size(), size, p.rows().map(func(r: Dictionary) -> int: return r.s.size()), bad])
	print("BUGGIES ", p.fleet.say.map(func(q: Array) -> Array: return [q[0], q[1].right(4), roundi(q[2]), roundi(q[3])]), p.fleet.carts.map(func(c: Buggy) -> Vector2: return Vector2(c.x, c.z).round()))
	for i in 90: await get_tree().process_frame
	p.net.quit(); get_tree().quit()
