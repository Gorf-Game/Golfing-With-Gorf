extends Node
## Turns what tools/wild.py makes into animals for the game: a skeleton with a mesh on it, and lighter shapes for far away. godot --headless tools/wild.tscn -- <folder>
func _ready() -> void:
	if OS.get_cmdline_user_args().is_empty(): # only the trunks, after new kinds of trees
		_trunks(); get_tree().quit(); return
	var from := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/wild")
	for n in DirAccess.get_files_at(from):
		if n.get_extension() != "json": continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + n))
		var bones := Skeleton3D.new()
		var at := {"": Vector3.ZERO}
		for b: Array in d.bones:
			var i := bones.add_bone(b[0])
			at[b[0]] = Vector3(b[2][0], b[2][1], b[2][2])
			if b[1]: bones.set_bone_parent(i, bones.find_bone(b[1]))
			bones.set_bone_rest(i, Transform3D(Basis(), at[b[0]] - at[b[1]]))
		bones.reset_bone_poses()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array()
		var nrm := PackedVector3Array()
		var col := PackedColorArray()
		for i in range(0, d.v.size(), 3):
			v.append(Vector3(d.v[i], d.v[i + 1], d.v[i + 2]))
			nrm.append(Vector3(d.n[i], d.n[i + 1], d.n[i + 2]).normalized())
			col.append(Color(d.c[i], d.c[i + 1], d.c[i + 2]))
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nrm; a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_BONES] = PackedInt32Array(d.b); a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.w); a[Mesh.ARRAY_INDEX] = PackedInt32Array(d.t)
		var m := ImporterMesh.new()
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		m.generate_lods(60, 25, [])
		var o := MeshInstance3D.new()
		o.name = "Mesh"
		o.mesh = m.get_mesh()
		bones.name = n.get_basename()
		bones.add_child(o)
		o.owner = bones
		o.skin = bones.create_skin_from_rest_transforms()
		o.skeleton = NodePath("..")
		var p := PackedScene.new()
		p.pack(bones)
		ResourceSaver.save(p, "res://assets/wild/%s.scn" % n.get_basename(), ResourceSaver.FLAG_COMPRESS)
		print(n.get_basename(), " ", m.get_surface_lod_count(0), " lighter shapes")
		bones.free()
	_trunks()
	get_tree().quit()

## Where the trunk of each tree is at every metre up, for squirrels to climb: x, z and how thick.
func _trunks() -> void:
	var all := {}
	for f in DirAccess.get_files_at("res://assets/meshes"):
		if not f.ends_with("_wood.res") or "gorse" in f: continue
		var a: Array = load("res://assets/meshes/" + f).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var rows := []
		var mid := Vector2.ZERO
		var thick := .5
		for h: float in [.15, 1.02, 2.02, 3.02, 4.02, 5.02, 6.02]:
			var ring: Array[Vector2] = []
			for i in t.size():
				if i % 3 == 2: continue
				var p := v[t[i]]
				var q := v[t[i + 1]]
				if (p.y - h) * (q.y - h) >= 0: continue
				var u := p.lerp(q, (h - p.y) / (q.y - p.y))
				if Vector2(u.x, u.z).distance_to(mid) < thick + .16: ring.append(Vector2(u.x, u.z))
			if ring.is_empty(): break
			mid = Vector2.ZERO
			for p in ring: mid += p / ring.size()
			var r := 0.0
			for p in ring: r += p.distance_to(mid) / ring.size()
			thick = r
			rows.append([snappedf(mid.x, .001), snappedf(mid.y, .001), snappedf(r, .001)])
		all[f.trim_suffix("_wood.res")] = rows
	FileAccess.open("res://assets/wild/trunks.json", FileAccess.WRITE).store_string(JSON.stringify(all))
