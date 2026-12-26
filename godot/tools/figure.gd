extends Node
## Turns what tools/figure.py makes into meshes for the game. godot --headless tools/figure.tscn -- <folder>
func _ready() -> void:
	var from := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/figure")
	for n in DirAccess.get_files_at(from):
		if n.get_extension() != "json": continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/" + n))
		var v := PackedVector3Array()
		var nrm := PackedVector3Array()
		var col := PackedColorArray()
		var uv := PackedVector2Array() # where each point is while standing still, for patterns and weave
		var uv2 := PackedVector2Array()
		var up := Vector3(0, d.get("at", 0.0), 0)
		for i in range(0, d.v.size(), 3):
			var p := Vector3(d.v[i], d.v[i + 1], d.v[i + 2]) + up
			v.append(p)
			nrm.append(Vector3(d.n[i], d.n[i + 1], d.n[i + 2]).normalized())
			col.append(Color(d.c[i], d.c[i + 1], d.c[i + 2]))
			uv.append(Vector2(p.x, p.y))
			uv2.append(Vector2(p.z, p.x))
		if d.has("uv"): # a map of its own
			for i in v.size(): uv[i] = Vector2(d.uv[i * 2], d.uv[i * 2 + 1])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nrm; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(d.t)
		if d.has("along") and not d.has("uv2"): a[Mesh.ARRAY_TEX_UV2] = null
		if d.has("uv2"):
			for i in v.size(): uv2[i] = Vector2(d.uv2[i * 2], d.uv2[i * 2 + 1])
		if d.has("along"): # which way hairs run
			var along := PackedFloat32Array()
			for i in range(0, d.along.size(), 3): along.append_array([d.along[i], d.along[i + 1], d.along[i + 2], 1.0])
			a[Mesh.ARRAY_TANGENT] = along
		if d.has("b"):
			a[Mesh.ARRAY_BONES] = PackedInt32Array(d.b)
			a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d.w)
		var still := PackedByteArray() # the way each point faces while standing still, to lay cloth on it
		for q in nrm: still.append_array([int(roundf(q.x * 127)) & 255, int(roundf(q.y * 127)) & 255, int(roundf(q.z * 127)) & 255, 0])
		var bare: bool = d.has("along") or n.begins_with("face") or n.begins_with("fuzz") or n.begins_with("hair") or n in ["lenses.json", "glasses.json"] # nothing is laid on these, or their shader can do without
		var how := 0
		if not bare:
			a[Mesh.ARRAY_CUSTOM0] = still
			how = Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, how if d.has("b") else how | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) # bones do not work with the small format
		ResourceSaver.save(m, "res://assets/figure/%s.res" % n.get_basename(), ResourceSaver.FLAG_COMPRESS)
	print("made ", DirAccess.get_files_at("res://assets/figure").size())
	get_tree().quit()
