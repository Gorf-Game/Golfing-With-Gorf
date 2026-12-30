extends Node
## Works out the ground, the buggy paths, where the trees go and the map, and saves them. Run after changing a course: godot --headless tools/bake.tscn -- <which course, 0 for the first>
var c := Course
var tees := PackedFloat32Array()
var t0 := Time.get_ticks_msec()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			var about: Dictionary = Courses.ALL[int(a)]
			if about.has("twins"): _shapes(about)
			c.use(int(a))
			c.loaded = false # the stored ground is about to be replaced: it may not answer for the new one
	c.paths.clear(); c.trees.clear(); c._wood.clear()
	if "sides" in OS.get_cmdline_user_args():
		_sides(); get_tree().quit(); return
	_paths()
	var w: int = c.NX + 1
	var h: int = c.NZ + 1
	c.grid.resize(w * h); c.field.resize(w * h * 4); tees.resize(w * h)
	if not c.drawn: c.field.fill(60)
	var path := _path_field()
	# four rows of workers: every corner is on its own
	var rows: Array = []
	rows.resize(h)
	var id := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var a := PackedFloat32Array(); a.resize(w * 6)
		for i in w:
			var x: float = c.X0 + i * c.CELL
			var z: float = c.Z0 + j * c.CELL
			var g: float = c.d_green(x, z)
			a[i * 6] = c._raw(x, z)
			a[i * 6 + 1] = minf(minf(c.d_fair(x, z), c.d_tee(x, z)), minf(g - 1.8, 60))
			a[i * 6 + 2] = minf(g, 60)
			var brook: float = c.d_stream(x, z) # no grass grows out of a stream either
			var sandy: bool = c.about.has("sandy")
			a[i * 6 + 3] = minf(minf(c.d_bunker(x, z), brook if not sandy else 60.0), 60)
			a[i * 6 + 4] = path[j * w + i] if not sandy else minf(path[j * w + i], brook + .3) # where the sand is read back from here, a stream lies in gravel instead
			a[i * 6 + 5] = minf(c.d_tee(x, z), 60)
		rows[j] = a, h, 4)
	WorkerThreadPool.wait_for_group_task_completion(id)
	for j in h:
		var a: PackedFloat32Array = rows[j]
		for i in w:
			var k := j * w + i
			c.grid[k] = a[i * 6]
			for e in 4: c.field[k * 4 + e] = a[i * 6 + 1 + e]
			tees[k] = a[i * 6 + 5]
	if c.id: # rounded, which packs far smaller
		for i in c.grid.size(): c.grid[i] = snappedf(c.grid[i], 1.0 / (4096 if not c.mats else 1024))
		for i in c.field.size(): c.field[i] = snappedf(clampf(c.field[i], -20, 60), 1.0 / (128 if not c.mats else 32))
	print("ground ", Time.get_ticks_msec() - t0, " ms")
	if c.id: Stored.write(c.file("course", "bin"), w, h, c.grid, c.field, c.paths)
	else:
		var f := FileAccess.open_compressed(c.file("course", "bin"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		f.store_buffer(c.grid.to_byte_array()); f.store_buffer(c.field.to_byte_array())
		f.store_32(c.paths.size())
		for p in c.paths: f.store_var(p)
		f.close()
	var bush := _plant()
	_map(bush)
	_report()
	get_tree().quit()

## Reads what tools/maps.py worked out: how far from the fairway, a green and the scrub each corner is.
var scrub := PackedFloat32Array()
func _shapes(about: Dictionary) -> void:
	var all := FileAccess.get_file_as_bytes("res://tools/maps/%s.shape" % (about.name as String).to_lower()).to_float32_array()
	var o := PackedFloat32Array(); o.resize(all.size()); o.fill(60); scrub.resize(all.size() / 4)
	for i in all.size() / 4:
		o[i * 4] = all[i * 4]; o[i * 4 + 1] = all[i * 4 + 1]; o[i * 4 + 2] = all[i * 4 + 3]; scrub[i] = all[i * 4 + 2]
	c.shape = o

# ---------- buggy paths ----------
func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	for r in 3:
		var o: PackedVector2Array = [p[0]]
		for i in p.size() - 1:
			o.append(p[i].lerp(p[i + 1], .25)); o.append(p[i].lerp(p[i + 1], .75))
		o.append(p[-1]); p = o
	return p

var about_lakes: float = 7.0 if c.about.season == "south" else 13.0 # how far the paths keep from the water
func _clear(p: Vector2) -> Vector2: # push a point away from water, sand, greens, tees and the short grass
	for q: Dictionary in c.links:
		if q.stone and Geometry2D.get_closest_point_to_segment(p, q.a, q.b).distance_to(p) < 9: return p # on its way over a bridge
	for i in 60:
		var push := Vector2.ZERO
		for q: Array in [[c.d_lake, about_lakes], [c.d_green, 7.0], [c.d_bunker, 6.5], [c.d_tee, 5.0], [c.d_fair, 7.0], [c.d_house, 5.0]]:
			var d: float = q[0].call(p.x, p.y)
			if d < q[1]:
				var g := Vector2(q[0].call(p.x + .5, p.y) - q[0].call(p.x - .5, p.y), q[0].call(p.x, p.y + .5) - q[0].call(p.x, p.y - .5))
				push += g.normalized() * minf(q[1] - d + .2, 3)
		if push == Vector2.ZERO: break
		p += push
	return p

func _paths() -> void:
	if c.mats: # one way round the outside, for the buggies, and one along behind the mats
		var p: PackedVector2Array = []
		for i in 73:
			var a := i * TAU / 72
			var at := Vector2(0, 120)
			while c.d_fair(at.x, at.y) < 9: at += Vector2.from_angle(a + PI / 2) * .5
			p.append(at)
		c.paths.append(_smooth(p))
		c.paths.append(PackedVector2Array([Vector2(-60, 317), Vector2(-20, 315), Vector2(20, 315), Vector2(60, 317)]))
		return
	if c.drawn: # the ones on the map
		for l: Array in c.about.roads:
			var p: PackedVector2Array = []
			for q: Array in l: p.append(Vector2(q[0], q[1]))
			c.paths.append(_smooth(p) if p.size() > 2 else p)
	else: for i in 18: c.paths.append(_path(i, c.holes[i].side, c.holes[(i + 1) % 18].side))
	for q: Dictionary in c.links:
		if q.stone: continue
		var p: PackedVector2Array = []
		for k in 21: p.append(q.a.lerp(q.b, k / 20.0))
		c.paths.append(p)

## The way along a hole, on this side of it, and on to the next tee, on that side of it.
func _path(i: int, side: float, next: float) -> PackedVector2Array:
	var h: Dictionary = c.holes[i]
	var nx: Dictionary = c.holes[(i + 1) % 18]
	var p: PackedVector2Array = []
	var way: Array = c.about.plan[i].get("way", []) # points it has to go through first, and how far along the hole they reach
	var s := -4.0
	if way:
		for q: Array in way[1]: p.append(Vector2(q[0], q[1]))
		s = way[0]
	while s < h.length - 22:
		var q: Array = c.along(h, maxf(s, 0))
		var off: float = side * lerpf(10, h.wide + 15, c.ss(0, 55, s))
		p.append(_clear(Vector2(q[0] - q[3] * off, q[1] + q[2] * off)))
		s += 22
	var whole: bool = way and s > h.length # nothing left to work out
	for e: float in [] if whole else [-4.0, 16.0]:
		var q: Vector2 = Vector2(h.gx, h.gz) + Vector2(h.ex, h.ez) * e + Vector2(-h.ez, h.ex) * side * (h.r + 17)
		p.append(_clear(q))
	# on to the next tee
	var to: Vector2 = Vector2(nx.tx - nx.dz * 10 * next + nx.dx * -4, nx.tz + nx.dx * 10 * next + nx.dz * -4)
	var a := p[-1]
	var n := maxi(2, int(a.distance_to(to) / 20))
	for k in range(1, n if not whole else 1): p.append(_clear(a.lerp(to, float(k) / n)))
	if not whole: p.append(_clear(to))
	for r in 2: # ease out the corners the pushing made
		for k in range(1, p.size() - 1): p[k] = _clear(p[k - 1] * .25 + p[k] * .5 + p[k + 1] * .25)
	p = _smooth(p)
	for r in 4 if c.id == 0 else 12: # nudge the finished path round anything it still clips
		for k in range(1, p.size() - 1):
			for q: Array in [[c.d_bunker, 3.0 if c.id < 3 else 4.0], [c.d_tee, 3.0 if c.id < 3 else 4.5], [c.d_green, 4.5]] + ([[c.d_house, 5.0]] if c.id else []):
				var d: float = q[0].call(p[k].x, p[k].y)
				if d < q[1]: p[k] += Vector2(q[0].call(p[k].x + .5, p[k].y) - q[0].call(p[k].x - .5, p[k].y), q[0].call(p[k].x, p[k].y + .5) - q[0].call(p[k].x, p[k].y - .5)).normalized() * (q[1] - d)
		for k in range(1, p.size() - 1): p[k] = p[k - 1] * .25 + p[k] * .5 + p[k + 1] * .25
	return p

func _path_field() -> PackedFloat32Array:
	var w: int = c.NX + 1
	var o := PackedFloat32Array(); o.resize(w * (c.NZ + 1)); o.fill(60)
	for p: PackedVector2Array in c.paths:
		for k in p.size() - 1:
			var a := p[k]; var b := p[k + 1]
			for j in range(maxi(0, int((minf(a.y, b.y) - 9 - c.Z0) / c.CELL)), mini(c.NZ, int((maxf(a.y, b.y) + 9 - c.Z0) / c.CELL)) + 1):
				for i in range(maxi(0, int((minf(a.x, b.x) - 9 - c.X0) / c.CELL)), mini(c.NX, int((maxf(a.x, b.x) + 9 - c.X0) / c.CELL)) + 1):
					var at := Vector2(c.X0 + i * c.CELL, c.Z0 + j * c.CELL)
					var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) - 1.35
					if d < o[j * w + i]: o[j * w + i] = d
	return o

# ---------- trees ----------
func _line_clear(x: float, z: float) -> bool: # keep the way from each tee open, and the bridges
	for q: Dictionary in c.links:
		if Geometry2D.get_closest_point_to_segment(Vector2(x, z), q.a - (q.b - q.a) * .3, q.b + (q.b - q.a) * .3).distance_to(Vector2(x, z)) < 5: return false
	for h: Dictionary in c.near(x, z).h:
		var q: Array = c.line_at(h, x, z)
		if q[1] < 95 and q[0] < 11 + q[1] * .08 or h.par == 3 and q[0] < 17: return false
		if c.d_tee_of(h, x, z) < 7: return false
	return true

func _plant() -> Array:
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/first-hole-plants.json"))
	var out := {}
	if c.id: old.trees = []
	var keep := func(x: float, z: float) -> bool: return c.d_fair(x, z) > 11 and c.d_green(x, z) > 15 and c.d_path(x, z) > 1.6 and c.d_lake(x, z) > 6 and c.d_bunker(x, z) > 2 and c.d_house(x, z) > 5 and c.d_tee(x, z) > 6
	var mine := func(x: float, z: float) -> bool: return c.first_share(x, z) > .999
	var list := []
	for t: Array in old.trees:
		if mine.call(float(t[0]), float(t[1])) and keep.call(float(t[0]), float(t[1])): list.append(t); c.add_tree({x = float(t[0]), z = float(t[1]), k = int(t[4])})
	for n: String in old.inst:
		out[n] = {m = [], c = []}
		var m: Array = old.inst[n].m
		for i in m.size() / 16:
			if mine.call(float(m[i * 16 + 12]), float(m[i * 16 + 14])) and keep.call(float(m[i * 16 + 12]), float(m[i * 16 + 14])):
				out[n].m.append_array(m.slice(i * 16, i * 16 + 16)); out[n].c.append_array(old.inst[n].c.slice(i * 3, i * 3 + 3))
	var r := RandomNumberGenerator.new(); r.seed = 11
	var add := func(name: String, x: float, y: float, z: float, s: float) -> void:
		var b := Basis.from_euler(Vector3(r.randf_range(-.03, .03), r.randf() * TAU, r.randf_range(-.03, .03))).scaled(Vector3.ONE * s)
		if c.about.season == "coast" and name.begins_with("oak"): # a cypress, spread flat by the wind off the sea, which comes from +z
			b = Basis.from_euler(Vector3(-.10, 0, r.randf_range(-.05, .05))) * Basis.from_euler(Vector3(0, r.randf() * TAU, 0)).scaled(Vector3(1.30, .84, 1.30) * s)
		for v: Vector3 in [b.x, b.y, b.z]:
			for e in 3: out[name].m.append(snappedf(v[e], .0001))
			out[name].m.append(0)
		out[name].m.append_array([snappedf(x, .001), snappedf(y, .001), snappedf(z, .001), 1])
		var col := _colour(name.get_slice("_", 0), r)
		for e in 3: out[name].c.append(snappedf(col[e], .001))
	var vars := [3, 2, 3, 3, 3, 4, 3, 3, 3, 3]
	var seen := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	for n in 3 if c.about.season in ["south", "tropic"] else 0: out["palm_%d" % n] = {m = [], c = []}
	for n in 3 if c.about.season == "tropic" else 0: out["fern_%d" % n] = {m = [], c = []}
	for n in 3 if c.about.season == "blossom" else 0: out["cherry_%d" % n] = {m = [], c = []}; out["kuro_%d" % n] = {m = [], c = []}
	for n in 3 if c.about.season == "savanna" else 0: out["acacia_%d" % n] = {m = [], c = []}; out["fever_%d" % n] = {m = [], c = []}; out["mound_%d" % n] = {m = [], c = [], s = []}
	if c.about.has("desert"): for n: String in ["saguaro_0", "saguaro_1", "saguaro_2", "saguaro_3", "pear_0", "pear_1", "pear_2"]: out[n] = {m = [], c = []}
	var most: int = c.about.get("trees", 2800)
	var kept: Array = c.pieces()
	var woods: float = c.about.get("woods", .6) # how much of the land is wooded
	var real := _real_woods()
	for i in 60000 if c.id == 0 else 120000 if not real else 260000:
		if list.size() >= most: break
		var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3)
		if real and real.get_pixel(int((x - c.X0) / 3), int((z - c.Z0) / 3)).r < .5: continue
		if c.first_share(x, z) > .99: continue
		var f: float = c.d_fair(x, z)
		if c.about.season == "coast" and c.d_sea(x, z) < 55 and r.randf() > .06: continue # few stand up to the sea wind
		if c.about.season == "blossom" and c.d_sea(x, z) < 26 and r.randf() > .12: continue
		if kept.any(func(q: Array) -> bool: return Vector2(q[1] - x, q[2] - z).length() < {pagoda = 24.0, torii = 16.0, baobab_0 = 11.0, baobab_1 = 11.0, lodge = 24.0, club = 25.0}.get(q[0], 5.0)): continue
		if c.about.season == "mountain" and Vector2(x - c.about.houses[0][0], z - c.about.houses[0][1]).length() < 170 and r.randf() < .9: continue # the hotel shows
		var rim: bool = c.about.has("fall") and minf(minf(x - c.X0, c.X1 - x), minf(z - c.Z0, c.Z1 - z)) < 26 # and hide where the land ends
		if c.about.has("desert") and f < c.about.rough + 1.5: continue # nothing but grass is watered
		if real and f < 7: continue
		if not real and c.id and (f < 11 or f > 60 and not rim and not (c.about.season == "tropic" and (c.d_path(x, z) < 34 or c.d_stream(x, z) < 27)) and r.randf() < (.7 if not c.about.season in ["mountain", "tropic"] else .97 if c.about.season == "mountain" else .996)): continue # the woods stand along the holes
		if c.id == 0 and f < 15 or c.d_green(x, z) < 20 or c.d_lake(x, z) < 12 or c.streams and c.d_stream(x, z) < 1.5 or c.d_path(x, z) < 2.6 or c.d_bunker(x, z) < 4 or c.d_house(x, z) < 9 or not _line_clear(x, z): continue
		if not real and sin(x * .045 + 2) + sin(z * .052) + sin((x + z) * .03) < r.randf() * 1.9 - (woods if not rim else 1.9): continue
		var g := sin(x * .031 + 1.3) + sin(z * .027 + .6) + (r.randf() - .5) * 1.3
		var k := 2 if c.d_lake(x, z) < 42 and r.randf() < .65 else 1 if g > 1.05 else 3 if g < -.95 else 2 if r.randf() < .17 else 3 if r.randf() < .12 else 0
		if c.id: k = _kind(x, z, g, r)
		var ok := true
		for t: Dictionary in c.trees_near(x, z):
			if Vector2(t.x - x, t.z - z).length() < (6.4 if k in [3, 6] else 9.0 if k == 8 else 4.3) + (1.8 if t.k in [3, 6, 8] else 0.0): ok = false; break
		if not ok: continue
		var s := .82 + r.randf() * .5
		if c.about.season == "spring": s = 1.15 + r.randf() * .6 if k == 0 else .42 + r.randf() * .16 if k == 2 else s # tall pines, with small trees in blossom under them
		if c.about.season == "desert": s = .42 + r.randf() * .24 if k == 3 else .55 + r.randf() * .65
		if c.about.season == "blossom": s = [0, 0, 0, .78 + r.randf() * .35, 0, 0, .92 + r.randf() * .5, .85 + r.randf() * .55][k]
		if c.about.season == "arctic": s = .34 + r.randf() * .22 # mountain birches, no higher than the wind lets them
		if c.about.season == "savanna": s = .52 + r.randf() * .40 if k == 3 else .80 + r.randf() * .45
		if c.about.season == "tropic": s = 1.05 + r.randf() * .75 if k == 3 else .85 + r.randf() * .75
		var y: float = c.ground(x, z) - .1
		c.add_tree({x = x, z = z, k = k})
		list.append([snappedf(x, .001), snappedf(z, .001), snappedf(y, .001), snappedf(s, .0001), k, snappedf(c.SPECIES[k].tr * s, .0001)])
		add.call("%s_%d" % [c.SPECIES[k].n, seen[k] % vars[k]], x, y, z, s); seen[k] += 1
	var bush := []
	if c.about.season == "spring": # azaleas banked up behind the greens and along the water
		for i in 130000:
			var x := r.randf_range(c.X0 + 16, c.X1 - 16); var z := r.randf_range(c.Z0 + 16, c.Z1 - 16)
			if i < 40000: # most of the looking is done round the greens
				var h: Dictionary = c.holes[i % 18]
				var e: Vector2 = Vector2.from_angle(r.randf() * TAU) * (h.r + r.randf_range(6, 30))
				x = h.gx + e.x; z = h.gz + e.y
			elif i < 70000: # and by the water
				var q: Array = c.lakes[i % c.lakes.size()]; var e: Vector2 = Vector2.from_angle(r.randf() * TAU) * Vector2(q[2], q[3]) * r.randf_range(1.1, 3.4)
				x = q[0] + e.x * cos(q[4]) - e.y * sin(q[4]); z = q[1] + e.x * sin(q[4]) + e.y * cos(q[4])
			var behind := false
			for h: Dictionary in c.near(x, z).h:
				var u: float = (x - h.gx) * h.ex + (z - h.gz) * h.ez; var v: float = (z - h.gz) * h.ex - (x - h.gx) * h.ez
				if u > -4 and sqrt(u * u + v * v) - h.r - 17 - 9 * sin(atan2(v, u) * 4 + h.n) < 0 and sqrt(u * u + v * v) > h.r + 7: behind = true
			var l: float = c.d_lake(x, z)
			if not behind and not (l > 9 and l < 30 and sin(x * .11) + sin(z * .13) > .7): continue
			if c.is_out(x, z) or l < 8 or c.d_fair(x, z) < 8 or c.d_green(x, z) < 6.5 or c.d_path(x, z) < 1.6 or c.d_bunker(x, z) < 2.5 or c.d_tee(x, z) < 6 or c.d_house(x, z) < 7 or not _line_clear(x, z): continue
			if bush.any(func(b: Array) -> bool: return absf(b[0] - x) < 1.15 and absf(b[1] - z) < 1.15): continue
			bush.append([x, z]); add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .15, z, .8 + r.randf() * .55)
		print("azaleas ", bush.size())
	if c.about.season == "heath": _heath(bush, add, r, out)
	elif scrub and not c.about.has("desert") and c.about.season != "savanna" and c.about.season != "tropic": # the whins, where the map has them
		for i in 200000:
			if bush.size() >= c.about.bushes: break
			var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3)
			var in_: float = c._sample(scrub, 1, 0, x, z)
			if in_ > -.4 and (r.randf() > .02 or in_ < 8 or c.d_fair(x, z) < 22) or c.d_fair(x, z) < 2.5 or c.d_green(x, z) < 7 or c.d_path(x, z) < 1.8 or c.d_lake(x, z) < 3 or c.d_bunker(x, z) < 2 or c.d_tee(x, z) < 4 or c.is_out(x, z): continue
			if bush.any(func(b: Array) -> bool: return absf(b[0] - x) < 1.7 and absf(b[1] - z) < 1.7): continue
			if kept.any(func(q: Array) -> bool: return Vector2(q[1] - x, q[2] - z).length() < {pagoda = 16.0, torii = 10.0, club = 20.0}.get(q[0], 3.0)): continue
			bush.append([x, z]); add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .15, z, .95 + r.randf() * .75)
	var taken := []
	for i in 9000 if c.about.season == "savanna" else 0: # termite mounds, never in the way of play
		if taken.size() >= c.about.mounds: break
		var x := r.randf_range(c.X0 + 5, c.X1 - 5); var z := r.randf_range(c.Z0 + 5, c.Z1 - 5)
		if c.d_fair(x, z) < 19 or c.d_fair(x, z) > 90 or c.d_green(x, z) < 22 or c.d_lake(x, z) < 14 or c.d_path(x, z) < 4 or c.d_bunker(x, z) < 5 or c.d_house(x, z) < 9 or c.d_tee(x, z) < 12 or not _line_clear(x, z) or not c.trees_near(x, z).filter(func(t: Dictionary) -> bool: return Vector2(t.x - x, t.z - z).length() < 3).is_empty(): continue
		if taken.any(func(p: Vector2) -> bool: return p.distance_to(Vector2(x, z)) < 26): continue
		out["mound_%d" % (taken.size() % 3)].s.append_array([snappedf(x, .01), snappedf(z, .01), snappedf(r.randf() * TAU, .01), snappedf(.8 + r.randf() * .7, .01)]); taken.append(Vector2(x, z))
	for i in 60000 if c.about.has("desert") or c.about.season == "savanna" else 0: # brush all over it, and prickly pears
		if bush.size() >= c.about.bushes: break
		var x := r.randf_range(c.X0 + 5, c.X1 - 5); var z := r.randf_range(c.Z0 + 5, c.Z1 - 5); var f: float = c.d_fair(x, z)
		if f < c.about.rough + 1.5 or c.d_green(x, z) < 6 or c.d_lake(x, z) < 5 or c.d_path(x, z) < 1.6 or c.d_bunker(x, z) < 2 or c.d_house(x, z) < 3 or c.d_tee(x, z) < 6 or not _line_clear(x, z): continue
		if sin(x * .06) + sin(z * .07 + 1) < r.randf() * 2.4 - 1.5: continue
		bush.append([x, z])
		if c.about.has("desert") and r.randf() < .22: add.call("pear_%d" % (bush.size() % 3), x, c.ground(x, z), z, .8 + r.randf() * .7)
		else: add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .15, z, .5 + r.randf() * .6)
	for i in 240000 if c.about.season == "tropic" else 0: # tree ferns under the trees, along the edge of the forest and down by the streams, and some bushes in flower
		if bush.size() >= c.about.bushes: break
		var x := r.randf_range(c.X0 + 5, c.X1 - 5); var z := r.randf_range(c.Z0 + 5, c.Z1 - 5); var f: float = c.d_fair(x, z); var wet: float = c.d_stream(x, z)
		if f < 12 or f > 50 and wet > 14 or f <= 50 and r.randf() < .3 or wet < .8 or c.d_green(x, z) < 14 or c.d_path(x, z) < 1.8 or c.d_bunker(x, z) < 3 or c.d_house(x, z) < 7 or c.d_tee(x, z) < 45 or not _line_clear(x, z): continue
		if c.near(x, z).h.any(func(h: Dictionary) -> bool: var q: Array = c.line_at(h, x, z); return q[1] < 150 and q[0] < 26): continue # the first part of a hole stays in view
		if sin(x * .09) + sin(z * .08 + 1) < r.randf() * 2.2 - 1.2: continue
		bush.append([x, z])
		if r.randf() < .82: add.call("fern_%d" % (bush.size() % 3), x, c.ground(x, z) - .1, z, .7 + r.randf() * .8)
		else: add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .12, z, .8 + r.randf() * .8)
	for i in 60000 if not scrub and not c.about.has("desert") and c.about.season != "tropic" else 0:
		if bush.size() >= c.about.get("bushes", 900): break
		var x := r.randf_range(c.X0 + 5, c.X1 - 5); var z := r.randf_range(c.Z0 + 5, c.Z1 - 5); var f: float = c.d_fair(x, z)
		if kept.any(func(q: Array) -> bool: return q[0] == "club" and Vector2(q[1] - x, q[2] - z).length() < 24): continue
		if c.first_share(x, z) > .99 or f < 11 or f > 45 or c.d_green(x, z) < 17 or c.d_lake(x, z) < 8 or c.d_path(x, z) < 1.8 or c.d_bunker(x, z) < 3 or c.d_house(x, z) < 7 or not _line_clear(x, z): continue
		if sin(x * .09) + sin(z * .08 + 1) < (r.randf() * 1.6 - .1 if c.about.season != "spring" else 1.45): continue
		bush.append([x, z]); add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .12, z, .65 + r.randf() * .75)
	if c.about.has("bluebells"): _bluebells(real, r, out)
	var j := FileAccess.open_compressed(c.file("plants", "bin"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD) if not FileAccess.file_exists(c.file("plants", "json")) else FileAccess.open(c.file("plants", "json"), FileAccess.WRITE); j.store_string(JSON.stringify({trees = list, inst = out})); j.close()
	print("trees ", list.size(), " bushes ", bush.size(), " ", Time.get_ticks_msec() - t0, " ms")
	return bush

## The same noise as ns in shaders/course.gdshaderinc, so that plants stand where the ground has their colour.
func _corner(x: int, y: int) -> float:
	var n: int = ((x * 0x9E3779B1) & 0xFFFFFFFF) ^ ((y * 0x85EBCA77) & 0xFFFFFFFF)
	n = ((n ^ (n >> 15)) * 0x2C1B3C6D) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 0x297A2D39) & 0xFFFFFFFF
	return (n >> 8) / 16777216.0
func _ns(p: Vector2) -> float:
	var i := p.floor(); var f := p - i; f = f * f * (Vector2(3, 3) - 2 * f); var x := int(i.x); var y := int(i.y)
	return lerpf(lerpf(_corner(x, y), _corner(x + 1, y), f.x), lerpf(_corner(x, y + 1), _corner(x + 1, y + 1), f.x), f.y)

## Heather in clumps where the ground is purple, thickest beside the holes, banks of gorse, and dune grass round the bunkers and along the shore.
func _heath(bush: Array, add: Callable, r: RandomNumberGenerator, out: Dictionary) -> void:
	for n: String in ["heather", "marram"]: for k in 3: out["%s_%d" % [n, k]] = {m = [], c = [], s = []} # s: x, z, how far it is turned and its size: there are so many
	var sprig := func(kind: String, x: float, z: float, size: float) -> void: out["%s_%d" % [kind, r.randi() % 3]].s.append_array([snappedf(x, .01), snappedf(z, .01), snappedf(r.randf() * TAU, .01), snappedf(size, .01)])
	var taken := {}
	var free := func(x: float, z: float, room: float) -> bool:
		var at := Vector2i(floori(x / room), floori(z / room))
		if taken.has(at): return false
		taken[at] = true
		return true
	var many := {heather = 0, marram = 0}
	for i in 400000: # gorse
		if bush.size() >= c.about.bushes: break
		var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3); var f: float = c.d_fair(x, z)
		if _ns(Vector2(x, z) * .028 + Vector2(50, 50)) * .7 + _ns(Vector2(x, z) * .11) * .3 < .63 + .12 * c.ss(60, 160, f) or r.randf() < c.ss(40, 220, f): continue
		if f < 11 or c.d_green(x, z) < 15 or c.d_path(x, z) < 1.8 or c.d_bunker(x, z) < 3.5 or c.d_tee(x, z) < 7 or c.d_sea(x, z) < 75 or c.d_house(x, z) < 3 or c.is_out(x, z) or not _line_clear(x, z) or not free.call(x, z, 1.7): continue
		bush.append([x, z]); add.call("gorse_%d" % (bush.size() % 3), x, c.ground(x, z) - .15, z, .75 + r.randf() * .75)
	taken.clear()
	for i in 1500000:
		if many.heather >= c.about.heather: break
		var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3); var f: float = minf(c.d_fair(x, z), c.d_green(x, z))
		if f < c.about.rough - 2.5 or f > 60 or r.randf() < c.ss(13, 45, f) or c.d_bunker(x, z) < 1.6 or c.d_tee(x, z) < 3 or c.d_path(x, z) < 1.2 or c.d_sea(x, z) < 70 or c.d_house(x, z) < 1.5: continue
		if _ns(Vector2(x, z) * .041 + Vector2(21, 21)) * .62 + _ns(Vector2(x, z) * .19 + Vector2(4, 4)) * .38 < .515 + r.randf_range(-.02, .03) or not free.call(x, z, 1.05): continue
		many.heather += 1; sprig.call("heather", x, z, .75 + r.randf() * .6)
	taken.clear()
	var lips := 0
	for j in int((c.Z1 - c.Z0) / .45): # the beards of the bunkers, all the way round but where one would walk in from the short grass
		for i in int((c.X1 - c.X0) / .45):
			var x: float = c.X0 + (i + r.randf()) * .45; var z: float = c.Z0 + (j + r.randf()) * .45
			if c.field[(int((z - c.Z0) / c.CELL) * (c.NX + 1) + int((x - c.X0) / c.CELL)) * 4 + 2] > 3: continue
			var b: float = c.d_bunker(x, z)
			if b < .02 or b > 1.15 or r.randf() < b * .55 or c.d_fair(x, z) < 1.6 or c.d_green(x, z) < 1.8 or c.d_path(x, z) < .8: continue
			lips += 1; sprig.call("marram", x, z, .62 + r.randf() * .42)
	print("beards ", lips)
	for i in 900000:
		if many.marram >= c.about.marram: break
		var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3); var b: float = c.d_bunker(x, z); var s: float = c.d_sea(x, z)
		if b < 1.5 or (s < 45 or s > 130 or r.randf() < .985) and (c.d_fair(x, z) < 14 or r.randf() < .9985): continue
		if c.d_fair(x, z) < 1.2 or c.d_green(x, z) < 1.5 or c.d_path(x, z) < .8 or c.d_tee(x, z) < 1.5 or c.d_house(x, z) < 1 or not free.call(x, z, .62): continue
		many.marram += 1; sprig.call("marram", x, z, .85 + r.randf() * .45)
	print("gorse ", bush.size(), " heather ", many.heather, " dune grass ", many.marram)

## Where woods really stand (Course.about.wood), a dot to each 3 metres, or nothing.
func _real_woods() -> Image:
	if not c.about.has("wood"): return null
	var img := Image.create_empty(int((c.X1 - c.X0) / 3) + 1, int((c.Z1 - c.Z0) / 3) + 1, false, Image.FORMAT_RF)
	for rings: Array in c.about.wood:
		var all := rings.map(func(q: Array) -> PackedVector2Array: return PackedVector2Array(q.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))))
		var b := Rect2(all[0][0], Vector2.ZERO)
		for p: Vector2 in all[0]: b = b.expand(p)
		for j in range(maxi(int((b.position.y - c.Z0) / 3), 0), mini(int((b.end.y - c.Z0) / 3) + 1, img.get_height())):
			for i in range(maxi(int((b.position.x - c.X0) / 3), 0), mini(int((b.end.x - c.X0) / 3) + 1, img.get_width())):
				var p := Vector2(c.X0 + i * 3 + 1.5, c.Z0 + j * 3 + 1.5)
				if Geometry2D.is_point_in_polygon(p, all[0]) and not all.slice(1).any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q)): img.set_pixel(i, j, Color(1, 0, 0))
	return img

## Bluebells: carpets of them under the trees, never in the way of play.
func _bluebells(real: Image, r: RandomNumberGenerator, out: Dictionary) -> void:
	for k in 3: out["bluebell_%d" % k] = {m = [], c = [], s = []}
	var taken := {}; var n := 0
	for i in 900000:
		if n >= c.about.bluebells: break
		var x := r.randf_range(c.X0 + 3, c.X1 - 3); var z := r.randf_range(c.Z0 + 3, c.Z1 - 3)
		if real.get_pixel(int((x - c.X0) / 3), int((z - c.Z0) / 3)).r < .5 or _ns(Vector2(x, z) * .045 + Vector2(31, 31)) * .7 + _ns(Vector2(x, z) * .21) * .3 < .47: continue
		var at := Vector2i(floori(x / .95), floori(z / .95))
		if taken.has(at) or c.d_fair(x, z) < 9 or c.d_green(x, z) < 9 or c.d_path(x, z) < 1.0 or c.d_bunker(x, z) < 2 or c.d_tee(x, z) < 5 or c.d_lake(x, z) < 2 or c.d_house(x, z) < 2: continue
		taken[at] = true; n += 1
		out["bluebell_%d" % (r.randi() % 3)].s.append_array([snappedf(x, .01), snappedf(z, .01), snappedf(r.randf() * TAU, .01), snappedf(1.15 + r.randf() * .55, .01)])
	print("bluebells ", n)

## What grows where on the later courses. Mostly broad trees, with a few evergreens standing together.
func _kind(x: float, z: float, g: float, r: RandomNumberGenerator) -> int:
	var a := r.randf()
	if c.about.season == "spring": return 2 if a < .13 and c.d_fair(x, z) < 34 else 3 if a > .90 else 0
	if c.about.season == "tropic": return 4 if a < (.42 if g < .2 else .16) else 3
	if c.about.season == "south": return 4 if a < (.85 if c.d_lake(x, z) < 34 else .48) else 0 if g < .3 else 3
	if c.about.season == "desert": return 5 if a < .62 else 3
	if c.about.season == "coast": return 3 if a < (.85 if c.d_sea(x, z) < 100 else .42) else 0
	if c.about.season == "arctic": return 2
	if c.about.season == "downs": return 0 if a < .55 else 3
	if c.about.season == "mist": # tall pines in stands of their own, oaks between them, birches along the edges
		return 0 if g > .55 and a < .85 or a < .12 else 2 if a > .80 or c.d_fair(x, z) < 13 and a > .55 else 3
	if c.about.season == "savanna": return 9 if c.d_lake(x, z) < 48 and a < .75 else 8 if a < .60 else 3 # fever trees by the water, thorn trees, and bushwillows
	if c.about.season == "blossom": # black pines by the sea, and drifts of cherries along the holes with fresh green between them
		if a < c.ss(130, 45, c.d_sea(x, z)) * .8: return 7
		var drift := sin(x * .024 + z * .009 + 1) + sin(z * .031 - x * .006)
		return 6 if r.randf() < (.86 if drift > .15 else .20) * c.ss(75, 40, c.d_fair(x, z)) + .10 else 7 if r.randf() < .45 else 3
	if c.about.season == "mountain": return 2 if a < (.75 if sin(x * .021 + 2) + sin(z * .026 + x * .008) > .95 else .13) else 0 if g < -.2 and a < .8 else 1
	var mix: Array = c.about.mix # how much pine, spruce, birch and oak
	if c.d_lake(x, z) < 42 and r.randf() < .5: return 2
	if g > 1.35 - mix[1] * 2: return 1
	if mix[0] > 0 and g < -1.5 + mix[0] * 2: return 0
	return 2 if r.randf() < mix[2] / (mix[2] + mix[3]) else 3

## What its leaves are tinted with. Where they have turned, this is the colour of the leaf itself.
func _colour(kind: String, r: RandomNumberGenerator) -> Color:
	var a := r.randf(); var b := r.randf(); var d := r.randf()
	if c.about.season == "autumn" and kind in ["oak", "birch", "gorse"]:
		if kind == "gorse": return Color("8a5a2c").lerp(Color("a8792f"), a).srgb_to_linear() # bracken
		var all: Array = [Color("e0a21e"), Color("eebb35"), Color("d98a1c")] if kind == "birch" else [Color("d9601a"), Color("e07c1c"), Color("c2401b"), Color("a82c1c"), Color("dc9423")]
		return (all[int(a * all.size()) % all.size()] as Color).lerp(all[int(b * all.size()) % all.size()], d * .6).srgb_to_linear()
	if c.about.season == "winter" and kind in ["oak", "birch", "gorse"]: # bare twigs
		return (Color(.50, .50, .50) if kind != "gorse" else Color(.46, .38, .28)).lerp(Color(.40, .34, .30) if kind == "oak" else Color(.42, .30, .30), a) * (.85 + b * .3)
	if c.about.season == "spring" and kind == "gorse": # azaleas, a colour to each bank of them
		return ([Color("d8347c"), Color("e8609c"), Color("f2a3c0"), Color("f4eef0"), Color("c81f58"), Color("e2566a")][int(a * a * 6) % 6] as Color).lerp(Color("e8609c"), b * .3).srgb_to_linear()
	if c.about.season == "spring" and kind == "birch": return (Color("f6f2ec") if a < .7 else Color("f0bccb")).srgb_to_linear() # dogwood
	if kind == "cherry": return Color(1.0, .90 + a * .08, .93 + a * .05) * (.94 + b * .14) if d < .72 else Color(1.0, .74 + a * .10, .82 + a * .08) * (.92 + b * .12) # nearly white, and some of a deeper pink
	if kind == "acacia": return _hsl(.19 + a * .06, .16 + b * .14, .66 + d * .16)
	if kind == "fever": return _hsl(.20 + a * .05, .30 + b * .15, .72 + d * .14)
	if c.about.season == "mist" and kind == "gorse": return Color("f4f1e6").lerp(Color("d9dcc0"), a * a).srgb_to_linear() if d < .8 else _hsl(.26 + a * .06, .24 + b * .1, .56) # may blossom
	if c.about.season == "mist" and kind == "oak": return _hsl(.19 + a * .07, .26 + b * .16, .74 + d * .16) # young leaves
	if c.about.season == "arctic" and kind == "birch": return ([Color("d6a62c"), Color("e0b840"), Color("c98a2a"), Color("c9c052")][int(a * 4) % 4] as Color).srgb_to_linear()
	if c.about.season == "arctic" and kind == "gorse": return Color("7a4a2a").lerp(Color("8f3a26"), a).srgb_to_linear() # dwarf birch and bilberry
	if c.about.season == "savanna": return _hsl(.12 + a * .10, .22 + b * .18, .56 + d * .22)
	if kind == "kuro": return _hsl(.27 + a * .07, .12 + b * .12, .56 + d * .16)
	if c.about.season == "blossom" and kind == "gorse": return ([Color("c8235f"), Color("e05a90"), Color("f2ecee"), Color("d8407c")][int(a * 4) % 4] as Color).srgb_to_linear()
	if c.about.season == "blossom": return _hsl(.20 + a * .06, .30 + b * .2, .72 + d * .14)
	if c.about.season == "heath" and kind == "gorse": return Color("e8d02c").lerp(Color("cdb022"), a).srgb_to_linear()
	if c.about.season == "coast" and kind == "oak": return _hsl(.27 + a * .05, .16 + b * .12, .46 + d * .12)
	if c.about.season == "desert" and kind == "oak": return _hsl(.18 + a * .05, .22 + b * .14, .86 + d * .12) # palo verde and mesquite
	if c.about.season == "desert" and kind == "gorse": return _hsl(.15 + a * .08, .08 + b * .12, .62 + d * .16)
	if c.about.season == "mountain" and kind == "birch": return ([Color("d6b62c"), Color("e4cb48"), Color("cba62a"), Color("d9cd62")][int(a * 4) % 4] as Color).lerp(Color("e0c43c"), b * .5).srgb_to_linear() # aspens, all gold
	if c.about.season == "mountain" and kind == "gorse": return Color("9a7430").lerp(Color("8f5a2a"), a * a).srgb_to_linear()
	if c.about.season == "mountain": return _hsl(.26 + a * .10, .10 + b * .12, .58 + d * .16)
	if c.about.season == "tropic" and kind == "oak": return _hsl(.25 + a * .08, .24 + b * .2, .46 + d * .20)
	if c.about.season == "tropic" and kind == "gorse": return Color([Color("b8434a"), Color("c46a86"), Color("c9a24a")][int(a * 3) % 3]).srgb_to_linear() if d < .3 else _hsl(.27 + a * .06, .26 + b * .2, .44 + d * .16)
	if kind in ["palm", "fern"]: return _hsl(.20 + a * .07, .16 + b * .16, .50 + d * .12)
	if c.about.season in ["spring", "south"] and kind != "gorse": return _hsl(.22 + a * .07, .20 + b * .2, .74 + d * .12)
	return _hsl(.13 + a * .10, .12 + b * .2, .84 + d * .12)

func _hsl(h: float, s: float, l: float) -> Color: # linear values, as the first hole's trees have
	var q := l + s - l * s; var p := 2 * l - q
	var f := func(t: float) -> float:
		t = fposmod(t, 1)
		return p + (q - p) * 6 * t if t < 1.0 / 6 else q if t < .5 else p + (q - p) * (2.0 / 3 - t) * 6 if t < 2.0 / 3 else p
	return Color(f.call(h + 1.0 / 3), f.call(h), f.call(h - 1.0 / 3)).srgb_to_linear()

# ---------- the map ----------
func _map(bush: Array) -> void:
	var w: int = c.NX + 1
	var img := Image.create(c.NX, c.NZ, false, Image.FORMAT_RGB8)
	for j in c.NZ:
		for i in c.NX:
			var k: int = j * w + i
			var f: float = c.field[k * 4]
			var wild: Array = {"summer": ["5b6240", "66714a", "74834f"], "autumn": ["7a6236", "876c3c", "867f45"], "winter": ["8f9a98", "9ca6a2", "a3ada0"], "spring": ["4f6638", "5b7540", "6a8a48"], "south": ["5a6b3c", "667a45", "6d8b4a"], "links": ["8d8250", "9a8d58", "87904f"]}.get(c.about.season, Courses.LOOKS[c.about.season].get("map"))
			var col := Color(wild[0]).lerp(Color(wild[1]), .5 + .5 * sin(i * .13) * cos(j * .11))
			if f < 13: col = Color(wild[2])
			if c.field[k * 4 + 3] < .4: col = Color("c9b795")
			if f < 0: col = Color("93a865")
			if tees[k] < 0: col = Color("a9bd79")
			if c.field[k * 4 + 1] < 0: col = Color("bcd48e")
			if c.field[k * 4 + 2] < 0: col = Color("e6d3a3")
			var wet: bool = c.grid[k] < c.WATER or c.streams and c.d_stream(c.X0 + i * c.CELL, c.Z0 + j * c.CELL) < .5
			if wet: col = Color("4f7482")
			else: col = col * clampf(1 + (c.grid[k] - c.grid[mini(k + w + 1, w * c.NZ)]) * .22, .75, 1.25)
			img.set_pixel(i, j, Color(col, 1))
	for t: Dictionary in c.trees: _dot(img, t.x, t.z, 1.6 if t.k != 3 else 2.4, Color("e9b6c6") if t.k == 6 else Color("c9982c") if c.about.season == "mountain" and t.k == 2 else Color("3e4c31") if c.about.season in ["summer", "spring", "south", "links", "coast", "desert", "mountain", "tropic", "blossom", "savanna", "arctic", "downs", "mist"] or t.k < 2 else Color("4f4a45") if c.about.season == "winter" else [Color("a8461f"), Color("c4711f"), Color("8f2f1f")][int(absf(t.x * 7)) % 3])
	for b: Array in bush: _dot(img, b[0], b[1], .7, Color("c9588a") if c.about.season in ["spring", "blossom"] else Color("c9a227") if c.about.season == "heath" else Color("8a7f38") if c.about.season in ["summer", "south", "links", "coast", "desert", "mountain", "tropic", "savanna"] else Color("7a4a26") if c.about.season == "autumn" else Color("6d6862"))
	for j in c.NZ:
		for i in c.NX:
			if c.d_house(c.X0 + i * c.CELL, c.Z0 + j * c.CELL) < 0: img.set_pixel(i, j, Color("8c5a47"))
	img.save_png(c.file("textures/map", "png"))

func _dot(img: Image, x: float, z: float, r: float, col: Color) -> void:
	var u: float = (x - c.X0) / c.CELL; var v: float = (z - c.Z0) / c.CELL
	for j in range(maxi(0, int(v - r)), mini(c.NZ - 1, int(v + r) + 1) + 1):
		for i in range(maxi(0, int(u - r)), mini(c.NX - 1, int(u + r) + 1) + 1):
			if Vector2(i + .5 - u, j + .5 - v).length() < r: img.set_pixel(i, j, col)

# ---------- anything that would spoil a hole ----------
func _hits(p: PackedVector2Array) -> Dictionary: # what a path runs over that it should not, and how much of it
	var hit := {}
	for q in p:
		var over: bool = c.links.any(func(l: Dictionary) -> bool: return Geometry2D.get_closest_point_to_segment(q, l.a, l.b).distance_to(q) < l.half + .5)
		for e: Array in [["water", c.is_wet(q.x, q.y) and not over], ["fairway", c.d_fair(q.x, q.y) < 1], ["green", c.d_green(q.x, q.y) < 2], ["bunker", c.d_bunker(q.x, q.y) < 1], ["tee", c.d_tee(q.x, q.y) < 1.5], ["edge", c.is_out(q.x, q.y)]]:
			if e[1]: hit[e[0]] = hit.get(e[0], 0) + 1
	return hit

## Prints the best sides for the paths, so that they run over as little as possible: tools/bake.tscn -- <which course> sides
func _sides() -> void:
	var cost := {}
	for i in 18:
		for a: int in [-1, 1]:
			for b: int in [-1, 1]:
				var p := _path(i, a, b); var hit := _hits(p); var sum := 0.0
				for k: String in hit: sum += hit[k] + 20
				for k in p.size() - 1: sum += p[k].distance_to(p[k + 1]) * .02
				cost[[i, a, b]] = sum
	var best := []; var least := INF
	for first: int in [-1, 1]:
		var at := {first: [0.0, [first]]}
		for i in 18:
			var on := {}
			for a: int in at:
				for b: int in [-1, 1]:
					var sum: float = at[a][0] + cost[[i, a, b]]
					if not on.has(b) or sum < on[b][0]: on[b] = [sum, at[a][1] + [b]]
			at = on
		if at[first][0] < least: least = at[first][0]; best = at[first][1].slice(0, 18)
	print("SIDES ", best, " ", least)
	for i in 18: print(i + 1, " ", _hits(_path(i, best[i], best[(i + 1) % 18])))
func _report() -> void:
	var par := 0; var yd := 0; var bad := 0
	for h: Dictionary in c.holes:
		var i: int = h.n - 1
		par += h.par; yd += c.yards(i)
		var notes := []
		for s in range(0, int(h.length), 4): # water or another hole's ground on the line of play
			var q: Array = c.along(h, s)
			if s > 60 and not c.mats and c.is_wet(q[0], q[1]) and h.par != 3: notes.append("water at %d m" % s)
			for o: Dictionary in c.holes:
				if not c.mats and o.n != h.n and c.line_at(o, q[0], q[1])[0] < 48: notes.append("%.0f m from hole %d at %d m" % [c.line_at(o, q[0], q[1])[0], o.n, s])
		for a in 24:
			var x: float = h.gx + cos(a * TAU / 24) * (h.r + 1); var z: float = h.gz + sin(a * TAU / 24) * (h.r + 1)
			if c.is_wet(x, z): notes.append("wet green edge")
			if c.d_bunker(h.gx + cos(a * TAU / 24) * h.r * .85, h.gz + sin(a * TAU / 24) * h.r * .85) < 0: notes.append("bunker in green")
		if c.d_bunker(h.pin.x, h.pin.y) < 1: notes.append("pin by sand")
		var hi := 0.0
		for s in range(70, int(h.length), 5):
			var q: Array = c.along(h, s); hi = maxf(hi, c.slope(q[0], q[1]).length())
		print("%2d  par %d  %d yd  tee %.1f green %.1f  steepest %.0f%%  pin slope %.1f%%  %s" % [h.n, h.par, c.yards(i), h.ty, h.gy, hi * 100, c.slope(h.pin.x, h.pin.y).length() * 100, ", ".join(notes)])
		if notes: bad += 1
	for i in mini(18, c.paths.size()) if not c.drawn else 0:
		var hit := _hits(c.paths[i])
		if hit: print("path ", i + 1, " crosses ", hit.keys()); bad += 1
	var jump := 0.0
	for j in range(1, c.NZ - 1): # any step in the ground that should not be there
		for i in range(1, c.NX - 1):
			var k: int = j * (c.NX + 1) + i
			jump = maxf(jump, absf(c.grid[k + 1] - 2 * c.grid[k] + c.grid[k - 1]))
	print("sharpest crease ", snappedf(jump, .01), " m")
	print("par ", par, ", ", yd, " yd, things to look at: ", bad, ", ", Time.get_ticks_msec() - t0, " ms")
