extends Node
## Your own view on the range, through the real controls: the step up to the ball, the address, and a swing.
## godot tests/own.tscn -- <folder> <who,who...> [width x height] [step+address+swing]
const WHO := {"man": {sex = 0, glove = 2, glove_c = 3, skin = 5}, "woman": {sex = 1, face = 12, glove = 2, glove_c = 1, skin = 5}, "lefty": {sex = 0, lefty = 1, glove = 1}, "bare": {sex = 0, glove = 0, skin = 2}, "one": {sex = 0, glove = 1, skin = 2}, "long": {sex = 0, top = 5, glove = 2, glove_c = 3}, "sleeveless": {sex = 1, top = 6, glove = 1}, "frog": {sex = 0, costume = 3},
	"big": {sex = 0, height = 46, weight = 20, glove = 2, glove_c = 1}, "watch": {sex = 0, wrist = 1, glove = 1, skin = 2}, "bands": {sex = 1, face = 12, wrist = 2, glove = 1, top = 6}, "beads": {sex = 0, wrist = 3, glove = 0, top = 1, lefty = 1},
	"small": {sex = 1, height = 0, weight = 0, glove = 1, lefty = 1}}
var g: Node3D
var a := OS.get_cmdline_user_args()
var who := ""
func snap(n: String) -> void:
	g.hud.visible = false; RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], who, n], .93); RenderingServer.render_loop_enabled = false
func t(n: int) -> void:
	for i in n: g.pause(false); g.tick(1.0 / 60)
func fresh(club: int, pitch := -.10) -> void:
	g._timers.clear(); g.phase = "aim"; g.setup(); g.club = club; g.pitch = pitch; g.sw.way = -1.0 if g.outfit.lefty() else 1.0; t(60)
func near() -> void: # a close look at the hands
	var c := Camera3D.new(); add_child(c); c.near = .02; c.fov = 22; c.position = g.cam.global_position; c.look_at((g.me.hands[0].global_position + g.me.hands[1].global_position) / 2 - Vector3(0, .02, 0)); c.current = true; await snap("near"); c.free(); g.cam.current = true
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; Sfx.muted = true
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g._menu("range"); g.set_wind(Vector2.ZERO)
	for i in 6: await get_tree().process_frame
	var size := a[2].split("x") if a.size() > 2 else PackedStringArray(["960", "600"])
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(int(size[0]), int(size[1])); g._scale(); g.quality = 1; g._options()
	var what: PackedStringArray = a[3].split("+") if a.size() > 3 else PackedStringArray(["step", "address", "swing"])
	for n: String in a[1].split(","):
		who = n; var l := Look.new(); l.v.merge(WHO[n], true); g.outfit = l; g.me.wear(l); g.held.wear(l)
		if "step" in what:
			fresh(Ball.IRON_7); g.press()
			for k in 8: t(3); await snap("step%d" % k)
		if "address" in what:
			for c: Array in [["iron", Ball.IRON_7], ["driver", 0], ["wedge", 11], ["putter", 13]]:
				fresh(c[1]); g.press(); t(110); await snap("at_" + c[0])
				if c[0] == "iron": await near()
		if "swing" in what:
			fresh(Ball.IRON_7); g.press(); t(110)
			for q: float in [.6, 1.4, 2.4, 3.1, -.7, -1.6, -2.4]:
				g.sw.a = q; g.sw.hand = q; var f := Vector3(sin(g.aim), 0, -cos(g.aim)); var r := Vector3(cos(g.aim), 0, sin(g.aim))
				g.me.pose(g.club, g.sw, Vector3(g.ball.x, Course.ground(g.ball.x, g.ball.z), g.ball.z), g.cam.global_position, f, r)
				await snap("sw%d" % roundi(q * 10))
	get_tree().quit()
