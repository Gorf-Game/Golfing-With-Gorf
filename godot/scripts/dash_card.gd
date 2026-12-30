class_name DashCard extends Card
## The little scorecard on the dashboard of the buggy: the same scores as the card you hold, in larger writing and without the rest.
## Of a large group it shows the nine holes being played, or the names could not be read.
const LABEL := 148.0
const COLUMN := 57.0
const TOP := 46.0
var range_words: Array[String] = [] ## on the driving range, where nobody scores

func _init() -> void: size = Vector2(780, 468)

## All that can be read on it.
func says() -> Array:
	return [Course.id, hole, players.map(func(p: Dictionary) -> Array: return [p.n, p.s.duplicate(), p.now]), tally, range_words]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("f5f0e1"))
	draw_rect(Rect2(0, 0, size.x, TOP), INK)
	_cell(Course.about.name, Rect2(4, 0, 500, TOP), _b, 29, Color("f5f0e1"), true)
	if Course.mats:
		for i in range_words.size(): _cell(range_words[i], Rect2(16, 90 + i * 80, 740, 70), _b, 46, PENCIL, true)
		return
	var nines: Array = [0, 1] if players.size() <= Party.FEW else [0 if hole < 9 else 1]
	var head := 50.0 - 5.3 * (clampi(players.size(), 1, 4) - 1) # the fewer play, the larger the writing
	var deep := ((size.y - TOP - 10) / nines.size() - head * 2) / maxf(1, players.size())
	var px := int(head * .72)
	var y := TOP
	for nine: int in nines:
		var from := y
		draw_rect(Rect2(0, y, size.x, head), Color("dfe5cc"))
		for i in 2 + players.size():
			var tall := head if i < 2 else deep
			_cell(["Hole", "Par"][i] if i < 2 else players[i - 2].n, Rect2(0, y, LABEL, tall), _b, px if i < 2 else int(minf(36, deep * .8)), INK if i < 2 else PENCIL, true)
			var sum := 0
			for k in 9:
				var h: Dictionary = Course.holes[nine * 9 + k]
				var r := Rect2(LABEL + k * COLUMN, y, COLUMN, tall)
				if h.n - 1 == hole: draw_rect(r, Color("f1cf6b", .6))
				if i == 0: _cell(str(h.n), r, _b, px)
				elif i == 1: _cell(str(h.par), r, _t, px); sum += h.par
				else: sum += _mark(i - 2, h, r)
			var end := Rect2(LABEL + 9 * COLUMN, y, size.x - LABEL - 9 * COLUMN, tall)
			if i == 0: _cell("Out" if nine == 0 and nines.size() > 1 else "Match" if tally and tally.won.size() == 2 else "Won" if tally else "Total", end, _b, mini(px, 32))
			elif i == 1: _cell(str(sum if nine == 0 and nines.size() > 1 else Course.holes.reduce(func(n: int, h: Dictionary) -> int: return n + h.par, 0)), end, _b, px)
			elif nine == 0 and nines.size() > 1: _cell(str(sum) if sum else "", end, _b, int(minf(40, deep * .85)), PENCIL)
			else: _total(i - 2, end)
			y += tall
			draw_line(Vector2(0, y), Vector2(size.x, y), LINE, 1.5)
		for k in 10: draw_line(Vector2(LABEL + k * COLUMN, from), Vector2(LABEL + k * COLUMN, y), LINE, 1.5)
		y += 10

## One score, as on the large card: birdies ringed, bogeys boxed, and green for a hole won in match play. Returns what it adds.
func _mark(who: int, h: Dictionary, r: Rect2) -> int:
	var s: Array = players[who].s
	var i: int = h.n - 1
	if tally and i < tally.by.size() and tally.by[i] == who: draw_rect(r.grow(-2), Color("9fc487", .75))
	if i == s.size() and players[who].now > 0: _cell("%d…" % players[who].now, r, _t, int(minf(34, r.size.y * .75)), Color(PENCIL, .7))
	if i >= s.size() or s[i] == 0: return 0
	if s[i] < 0: _cell("gave" if s[i] == Tally.GAVE else "given", r, _t, 18, PENCIL); return 0
	var half := minf(26, r.size.y / 2 - 2)
	_cell(str(s[i]), r, _b, int(half * 1.6), PENCIL)
	var d: int = s[i] - h.par
	for n in mini(2, absi(d)):
		var q := half - n * 4
		if d < 0: draw_arc(r.get_center(), q, 0, TAU, 32, PENCIL, 2, true)
		else: draw_rect(Rect2(r.get_center() - Vector2(q, q), Vector2(q, q) * 2), PENCIL, false, 2)
	return s[i]

func _total(who: int, r: Rect2) -> void:
	var t := ""
	if tally: t = Tally.short(tally, who)
	else:
		var all := 0
		var par := 0
		for k in players[who].s.size():
			if players[who].s[k] > 0: all += players[who].s[k]; par += Course.holes[k].par
		if all: t = "%d (%s)" % [all, "0" if all == par else Card.over(all - par)]
	var px := 30
	while px > 14 and _b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x - 8: px -= 1
	_cell(t, r, _b, px, PENCIL)
