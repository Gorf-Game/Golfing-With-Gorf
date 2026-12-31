extends Node
## Nothing that belongs to a hole may be out of bounds, nor lie right beside it. godot --headless tests/bounds.tscn -- [which courses]
const ROOM := {green = 22.0, tee = 4.0, fairway = 16.0, bunker = 8.0} ## metres to spare round each; less where a road or town runs beside the holes on purpose (Auldmarram)
var bad := 0

## How far from here to the nearest place out of bounds, up to 40 m.
func room(x: float, z: float) -> float:
	for r in range(0, 41, 2):
		for a in 24:
			if Course.is_out(x + cos(a * TAU / 24) * r, z + sin(a * TAU / 24) * r): return r
	return 40.0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for c: int in Courses.played() if not a else Array(a).map(func(q: String) -> int: return int(q)):
		Course.use(c)
		var least := {}
		for z in range(int(Course.Z0), int(Course.Z1), 3):
			for x in range(int(Course.X0), int(Course.X1), 3):
				if minf(minf(x - Course.X0, Course.X1 - x), minf(z - Course.Z0, Course.Z1 - z)) > 62 and not Course._outside: continue
				var s := "green" if Course.d_green(x, z) < 0 else "tee" if Course.d_tee(x, z) < 0 else "bunker" if Course.d_bunker(x, z) < 0 else "fairway" if Course.d_fair(x, z) < 0 else ""
				if not s: continue
				if s == "bunker" and Course.d_green(x, z) > 45 and Course.d_fair(x, z) > 25: continue # a beach
				var near := 0; var far := INF
				for i in Course.holes.size():
					var d := Vector2(x, z).distance_to(Vector2(Course.holes[i].gx, Course.holes[i].gz) if s != "tee" else Vector2(Course.holes[i].tx, Course.holes[i].tz))
					if d < far: far = d; near = i
				var r := room(x, z); var k := "%s by the %s of hole %d" % [s, "tee" if s == "tee" else "green", near + 1]
				if r < ROOM[s] * (.45 if Course._outside else 1.0) and r < least.get(k, [99])[0]: least[k] = [r, x, z]
		for h: Dictionary in Course.holes: # nor may a bunker reach into a tee
			for i in 81:
				var x: float = h.tx + (i % 9 - 4) * 1.4; var z: float = h.tz + (i / 9 - 4) * 1.4
				if Course.d_tee_of(h, x, z) < 0 and Course.d_bunker(x, z) < .5: least["bunker on the tee of hole %d" % h.n] = [0, x, z]
		for k: String in least: print("FAIL %s: %s, %d m from out of bounds at %d, %d" % [Course.about.name, k, least[k][0], least[k][1], least[k][2]]); bad += 1
		if not least: print("ok   ", Course.about.name)
	print("problems: ", bad); get_tree().quit(mini(bad, 1))
