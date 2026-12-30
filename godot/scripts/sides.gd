class_name Sides extends RefCounted
## Teams that share a ball. In alternate shot partners take turns to hit it: one tees off on the odd holes and the other on the even ones, and penalty strokes
## do not change whose turn it is. In a scramble everybody hits from the same spot, the team picks the best ball, and all play on from there.
##
## Whoever settles where the team's ball lies tells the others (net key "b"), and each of them takes over the newest: see newer(). In a scramble everyone also
## tells how their own shot of this round went (key "a").

enum {OWN, ALTERNATE, SCRAMBLE, TOGETHER, FREE} ## how a group plays. TOGETHER is a scramble with everyone in one team, FREE is everyone their own ball without turns
const NAMES := ["Own ball", "Alternate shot", "Scramble in teams", "Scramble together", "Free play"]
const MOST := 2 ## players in a team in alternate shot
var p: Party
var mode := OWN ## of this round
var ball := {} ## your team's ball as you have taken it over: r round, o scores, n shots since the tee (rounds of shots in a scramble), s strokes, x, z, k the shots, by who settled it
var tried := {} ## your own shot of this round of a scramble: r, h hole, n, x, z, cost in penalty strokes, e the shot
var _heard := {} ## what others sent, checked: key and id: [as it came, checked]

func _init(party: Party) -> void:
	p = party

func on() -> bool:
	return p.on and mode in [ALTERNATE, SCRAMBLE, TOGETHER] and not Course.mats

# ---------- who is in which team ----------
## The team of everyone in the list, where the host has not put them in one: the smaller.
static func share_out(pl: Array, was: Dictionary) -> Dictionary:
	var out := {}
	for id: String in pl: if was.has(id): out[id] = was[id]
	for id: String in pl: if not out.has(id): out[id] = 1 if out.values().count(0) > out.values().count(1) else 0
	return out

func of(id: String) -> int:
	return 0 if mode == TOGETHER else int(p.g.get("tm", {}).get(id, 0))

func members(t: int) -> Array:
	return p.g.get("pl", []).filter(func(id: String) -> bool: return p._here(id) and of(id) == t)

func mine() -> int:
	return of(p.net.me)

func is_mate(id: String) -> bool:
	return on() and id != p.net.me and of(id) == mine()

## The teams with somebody in them.
func teams() -> Array:
	return [0, 1].filter(func(t: int) -> bool: return not members(t).is_empty())

## The colour of a team is that of its first player, as a number of Other.COL. -1 if nobody is in it.
func colour(t: int) -> int:
	var ids := members(t)
	if not ids: return -1
	return p.slot if ids[0] == p.net.me else p.players[ids[0]].slot if p.players.has(ids[0]) else p._colour(p.g.pl.find(ids[0]))

## The players of a team, by name.
func called(t: int, and_ := " and ") -> String:
	var out := []
	for id: String in members(t):
		if id == p.net.me: out.push_front("You")
		else: out.append(p.named(id))
	return out[0] if out.size() == 1 else ", ".join(out.slice(0, -1)) + and_ + out[-1] if out else ""

## Everyone in your team hits from the same spot. On your own you simply play your ball.
func tries() -> bool:
	return on() and mode >= SCRAMBLE and members(mine()).size() > 1

# ---------- where the balls are ----------
static func _num(x: Variant, lo: float, hi: float) -> float:
	return clampf(x, lo, hi) if (x is float or x is int) and is_finite(x) else 0.0

## A shot as it is sent: club, how far, where it came to rest and who hit it. A penalty stroke is [-1].
static func _shot(x: Variant) -> Array:
	if not x is Array or x.size() != 4: return [-1]
	return [clampi(int(_num(x[0], 0, 99)), 0, Ball.PUTTER), _num(x[1], 0, 2000), Party.tidy(x[2]), Party.tidy(x[3])]

static func check(x: Variant) -> Dictionary:
	if not x is Dictionary or not x.get("o") is Array or not x.get("k") is Array: return {}
	return {r = int(_num(x.get("r"), 0, 1e6)), o = x.o.slice(0, 18).map(func(q: Variant) -> int: return int(_num(q, Tally.GIVEN, 99))), n = int(_num(x.get("n"), 0, 99)), s = int(_num(x.get("s"), 0, 99)),
		x = _num(x.get("x"), -2000, 2000), z = _num(x.get("z"), -2000, 2000), k = x.k.slice(0, 40).map(_shot), by = x.by if Net.ok_id(x.get("by")) else ""}

static func check_try(x: Variant) -> Dictionary:
	if not x is Dictionary: return {}
	return {r = int(_num(x.get("r"), 0, 1e6)), h = int(_num(x.get("h"), 0, 18)), n = int(_num(x.get("n"), 0, 99)), x = _num(x.get("x"), -2000, 2000), z = _num(x.get("z"), -2000, 2000), cost = int(_num(x.get("cost"), 0, 2)), e = _shot(x.get("e"))}

func _of(id: String, key: String, how: Callable) -> Dictionary:
	var raw: Variant = p.net.known[id].pres.get(key) if p.net.known.has(id) else null
	var was: Array = _heard.get(key + id, [])
	if not was or not is_same(was[0], raw): was = [raw, how.call(raw)]; _heard[key + id] = was
	return was[1] if was[1].get("r", -1) == p._round else {}

func told(id: String) -> Dictionary:
	return ball if id == p.net.me else _of(id, "b", check)

func tried_by(id: String, b: Dictionary) -> Dictionary:
	var a := tried if id == p.net.me else _of(id, "a", check_try)
	return a if a and b and a.r == b.r and a.h == b.o.size() and a.n == b.n else {}

## Whether a says more than b. One that nobody has settled, from someone who has only just joined, says least. If two settle the same shot at once, everyone keeps to one of them.
static func newer(a: Dictionary, b: Dictionary) -> bool:
	if not b: return true
	if (a.by == "") != (b.by == ""): return a.by != ""
	if a.o.size() != b.o.size(): return a.o.size() > b.o.size()
	return a.n > b.n if a.n != b.n else a.by < b.by

func newest(t: int) -> Dictionary:
	var best := {}
	for id: String in members(t):
		var b := told(id)
		if b and newer(b, best): best = b
	return best

## Whether you have taken over the last that was settled.
func fresh() -> bool:
	return not ball.is_empty() and not newer(newest(mine()), ball)

# ---------- whose turn it is ----------
## In the middle of a shot, and not one the group plays on without.
func _playing_it(id: String, b: Dictionary) -> bool:
	return _busy(id) and not p._passed(id, b.o.size(), b.s)

func _busy(id: String) -> bool:
	if id == p.net.me: return p._busy()
	var o: Other = p.players.get(id)
	return o and o.news and o.news.r == p._round and o.news.b

## Who of a team may hit now: one in alternate shot, and everybody who has not yet in a scramble.
func due(t: int, b: Dictionary) -> Array:
	var ids := members(t)
	if not ids or not b: return []
	var here := func(id: String) -> bool: return not p._passed(id, b.o.size(), b.s) # not one the group plays on without
	if mode == ALTERNATE:
		var next: Array = range(ids.size()).map(func(i: int) -> String: return ids[(b.o.size() + b.n + i) % ids.size()])
		return (next.filter(here) + next).slice(0, 1) # a partner hits for one who is away
	var left := ids.filter(func(id: String) -> bool: return not tried_by(id, b))
	var now := left.filter(here)
	return now if now or left.size() < ids.size() else left

## Everyone who may hit on this hole, as Party._playing has them.
func playing(hole: int) -> Array:
	var out := []
	for t: int in teams():
		var b := newest(t)
		if not b or b.o.size() != hole: continue
		var ids := members(t).filter(_playing_it.bind(b))
		var busy := not ids.is_empty()
		if not busy: ids = due(t, b)
		for id: String in ids:
			out.append({id = id, s = b.s, o = b.o, i = t * 10 + p.g.pl.find(id), busy = busy, stage = 0 if b.n == 0 else 2 if Course.surface(b.x, b.z) == "green" else 1, d = snappedf(Course.pin.distance_to(Vector2(b.x, b.z)), .01) if b.n else 0.0})
	return out

## Somebody in your team is hitting your ball, so it is theirs you see and not your own.
func mate_hits() -> bool:
	return on() and mode == ALTERNATE and members(mine()).any(func(id: String) -> bool: return id != p.net.me and _busy(id))

## Whether to show the ball this player says they have. Your team's is on the ground only once.
func shows(id: String) -> bool:
	if on() and mode == ALTERNATE and not is_mate(id): # two of the other team have the same ball too: whoever hits it, or else who hit it last
		var ids := members(of(id))
		var now := ids.filter(_busy)
		var last: String = newest(of(id)).get("by", "")
		return id == (now[0] if now else last if last in ids else ids[0]) if ids else true
	return not is_mate(id) or _busy(id) or mode >= SCRAMBLE and not tried_by(id, ball).is_empty()

## You have hit in this round of a scramble.
func have_hit() -> bool:
	return tries() and not tried_by(p.net.me, ball).is_empty()

func wait_words() -> String:
	if have_hit():
		if ready(): return "Press a number to choose a ball"
		var ids := members(mine())
		for id: String in ids: if id != p.net.me and _busy(id): return "%s is playing" % p.named(id)
		for id: String in due(mine(), ball): return "Waiting for %s to hit" % p.named(id)
		return "Waiting for your team"
	var t := p.turn()
	if t and not t.busy and is_mate(t.id): return "%s %s" % [p.named(t.id), "tees off here" if t.stage == 0 else "plays this shot"] if mode == ALTERNATE else "%s hits first" % p.named(t.id)
	return ""

## Who hits after the shot you have just played, or empty if that is you.
func after() -> String:
	if not on() or mode != ALTERNATE: return ""
	var ids := members(mine())
	if not ids: return ""
	var id: String = ids[(ball.o.size() + ball.n + 1) % ids.size()]
	return "" if id == p.net.me else p.named(id)

# ---------- your team's ball ----------
## A round starts. Until somebody settles a shot, whoever is already playing knows better than you.
func begin() -> void:
	tried = {}
	ball = {r = p._round, o = p.main.scores.duplicate(), n = 0, s = 0, x = 0.0, z = 0.0, k = [], by = ""}
	if on(): p.net.tell({"b": ball, "a": null})

func _settle(o: Array, n: int, s: int, x: float, z: float, k: Array) -> void:
	ball = {r = p._round, o = o.duplicate(), n = n, s = s, x = x, z = z, k = k, by = p.net.me}
	p.net.tell({"b": ball})

static func pack(s: Dictionary) -> Array:
	return [-1] if s.has("pen") else [s.c, Party._short(s.d), s.to, s.get("who", "")]

static func unpack(k: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Array in k: out.append({pen = true} if e.size() < 4 else {c = e[0], n = Ball.CLUBS[e[0]].n, d = e[1], to = e[2], who = e[3]})
	return out

## Your ball has come to rest, or you have dropped it. cost: the penalty strokes your team would pay to play on from there in a scramble.
func landed(x: float, z: float, cost := 0) -> void:
	if not on(): return
	if tries():
		tried = {r = p._round, h = ball.o.size(), n = ball.n, x = x, z = z, cost = cost, e = pack(p.main.shots[-1])}
		p.net.tell({"a": tried})
	else: _settle(p.main.scores, ball.n + 1, p.main.strokes, x, z, p.main.shots.map(pack))

func holed() -> void:
	if on(): _settle(p.main.scores, 0, 0, 0, 0, [])

## The balls your team can pick from, the best first.
func choices() -> Array:
	var out := []
	for id: String in members(mine()):
		var a := tried_by(id, ball)
		if a: out.append({who = id, x = a.x, z = a.z, cost = a.cost, e = a.e, d = Course.pin.distance_to(Vector2(a.x, a.z))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost if a.cost != b.cost else a.d < b.d)
	if out and out[0].cost > 0: # nobody has one in play, so the team may also hit again
		var m := p.main
		var at: Vector2 = Vector2(ball.x, ball.z) if ball.n else m.from
		out.append({who = "", x = at.x, z = at.y, cost = 1, e = out[0].e, d = Course.pin.distance_to(at)})
	return out

## Everyone in your team has hit, but for those the group plays on without.
func ready() -> bool:
	if not on() or mode < SCRAMBLE or not fresh() or ball.o.size() != p.main.hole: return false
	var ids := members(mine())
	return ids.any(func(id: String) -> bool: return not tried_by(id, ball).is_empty()) and not ids.any(_playing_it.bind(ball)) and due(mine(), ball).is_empty()

func pick(i: int) -> void:
	if not ready() or not _free(): return
	var all := choices()
	if i < 0 or i >= all.size(): return
	var c: Dictionary = all[i]
	var k: Array = ball.k + [c.e]
	for n: int in c.cost: k.append([-1])
	_settle(ball.o, ball.n + 1, ball.s + 1 + c.cost, c.x, c.z, k)
	p.main.take_over(ball)

func _choice_words() -> Array:
	var out := []
	var all := choices()
	for c: Dictionary in all:
		var whose := "Your ball" if c.who == p.net.me else p.named(c.who) + "'s ball" if c.who else "Hit again from the same spot"
		var how: String = "" if not c.who else ", " + ("on the green" if c.e[2] == "Green" else c.e[2].to_lower())
		out.append("%d   %s, %s to the pin%s%s" % [out.size() + 1, whose, Course.pin_text(c.x, c.z), how, ". %d penalty stroke%s" % [c.cost, "" if c.cost == 1 else "s"] if c.cost else ". The closest" if not out and all.size() > 1 else ""])
	return out

func _free() -> bool:
	return p.main.phase in ["aim", "roam", "drive"]

## Takes over what a partner has settled, once you are not in the middle of something.
func tick() -> void:
	if not on():
		p.main.hud.show_choice([])
		return
	var b := newest(mine())
	if b and newer(b, ball) and _free():
		ball = b
		p.net.tell({"b": ball}) # so that it is not lost if they leave
		p.main.take_over(b)
	var up := ready() and _free()
	if up and members(mine()).size() == 1 and choices().size() == 1: # your partners have left
		pick(0)
		up = false
	p.main.hud.show_choice(_choice_words() if up else [])

## How your ball got to where it is.
func last_words() -> String:
	if not on() or not ball or not ball.n or ball.by == p.net.me and mode == ALTERNATE: return ""
	var hits: Array = ball.k.filter(func(e: Array) -> bool: return e.size() == 4)
	if not hits or members(mine()).size() < 2: return ""
	var e: Array = hits[-1]
	var where: String = "%s to the pin" % Course.pin_text(ball.x, ball.z)
	if mode == ALTERNATE: return "%s hit it %s. %s" % [e[3], Course.dist_text(e[1], Ball.CLUBS[e[0]].putt and hits.size() > 1 and hits[-2][2] == "Green"), where]
	return "From %s ball. %s" % ["your" if e[3] == p.name_ else e[3] + "'s", where]

## What this kind of game is, as the round starts.
func intro() -> String:
	var ids := members(mine())
	var with := called(mine())
	if ids.size() < 2: return "You play by yourself against %s" % called(1 - mine()) if members(1 - mine()) else "You play by yourself"
	if mode == ALTERNATE: return "%s share a ball. %s" % [with, "You tee off on the odd holes" if ids[0] == p.net.me else "You tee off on the even holes" if ids[1] == p.net.me else "Take turns to hit it"]
	return "%s all hit, then pick the best ball" % with

# ---------- for the lists ----------
func rows() -> Array:
	var out := []
	for t: int in teams():
		var b := newest(t)
		if b: out.append({id = members(t)[0], n = called(t, " & "), full = called(t), s = b.o, now = b.s, t = t})
	return out

func lines(next: String, r: Dictionary) -> Array:
	var out := []
	var all := rows()
	for k in all.size():
		var t: int = all[k].t
		var b := newest(t)
		var ids := members(t)
		var sum := 0
		var par := 0
		for i in b.o.size(): if b.o[i] > 0: sum += b.o[i]; par += Course.holes[i].par
		var how := Card.over(sum - par) if sum else ""
		if r: how = p.standing_words(r.t, k)
		var text := "finished" if b.o.size() >= 18 else "hole %d, %d stroke%s" % [b.o.size() + 1, b.s, "" if b.s == 1 else "s"]
		if next in ids: text += ", %s to play" % ("you" if next == p.net.me else p.named(next))
		elif mode >= SCRAMBLE and due(t, b).is_empty() and b.o.size() < 18: text += ", choosing a ball"
		out.append([Other.COL[colour(t)], "  ".join([all[k].full, how, text].filter(func(s: String) -> bool: return s != ""))])
	return out
