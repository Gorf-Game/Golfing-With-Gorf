class_name Controls extends ColorRect
## The screen that shows every key and lets you change it.
signal changed
signal closed
var keys := {} ## name: its button
var _asking := "" ## what the next key pressed will be for
var _said: Label
const WARN := Color("ffb27a")
const HINT := "Click a key, then press the one you want instead."

func _init(hud: Hud) -> void:
	color = Hud.INK
	visible = false
	var mid := hud._full(CenterContainer.new(), self)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); mid.add_child(v)
	var head := hud._label(36, 600, Hud.PALE); head.text = "Controls"; v.add_child(head)
	_said = hud._label(17, 500, Hud.PALE); v.add_child(_said)
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 48); v.add_child(g)
	var half := ceili(Keys.ALL.size() / 2.0)
	var col: VBoxContainer
	for k: String in Keys.ALL:
		if keys.size() % half == 0: col = VBoxContainer.new(); col.add_theme_constant_override("separation", 6); g.add_child(col)
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 16); col.add_child(r)
		var l := hud._label(17, 500, Hud.PALE); l.text = Keys.ALL[k][0]; l.custom_minimum_size.x = 290; r.add_child(l)
		var b := hud._button(""); b.custom_minimum_size.x = 150; r.add_child(b)
		for s: String in ["normal", "hover", "pressed", "focus"]:
			var x: StyleBoxFlat = b.get_theme_stylebox(s); x.content_margin_top = 5; x.content_margin_bottom = 5 # thirteen rows must fit in 720 pixels
		b.pressed.connect(_ask.bind(k))
		keys[k] = b
	hud.sens_rows(v, 420, false) # Options says what they are for: there is no room here
	var air := Control.new(); air.custom_minimum_size.y = 4; v.add_child(air)
	var fixed := hud._label(15, 500, Hud.PALE); fixed.modulate.a = .8; v.add_child(fixed)
	fixed.text = "These stay the same: left click to step up and swing, right click for the rangefinder, wheel to change club or hold for spin,\n1 and 3 to 9 for that club, 0 for wedges, arrow keys to aim and drive, Esc for the menu."
	var end := HBoxContainer.new(); end.add_theme_constant_override("separation", 12); v.add_child(end)
	var again := hud._button("Reset to defaults"); end.add_child(again)
	again.pressed.connect(func() -> void:
		_asking = ""
		Keys.reset()
		_show("All keys are back to how they started.")
		changed.emit())
	var done := hud._button("Done", Hud.MAIN); end.add_child(done)
	done.pressed.connect(close)

func open() -> void:
	visible = true
	_asking = ""
	_show("")
	keys.forward.grab_focus()

func close() -> void:
	_asking = ""
	visible = false
	closed.emit()

func _ask(k: String) -> void:
	_asking = k
	_show("Press the key for \"%s\". Esc leaves it as it is." % Keys.ALL[k][0])

func _show(said: String) -> void:
	_said.text = said if said else HINT
	for k: String in keys:
		keys[k].text = "Press a key" if k == _asking else Keys.called(k)
		for s: String in ["font_color", "font_focus_color"]: keys[k].add_theme_color_override(s, WARN if k == _asking or not Keys.now[k] else Hud.PALE)

## Comes before the buttons, so that Space, Tab and Enter can be chosen too.
func _input(e: InputEvent) -> void:
	if not visible or not _asking: return
	if e is InputEventMouseButton and e.pressed: # a click somewhere else lets go, and still counts as a click
		_asking = ""
		_show("")
	if not e is InputEventKey: return
	get_viewport().set_input_as_handled()
	if not e.pressed or e.echo: return
	if e.physical_keycode == KEY_ESCAPE or e.keycode == KEY_ESCAPE:
		_asking = ""
		_show("")
		return
	var k := _asking
	var said := Keys.bind(k, e.physical_keycode)
	if Keys.now[k] == e.physical_keycode:
		_asking = ""
		changed.emit()
	_show(said)
