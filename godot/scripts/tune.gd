class_name Tune extends ColorRect
## Where you tune in your swing: five full swings and five short ones, with no ball and no score, tell the game how fast you usually swing, which is 100%.
## It opens by itself before someone's first game, and from Options. It has a swing of its own, so it can be opened anywhere, also halfway through a round.
signal learnt(kind: int, speeds: Array) ## five swings of a kind are done: 0 short, 1 full
signal closed

const FULL := Vector2(.65, 1) ## how far back a full swing goes here, as a share of the furthest. In between it could be either
const SHORT := Vector2(.08, .45)
const R := 92.0

var sw := Swing.new()
var step := 0 ## 0: full swings, 1: short ones, 2: all done, swing as you like
var count := 0
var scaled: Callable ## what a movement of the mouse is worth to the club, see Main.scaled
var _hud: Hud
var _acc := 0.0
var _busy := false ## the club is in your hands, or on its way back down
var _since := 0.0 ## seconds since it came through
var _say: Label
var _how: Label
var _done: Button
var _view: Control

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color(Hud.INK, .75)
	visible = false
	set_process(false)
	sw.learns = true
	sw.impact.connect(_through)
	var v: VBoxContainer = hud.card(hud._full(CenterContainer.new(), self), 620)
	v.add_theme_constant_override("separation", 14)
	var head := hud._label(34, 600, Hud.PALE); head.text = "Tune in your swing"; v.add_child(head)
	_how = hud._label(17, 500, Hud.PALE); _how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _how.custom_minimum_size.y = 72; v.add_child(_how)
	_view = Control.new(); _view.custom_minimum_size.y = 256; _view.mouse_filter = Control.MOUSE_FILTER_IGNORE; _view.draw.connect(_paint); v.add_child(_view)
	_say = hud._label(20, 600, Hud.PALE); _say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_say)
	_done = hud._button("Skip"); _done.size_flags_horizontal = Control.SIZE_SHRINK_END; _done.custom_minimum_size.x = 150; _done.focus_mode = Control.FOCUS_NONE
	_done.pressed.connect(close); v.add_child(_done)

## of: the swing you play with, for the hand and the pace.
func open(of: Swing) -> void:
	sw.way = of.way; sw.pace = of.pace
	sw.forget()
	_turn_to(0)
	_say.text = "Swing when you are ready"
	visible = true
	set_process(true)
	_alone(true)
	get_viewport().gui_release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	if not visible: return
	_put_down()
	visible = false
	set_process(false)
	_alone(false)
	closed.emit()

## The menus it was opened from are out of sight for as long as it is there.
func _alone(on: bool) -> void:
	for c: Control in [_hud.options, _hud.menu]: c.modulate.a = 0.0 if on else 1.0

func _turn_to(to: int) -> void:
	step = to; count = 0
	sw.club = Ball.CLUBS[Ball.PUTTER - 2 if step == 1 else 0]
	sw.reset(); _busy = false
	var ways := ["right", "left"] if sw.way > 0 else ["left", "right"]
	_how.text = ["Hold the left button, sweep %s to take the club right back into the green, then swipe %s through the ball. Swing five times, at the speed that feels normal to you." % ways,
		"Now five short ones, as for a chip. Take the club back only as far as the green, and swing through gently.",
		"That is your 100% from now on. Swing a few more times to try it, or go and play. You can tune it again in Options, after a new mouse or another sensitivity."][step]
	_done.text = "Done" if step == 2 else "Skip"
	_hud.paint(_done, Hud.MAIN if step == 2 else Hud.PLAIN)
	_view.queue_redraw()

func take() -> void:
	sw.reset(); sw.held = true
	_busy = true; _since = 0; _acc = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func let_go() -> void:
	if sw.held: sw.release()

func _put_down() -> void:
	sw.reset(); _busy = false
	if visible: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## The club has come through the ball.
func _through() -> void:
	var back := sw.top / sw.max_back()
	if step == 2:
		var n := roundi(sw.rate * 100)
		_say.text = "%d%%, %s" % [n, "perfect" if Swing.perfect(sw.rate) else "harder than usual: further, but it could go anywhere" if sw.rate > 1 else "gentler than usual"]
		return
	if step == 0 and back < FULL.x: _say.text = "Take the club further back"; return
	if step == 1 and back > SHORT.y: _say.text = "Not so far back"; return
	if not sw.learn(): _say.text = "Swing right through the ball"; return
	count += 1
	_say.text = "%d of %d" % [count, Swing.LEARN] if count < Swing.LEARN else "Got it"

func _process(dt: float) -> void:
	if not _busy: return
	_acc += minf(dt, .1)
	while _acc >= 1.0 / 240:
		_acc -= 1.0 / 240
		if sw.done: _since += 1.0 / 240
		if sw.done and _since < .45 or not sw.done and (sw.held or sw.committed): sw.step(1.0 / 240)
		elif sw.relax(1.0 / 240):
			_put_down()
			if count >= Swing.LEARN and step < 2:
				learnt.emit(1 - step, sw.usual[1 - step].duplicate())
				_turn_to(step + 1)
				_say.text = "Now short ones" if step == 1 else "All tuned in"
			break
	_view.queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible: return
	if e.is_action_pressed("ui_cancel"): close()
	elif e is InputEventMouseMotion and _busy:
		if sw.held:
			var d: Vector2 = scaled.call(e)
			sw.move(d.x, d.y)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and (_busy or not e.pressed or not _done.get_global_rect().has_point(e.position)):
		if e.pressed: _click()
		elif _busy: let_go()
		else: return # it was the button
	elif e is InputEventKey and Keys.is_it(e, "jump"):
		if e.pressed and not e.echo: _click()
		elif not e.pressed: let_go()
	else: return
	get_viewport().set_input_as_handled()

func _click() -> void:
	if count < Swing.LEARN: take() # after the last one the next step comes first

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and visible: _put_down()

## The club from in front: the ball at the bottom, back on the side you take it back to.
func _paint() -> void:
	var c := Vector2(_view.size.x / 2, 112)
	var at := func(a: float, r: float) -> Vector2: return c + Vector2(sw.way * sin(a), cos(a)) * r
	var arc := func(from: float, to: float, r: float, colour: Color, wide: float) -> void:
		var p: PackedVector2Array = []
		for i in 41: p.append(at.call(lerpf(from, to, i / 40.0), r))
		_view.draw_polyline(p, colour, wide, true)
	var most := sw.max_back()
	arc.call(-2.6, most, R + 11, Color(Hud.PALE, .15), 5)
	var zone := SHORT if step == 1 else FULL
	if step < 2: arc.call(zone.x * most, zone.y * most, R + 11, Feedback.GOOD, 5)
	_view.draw_circle(at.call(0, R + 11), 6, Hud.PALE, true, -1, true)
	var head: Vector2 = at.call(sw.a, R)
	_view.draw_line(c, head, Hud.PALE, 3, true)
	_view.draw_circle(c, 5, Hud.PALE, true, -1, true)
	_view.draw_circle(head, 9, Feedback.GOOD if step < 2 and sw.top >= zone.x * most and sw.top <= zone.y * most + .1 else Hud.PALE, true, -1, true)
	if step < 2:
		for i in Swing.LEARN:
			var dot := Vector2(c.x + (i - (Swing.LEARN - 1) / 2.0) * 26, 243)
			if i < count: _view.draw_circle(dot, 7, Feedback.GOOD, true, -1, true)
			else: _view.draw_arc(dot, 6, 0, TAU, 24, Color(Hud.PALE, .5), 2, true)
