extends Node
## Plays a few shots at normal speed, then quits from the menu: the game must close at once. godot --headless tests/quit.tscn
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g._menu("go")
	for n in 4:
		g._timers.clear(); g.ball.moving = false; g.setup(); g.press()
		for i in 60: await get_tree().process_frame
		for i in 30: g.move(12, 0); await get_tree().process_frame
		while not g.sw.done: g.move(-40, 0); await get_tree().process_frame
		await get_tree().create_timer(2).timeout
	print("sounds waiting: ", Sfx.get_child_count()); g._menu("quit")
