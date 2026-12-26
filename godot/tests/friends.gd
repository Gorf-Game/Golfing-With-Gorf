extends Node
## Pictures of a group, with three made-up friends. godot tests/friends.tscn -- <folder>
var a := OS.get_cmdline_user_args()
var g: Node3D
var n: Net
var ids: Array[String] = []
func snap(name: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + name + ".png"); print(name)
func friend(i: int, how: int, x: float, z: float, yaw: float, club: int, arm := 0.0, cx := 0.0, cz := 0.0, more := {}) -> Dictionary:
	var b := Vector2(x, z) if how == 1 else Vector2(x + 2, z - 9)
	var v := [x, 0, z, yaw, -.05, b.x, Course.ground(b.x, b.y) + Ball.RADIUS, b.y, cx, Course.ground(cx, cz), cz, yaw, .2, arm, arm, 1, yaw, 0, b.x, b.y]
	var p := {"r": 1.0, "h": float(how), "c": float(club), "s": 1.0, "d": 0.0, "hl": 0.0, "t": 0.0, "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(q: Variant) -> float: return float(q))}
	p.merge(more, true); return p
func run(list: Array, secs := .6) -> void:
	for k in int(secs * 60):
		for i in list.size(): if k % 4 == 0:
			var p: Dictionary = list[i].duplicate(true); if p.h == 2.0: p.v[Other.X] += sin(p.v[Other.YAW]) * k * .06; p.v[Other.Z] -= cos(p.v[Other.YAW]) * k * .06
			n.known[ids[i]].pres.p = p
		g.party._process(1.0 / 60); g.tick(1.0 / 60)
func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole()
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660); g._scale(); g.quality = 1; g._options()
	for i in 5: g.tick(1.0 / 60)
	await snap("title")
	n = Net.new(); n.me = Net.new_id(); n.up = true; g.party.net = n; g.party.name_ = "George"; g.party.code = "KTRW"
	for q: String in ["Sam", "Priya", "Lee"]:
		var id := Net.new_id(); ids.append(id); n.known[id] = {pres = {"n": q, "l": [null, [1.0, 5.0, 0.0, 6.0, 0.0, 0.0, 0.0, 3.0, 11.0, 0.0, 4.0, 11.0, 0.0, 3.0, 2.0, 0.0, 2.0, 0.0, 1.0, 0.0, 3.0], null][ids.size() - 1]}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, w = 7, pl = [n.me]}); g.party._sync(); await snap("lobby")
	g.party.play(); for i in 60: g.tick(1.0 / 60)
	var h: Dictionary = g.here(); var bx: float = g.ball.x; var bz: float = g.ball.z
	var look := func(x: float, z: float, tx: float, tz: float) -> void: g.phase = "roam"; g.P = Vector3(x, Course.ground(x, z) + 1.66, z); g.yaw = atan2(tx - x, -(tz - z)); g.tilt = -.12
	var list := [friend(0, 1, bx + 1.5, bz, g.aim, 0, .02, bx - 12, bz + 9), friend(1, 2, bx - 3, bz - 1.5, 1.2, 6, 0, bx - 9, bz - 3), friend(2, 3, bx - 4, bz + 5, 2.2, 6, 0, bx - 4, bz + 5)]
	look.call(bx - 2.2, bz - 7, bx + .8, bz); run(list); await snap("group")
	for q: Array in [["swing1", 1.5], ["swing2", 3.0], ["swing3", -2.4]]:
		list[0] = friend(0, 1, bx + 1.5, bz, g.aim, 6, q[1], bx - 12, bz + 9); look.call(bx + 3.6, bz - .9, bx + .8, bz); run(list); await snap(q[0])
	list[0].o = [4.0, 3.0, 6.0]; list[1].o = [5.0, 3.0, 4.0]; list[2].o = [4.0, 4.0, 5.0]; g.scores.assign([4, 2, 5]); g.hole = 3; for p: Dictionary in list: p.hl = 3.0
	run(list); g.show_card(true); run(list, 1); await snap("groupcard")
	get_tree().quit()
