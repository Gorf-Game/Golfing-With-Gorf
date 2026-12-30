extends Node
## Makes the .glb files of a folder, written by the scripts beside this one, into assets/meshes/<name>.res: godot --headless tools/blender/meshes.tscn -- <folder> [name ...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at(a[0]):
		var name := f.get_basename()
		if not f.ends_with(".glb") or a.size() > 1 and not name in a.slice(1): continue
		var doc := GLTFDocument.new(); var state := GLTFState.new()
		if doc.append_from_file(a[0].path_join(f), state) != OK: push_error(f); continue
		var by := []
		for m: GLTFMesh in state.meshes:
			for i in m.mesh.get_surface_count():
				var q: Array = m.mesh.get_surface_arrays(i)
				q[Mesh.ARRAY_TANGENT] = null
				if not name.begins_with("cherry") and not name.begins_with("kuro") and not name.begins_with("acacia") and not name.begins_with("fever") and not name.begins_with("beast"): q[Mesh.ARRAY_TEX_UV] = null
				elif name.ends_with("_leaf"): q = _squares(q)
				by.append(q)
		var out := ArrayMesh.new()
		for q: Array in by: out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q)
		ResourceSaver.save(out, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
		print(name, " ", out.surface_get_array_index_len(0) / 3, " triangles, ", out.get_aabb().size, " colours ", by[0][Mesh.ARRAY_COLOR] != null)
	get_tree().quit()

## The corners of each square of leaves in order, four and four, which World._sparse goes by.
func _squares(q: Array) -> Array:
	var idx: PackedInt32Array = q[Mesh.ARRAY_INDEX]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array(); out[Mesh.ARRAY_NORMAL] = PackedVector3Array(); out[Mesh.ARRAY_TEX_UV] = PackedVector2Array(); out[Mesh.ARRAY_COLOR] = PackedColorArray(); out[Mesh.ARRAY_INDEX] = PackedInt32Array()
	for t in idx.size() / 6:
		var c: Array[int] = []
		for k in 6: if not idx[t * 6 + k] in c: c.append(idx[t * 6 + k])
		assert(c.size() == 4)
		var by := {} # by where they are on the picture
		for k in c: by[Vector2i((q[Mesh.ARRAY_TEX_UV][k] as Vector2).round())] = k
		var n: int = out[Mesh.ARRAY_VERTEX].size()
		for u: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]: for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]: out[k].append(q[k][by[u]])
		out[Mesh.ARRAY_INDEX].append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	return out
