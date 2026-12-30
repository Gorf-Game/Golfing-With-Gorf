extends Node
## One player of a networking test, started by tests/net.sh: -- <server, or server|board,board> <name> <host|join> <code> <seconds> [quiet]
var n := Net.new()
var t := 0.0
var seen := {}
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); Net.server = a[0].get_slice("|", 0); Net.boards = Array(a[0].get_slice("|", 1).split(",")) if "|" in a[0] else Net.BOARDS; Net.ice = {}
	n.failed.connect(func(w: String) -> void: print(a[1], " FAILED ", w); get_tree().quit())
	n.joined.connect(func() -> void: print(a[1], " joined at %.1f" % t))
	add_child(n); n.mine = {"n": a[1]}; n.room = 4
	n.start(a[3], a[2] == "host")
func _process(dt: float) -> void:
	t += dt
	if n.up: n.tell({"p": {"x": t}})
	for k: Dictionary in n.known.values():
		if k.pres.get("n") and k.pres.get("p"): seen[k.pres.n] = seen.get(k.pres.n, 0) + 1
	if t > float(OS.get_cmdline_user_args()[4]):
		print(OS.get_cmdline_user_args()[1], " sees now ", n.known.values().map(func(k: Dictionary) -> String: return k.pres.get("n", "?")), " ever ", seen.keys(), " direct ", n.links.values().filter(func(l: Net.Link) -> bool: return l.open).size())
		n.quit(); set_process(false); await get_tree().create_timer(.5).timeout; get_tree().quit()
