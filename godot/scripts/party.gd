class_name Party extends Node3D
## Playing with other people. Everyone plays the same hole at the same time, and the next tee opens when the whole group has finished.
## The host keeps the group: e counts its changes, r is the round, st is lobby or play, h the hole the host is on, c the course, w a seed for the wind, and
## pl the players in order. If the host leaves, the next player in the list takes over.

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
const PATIENCE := 120.0 ## seconds before you may play on without the others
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
var _done_at := -1.0
var main: Node3D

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
		if hosting: _put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, w = 0, tp = main.jumps, pl = [net.me]})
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
	return {c = clampi(int(c), 0, Courses.ALL.size() - 1) if c is float or c is int else 0, e = int(x.e), r = int(x.r), h = clampi(int(x.h), 0, 17), w = int(x.w), tp = x.get("tp") != false, st = "play" if x.get("st") == "play" else "lobby", pl = x.pl.filter(Net.ok_id).slice(0, 4)}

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

## Starts the first round, or a new one.
func play() -> void:
	if not host: return
	_put(_with({r = g.r + 1, st = "play", h = 0, c = Course.id, w = randi() % 1_000_000}))
	_sync()

var _jump := true ## what you were last told about it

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
	if host:
		var pl: Array = g.pl.filter(func(id: String) -> bool: return id == net.me or net.known.has(id) or _t - _seen.get(id, -99.0) < 5)
		for id: String in net.known:
			if not id in pl and pl.size() < 4 and _names.has(id): pl.append(id)
		if pl != g.pl or g.st == "play" and on and g.h != main.hole: _put(_with({pl = pl, h = main.hole if on else g.h}))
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
				_done_at = -1
				_jump = g.tp
				began.emit()
			elif on and _jump != g.tp:
				_jump = g.tp
				if not host: main.hud.say("", "The host turned %s going straight to your ball" % ("on" if _jump else "off"), 3)
	for id: String in players.keys():
		if not g or not id in g.pl or not _here(id):
			if on: main.hud.say("", named(id) + " left", 2.2)
			players[id].queue_free()
			players.erase(id)
	changed.emit()

## The same wind for everyone on a hole.
func wind(hole: int) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = g.w * 100 + hole
	return Vector2.from_angle(r.randf() * TAU) * (1 + r.randf() * 3.5)

# ---------- who is where ----------
## Has this player finished a hole?
func _past(o: Other, hole: int) -> bool:
	return o.news and o.news.r == _round and (o.news.hl > hole or o.news.d)

## The players still on a hole before this one.
func behind(hole: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in players:
		var o: Other = players[id]
		if o.news and o.news.r == _round and not _past(o, hole - 1): out.append(named(id))
	return out

## May you tee off here? The group plays the holes together.
func open(hole: int) -> bool:
	return not on or hole == 0 or behind(hole).is_empty() or _done_at >= 0 and _t - _done_at > PATIENCE

func finished_hole() -> void:
	_done_at = _t

## Everyone has finished the round.
func all_in() -> bool:
	return players.values().all(func(o: Other) -> bool: return not o.news or o.news.r != _round or o.news.d)

## Whose buggy you could get into from here, within this far: the nearest with nobody in the other seat. Empty if there is none.
func lift_near(p: Vector3, reach: float) -> String:
	var best := ""
	for id: String in players:
		var o: Other = players[id]
		if not o.visible or not o.v or not o.news or o.news.r != _round or o.news.q or _riding(id) or o.pace > 4: continue
		var d := o.buggy.gap(p.x, p.z)
		if d < reach: reach = d; best = id
	return best

## Whether someone else hits balls from this mat.
func at_mat(m: Vector2) -> bool:
	for id: String in players:
		var o: Other = players[id]
		if o.news and o.news.r == _round and o.news.h < 2 and Vector2(o.news.v[Other.OX], o.news.v[Other.OZ]).distance_to(m) < 1: return true
	return false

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

func rows() -> Array:
	var out: Array = []
	for id: String in g.get("pl", []):
		if id == net.me: out.append({n = name_, s = main.scores, now = main.strokes})
		elif players.has(id) and players[id].news and players[id].news.r == _round: out.append({n = named(id), s = players[id].news.o, now = players[id].news.s})
	return out

func _tell() -> void:
	var m := main
	var how: int = {"drive": 3, "roam": 2, "aim": 0, "fading": 0}.get(m.phase, 1)
	var b: Ball = m.ball
	var walking := how >= 2
	var o: Vector2 = m.from if b.moving or m.phase in ["wait", "done"] else Vector2(b.x, b.z)
	var at: Vector3 = m.P if walking else m.eye
	var v := [at.x, -m.duck if m.duck > 0 else m.lift(), at.z, m.yaw if walking else m.aim, m.tilt if walking else m.pitch, b.x, -50.0 if m.drop > 0 else b.y, b.z, m.buggy.x, m.buggy.y, m.buggy.z, m.buggy.yaw, m.buggy.steer, m.sw.a, m.sw.hand, m.step, m.aim, m.sw.off, o.x, o.y]
	net.tell({"p": {"r": _round, "h": how, "c": m.club, "s": m.strokes, "q": m.aboard, "y": roundf(m.longest * Course.YD), "d": 1 if m.phase == "done" else 0, "hl": m.hole, "t": 1 if m.in_hand and how >= 2 else 0, "k": hit.map(_short), "o": m.scores, "v": v.map(_short)}})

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
			o = Other.new(g.pl.find(id), named(id))
			players[id] = o
			add_child(o)
		o.dress(net.known[id].pres.get("l"))
		var raw: Dictionary = net.known[id].pres.p
		if not is_same(o.raw, raw):
			o.raw = raw
			_note(o, p)
			o.hear(p)
		o.cart = (main.buggy if p.q == net.me else players[p.q].buggy if players.has(p.q) else null) if p.q else null
		if p.h == 3 and p.q == net.me and not o.rode: main.hud.say("", "%s got in" % o.title, 1.8)
		o.rode = p.h == 3 and p.q == net.me
		o.tick(dt, main.cam, not main.held.looking() and not main.held.card_up)
		if not o.v: continue
		var under: bool = o.ball.visible and o.ball.position.y < Course.level(o.ball.position.x, o.ball.position.z) and Course.is_wet(o.ball.position.x, o.ball.position.z)
		if under and not o.sunk: main.splash_at(Vector2(o.ball.position.x, o.ball.position.z), Vector2.ZERO, .7)
		o.sunk = under
		spots.append(Vector3(o.buggy.x, o.buggy.y, o.buggy.z))
		dots.append([Vector2(o.v[Other.X], o.v[Other.Z]), Other.COL[o.slot], o.title])
	main.buggy.others = spots
	main.hud.map.others = dots
	main.hud.big_map.others = dots
	main.hud.show_group(_lines())

## What happened to somebody since we last heard.
func _note(o: Other, p: Dictionary) -> void:
	if p.k:
		if o.hits >= 0 and int(p.k[0]) > o.hits: main.others_shot(p.k[1], p.k[2], p.k[3], clampi(int(p.k[4]), 0, Ball.PUTTER), clampf(p.k[5], 0, 1.2))
		o.hits = int(p.k[0])
	if o.news and o.news.r == p.r and p.o.size() > o.news.o.size() and p.o:
		var i: int = p.o.size() - 1
		if p.o[i] > 0:
			main.hud.say("", "%s finished the %s in %d" % [o.title, main.nth(i), p.o[i]], 3)
			Sfx.play("chime", .16)

func _lines() -> Array:
	var out: Array = []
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
		out.append([Other.COL[slot if me else players[id].slot], "%s  %s  %s" % ["You" if me else named(id), Card.over(sum - par) if sum else "", text]])
	return out
