extends Node3D
## Pictures of the two test golfers on a course, next to the golfers in the game.
## godot tests/style.tscn -- <folder> <folder of posed .glb files> <course> <hole> <how far up the hole> [names of shots]
var a := OS.get_cmdline_user_args()
var w: World
var cam := Camera3D.new()
var at: Vector2 ## the middle of the picture
var f: Vector2 ## the way the golfers look
var things: Array[Node] = []
## What each colour of cloth becomes under the sun of the courses: a little softer than on the drawing board.
const PAINT := {"main": .92, "second": .92, "trim": .90, "legs": .92, "legs2": .92, "shoe": .90, "shoe2": .92, "sole": .88, "glove": .88, "glove2": .92, "hair": .95, "brow": .8, "belt": .95, "gold": .95}
const MAN := {sex = 0, face = 0, hair = 3, hair_c = 7, beard = 4, hat = 0, top = 0, top_c = 10, top_2 = 0, legs = 0, legs_c = 4, skin = 2, shoes = 1, shoes_c = 0, shoes_2 = 10, height = 28}
const WOMAN := {sex = 1, face = 12, hair = 8, hair_c = 4, hat = 3, hat_c = 13, hat_2 = 0, top = 7, top_c = 5, top_2 = 0, legs = 4, legs_c = 14, skin = 2, shoes = 1, shoes_c = 0, shoes_2 = 13, height = 22}

func soft(m: BaseMaterial3D) -> StandardMaterial3D:
	var o := StandardMaterial3D.new()
	var n := m.resource_name.get_slice(".", 0)
	o.cull_mode = BaseMaterial3D.CULL_DISABLED if n in ["hair"] else BaseMaterial3D.CULL_BACK
	o.albedo_color = m.albedo_color; o.albedo_texture = m.albedo_texture
	o.metallic = 0.0; o.metallic_specular = .28; o.roughness = .92
	o.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if n in PAINT:
		var c := m.albedo_color; var g := c.get_luminance()
		o.albedo_color = Color(c.r, c.g, c.b).lerp(Color(g, g, g), .20).lerp(Color(.62, .60, .52), .07) * float(PAINT[n]); o.albedo_color.a = 1
	if n == "skin": o.albedo_color = Color(1.10, 1.16, 1.34); o.roughness = .78; o.rim_enabled = true; o.rim = .12; o.rim_tint = .5
	if n == "eyes": o.roughness = .12; o.metallic_specular = .5
	if n == "hair": o.roughness = .62; o.rim_enabled = true; o.rim = .2; o.rim_tint = .8
	if n == "gold": o.metallic = .7; o.roughness = .35
	return o

func new_one(who: String, pose: String, side: float, along := 0.0, turn := 0.0, club := 6) -> Node3D:
	var d := GLTFDocument.new(); var st := GLTFState.new()
	var err := d.append_from_file("%s/%s_%s.glb" % [a[1], who, pose], st); assert(err == OK)
	var o: Node3D = d.generate_scene(st); var hold := Node3D.new(); add_child(hold); hold.add_child(o); things.append(hold)
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, soft(m.mesh.surface_get_material(i)))
	var r := Vector2(-f.y, f.x); var p := at - r * side + f * along
	hold.position = Vector3(p.x, Course.tread(p.x, p.y), p.y); hold.rotation.y = atan2(f.x, f.y) + turn
	var hand: Vector3 = (o.find_child("HAND", true, false) as Node3D).position; var tip: Vector3 = (o.find_child("TIP", true, false) as Node3D).position
	var dir := (tip - hand).normalized()
	for q: Array in [[Golfer.tube(.0078, .0047), World.plain(Color("c9cccb"), .24, 1.0), hand - dir * .12, tip], [Golfer.tube(.0148, .0106), World.plain(Color("1b1d1e"), .92), hand - dir * .13, hand + dir * .15]]:
		var c := MeshInstance3D.new(); c.mesh = q[0]; c.material_override = q[1]; hold.add_child(c); Golfer.between(c, q[3] if q[0].top_radius < .01 else q[3], q[2])
	var h: Node3D = load("res://assets/meshes/club_%d.scn" % club).instantiate(); hold.add_child(h)
	var out := Vector3(0, 0, 1) if pose != "finish" else Vector3(0, -1, 0)
	var u := -dir; out = (out - u * u.dot(out)).normalized(); h.transform = Transform3D(Basis(out, u, out.cross(u)), tip)
	if pose == "address":
		h.transform = Transform3D(Figure.frame(Vector3(0, 0, 1), Vector3.UP), tip)
		var b := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = Ball.RADIUS; s.height = Ball.RADIUS * 2; b.mesh = s; b.material_override = World.plain(Color.WHITE, .4); hold.add_child(b); b.position = Vector3(tip.x + .055, Ball.RADIUS, tip.z + .035)
	var out_at := func(n: String) -> Vector3: return (o.find_child(n, true, false) as Node3D).position
	var de := Decal.new(); de.texture_albedo = frog(); de.size = Vector3(.066, .26, .066); de.upper_fade = .01; de.lower_fade = .01; var z: Vector3 = (out_at.call('BADGE_OUT') - out_at.call('BADGE')).normalized(); var y: Vector3 = (out_at.call('BADGE_UP') - out_at.call('BADGE')).normalized()
	hold.add_child(de); de.transform = Transform3D(Basis(y.cross(z), z, -y), out_at.call('BADGE')); de.normal_fade = .0
	return hold

static var _frog: ImageTexture
func frog() -> ImageTexture: # the game's own badge, in its colours
	if _frog: return _frog
	var im: Image = (load('res://assets/textures/brands.png') as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	im = im.get_region(Rect2i(0, 0, im.get_width() / 3, im.get_height() / 2)); im.convert(Image.FORMAT_RGBA8); im.clear_mipmaps()
	for y in im.get_height():
		for x in im.get_width():
			var m := im.get_pixel(x, y); var s := maxf(m.r + m.g + m.b, .01); var k := Color('5d9a3c')
			im.set_pixel(x, y, Color((k.r * m.r + .94 * m.g + .11 * m.b) / s, (k.g * m.r + .92 * m.g + .13 * m.b) / s, (k.b * m.r + .88 * m.g + .11 * m.b) / s, m.a))
	im.generate_mipmaps(); _frog = ImageTexture.create_from_image(im); return _frog

func old_one(look: Dictionary, how: int, side: float, along := 0.0, turn := 0.0, arm := 0.0, club := 6) -> void:
	var o := Other.new(0, ""); add_child(o); things.append(o); o._tag.visible = false
	var l := Look.new(); l.v.merge(look, true); o.dress(l.pack())
	var r := Vector2(-f.y, f.x); var p := at - r * side + f * along; var yaw := atan2(f.x, -f.y) - turn
	var aim := yaw - PI / 2; var R := Vector2(cos(aim), sin(aim)) # over the ball: the golfer looks along R
	var b := p + R * .85 if how == 1 else p + Vector2(40, 40)
	var v := [p.x, 0, p.y, yaw, 0.0, b.x, Course.ground(b.x, b.y) + Ball.RADIUS, b.y, p.x + 300, 0, p.y + 300, 0, 0, arm, arm, 1, aim, 0, b.x, b.y].map(func(x: Variant) -> float: return float(x))
	o.news = {q = "", h = how, c = club, hand = false}
	o.hear({q = "", h = how, c = club, hand = false, v = v}); 
	for i in 3: o.tick(1.0 / 60, cam, false)
	o.set_process(false); o._mark.visible = false; o._tag.visible = false; o.buggy.visible = false; o.ball.visible = how == 1

func look(back: float, up: float, to: float, fov: float, side := 0.0, turn := 0.0, to_side := 0.0, to_along := 0.0) -> void:
	var r := Vector2(-f.y, f.x); var p := at + f.rotated(turn) * back - r * side; var g := Course.ground(at.x, at.y)
	var q := at - r * to_side + f * to_along
	cam.fov = fov; cam.position = Vector3(p.x, maxf(g + up, Course.ground(p.x, p.y) + .15), p.y); cam.look_at(Vector3(q.x, g + to, q.y)); w.follow(cam, Vector3(at.x, 0, at.y), 0)

func snap(name: String) -> void:
	if a.size() > 5 and not name in a[5].split(','):
		for t in things: t.queue_free()
		things.clear(); await get_tree().process_frame; return
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], name]); print("SNAP ", name)
	for t in things: t.queue_free()
	things.clear()

func _ready() -> void:
	Course.use(int(a[2]))
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1920, 1080)
	w = World.new(); add_child(w); w.set_wind(Vector2(3, 1))
	cam.near = .06; cam.far = 9000 if Course.relief else 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	var h: Dictionary = Course.holes[int(a[3])]; var tee := Vector2(h.tx, h.tz); var pin := tee + Vector2(h.dx, h.dz) * 100
	at = tee + Vector2(h.dx, h.dz) * float(a[4])
	var sun := Vector2(w.sun_dir.x, w.sun_dir.z).normalized(); var up_hole := (tee - pin).normalized() # they look back down the hole, turned towards the sun
	f = up_hole.rotated(clampf(up_hole.angle_to(sun), -.7, .7))
	print("sun ", sun, " up ", up_hole, " f ", f, " surface ", h.get("name", ""))
	await RenderingServer.frame_post_draw
	old_one(MAN, 0, -1.9); old_one(WOMAN, 0, -.75); new_one("man", "stand", .75); new_one("woman", "stand", 1.9)
	look(6.4, 1.25, 1.0, 36); await snap("lineup")
	old_one(MAN, 1, -1.35); new_one("man", "address", 1.05); look(5.2, 1.35, .88, 36, 0, .0); await snap("address_man")
	old_one(WOMAN, 1, -1.35); new_one("woman", "address", 1.05); look(5.2, 1.35, .88, 36); await snap("address_woman")
	new_one("man", "stand", -.62, 0, .12); new_one("woman", "stand", .62, .1, -.12); look(4.2, 1.35, 1.02, 34); await snap("pair")
	new_one("man", "finish", -.8, 0, -.5); new_one("woman", "finish", .9, -.5, -.5); look(5.0, 1.1, 1.05, 36); await snap("finish")
	old_one(MAN, 0, -.95); old_one(WOMAN, 0, -.32); new_one("man", "stand", .36); new_one("woman", "stand", .98); look(3.2, 1.68, 1.62, 26); await snap("faces")
	get_tree().quit()