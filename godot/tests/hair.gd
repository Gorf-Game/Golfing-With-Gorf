extends Node3D
## Long hair against every top. Pictures: godot tests/hair.tscn -- <file.jpg> <man|woman> <hair,hair...> <top,top...> <pose,pose...> <view,view...> [weight,weight...]
## Numbers only: godot --headless tests/hair.tscn -- check <man|woman> <hair...> <top...> <pose...> : how much of the hair has cloth coming through it, and by how much.
## With wide as one more word the whole top is in the picture.
## A pose is rest, or how far round the club is (0 at the ball, 3 at the top, -2.6 at the end). A view is how far round the golfer, in degrees: 0 the face, 180 the back.
const HAIR := ["", "buzz", "short", "parting", "curly", "long", "ponytail", "bun", "bob", "waves", "low", "plait", "knot", "spiky", "swept", "slick", "mullet", "mohawk", "pixie", "pigtails", "buns", "fringe", "sidelong", "afro"]
const TOP := ["polo", "tee", "long", "jumper", "vest", "hoodie", "sleeveless", "fitted", "dress"]
const PX := 340
var cam := Camera3D.new()

func skinned(h: Hero, m: MeshInstance3D) -> Array: # the points of each surface where they are now, and which make the triangles
	var out := []; var at: Array[Transform3D] = []; var names: Array[int] = []
	for i in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(i)
		if String(m.skin.get_bind_name(i)): b = h.skel.find_bone(m.skin.get_bind_name(i))
		at.append(h.skel.get_bone_global_pose(b) * m.skin.get_bind_pose(i)); names.append(b)
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var each := b.size() / v.size()
		if m.mesh is ArrayMesh and m.mesh.get_blend_shape_count():
			var shapes := m.mesh.surface_get_blend_shape_arrays(s)
			for q in shapes.size():
				var much := m.get_blend_shape_value(q)
				if much == 0: continue
				var to: PackedVector3Array = shapes[q][Mesh.ARRAY_VERTEX]; var rel: bool = m.mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
				for k in v.size(): v[k] += (to[k] if rel else to[k] - v[k]) * much
		var o := PackedVector3Array(); o.resize(v.size())
		for k in v.size():
			var p := Vector3.ZERO
			for j in each: if w[k * each + j] > 0: p += at[b[k * each + j]] * v[k] * w[k * each + j]
			o[k] = p
		out.append([o, a[Mesh.ARRAY_INDEX]])
	return out

func round_(parts: Array, c: Vector3, ax: Basis, far: Dictionary) -> void: # how far out something reaches, by height and by how far round the neck
	for q: Array in parts:
		var v: PackedVector3Array = q[0]; var t: PackedInt32Array = q[1]
		for k in range(0, t.size(), 3):
			var a := ax.transposed() * (v[t[k]] - c); var b := ax.transposed() * (v[t[k + 1]] - c); var d := ax.transposed() * (v[t[k + 2]] - c)
			if minf(a.y, minf(b.y, d.y)) > .20 or maxf(a.y, maxf(b.y, d.y)) < -.34: continue
			var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(d), d.distance_to(a))) / .0035), 1, 14)
			for i in n + 1:
				for j in n + 1 - i:
					var p := (a * i + b * j + d * (n - i - j)) / n; var key := Vector2i(int(floor(atan2(p.x, p.z) / TAU * 90)), int(floor(p.y / .006)))
					far[key] = maxf(far.get(key, 0.0), Vector2(p.x, p.z).length())

func clip(h: Hero) -> Array: # [share of the hair with cloth through it, the most it comes through by]
	var hair: MeshInstance3D = h._parts["hair_" + h.look.mesh("hair")]; var top: MeshInstance3D = h._parts["top_" + h.look.mesh("top")]
	var c := h.skel.get_bone_global_pose(h._id["neck_01"]).origin; var up := (h.skel.get_bone_global_pose(h._id["Head"]).origin - c).normalized()
	var fw := h.skel.get_bone_global_pose(h._id["spine_03"]) * h.skel.get_bone_global_rest(h._id["spine_03"]).affine_inverse(); var z := (fw.basis * Vector3.BACK); z = (z - up * up.dot(z)).normalized()
	var ax := Basis(up.cross(z), up, z); var a := {}; var b := {}
	round_(skinned(h, hair), c, ax, a); round_(skinned(h, top), c, ax, b)
	var bad := 0; var all := 0; var most := 0.0
	for k: Vector2i in a:
		if not b.has(k): continue
		var inside := true
		for d: Vector2i in [Vector2i(0, -3), Vector2i(0, 3), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(2, -3), Vector2i(-2, -3)]:
			var q := k + d; q.x = wrapi(q.x, -45, 45)
			if not a.has(q): inside = false; break
		if not inside: continue
		all += 1; var o: float = b[k] - a[k]
		if o > .0005 and o < .045: bad += 1; most = maxf(most, o)
	return [100.0 * bad / maxi(1, all), most * 1000]

func golfer(sex: int, hair: String, top: String, pose: String, weight: float) -> Node3D:
	var l := Look.new(); l.v.merge({sex = sex, face = [0, 12][sex], hair = HAIR.find(hair), hair_c = 6, top = TOP.find(top), top_c = 5, top_2 = 14, top_p = 0, beard = 0, weight = weight, height = 24, glove = 2, hat = 0}, true)
	if pose == "rest":
		var h := Hero.new(); add_child(h); h.wear(l); h.ease(.5, Vector3(0, -.02, -1).normalized()); return h
	var o := Other.new(0, "x"); add_child(o); o.dress(l.pack())
	var v := range(Other.SIZE).map(func(_i: int) -> float: return 0.0); v[Other.A] = float(pose); v[Other.HAND] = float(pose)
	o.hear(Other.check({"r": 1.0, "h": 1.0, "c": 6.0, "v": v})); o.v = o.news.v; o._pose(.02); o.set_process(false); o.visible = true; o._mark.visible = false; o._tag.visible = false; o.buggy.visible = false; o.ball.visible = false
	return o

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var check := a[0] == "check"; var sex := 1 if a[1] == "woman" else 0
	var hairs := a[2].split("+"); var tops := a[3].split("+"); var poses := a[4].split("+"); var views := a[5].split("+") if a.size() > 5 else PackedStringArray(["180"]); var weights := a[6].split("+") if a.size() > 6 else PackedStringArray(["10"])
	if not check:
		get_window().size = Vector2i(PX, PX); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("aebccb"); env.ambient_light_energy = .7; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6; env.ssao_enabled = true
		var we := WorldEnvironment.new(); we.environment = env; add_child(we); cam.fov = 14; cam.near = .3; add_child(cam)
	var many := hairs.size() * tops.size() * poses.size() * weights.size(); var tiles: Array[Image] = []
	for hair in hairs:
		for w in weights:
			for pose in poses:
				var line := "HAIR %s %-8s w%s %-5s" % [a[1], hair, w, pose]
				for top in tops:
					var o := golfer(sex, hair, top, pose, float(w)); var h: Hero = o if o is Hero else o.body
					if check:
						for i in 1: await get_tree().process_frame
						var q := clip(h); line += "  %s %.1f%%/%.0f" % [top, q[0], q[1]]
					else:
						var neck := h.skel.global_transform * h.skel.get_bone_global_pose(h._id["neck_01"]).origin
						var chest: Basis = h.skel.global_transform.basis * h.skel.get_bone_global_pose(h._id["spine_03"]).basis * h.skel.get_bone_global_rest(h._id["spine_03"]).basis.inverse()
						var front := (chest * Vector3.BACK).normalized(); var up := (chest * Vector3.UP).normalized()
						var lights: Array[Node] = []
						for v in views:
							var d := front.rotated(up, deg_to_rad(float(v))); var low := -.24 if a[-1] == "wide" else .02; cam.fov = 21.0 if a[-1] == "wide" else 14.0; cam.position = neck + (d + up * .10) * 2.9 + up * low; cam.look_at(neck + up * low, up)
							for l in lights: l.queue_free()
							lights.clear()
							for q: Array in [[-.7, 1.7, true], [.9, .7, false]]:
								var l := DirectionalLight3D.new(); l.light_energy = q[1]; l.shadow_enabled = q[2]; l.directional_shadow_max_distance = 6; add_child(l); lights.append(l); l.look_at_from_position(Vector3.ZERO, -(d.rotated(up, q[0]) + up * .8), up)
							for i in 3: await get_tree().process_frame
							await RenderingServer.frame_post_draw
							tiles.append(get_viewport().get_texture().get_image())
						for l in lights: l.queue_free()
					o.free()
				if check: print(line)
	if not check:
		var cols := tops.size() * views.size(); var sheet := Image.create(cols * PX, tiles.size() / cols * PX, false, tiles[0].get_format())
		for i in tiles.size(): sheet.blit_rect(tiles[i], Rect2i(0, 0, PX, PX), Vector2i(i % cols, i / cols) * PX)
		sheet.save_jpg(a[0], .9); print("SHEET ", a[0], " ", many)
	get_tree().quit()