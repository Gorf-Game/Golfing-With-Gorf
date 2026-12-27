extends Node
## Lets the animals live for a while on every course, and checks where they go and what they cost. godot --headless tests/wild.tscn -- [which course]
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func _ready() -> void:
	seed(5)
	for c: int in Courses.played() if not OS.get_cmdline_user_args() else [int(OS.get_cmdline_user_args()[0])]:
		Course.use(c)
		var w := World.new(); add_child(w)
		var cam := Camera3D.new(); cam.far = 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
		var fx := Fx.new(); add_child(fx)
		var wrong := {}; var most := 0; var took := 0; var worst := 0; var ticks := 0; var ran := 0; var flew := 0; var climbed := 0; var near := INF
		for hole in 18:
			var h: Dictionary = Course.holes[hole]
			for i in 60 * 24: # along the hole, on foot, a little to the side
				var q := Course.along(h, minf(i / 60.0 * 14, h.length))
				var at := Vector2(q[0] - q[3] * 12, q[1] + q[2] * 12)
				cam.position = Vector3(at.x, Course.ground(at.x, at.y) + 1.66, at.y); cam.rotation = Vector3(0, atan2(-q[2], -q[3]) + sin(i * .004), 0)
				var ball := Vector3(q[0], cam.position.y, q[1]) if i % 400 < 60 else Vector3.INF
				var t := Time.get_ticks_usec()
				w.wild.tick(1.0 / 60, cam, at, ball, hole, fx)
				t = Time.get_ticks_usec() - t
				took += t; worst = maxi(worst, t); ticks += 1
				most = maxi(most, w.wild.all.size())
				if i % 7: continue
				for b in w.wild.all:
					var name := b.kind + " " + b.state
					if not b.at.is_finite() or not b.root.transform.is_finite(): wrong[name + " nowhere"] = 1
					if b.state in ["fly", "over"]: flew += int(b.state == "fly"); continue
					if b.state == "up": climbed += 1; continue
					ran += int(b.state == "run")
					if Course.is_wet(b.at.x, b.at.z) != (b.kind == "duck"): wrong[name + (" on land" if b.kind == "duck" else " in the water")] = 1
					if absf(b.at.y - (Course.WATER if b.kind == "duck" else Course.ground(b.at.x, b.at.z))) > .1: wrong[name + " off the ground"] = 1
					for tr: Dictionary in Course.trees_near(b.at.x, b.at.z): if b.state != "tree" and Vector2(tr.x - b.at.x, tr.z - b.at.z).length() < tr.tr * .5: wrong[name + " in a tree"] = wrong.get(name + " in a tree", 0) + 1
					if b.state != "run" and b.state != "tree": near = minf(near, Vector2(b.at.x, b.at.z).distance_to(at))
				for f: Dictionary in w.wild.fishes: if f.p != Vector2.INF and not Course.is_wet(f.p.x, f.p.y): wrong["fish on land"] = 1
		print("     ", Course.about.name, " ", w.wild.seen, ", most at once ", most, ", ", took / ticks, " us a frame, at worst ", worst)
		fail(wrong.is_empty(), "all where they belong on %s %s" % [Course.about.name, wrong])
		var trees := not Course.trees.is_empty(); var lakes := not Course.lakes.is_empty()
		for k: String in ["rabbit", "squirrel", "robin", "crow", "duck", "leap", "flock"]: if w.wild.seen.get(k, 0) == 0 and (trees or k != "squirrel") and (lakes or not k in ["duck", "leap"]): fail(false, "no " + k)
		fail(ran > 0 and flew > 0 and (climbed > 0 or not trees), "they run off (%d), fly up (%d) and climb (%d)" % [ran, flew, climbed])
		fail(near > 3, "none stays within reach (%.1f m)" % near)
		fail(took / ticks < 1500, "cheap enough")
		w.wild.few = true; seed(c)
		for b in w.wild.all: w.wild._give(b)
		w.wild.all.clear()
		fail(w.wild.bring("deer", cam, Vector2(Course.holes[4].gx, Course.holes[4].gz), 400) > 0, "deer have somewhere to stand")
		for o: Node in [w, cam, fx]: o.free()
	print("problems: ", bad); get_tree().quit()
