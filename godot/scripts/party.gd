class_name Party extends Node3D
## Playing with other people. Everyone plays the same hole at the same time, and the next tee opens when the whole group has finished.
## Four take turns, or up to eight play freely: see at_will().
## The host keeps the group: e counts its changes, r is the round, st is lobby or play, h the hole the host is on, c the course, w what the wind comes from (see Main.blow), and
## tp and mp what the host has set, f how the next round is played and rf this one (see Sides), tm the team of each player, pl the players in order, and
## sk whose turn was passed over: [id, hole, strokes] each. If the host leaves, the next player in the list takes over.

signal changed ## something the lobby shows
signal began ## a round starts
signal over(why: String) ## you are out of the game: empty if you chose to leave

const SAY := {
	"no_game": "There is no game with that code right now. Check the letters, and that the host still sees the code on their screen.",
	"silent": "The matchmaking server did not answer. Ask the host to leave and host again, then use the new code.",
	"full": "That game is full.",
	"offline": "Could not reach the matchmaking server. Check your internet connection and try again.",
	"taken": "That code is in use. Try again.",
	"blocked": "Found the game, but could not connect to the other players. A firewall or a strict network may be in the way.",
	"addon": "The part of the game that connects players could not start. Your antivirus may have blocked it.",
}
const FEW := 4 ## players in a game with turns or teams
const PATIENCE := 90.0 ## seconds you wait for somebody before you are offered to play on without them
var net: Net
var g: Dictionary = {}
var name_ := "Player"
var code := ""
var on := false ## a round is being played
var slot := 0
var host := false
var hits := 0
var hit: Array = [0, 0, 0, 0, 0, 0]
var players := {} ## id: Other
var _last: Dictionary = {}
var _names := {}
var _seen := {}
var _since := 0.0 ## how long there has been no host
var _out := 0.0
var _round := 0
var _t := 0.0
var _send := 0.0
var _look := 0.0
var _hole := -1
var main: Node3D
var sides := Sides.new(self) ## teams that share a ball
var fleet := Fleet.new(self) ## buggies that are shared: in free play, and by the partners in alternate shot

func _ready() -> void: add_child(fleet)

static func tidy(s: Variant) -> String:
	if not s is String: return ""
	var out := ""
	for c: String in s.left(60):
		if c in " ._'-" or c.to_lower() != c.to_upper() or c.is_valid_int(): out += c
	return out.strip_edges().left(14)

## The four letters, also out of a whole message such as "the code is KTRW".
static func tidy_code(s: String) -> String:
	if s.length() > 4:
		var r := RegEx.create_from_string("(?<![A-Za-z])[A-Z]{4}(?![A-Za-z])").search_all(s)
		if r: return r[-1].get_string()
	var out := ""
	for c: String in s.to_upper():
		if c >= "A" and c <= "Z": out += c
	return out.left(4)

func start(who: String, game: String, hosting: bool) -> void:
	_since = _t
	_out = 0
	_last = {}
	name_ = tidy(who) if tidy(who) else "Player"
	code = game
	if hosting:
		code = ""
		for i in 4: code += "ABCDEFGHJKLMNPRSTUVWXYZ"[Crypto.new().generate_random_bytes(1)[0] % 23]
	net = Net.new()
	add_child(net)
	net.mine = {"n": name_, "l": main.outfit.pack()}
	net.failed.connect(func(why: String) -> void: _leave(_builds() if why == "version" else SAY.get(why, why)))
	net.changed.connect(_sync)
	net.joined.connect(func() -> void:
		if hosting: _put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, w = 0, tp = main.jumps, mp = main.matched, f = main.format, rf = 0, tm = {net.me: 0}, pl = [net.me]})
		_sync())
	net.start(code, hosting)
	changed.emit()

func _builds() -> String:
	var older := net.theirs > Update.build
	return "The host has build %d and you have build %d. %s, then try again." % [net.theirs, Update.build, "Check for updates and restart the game" if older else "Ask the host to check for updates and restart"]

func leave() -> void:
	_leave("")

func _leave(why: String) -> void:
	if not net: return
	net.quit()
	var n := net
	net = null
	# the goodbye still has to get out
	get_tree().create_timer(.6).timeout.connect(n.queue_free)
	on = false
	host = false
	g = {}
	over.emit(why)

# ---------- the group ----------
static func _good(x: Variant) -> Dictionary:
	if not x is Dictionary or not x.get("pl") is Array: return {}
	for k: String in ["e", "r", "h", "w"]:
		if not (x.get(k) is float or x.get(k) is int) or not is_finite(x[k]): return {}
	var c: Variant = x.get("c", 0)
	var tm := {}
	if x.get("tm") is Dictionary:
		for id: Variant in x.tm: if Net.ok_id(id) and tm.size() < Net.MAX: tm[id] = 1 if x.tm[id] is float and x.tm[id] == 1.0 else 0
	var sk := []
	if x.get("sk") is Array: sk = x.sk.map(_passing).filter(func(q: Array) -> bool: return not q.is_empty()).slice(0, Net.MAX)
	return {sk = sk, f = _format(x.get("f")), rf = _format(x.get("rf")), tm = tm, c = clampi(int(c), 0, Courses.ALL.size() - 1) if c is float or c is int else 0, e = int(x.e), r = int(x.r), h = clampi(int(x.h), 0, 17), w = int(x.w), tp = x.get("tp") != false, mp = x.get("mp") == true, st = "play" if x.get("st") == "play" else "lobby", pl = x.pl.filter(Net.ok_id).slice(0, Net.MAX)}

static func _format(x: Variant) -> int:
	return clampi(int(x), 0, Sides.FREE) if x is float and is_finite(x) else 0

## One entry of sk, or empty if it is not one.
static func _passing(q: Variant) -> Array:
	if not q is Array or q.size() != 3 or not Net.ok_id(q[0]) or not (q[1] is float or q[1] is int) or not (q[2] is float or q[2] is int): return []
	return [q[0], clampi(int(q[1]), 0, 17), clampi(int(q[2]), 0, 99)] if is_finite(q[1]) and is_finite(q[2]) else []

func _put(x: Dictionary) -> void:
	g = x
	_last = x
	host = true
	net.tell({"g": x})

func _with(more: Dictionary) -> Dictionary:
	var x := g.duplicate()
	x.merge(more, true)
	x.e = g.e + 1
	return x

func named(id: String) -> String:
	if net and id == net.me: return name_
	return _names.get(id, "Player")

func _here(id: String) -> bool:
	return net and (id == net.me or net.known.has(id))

## The host has changed the course on the title screen.
func pick_course() -> void:
	if net and host and g and not on and g.c != Course.id: _put(_with({c = Course.id}))
	changed.emit()

## Whether you may go straight to your ball or the next tee. In a group the host decides, for everyone.
func may_jump() -> bool:
	return not on or g.get("tp", true)

func let_jump(yes: bool) -> void:
	if net and host and g and g.tp != yes:
		_put(_with({tp = yes}))
		_sync()

## Whether the group plays for holes won, not for the fewest strokes. The host decides, and may still change it during a round.
func match_play() -> bool:
	return on and g.get("mp", false) and not Course.mats and not (sides.on() and sides.teams().size() < 2)

func let_match(yes: bool) -> void:
	if net and host and g and g.mp != yes:
		_put(_with({mp = yes}))
		_sync()

## How the next round is played: see Sides.
func let_format(i: int) -> void:
	if net and host and g and g.get("f", 0) != i:
		_put(_with({f = i}))
		_sync()

## The host puts a player in the other team, before the round.
func move(id: String) -> void:
	if not net or not host or on or not id in g.pl: return
	var tm: Dictionary = g.get("tm", {}).duplicate()
	tm[id] = 1 - int(tm.get(id, 0))
	_put(_with({tm = tm}))
	_sync()

## Nobody waits for a turn in this round: everyone hits whenever they like, and only the next tee is waited for.
func at_will() -> bool:
	return on and sides.mode == Sides.FREE

## How many the group has room for: the round being played, or the one the host is setting up. On the range nobody waits for anybody either.
func room() -> int:
	if not g: return FEW
	return Net.MAX if Courses.ALL[g.c].has("mats") or g.get("rf" if g.st == "play" else "f", 0) == Sides.FREE else FEW

## What keeps the round from starting, or empty.
func not_yet() -> String:
	if g.pl.size() > FEW and g.get("f", 0) != Sides.FREE and not Courses.ALL[g.c].has("mats"): return "This game is for four players at most. Choose Free play for up to eight."
	if g.get("f", 0) == Sides.ALTERNATE and not Courses.ALL[g.c].has("mats"):
		for t in 2: if g.pl.filter(func(id: String) -> bool: return g.get("tm", {}).get(id, 0) == t).size() > Sides.MOST: return "Alternate shot is for two in a team at most. Move somebody to the other team."
	return ""

## Starts the first round, or a new one.
func play() -> void:
	if not host or not_yet(): return
	_put(_with({r = g.r + 1, rf = g.get("f", 0), sk = [], st = "play", h = 0, c = Course.id, w = randi() % 1_000_000}))
	_sync()

var _jump := true ## what you were last told about it
var _match := false
var _next := 0

func _sync() -> void:
	if not net or not net.up: return
	for id: String in net.known:
		_seen[id] = _t
		var n := tidy(net.known[id].pres.get("n"))
		if n: _names[id] = n
	var best: Dictionary = {}
	var by := ""
	var offers := {}
	for id: String in net.known: offers[id] = _good(net.known[id].pres.get("g"))
	if host: offers[net.me] = g
	for id: String in offers:
		var x: Dictionary = offers[id]
		if x and (not best or x.e > best.e or x.e == best.e and id < by):
			best = x
			by = id
	if best:
		_since = _t
		var was := host
		g = best
		_last = best
		host = by == net.me
		if was and not host: net.tell({"g": null})
	else:
		var gone := _t - _since
		if _last and gone > 2.5:
			for id: String in _last.pl:
				if not _here(id): continue
				if id == net.me:
					g = _last
					_put(_with({}))
					if on: main.hud.say("", "The host left, so you are hosting now")
				break
		elif not _last and gone > 8:
			_leave(SAY.no_game)
			return
	net.room = room()
	if host:
		var pl: Array = g.pl.filter(func(id: String) -> bool: return id == net.me or net.known.has(id) or _t - _seen.get(id, -99.0) < 5)
		for id: String in net.known:
			if not id in pl and pl.size() < room() and _names.has(id): pl.append(id)
		var tm := Sides.share_out(pl, g.get("tm", {}))
		if pl != g.pl or tm != g.get("tm", {}) or g.st == "play" and on and _round == g.r and g.h != main.hole: _put(_with({pl = pl, tm = tm, h = main.hole if on else g.h}))
	if g:
		var at: int = g.pl.find(net.me)
		if at < 0:
			if _out == 0: _out = _t
			if _t - _out > 8:
				_leave(SAY.full)
				return
		else:
			_out = 0
			if not on or _round != g.r: slot = at # you keep your colour for a whole round
			if g.st == "play" and _round != g.r:
				_round = g.r
				on = true
				_hole = -1
				_ask = []
				_asked.clear()
				_skipped = []
				_jump = g.tp
				_match = g.mp
				_next = g.get("f", 0)
				sides.mode = g.get("rf", 0)
				_held = []
				_told = 0
				_mine = true
				began.emit()
			elif on and _match != g.mp:
				_match = g.mp
				if not host: main.hud.say("", "The host changed the game to %s play" % ("match" if _match else "stroke"), 3)
			elif on and _next != g.get("f", 0):
				_next = g.get("f", 0)
				if not host: main.hud.say("", "The next round will be: %s" % Sides.NAMES[_next].to_lower(), 3)
			elif on and _jump != g.tp:
				_jump = g.tp
				if not host: main.hud.say("", "The host turned %s going straight to your ball" % ("on" if _jump else "off"), 3)
	for id: String in players.keys():
		if not g or not id in g.pl or not _here(id):
			if on: main.hud.say("", named(id) + " left", 2.2)
			players[id].queue_free()
			players.erase(id)
	changed.emit()

# ---------- who is where ----------
## Has this player finished a hole?
func _past(o: Other, hole: int) -> bool:
	return o.news and o.news.r == _round and (o.news.hl > hole or o.news.d)

func _on_hole(o: Other) -> int:
	return maxi(o.news.hl, o.news.o.size())

## The players still on a hole before this one, other than those the group plays on without.
func behind(hole: int) -> Array[String]:
	var out: Array[String] = []
	for q in _late(hole): out.append(named(q[0]))
	return out

func _late(hole: int) -> Array:
	var out := []
	for id: String in players:
		var o: Other = players[id]
		if o.news and o.news.r == _round and not _past(o, hole - 1) and not sides.is_mate(id) and not _passed(id, _on_hole(o), o.news.s): out.append([id, _on_hole(o), o.news.s])
	return out

## May you tee off here? The group plays the holes together. Once somebody has teed off, a player who was left behind and comes back holds nobody up.
func open(hole: int) -> bool:
	return not on or hole == 0 or _late(hole).is_empty() or players.values().any(func(o: Other) -> bool: return o.news and o.news.r == _round and _on_hole(o) == hole and o.news.o.size() <= o.news.hl and o.news.s > 0)

## Those we have heard nothing from in this round, on the first tee: their game is still putting up the course. Nobody plays before they are there.
func missing() -> Array[String]:
	var out: Array[String] = []
	if not on or main.hole > 0 or main.strokes > 0 or Course.mats or at_will(): return out
	for id: String in g.get("pl", []):
		if id == net.me: continue
		var o: Other = players.get(id)
		if o and o.news and o.news.r == _round:
			if o.news.s > 0 or o.news.o: return [] # play has begun, and this is somebody who joined later
		elif not _passed(id, 0, 0): out.append(id)
	return out

## Everyone has finished the round.
func all_in() -> bool:
	return still_out().is_empty()

## The names of those who have not.
func still_out() -> Array[String]:
	var out: Array[String] = []
	for id: String in players:
		var o: Other = players[id]
		if o.news and o.news.r == _round and not o.news.d: out.append(named(id))
	return out

## Who won the round, once everyone is in. Empty before that, and if you played against nobody.
func verdict() -> String:
	var r := standing()
	if r.names.size() < 2 or not all_in(): return ""
	return Tally.stands(r.names, r.t) if match_play() else Tally.strokes(r.names, r.all)

# ---------- whose turn it is ----------
var _held := [] ## who you are waiting for, and for how long: [[[id, hole, strokes], ...], seconds]
var _ask := [] ## what you last asked the host: [number, 1 to pass somebody's turn or 0 to have your own back, [id, hole, strokes], ...]
var _asked := {} ## id: the number of what they last asked, when you host
var _skipped := [] ## sk as you last saw it
var _mine := true ## it was your turn a moment ago
var _told := 0 ## how many holes of the match you have heard the result of
var _tell_in := 0.0

## You are in the middle of a shot, or your ball still has to be put somewhere.
func _busy() -> bool:
	var m := main
	return m.ball.moving or m.phase in ["swing", "back"] and not m.practice or m.phase == "wait" and m.scores.size() <= m.hole or m.dropping

## Everyone still playing your hole: {id, s strokes, o scores, i their place in the group, busy, stage 0 on the tee, 1 off the green, 2 on it, d how far from the pin}.
func _playing() -> Array:
	var out := []
	var h: int = main.hole
	if sides.on(): return sides.playing(h)
	for id: String in g.get("pl", []):
		var s: int
		var b: Vector2
		var busy: bool
		if id == net.me:
			if main.phase == "done" or main.scores.size() > h: continue
			s = main.strokes; b = Vector2(main.ball.x, main.ball.z); busy = _busy()
		else:
			var o: Other = players.get(id)
			if not o or not o.news or o.news.r != _round or o.news.d or maxi(o.news.hl, o.news.o.size()) != h: continue
			var over: bool = o.news.o.size() > o.news.hl # just holed out, and on the way to this tee
			s = 0 if over else o.news.s; b = Vector2(o.news.v[Other.BX], o.news.v[Other.BZ]); busy = o.news.b and not over
		out.append({id = id, s = s, o = _scores(id), i = g.pl.find(id), busy = busy, stage = 0 if s == 0 else 2 if Course.surface(b.x, b.y) == "green" else 1, d = snappedf(b.distance_to(Course.pin), .01)})
	return out

func _scores(id: String) -> Array:
	return main.scores if id == net.me else players[id].news.o

## On the tee the lowest score on the last hole goes first. If that was a tie, the one before it counts, and so on.
func _honour(a: Dictionary, b: Dictionary) -> bool:
	var p: Array = a.o
	var q: Array = b.o
	for i in range(main.hole - 1, -1, -1):
		var x := Tally.rank(p[i] if i < p.size() else 0)
		var y := Tally.rank(q[i] if i < q.size() else 0)
		if x != y: return x < y
	return a.i < b.i

## The group plays on without this player, until they play again.
func _passed(id: String, hole: int, s: int) -> bool:
	return [id, hole, s] in g.get("sk", [])

func _dawdles(p: Dictionary) -> bool:
	return _passed(p.id, main.hole, p.s)

## Whose shot it is on your hole: everyone tees off, then the furthest from the pin plays, those off the green before those on it. Empty if nobody plays.
## Every game works this out from the same news, so they agree. A ball only moves when it is played, so nobody is up before the one before them has hit.
func turn() -> Dictionary:
	if not on or Course.mats or at_will(): return {}
	var all := _playing()
	if not all: return {}
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.stage != b.stage: return a.stage < b.stage
		if a.stage == 0: return _honour(a, b)
		return a.d > b.d if a.d != b.d else a.i < b.i)
	for p: Dictionary in all:
		if p.busy and not _dawdles(p): return p
	for p: Dictionary in all:
		if not _dawdles(p): return p
	return all[0]

func my_turn() -> bool:
	if not on or Course.mats or at_will(): return true
	if missing(): return false
	var t := turn()
	if sides.on() and (not t or not sides.fresh()): return false
	return t.get("id", net.me) == net.me

## Who you are waiting for.
func wait_words() -> String:
	var late := missing()
	if late: return "Waiting for %s to load the course" % _all(late)
	var team := sides.wait_words() if sides.on() else ""
	if team: return team
	var t := turn()
	if not t or t.id == net.me: return ""
	if t.busy: return "Wait for %s, who is playing" % named(t.id)
	if t.stage == 0: return "Wait for %s to tee off" % named(t.id)
	return "Wait for %s, %s from the pin" % [named(t.id), Course.dist_text(t.d, t.stage == 2)]

## The names of everyone else in the group.
func others() -> String:
	return _all(g.get("pl", []).filter(func(id: String) -> bool: return id != net.me)) if net else ""

func _all(ids: Array) -> String:
	return listed(ids.map(named))

## Names as you would say them, and of a large group only the first two.
static func listed(names: Array) -> String:
	if names.size() < 2: return "".join(names)
	if names.size() > 3: return "%s, %s and %d others" % [names[0], names[1], names.size() - 2]
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]

## Who keeps you from playing: [id, hole, strokes] each.
func _holding() -> Array:
	if not on or Course.mats: return []
	var late := missing()
	if late: return late.map(func(id: String) -> Array: return [id, 0, 0])
	if main.phase != "done" and main.in_hand and not open(main.hole): return _late(main.hole)
	var t := turn()
	return [[t.id, main.hole, t.s]] if t and t.id != net.me else []

## Who you may play on without, after waiting for them a long time. Nobody is passed over by the clock alone: somebody has to choose it in the Esc menu.
func slow() -> String:
	return _all(_held[0].map(func(q: Array) -> String: return q[0])) if _held and _held[0] and _held[1] > PATIENCE else ""

func play_on() -> void:
	if slow(): _request(1, _held[0])

## You were passed over and want to play after all.
func _come_in() -> bool:
	if not on or not _passed(net.me, main.hole, main.strokes): return false
	_request(0, [[net.me, main.hole, main.strokes]])
	return true

func _request(pass_: int, who: Array) -> void:
	_ask = [_ask[0] + 1 if _ask else 1, pass_] + who
	if host: _grant(_ask)

func _grant(q: Array) -> void:
	var sk: Array = g.get("sk", []).filter(func(x: Array) -> bool: return not x in q)
	if q[1] == 1: sk.append_array(q.slice(2))
	if sk != g.get("sk", []): _put(_with({sk = sk.slice(-Net.MAX)}))

func _watch(dt: float) -> void:
	if host:
		for id: String in players:
			var x: Array = players[id].news.x if players[id].news and players[id].news.r == _round else []
			if x and _asked.get(id, 0) != x[0]:
				_asked[id] = x[0]
				_grant(x)
	for q: Array in g.get("sk", []):
		if q in _skipped: continue
		main.hud.say("", "The others are playing on. Click at your ball when you are ready to play" if q[0] == net.me else "Playing on without %s for now" % named(q[0]), 4)
	_skipped = g.get("sk", [])
	var by := _holding()
	if not _held or _held[0] != by: _held = [by, 0.0]
	var was: float = _held[1]
	_held[1] += dt
	if by and was <= PATIENCE and _held[1] > PATIENCE: main.hud.say("", "%s taking a while. You can play on without them in the Esc menu" % (slow() + (" is" if by.size() == 1 else " are")), 5)
	var t := turn()
	var now: bool = my_turn() and main.time - main.ended > 3 # first you read how the last hole went
	if now and not _mine and t and main.phase in ["aim", "roam", "drive"]:
		main.hud.say("Your turn", sides.last_words(), 3 if sides.on() else 2)
		Sfx.play("chime", .16)
	_mine = now
	_results(dt)

## Says who won a hole of the match, once everyone is in. Who won the round is on the page after it: see Main._round_page.
func _results(dt: float) -> void:
	var r := standing()
	if match_play():
		var n: int = r.t.by.size()
		if n > _told and r.names.size() > 1:
			if _tell_in <= 0: _tell_in = 3 # after what is said about your own hole
			_tell_in -= dt
			if _tell_in <= 0:
				_told = n
				if main.phase != "done": main.hud.say(Tally.hole(r.names, r.t, n - 1, main.nth(n - 1)), Tally.stands(r.names, r.t), 4.5)
		elif n < _told: _told = n
	else: _told = r.t.by.size()

func standing() -> Dictionary:
	var names := []
	var all := []
	for q: Dictionary in rows():
		names.append(q.full if sides.on() else "You" if q.id == net.me else q.n)
		all.append(q.s)
	return {names = names, all = all, t = Tally.holes(all)}

## The name of whoever conceded for this player's side.
func gave_by(id: String) -> String:
	var by: String = sides.newest(sides.of(id)).get("by", id) if sides.on() else id
	return named(by if by else id)

## Match play against somebody who is there.
func contest() -> bool:
	return match_play() and rows().size() > 1

func _is_mine(r: Dictionary) -> bool:
	return r.t == sides.mine() if sides.on() else r.id == net.me

## Who conceded this hole and so gives it to you, once everyone you play against has and you have not finished it yourself. Otherwise empty.
func given() -> String:
	if not contest(): return ""
	var h: int = main.hole
	var by := []
	for r: Dictionary in rows():
		if _is_mine(r): continue
		if r.s.size() <= h or r.s[h] > 0 or r.s[h] == Tally.GIVEN: return ""
		if r.s[h] == Tally.GAVE: by.append(gave_by(r.id))
	return listed(by)

## The buggy this friend has: their own, or the shared one they drive. Null if they are not in one of those.
func cart_of(id: String) -> Buggy:
	if fleet.on: return fleet.of(id)
	return players[id].buggy if players.has(id) else null

## Whose buggy you could get into from here, within this far: the nearest with nobody in the other seat. Empty if there is none.
func lift_near(p: Vector3, reach: float) -> String:
	var best := ""
	for id: String in players:
		var o: Other = players[id]
		if not o.visible or not o.v or not o.news or o.news.r != _round or o.news.q or _riding(id): continue
		var c := cart_of(id)
		if not c: continue
		var d: float = c.gap(p.x, p.z) - main.reach_for(o.pace)
		if d < reach: reach = d; best = id
	return best

## Whether someone else hits balls from this mat.
func at_mat(m: Vector2) -> bool:
	for id: String in players:
		var o: Other = players[id]
		if o.news and o.news.r == _round and o.news.h < 2 and absf(o.news.v[Other.OX] - m.x) < Bays.MAT.x and absf(o.news.v[Other.OZ] - m.y) < Bays.MAT.y: return true
	return false

## Whether a ball can be teed up here: no friend's ball lies so near that you would stand in each other's way, and no buggy of theirs is there.
func clear(p: Vector2) -> bool:
	if fleet.gap(p.x, p.y) < 1.8: return false
	for id: String in players:
		var o: Other = players[id]
		if not o.news or o.news.r != _round: continue
		if not o.news.hand and Vector2(o.news.v[Other.BX], o.news.v[Other.BZ]).distance_to(p) < 1.2 or Vector2(o.news.v[Other.OX], o.news.v[Other.OZ]).distance_to(p) < 1.2 and o.news.h < 2: return false
		if not fleet.on and o.visible and o.buggy.gap(p.x, p.y) < 1.8: return false
	return true

## Who sits beside this player, other than you.
func _riding(driver: String) -> String:
	for id: String in players:
		var o: Other = players[id]
		if o.visible and o.news and o.news.r == _round and o.news.h == 3 and o.news.q == driver: return id
	return ""

## Whether the seat beside this player is still yours. If two sat down at once, one of them has to get out again.
func seat_kept(driver: String) -> bool:
	if not on or not players.has(driver) or not players[driver].visible: return false
	var too := _riding(driver)
	return not too or net.me < too

func struck(x: float, z: float, aim: float, club: int, eff: float) -> void:
	hits += 1
	hit = [hits, x, z, aim, club, eff]

var honks := 0 ## goes up when you press the horn and again when you let go, so it is odd while it sounds
func honk(yes: bool) -> void:
	if yes != (honks % 2 == 1): honks += 1

func rows() -> Array:
	if sides.on(): return sides.rows()
	var out: Array = []
	for id: String in g.get("pl", []):
		if id == net.me: out.append({id = id, n = name_, s = main.scores, now = main.strokes})
		elif players.has(id) and players[id].news and players[id].news.r == _round: out.append({id = id, n = named(id), s = players[id].news.o, now = players[id].news.s})
	return out

func _tell() -> void:
	var m := main
	var how: int = {"drive": 3, "roam": 2, "aim": 0, "fading": 0}.get(m.phase, 1)
	var b: Ball = m.ball
	var walking := how >= 2
	var o: Vector2 = m.stance(m.from if m.played() else Vector2(b.x, b.z))
	var at: Vector3 = m.P if walking else m.eye
	var v := [at.x, -m.duck if m.duck > 0 else m.lift(), at.z, m.yaw if walking else m.aim, m.tilt if walking else m.pitch, b.x, -50.0 if m.drop > 0 else b.y, b.z, m.buggy.x, m.buggy.y, m.buggy.z, m.buggy.yaw, m.buggy.steer, m.sw.a, m.sw.hand, m.step, m.aim, m.sw.off, o.x, o.y]
	net.tell({"p": {"r": _round, "h": how, "c": m.club, "s": m.strokes, "q": m.aboard, "w": fleet.mine + 1 if fleet.mine >= 0 and (how == 3 and not m.aboard or fleet.carts[fleet.mine].loose) else 0, "y": roundf(m.longest * Course.YD), "d": 1 if m.phase == "done" else 0, "hl": m.hole, "t": 1 if m.in_hand and how >= 2 else 0, "b": 1 if _busy() else 0, "f": honks, "u": 1 if m.held.card_up else 2 if m.held.scope_up else 0, "k": hit.map(_short), "o": m.scores, "x": _ask, "v": v.map(_short)}})

## The colour of their place in the group, unless somebody who came before them has it.
func _colour(place: int) -> int:
	var used := [slot] + players.values().map(func(q: Other) -> int: return q.slot)
	if not place in used: return place
	for i in Other.COL.size(): if not i in used: return i
	return place

static func _short(x: float) -> float:
	return snappedf(x, .001)

func _process(dt: float) -> void:
	_t += dt
	if not net: return
	_look += dt
	if _look > .25:
		_look = 0
		_sync()
		if not net: return
	if not on: return
	_send += dt
	if _send > .066:
		_send = 0
		_tell()
	fleet.tick(dt)
	var spots: Array = []
	var dots: Array = []
	for id: String in g.pl:
		if id == net.me or not net.known.has(id): continue
		var p := Other.check(net.known[id].pres.get("p"))
		if not p or p.r != _round:
			if players.has(id): players[id].visible = false
			continue
		var o: Other = players.get(id)
		if o and o.title != named(id):
			o.queue_free()
			o = null
		if not o:
			o = Other.new(_colour(g.pl.find(id)), named(id))
			players[id] = o
			add_child(o)
		o.dress(net.known[id].pres.get("l"))
		var raw: Dictionary = net.known[id].pres.p
		if not is_same(o.raw, raw):
			o.raw = raw
			if p.u == 1 and o.news.get("u", 0) != 1 and not main.held.card_up: main.print_card()
			_note(o, p)
			o.hear(p)
		o.shared = fleet.on
		o.cart = (main.buggy if p.q == net.me and not fleet.on else cart_of(p.q)) if p.q else fleet.of(id)
		if fleet.on and not o.cart and not p.q: o.cart = fleet.rolled_by(id)
		o.steers = o.cart != null and not p.q and fleet.on and fleet.mover(p.w - 1) == id
		if p.h == 3 and p.q == net.me and not o.rode: main.hud.say("", "%s got in" % o.title, 1.8)
		o.rode = p.h == 3 and p.q == net.me
		o.tick(dt, main.cam, not main.held.looking() and not main.held.card_up, main.held.looking())
		if not sides.shows(id): o.ball.visible = false; o._mark.visible = false
		if not o.v: continue
		var under: bool = o.ball.visible and o.ball.position.y < Course.level(o.ball.position.x, o.ball.position.z) and Course.is_wet(o.ball.position.x, o.ball.position.z)
		if under and not o.sunk: main.splash_at(Vector2(o.ball.position.x, o.ball.position.z), Vector2.ZERO, .7)
		o.sunk = under
		spots.append(Vector3(o.buggy.x, o.buggy.y, o.buggy.z))
		dots.append([Vector2(o.v[Other.X], o.v[Other.Z]), Other.COL[o.slot], o.title])
	main.buggy.others = fleet.spots(main.buggy) if fleet.on else spots
	sides.tick()
	_watch(dt)
	main.hud.map.others = dots
	main.hud.big_map.others = dots
	main.hud.show_group(_lines(), sides.on())

## What happened to somebody since we last heard.
func _note(o: Other, p: Dictionary) -> void:
	if p.h == 3 and (p.f % 2 == 1 or o.honks >= 0 and p.f > o.honks): # a toot can begin and end between two pieces of news
		var c: Buggy = o.cart if o.cart else null if o.shared else o.buggy
		if c: c.honk(.3) # until the next news, with some to spare
	o.honks = p.f
	if p.k:
		if o.hits >= 0 and int(p.k[0]) > o.hits: main.others_shot(p.k[1], p.k[2], p.k[3], clampi(int(p.k[4]), 0, Ball.PUTTER), clampf(p.k[5], 0, 1.2))
		o.hits = int(p.k[0])
	if o.news and o.news.r == p.r and p.o.size() > o.news.o.size() and p.o and not (at_will() and main.phase in ["swing", "back"]): # not while you hit, as others now come in at any time
		var i: int = p.o.size() - 1
		var id: String = players.find_key(o)
		var team := sides.on()
		if p.o[i] == Tally.GAVE and not (team and (sides.is_mate(id) or sides.members(sides.of(id))[0] != id)): main.hud.say("", "%s conceded the %s" % [gave_by(id), main.nth(i)], 3)
		if p.o[i] > 0 and not (team and (sides.is_mate(id) or sides.members(sides.of(id))[0] != id)):
			main.hud.say("", "%s finished the %s in %d" % [sides.called(sides.of(id)) if team else o.title, main.nth(i), p.o[i]], 3)
			Sfx.play("chime", .16)

## How somebody stands in the match, in a word or two.
static func standing_words(t: Dictionary, k: int) -> String:
	if not t.by: return ""
	if t.won.size() != 2: return Tally.many(t.won[k])
	var up: int = t.won[k] - t.won[1 - k]
	return "level" if not up else "%d %s" % [absi(up), "up" if up > 0 else "down"]

func _lines() -> Array:
	var out: Array = []
	var next: String = turn().get("id", "") if players else ""
	var r := standing() if match_play() else {}
	if sides.on(): return sides.lines(next, r)
	var k := -1
	for id: String in g.pl:
		var me := id == net.me
		if not me and not (players.has(id) and players[id].news and players[id].news.r == _round): continue
		var n: Dictionary = {} if me else players[id].news
		if Course.mats:
			var far: float = main.longest * Course.YD if me else n.y
			out.append([Other.COL[slot if me else players[id].slot], "%s  %s" % ["You" if me else named(id), "longest %d yd" % roundi(far) if far > 0 else "hitting balls"]])
			continue
		var hole: int = main.hole if me else n.hl
		var done: bool = main.phase == "done" if me else n.d
		var s: int = main.strokes if me else n.s
		var sum := 0
		var par := 0
		var o: Array = main.scores if me else n.o
		for i in o.size():
			if o[i] > 0:
				sum += o[i]
				par += Course.holes[i].par
		var text := "finished" if done else "hole %d, %s" % [hole + 1, "on the way to the tee" if (main.in_hand if me else n.hand) and s == 0 else "%d stroke%s" % [s, "" if s == 1 else "s"]]
		k += 1
		var how := Card.over(sum - par) if sum else ""
		if r: how = standing_words(r.t, k)
		if id == next: text += ", to play"
		out.append([Other.COL[slot if me else players[id].slot], "%s  %s  %s" % ["You" if me else named(id), how, text]])
	return out
