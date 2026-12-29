class_name Tune extends PanelContainer
## Tuning in your swing: five full swings and five short ones tell the game how fast you usually swing, which is 100%. What comes out is your swing sensitivity.
## They are practice swings beside your ball, with the club in your hands, and nothing about the round changes: see "tuning in" in main.gd. This is what it wants from you and how far you are.

const FULL := Vector2(.65, 1) ## how far back a full swing goes here, as a share of the furthest. In between it could be either
const SHORT := Vector2(.08, .45)
const AIM := [Vector2(.94, 1), Vector2(.225, .305)] ## what to aim for in each: all the way back, as a full shot needs, and the middle
const CLUB := [Ball.IRON_7, 11, Ball.IRON_7] ## what each step is done with: a 7 iron, and a sand wedge for the short ones

var step := 0 ## 0: full swings, 1: short ones, 2: all done, swing as you like
var count := 0
var said := ""
var _back := 0.0 ## how far back the club is or was, as a share of the furthest
var _how: Label
var _say: Label
var _key: Label
var _view: Control

func _init(hud: Hud) -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new(); st.bg_color = Color(Hud.INK, .82); st.set_corner_radius_all(14); st.content_margin_left = 24; st.content_margin_right = 24; st.content_margin_top = 14; st.content_margin_bottom = 14
	add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 540; v.add_theme_constant_override("separation", 6); add_child(v)
	var top := HBoxContainer.new(); v.add_child(top)
	var head := hud._label(24, 600, Hud.PALE); head.text = "Tune in your swing"; head.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(head)
	_key = hud._label(16, 600, Hud.PALE); top.add_child(_key)
	_how = hud._label(16, 500, Hud.PALE); _how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_how)
	_view = Control.new(); _view.custom_minimum_size.y = 34; _view.draw.connect(_paint); v.add_child(_view)
	_say = hud._label(18, 600, Hud.PALE); _say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_say)

func start(way: float) -> void:
	_turn_to(0, way)
	tell("Swing when you are ready")
	visible = true

func tell(what: String) -> void:
	said = what
	_say.text = what

func _turn_to(to: int, way: float) -> void:
	step = to; count = 0
	var ways := ["right", "left"] if way > 0 else ["left", "right"]
	_how.text = ["Take five full practice swings at the speed that feels normal to you. Hold the left button, sweep %s until the bar is full, then swipe %s." % ways,
		"Now five short ones, as for a chip. Take the club back only as far as the dark green, and swing through gently.",
		""][step]
	_key.text = "Esc: done" if step == 2 else "Esc: skip"
	_view.queue_redraw()

func follow(sw: Swing, swinging: bool) -> void:
	_back = (sw.top if sw.w < -1 or sw.done else sw.a) / sw.max_back() if swinging else 0.0
	_view.queue_redraw()

## All ten are in, and this is the swing sensitivity they come to.
func outcome(sens: float) -> void:
	_how.text = "Your swing sensitivity is now %s. Swing a few more times to try it. If you mostly read under 100%%, put it up by 1 or 2 in Options, Controls. If you read over, put it down. Tune in again after a new mouse." % Hud.percent(sens)

## The club has come through. Returns true once that was the last of its kind.
func hit(sw: Swing) -> bool:
	var back := sw.top / sw.max_back()
	if step == 2:
		tell("%d%%, %s" % [roundi(sw.rate * 100), "perfect" if Swing.perfect(sw.rate) else "harder than usual: further, but it could go anywhere" if sw.rate > 1 else "gentler than usual"])
		return false
	if step == 0 and back < FULL.x: tell("That one does not count: take the club further back"); return false
	if step == 1 and back > SHORT.y: tell("That one does not count: not so far back"); return false
	if not sw.learn(): tell("That one does not count: swing all the way through"); return false
	count += 1
	tell("%d of %d" % [count, Swing.LEARN])
	if count < Swing.LEARN: return false
	_turn_to(step + 1, sw.way)
	tell("Now the short ones" if step == 1 else "All tuned in")
	return true

func _paint() -> void:
	var wide := _view.size.x
	_view.draw_rect(Rect2(0, 6, wide, 6), Color(Hud.PALE, .2))
	if step == 2: return
	var zone := SHORT if step == 1 else FULL
	_view.draw_rect(Rect2(zone.x * wide, 6, (zone.y - zone.x) * wide, 6), Color(Feedback.GOOD, .45))
	if _back > .01: _view.draw_rect(Rect2(0, 6, clampf(_back, 0, 1) * wide, 6), Feedback.GOOD if _back >= zone.x and _back <= zone.y + .03 else Hud.PALE)
	var mark: Vector2 = AIM[step]
	_view.draw_rect(Rect2(mark.x * wide, 3, (mark.y - mark.x) * wide, 12), Hud.AIM) # over the bar, so that it stays in sight
	for i in Swing.LEARN:
		var dot := Vector2(wide / 2 + (i - (Swing.LEARN - 1) / 2.0) * 24, 26)
		if i < count: _view.draw_circle(dot, 6, Feedback.GOOD, true, -1, true)
		else: _view.draw_arc(dot, 5, 0, TAU, 24, Color(Hud.PALE, .5), 2, true)
