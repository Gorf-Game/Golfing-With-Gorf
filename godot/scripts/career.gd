class_name Career extends RefCounted
## Writes down what you do on the course, on this computer only. Every shot, hole and round is a line of its own in user://career.jsonl, as it happened and not added up,
## so that a new statistic can be worked out from old rounds as well: scripts/career_stats.gd does that, and scripts/career_page.gd shows it.
## The kinds of line (k), all lengths in metres and t the time:
##   hole    c course, y its layout, h hole from 0, p par, l length, s your score (Tally.GAVE or GIVEN if conceded), sh your shots, pin, w the wind, wk walked, bg in a buggy, sec seconds,
##           re how often you started it again, tm how a team shares its ball (0: your own), r which round with others this was in, or nothing
##   round   all eighteen holes on your own ball: c, s the scores, p the pars, r
##   result  a round against others: how "match" or "stroke", res 1 won 0 tied -1 lost, won, lost and halved holes, foes [[name, res against them], ...], tm, r
##   range   n balls hit on the driving range, far the longest
##   old     c, s the total of a round finished before there was a career
## A shot is a list, see the places below. Only ever add to its end.
enum {CLUB, KIND, LIE, NTH, X, Z, PIN, TO_X, TO_Z, TO_PIN, TO_LIE, FAR, CARRY, HIGH, SPEED, BACK, SHAPE, FLAGS, ASIDE, AIM}
## KIND: see Ball.SHOTS. LIE and TO_LIE: Course.surface, "tee", "hole", "water" or "out", and TO_LIE is empty if you left before it came to rest. NTH: which stroke of the hole, penalties counted.
## PIN, TO_PIN: how far from the hole. SPEED, BACK: of the swing, in hundredths of a full one. SHAPE: -100 a hook to 100 a slice. ASIDE: how far right of the middle of the hole it ended.
const TRUNK := 1
const LEAVES := 2
const POLE := 4
const PERFECT := 8
const PURE := 16 ## caught pure, far harder than you should swing
const TOPPED := 32

static var file := "user://career.jsonl"
static var parts_file := "user://career_part.json"
var m: Node3D ## the game
var now := {} ## the hole you are playing
var run := "" ## which round with others this is
var _parts := {} ## course: the hole you left there part way
var _balls := 0 ## hit on the range
var _far := 0.0
var _was := []
var _idle := 0.0
var _told := "" ## the last round whose result was written down

func _init(main: Node3D) -> void:
	m = main
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(parts_file)) if FileAccess.file_exists(parts_file) else null
	if was is Dictionary: _parts = was
	m.ball.hit_tree.connect(func(leaves: bool) -> void: _flag(LEAVES if leaves else TRUNK))
	m.ball.hit_pole.connect(func(_s: float, _g: Vector2) -> void: _flag(POLE))

## The first time: rounds that were finished before this was kept are at least known by their total.
func take_in(rounds: Array) -> void:
	if FileAccess.file_exists(file): return
	var out: Array[Dictionary] = []
	for c in rounds.size():
		if Courses.ALL[c].has("mats"): continue
		for n: int in rounds[c].totals: if n >= 18: out.append({k = "old", c = c, s = n})
	_write(out)

static func _write(lines: Array[Dictionary]) -> void:
	var f := FileAccess.open(file, FileAccess.READ_WRITE if FileAccess.file_exists(file) else FileAccess.WRITE)
	if not f: return
	f.seek_end()
	for l in lines: f.store_line(JSON.stringify(l))

static func read() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(file): return out
	for s in FileAccess.get_file_as_string(file).split("\n", false):
		var j := JSON.new() # a line that was cut short is left out, without a word
		if j.parse(s) == OK and j.data is Dictionary: out.append(j.data)
	return out

static func _r(v: float, to := .01) -> float: return snappedf(v, to)

func _counts() -> bool: return Course.mats.is_empty() and not now.is_empty()

# ---------- the hole ----------
## You are on the tee of a hole, for the first time or again.
func begin() -> void:
	if not Course.mats.is_empty():
		now = {}
		return
	var again: bool = not now.is_empty() and now.c == Course.id and now.h == m.hole and now.r == run and not now.sh.is_empty()
	var was := now
	now = {c = Course.id, h = m.hole, r = run, sh = [], wk = 0.0, bg = 0.0, sec = 0.0, re = 0}
	if again:
		for k: String in ["wk", "bg", "sec"]: now[k] = was[k]
		now.re = was.re + 1
	_was = []

## You carry on with a hole you left part way.
func resume() -> void:
	var p: Variant = _parts.get(str(Course.id))
	if not p is Dictionary or not p.get("sh") is Array or int(p.get("h", -1)) != m.hole or p.sh.is_empty() != (m.strokes == 0): return
	for s: Variant in p.sh: if not s is Array or s.size() <= AIM: return
	if p.sh and int(p.sh[-1][NTH]) > m.strokes: return
	for k: String in ["wk", "bg", "sec", "re"]: now[k] = float(p.get(k, 0))
	now.sh = p.sh.duplicate(true)

## Keeps the hole of your own round, for resume.
func keep() -> void:
	if _counts() and run == "" and m.scores.size() == m.hole: _parts[str(Course.id)] = now.duplicate(true)

func store() -> void:
	var f := FileAccess.open(parts_file, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_parts))
	if _balls: _write([{k = "range", t = _time(), n = _balls, far = _r(_far)}])
	_balls = 0
	_far = 0

static func _time() -> int: return int(Time.get_unix_time_from_system())

# ---------- a shot ----------
## The club has met the ball, which is still where it lay. r: what Swing.strike said.
func struck(c: Dictionary, lie: String, r: Dictionary) -> void:
	if not Course.mats.is_empty():
		_balls += 1
		return
	if now.is_empty(): return
	var b: Ball = m.ball
	var sw: Swing = m.sw
	var bent := 48.0 if c.h == "wood" else 40.0
	var shape: float = 0.0 if c.putt else clampf((r.path_tilt + r.hard_tilt) * sw.way / bent, -1, 1)
	var flags := (PURE if r.pure else 0) | (TOPPED if r.thin >= Swing.TOPPED else 0) | (PERFECT if not c.putt and absf(shape) < .12 and Swing.perfect(sw.rate) else 0)
	now.sh.append([m.club, c.get("shot", "normal"), "tee" if Course.d_tee(b.x, b.z) < 0 else lie, m.strokes, _r(b.x), _r(b.z), _r(b.to_pin()), 0, 0, 0, "", 0, -1, 0,
		roundi(sw.rate * 100), roundi(sw.top / sw.max_back() * 100), roundi(shape * 100), flags, 0, _r(m.aim, .001)])

func _last() -> Array:
	return now.sh[-1] if _counts() and now.sh and now.sh[-1][TO_LIE] == "" else []

func _flag(f: int) -> void:
	var s := _last()
	if s: s[FLAGS] = int(s[FLAGS]) | f

## The ball has come to rest, or is gone. to: in the words of the card.
func ended(to: String, far: float) -> void:
	if not Course.mats.is_empty():
		_far = maxf(_far, far)
		return
	var s := _last()
	if not s: return
	var b: Ball = m.ball
	s[TO_X] = _r(b.x); s[TO_Z] = _r(b.z); s[FAR] = _r(far); s[CARRY] = _r(m.carry) if m.carry >= 0 else -1
	s[TO_LIE] = {"In the hole": "hole", "Water": "water", "Out of bounds": "out"}.get(to, "")
	if s[TO_LIE] == "": s[TO_LIE] = Course.surface(b.x, b.z)
	s[TO_PIN] = 0 if s[TO_LIE] == "hole" else _r(b.to_pin())
	var h: Dictionary = m.here()
	var q := Course.along(h, Course.line_at(h, b.x, b.z)[1])
	s[ASIDE] = _r((b.x - q[0]) * -q[3] + (b.z - q[1]) * q[2])

## The hole is over for you, with this score.
func hole_done(score: int) -> void:
	if not _counts() or now.h != m.scores.size() - 1: return
	var h: Dictionary = Course.holes[now.h]
	now.merge({k = "hole", t = _time(), y = int(Course.about.get("layout", 1)), p = h.par, l = _r(h.length), s = score, pin = [_r(Course.pin.x), _r(Course.pin.y)], w = [_r(m.ball.wind.x), _r(m.ball.wind.y)], tm = m.party.sides.mode if m.party.sides.on() else 0})
	for k: String in ["wk", "bg", "sec"]: now[k] = _r(now[k], .1)
	_write([now])
	now = {}

## All eighteen holes on your own ball.
func round_done() -> void:
	_write([{k = "round", t = _time(), c = Course.id, s = m.scores.duplicate(), p = Course.holes.map(func(h: Dictionary) -> int: return h.par), r = run}])

# ---------- with others ----------
func join() -> void:
	run = "%d" % (Time.get_unix_time_from_system() * 1000)

## Everyone is in: how did you do against them? Asked again and again, but written down once.
func result() -> void:
	if run == "" or _told == run or not m.party.on or not m.party.all_in(): return
	var out := against(m.party.rows(), m.party._is_mine, m.party.match_play())
	if not out: return
	_told = run
	out.merge({k = "result", t = _time(), c = Course.id, tm = m.party.sides.mode if m.party.sides.on() else 0, r = run})
	_write([out])

## all: a row for each player or team, as Party.rows. Empty if there is nothing to compare.
static func against(all: Array, is_mine: Callable, match_play: bool) -> Dictionary:
	var me := -1
	for i in all.size(): if is_mine.call(all[i]): me = i
	if me < 0 or all.size() < 2: return {}
	var t := Tally.holes(all.map(func(r: Dictionary) -> Array: return r.s))
	var worth := func(i: int) -> float: # more is better, NAN: did not finish
		if match_play: return t.won[i]
		return -float(all[i].s.reduce(func(a: int, b: int) -> int: return a + b, 0)) if all[i].s.size() >= 18 and all[i].s.min() > 0 else NAN
	var mine: float = worth.call(me)
	if is_nan(mine): return {}
	var foes := []
	var worst := 1
	for i in all.size():
		if i == me or is_nan(worth.call(i)): continue
		var how := int(signf(mine - worth.call(i)))
		foes.append([all[i].n, how])
		worst = mini(worst, how)
	if not foes: return {}
	return {how = "match" if match_play else "stroke", res = worst, foes = foes, won = t.won[me], halved = t.by.count(Tally.HALVED), lost = t.by.size() - t.won[me] - t.by.count(Tally.HALVED)}

# ---------- getting about ----------
func tick(dt: float) -> void:
	if not _counts() or m.phase in ["menu", "done"]: return
	var s := _last()
	if s and m.ball.moving: s[HIGH] = maxf(s[HIGH], _r(m.ball.y - m._hit_y))
	var is_now := [m.phase, m.P, m.aim, m.yaw, m.club]
	_idle = 0.0 if is_now != _was else _idle + dt
	if _idle < 120: now.sec += dt # not while the game stands open by itself
	if _was and _was[0] == m.phase and m.phase in ["roam", "drive"]:
		var far := Vector2(m.P.x - _was[1].x, m.P.z - _was[1].z).length()
		if far < 2: now["wk" if m.phase == "roam" else "bg"] += far # further than that, and you were put there
	_was = is_now
