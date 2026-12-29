class_name CareerStats extends RefCounted
## Works out your statistics from what scripts/career.gd wrote down. Use pages(lines), or add one by adding to the count in _hole or _shot and a row in pages.
## A page is {name, blocks}, and a block is {head, rows, cols}: rows are lists of words, one for each of cols, or a name and a value where there are no cols.
const NEAR := 30 / 1.0936 ## closer than this, off the green, is the short game
const SAND := 50 / 1.0936 ## and from a bunker this
const REACH := 230 / 1.0936 ## no further than this from the pin, a shot goes at the green
const PUTTS := [3, 6, 10, 20, 30, 1000] ## feet
const BANDS := [75, 125, 175, 230] ## yards
const NONE := "–"

var n := {} ## all kinds of counts and sums
var top := {} ## records: what: [value, words]
var clubs: Array[Dictionary] = []
var courses := {} ## number: {totals, over, best: {hole: score}, sum, times, birdies}
var pairs := {} ## friend: [won, tied, lost]
var rounds: Array[Dictionary] = [] ## finished: {t, c, s, over}
var aces: Array[String] = []
var _run := {} ## the round the last hole was in
var _pars := 0 ## holes at par or better in a row
var _twos := 0 ## and without three putts
var _was := 0 ## how the hole before went, against par

static func pages(lines: Array[Dictionary]) -> Array[Dictionary]:
	var s := CareerStats.new()
	for i in Ball.CLUBS.size(): s.clubs.append({n = 0, full = 0, sum = 0.0, far = 0.0, at = 0, hit = 0})
	for l in lines: s._line(l)
	return s._pages()

## Only what happened since the round before the last so many: how you play lately.
static func lately(lines: Array[Dictionary], many: int) -> Array[Dictionary]:
	var seen := 0
	for i in range(lines.size() - 1, -1, -1):
		if lines[i].get("k") in ["round", "old"]:
			seen += 1
			if seen > many: return lines.slice(i + 1)
	return lines

static func finished(lines: Array[Dictionary]) -> int:
	return lines.filter(func(l: Dictionary) -> bool: return l.get("k") in ["round", "old"]).size()

func _line(l: Dictionary) -> void:
	var c := int(l.get("c", 0))
	if c < 0 or c >= Courses.ALL.size(): return
	match l.get("k"):
		"hole": if l.get("sh") is Array: _hole(l, c)
		"round": if l.get("s") is Array and l.get("p") is Array and l.s.size() == 18 and l.p.size() == 18: _round(l, c)
		"old": _total(c, int(l.get("s", 0)), 0, int(l.get("s", 0)) - _par_of(c))
		"result": if l.get("foes") is Array: _result(l)
		"range":
			_add("balls", l.get("n", 0))
			_most("range", l.get("far", 0.0), "")

static func _par_of(c: int) -> int:
	return Courses.ALL[c].plan.reduce(func(a: int, h: Dictionary) -> int: return a + h.par, 0)

func _add(k: String, v: float = 1) -> void: n[k] = n.get(k, 0.0) + v
func _if(yes: bool, k: String) -> void: if yes: _add(k)
func _sum(k: String, v: float) -> void:
	_add(k, v)
	_add(k + "#")

func _most(k: String, v: float, words: String) -> void:
	if not top.has(k) or v > top[k][0]: top[k] = [v, words]
func _least(k: String, v: float, words: String) -> void:
	if not top.has(k) or v < top[k][0]: top[k] = [v, words]

static func date(t: float) -> String:
	if t <= 0: return "Before this was kept"
	var d := Time.get_datetime_dict_from_unix_time(int(t) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d %s %d" % [d.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.year]

static func _nth(i: int) -> String:
	return "%d%s" % [i, "th" if i in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(i % 10, "th")]

func _course(c: int) -> Dictionary:
	if not courses.has(c): courses[c] = {totals = [], over = [], best = {}, sum = {}, times = {}, par = {}}
	return courses[c]

# ---------- adding up ----------
func _hole(l: Dictionary, c: int) -> void:
	var h := int(l.h)
	var par := int(l.p)
	var s := int(l.s)
	var team := int(l.get("tm", 0)) > 0
	var when := "%s, %s, %s" % [Courses.ALL[c].name, _nth(h + 1), date(l.get("t", 0))]
	var day := "%s, %s" % [Courses.ALL[c].name, date(l.get("t", 0))]
	var all: Array = l.sh.filter(func(q: Variant) -> bool: return q is Array and q.size() > Career.AIM)
	for q: Array in all: _shot(q, par, l, when)
	_add("walked", l.get("wk", 0)); _add("driven", l.get("bg", 0)); _add("seconds", l.get("sec", 0)); _add("again", l.get("re", 0))
	if s == Tally.GAVE: _add("conceded")
	if s == Tally.GIVEN: _add("given")
	if team or s <= 0: # no score of your own
		_was = 0
		return
	_add("holes")
	var over := s - par
	_add("over", over)
	_add("strokes", s)
	_sum("par%d" % par, s)
	_add("ace" if s == 1 else "score%d" % clampi(over, -3, 3))
	if s == 1: aces.append(when + ("" if all.is_empty() else ", %s, %s" % [Ball.CLUBS[int(all[-1][Career.CLUB])].n.to_lower(), Course.dist_text(l.get("l", 0))]))
	_most("worst", s, "%d on the %s of %s" % [s, _nth(h + 1), Courses.ALL[c].name])
	_pars = _pars + 1 if over <= 0 else 0
	_most("pars", _pars, "to " + when)
	var key := "%d %s" % [c, l.get("r", "")]
	if _run.get("key") != key or h != _run.last + 1: _run = {key = key, last = h, first = h, putts = 0, greens = 0, birdies = 0, fair = 0, whole = true}
	elif _was > 0:
		_add("after")
		_if(over < 0, "bounced")
	_run.last = h
	_was = over
	_run.birdies += int(over < 0)
	var q := _course(c)
	if int(l.get("y", 1)) == int(Courses.ALL[c].get("layout", 1)):
		q.best[h] = mini(s, q.best.get(h, 99))
		q.sum[h] = q.sum.get(h, 0) + s
		q.times[h] = q.times.get(h, 0) + 1
		q.par[h] = par
	if all.is_empty() or int(all[0][Career.NTH]) != 1:
		_run.whole = false
		return # you began it before all this was written down
	# from here on every stroke is known
	_add("whole")
	_add("penalties", maxi(0, s - all.size()))
	var greens := all.filter(func(x: Array) -> bool: return x[Career.TO_LIE] in ["green", "hole"] and int(x[Career.NTH]) <= par - 2)
	var hit := not greens.is_empty()
	_sum("gir", float(hit)); _sum("gir%d" % par, float(hit))
	if not hit: _sum("scramble", float(over <= 0))
	var putts: Array = all.filter(_is_putt)
	_add("putts", putts.size())
	if hit: _sum("girputts", putts.size())
	_add("putts%d" % mini(putts.size(), 3))
	_twos = _twos + 1 if putts.size() < 3 else 0
	_most("twos", _twos, "to " + when)
	if putts: _sum("first", putts[0][Career.PIN])
	for x: Array in all:
		if not _is_short(x): continue
		var saved := s <= int(x[Career.NTH]) + 1
		_sum("sandsave" if x[Career.LIE] == "sand" else "updown", float(saved))
		break
	_run.putts += putts.size()
	_run.greens += int(hit)
	_run.fair += int(par > 3 and all[0][Career.TO_LIE] in ["fairway", "green", "hole"])
	if h == 17 and _run.first == 0 and _run.whole:
		_least("putts", _run.putts, day); _most("greens", _run.greens, day); _most("fair", _run.fair, day)
	if h == 17 and _run.first == 0: _most("birdies", _run.birdies, day)

static func _is_putt(x: Array) -> bool: return Ball.CLUBS[int(x[Career.CLUB])].putt and x[Career.LIE] == "green"

static func _is_short(x: Array) -> bool:
	return not x[Career.LIE] in ["green", "tee"] and x[Career.PIN] <= (SAND if x[Career.LIE] == "sand" else NEAR)

func _shot(x: Array, par: int, l: Dictionary, when: String) -> void:
	var i := clampi(int(x[Career.CLUB]), 0, Ball.PUTTER)
	var flags := int(x[Career.FLAGS])
	var lie: String = x[Career.LIE]
	var to: String = x[Career.TO_LIE]
	var far: float = x[Career.FAR]
	var pin: float = x[Career.PIN]
	var left: float = x[Career.TO_PIN]
	var kept := not to in ["", "water", "out"]
	var on := to in ["green", "hole"]
	var c := clubs[i]
	c.n += 1
	_add("shots")
	_add("ground", far)
	_if(to == "water", "water"); _if(to == "out", "out"); _if(to == "sand", "sand")
	_if(flags & (Career.TRUNK | Career.LEAVES) > 0, "trees"); _if(flags & Career.POLE > 0 and not Ball.CLUBS[i].putt, "pole") # nearly every holed putt touches it
	if x[Career.KIND] != "normal": _add("kind " + x[Career.KIND])
	if _is_putt(x):
		var ft := pin * Course.FT
		for k in PUTTS.size():
			if ft < PUTTS[k]:
				_sum("make%d" % k, float(to == "hole"))
				break
		if to == "hole":
			_most("putt", pin, when)
			_add("holed", pin)
		elif to != "": _sum("leave", left)
		return
	# ---------- the swing
	_sum("back", x[Career.BACK])
	if x[Career.BACK] >= 94:
		_sum("speed", x[Career.SPEED])
		_most("speed", x[Career.SPEED], when)
	_add("swings")
	_if(flags & Career.PERFECT > 0, "perfect"); _if(flags & Career.PURE > 0, "pure"); _if(flags & Career.TOPPED > 0, "topped")
	var bend: int = x[Career.SHAPE]
	_add("shape" + ("0" if absi(bend) < 12 else ("-" if bend < 0 else "+") + ("1" if absi(bend) < 55 else "2")))
	if to == "": return
	if kept:
		_most("shot", far, "%s, %s" % [Ball.CLUBS[i].n, when])
		_most("high", x[Career.HIGH], "%s, %s" % [Ball.CLUBS[i].n, when])
		c.far = maxf(c.far, far)
		if x[Career.BACK] >= 94 and x[Career.KIND] == "normal" and lie in ["tee", "fairway", "path"] and not flags & (Career.TRUNK | Career.LEAVES | Career.TOPPED):
			c.full += 1
			c.sum += far
	if to == "hole":
		_add("holeouts")
		_most("holeout", pin, "%s, %s" % [Ball.CLUBS[i].n, when])
	# ---------- off the tee
	if lie == "tee" and par > 3:
		if i == 0 and kept:
			_sum("drive", far)
			if x[Career.CARRY] > 0: _sum("carry", x[Career.CARRY])
			for y in [250, 275, 300]: _if(far * Course.YD >= y, "over%d" % y)
			_most("drive", far, when)
		if int(x[Career.NTH]) == 1:
			_sum("fairway", float(to in ["fairway", "green", "hole"]))
			if not to in ["fairway", "green", "hole"]: _add("missright" if x[Career.ASIDE] > 0 else "missleft")
			_if(to == "sand", "teesand"); _if(to in ["water", "out"], "teelost")
	# ---------- at the green
	elif _is_short(x):
		var k := "bunker" if lie == "sand" else "chip"
		_sum(k + "on", float(on))
		if kept: _sum(k, left)
		if to == "hole" and i != Ball.PUTTER: _add(k + "in")
		if lie == "sand": _sum("escape", float(to != "sand"))
	elif lie != "green" and pin <= REACH:
		_sum("app", float(on)); c.at += 1; c.hit += int(on)
		_sum("appgrass" if lie in ["rough", "deep", "sand", "desert"] else "appclean", float(on))
		if kept: _sum("near", left)
		if on: _sum("nearon", left)
		for k in BANDS.size():
			if pin * Course.YD < BANDS[k]:
				_sum("band%d" % k, float(on))
				if kept: _sum("bandnear%d" % k, left)
				break
		if not on: _missed(x, l)
		if par == 3 and int(x[Career.NTH]) == 1 and on: _least("tight", left, when)

## Which side of the pin an approach missed on.
func _missed(x: Array, l: Dictionary) -> void:
	if not l.get("pin") is Array or l.pin.size() != 2: return
	var from := Vector2(x[Career.X], x[Career.Z])
	var way := (Vector2(l.pin[0], l.pin[1]) - from).normalized()
	var off := Vector2(x[Career.TO_X], x[Career.TO_Z]) - Vector2(l.pin[0], l.pin[1])
	var along := off.dot(way)
	var side := off.dot(Vector2(-way.y, way.x)) # z runs down the map, so this is to the right
	_add("at" + (("long" if along > 0 else "short") if absf(along) > absf(side) else "right" if side > 0 else "left"))

func _total(c: int, s: int, t: float, over: int) -> void:
	if s < 18: return
	_course(c).totals.append(s)
	_course(c).over.append(over)
	rounds.append({t = t, c = c, s = s, over = over})
	var words := "%d on %s%s" % [s, Courses.ALL[c].name, ", " + date(t) if t > 0 else ""]
	_least("round", over, words)
	_least("fewest", s, words)
	_if(over < 0, "under")

func _round(l: Dictionary, c: int) -> void:
	var s := 0
	var par := 0
	var nine := [0, 0]
	for i in 18:
		s += int(l.s[i]); par += int(l.p[i])
		nine[i / 9] += int(l.s[i]) - int(l.p[i])
	_total(c, s, l.get("t", 0), s - par)
	for k in 2:
		_sum("nine%d" % k, nine[k])
		_least("nine", nine[k], "%s nine, %s, %s" % [["front", "back"][k], Courses.ALL[c].name, date(l.get("t", 0))])

func _result(l: Dictionary) -> void:
	var how := "team" if int(l.get("tm", 0)) > 0 else "match" if l.get("how") == "match" else "stroke"
	_add(how + ["-", "0", "+"][clampi(int(l.get("res", 0)), -1, 1) + 1])
	_add("won", l.get("won", 0)); _add("lost", l.get("lost", 0)); _add("halved", l.get("halved", 0))
	for f: Variant in l.foes:
		if not f is Array or f.size() != 2: continue
		if not pairs.has(f[0]): pairs[f[0]] = [0, 0, 0]
		pairs[f[0]][1 - clampi(int(f[1]), -1, 1)] += 1

# ---------- in words ----------
func _n(k: String) -> String: return _big(n.get(k, 0))

static func _big(v: float) -> String:
	var s := str(roundi(v))
	var out := ""
	for i in s.length(): out += ("," if i and (s.length() - i) % 3 == 0 and s[i - 1] != "-" else "") + s[i]
	return out

func _avg(k: String, how := "%.1f") -> String:
	return how % (n[k] / n[k + "#"]) if n.get(k + "#", 0) else NONE

## A share of the times you tried: "62%, 31 of 50".
func _share(k: String) -> String:
	return _of(n.get(k, 0), n.get(k + "#", 0))

static func _of(a: float, b: float) -> String:
	return "%d%%  (%s of %s)" % [roundi(a / b * 100), _big(a), _big(b)] if b else NONE

func _per(k: String, by: String, times: float, how := "%.1f") -> String:
	return how % (n.get(k, 0) / n[by] * times) if n.get(by, 0) else NONE

func _far(k: String, putt := false) -> String:
	return Course.dist_text(n[k] / n[k + "#"], putt) if n.get(k + "#", 0) else NONE

func _rec(k: String, how: Callable) -> String:
	return "%s  (%s)" % [how.call(top[k][0]), top[k][1]] if top.has(k) else NONE

## Against par.
static func over(v: float, digits := 0) -> String:
	var s := ("%." + str(digits) + "f") % absf(v)
	return "level" if float(s) == 0 else ("+" if v > 0 else "-") + s

static func _mean(a: Array) -> float: return float(a.reduce(func(x: float, y: float) -> float: return x + y, 0.0)) / a.size()

static func _long(m: float) -> String:
	return "%.1f miles" % (m / 1609.344) if m >= 1609 else Course.dist_text(m)

static func _clock(sec: float) -> String:
	return "%d h %d min" % [int(sec / 3600), int(sec / 60) % 60] if sec >= 3600 else "%d min" % roundi(sec / 60)

func _pages() -> Array[Dictionary]:
	var yd := func(v: float) -> String: return Course.dist_text(v)
	var ft := func(v: float) -> String: return Course.dist_text(v, true)
	var num := func(v: float) -> String: return str(int(v))
	var bare := func(k: String) -> String: return top[k][1] if top.has(k) else NONE
	var holes: float = n.get("holes", 0)
	var whole: float = n.get("whole", 0)
	var totals: Array = rounds.map(func(r: Dictionary) -> int: return r.s)
	var overs: Array = rounds.map(func(r: Dictionary) -> int: return r.over)
	var best: String = "%s, %s" % [over(top.round[0]), top.round[1]] if top.has("round") else NONE
	var wins: float = n.get("match+", 0) + n.get("stroke+", 0) + n.get("team+", 0)
	var played: float = 0
	for k: String in ["match", "stroke", "team"]: for e: String in ["-", "0", "+"]: played += n.get(k + e, 0)
	var out: Array[Dictionary] = []
	var page := func(name: String, blocks: Array) -> void: out.append({name = name, blocks = blocks})
	var block := func(head: String, rows: Array, cols := []) -> Dictionary: return {head = head, rows = rows, cols = cols}

	page.call("Overview", [
		block.call("Your golf", [["Rounds finished", str(rounds.size())], ["Holes played", _n("holes")], ["Best round", best],
			["Average round", "%.1f  (%s)" % [_mean(totals), over(_mean(overs), 1)] if rounds else NONE], ["Holes in one", _n("ace")], ["Time on the course", _clock(n.get("seconds", 0))]]),
		block.call("At a glance", [["Average drive", _far("drive")], ["Longest drive", _rec("drive", yd)], ["Fairways hit", _share("fairway")], ["Greens in regulation", _share("gir")],
			["Putts a round", _per("putts", "whole", 18)], ["Up and down", _share("updown")], ["Longest putt holed", _rec("putt", ft)], ["Rounds won against others", _of(wins, played)]])])

	var spread := []
	for q: Array in [["Holes in one", "ace"], ["Albatrosses", "score-3"], ["Eagles", "score-2"], ["Birdies", "score-1"], ["Pars", "score0"], ["Bogeys", "score1"], ["Double bogeys", "score2"], ["Triple bogeys or worse", "score3"]]:
		spread.append([q[0], "%s  (%.1f%%)" % [_n(q[1]), n.get(q[1], 0) / holes * 100] if n.get(q[1], 0) else "0"])
	page.call("Scoring", [
		block.call("Rounds", [["Rounds finished", str(rounds.size())], ["Best round", best], ["Average score", "%.1f" % _mean(totals) if rounds else NONE], ["Average against par", over(_mean(overs), 1) if rounds else NONE], ["Rounds under par", _n("under")],
			["Front nine, against par", over(n.nine0 / n["nine0#"], 1) if n.has("nine0#") else NONE], ["Back nine, against par", over(n.nine1 / n["nine1#"], 1) if n.has("nine1#") else NONE]]),
		block.call("How your holes went", spread),
		block.call("By hole", [["Average on par 3s", _avg("par3", "%.2f")], ["Average on par 4s", _avg("par4", "%.2f")], ["Average on par 5s", _avg("par5", "%.2f")], ["Against par, every 18 holes", over(n.get("over", 0) / holes * 18, 1) if holes else NONE],
			["Birdie or better after a bogey or worse", _of(n.get("bounced", 0), n.get("after", 0))], ["Penalty strokes a round", _per("penalties", "whole", 18)]])])

	page.call("Driving", [
		block.call("Distance, with the driver from the tee", [["Average drive", _far("drive")], ["Average carry", _far("carry")], ["Longest drive", _rec("drive", yd)], ["Drives of 250 yd or more", _of(n.get("over250", 0), n.get("drive#", 0))], ["Of 275 yd or more", _of(n.get("over275", 0), n.get("drive#", 0))], ["Of 300 yd or more", _of(n.get("over300", 0), n.get("drive#", 0))]]),
		block.call("Accuracy, on par 4s and 5s with any club", [["Fairways hit", _share("fairway")], ["Missed left", _of(n.get("missleft", 0), n.get("fairway#", 0))], ["Missed right", _of(n.get("missright", 0), n.get("fairway#", 0))], ["Tee shots into a bunker", _of(n.get("teesand", 0), n.get("fairway#", 0))], ["Into water or out of bounds", _of(n.get("teelost", 0), n.get("fairway#", 0))]])])

	var bands := []
	for k in BANDS.size(): bands.append(["%s yd" % (("%d to %d" % [BANDS[k - 1], BANDS[k]]) if k else "Under %d" % BANDS[0]), _share("band%d" % k), _far("bandnear%d" % k)])
	page.call("Approach", [
		block.call("Greens in regulation", [["All holes", _share("gir")], ["Par 3s", _share("gir3")], ["Par 4s", _share("gir4")], ["Par 5s", _share("gir5")]]),
		block.call("Shots at the green, up to 230 yd", [["Greens hit", _share("app")], ["From the tee or fairway", _share("appclean")], ["From rough, sand or desert", _share("appgrass")], ["Average distance left to the pin", _far("near")], ["When you hit the green", _far("nearon", true)], ["Closest from the tee of a par 3", _rec("tight", ft)]]),
		block.call("By distance", bands, ["From", "Greens hit", "Left to the pin"]),
		block.call("Where you miss", [["Short", _miss("short")], ["Long", _miss("long")], ["Left", _miss("left")], ["Right", _miss("right")]])])

	page.call("Short game", [
		block.call("Saving par", [["Par or better after missing the green", _share("scramble")], ["Up and down, from within 30 yd", _share("updown")], ["Up and down from a bunker, within 50 yd", _share("sandsave")]]),
		block.call("Chips and pitches, within 30 yd", [["Onto the green", _share("chipon")], ["Average distance left to the pin", _far("chip")], ["Chip-ins", _n("chipin")]]),
		block.call("Greenside bunkers, within 50 yd", [["Out in one", _share("escape")], ["Onto the green", _share("bunkeron")], ["Average distance left to the pin", _far("bunker")], ["Holed from the sand", _n("bunkerin")]]),
		block.call("Kinds of shot you have played", ["splash", "flop", "bump", "punch", "texas", "deck"].map(func(k: String) -> Array: return [Ball.SHOTS[k].n, _n("kind " + k)]))])

	var makes := []
	for k in PUTTS.size(): makes.append(["Over %d ft" % PUTTS[k - 1] if k == PUTTS.size() - 1 else "%d to %d ft" % [PUTTS[k - 1], PUTTS[k]] if k else "Under %d ft" % PUTTS[0], _share("make%d" % k)])
	page.call("Putting", [
		block.call("How many", [["Putts a round", _per("putts", "whole", 18)], ["Putts a hole", _per("putts", "whole", 1, "%.2f")], ["Putts when you hit the green in regulation", _avg("girputts", "%.2f")], ["No putt needed", _of(n.get("putts0", 0), whole)], ["One putt", _of(n.get("putts1", 0), whole)], ["Two putts", _of(n.get("putts2", 0), whole)], ["Three putts or more", _of(n.get("putts3", 0), whole)]]),
		block.call("Holed from", makes),
		block.call("How far", [["Longest putt holed", _rec("putt", ft)], ["Average first putt", _far("first", true)], ["Average left after a miss", _far("leave", true)], ["All the putts you holed, end to end", _big(n.get("holed", 0) * Course.FT) + " ft"]])])

	var shapes := []
	for q: Array in [["Hook", "shape-2"], ["Draw", "shape-1"], ["Straight", "shape0"], ["Fade", "shape+1"], ["Slice", "shape+2"]]: shapes.append([q[0], _of(n.get(q[1], 0), n.get("swings", 0))])
	var usual := NONE
	var most := 0.0
	for q: Array in [["Straight", "shape0"], ["Draw", "shape-1"], ["Fade", "shape+1"], ["Hook", "shape-2"], ["Slice", "shape+2"]]:
		if n.get(q[1], 0) > most: usual = q[0]; most = n[q[1]]
	page.call("Swing", [
		block.call("Every club but the putter", [["Swings", _n("swings")], ["Average speed of a full swing", _avg("speed", "%.0f%%")], ["Fastest full swing", _rec("speed", func(v: float) -> String: return "%d%%" % v)], ["Average backswing", _avg("back", "%.0f%%")],
			["Perfect swings: right speed, dead straight", _of(n.get("perfect", 0), n.get("swings", 0))], ["Pure strikes, swung far too hard", _n("pure")], ["Topped", _of(n.get("topped", 0), n.get("swings", 0))]]),
		block.call("Shot shape", [["Your usual shape", usual]] + shapes)])

	var bag := []
	for i in Ball.CLUBS.size():
		var c := clubs[i]
		bag.append([Ball.CLUBS[i].n, _big(c.n), Course.dist_text(c.sum / c.full) if c.full else NONE, Course.dist_text(c.far) if c.far and i != Ball.PUTTER else NONE, "%d%%" % roundi(100.0 * c.hit / c.at) if c.at else NONE])
	page.call("Clubs", [block.call("Full swings from the tee or fairway count for the average", bag, ["Club", "Shots", "Average", "Longest", "Greens hit"])])

	var table := []
	var blocks := []
	for c: int in Courses.played():
		if not courses.has(c): continue
		var q: Dictionary = courses[c]
		var all_best := NONE
		if q.best.size() == 18:
			var sum: int = q.best.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
			all_best = "%d  (%s)" % [sum, over(sum - _par_of(c))]
		table.append([Courses.ALL[c].name, str(q.totals.size()), "%d  (%s)" % [q.totals.min(), over(q.over.min())] if q.totals else NONE, "%.1f  (%s)" % [_mean(q.totals), over(_mean(q.over), 1)] if q.totals else NONE, all_best])
		var each := []
		for h in 18:
			if q.times.has(h): each.append([_nth(h + 1), str(q.par[h]), str(q.times[h]), str(q.best[h]), "%.2f" % (float(q.sum[h]) / q.times[h]), over(float(q.sum[h]) / q.times[h] - q.par[h], 2)])
		if each: blocks.append(block.call(Courses.ALL[c].name, each, ["Hole", "Par", "Played", "Best", "Average", "Against par"]))
	page.call("Courses", [block.call("Best of each hole adds up your best score ever on every hole", table, ["Course", "Rounds", "Best", "Average", "Best of each hole"])])
	page.call("Holes", blocks if blocks else [block.call("Every hole you have played", [])])

	var last := []
	for i in range(rounds.size() - 1, maxi(-1, rounds.size() - 51), -1): last.append([date(rounds[i].t), Courses.ALL[rounds[i].c].name, str(rounds[i].s), over(rounds[i].over)])
	page.call("Rounds", [block.call("Your last rounds, the newest first", last, ["Date", "Course", "Score", "Against par"])])

	page.call("Records", [
		block.call("Shots", [["Longest drive", _rec("drive", yd)], ["Longest shot", _rec("shot", yd)], ["Longest putt holed", _rec("putt", ft)], ["Longest shot holed from off the green", _rec("holeout", yd)], ["Closest from the tee of a par 3", _rec("tight", ft)], ["Highest shot", _rec("high", yd)]]),
		block.call("Rounds", [["Best against par", best], ["Fewest strokes", bare.call("fewest")], ["Best nine holes", _rec("nine", func(v: float) -> String: return over(v))], ["Most birdies or better", _rec("birdies", num)], ["Most greens in regulation", _rec("greens", num)], ["Most fairways hit", _rec("fair", num)], ["Fewest putts", _rec("putts", num)]]),
		block.call("In a row", [["Holes at par or better", _rec("pars", num)], ["Holes without three putts", _rec("twos", num)]]),
		block.call("Holes in one", aces.map(func(s: String) -> Array: return [s, ""]) if aces else [["None yet", ""]])])

	var kinds := []
	for q: Array in [["Stroke play", "stroke"], ["Match play", "match"], ["In teams", "team"]]: kinds.append([q[0], _n(q[1] + "+"), _n(q[1] + "0"), _n(q[1] + "-")])
	var names := pairs.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return pairs[a].reduce(func(x: int, y: int) -> int: return x + y) > pairs[b].reduce(func(x: int, y: int) -> int: return x + y))
	page.call("Multiplayer", [
		block.call("Rounds against others", kinds, ["Game", "Won", "Tied", "Lost"]),
		block.call("Holes", [["Won", _n("won")], ["Halved", _n("halved")], ["Lost", _n("lost")], ["Conceded by you", _n("conceded")], ["Conceded to you", _n("given")]]),
		block.call("Against each friend", names.slice(0, 30).map(func(f: String) -> Array: return [f] + pairs[f].map(func(v: int) -> String: return str(v))), ["Friend", "Won", "Tied", "Lost"])])

	var fond := -1
	for i in Ball.PUTTER: if clubs[i].n > (clubs[fond].n if fond >= 0 else 0): fond = i
	var home := -1
	for c: int in courses: if home < 0 or _sum_of(courses[c].times) > _sum_of(courses[home].times): home = c
	page.call("Just for fun", [
		block.call("Trouble", [["Balls lost in water", _n("water")], ["Balls out of bounds", _n("out")], ["Shots into a bunker", _n("sand")], ["Shots that hit a tree", _n("trees")], ["Shots off the flagstick", _n("pole")], ["Most strokes on a hole", bare.call("worst")], ["Holes started again", _n("again")]]),
		block.call("Getting about", [["Time on the course", _clock(n.get("seconds", 0))], ["Walked", _long(n.get("walked", 0))], ["By buggy", _long(n.get("driven", 0))], ["How far your ball has gone", _long(n.get("ground", 0))]]),
		block.call("Habits", [["Shots played", _n("shots")], ["Favourite club, after the putter", "%s  (%s shots)" % [Ball.CLUBS[fond].n, _big(clubs[fond].n)] if fond >= 0 else NONE], ["Course you play most", Courses.ALL[home].name if home >= 0 else NONE], ["Balls hit on the driving range", _n("balls")], ["Longest there", Course.dist_text(top.range[0]) if top.has("range") else NONE]])])
	return out

static func _sum_of(d: Dictionary) -> int: return d.values().reduce(func(a: int, b: int) -> int: return a + b, 0)

func _miss(k: String) -> String:
	return _of(n.get("at" + k, 0), n.get("atshort", 0) + n.get("atlong", 0) + n.get("atleft", 0) + n.get("atright", 0))
