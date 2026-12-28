extends Node3D
## Fits a hand to the grip of a club: finds, from the skin of the model, where the club lies in the palm and how the fingers and the thumb close on it. Prints Hero.SWING.
## godot --headless tests/palm.tscn
const ROUND := .0135 ## half the thickness of the grip
const FRONT := 25.0 ## how far round the club from the wrist the thumb lies, down the front of it, and that of the upper hand, under the palm of the other
const UNDER := 100.0
const DEEP := -.026 ## how far from the knuckles towards the wrist it lies
var m: Hero
var pts := {} ## of each finger, and of the palm: [[bone, weight, place against the bone]...]

func _place(list: Array) -> Vector3:
	var p := Vector3.ZERO
	for q: Array in list: p += (m._rot[q[0]] * q[2] + m._pos[q[0]]) * q[1]
	return p

func _read() -> void:
	var part: MeshInstance3D = m._parts["skin_hand_l"]; var names: Array[String] = []; pts = {}
	for k in part.skin.get_bind_count():
		var n := String(part.skin.get_bind_name(k)); names.append(n if n else m.skel.get_bone_name(part.skin.get_bind_bone(k)))
	for s in part.mesh.get_surface_count():
		var a := part.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var u: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var each := b.size() / v.size(); var seen := {}
		for k in v.size():
			if seen.has(v[k]): continue
			seen[v[k]] = true
			var list := []; var sum := 0.0; var most := 0.0; var bone := "hand_l"
			for j in each:
				var q := u[k * each + j]
				if q < .02: continue
				var n := names[b[k * each + j]]
				if not (n.begins_with("hand_") or n.contains("_0")): n = "hand_l"
				list.append([n, q, v[k] - m._at[n]]); sum += q
				if q > most: most = q; bone = n
			for q: Array in list: q[1] /= sum
			pts.get_or_add(bone.trim_suffix("_l").replace("04_leaf", "03"), []).append(list)

func _near(bone: String) -> float: # how near the skin round a bone comes to the middle of the club
	var d := INF
	for l: Array in pts[bone]:
		var p := _place(l); d = minf(d, p.x * p.x + p.z * p.z)
	return sqrt(d)

func _lay(now: Dictionary) -> Transform3D:
	Hero.SWING[1 if m.woman else 0] = [now, now]; m._slant = [now.slant, now.slant]
	var h := m._hand(0, Transform3D.IDENTITY); m._rot["hand_l"] = h.basis; m._pos["hand_l"] = h.origin; m._fingers(0, h, "grip")
	return h

func _apart(a: String, b: String, c: String, d: String) -> float:
	var q := Geometry3D.get_closest_points_between_segments(m._pos[a + "_l"], m._pos[b + "_l"], m._pos[c + "_l"], m._pos[d + "_l"])
	return q[0].distance_to(q[1])

func _search(p: Array, steps: Array, cost: Callable) -> float:
	var v: float = cost.call(p)
	for step: float in steps:
		for go in 40:
			var was := v
			for i in p.size():
				for d: float in [-step, step]:
					p[i] += d; var w: float = cost.call(p)
					if w < v - 1e-12: v = w
					else: p[i] -= d
			if v >= was: break
	return v

func _ready() -> void:
	var all := "static var SWING := ["
	for s in 2:
		var l := Look.new(); l.v.sex = s; m = Hero.new(); add_child(m); m.wear(l); m._k = 1.0; m._grips = [true, true]; m._how = "grip"; _read()
		var want := ROUND / (1.03 if s == 0 else .95); all += "["
		var curl := [[60.0, 80.0, 45.0], [70.0, 80.0, 50.0], [75.0, 75.0, 50.0], [75.0, 70.0, 50.0]]; var th := [.5, -.3, .9, -.1, 1.1, 0.0]
		var dir := func(u: float, v: float) -> Vector3: return Vector3(cos(u) * cos(v), sin(v), sin(u) * cos(v))
		for slant: float in [20.0, 36.0, 52.0]:
			var now := {slant = slant, palm = Vector3(DEEP, -.045, 0), splay = minf(slant - 8, 28), curl = curl, thumb = [dir.call(th[0], th[1]), dir.call(th[2], th[3]), dir.call(th[4], th[5])]}
			while now.palm.y < -.015: # in until it presses into the palm by as much as flesh gives
				_lay(now); var d := _near("hand")
				if d < want - .003: break
				now.palm.y += .0005
			for k in 4:
				var n: String = Hero.FINGERS[k]
				var cost := func(c: Array) -> float:
					_lay(now); var sum := 0.0
					for q: Array in [["_01", 0.0], ["_02", 1.0], ["_03", 1.0]]:
						var o: float = _near(n + q[0]) - want + .001; sum += o * o * (3.0 if o < 0 else float(q[1]))
					return sum + 4e-9 * (pow(c[0] - 72, 2) + pow(c[1] - 82, 2) + 2 * pow(c[2] - 48, 2)) + 1e-6 * (pow(maxf(0, c[0] - 88), 2) + pow(maxf(0, c[1] - 102), 2) + pow(maxf(0, c[2] - 70), 2) + pow(maxf(0, 20 - c[2]), 2))
				_search(curl[k], [8.0, 3.0, 1.0], cost)
			var goal := [FRONT]
			var around := func() -> float: # how far round the club from the wrist the end of the thumb is
				var a: Vector3 = m._pos["hand_l"]; var b: Vector3 = m._pos["thumb_04_leaf_l"]; return rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))
			var rest: Vector3 = (m._at["thumb_02_l"] - m._at["thumb_01_l"]).normalized()
			var cost := func(p: Array) -> float:
				for q in 3: now.thumb[q] = dir.call(p[q * 2], p[q * 2 + 1])
				var h := _lay(now); var sum := 0.0
				for q: Array in [["thumb_02", .8], ["thumb_03", 1.0]]:
					var o: float = _near(q[0]) - want + .0015; sum += o * o * (6.0 if o < 0 else float(q[1]))
				sum += pow(maxf(0, want - .003 - _near("thumb_01")), 2) * 4
				for q: Array in [["index_01", "index_02"], ["index_02", "index_03"], ["index_03", "index_04_leaf"], ["middle_02", "middle_03"], ["middle_03", "middle_04_leaf"]]:
					for z: Array in [["thumb_02", "thumb_03"], ["thumb_03", "thumb_04_leaf"]]: sum += pow(maxf(0, (.0205 if s == 0 else .018) - _apart(z[0], z[1], q[0], q[1])), 2) * 3
				sum += 4e-5 * pow((h.basis * (now.thumb[2] as Vector3)).angle_to(Vector3.DOWN), 2) # down the club
				sum += 4e-4 * pow(maxf(0, (now.thumb[0] as Vector3).angle_to(rest) - .55), 2) + 1e-5 * pow((now.thumb[0] as Vector3).angle_to(rest), 2)
				sum += 6e-4 * pow(deg_to_rad(around.call() - goal[0]), 2)
				for q in 2: sum += 4e-4 * pow(maxf(0, (now.thumb[q] as Vector3).angle_to(now.thumb[q + 1]) - .6), 2) + 6e-6 * pow((now.thumb[q] as Vector3).angle_to(now.thumb[q + 1]), 2)
				return sum
			var best := th.duplicate(); var least := INF; var rng := RandomNumberGenerator.new(); rng.seed = 3
			for go in 5:
				var p := th.duplicate()
				if go: for i in 6: p[i] = rng.randf_range(0, 1.4) if i % 2 == 0 else rng.randf_range(-.9, .4)
				var v := _search(p, [.25, .08, .025], cost)
				if v < least: least = v; best = p
			th = best; cost.call(th)
			var was: float = around.call(); now.thumb_ = now.thumb.duplicate()
			goal[0] = UNDER
			var up := th.duplicate(); _search(up, [.25, .08, .025], cost); cost.call(up); print("PALM thumb at ", was, " upper at ", around.call(), " off ", _near("thumb_02") - want, " ", _near("thumb_03") - want); now.over = now.thumb.duplicate(); now.thumb = now.thumb_.duplicate(); _lay(now)
			var say := "PALM %d slant %d palm %.4f rest %.2v |" % [s, slant, now.palm.y, rest]
			for n: String in ["hand", "index_01", "index_02", "index_03", "middle_02", "middle_03", "ring_02", "ring_03", "pinky_02", "pinky_03", "thumb_01", "thumb_02", "thumb_03"]: say += " %s %.1f" % [n, (_near(n) - want) * 1000]
			print(say)
			all += "{slant = %.1f, palm = Vector3(%.4f, %.4f, 0), splay = %.1f, curl = %s, thumb = [" % [slant, now.palm.x, now.palm.y, now.splay, str(curl.map(func(c: Array) -> Array: return c.map(func(x: float) -> float: return roundf(x))))]
			all += ", ".join(now.thumb.map(func(d: Vector3) -> String: return "Vector3(%.3f, %.3f, %.3f)" % [d.x, d.y, d.z])) + "], over = [" + ", ".join(now.over.map(func(d: Vector3) -> String: return "Vector3(%.3f, %.3f, %.3f)" % [d.x, d.y, d.z])) + "]}" + (", " if slant < 50 else "")
		all += "]" + (", " if s == 0 else "]"); m.free()
	print("SWING ", all)
	get_tree().quit()