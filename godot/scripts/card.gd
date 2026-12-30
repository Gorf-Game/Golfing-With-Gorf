class_name Card extends Control
## The printed scorecard, drawn on to the card you hold. One row of scores for every player.
const SIZE := Vector2(1340, 760)
const DOT := .46 / 1240 ## how wide one of these is on the paper you hold, in metres
const SIDE := 91.0 ## bare paper on the left and right, for the thumbs
const FULL := SIZE.x - SIDE * 2
const INK := Color("22301f")
const LINE := Color("9aa38c")
const PENCIL := Color("2c3a63")
var hole := 0
var players: Array = [] ## {n, s: [scores], now: strokes on this hole}
var shots: Array = [] ## lines of text about this hole
var foot := ""
var tally := {} ## in match play, who won what: see Tally
var _b := Hud.font(700)
var _t := Hud.font(500)

func _init() -> void:
	size = SIZE

func _cell(text: String, r: Rect2, f: Font, px: int, col := INK, left := false) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if left and w > r.size.x - 14: # a long name, or a whole team
		px = maxi(13, int(px * (r.size.x - 14) / w))
	draw_string(f, Vector2(r.position.x + (12.0 if left else (r.size.x - w) / 2), r.get_center().y + px * .36), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14 if left else -1.0, px, col)

## Birdies are ringed and bogeys boxed, as on a real card.
func _score(n: int, par: int, r: Rect2) -> void:
	var c := r.get_center()
	if r.size.y < 46: # a row of a large group
		var half := r.size.y / 2 - 2
		_cell(str(n), r, _b, int(half * 1.6), PENCIL)
		for i in mini(2, absi(n - par)):
			var q := half - i * 3
			if n < par: draw_arc(c, q, 0, TAU, 32, PENCIL, 1.6, true)
			else: draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2), PENCIL, false, 1.6)
		return
	_cell(str(n), r, _b, 27, PENCIL)
	var d := n - par
	if d < 0: draw_arc(c, 19, 0, TAU, 32, PENCIL, 2, true)
	if d < -1: draw_arc(c, 24, 0, TAU, 32, PENCIL, 2, true)
	if d > 0: draw_rect(Rect2(c - Vector2(18, 18), Vector2(36, 36)), PENCIL, false, 2)
	if d > 1: draw_rect(Rect2(c - Vector2(23, 23), Vector2(46, 46)), PENCIL, false, 2)

## The rows above the players: a large group leaves no room for the yards.
func _heads() -> Array:
	return ["Hole", "Yards", "Par"] if players.size() <= Party.FEW else ["Hole", "Par"]

## How tall those rows are, and those of the players.
func _tall() -> float:
	return 43.0 if players.size() < 3 else 36.0 if players.size() <= Party.FEW else 30.0

func _deep() -> float:
	return 62.0 if players.size() < 3 else minf(46.0, 232.0 / players.size())

## How tall a card with these players and lines is, with nothing left over.
func needs() -> float:
	return minf(SIZE.y, 92 + 2 * (_heads().size() * _tall() + players.size() * _deep() + 14) + shots.size() * 28 + 46)

func _draw() -> void:
	if Course.mats: return # nothing to keep score of
	draw_rect(Rect2(Vector2.ZERO, size), Color("f5f0e1"))
	draw_rect(Rect2(0, 0, SIZE.x, 74), INK)
	draw_string(_b, Vector2(SIDE, 50), Course.about.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("f5f0e1"))
	var total := 0
	for h: Dictionary in Course.holes: total += Course.yards(h.n - 1)
	var top := "Par %d    %d yd" % [Course.holes.reduce(func(n: int, h: Dictionary) -> int: return n + h.par, 0), total]
	draw_string(_t, Vector2(SIZE.x - SIDE - _t.get_string_size(top, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 48), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f5f0e1"))
	var y := 92.0
	var rows := _heads()
	var top_rows := rows.size()
	for nine in 2:
		var tall := _tall()
		var wide := 88.0
		var x0 := SIDE
		var label := 190.0
		for i in rows.size() + players.size():
			var deep := tall if i < top_rows else _deep()
			var what: String = rows[i] if i < top_rows else ""
			var who: int = i - top_rows
			if i == 0: draw_rect(Rect2(x0, y, label + wide * 11, deep), Color("dfe5cc"))
			draw_line(Vector2(x0, y), Vector2(x0 + label + wide * 11, y), LINE, 1.5)
			_cell(what if what else players[who].n, Rect2(x0, y, label, deep), _b if what != "Yards" else _t, 22, INK if what else PENCIL, true)
			var sum := 0
			var played := 0
			for k in 9:
				var h: Dictionary = Course.holes[nine * 9 + k]
				var r := Rect2(x0 + label + k * wide, y, wide, deep)
				if h.n - 1 == hole: draw_rect(r, Color("f1cf6b", .55))
				match what:
					"Hole": _cell(str(h.n), r, _b, 24)
					"Yards":
						_cell(str(Course.yards(h.n - 1)), r, _t, 21)
						sum += Course.yards(h.n - 1)
					"Par":
						_cell(str(h.par), r, _t, 23)
						sum += h.par
					_:
						var s: Array = players[who].s
						if tally and h.n - 1 < tally.by.size() and tally.by[h.n - 1] == who: draw_rect(r.grow(-3), Color("9fc487", .75))
						if h.n - 1 < s.size() and s[h.n - 1] < 0: _cell("conceded" if s[h.n - 1] == Tally.GAVE else "given", r, _t, 16, PENCIL)
						if h.n - 1 < s.size() and s[h.n - 1] > 0:
							_score(s[h.n - 1], h.par, r)
							sum += s[h.n - 1]
							played += 1
						elif h.n - 1 == s.size() and players[who].now > 0: _cell("%d…" % players[who].now, r, _t, 24, Color(PENCIL, .7))
			var a := Rect2(x0 + label + 9 * wide, y, wide, deep)
			var b := Rect2(x0 + label + 10 * wide, y, wide, deep)
			if i == 0:
				_cell("Out" if nine == 0 else "In", a, _b, 22)
				if nine: _cell(("Match" if tally.won.size() == 2 else "Holes") if tally else "Total", b, _b, 22)
			elif what:
				_cell(str(sum), a, _b, 22)
				if nine: _cell("72" if what == "Par" else str(total), b, _b, 22)
			else:
				if played: _cell(str(sum), a, _b, 26, PENCIL)
				if nine and tally: 
					var say := Tally.short(tally, who)
					_cell(say, b, _b, 22 if say.length() < 8 else 16, PENCIL)
				elif nine and players[who].s:
					var all := 0
					var par := 0
					for k in players[who].s.size():
						if players[who].s[k] <= 0: continue
						all += players[who].s[k]
						par += Course.holes[k].par
					var sum_up := "%d (%s)" % [all, Card.over(all - par)]
					_cell(sum_up, b, _b, 21 if sum_up.length() < 9 else 17, PENCIL)
			y += deep
		draw_line(Vector2(x0, y), Vector2(x0 + label + wide * 11, y), LINE, 1.5)
		var from := y - tall * top_rows - players.size() * _deep()
		for k in 12: draw_line(Vector2(x0 + label + k * wide, from), Vector2(x0 + label + k * wide, y), LINE, 1.2)
		y += 14
	var px := 20 if players.size() > 3 else 22
	var line := y + px
	for t: String in shots.slice(-maxi(1, int((size.y - 40 - y) / (px + 6)))):
		draw_string(_t, Vector2(SIDE + 4, line), t, HORIZONTAL_ALIGNMENT_LEFT, FULL - 4, px, PENCIL)
		line += px + 6
	draw_string(_t, Vector2(SIDE + 4, size.y - 14), foot, HORIZONTAL_ALIGNMENT_LEFT, FULL - 4, 18, Color(INK, .75))

static func over(d: int) -> String:
	return "level" if d == 0 else "%+d" % d
