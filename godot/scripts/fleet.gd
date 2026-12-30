class_name Fleet extends Node3D
## Buggies that players share: whoever sits down first behind the wheel drives, and a friend can sit beside them. Free play has four, for anybody to drive.
## Alternate shot has one for each team, in its colour, which only that team drives.
## While somebody drives, their buggy is where their own news has it. Where each was last taken or left is in say, which everyone sends round (net key "c"):
## [how often it has changed hands, by whom, x, z, yaw, 1 if they are at the wheel]. Of two such entries the one with more changes counts, and if two sat down at once, the lower id has it.
const MANY := 4
const NEAR := 12.0 ## a buggy with somebody else this close is not called away from them
const FAR := 30.0 ## a team's buggy that is further from the ball than this comes along
var party: Party
var on := false
var teams := false ## one for each team: carts[0] is that of team 0
var carts: Array[Buggy] = [] ## those of this round
var _all: Array[Buggy] = [] ## every one that was ever made
var _colours := [] ## what each is painted in, as a number of Other.COL. -1 is white
var say: Array = []
var mine := -1 ## the one you drive
var _repeat := 0.0 ## for how long yet what changed is sent again and again, as news can get lost
var _wait := 0.0
var own: Buggy ## the one you have in every other game. Here it stands in when no buggy is free

func _init(p: Party) -> void: party = p

## At the start of every round. They wait by the first tee, in the same places for everyone.
func begin(yes: bool, for_teams := false) -> void:
	var m := party.main
	if not own: own = m.buggy
	on = yes
	teams = for_teams
	mine = -1
	m.buggy = own
	own.visible = not on
	for c in _all: c.visible = false
	if not on:
		if party.net: party.net.mine.erase("c")
		return
	var many := 2 if teams else MANY
	while _all.size() < many:
		var c: Buggy = m.new_buggy()
		add_child(c)
		_all.append(c)
	carts = _all.slice(0, many)
	_colours = carts.map(func(_c: Buggy) -> int: return -2)
	_paint()
	own.halt(); own.x = 999; own.z = 999; own.others = []
	say.clear()
	var h: Dictionary = Course.holes[0]
	for i in carts.size():
		var c := carts[i]
		c.visible = true
		c.others = carts.slice(0, i).map(func(b: Buggy) -> Vector3: return Vector3(b.x, b.y, b.z))
		c.park(h.tx, h.tz, atan2(h.dx, -h.dz), i)
		c.pose(0, false)
		say.append([0, "", c.x, c.z, c.yaw, 0])
	_send()

## A team may get somebody else as its first player halfway.
func _paint() -> void:
	for i in carts.size():
		var k := party.sides.colour(i) if teams else -1
		if k == _colours[i]: continue
		_colours[i] = k
		carts[i].paint(Other.COL[k] if k >= 0 else Color("f4f1e8"))

## Whether you may drive this one. With nobody in a team, its buggy is there for the others.
func may(i: int) -> bool:
	return not teams or i == party.sides.mine() or party.sides.members(i).is_empty()

## Your team's, or null in free play.
func ours() -> Buggy:
	return carts[party.sides.mine()] if teams and party.on else null

func _send() -> void:
	party.net.tell({"c": {"r": party._round, "a": say}})

## What somebody sent. Nothing in it is trusted.
static func check(x: Variant, round_: int, many := MANY) -> Array:
	if not x is Dictionary or not (x.get("r") is float or x.get("r") is int) or int(x.r) != round_ or not x.get("a") is Array or x.a.size() != many: return []
	var out := []
	for q: Variant in x.a:
		if not q is Array or q.size() != 6 or not (Net.ok_id(q[1]) or q[1] is String and q[1] == ""): return []
		for i: int in [0, 2, 3, 4, 5]: if not (q[i] is float or q[i] is int) or not is_finite(q[i]): return []
		out.append([clampi(int(q[0]), 0, 1_000_000), q[1], clampf(q[2], -2000, 2000), clampf(q[3], -2000, 2000), clampf(q[4], -100, 100), 1 if q[5] == 1.0 else 0])
	return out

static func newer(a: Array, b: Array) -> bool:
	return a[0] > b[0] if a[0] != b[0] else a[5] > b[5] if a[5] != b[5] else a[1] < b[1] # sitting down goes before leaving it

## Who drives this one, or empty. Nobody does while it rolls on without its driver.
func driver(i: int) -> String:
	return "" if rolling(i) else mover(i)

## Whether whoever drove it jumped out and it has not stopped yet. Until then their news still says where it is, and anybody who may drive it can jump in.
func rolling(i: int) -> bool:
	if mine == i: return carts[i].loose
	var id := mover(i)
	var n: Dictionary = party.players[id].news if id else {}
	return n and n.r == party._round and n.w == i + 1 and (n.h != 3 or n.q != "")

## The one that rolls on after this friend jumped out, or null.
func rolled_by(id: String) -> Buggy:
	for i in carts.size(): if mine != i and mover(i) == id and rolling(i): return carts[i]
	return null

## How fast this one rolls with nobody at the wheel.
func pace(c: Buggy) -> float:
	var i := carts.find(c)
	return party.players[mover(i)].pace if on and i >= 0 and mine != i and rolling(i) else 0.0

## Those you may take the wheel of.
func vacant() -> Array:
	return range(carts.size()).filter(func(i: int) -> bool: return may(i) and driver(i) == "").map(func(i: int) -> Buggy: return carts[i]) if on else []

## Whose news says where this one is, or empty.
func mover(i: int) -> String:
	if mine == i: return party.net.me
	return say[i][1] if say[i][5] == 1 and party.players.has(say[i][1]) else ""

## Which one this friend is at the wheel of, or -1.
func _wheel(id: String) -> int:
	var o: Other = party.players.get(id)
	return o.news.w - 1 if o and o.visible and o.news and o.news.r == party._round and o.news.h == 3 and o.news.q == "" else -1

## The one this player drives, or null.
func of(id: String) -> Buggy:
	var i := (mine if mine < 0 or not carts[mine].loose else -1) if id == party.net.me else _wheel(id)
	return carts[i] if on and i >= 0 else null

func _put(i: int, by: String, at_wheel := false) -> void:
	var c := carts[i]
	say[i] = [say[i][0] + 1, by, snappedf(c.x, .001), snappedf(c.z, .001), snappedf(c.yaw, .001), int(at_wheel)]
	_repeat = .5
	_send()

## Called every frame, before anybody is drawn: takes in the news, and sees whether you have sat down or got out.
func tick(dt: float) -> void:
	if not on: return
	_paint()
	var m := party.main
	_wait -= dt
	if _repeat > 0:
		_repeat -= dt
		if _wait <= 0: _wait = .1; _send()
	for id: String in party.net.known:
		var a := check(party.net.known[id].pres.get("c"), party._round, carts.size())
		for i in a.size():
			if not newer(a[i], say[i]): continue
			var c := carts[i]
			say[i] = a[i]
			if mine == i: # they sat down before you
				mine = -1
				c.loose = false
				if m.phase == "drive" and not m.aboard:
					m.leave_wheel()
					m.hud.say("", "%s has this buggy" % party.named(a[i][1]), 2)
			if mover(i) == "":
				c.snap = Vector2(c.x - a[i][2], c.z - a[i][3]).length() > 1
				c.x = a[i][2]; c.z = a[i][3]; c.yaw = a[i][4]
				c.halt()
	var driving: bool = m.phase == "drive" and not m.aboard
	if mine >= 0 and (m.buggy != carts[mine] if driving else not carts[mine].loose): _leave()
	if driving and mine < 0 and m.buggy in carts:
		mine = carts.find(m.buggy)
		_put(mine, party.net.me, true)
	for i in carts.size():
		if mover(i): say[i][2] = carts[i].x; say[i][3] = carts[i].z; say[i][4] = carts[i].yaw # for whoever joins, and if the driver drops out
	if not driving and mine < 0: m.buggy = _nearest(m.P if m.phase in ["roam", "drive"] else m.eye)
	for i in carts.size(): if carts[i] != m.buggy and mover(i) == "": carts[i].pose(dt, false)

## You are done with the one you drove, and it stands where it is.
func _leave() -> void:
	var i := mine
	mine = -1
	carts[i].halt()
	_put(i, party.net.me)

## The nearest that you may drive and nobody does.
func _nearest(p: Vector3) -> Buggy:
	var best := own
	var d := INF
	for i in carts.size():
		if may(i) and driver(i) == "" and carts[i].gap(p.x, p.z) < d: best = carts[i]; d = best.gap(p.x, p.z)
	return best

## Who keeps you from calling this one: at the wheel, or right beside it. Someone of the other team who stands by yours does not count.
func _user(i: int) -> String:
	if driver(i): return driver(i)
	for id: String in party.players:
		var o: Other = party.players[id]
		if (not teams or party.sides.is_mate(id)) and o.visible and o.v and carts[i].gap(o.v[Other.X], o.v[Other.Z]) < NEAR: return id
	return ""

## Why none comes when you call.
func refusal() -> String:
	if not teams: return "All four buggies are being used"
	var i := party.sides.mine()
	return "%s %s your buggy" % [party.named(_user(i)), "is driving" if driver(i) else "is beside"]

## You went straight to your ball or the next tee. Your team's buggy comes too, unless your partner has it.
func follow(p: Vector3, yaw: float) -> void:
	if mine >= 0 and carts[mine].loose: _leave()
	if teams and party.on and mine < 0 and carts[party.sides.mine()].gap(p.x, p.z) > FAR: call_over(p, yaw, 0)

## Brings the nearest one that you may drive and nobody is using. False if there is none.
func call_over(p: Vector3, yaw: float, slot: int) -> bool:
	var best := -1
	for i in carts.size():
		var c := carts[i]
		if not may(i) or best >= 0 and c.gap(p.x, p.z) >= carts[best].gap(p.x, p.z): continue
		if _user(i): continue
		best = i
	if best < 0: return false
	carts[best].others = spots(carts[best])
	carts[best].park(p.x, p.z, yaw, slot)
	_put(best, party.net.me)
	return true

## Whether this friend still counts as driving it.
func held_by(c: Buggy, id: String) -> bool:
	var i := carts.find(c)
	return i >= 0 and driver(i) == id

## Takes the wheel of the one you sit in, once whoever drove it has got out.
func slide_over(c: Buggy) -> bool:
	var i := carts.find(c)
	if not on or i < 0 or not may(i) or driver(i): return false
	party.main.buggy = c
	return true

## Where the others stand, for one that drives.
func spots(but: Buggy) -> Array:
	return carts.filter(func(c: Buggy) -> bool: return c != but).map(func(c: Buggy) -> Vector3: return Vector3(c.x, c.y, c.z))

## How far the nearest is from here.
func gap(x: float, z: float) -> float:
	return carts.reduce(func(d: float, c: Buggy) -> float: return minf(d, c.gap(x, z)), INF) if on else INF
