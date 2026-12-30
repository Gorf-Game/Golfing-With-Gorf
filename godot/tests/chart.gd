extends Node
## The large map on every course, from the first, a middle and the last tee: all tees and greens are on the sheet, between its two strips.
## A picture of each with a folder: godot tests/chart.tscn -- <folder> <width>x<height>
var bad := 0
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var size := Vector2(2508, 1193)
	if a.size() > 1: size = Vector2(float(a[1].get_slice("x", 0)), float(a[1].get_slice("x", 1)))
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(size)
	var back := ColorRect.new(); back.color = Color("20281f"); back.size = size; add_child(back)
	for sheet: Vector2 in [size, Vector2(1920, 1080), Vector2(1280, 720), Vector2(1440, 1080)]:
		var m := CourseMap.new(); m.big = true; add_child(m)
		for c in Courses.ALL.size():
			Course.use(c); m.show_course()
			m.size = CourseMap.sheet(sheet - Vector2(80, 50)); m.position = (sheet - m.size) / 2
			var free := (sheet - Vector2(80, 50) - m.size).max(Vector2.ZERO); var used := CourseMap.land().size
			if m.size.x > sheet.x or m.size.y > sheet.y or minf(free.x, free.y) > 1: bad += 1; print("FAIL ", Course.about.name, " does not fill the screen: ", m.size, " of ", sheet)
			m._fit(); var drawn := used * m._zoom; if m._turn: drawn = Vector2(drawn.y, drawn.x)
			if (m.size - Vector2(0, CourseMap.BAR * 2) - drawn).length() > 2: bad += 1; print("FAIL ", Course.about.name, " leaves its sheet empty: ", drawn, " in ", m.size)
			for k: int in [0] if Course.mats else [0, 8, 17]:
				var h: Dictionary = Course.holes[k]
				m.hole = k; m.me = Vector2(h.tx, h.tz); m.target = Vector2(h.gx, h.gz); m._fit()
				var low := Vector2.INF; var high := -Vector2.INF
				for q: Dictionary in Course.holes: for p: Vector2 in [Vector2(q.tx, q.tz), Vector2(q.gx, q.gz)]:
					var at := m.place(p); low = low.min(at); high = high.max(at)
				var room := Rect2(0, CourseMap.BAR, m.size.x, m.size.y - CourseMap.BAR * 2)
				var ok := room.has_point(low) and room.has_point(high)
				if not ok: bad += 1; print("FAIL ", Course.about.name, " hole ", k + 1, " on ", sheet, ": ", low, " to ", high, " of ", room)
				if a and k == 0 and sheet == size:
					for i in 3: await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/chart_%d.png" % [a[0], c])
		m.queue_free()
	print("problems: ", bad); get_tree().quit()
