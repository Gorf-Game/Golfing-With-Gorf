extends Node
## Packs the stored courses again, smaller (scripts/stored.gd), and checks that not one number in them changes: godot --headless tools/pack.tscn [-- <number>]
## Courses 1 to 5 are still in the older form, because the exe has them already and a changed file is sent again with each update. Pack them when a new exe is made.
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var bad := 0
	for c: int in [int(a[0])] if a else range(1, Courses.ALL.size()): # the first keeps its plain file: its numbers are not rounded
		var land: Array = Courses.ALL[c].get("land", [0, 0, 768, 704]); var w: int = land[2] + 1; var h: int = land[3] + 1
		var path := "res://assets/course_%d.bin" % c; var was := Stored.read(path, w, h); var size := FileAccess.get_file_as_bytes(path).size()
		Stored.write("user://try.bin", w, h, was.grid, was.field, was.paths)
		var t := Time.get_ticks_msec(); var now := Stored.read("user://try.bin", w, h); t = Time.get_ticks_msec() - t
		var same: bool = was.grid.to_byte_array() == now.grid.to_byte_array() and was.field.to_byte_array() == now.field.to_byte_array() and was.paths == now.paths
		var less := FileAccess.get_file_as_bytes("user://try.bin")
		print("ok   " if same else "FAIL ", Courses.ALL[c].name, ": %.2f MB, was %.2f, read in %d ms" % [less.size() / 1e6, size / 1e6, t])
		if same: var f := FileAccess.open(path, FileAccess.WRITE); f.store_buffer(less); f.close()
		else: bad += 1
		var old := "res://assets/plants_%d.json" % c
		if FileAccess.file_exists(old):
			var s := FileAccess.get_file_as_string(old); var g := FileAccess.open_compressed(old.replace("json", "bin"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); g.store_string(s); g.close()
			g = FileAccess.open_compressed(old.replace("json", "bin"), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
			if g.get_as_text() == s: DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
			else: bad += 1; print("FAIL plants")
	print("problems: ", bad); get_tree().quit()
