class_name RoundEnd extends ColorRect
## What you see once a round is over: how it went, the whole scorecard, and where to go from there.
var card := Card.new()
var again: Button ## another round. In a group only the host has it
var lists: Button ## leads to the leaderboards
var career: Button ## leads to your statistics
var _hud: Hud
var _title: Label
var _text: Label
var _note: Label
var _frame: Control

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color(Hud.INK, .6)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP # a click beside the buttons does nothing

func _ready() -> void:
	var mid: Control = _hud._full(CenterContainer.new(), self)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); mid.add_child(v)
	_title = _hud._label(40, 600, Hud.PALE); _text = _hud._label(20, 500, Hud.PALE)
	_note = _hud._label(17, 500, Hud.PALE)
	for l: Label in [_title, _text, _note]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title); v.add_child(_text)
	_frame = Control.new(); _frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; _frame.clip_contents = true; v.add_child(_frame)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _frame.add_child(card)
	v.add_child(_note)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 12); v.add_child(row)
	again = _hud._button("Play again", Hud.MAIN); again.pressed.connect(func() -> void: _hud.pressed.emit("fresh")); row.add_child(again)
	lists = _hud._button("Leaderboards", Hud.DARK); lists.visible = Online.on(); lists.pressed.connect(func() -> void: _hud.pressed.emit("board")); row.add_child(lists)
	career = _hud._button("Career", Hud.DARK); career.pressed.connect(func() -> void: _hud.pressed.emit("career")); row.add_child(career)
	var out := _hud._button("Exit to main menu", Hud.DARK); out.pressed.connect(func() -> void: _hud.pressed.emit("title")); row.add_child(out)
	resized.connect(_fit)

## The card as large as the window allows.
func _fit() -> void:
	card.size = Vector2(Card.SIZE.x, card.needs())
	var k := minf(minf((size.x - 60) / card.size.x, (size.y - 270) / card.size.y), 1.15)
	card.scale = Vector2.ONE * maxf(k, .2)
	_frame.custom_minimum_size = card.size * card.scale

## next: what the button for another round says, or nothing if that is not yours to start. ready: whether it can start now.
func tell(title: String, text: String, note: String, next: String, ready: bool) -> void:
	_title.text = title
	_text.text = text; _text.visible = text != ""
	_note.text = note; _note.visible = note != ""
	again.visible = next != ""
	again.text = next
	again.disabled = not ready
	card.queue_redraw()
	_fit()

## How often you did what, for the foot of the card.
static func counted(scores: Array) -> String:
	var n := [0, 0, 0, 0, 0]
	for i in scores.size():
		if scores[i] > 0: n[clampi(scores[i] - Course.holes[i].par, -2, 2) + 2] += 1
	var out := []
	const ONE := ["eagle or better", "birdie", "par", "bogey", "double bogey or worse"]
	const MORE := ["eagles or better", "birdies", "pars", "bogeys", "double bogeys or worse"]
	for i in 5:
		if n[i]: out.append("%d %s" % [n[i], ONE[i] if n[i] == 1 else MORE[i]])
	return ", ".join(out)
