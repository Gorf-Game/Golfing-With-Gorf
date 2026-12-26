extends Node
## godot --headless tests/flight.tscn -- ref.json   Compares the ground of the first hole with the browser version. (Shots are checked by clubs, for the flight, and run, for the landing.)
func _ready() -> void:
	var c := Course
	var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	c.trees.clear(); c._wood.clear() # the trees as they were, before the buggy path went through
	for t: Array in JSON.parse_string(FileAccess.get_file_as_string("res://tools/first-hole-plants.json")).trees: c.add_tree({x = float(t[0]), z = float(t[1]), y = float(t[2]), s = float(t[3]), k = int(t[4]), tr = float(t[5]), quiet = 0.0})
	var worst := 0.0
	var wrong := 0
	var kept := 0
	for h: Array in ref.h:
		if Course.first_share(h[0], h[1]) < 1 or Course.d_path(h[0], h[1]) < 1.5 and h[4] != "sand": continue # now part of the rest of the course
		if Course.d_green(h[0], h[1]) < 6: continue # the greens have been given more shape since
		kept += 1
		worst = maxf(worst, maxf(absf(c.height(h[0], h[1]) - h[2]), absf(c.ground(h[0], h[1]) - h[3])))
		if c.surface(h[0], h[1]) != h[4]: wrong += 1
	print("ground: worst height difference %.7f m, surfaces wrong %d of %d" % [worst, wrong, kept])
	print("problems: ", int(worst > .01 or wrong > 0))
	get_tree().quit()
