extends Node
## How long the game itself (the "processor" of F3) takes for a frame while you line up a shot, standing still and turning, from places all over a course and by its water: godot --headless tests/cost.tscn -- <course> [x z]
## The times are only good to compare with others from the same machine. It also checks that the shortcuts in Course.surface and Course.cut_at never change an answer.
var g: Node3D
var bad := 0

## Two times in ms: standing still, and turning.
func at(x: float, z: float) -> Vector2:
	g.ball.moving = false; g.ball.x = x; g.ball.z = z; g.ball.y = Course.ground(x, z) + Ball.RADIUS
	g.aids(); g.tick(1.0 / 60)
	var t := Time.get_ticks_usec()
	for i in 4: g.tick(1.0 / 60)
	var still := (Time.get_ticks_usec() - t) / 4e3
	t = Time.get_ticks_usec()
	for i in 4: g.aim += .001; g.aids(); g.tick(1.0 / 60)
	return Vector2(still, (Time.get_ticks_usec() - t) / 4e3)

func check(x: float, z: float) -> void:
	if x < Course.X0 or x > Course.X1 or z < Course.Z0 or z > Course.Z1: return
	var p := Vector2(x, z)
	var wet := false
	for a in Course.seas: if Course.within(p, a): wet = not wet
	var ok := not Course.seas or wet == Course.at_sea(p)
	if Course.cuts and Course._cuts_near(x, z) == null: ok = ok and Course.d_pot(x, z) >= 0 and Course.d_stream(x, z) >= 0
	if Course.streams: ok = ok and (Course.d_stream(x, z) < 0) == (Course.cut_at(x, z) != [] and Course.cut_at(x, z)[3] == "stream" or Course.pots and Course.d_pot(x, z) < 0 and Course.d_stream(x, z) < 0)
	if Course._high(x, z) and not Course.cut_at(x, z): ok = ok and not (Course.d_lake(x, z) < 11 and Course.height(x, z) < Course.WATER)
	if not ok: bad += 1; print("FAIL a shortcut is wrong at ", p)

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var c := int(a[0]) if a else 0; seed(3)
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	if Course.id != c: g.phase = "menu"; await g.change_course(c); g._menu("fresh")
	g.phase = "aim"; g.in_hand = false; g.club = Ball.PUTTER - 1
	if a.size() > 2:
		var one := at(float(a[1]), float(a[2])); print("%.1f ms standing still, %.1f ms turning" % [one.x, one.y]); get_tree().quit(); return
	var spots: Array[Vector2] = []
	for h in Course.holes: for i in 12: spots.append(Vector2(h.gx, h.gz) + Vector2.from_angle(randf() * TAU) * randf_range(5, 60))
	for q in Course.streams: for i in 12: spots.append(q.pts[randi() % q.pts.size()] + Vector2.from_angle(randf() * TAU) * randf_range(0, 12))
	for ring in Course.seas + Course.ponds: for i in 12: spots.append(ring[randi() % ring.size()] + Vector2.from_angle(randf() * TAU) * randf_range(0, 25))
	for p in spots: for i in 40: check(p.x + randf_range(-9, 9), p.y + randf_range(-9, 9))
	for i in 5000: check(randf_range(Course.X0, Course.X1), randf_range(Course.Z0, Course.Z1))
	var still: Array[float] = []; var turning: Array[float] = []
	for p in spots:
		if Course.is_out(p.x, p.y): continue
		var t := at(p.x, p.y); still.append(t.x); turning.append(t.y)
	still.sort(); turning.sort()
	var say := func(l: Array[float]) -> String: return "%.1f ms, 1 in 20 over %.1f, at most %.1f" % [l[l.size() / 2], l[l.size() * 19 / 20], l[-1]]
	print("%s, %d places. Standing still %s. Turning %s. %s" % [Course.about.name, still.size(), say.call(still), say.call(turning), "ok" if not bad else "%d WRONG" % bad])
	get_tree().quit(1 if bad else 0)
