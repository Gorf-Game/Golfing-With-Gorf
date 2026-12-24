extends Node
## Bunny hops across the course with the real controls and checks the speed. godot --headless tests/hop.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events(); g._unhandled_input(e)
func start(x: float, z: float, yaw: float) -> void:
	for k: Key in [KEY_SPACE, KEY_W, KEY_A, KEY_D, KEY_SHIFT]: key(k, false)
	g.phase = "roam"; g.roam(false); g.P = Vector3(x, Course.ground(x, z) + 1.66, z); g.yaw = yaw; g._land()
	g.buggy.park(x + 60, z, 0)
## Runs up, then hops for some seconds, strafing left and right in turn. rate: radians a second of turning.
func hops(secs: float, rate: float, fps: int) -> float:
	start(5, -110, .35); key(KEY_SHIFT); key(KEY_W)
	for i in fps: g.tick(1.0 / fps)
	key(KEY_W, false); key(KEY_SPACE)
	var side := 1; var best := 0.0
	for i in int(secs * fps):
		if i % int(.7 * fps) == 0:
			side = -side
			key(KEY_D, side > 0); key(KEY_A, side < 0)
		g.yaw += side * rate / fps
		g.tick(1.0 / fps); best = maxf(best, g.vel.length())
	return best
func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.in_hand = false
	start(5, -110, .35); key(KEY_SPACE); g.tick(1.0 / 60); key(KEY_SPACE, false)
	var top := 0.0; var n := 0
	while g.airborne and n < 200: g.tick(1.0 / 60); n += 1; top = maxf(top, g.lift())
	fail(top > .8 and top < 1.3 and n > 30 and n < 60, "one jump: %.2f m high, %.2f s" % [top, n / 60.0])
	key(KEY_W); key(KEY_SHIFT); for i in 60: g.tick(1.0 / 60)
	key(KEY_SPACE); for i in 180: g.tick(1.0 / 60)
	fail(g.vel.length() < 7.6, "hopping straight ahead gains nothing: %.1f m/s" % g.vel.length())
	var got: Array = [30, 60, 144, 240].map(func(f: int) -> float: return hops(4, 2.6, f))
	fail(got.min() > 10.5 and got.max() < 21.1, "strafing for 4 s gains speed: %s m/s at 30, 60, 144 and 240 frames a second" % [got.map(func(x: float) -> String: return "%.1f" % x)])
	fail(got.max() / got.min() < 1.12, "about the same at any frame rate")
	key(KEY_SPACE, false); key(KEY_A, false); key(KEY_D, false); for i in 90: g.tick(1.0 / 60)
	fail(not g.airborne and g.vel.length() < 1, "letting go stops it")
	var walls := 0
	for q: Array in [["lake", 20, -150, .74], ["clubhouse", -22, 45, PI], ["edge", 0, -500, 0.0], ["trees", 60, -120, 1.2]]:
		start(q[1], q[2], q[3]); g.vel = Vector2(sin(q[3]), -cos(q[3])) * 20; key(KEY_SPACE)
		for i in 400:
			g.tick(1.0 / 60)
			if g.airborne and g.vel.length() < 21: g.vel += Vector2(sin(q[3]), -cos(q[3])) * .1
			if Course.is_wet(g.P.x, g.P.z) or Course.is_out(g.P.x, g.P.z) or Course.d_house(g.P.x, g.P.z) < 0 or not is_finite(g.P.y): walls += 1
			for t: Dictionary in Course.trees_near(g.P.x, g.P.z): if Vector2(g.P.x - t.x, g.P.z - t.z).length() < t.tr: walls += 1
	fail(walls == 0, "stays out of the lake, clubhouse, trees and bounds at full speed")
	start(5, -110, 0); g.ball.x = 5; g.ball.z = -111.0; key(KEY_SPACE); g.tick(1.0 / 60); fail(g.phase != "roam", "Space beside your ball still steps up to it"); key(KEY_SPACE, false)
	print("problems: ", bad); get_tree().quit()
