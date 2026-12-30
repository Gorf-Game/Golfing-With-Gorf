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
				for k: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]: q[k] = null
				by.append(q)
		var out := ArrayMesh.new()
		for q: Array in by: out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q)
		ResourceSaver.save(out, "res://assets/meshes/%s.res" % name, ResourceSaver.FLAG_COMPRESS)
		print(name, " ", out.surface_get_array_index_len(0) / 3, " triangles, ", out.get_aabb().size, " colours ", by[0][Mesh.ARRAY_COLOR] != null)
	get_tree().quit()
