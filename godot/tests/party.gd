extends Node
## One player of a group that plays by itself, started by tests/party.sh: -- <server> <name> <host|join> <code file> <holes> <quit after hole, or 0>
var g: Node3D
var a := OS.get_cmdline_user_args()
var t := 0.0
var bad := 0
var waited := 0
var early := 0
var held := 0 ## how long it waited for its turn
var both := 0 ## shots begun while somebody else was playing one
var most := 0
var _plan := {}
var _hosted := false
var _stop := false
var _slow := false
var alone := 0 ## shots begun before everyone had loaded the course
var _changed := false
var seen := {}
var banned := 0 ## how often it was refused to go straight to the ball
var told := false ## saw the host turn that off
var _ban := -1.0
var things := [0, 0] ## how often it saw somebody hold their scorecard, and their rangefinder
var tries := [0, 0] ## its own practice swings while it waited, and those it saw others make
var _n := 0
var _last := -1 ## one swing each time round, and then something else to look at
func say(s: String) -> void: print("%5.1f %s: %s" % [t, a[1], s])
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1; say("FAIL " + what)
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
## What somebody of that name wears: they all change once, on the second hole.
func outfit(who: String, changed: bool) -> Look:
	var l := Look.new()
	for k: String in Look.KEYS: l.v[k] = hash(who + k + str(changed)) % l.many(k)
	l.v.lefty = 1 if who == "Bob" else 0 # one of them plays left-handed
	return l
func _ready() -> void:
	Net.server = a[0]; Net.ice = {}; seed(hash(a[1]))
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true
	g.set_process(false); g.hud.nick.text = a[1]; g.dress(outfit(a[1], false))
	if a[1] == "Cat": g.party.began.connect(func() -> void: OS.delay_msec(6000); _slow = true) # a slow computer, still putting up the course
	g.party.over.connect(func(why: String) -> void: say("out: " + why))
	if a[2] == "host": g.hud.join_game.emit("", true)
func _process(dt: float) -> void:
	t += dt
	if not g or not is_instance_valid(g) or _stop: return
	if t > 200: fail(false, "ran out of time in %s on hole %d" % [g.phase, g.hole + 1]); end(); return
	if a[2] == "join" and not _hosted and FileAccess.file_exists(a[3]):
		_hosted = true; g.hud.join_game.emit(FileAccess.get_file_as_string(a[3]).strip_edges(), false)
	if a[2] == "host" and not _hosted and g.party.net and g.party.net.up and g.party.g:
		_hosted = true; var f := FileAccess.open(a[3], FileAccess.WRITE); f.store_string(g.party.code); f.close()
	if a[2] == "host" and g.phase == "menu" and g.party.g and g.party.g.pl.size() == int(a[6]) and Course.id == 0: await g.change_course(1); return # the host picks the course for everyone
	if a[2] == "host" and g.phase == "menu" and g.party.g and g.party.g.pl.size() == int(a[6]) and Course.id == 1 and g.party.g.c == 1: g._choose("scoring", 1); say("starting with %d" % g.party.g.pl.size()); g._menu("start_game")
	for i in 6: step()
func step() -> void:
	g.tick(1.0 / 60)
	if g.phase == "menu" or _stop: return
	most = maxi(most, g.party.players.size())
	var h: int = g.hole
	if h == 1 and not _changed: _changed = true; g.dress(outfit(a[1], true))
	for o: Other in g.party.players.values():
		if o._wears is not Array: continue
		var i := [outfit(o.title, false).v, outfit(o.title, true).v].find(o.body.look.v)
		if i < 0: fail(false, "%s wears something else" % o.title)
		else: seen[o.title + str(i)] = true
	if h >= int(a[4]) or int(a[5]) and h >= int(a[5]): end(); return
	if g.relief: g.take_drop(randi() % 2); return
	if h == 1 and a[2] == "host" and _ban < 0 and g.party.host: _ban = t; g._menu("jumps"); fail(not g.party.may_jump(), "the host's switch did nothing")
	if _ban > 0 and t - _ban > 3 and not g.party.may_jump(): g._menu("jumps")
	if not g.party.may_jump():
		told = true
		if g.phase == "roam" and not g.near_ball(): key(KEY_F); banned += 1; fail(g.phase == "roam", "went to the ball though the host turned that off"); return
	for o: Other in g.party.players.values(): if o.news and o.news.r == g.party._round and o.news.h == 1 and not o.news.b and o.news.v[Other.A] > 1: tries[1] += 1
	if g.loose() and g.phase == "aim" and _last == int(t) / 4: key(KEY_T); return
	if g.loose():
		var was := [g.ball.x, g.ball.z, g.strokes, g.shots.size()]
		var of := Swing.PUTT if g.sw.club.putt else Swing.FULL
		_n += 1
		if g.phase == "aim": _n = 0; g.press(); fail(g.phase == "swing", "could not practise")
		elif _n > 80 and _n <= 110: g.move(g.sw.max_back() / of / 30 * g.sw.way, 0)
		elif _n > 122 and not g.sw.done: g.move(-g.sw.ref_speed() * 1.02 / 60 / of * g.sw.way, 0)
		elif _n > 122 and g.sw.done and g.sw.held: tries[0] += 1; _last = int(t) / 4; g.release()
		if g.strokes != was[2] or g.shots.size() != was[3]: fail(false, "a practice swing counted")
		return
	var up := int(t) % 4 if g.phase == "roam" and not g.party.my_turn() else 0 # while they wait they look at things
	if (up == 1) != g.held.card_up: key(KEY_TAB)
	if (up == 3) != g.held.scope_up: key(KEY_G)
	if up == 2 and _last != int(t) / 4: key(KEY_T); return
	for o: Other in g.party.players.values():
		if o.visible and o._card and o._card.visible: things[0] += 1
		if o.visible and o._finder and o._finder.visible: things[1] += 1
	match g.phase:
		"roam":
			if g.in_hand and h > 0 and not g.party.open(h):
				waited += 1
				if waited % 40 == 1: key(KEY_F); fail(g.phase == "roam", "went on to hole %d too soon" % (h + 1))
				return
			if not g.party.my_turn():
				held += 1
				if held % 40 == 1: key(KEY_F); g.press(); fail(g.phase != "swing" and g.phase != "aim", "lined up before its turn")
				if g.near_ball(): return
			key(KEY_F)
		"aim":
			if g.time < _plan.get("next", 0.0): return
			if not g.party.my_turn():
				held += 1
				if held % 40 == 1: key(KEY_SPACE); key(KEY_SPACE, false); fail(g.phase == "aim", "swung before its turn")
				return
			if g.party.players.values().any(func(o: Other) -> bool: return o.news and o.news.r == g.party._round and o.news.hl == h and o.news.b and o.news.o.size() == h): both += 1
			if g.in_hand and h > 0:
				for o: Other in g.party.players.values(): if o.news and o.news.r == g.party._round and o.news.hl < h: early += 1
			var d: float = g.ball.to_pin()
			if d < 215: g.aim = atan2(Course.pin.x - g.ball.x, -(Course.pin.y - g.ball.z))
			g.dirs(); var full: float = g.metres(g.sw.max_back())
			if h == 0 and g.party.g.pl.any(func(id: String) -> bool: return id != g.party.net.me and not g.party.players.has(id)): alone += 1
			_plan = {share = clampf(d * 1.12 / full if g.sw.club.putt else pow(clampf(d * .95 / full, 0, 1), 1 / .78), .1, 1), n = 0}
			key(KEY_SPACE)
		"swing":
			_plan.n += 1
			var u := Swing.PUTT if g.sw.club.putt else Swing.FULL
			if _plan.n > 80 and _plan.n <= 110: g.move(g.sw.max_back() * _plan.share / u / 30 * g.sw.way, 0)
			elif _plan.n > 122 and not g.sw.done: g.move(-g.sw.ref_speed() * 1.02 / 60 / u * g.sw.way, 0)
			elif g.sw.done: key(KEY_SPACE, false); _plan.next = g.time + .2
func end() -> void:
	_stop = true
	fail(Course.id == 1 and g.home == (1 if a[2] == "host" else 0), "on the host's course, %d" % Course.id)
	fail(early == 0, "teed off before the others were done %d times" % early)
	fail(both == 0, "played at the same time as someone else %d times" % both)
	fail(alone == 0, "teed off before everyone was there %d times" % alone)
	fail(held > 0, "never had to wait for its turn")
	fail(g.party.match_play(), "not playing the match the host chose")
	fail(told, "never heard that the host turned off going to the ball")
	fail(things.min() > 0, "never saw a friend with a scorecard or a rangefinder: %s" % [things])
	fail(tries.min() > 0, "no practice swings while waiting, or never saw any: %s" % [tries])
	fail(g.held.card.players.size() > 1, "the card in their hands is empty")
	fail(seen.size() == most * 2, "saw %d outfits on %d others" % [seen.size(), most])
	say("%d practice swings while waiting" % tries[0])
	say("refused to go to the ball %d times" % banned)
	say("scores %s, saw %d others, waited %d ticks, card %s, wind %s, host %s, problems %d" % [g.scores, most, waited, g.party.rows().map(func(r: Dictionary) -> String: return r.n + str(r.s)), g.ball.wind.snapped(Vector2(.01, .01)), g.party.host, bad])
	for i in 60: await get_tree().process_frame # let the last news out
	# the program must close by itself in every case, or tests/party.sh never ends: from the menu, by the window's button, and in the middle of leaving
	match a[1]:
		"Ann": g._menu("quit")
		"Bob": get_tree().quit()
		_: g.party.net.quit(); get_tree().quit()
