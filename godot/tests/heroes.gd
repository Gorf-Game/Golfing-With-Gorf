extends Node3D
## Pictures of the new golfers playing the swing of the game.
## godot tests/heroes.tscn -- <folder> <course> <hole> <how far up the hole> [names of shots]
const MAN := {sex = 0, height = 28, lefty = 0}
const WOMAN := {sex = 1, height = 14, lefty = 0}
const SWING := {address = 0.0, away = .7, half = 1.5, top = 3.0, down = 1.0, through = -.9, on = -1.7, finish = -2.6}
var a := OS.get_cmdline_user_args()
var w: World
var cam := Camera3D.new()
var at: Vector2
var f: Vector2
var things: Array[Other] = []

func one(l: Dictionary, how: int, side: float, arm := 0.0, club := 6, along := 0.0, turn := 0.0) -> Other:
	var o := Other.new(0, ""); o.body.free(); o.body = Hero.new(); add_child(o); things.append(o)
	var look := Look.new(); look.v.merge(l, true); o.dress(look.pack())
	var r := Vector2(-f.y, f.x); var p := at - r * side + f * along; var yaw := atan2(f.x, -f.y) - turn
	var way := -1.0 if look.lefty() else 1.0
	var aim := yaw - PI / 2 * way; var R := Vector2(cos(aim), sin(aim)) * way
	var b := p + R * .85 if how == 1 else p + Vector2(40, 40)
	var v := [p.x, 0, p.y, yaw, 0.0, b.x, Course.ground(b.x, b.y) + Ball.RADIUS, b.y, p.x + 300, 0, p.y + 300, 0, 0, arm, arm, 1, aim, 0, b.x, b.y].map(func(x: Variant) -> float: return float(x))
	o.news = {q = "", h = how, c = club, hand = false}
	o.hear({q = "", h = how, c = club, hand = false, v = v})
	for i in 3: o.tick(1.0 / 60, cam, false)
	o.set_process(false); o._mark.visible = false; o._tag.visible = false; o.buggy.visible = false; o.ball.visible = how == 1 and arm >= 0
	return o

func look(back: float, up: float, to: float, fov: float, turn := 0.0) -> void:
	var p := at + f.rotated(turn) * back; var g := Course.ground(at.x, at.y)
	cam.fov = fov; cam.position = Vector3(p.x, maxf(g + up, Course.ground(p.x, p.y) + .15), p.y); cam.look_at(Vector3(at.x, g + to, at.y)); w.follow(cam, Vector3(at.x, 0, at.y), 0)

func wanted(name: String) -> bool:
	return a.size() < 5 or name in a[4].split(",")

func snap(name: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], name]); print("SNAP ", name)
	for t in things: t.queue_free()
	things.clear()

func _ready() -> void:
	Course.use(int(a[1]))
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1600, 900)
	w = World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	cam.near = .06; cam.far = 9000 if Course.relief else 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	var h: Dictionary = Course.holes[int(a[2])]; var tee := Vector2(h.tx, h.tz)
	at = tee + Vector2(h.dx, h.dz) * float(a[3])
	var sun := Vector2(w.sun_dir.x, w.sun_dir.z).normalized(); var up_hole := -Vector2(h.dx, h.dz).normalized()
	f = up_hole.rotated(clampf(up_hole.angle_to(sun), -.7, .7))
	await RenderingServer.frame_post_draw
	for n: String in SWING:
		if wanted(n):
			one(MAN, 1, 1.0, SWING[n]); one(WOMAN, 1, -1.0, SWING[n]); look(5.6, 1.35, 1.0, 34); await snap(n)
	if wanted("walk"):
		one(MAN, 0, .8); one(WOMAN, 0, -.8); look(5.2, 1.3, 1.0, 34); await snap("walk")
	for who: String in ["man", "woman"]:
		if wanted("stroll_" + who): # standing, two steps of a walk, two of a run, and a left-hander
			for q: Array in [[0.0, 0.0], [3.0, .8], [3.0, 2.4], [7.0, .8], [7.0, 2.4], [3.0, .8, 1]]:
				var o := one((MAN if who == "man" else WOMAN).merged({hat = 1, lefty = q.size() - 2}, true), 0, (things.size() - 2.5) * 1.2, 0.0, 6, 0.0, .9)
				for i in 40: o.v[Other.X] += f.x * q[0] / 60; o.v[Other.Z] += f.y * q[0] / 60; o._pose(1.0 / 60)
				o.gait.led = true; o.gait.phase = q[1] / TAU; o.v[Other.X] -= f.x * q[0] * 40 / 60; o.v[Other.Z] -= f.y * q[0] * 40 / 60; o.gait._was = Vector3(o.v[Other.X] - f.x * q[0] / 60, 0, o.v[Other.Z] - f.y * q[0] / 60); o._pose(1.0 / 60)
			look(8.0, 1.2, .95, 24); await snap("stroll_" + who)
	if wanted("lefty"):
		one(MAN.merged({lefty = 1}, true), 1, 1.0, 0.0); one(WOMAN.merged({lefty = 1}, true), 1, -1.0, 2.2); look(5.6, 1.35, 1.0, 34); await snap("lefty")
	if wanted("putt"):
		one(MAN, 1, 1.0, 0.0, Ball.PUTTER); one(WOMAN, 1, -1.0, 0.0, 0); look(5.6, 1.35, 1.0, 34); await snap("putt")
	if a.size() > 4 and wanted("stroke"): # a putt: back, at the ball, through, and well through
		for i in 4: one(MAN, 1, (i - 1.5) * 1.5, [.5, 0.0, -.35, -.6][i], Ball.PUTTER)
		look(6.4, 1.35, .95, 32); await snap("stroke")
	if a.size() > 4 and wanted("bend"): # how straight each arm is, 180 for straight, and how far each hand is from where it should be
		for q: Array in [["man", MAN, 6], ["woman", WOMAN, 6], ["man putting", MAN, Ball.PUTTER], ["man driving", MAN, 0]]:
			var o := one(q[1], 1, 0.0, 0.0, q[2])
			for arm: float in ([0.0, .3, .6, -.15, -.3, -.45, -.6, -.8] if q[2] == Ball.PUTTER else [0.0, .4, .8, 1.5, 2.2, 3.0, -.3, -.6, -.9, -1.7, -2.6]):
				o.v[Other.A] = arm; o.v[Other.HAND] = arm; o._pose(1.0 / 60); var b := o.body as Hero; var say := "%s %+.1f " % [q[0], arm]
				for sd: String in ["l", "r"]:
					var j: Vector3 = b._pos["lowerarm_" + sd]
					say += " %s elbow %3d wrist %3d arm to club %3d short %2d mm" % [sd, rad_to_deg((b._pos["upperarm_" + sd] - j).angle_to(b._pos["hand_" + sd] - j)), rad_to_deg((b._pos["hand_" + sd] - j).angle_to(b._rot["hand_" + sd] * Vector3(1 if sd == "l" else -1, 0, 0))), rad_to_deg((b._pos["hand_" + sd] - j).angle_to(-b.hands[0].basis.y)), b.missed[0 if sd == "l" else 1] * 1000]
				for i in 2: # the lowest points of the shoes, against the ground under them
					var sd := Hero.SIDE[i]; var best := INF; var worst := -INF
					var foot: Transform3D = Transform3D(b._rot["foot_" + sd].scaled(Vector3.ONE * b._k), b._pos["foot_" + sd])
					for z: Vector2 in [Vector2(0, -.06), Vector2(0, .15), Vector2(.03, .05), Vector2(-.03, .05)]:
						var under: Vector3 = foot * (Vector3(z.x, b._sole, z.y) + Vector3(b._at["foot_" + sd].x, 0, 0) - b._at["foot_" + sd] + Vector3(0, 0, b._at["foot_" + sd].z)); var gap: float = under.y - Course.ground(under.x, under.z); best = minf(best, gap); worst = maxf(worst, gap)
					say += " | %s sole %3d to %3d" % [sd, best * 1000, worst * 1000]
				print("SNAP ", say, " | lean %.2f %.2f" % [Course.slope(at.x, at.y).x, Course.slope(at.x, at.y).y])
			var most := [0.0, 0.0, 0.0, 0.0]; var was: Array = []; var b := o.body as Hero # the most each hand turns on the club in a fiftieth of the swing, and the most its wrist bends
			for k in (81 if q[2] == Ball.PUTTER else 281):
				var arm := (.8 if q[2] == Ball.PUTTER else 3.0) - k * .02; o.v[Other.A] = arm; o.v[Other.HAND] = arm; o._pose(1.0 / 60); var now: Array = []
				for i in 2:
					var sd := Hero.SIDE[i]; now.append(b.hands[i].basis.orthonormalized().transposed() * b._rot["hand_" + sd])
					if was: most[i] = maxf(most[i], rad_to_deg((was[i].transposed() * now[i]).get_rotation_quaternion().get_angle()))
					most[i + 2] = maxf(most[i + 2], rad_to_deg((b._pos["hand_" + sd] - b._pos["lowerarm_" + sd]).angle_to(b._rot["hand_" + sd] * Vector3(1 if i == 0 else -1, 0, 0))))
				was = now
			print("SNAP WHOLE %s hands turn by at most %.1f %.1f a step, wrists bend at most %d %d" % ([q[0]] + most))
			things.clear(); o.queue_free()
	const SETS := {"tops": ["top", [0, 2, 3, 4, 5, 6, 8], {}], "bottoms": ["legs", [0, 1, 2, 3, 4], {top = 1}], "silly": ["hat", [7, 8, 9, 10], {}], "costumes": ["costume", [1, 2, 3], {}], "heavy": ["top", [0, 3, 5], {weight = 20}], "heads": ["hair", [5, 8, 9, 10, 11], {hat = 1}]}
	for set_: String in SETS:
		for who: Dictionary in [MAN, WOMAN]:
			var n := "wear_%s_%s" % [set_, "woman" if who.sex else "man"]
			if a.size() < 5 or not n in a[4].split(","): continue
			for arm: float in [0.0, 3.0, -.9, -2.6]:
				var list: Array = SETS[set_][1]
				for i in list.size(): one(who.merged({hair = 9 if who.sex else 3, face = 12 if who.sex else 0, legs_c = 4, top_c = 5 + i, hat_c = 11}, true).merged(SETS[set_][2], true).merged({SETS[set_][0]: list[i]}, true), 1, (i - (list.size() - 1) / 2.0) * 1.5, arm)
				look(9.0, 1.4, .95, 15 + list.size() * 2.6); await snap("%s_%d" % [n, arm * 10])
	for who: String in ["man", "woman"]:
		if wanted("feet_" + who):
			for q: Array in [["address", 0.0], ["top", 3.0], ["finish", -2.6]]:
				var o := one(MAN if who == "man" else WOMAN, 1, 0.0, q[1]); things.clear(); cam.fov = 16
				var c := Vector3(at.x, Course.ground(at.x, at.y) + .14, at.y); cam.position = c + Vector3(f.x, .12, f.y) * 3.8; cam.look_at(c); await snap("feet_%s_%s" % [who, q[0]]); o.queue_free()
	for who: String in ["man", "woman"]:
		if wanted("arms_" + who):
			for q: Array in [["address", 0.0], ["away", .8], ["top", 3.0], ["through", -.9]]:
				var o := one(MAN if who == "man" else WOMAN, 1, 0.0, q[1]); things.clear(); cam.fov = 24
				var c := Vector3(at.x, Course.ground(at.x, at.y) + (1.1 if who == "man" else 1.0), at.y); var F := Vector3(f.x, 0, f.y); var S := Vector3(-f.y, 0, f.x)
				for z: Array in [["front", F], ["side", S]]:
					cam.position = c + z[1] * 3.6; cam.look_at(c); await snap("arms_%s_%s_%s" % [who, q[0], z[0]])
				o.queue_free()
	for who: String in ["man", "woman"]:
		if wanted("hands_" + who):
			var o := one(MAN if who == "man" else WOMAN, 1, 0.0); var c: Vector3 = (o.body.hands[0].global_position + o.body.hands[1].global_position) / 2
			var F := Vector3(f.x, 0, f.y); var S := Vector3(f.y, 0, -f.x)
			things.clear(); cam.fov = 11
			for q: Array in [["front", F + Vector3.UP * .1], ["target", S + F * .3], ["behind", -S + F * .3], ["above", F * .5 + Vector3.UP * .9]]:
				cam.position = c + q[1].normalized() * 1.6; cam.look_at(c); await snap("hands_%s_%s" % [who, q[0]])
			o.queue_free()
	for n: String in ["man", "woman", "lefty"]: # the hands on the club as in a photograph from the front, and through the swing
		if a.size() < 5 or not "photo_" + n in a[4].split(","): continue
		for arm: float in [0.0, .8, 1.5, 3.0, -.9, -2.6]:
			var o := one((WOMAN if n == "woman" else MAN).merged({lefty = 1 if n == "lefty" else 0, legs_c = 3, top_c = 3}, true), 1, 0.0, arm); things.clear()
			var c: Vector3 = (o.body.hands[0].global_position + o.body.hands[1].global_position) / 2; var F := Vector3(f.x, 0, f.y); var S := Vector3(f.y, 0, -f.x) * (-1 if n == "lefty" else 1)
			for q: Array in [["front", F + Vector3.UP * .05, 15], ["close", F + Vector3.UP * .05, 8], ["target", S + F * .15, 8], ["trail", -S + F * .15, 8], ["top", F * .6 + Vector3.UP, 8]]:
				if arm != 0.0 and q[0] != "front": continue
				cam.fov = q[2]; cam.position = c + q[1].normalized() * 2.4; cam.look_at(c - Vector3(0, .04 if q[2] > 10 else 0.0, 0)); await snap("photo_%s_%d_%s" % [n, arm * 10, q[0]])
			o.queue_free()
	if a.size() > 4 and wanted("film"): # a whole swing, 30 pictures a second
		var os: Array[Other] = [one(MAN, 1, 1.0), one(WOMAN, 1, -1.0)]; things.clear(); look(5.8, 1.4, 1.12, 34, -.25); DirAccess.make_dir_absolute(a[0] + "/film")
		for i in 110:
			var t := i / 30.0
			var arm := 3.0 * smoothstep(.4, 1.5, t) if t < 1.62 else lerpf(3.0, -2.6, clampf(1 - pow(1 - clampf((t - 1.62) / .62, 0, 1), 2.2), 0, 1) * smoothstep(0, .12, t - 1.62))
			for o in os:
				o.v[Other.A] = arm; o.v[Other.HAND] = arm; var gone := maxf(0, t - 1.82)
				var am: float = o.v[Other.AIM]; var to := Vector3(sin(am) * 58, 17, -cos(am) * 58) * gone - Vector3(0, 4.9, 0) * gone * gone
				o.v[Other.BX] = o.v[Other.OX] + to.x; o.v[Other.BZ] = o.v[Other.OZ] + to.z; o.v[Other.BY] = Course.ground(o.v[Other.OX], o.v[Other.OZ]) + Ball.RADIUS + to.y
				o.ball.position = Vector3(o.v[Other.BX], o.v[Other.BY], o.v[Other.BZ]); o._pose(1.0 / 30)
			for k in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/film/%03d.jpg" % [a[0], i], .95)
		print("SNAP film")
	get_tree().quit()