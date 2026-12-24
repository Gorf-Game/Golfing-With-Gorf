extends Node
## Turns the models exported from the browser version into Godot files. Run: godot --headless tools/convert.tscn -- <folder with .glb files>
func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".glb"): continue
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		if doc.append_from_file(dir + "/" + f, st) != OK: push_error(f); continue
		var s := doc.generate_scene(st)
		var name := f.get_basename()
		if name.begins_with("club") or name.begins_with("hand") or name == "buggy":
			for c in s.find_children("*", "", true, false): c.owner = s
			var tris := 0
			for m in s.find_children("*", "ImporterMeshInstance3D", true, false) + s.find_children("*", "MeshInstance3D", true, false):
				if m is ImporterMeshInstance3D:
					var n := MeshInstance3D.new(); n.mesh = m.mesh.get_mesh(); n.transform = m.transform; n.name = m.name
					for i in n.mesh.get_surface_count(): n.mesh.surface_set_material(i, m.mesh.get_surface_material(i))
					m.replace_by(n); n.owner = s
			var p := PackedScene.new(); p.pack(s); ResourceSaver.save(p, "res://assets/meshes/%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
			print(name, " ", s.find_children("*", "MeshInstance3D", true, false).size(), " parts")
		else:
			for m in s.find_children("*", "", true, false):
				if not (m is ImporterMeshInstance3D or m is MeshInstance3D): continue
				var part := "leaf" if m.name.begins_with("leaf") else "wood"
				var mesh: ArrayMesh = m.mesh.get_mesh() if m is ImporterMeshInstance3D else m.mesh
				mesh.surface_set_material(0, null)
				ResourceSaver.save(mesh, "res://assets/meshes/%s_%s.res" % [name, part], ResourceSaver.FLAG_COMPRESS)
				print(name, " ", part, " ", mesh.surface_get_array_index_len(0) / 3)
	get_tree().quit()
