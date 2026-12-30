extends Node3D
## Pictures of what the golfers can wear, in rows: godot --path . tests/closet.tscn -- <folder> <row,row...>
var cam := Camera3D.new()
const DRESSED := {hat = 0, hair = 2, hair_c = 3, top_c = 5, top_2 = 0, legs_c = 4, legs_2 = 5, shoes_2 = 5, costume = 0}
func rows() -> Dictionary:
	var o := {}
	for s in 2:
		var w: String = ["man", "woman"][s]; var hair: int = [2, 9][s]
		var each := func(k: String, list: Array, also := {}) -> Array: return list.map(func(i: int) -> Dictionary: return DRESSED.merged({sex = s, face = [0, 3][s], hair = hair}, true).merged(also, true).merged({k: i}, true))
		o["tops_" + w] = [each.call("top", range(9)), .62, 1.10, 1.9]
		o["backs_" + w] = [each.call("top", range(9), {top_b = 2}), .62, 1.10, 1.9, PI]
		o["patterns_" + w] = [each.call("top_p", range(6)) + each.call("top_p", range(1, 6), {top = 2}), .62, 1.10, 1.9]
		o["legs_" + w] = [each.call("legs", range(5)) + each.call("shoes", range(3), {legs = 2}), .62, .55, 1.4]
		o["hats_" + w] = [each.call("hat", range(11), {hat_c = 11, hat_2 = 0}), .42, 1.68, .75]
		var new_hair: Array = [[13, 14, 15, 16, 17, 23], [18, 19, 20, 21, 22, 23]][s]
		for turn: Array in [["", 0.0], ["back", PI], ["side", -1.35]]: o["new" + turn[0] + "_" + w] = [each.call("hair", new_hair), .42, 1.55, .75, turn[1]]
		o["newhat_" + w] = [each.call("hair", new_hair, {hat = 1, hat_c = 7, hat_2 = 0}), .42, 1.55, .75]
		o["newvisor_" + w] = [each.call("hair", new_hair, {hat = 3, hat_c = 7, hat_2 = 0}), .42, 1.55, .75]
		o["glasses_" + w] = [each.call("glasses", range(1, 9), {glasses_c = 11, hair = [1, 6][s]}), .30, 1.62, .45]
		o["glassesside_" + w] = [each.call("glasses", range(1, 9), {glasses_c = 11, hair = [1, 6][s]}), .30, 1.62, .45, -1.1]
		o["ears_" + w] = [each.call("ears", range(1, 4), {hair = [1, 6][s]}) + each.call("neck", range(1, 4), {hair = [1, 6][s], top = 1}), .36, 1.52, .62, -.7]
		for turn: Array in [["earside", 1.2], ["earback", 2.4], ["earfront", .5]]: o[turn[0] + "_" + w] = [each.call("glasses", range(1, 9), {glasses_c = 11, hair = [1, 6][s]}), .30, 1.62, .45, turn[1]]
		o["earhair_" + w] = [each.call("hair", [[2, 5, 14, 16, 23, 0], [18, 20, 21, 5, 23, 11]][s], {glasses = 2, glasses_c = 11}), .36, 1.62, .5, 1.1]
		o["earhat_" + w] = [each.call("hat", range(1, 7), {glasses = 6, glasses_c = 11, hair = [1, 6][s]}), .36, 1.62, .5, 1.1]
		o["pencil_" + w] = [each.call("ears", range(1, 4), {hair = [1, 6][s]}) + each.call("glasses", [5, 6, 8], {hair = [2, 19][s]}), .30, 1.62, .45, .9]
		o["neck1_" + w] = [each.call("top", range(9), {neck = 1}), .40, 1.40, .62]; o["neck2_" + w] = [each.call("top", range(9), {neck = 2}), .40, 1.40, .62]; o["neck3_" + w] = [each.call("top", range(9), {neck = 3}), .40, 1.40, .62]
		var feet: Array = []
		for shoe in 3: feet += each.call("legs", range(5), {shoes = shoe, shoes_c = 0, shoes_2 = 0, legs_c = 3, top = 1})
		for turn: Array in [["back", PI], ["side", 1.2], ["", 0.0]]: o["feet" + turn[0] + "_" + w] = [feet, .50, .16, .60, turn[1]]
		for turn: Array in [["side", 1.0], ["other", -1.0], ["back", 2.6]]: o["ribbon" + turn[0] + "_" + w] = [each.call("top", range(9), {neck = 2, hair = [1, 6][s]}), .36, 1.46, .55, turn[1]]
		o["wrist_" + w] = [each.call("wrist", range(1, 4), {top = 1}) + each.call("wrist", range(1, 4), {top = 1, weight = 20}), .72, 1.15, 1.5]
		o["hair_" + w] = [each.call("hair", range(13)), .42, 1.55, .75]
		o["hatted_" + w] = [each.call("hair", range(13), {hat = 1, hat_c = 7, hat_2 = 0}), .42, 1.55, .75]
		o["visored_" + w] = [each.call("hair", range(13), {hat = 3, hat_c = 7, hat_2 = 0}), .42, 1.55, .75]
		o["skins_" + w] = [each.call("skin", range(8)) + each.call("eyes", range(5)), .34, 1.62, .55]
		o["faces_" + w] = [each.call("face", [0, 1, 2, 4, 5, 7, 9, 11] if s == 0 else [3, 6, 8, 10, 12, 13, 14, 15, 16, 17]), .34, 1.62, .50]
		o["beards_" + w] = [each.call("beard", range(5)) + each.call("glasses", range(1, 3)), .34, 1.62, .50]
		o["weights_" + w] = [each.call("weight", [0, 5, 10, 15, 20]) + each.call("height", [0, 46]), .80, .95, 2.4]
		o["costumes_" + w] = [each.call("costume", range(1, 4)) + each.call("costume", range(1, 4), {weight = 20}), 1.0, 1.05, 2.5]
	return o

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1920, 540)
	RenderingServer.set_debug_generate_wireframes(false)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("77836f"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("aebccb"); env.ambient_light_energy = .55; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6; env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	for q: Array in [[Vector3(-1.2, -1.1, -1.0), Color(1, .90, .76), 2.0, true], [Vector3(1.6, -.4, -.5), Color(.72, .84, 1), .55, false], [Vector3(.3, -.7, 1.5), Color(1, .88, .7), 1.3, false]]:
		var l := DirectionalLight3D.new(); l.basis = Basis.looking_at(q[0]); l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; l.directional_shadow_max_distance = 40; add_child(l)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; add_child(cam)
	var all := rows()
	for n: String in a[1].split(","):
		var row: Array = all[n]; var list: Array = row[0]; var here: Array[Node] = []
		for i in list.size():
			var l := Look.new(); l.v.merge(list[i], true)
			var h := Hero.new(); add_child(h); here.append(h); h.wear(l)
			h.position.x = (i - (list.size() - 1) / 2.0) * row[1]; h.rotation.y = PI + .35 + (row[4] if row.size() > 4 else 0.0)
			h.ease(.5 + i, Vector3(0, -.02, -1).normalized())
		cam.size = maxf(row[3], list.size() * row[1] * 540 / 1920); cam.position = Vector3(0, row[2], 9); cam.rotation = Vector3.ZERO
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0].path_join(n + ".jpg"), .92)
		for h in here: h.queue_free()
	get_tree().quit()