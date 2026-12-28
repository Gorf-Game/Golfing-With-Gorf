class_name HeroArm
## Your own arms and hands, as you see them: the same models as a Hero wears, with the hands bent once into the way they hold something.
const WRISTS := {"pinch": [Vector3(.0849, -.0814, .0572), Vector3(-.32, .48, -.817), Vector3(.868, -.133, -.478)], "hold": [Vector3(.0849, -.0716, -.0164), Vector3(-.203, .97, .131), Vector3(.968, .244, .066)]} ## a right hand that holds the scorecard or the rangefinder: its wrist, where its fingers point, where its back faces
const TIPS := {"pinch": Vector3(-.0135, .0698, .0072), "hold": Vector3(-.0487, .0324, .0497)} ## where the end of the thumb is, or the middle between it and the first finger
static var _models: Array[Hero] = [null, null] ## of each sex, never shown

static func _model(l: Look) -> Hero:
	var s := 1 if l.woman() else 0
	if not _models[s]: _models[s] = Hero.new()
	_models[s].wear(l)
	_models[s]._k = lerpf(1.0, l.tall(), .6) * .96
	return _models[s]

static func free_models() -> void:
	for m in _models: if m: m.free()
	_models = [null, null]

## Puts a hand on a node, held as pose says, and returns how it lies there, with its wrist at the origin.
static func hand(to: Node3D, pose: String, l: Look, left: bool) -> Transform3D:
	var m := _model(l); var i := 0 if left else 1; var e := 1.0 if left else -1.0
	var h: Transform3D
	m._grips = [true, true]
	if pose == "grip": h = m._hand(i, Transform3D.IDENTITY)
	else:
		var q: Array = WRISTS[pose]; var f := Vector3(-1 if left else 1, 1, 1)
		if l.woman(): m._k *= 1.15 # small hands reach round these with their fingers out
		h = Transform3D(Hero._turn(Vector3(e, 0, 0), Vector3.UP, q[1] * f, q[2] * f), q[0] * f * m._k)
	m._rot["hand_" + Hero.SIDE[i]] = h.basis; m._pos["hand_" + Hero.SIDE[i]] = h.origin
	m._fingers(i, h, pose)
	if pose != "grip": # whatever the size of the hand, its thumb is on the card, and its fingers and thumb round the rangefinder
		var tips: Vector3 = m._pos["thumb_04_leaf_" + Hero.SIDE[i]]
		if pose == "hold": tips = (tips + m._pos["index_04_leaf_" + Hero.SIDE[i]]) / 2
		h.origin += TIPS[pose] * Vector3(-1 if left else 1, 1, 1) - tips; m._pos["hand_" + Hero.SIDE[i]] = h.origin; m._fingers(i, h, pose)
	var n: String = ("glove_" if l.gloved(i) else "skin_hand_") + Hero.SIDE[i]
	_put(to, m._parts[n], m, func(p: Vector3, b: String) -> Vector3:
		if not (b.begins_with("hand_") or b.contains("_0")): b = "hand_" + Hero.SIDE[i]
		var w := "hand_" + Hero.SIDE[i]; var whole: Vector3 = m._rot[w] * ((p - m._at[w]) * m._k) + m._pos[w] # near the wrist all of it is hand
		return whole.lerp(m._rot[b] * ((p - m._at[b]) * m._k) + m._pos[b], smoothstep(.006, .034, absf(p.x) - absf(m._at[w].x))), func(_s: int, _p: Vector3) -> bool: return true)
	_wrist(to, m, i, h)
	return h

## The skin between a hand and its arm bends with both of them. It is kept as it is at rest, and each of its two bones puts it where the hand or the arm has it.
static func _wrist(to: Node3D, m: Hero, i: int, h: Transform3D) -> void:
	var part: MeshInstance3D = m._parts["skin_wrist"]; var e := 1.0 if i == 0 else -1.0; var at: Vector3 = m._at["hand_" + Hero.SIDE[i]]
	var a := part.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var used := PackedInt32Array()
	for t in range(0, all.size(), 3): if v[all[t]].x * e > 0: used.append(all[t]); used.append(all[t + 1]); used.append(all[t + 2])
	var bones := PackedInt32Array(); var much := PackedFloat32Array(); bones.resize(v.size() * 4); much.resize(v.size() * 4)
	for k in v.size():
		var w := smoothstep(.010, .046, (at.x - v[k].x) * e)
		bones[k * 4 + 1] = 1; much[k * 4] = 1 - w; much[k * 4 + 1] = w
	a[Mesh.ARRAY_INDEX] = used; a[Mesh.ARRAY_BONES] = bones; a[Mesh.ARRAY_WEIGHTS] = much; a[Mesh.ARRAY_TANGENT] = null
	var o := MeshInstance3D.new(); o.mesh = ArrayMesh.new(); o.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.set_surface_override_material(0, part.get_surface_override_material(0)); o.extra_cull_margin = .2
	var s := Skeleton3D.new(); s.name = "Wrist"; s.add_bone("hand"); s.add_bone("arm")
	var wide := m._wide("lowerarm_l").y
	var skin := Skin.new(); var on_hand := Transform3D(h.basis * m._k, h.origin - h.basis * at * m._k)
	var turned := Basis(Vector3(0, -e, 0), Vector3(0, 0, -wide), Vector3(e * wide, 0, 0)) * m._k
	skin.add_bind(0, on_hand); skin.add_bind(1, Transform3D(turned, -(turned * at)))
	to.add_child(s); s.add_child(o); o.skin = skin; o.skeleton = NodePath("..")

## How an arm lies that comes from there to a hand: along the line, turned as the hand is.
static func along(from: Vector3, on: Transform3D) -> Transform3D:
	var y := (from - on.origin).normalized(); var z := -(on.basis * Vector3.UP).normalized(); z = (z - y * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), on.origin)

## Tells the wrist of a hand where its arm is, seen from the hand.
static func bend(to: Node3D, arm_: Transform3D) -> void:
	var s: Skeleton3D = to.get_node_or_null("Wrist")
	if s: s.set_bone_pose(1, arm_)

## An arm on a node: from the wrist, at nought, up past the shoulder.
static func arm(to: Node3D, l: Look, left: bool) -> void:
	var m := _model(l); var i := 0 if left else 1; var e := 1.0 if left else -1.0
	var at: Vector3 = m._at["hand_" + Hero.SIDE[i]]; var elbow: float = absf(at.x - m._at["lowerarm_" + Hero.SIDE[i]].x)
	var wide := m._wide("lowerarm_l"); var up := m._wide("upperarm_l")
	var move := func(p: Vector3, _b: String) -> Vector3:
		var y := (at.x - p.x) * e; var k := lerpf(wide.y, up.y, smoothstep(elbow * .6, elbow * 1.4, y))
		return Vector3((p.z - at.z) * e * k, y + maxf(0, y - elbow * 1.15) * 3.5, -(p.y - at.y) * k) * m._k # longer than it is, to be sure that its end is never seen
	var from: float = absf(m._at["upperarm_" + Hero.SIDE[i]].x) + .035
	var sleeve: float = 9.0 if l.v.costume or l.mesh("top") in ["sleeveless", "dress"] else maxf(from, m._edge("top_" + l.mesh("top")) - .10) # no skin where the sleeve hides it
	for n: String in ["skin_arm", "top_" + l.mesh("top"), "costume_" + Hero.COSTUMES[l.v.costume]]:
		if not n in m._parts or not m._parts[n].visible or n in ["top_sleeveless", "top_dress"]: continue
		var part: MeshInstance3D = m._parts[n]
		_put(to, part, m, move, func(s: int, p: Vector3) -> bool: return p.x * e > (from if not n.begins_with("skin") else sleeve if sleeve < 9 and not l.long() else from) and (not n.begins_with("costume") or part.mesh.surface_get_material(s).resource_name.get_slice(".", 0) in ["white", "cream", "green"]))

static func _put(to: Node3D, part: MeshInstance3D, m: Hero, move: Callable, keep: Callable) -> void:
	var out := ArrayMesh.new(); var stuff: Array[Material] = []
	var names: Array[String] = []
	for i in part.skin.get_bind_count():
		var n := String(part.skin.get_bind_name(i)); names.append(n if n else m.skel.get_bone_name(part.skin.get_bind_bone(i)))
	for s in part.mesh.get_surface_count():
		var a := part.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]; var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var each := bones.size() / v.size()
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var used := PackedInt32Array()
		for t in range(0, all.size(), 3):
			if keep.call(s, v[all[t]]) and keep.call(s, v[all[t + 1]]) and keep.call(s, v[all[t + 2]]): used.append(all[t]); used.append(all[t + 1]); used.append(all[t + 2])
		if used.is_empty(): continue
		var done := {}
		for k in used:
			if done.has(k): continue
			done[k] = true
			var p := v[k]; var q := p + n[k] * .002; var np := Vector3.ZERO; var nq := Vector3.ZERO; var sum := 0.0
			for j in each:
				var w := much[k * each + j]
				if w <= 0: continue
				var b := names[bones[k * each + j]]; np += move.call(p, b) * w; nq += move.call(q, b) * w; sum += w
			v[k] = np / sum; n[k] = (nq - np).normalized()
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = used
		a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; a[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); stuff.append(part.get_surface_override_material(s))
	if out.get_surface_count() == 0: return
	var o := MeshInstance3D.new(); o.mesh = out
	for s in stuff.size(): o.set_surface_override_material(s, stuff[s])
	to.add_child(o)