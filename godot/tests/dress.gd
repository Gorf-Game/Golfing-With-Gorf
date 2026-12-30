extends Node
## Clothes and faces: every choice can be worn, odd messages do no harm, and the character screen changes, saves and shows what you picked. godot --headless tests/dress.tscn
var bad := 0
func fail(good: bool, what: String) -> void:
	print("ok   " if good else "FAIL ", what)
	if not good: bad += 1
func buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("spot"))
func _ready() -> void:
	var f := Figure.new(); add_child(f)
	var hero := Hero.new(); add_child(hero)
	var worn := 0
	for k: String in Look.KEYS:
		for i in Look.new().many(k):
			var l := Look.new(); l.v[k] = i; f.wear(l); f.ease(i); worn += 1
			for s in 2:
				l.v.sex = s if k != "sex" else i; hero.wear(l); hero.ease(i)
				if hero._parts.values().any(func(m: MeshInstance3D) -> bool: return m.visible and range(m.mesh.get_surface_count()).any(func(n: int) -> bool: return m.get_surface_override_material(n) == null or m.get_surface_override_material(n) is ShaderMaterial and m.get_surface_override_material(n).get_shader_parameter("main") == Color.MAGENTA)): fail(false, "%s %d has a part of nothing known" % [k, i])
				for n: String in ["top_" + l.mesh("top"), "legs_" + l.mesh("legs"), "shoes_" + l.mesh("shoes"), "hair_" + l.mesh("hair"), "hat_" + Hero.HAT_PARTS[l.v.hat], "costume_" + Hero.COSTUMES[l.v.costume]]: if not n.ends_with("_") and not n in hero._parts: fail(false, "nothing to wear called " + n)
			if f.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.mesh == null or m.material_override == null): fail(false, "%s %d has a part missing" % [k, i])
	fail(worn > 150, "%d choices worn" % worn)
	for face in Look.new().many("face"): # hair and beards are meshes of their own
		for b in [2, 3, 4]:
			var l := Look.new(); l.v.merge({face = face, beard = b, hair = 2 + (face + b) % 11, sex = face % 2, hat = face % 7}, true); f.wear(l)
			if f.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: MultiMeshInstance3D) -> bool: return not m.is_queued_for_deletion() and m.multimesh.mesh != null).size() != 2: fail(false, "face %d has no roots under its hair or beard" % face)
	fail(true, "every face has its hair and beards")
	var old := Look.new().pack().slice(0, Look.FIRST); old[0] = 3
	var was := Look.from(old)
	fail(was.v.face == 3 and was.v.top_b == 0 and was.v.hat_b == 0 and was.v.glove_b == 0 and was.v.shoes_b == 0, "a look from the first version is kept, and has no brands")
	fail(not was.woman() and Look.from(was.pack().slice(0, 28)).v == was.v, "a look from before there were women stays the same")
	var she := Look.new(); she.v.merge({sex = 1, face = 14, hair = 11, top = 8, legs = 4}, true)
	var sent := she.pack(); var seen := sent.slice(0, 28) # all that an older game reads
	fail(Look.from(sent).v == she.v and Look.from(sent.slice(0, 33)).v == she.v.merged({legs_2 = she.v.top_c}, true), "a woman in a golf dress arrives as she is")
	fail(seen[0] < 12 and seen[0] in Look.WOMEN and seen[3] == 6 and seen[10] == 0 and seen[14] == 2, "an older game shows a woman's face, a ponytail, a polo shirt and shorts instead")
	var silly := Look.new(); silly.v.merge({costume = 2, hat = 9, top_p = 5, legs_2 = 4, top_c = 6}, true); var there := silly.pack(); seen = there.slice(0, 33)
	fail(Look.from(JSON.parse_string(JSON.stringify(there))).v == silly.v, "a banana with a propeller cap arrives as it is")
	var plain := Look.from(seen); fail(plain.v.hat in [5, 1, 4] and plain.v.top_p == 2 and plain.v.costume == 0 and plain.v.legs_2 == 6 and seen[3] < 14, "an older game shows a hat and a pattern that it knows instead: hat %d, pattern %d" % [plain.v.hat, plain.v.top_p])
	for k: String in Look.LATER: fail(Look.LATER[k][0] + Look.LATER[k][1].size() == (she.many(k) if k not in Look.LATEST else Look.LATEST[k][0]) and Look.LATER[k][1].all(func(i: int) -> bool: return i < Look.LATER[k][0]), "every new %s has a stand-in" % k)
	for k: String in Look.LATEST: fail(Look.LATEST[k][0] + Look.LATEST[k][1].size() == she.many(k) and Look.LATEST[k][1].all(func(i: int) -> bool: return i < Look.LATEST[k][0]), "every latest %s has a stand-in" % k)
	for s in 2:
		for i in she.many("hair"):
			var l := Look.new(); l.v.merge({sex = s, hair = i, glasses = 5, ears = 2, neck = 3, wrist = 1, extra_c = 7, glasses_c = 9, legs_2 = 3}, true); var list := l.pack(); var known := list.slice(0, 37) # what the build before it reads
			if Look.from(JSON.parse_string(JSON.stringify(list))).v != l.v: fail(false, "style %d with accessories does not arrive as it is" % i)
			if known[3] > 7 or known[6] != 2 or known[30] > 12 or known[33] != 0 or known[34] != 3: fail(false, "style %d is not understood by an older build: %s" % [i, known])
			if not l.style() in l.styles() or known[30] != l.older("hair"): fail(false, "style %d has no counterpart" % i)
	fail(she.pack().size() == 44 and Look.from(she.pack().slice(0, 37)).v == she.v, "a look saved by the build before is kept")
	for i in 40:
		var l := Look.new(); l.shuffle(); f.wear(l)
		if Look.from(JSON.parse_string(JSON.stringify(l.pack()))).v != l.v: fail(false, "a look survives being sent")
	for raw: Variant in [null, 5, "hat", [], [1, 2], {"a": 1}, range(21).map(func(_i: int) -> float: return NAN), range(21).map(func(_i: int) -> float: return -1e300), range(21).map(func(_i: int) -> Variant: return "x"), range(400)]:
		var l := Look.from(raw, 9)
		for k: String in Look.KEYS: if l.v[k] < 0 or l.v[k] >= l.many(k): fail(false, "nonsense gives %s %s" % [k, l.v[k]])
		f.wear(l)
	fail(true, "nonsense from outside is harmless")
	fail(was.tall() == 1.0 and was.fat() == 0.0 and not was.lefty(), "the standard height and weight, and plays right-handed")
	# hands stay on the wrists, however far away something is to be held, and whatever size the golfer is
	for i in 300:
		var l := Look.new(); l.v.height = [23, 0, 46][i % 3]; l.v.weight = [10, 0, 20, 5][i % 4]; l.v.sex = i / 12 % 2; f.shape(l); f.look = l
		var h: Array[Transform3D] = []; var e: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]; var feet: Array[Vector3] = [Vector3(-.1, .07, 0), Vector3(.1, .07, 0)]
		for s in 2: h.append(Transform3D(Basis(Quaternion.from_euler(Vector3(randf(), randf(), randf()) * 6)), Vector3(randf_range(-1, 1), randf_range(.5, 2), randf_range(-1, 1))))
		f.put(Vector3(0, .93, 0), Vector3.UP, Vector3.RIGHT, Vector3.FORWARD, feet, Vector3.FORWARD, h, Vector3.FORWARD, e)
		for s in 2:
			var w: Vector3 = f.hands[s].transform * (Figure.WRIST * Vector3(-1 if s == 0 else 1, 1, 1) * l.hand())
			var elbow: Vector3 = f._bones.get_bone_pose(Figure.FORE_L if s == 0 else Figure.FORE_R).origin + f._bones.position
			if absf(w.distance_to(elbow) - Figure.FORE * l.tall()) > .002 or not w.is_finite(): fail(false, "hand %d off its arm by %.3f" % [s, w.distance_to(elbow) - Figure.FORE * l.tall()])
	fail(true, "hands stay on their arms")
	# over the ball every size of golfer has both hands on the club, wherever it is in the swing
	var furthest := 0.0; var off := 0.0
	var spots := {} # where the hands of each were
	for lefty in 2:
		for size: Array in [[23, 10], [0, 0], [0, 20], [46, 0], [46, 20], [12, 10, 1], [0, 20, 1], [46, 0, 1]]:
			var l := Look.new(); l.v.height = size[0]; l.v.weight = size[1]; l.v.sex = size[2] if size.size() > 2 else 0; l.v.lefty = lefty
			var o := Other.new(0, "x"); add_child(o); o.dress(l.pack())
			for club: float in [0.0, 6.0, float(Ball.PUTTER)]:
				for a: float in [0.0, .5, 1.2, 2.2, 2.8, -.6, -1.5, -2.4]:
					if club == Ball.PUTTER and absf(a) > .6: continue
					var v := range(Other.SIZE).map(func(_i: int) -> float: return 0.0)
					v[Other.A] = a; v[Other.HAND] = a
					o.hear(Other.check({"r": 1.0, "h": 1.0, "c": club, "v": v})); o.v = o.news.v; o._pose(.02)
					for h in 2: off = maxf(off, o.body.missed[h])
					for h in 2: spots[[lefty, size, club, a, h if lefty == 0 else 1 - h]] = o.body.hands[h].position
					for h in 2: furthest = maxf(furthest, Geometry3D.get_closest_point_to_segment_uncapped(o.body.hands[h].position, o._grip.position, o._grip.position + o._grip.basis.y).distance_to(o.body.hands[h].position))
			o.queue_free()
	var apart := 0.0
	for k: Array in spots: if k[0] == 0: apart = maxf(apart, (spots[k] * Vector3(-1, 1, 1)).distance_to(spots[[1] + k.slice(1)]))
	fail(apart < .01, "a left-hander is the mirror image (at most %.3f m out)" % apart)
	# far out on the course the bones must stay close to the skeleton, or the points between two of them are drawn out into spikes
	var out := Vector3(500, 10, -450); var fig := Figure.new(); add_child(fig); fig.wear(Look.new()); fig.ease(0)
	var hold: Array[Transform3D] = [Transform3D(Basis.IDENTITY, out + Vector3(-.3, .9, -.1)), Transform3D(Basis.IDENTITY, out + Vector3(.3, .9, -.1))]; var at: Array[Vector3] = [out + Vector3(-.1, .075, 0), out + Vector3(.1, .075, 0)]; var el: Array[Vector3] = [Vector3(-.4, 0, 1), Vector3(.4, 0, 1)]
	fig.put(out + Vector3(0, .93, 0), Vector3.UP, Vector3.RIGHT, Vector3.FORWARD, at, Vector3.FORWARD, hold, Vector3.FORWARD, el); var worst := 0.0
	for i in fig._bones.get_bone_count(): worst = maxf(worst, fig._bones.get_bone_pose(i).origin.length())
	fail(worst < 2 and fig._bones.position.distance_to(out) < 2, "far from the middle of the course the body keeps its shape (bones within %.1f m)" % worst); fig.queue_free()
	var glover := Look.new(); glover.v.lefty = 1
	fail(glover.gloved(1) and not glover.gloved(0), "and wears the one glove on the right hand")
	fail(off < .012, "and the hands that are seen are on their arms (at most %.3f m off)" % off)
	fail(furthest < .03, "hands on the club at every size (at most %.3f m off)" % furthest)
	# a wrist gives only so far: how much the forearm and the hand disagree
	var bent := func(b: Figure, i: int) -> float: return rad_to_deg((b._rot["lowerarm_" + Hero.SIDE[i]] * Vector3.RIGHT).angle_to(b._rot["hand_" + Hero.SIDE[i]] * Vector3.RIGHT)) if b is Hero else rad_to_deg(b._bones.get_bone_pose([Figure.FORE_L, Figure.FORE_R][i]).basis.y.angle_to(b.hands[i].basis.orthonormalized() * (Figure.UP_ARM * Vector3([-1, 1][i], 1, 1))))
	var stood := Hero.new(); add_child(stood); stood.wear(Look.new()); stood.ease(0)
	fail(bent.call(stood, 1) < 35, "standing with a club the wrist is nearly straight (%.0f degrees)" % bent.call(stood, 1)); stood.queue_free()
	var most := 0.0
	for a: float in [0.0, .7, 1.4, 2.2, 2.6, -.7, -1.5, -2.2]:
		var o := Other.new(0, "x"); add_child(o); o.dress(Look.new().pack())
		var v := range(Other.SIZE).map(func(_i: int) -> float: return 0.0); v[Other.A] = a; v[Other.HAND] = a
		o.hear(Other.check({"r": 1.0, "h": 1.0, "c": 6.0, "v": v})); o.v = o.news.v; o._pose(.02)
		for i in 2: most = maxf(most, bent.call(o.body, i))
		o.queue_free()
	fail(most < 65, "nor does it break anywhere in a swing (at most %.0f degrees)" % most)
	var least := INF # between a thumb on the scorecard and what is written there
	for w in [0, 10, 20]:
		var l := Look.new(); l.v.weight = w; var held := Held.new(); add_child(held); held.wear(l)
		for i in 2:
			var m: MeshInstance3D = held._hands[i].find_child("Hand", true, false)
			for p: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				p = held._hands[i].transform * (m.transform * p)
				if p.z > .012: least = minf(least, absf(p.x) - Card.FULL / 2 * Card.DOT)
		held.queue_free()
	fail(least > 0, "thumbs stay beside what is written on the card (%.1f mm)" % (least * 1000))
	var lighter := ["face_0", "top_polo", "hand_grip", "hair_short", "beard_0"].filter(func(n: String) -> bool: return RenderingServer.mesh_get_surface(Figure.part(n).get_rid(), 0).get("lods", []).size() < 3)
	fail(lighter.is_empty(), "every part has simpler versions for further away %s" % [lighter])
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.outfit = Look.new(); g._save()
	g.hud._start_b.look.pressed.emit(); await get_tree().process_frame
	var w: Wardrobe = g.hud.wardrobe; fail(w.visible, "the title screen opens it"); fail(get_viewport().disable_3d, "the course is not drawn behind it")
	for t: String in Wardrobe.TABS:
		w._tabs[t].pressed.emit(); fail(buttons(w).size() > 5 or t == "Costumes" and buttons(w).size() == Look.new().many("costume") or t == "Body" and w._rows.find_children("*", "HSlider", true, false).size() == 2, "%s: %d to choose from" % [t, buttons(w).size()])
	w._tabs.Body.pressed.emit()
	var pick := func(k: String, i: int) -> void:
		for b: Button in buttons(w): if b.get_meta("spot") == [k, i]: b.pressed.emit(); break
	w._tabs.Hair.pressed.emit(); fail(buttons(w).filter(func(b: Button) -> bool: return b.get_meta("spot")[0] == "hair").size() == 19 and not buttons(w).any(func(b: Button) -> bool: return b.get_meta("spot") == ["hair", 20]), "he has the styles for him and for both"); w._tabs.Body.pressed.emit()
	w.look.v.beard = 4; w.look.v.hair = 4; w._changed(); pick.call("sex", 1)
	fail(w.look.woman() and w.figure.woman and w.look.v.face in Look.WOMEN and w.look.v.beard == 0 and w.look.v.height == 12, "a woman has a face, hair and height of her own")
	w._tabs.Face.pressed.emit(); fail(buttons(w).filter(func(b: Button) -> bool: return b.get_meta("spot")[0] == "face").size() == 10, "with ten faces to choose from")
	w._tabs.Top.pressed.emit(); pick.call("top", 8); w._tabs.Legs.pressed.emit(); fail(buttons(w).is_empty(), "a golf dress goes with nothing else on the legs"); w._tabs.Top.pressed.emit(); pick.call("top", 0)
	w._tabs.Body.pressed.emit(); pick.call("sex", 0); fail(not w.look.woman() and w.look.v.beard == 4 and w.look.v.hair == 4 and w.look.v.height == 23, "and going back brings back what there was"); w.look.v.beard = 0
	var sl := w._rows.find_children("*", "HSlider", true, false)
	sl[0].value = 46; sl[1].value = 20
	fail(w.figure.tall > 1.1 and w.figure.fat == 1.0 and (w._rows.get_child(2) as Label).text == "Height: 6 ft 7 in (201 cm)", "the sliders change the golfer: " + (w._rows.get_child(4) as Label).text)
	w._tabs.Legs.pressed.emit()
	for b: Button in buttons(w): if b.get_meta("spot") == ["legs", 2]: b.grab_focus(); b.pressed.emit(); break
	fail(w.look.v.legs == 2 and g.outfit.v.legs == 0, "shorts are tried on, not worn yet")
	fail(get_viewport().gui_get_focus_owner().get_meta("spot", []) == ["legs", 2], "the keyboard stays where it was")
	w._tabs.Gloves.pressed.emit()
	for b: Button in buttons(w): if b.get_meta("spot") == ["glove", 0]: b.pressed.emit(); break
	var e := InputEventAction.new(); e.action = "ui_cancel"; e.pressed = true; g._unhandled_input(e)
	fail(not w.visible and g.outfit.v.legs == 2 and g.outfit.v.height == 46 and g.outfit.v.weight == 20 and g.hud.start.visible, "Esc keeps them and goes back"); fail(not get_viewport().disable_3d, "and the course is drawn again")
	var c := ConfigFile.new(); c.load("user://settings.cfg"); fail(Look.from(c.get_value("game", "look")).v == g.outfit.v, "they are remembered")
	g._menu("go"); g.pause(true); g._menu("look"); fail(w.visible, "the Esc menu opens it too"); w.close(); fail(g.hud.menu.visible and g.paused, "and it comes back to the menu"); g.pause(false)
	print("problems: ", bad); get_tree().quit()
