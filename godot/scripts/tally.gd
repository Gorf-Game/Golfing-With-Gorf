class_name Tally
## Who wins what. Match play: the lowest score on a hole wins it, a tie halves it, and whoever wins the most holes takes the match.

const OPEN := -2 ## not everyone has finished the hole
const HALVED := -1
## In place of a score: you conceded the hole, or everyone else did before you had finished it.
const GAVE := -1
const GIVEN := -2

## What a hole without a score counts for on the leaderboards. Conceding costs a triple bogey, or two more than you had if that is worse (George's rule), so that it never pays.
## If the hole was given to you, it is what you would most likely have taken: one more from within five feet, two from within twenty yards, three from further, and off the green never better than par.
static func stand_in(what: int, strokes: int, par: int, far: float, green: bool) -> int:
	if what == GAVE: return maxi(par + 3, strokes + 2)
	var n := strokes + (1 if far <= 1.524 else 2 if far <= 18.288 else 3)
	return n if green else maxi(n, par)

## all: the scores of each player, 0 for a hole they were not there for. by: who won each hole. end: when it was decided, {who, up, left}, or empty.
static func holes(all: Array, count := 18) -> Dictionary:
	var won: Array[int] = []
	won.resize(all.size())
	var by: Array[int] = []
	var end := {}
	for i in count:
		if all.is_empty() or all.any(func(s: Array) -> bool: return s.size() <= i): break
		var low := INF
		var who := HALVED
		for k in all.size():
			var n: int = all[k][i]
			if n == GIVEN: low = 0; who = k; continue
			if n <= 0: continue
			if n < low: low = n; who = k
			elif n == low: who = HALVED
		if all.filter(func(s: Array) -> bool: return s[i] != 0).size() < 2: who = HALVED # nobody to beat
		by.append(who)
		if who >= 0: won[who] += 1
		var t := _top(won)
		var left := count - by.size()
		if not end and t.who >= 0 and t.up > left: end = {who = t.who, up = t.up, left = left}
	return {won = won, by = by, left = count - by.size(), end = end}

## Who leads, and by how many holes. -1 if the best are level.
static func _top(won: Array[int]) -> Dictionary:
	var order := range(won.size())
	order.sort_custom(func(a: int, b: int) -> bool: return won[a] > won[b])
	if won.size() < 2: return {who = -1, up = 0}
	var up: int = won[order[0]] - won[order[1]]
	return {who = order[0] if up else -1, up = up}

static func _does(name: String, verb: String) -> String:
	return "%s %s" % [name, verb if _several(name) else verb + "s"]

## "You", or a team such as "Ann and Bob".
static func _several(name: String) -> bool:
	return name == "You" or " and " in name

## How the match stands. names: "You" for yourself.
static func stands(names: Array, t: Dictionary) -> String:
	if t.end: return won(names, t)
	var top := _top(t.won)
	var to_go := "%d to play" % t.left if t.left else ""
	if names.size() == 2:
		if top.who < 0: return "All square, " + to_go if to_go else "The match is halved"
		return "%s %s %d up, %s" % [names[top.who], "are" if _several(names[top.who]) else "is", top.up, to_go]
	if top.who < 0:
		var best: int = t.won.max()
		if not to_go: return "The match is tied on %s" % many(best)
		return "Tied for the lead on %s, %s" % [many(best), to_go]
	return "%s on %s, %s" % [_does(names[top.who], "lead"), many(t.won[top.who]), to_go]

static func won(names: Array, t: Dictionary) -> String:
	var how := "%d up" % t.end.up if not t.end.left else "%d and %d" % [t.end.up, t.end.left]
	if names.size() > 2: how = "by " + many(t.end.up) + (" with %d to play" % t.end.left if t.end.left else "")
	return "%s the match %s" % [_does(names[t.end.who], "win"), how]

## For who goes first on the next tee: a score, or what stands in place of one.
static func rank(n: int) -> int:
	return n if n > 0 else 0 if n == GIVEN else 98 if n == GAVE else 99

## How one player stands, for the scorecard: "1 up" between two, the holes won among more.
static func short(t: Dictionary, i: int) -> String:
	if t.won.size() != 2: return "%d won" % t.won[i]
	if t.end: return "lost" if t.end.who != i else "%d & %d" % [t.end.up, t.end.left] if t.end.left else "%d up" % t.end.up
	var up: int = t.won[i] - t.won[1 - i]
	return "all square" if up == 0 else "%d %s" % [absi(up), "up" if up > 0 else "down"]

static func many(n: int) -> String:
	return "no holes" if n == 0 else "%d hole%s" % [n, "" if n == 1 else "s"]

## Who won one hole.
static func hole(names: Array, t: Dictionary, i: int, called: String) -> String:
	return "The %s is halved" % called if t.by[i] < 0 else "%s the %s" % [_does(names[t.by[i]], "win"), called]

## Stroke play: the lowest total, of those who played every hole.
static func strokes(names: Array, all: Array, count := 18) -> String:
	var sums := []
	for k in all.size():
		if all[k].size() >= count and all[k].min() > 0: sums.append([all[k].reduce(func(a: int, b: int) -> int: return a + b, 0), names[k]])
	if sums.size() < 2: return ""
	sums.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := sums.filter(func(q: Array) -> bool: return q[0] == sums[0][0]).map(func(q: Array) -> String: return q[1])
	if best.size() > 1 and best.any(func(n: String) -> bool: return " and " in n): return "Both teams took %d" % sums[0][0]
	if best.size() > 1: return "%s tie on %d" % [Party.listed(best), sums[0][0]]
	var by: int = sums[1][0] - sums[0][0]
	return "%s by %d stroke%s" % [_does(best[0], "win"), by, "" if by == 1 else "s"]
