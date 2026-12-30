extends Node
## Pictures of the character screen. godot tests/wardrobe.tscn -- <folder>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660)
	var hud := Hud.new(); add_child(hud); hud.start.visible = false
	var w := Wardrobe.new(hud); hud.add_child(w); w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.open(Look.new()); w.set_process(false)
	for q: Array in [["Glasses", {glasses = 6, hair = 13}, .36], ["Extras", {sex = 1, face = 12, neck = 2, ears = 2, top = 2, wrist = 1, hair = 19}, .31], ["Hair", {hat = 0, hair = 14, hair_c = 3}, -.41], ["Hair", {sex = 1, face = 12, hat = 0, hair = 21}, .51], ["Body", {weight = 17, height = 40, lefty = 1}, .35], ["Face", {}, .35], ["Hair", {hat = 0, hair = 5, hair_c = 7, face = 3}, -.7], ["Hats", {hat = 1, beard = 4, glasses = 2, hair = 4, hat_b = 3}, .5], ["Top", {top = 4, top_p = 3, legs = 3, hat = 6, top_b = 2, hat_b = 2}, .4], ["Legs", {legs = 2, top = 1}, .5], ["Gloves", {glove = 2}, .3], ["Shoes", {shoes = 1, shoes_c = 11, shoes_b = 3}, .9], ["Gloves", {glove = 2, top = 2}, 1.4], ["Costumes", {costume = 3}, .4], ["Hair", {costume = 2, sex = 1, face = 12}, .3], ["Hats", {hat = 8, sex = 1, face = 12, hair = 11}, .3]]:
		w.look = Look.new(); w.look.v.merge(q[1], true); w.tab = q[0]; w._changed(); w.turn = q[2]
		if q[0] == "Top" or q[0] == "Legs": w.near = 1.35
		for i in 60: w._process(1.0 / 20)
		for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/w_%s%d.png" % [a[0], q[0], q[2] * 10])
	get_tree().quit()
