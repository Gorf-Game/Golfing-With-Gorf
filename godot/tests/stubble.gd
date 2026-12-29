extends Node3D
## Stubble only grows where a beard does. Numbers: godot --headless tests/stubble.tscn. Pictures: godot tests/stubble.tscn -- <file.jpg> [none]
const PX := 300
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var bad := 0; var tiles: Array[Image] = []; var cam := Camera3D.new(); add_child(cam); cam.fov = 14; cam.near = .3
	if a.size():
		get_window().size = Vector2i(PX, PX); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("aebccb"); env.ambient_light_energy = .7; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6
		var we := WorldEnvironment.new(); we.environment = env; add_child(we)
		for q: Array in [[-.7, 1.7], [.9, .7]]:
			var s := DirectionalLight3D.new(); s.light_energy = q[1]; add_child(s); s.look_at_from_position(Vector3.ZERO, -(Vector3.FORWARD.rotated(Vector3.UP, q[0]) + Vector3.UP * .5), Vector3.UP)
	for sex in 2:
		for n in Look.HAIR.size():
			var l := Look.new(); l.v.merge({sex = sex, face = [0, 12][sex], skin = n % Look.SKIN.size(), hair = 2, hair_c = n, beard = 0 if a.size() > 1 else 1, hat = 0, weight = 10, height = 24}, true)
			var h := Hero.new(); add_child(h); h.wear(l); h.ease(.5, Vector3(0, 0, -1)); var head: MeshInstance3D = h._parts["skin_head"]
			if n == 0:
				var d := head.mesh.surface_get_arrays(0); var c = d[Mesh.ARRAY_COLOR]; var p: PackedVector3Array = d[Mesh.ARRAY_VERTEX]; var eyes := (h._parts["eyes"] as MeshInstance3D).mesh.get_aabb().get_center().y; var some := 0; var high := 0
				for k in p.size():
					if c == null or c[k].r > .3:
						some += 1
						if p[k].y > eyes: high += 1
				var ok := some > p.size() * .03 and some < p.size() * .4 and high == 0
				if not ok: bad += 1
				print("%s %s: stubble on %d of %d points of the head, %d of them above the eyes" % ["ok  " if ok else "FAIL", ["man", "woman"][sex], some, p.size(), high])
			if a.size():
				var at := h.skel.global_transform * h.skel.get_bone_global_pose(h._id["Head"]).origin + Vector3.UP * .06; var front := (h.skel.global_transform.basis * h.skel.get_bone_global_pose(h._id["Head"]).basis * h.skel.get_bone_global_rest(h._id["Head"]).basis.inverse() * Vector3.BACK).normalized()
				cam.position = at + front.rotated(Vector3.UP, .45) * 1.6; cam.look_at(at, Vector3.UP)
				for i in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				tiles.append(get_viewport().get_texture().get_image())
			h.free()
	if a.size():
		var cols := Look.HAIR.size(); var sheet := Image.create(cols * PX, 2 * PX, false, tiles[0].get_format())
		for i in tiles.size(): sheet.blit_rect(tiles[i], Rect2i(0, 0, PX, PX), Vector2i(i % cols, i / cols) * PX)
		sheet.save_jpg(a[0], .9); print("SHEET ", a[0], " ", tiles.size())
	print("problems: ", bad); get_tree().quit()