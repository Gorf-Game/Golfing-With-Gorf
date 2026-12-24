extends Node
## Plays rounds by itself through the real controls, and checks nothing gets stuck. godot --headless tests/play.tscn
var g: Node3D
var seen := {}
func t(n: int) -> void:
	for i in n: g.tick(1.0 / 60); seen[g.phase] = true
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func shot(share: float, dy := 0.0) -> void:
	key(KEY_SPACE); t(80)
	var back: float = g.sw.max_back() * share / (.0036 if g.sw.club.putt else .0098)
	for i in 30: g.move(back / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * 1.02 / 60 / (.0036 if g.sw.club.putt else .0098), dy); t(1)
	key(KEY_SPACE, false)
func _ready() -> void:
	seed(5); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g._menu("go")
	var scores := []; var bad := 0
	for r in 6:
		for n in 40:
			var w := 0
			while not g.phase in ["aim", "roam", "done"] and w < 4000: t(1); w += 1
			if w >= 4000: print("STUCK in ", g.phase); bad += 1; break
			if g.phase == "done": break
			if g.phase == "roam":
				t(10); key(KEY_F); t(60); continue
			var d: float = g.ball.to_pin()
			g.aim = atan2(48 - g.ball.x, -(-333 - g.ball.z)) if d < 215 else g.aim
			g.dirs(); var full: float = g.metres(g.sw.max_back())
			var share := clampf(d * 1.12 / full if g.sw.club.putt else pow(clampf(d * .95 / full, 0, 1), 1 / .78), .1, 1)
			shot(share, 8.0 if r == 2 and n == 0 else 0.0)
		scores.append(g.strokes)
		if g.phase == "done": key(KEY_TAB); key(KEY_TAB); key(KEY_SPACE); key(KEY_SPACE, false); t(60)
	# cancelling a swing, walking into the lake and a tree, restarting while the ball flies, and the menu
	g.restart(); t(60); key(KEY_SPACE); t(70); g.move(60, 0); t(5); key(KEY_SPACE, false); t(120)
	if g.phase != "aim" or g.strokes != 0: print("cancel failed ", g.phase); bad += 1
	g.roam(false); g.P = Vector3(66, 0, -205 + 70); g.yaw = 0; Input.parse_input_event(InputEventKey.new())
	shot(1); t(30); g.pause(true); if not g.paused: bad += 1
	g._menu("restart"); t(60)
	if g.phase != "aim" or g.strokes != 0 or g.ball.moving: print("restart failed ", g.phase, g.strokes); bad += 1
	print("scores ", scores, " phases seen ", seen.keys(), " penalties ok; problems: ", bad)
	get_tree().quit(bad)
