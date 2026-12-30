class_name Options extends ColorRect
## Everything you can set, in five groups. It opens from the title screen and from the Esc menu.
signal chosen(name: String, index: int)
signal closed
const TABS := ["Game", "Graphics", "Sound", "Controls", "How to play"]
const PICKS := {
	chase = ["Camera after a shot", ["Stays with you", "Follows the ball"]],
	pace = ["Swipe for full power", ["Gentle", "Normal", "Fast"]],
	jumps = ["Teleport to your ball", ["Off", "On"]],
	format = ["Game", ["Own ball", "Alternate shot", "Scramble, teams", "Scramble, all", "Free play"]],
	scoring = ["Scoring", ["Stroke play", "Match play"]],
	quality = ["Quality", ["Low", "Medium", "High"]],
	fine = ["Resolution", ["67%", "80%", "Full"]],
	full = ["Full screen", ["Off", "On"]],
	fps = ["Frame rate counter", ["Off", "On"]],
	sound = ["Sound", ["Off", "On"]]}
var tab := ""
var now := {} ## name: which one is chosen
var picks := {} ## name: its buttons
var keys: Button ## leads to the list of keys
var learn: Array[Button] = [] ## lead to where you tune in your swing
var _known: Array[Label] = [] ## and what the game knows of it
var _hud: Hud
var _tabs := {}
var _pages := {}
var _rows := {}
var _names := {}
var _note: Label

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color(Hud.INK, .55)
	visible = false
	var v: VBoxContainer = hud.card(hud._full(CenterContainer.new(), self), 800)
	v.add_theme_constant_override("separation", 18)
	var head := hud._label(34, 600, Hud.PALE); head.text = "Options"; v.add_child(head)
	var t := HBoxContainer.new(); t.add_theme_constant_override("separation", 8); v.add_child(t)
	var body := MarginContainer.new(); body.custom_minimum_size.y = 372; v.add_child(body)
	for n: String in TABS:
		var b := hud._button(n); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(open_tab.bind(n)); t.add_child(b); _tabs[n] = b
		var p := VBoxContainer.new(); p.add_theme_constant_override("separation", 12); body.add_child(p); _pages[n] = p
	for k: String in ["chase", "pace", "jumps", "format", "scoring"]: _pick(k, _pages.Game)
	_pages.Game.move_child(_tuning(_pages.Game), 2) # above what is for the whole group
	_note = hud._label(15, 500, Hud.PALE); _note.modulate.a = .8; _note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _pages.Game.add_child(_note)
	for k: String in ["quality", "fine", "full", "fps"]: _pick(k, _pages.Graphics)
	var said := hud._label(15, 500, Hud.PALE); said.modulate.a = .8; said.text = "Low has no shadows and no reflections in the lakes, and is the fastest. A lower resolution is sharpened again, and helps most on a 4K screen."; _pages.Graphics.add_child(said)
	_pick("sound", _pages.Sound)
	hud.sound_rows(_pages.Sound)
	hud.sens_rows(_pages.Controls, 330)
	_tuning(_pages.Controls)
	var r := _row("Keys", _pages.Controls)
	keys = hud._button("See and change the keys"); keys.pressed.connect(hud.pressed.emit.bind("keys")); r.add_child(keys)
	_pages.Controls.add_child(hud._cheat)
	_pages["How to play"].add_child(hud._how)
	var thanks := hud._label(12, 500, Hud.PALE); thanks.modulate.a = .75; thanks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thanks.text = "Club sounds from Freesound: driver, woods and irons by zolopher (CC0). \"Golf Putt.wav\" by Gareth_H, background noise removed (CC BY-NC 3.0, creativecommons.org/licenses/by-nc/3.0). Birds by richwise, Sacha.Julien, D4XX and straget, splashes by Kraftaggregat (all CC0). Auldmarram and all courses after it are laid out from map data © OpenStreetMap contributors, under the Open Database License (openstreetmap.org/copyright). Heights from Terrain Tiles by Mapzen: 3DEP and SRTM courtesy of the U.S. Geological Survey, and CDEM, which contains information licensed under the Open Government Licence – Canada; © Environment Agency copyright and/or database right 2015; © Kartverket; LINZ data (CC BY 4.0); EU-DEM, made with Copernicus data funded by the European Union. Skerneside contains modified Copernicus Sentinel data 2025-2026."
	_pages["How to play"].add_child(thanks)
	var done := hud._button("Done", Hud.MAIN); done.size_flags_horizontal = Control.SIZE_SHRINK_END; done.custom_minimum_size.x = 150
	done.pressed.connect(close); v.add_child(done)

func _row(name: String, to: Container) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 16); to.add_child(r)
	var l := _hud._label(18, 600, Hud.PALE); l.text = name; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l)
	_names[name] = l
	return r

func _tuning(to: Container) -> Control:
	var r := _row("Your 100% swing", to)
	var l := _hud._label(15, 500, Hud.PALE); r.add_child(l); _known.append(l)
	var b := _hud._button("Tune in my swing"); b.pressed.connect(_hud.pressed.emit.bind("relearn")); r.add_child(b); learn.append(b)
	return r

## What the game knows of your swing. again: it would be good to tune it in, so the button stands out.
func show_swing(what: String, again: bool) -> void:
	for l in _known: l.text = what
	for b in learn: _hud.paint(b, Hud.MAIN if again else Hud.PLAIN)

## A name and the things to choose from beside it.
func _pick(k: String, to: Container) -> void:
	_rows[k] = _row(PICKS[k][0], to)
	picks[k] = []
	_rows[k].add_child(_hud.choice(PICKS[k][1], picks[k], func(i: int) -> void: chosen.emit(k, i)))

## Shows what is set.
func mark(k: String, i: int) -> void:
	now[k] = i
	_hud.lit(picks[k], i)

func open_tab(n: String) -> void:
	tab = n
	for k: String in TABS:
		_pages[k].visible = k == n
		_hud.glow(_tabs[k], k == n)

## host: also what only the host of a group decides.
func open(n: String, host: bool, group: bool) -> void:
	_rows.jumps.visible = host
	_rows.scoring.visible = host
	_rows.format.visible = host
	_note.text = "These three are for the whole group. With teleporting off, everyone walks or drives to their ball. Another game starts with the next round. In match play the lowest score wins the hole, and most holes wins." if host else "The host decides whether the group may teleport, which game you play, and between stroke play and match play." if group else ""
	_names[PICKS.full[0]].text = Keys.fill("Full screen ({full})")
	_names[PICKS.fps[0]].text = Keys.fill("Frame rate counter ({fps})")
	open_tab(n if n else tab if tab else TABS[0])
	visible = true
	_tabs[tab].grab_focus()

func close() -> void:
	visible = false
	closed.emit()
