extends Node
## Your own shadow: at the ball, through a swing and walking, looking down at it with the sun behind you.
## godot tests/shadow.tscn -- <folder> <name> [old]
const WHO := {"man": {sex = 0, hat = 1, top = 5, glove = 2}, "woman": {sex = 1, face = 12, hair = 11, hat = 0, top = 8}, "lefty": {sex = 0, lefty = 1, hat = 4}, "heavy": {sex = 0, height = 46, weight = 20, hat = 8}}
var g: Node3D
var a := OS.get_cmdline_user_args()
func t(n: int) -> void:
	for i in n: g.pause(false); g.tick(1.0 / 60)
func snap(n: String) -> void:
	g.hud.visible = false; RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], a[1], n], .93); RenderingServer.render_loop_enabled = false
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; Sfx.muted = true
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g._menu("range"); g.set_wind(Vector2.ZERO)
	for i in 6: await get_tree().process_frame
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(900, 700); g._scale(); g.quality = 1; g._options()
	var l := Look.new(); l.v.merge(WHO[a[1]], true); g.outfit = l; g.me.wear(l); g.held.wear(l)
	g._timers.clear(); g.phase = "aim"; g.setup(); g.club = Ball.IRON_7; g.sw.way = -1.0 if l.lefty() else 1.0; t(60); g.press(); t(110)
	var sun: Vector3 = -g.world.sun.basis.z; var off := Vector3(sun.x, 0, sun.z).normalized()
	var R := off * (-1 if l.lefty() else 1); var F := Vector3(R.z, 0, -R.x) # the sun is behind you, on open grass
	var org := Vector3(g.ball.x, 0, g.ball.z) + Vector3(sin(g.aim), 0, -cos(g.aim)) * 22; org.y = Course.ground(org.x, org.z)
	var eye := org - off * (.72 if g.club < 13 else .4) + Vector3(0, 1.62 * l.tall(), 0)
	var c := Camera3D.new(); add_child(c); c.fov = 74; c.near = .03; c.position = eye; c.look_at(org + off * 1.0, off); c.current = true
	for q: float in [0.0, 1.2, 2.6, -1.2, -2.4]:
		g.sw.a = q; g.sw.hand = q; g.me.pose(g.club, g.sw, org, eye, F, R); await snap("sw%d" % roundi(q * 10))
	g.sw.a = 0; g.sw.hand = 0; g.me.pose(Ball.PUTTER, g.sw, org, org - off * .3 + Vector3(0, 1.6 * l.tall(), 0), F, R); await snap("putt")
	var yaw := atan2(off.x, -off.z)
	for i in 12: g.me.stand(org.x + i * .05 * off.x, org.z + i * .05 * off.z, yaw, 0.0, i * .02)
	c.position = org + off * .55 + Vector3(0, 1.66 * l.tall(), 0); c.look_at(org + off * 2.4, Vector3.UP); await snap("walk")
	for q: Array in [["crouch", -.6], ["jump", .5]]:
		g.me.stand(org.x + .55 * off.x, org.z + .55 * off.z, yaw, q[1]); await snap(q[0])
	get_tree().quit()
