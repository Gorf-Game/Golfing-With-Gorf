extends Node3D
## Lets the herds of a course wander for a while: they stay clear of play, trees and each other, hippos stay in the water, and they cost little.
## godot --headless tests/herds.tscn -- <course>, or in a window with a folder behind it for pictures of them walking.
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); if not ok: bad += 1
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Course.use(int(a[0])); seed(4)
	var w := World.new(); add_child(w); var cam := Camera3D.new(); cam.fov = 50; cam.far = 9000; cam.near = .06; add_child(cam); cam.make_current()
	var h: Herds = w.get_children().filter(func(n: Node) -> bool: return n is Herds)[0]; h.set_process(false)
	var want := 0; for q: Array in Course.about.herds: want += q[4]
	fail(h.all.size() >= want * .9, "%d of %d found a place" % [h.all.size(), want])
	var went := {}; var wrong := {}; var most := 0; var took := 0; var turns := 0; var close := INF; var from := h.all.map(func(b: Herds.Beast) -> Vector2: return b.at)
	for herd: Array in Course.about.herds:
		cam.position = Vector3(herd[1] + 30, 20, herd[2] + 30) # near enough that some shy away
		for i in 5400: # three minutes
			var t := Time.get_ticks_usec(); h._process(1.0 / 30); t = Time.get_ticks_usec() - t; most = maxi(most, t); took += t; turns += 1
			if i % 30: continue
			for b in h.all:
				if b.at.distance_to(Vector2(cam.position.x, cam.position.z)) > 1100: continue
				if not Herds.fits(b, b.at): wrong[str(b.kind.n) + str(b.at.round())] = 1
				if b.kind.n != 3: for o in h.all: if o != b and o.kind.n != 3: close = minf(close, o.at.distance_to(b.at))
	for i in h.all.size(): went[h.all[i].kind.n] = maxf(went.get(h.all[i].kind.n, 0.0), h.all[i].walked)
	fail(wrong.is_empty(), "all where they may be " + str(wrong.keys().slice(0, 5)))
	fail(went.values().all(func(m: float) -> bool: return m > 15), "every kind walks about: " + str(went))
	fail(h.all.all(func(b: Herds.Beast) -> bool: return b.at.distance_to(Vector2(b.home.x, b.home.y)) < b.home.z * 1.65), "none strays from its place")
	print("     nearest to each other %.1f m, %d us a frame, at worst %d" % [close, took / turns, most])
	fail(close > .9, "none walks through another")
	fail(took / turns < 700, "cheap enough")
	if a.size() > 1:
		h.set_process(false)
		for kind in 4:
			for b in h.all:
				if b.kind.n != kind or b.size < .8: continue
				b.going = 1.0 if kind != 3 else 0.0; b.walked += b.kind.stride * .3; b.mood = 0.0 if kind != 2 else 1.0; h._pose(b)
				var side := Vector2(cos(b.yaw), -sin(b.yaw)); var p: Vector2 = b.at + (side * 1.0 + Vector2(-sin(b.yaw), -cos(b.yaw)) * .5) * [9.0, 10.0, 4.5, 8.0][kind]
				cam.position = Vector3(p.x, maxf(Course.ground(p.x, p.y), Course.WATER) + 1.9, p.y); cam.look_at(Vector3(b.at.x, b.body.position.y + [1.7, 2.5, .8, 1.2][kind], b.at.y))
				for i in 6: await get_tree().process_frame
				await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%d.png" % [a[1], kind]); break
	print("problems: ", bad); get_tree().quit()
