extends Node
## Pictures of your own arms and hands: on the club, on the scorecard, on the rangefinder and on the wheel, in several kinds of clothes. godot tests/mine.tscn -- <folder>
const WORN := {polo = {}, hoodie = {top = 5, top_c = 11, glove = 2, glove_c = 3, skin = 5}, bare = {top = 6, sex = 1, face = 12, glove = 0, skin = 7}, frog = {costume = 3, lefty = 1}, big = {weight = 20, height = 46, top = 4, glove = 0}, small = {sex = 1, face = 14, height = 0, weight = 0, top = 7}}
var g: Node3D
var a := OS.get_cmdline_user_args()
func snap(n: String) -> void:
	g.hud.visible = false; RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n]); RenderingServer.render_loop_enabled = false
func t(n: int) -> void:
	for i in n: g.pause(false); g.tick(1.0 / 60)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(800, 500); g._scale(); g.quality = 1; g._options()
	for n: String in WORN:
		if a.size() > 1 and not n in a[1].split(","): continue
		var l := Look.new(); l.v.merge(WORN[n], true); g.outfit = l; g.me.wear(l); g.held.wear(l); g.sw.way = -1.0 if l.lefty() else 1.0
		g._timers.clear(); g.strokes = 0; g.phase = "aim"; g.setup(); t(30)
		g.show_card(true); t(40); await snap(n + "_card"); g.show_card(false); t(30)
		g.scope(true); t(9); await snap(n + "_scope"); g.scope(false); t(30)
		g.press(); t(90)
		for q: float in [0.0, 1.0, 2.2]:
			g.sw.a = q; g.sw.hand = q
			var f := Vector3(sin(g.aim), 0, -cos(g.aim)); var r: Vector3 = Vector3(cos(g.aim), 0, sin(g.aim))
			g.me.pose(g.club, g.sw, Vector3(g.ball.x, Course.ground(g.ball.x, g.ball.z), g.ball.z), g.cam.global_position, f, r, 1.0)
			await snap("%s_%d" % [n, q * 10])
		g.phase = "drive"; g.me.sit(g.buggy, true)
		g.cam.global_transform = g.buggy.global_transform * Transform3D(Basis.from_euler(Vector3(-.45, 0, 0)), Vector3(-.27, 1.55, .55)); await snap(n + "_wheel")
	get_tree().quit()