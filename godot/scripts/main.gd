extends Node3D
## The game: what you are doing, input, camera and scoring.
## phase: menu, aim, swing (club in hand), back (putting it down), wait (ball moving or result showing), roam, drive, fading, done

const PEG := .034
const WHERE := {"green": "On the green", "fairway": "Fairway", "rough": "Rough", "deep": "Long grass", "desert": "Desert", "sand": "Bunker", "path": "On the path"}
var phase := "menu"
var world: World
var hud: Hud
var me: Golfer
var fx: Fx
var cam: Camera3D
var ball := Ball.new()
var sw := Swing.new()

var aim := 0.0
var pitch := -.05
var club := 0
var strokes := 0
var shots: Array[Dictionary] = []
var hole := 0 ## which hole you are on, from 0
var scores: Array[int] = [] ## strokes on each hole you have finished
var in_hand := true ## the ball is in your pocket until you tee it up
var totals: Array[int] = [] ## finished rounds
var buggy: Buggy
var radio: Radio ## in the buggies
var dash: Dash ## the scorecard and the map in the buggies
var held: Held
var paused := false
var party: Party
var rounds: Array[Dictionary] = [] ## for each course, your own round there: scores, mid (see _part_way), wind (see weather) and the totals of finished rounds
var weather := 0 ## what the wind of your own round comes from: see blow. A group has its own, Party.g.w
var fair := false ## this round can go on the leaderboards: you have played it from the first hole, and no hole twice
var stood := {} ## hole: what it counts for on the leaderboards, where a concession ended it before you had holed out
var online := Online.new()
var career: Career ## writes down what you do, for your career statistics
var home := 0 ## the course you chose, which a game with others may take you away from
var relief: Array[Dictionary] = [] ## the places you may play from after water or out of bounds: say, more, x, z, cost (on top of the stroke already added), walk
var _moving := false ## changing to another course
var shot := "normal" ## the kind of shot you ask for: see Ball.SHOTS
var pick := Vector2.ZERO ## the spin you ask for, inside a circle: right, and up for more run. The club and the lie decide how much of it you get
var picking := false ## C or the wheel is held
var _picked := 0.0 ## how far the mouse has moved it, and since when
var _pick_t := 0.0
var _far := Vector2.ZERO ## see reach()
var _far_for := []
var _asked := 0.0 ## when an update was last looked for
var from := Vector2.ZERO ## where the last shot was played from
var lined := {} ## your line, kept if you walk off and come back

var F := Vector3.FORWARD
var R := Vector3.RIGHT
var step := 0.0 ## 0 behind the ball, 1 over it
var fov := 62.0
var follow := 0.0
var chase := Chase.new()
var chasing := true ## a setting: the camera goes with the ball
var dimming := false ## fading out before it comes back to you
var shake := 0.0
var time := 0.0
var acc := 0.0
var eye := Vector3.ZERO
var look := Quaternion.IDENTITY
var look_snap := true
var look_off := Vector3.ZERO
var look_from := Vector3.INF
var eff := 0.0
var note := ""
var drop := 0.0
var contour := 0.0

# walking
var P := Vector3.ZERO
var yaw := 0.0
var tilt := 0.0
var vel := Vector2.ZERO
var bob := 0.0
var introduced := false ## you have been asked to tune in your swing
var hopping := false ## Space is down
var airborne := false
var feet := 0.0 ## how high they are, in the air
var rise := 0.0
var dip := 0.0 ## knees bending as you land
var _yaw_was := 0.0

var sens := {camera = 1.0, swing = 1.0, putting = 1.0} ## how far the mouse goes: for the club, for the putter, and for everything else
var jumps := true ## when you host: players may go straight to their ball or the next tee
var format := 0 ## when you host: everyone their own ball, or a team game: see Sides
var dropping := false ## your ball is about to be put where you chose to drop it
var matched := false ## when you host: match play, not stroke play
var quality := 1
var fine := 2 ## how much of the screen's resolution the course is drawn in, see _options
var outfit := Look.new() ## what you wear
var counting := false ## the frame rate counter is on
var _lie := "" ## what the ball is resting on
var _slow := 0.0
var _timers: Array[Dictionary] = []

var _ball_mesh: MeshInstance3D
var _turn := Basis.IDENTITY ## how the ball is turned
var _peg: Node3D
var _aim_line: MeshInstance3D
var _ring: MeshInstance3D
var _risk: MeshInstance3D ## round everywhere a small miss may send a driver off the ground
var _risks: Array[Vector3] = [] ## where it comes down when it is hit a little too far out, and pulled in
var _risks_for := []
var _ghost_ring: MeshInstance3D ## the same ring, faint, through whatever is in front of it
var _guess := Swing.new() ## hits the perfect shot that shows where you would land
var _spot := Vector3.ZERO
var _spot_for := []
var _trail: MeshInstance3D
var _path: PackedVector3Array = []
var _glow: MeshInstance3D ## round the line of a perfect shot
var _flawless := false ## the shot in the air was a perfect one

func _ready() -> void:
	_load()
	career = Career.new(self)
	career.take_in(rounds)
	world = World.new(); add_child(world)
	me = Golfer.new(); add_child(me)
	fx = Fx.new(); add_child(fx)
	hud = Hud.new(); add_child(hud)
	buggy = new_buggy(); add_child(buggy)
	cam = Camera3D.new(); cam.near = .06; cam.far = 2500; cam.cull_mask &= ~World.MIRRORED; add_child(cam)
	held = Held.new(); add_child(held)
	dash = Dash.new(); add_child(dash)
	party = Party.new(); party.main = self; add_child(party)
	radio = Radio.new(party); add_child(radio)
	party.changed.connect(func() -> void: hud.lobby(party))
	party.began.connect(_begin)
	party.over.connect(_left)
	_props()
	for n: Node3D in [me, held]: # your own arms are not in the lakes
		for m: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false): m.layers = 2
	hud.meter.watched = [get_viewport(), world.mirror]
	hud.nick.text = _name
	add_child(online)
	hud.board.online = online
	online.changed.connect(func() -> void: if phase == "done": _round_page())
	hud.course.connect(change_course)
	hud.play_course.connect(_play_course)
	hud.show_course()
	_options()
	Input.use_accumulated_input = false
	get_window().size_changed.connect(_scale)
	_scale()
	me.wear(outfit)
	held.wear(outfit)
	hud.wardrobe.done.connect(dress)
	hud.controls.changed.connect(func() -> void:
		hud.show_keys()
		_options()
		_save())
	hud.pressed.connect(func(what: String) -> void:
		_menu(what)
		if what == "go": _introduce())
	hud.club_picked.connect(set_club)
	hud.shot_picked.connect(set_shot)
	hud.options.chosen.connect(_choose)
	hud.hosting = func() -> bool: return party.net != null and party.host
	hud.grouped = func() -> bool: return party.net != null
	hud.dropped.connect(take_drop)
	hud.moved.connect(party.move)
	hud.sensed.connect(func(what: String, to: float) -> void:
		if what == "swing": _set_swing_sens(to)
		else: sens[what] = to)
	hud.join_game.connect(func(code: String, host: bool) -> void:
		_save()
		party.start(hud.nick.text, code, host))
	sw.impact.connect(_impact)
	ball.stopped.connect(_rest)
	ball.holed.connect(_holed)
	ball.splashed.connect(_splash)
	fx.touched.connect(func(p: Vector3) -> void: world.ring(Vector2(p.x, p.z), .12))
	ball.went_out.connect(_out)
	ball.hit_pole.connect(func(speed: float, going: Vector2) -> void:
		note = "Off the flagstick"
		world.shake(target if Course.mats else hole, going, speed)
		Sfx.play("pole", clampf(.2 + speed / 14, .2, 1) * clampf(1.15 - ball.pos().distance_to(cam.position) / 190, .05, 1)))
	ball.hit_bank.connect(func(v: float) -> void: Sfx.land("fairway", v))
	ball.hit_tree.connect(func(leaves: bool) -> void: Sfx.play("leaves", .4) if leaves else Sfx.play("trunk", .8))
	ball.bounced.connect(func(s: String, v: float, at: Vector3, dir: float) -> void:
		if carry < 0: carry = Course.hyp(at.x - from.x, at.z - from.y)
		Sfx.land(s, v, clampf(1.15 - at.distance_to(cam.position) / 190, .05, 1))
		if v > 9 and s == "green": world.scar(at.x, at.z, dir, .055)
		elif v > 5 and s == "sand": fx.burst("sand", 34, at, dir, 1.6, 2.4, .006))
	_take_up()
	hud.why(_goodbye)
	_goodbye = ""
	await get_tree().process_frame
	await get_tree().process_frame
	Update.started()
	_started = true
	if _again: look_for_update(0) # back from a round: it only asks by itself the first time
	else: _asked = Time.get_ticks_msec() / 1000.0
	_again = true
	if get_tree().current_scene == self and DisplayServer.get_name() != "headless": _invite() # a test is not asked

## Asks you once whether you want to be on the leaderboards. After that it is up to you to open them.
func _invite() -> void:
	if phase == "menu" and Online.on() and not online.known() and not online.asked and not party.net: hud.board.invite()

# ---------- playing with others ----------
var _started := false
static var _again := false
static var _goodbye := "" ## shown on the title screen after you leave a game

func _begin() -> void:
	if phase == "menu":
		_cover(party.g.c, "Driving range" if Courses.ALL[party.g.c].has("mats") else Courses.ALL[party.g.c].name, "Playing with " + party.others() if party.others() else Courses.setting(party.g.c))
		if Loading.up(): Loading.now.hold = func() -> String: return "Loading..." if phase == "fading" else party.wait_words() if party.on and party.missing() else ""
		_keep()
	var fresh: bool = party.g.c != Course.id
	if fresh:
		_build(party.g.c)
		totals.assign(rounds[Course.id].totals)
	pause(false)
	hud.start.visible = false
	hud.play.visible = true
	buggy.paint(Other.COL[party.slot])
	if DisplayServer.window_is_focused(): _capture(true)
	scores.clear()
	hole = party.g.h
	for i in hole: scores.append(0) # holes you were not here for stay blank
	if fresh: new_hole() # the ball of the last course is nowhere on this one, and the others see you beside it
	party.sides.begin()
	var pairs: bool = party.sides.on() and party.sides.mode == Sides.ALTERNATE
	party.fleet.begin((party.at_will() or pairs) and not Course.mats, pairs)
	fair = hole == 0
	stood.clear()
	career.join()
	restart()
	_introduce()
	if not party.fleet.on: later(func() -> void: buggy.park(ball.x, ball.z, aim, party.slot), .8)
	_greet = func() -> void:
		if Course.mats: hud.say("Driving range", "Everyone hits as many balls as they like", 3.5)
		elif party.sides.on(): hud.say("Match play" if party.match_play() else ["", "Alternate shot", "Scramble", "Scramble"][party.sides.mode], party.sides.intro(), 5)
		else: hud.say(("Free play" if party.at_will() else "Play away") if hole == 0 else "The group is on the %s" % nth(hole), "%sThe next tee opens when all are in" % ("Match play. " if party.match_play() else "") if party.at_will() else "Match play. The lowest score on a hole wins it" if party.match_play() else "Stroke play. The furthest from the pin plays first", 3.5)

var _greet := Callable() ## what you are told as a round with others begins, once you can see the course

## The loading screen, over this course. Not in tests that hold the game inside a scene of their own.
func _cover(course: int, title: String, words: String) -> void:
	if get_tree().current_scene == self: Loading.cover(get_tree(), course, title, words)

## The same on the way into a round of your own.
func _cover_round(course: int, fresh: bool) -> void:
	if Loading.up(): return
	var at: int = _left_at()[course]
	if Courses.ALL[course].has("mats"): _cover(course, "Driving range", "Hit as many balls as you like")
	else: _cover(course, Courses.ALL[course].name, "%s, hole %d" % [Courses.setting(course), 1 if fresh or at < 0 else at + 1])

## Your round on this course, as you left it.
func _take_up() -> void:
	var r: Dictionary = rounds[Course.id]
	scores.assign(r.scores)
	totals.assign(r.totals)
	hole = scores.size() if scores.size() < 18 else 0
	var m: Array = r.mid ## a hole you left part way
	weather = r.wind if r.wind and (hole or m) else _new_weather()
	new_hole()
	if m and int(m[0]) == hole and int(m[1]) > 0 and not Course.is_out(m[2], m[3]) and not Course.is_wet(m[2], m[3]):
		strokes = int(m[1])
		ball.x = m[2]
		ball.z = m[3]
		in_hand = false
	fair = r.fair or scores.is_empty() and strokes == 0
	career.resume()
	setup()
	phase = "menu"
	hud.offer(hole, strokes)

func _keep() -> void:
	rounds[Course.id].scores = scores.duplicate()
	rounds[Course.id].mid = _part_way()
	rounds[Course.id].wind = weather
	rounds[Course.id].totals = totals.duplicate()
	rounds[Course.id].fair = fair
	career.keep()

## Another course, chosen on the title screen. Each has a round of its own.
func change_course(i: int) -> void:
	if phase != "menu" or _moving or i == Course.id or party.net and not party.host: return
	_moving = true
	hud.show_course(i)
	hud.lobby(party)
	await get_tree().process_frame
	await get_tree().process_frame
	_moving = false
	if phase != "menu": return
	_keep()
	_build(i)
	if not Course.mats: home = i # the title screen goes back to your course after the range
	_take_up()
	_save()
	hud.show_course()
	party.pick_course()

## The hole each course's round was left at, or -1 where there is none.
func _left_at() -> Array:
	_keep()
	return rounds.map(func(r: Dictionary) -> int: return r.scores.size() if r.scores.size() < 18 and (r.scores or r.mid) else -1)

## Chosen on the course screen.
func _play_course(i: int, fresh: bool) -> void:
	if phase != "menu" or _moving: return
	_cover_round(i, fresh)
	if i != Course.id: await change_course(i)
	if Course.id != i: return
	hud.close_courses()
	_menu("fresh" if fresh else "go")
	_introduce()

## Before someone's first game: how fast do they swing?
func _introduce() -> void:
	if not introduced and phase != "menu" and sw.usual[1].size() < Swing.LEARN: _to_tune = true

## Clears one course away and puts up another.
func _build(i: int) -> void:
	_building = true
	world.free()
	Loading.part(.02, .2)
	Course.use(i)
	world = World.new(); add_child(world)
	hud.meter.watched = [get_viewport(), world.mirror]
	hud.show_course()
	hud.map.show_course()
	hud.big_map.show_course()
	_spot_for = []
	_options()
	_building = false

var _building := false ## the course and your round are not the same one just now

## Back to the title screen.
func _left(why: String) -> void:
	if phase == "menu":
		hud.lobby(party)
		hud.why(why)
		return
	_goodbye = why
	_capture(false)
	_cover(home, "Golfing With Gorf", "Back to the main menu")
	get_tree().reload_current_scene()

## Someone else has played a shot: their divot, and the sound of it if they are near.
func others_shot(x: float, z: float, dir: float, c: int, power: float) -> void:
	var d := Course.hyp(x - eye.x, z - eye.z)
	if d > 250: return
	if not Ball.CLUBS[c].putt: _tear(Ball.CLUBS[c], Course.surface(x, z), x, z, dir, power)
	Sfx.strike(Ball.CLUBS[c], power, Course.surface(x, z), 0, clampf(1.1 - d / 220, .03, .9))

func _scale() -> void:
	get_window().content_scale_factor = clampf(get_window().size.y / 860.0, .8, 3)
	get_viewport().mesh_lod_threshold = clampf(get_window().size.y / 860.0, 1, 2.6) # trees get simpler at the same distance on a larger screen

func _props() -> void:
	var s := SphereMesh.new(); s.radius = Ball.RADIUS; s.height = Ball.RADIUS * 2
	var put := func(m: Mesh, mat: Material, shadow := false) -> MeshInstance3D: # these stay when the course changes
		var o := world.put(m, mat, Vector3.ZERO, shadow)
		o.reparent(self)
		return o
	_ball_mesh = put.call(s, World.shader_mat("ball"), true)
	_peg = Node3D.new(); add_child(_peg)
	var wood := World.plain(Color("e9dfc4"), .7)
	for q: Array in [[.0026, .0018, .05, -.018], [.0072, .0028, .009, .010]]:
		var o := MeshInstance3D.new(); o.mesh = Golfer.tube(q[0], q[1], q[2]); o.material_override = wood; o.position.y = q[3]; _peg.add_child(o)
	var lm := World.plain(Color(1, .99, .95, .6)); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; lm.cull_mode = BaseMaterial3D.CULL_DISABLED; lm.disable_fog = true
	_aim_line = put.call(null, lm)
	_ring = put.call(null, lm)
	var gm: StandardMaterial3D = lm.duplicate(); gm.no_depth_test = true; gm.albedo_color.a = .3
	_ghost_ring = put.call(null, gm)
	var rm: StandardMaterial3D = lm.duplicate(); rm.albedo_color = Color(Feedback.WARN, .75)
	_risk = put.call(null, rm)
	for o: MeshInstance3D in [_ring, _ghost_ring, _risk]: o.layers = 4 # not in the lakes, nor in the small picture from above
	_trail = put.call(null, lm)
	_glow = put.call(null, World.shader_mat("tracer"))
	_glow.sorting_offset = -1 # behind the line itself

# ---------- settings ----------
func _load() -> void:
	var c := ConfigFile.new()
	c.load("user://settings.cfg")
	Keys.from(c)
	sens.camera = clampf(float(c.get_value("game", "sensitivity", 1.0)), .01, 4)
	sens.swing = clampf(float(c.get_value("game", "swing_sensitivity", sens.camera)), .01, 40) # there was one for both before: the swing starts at that
	sens.putting = clampf(float(c.get_value("game", "putting_sensitivity", sens.swing)), .01, 40) # and putts went with the swing up to Build 71
	sw.pace = clampi(int(c.get_value("game", "pace", 1)), 0, 2)
	sw.learns = true
	for i in 2:
		var known: Variant = c.get_value("game", "swing_" + ["short", "long"][i], [])
		sw.usual[i] = known.filter(func(v: Variant) -> bool: return v is float and is_finite(v) and v > 0).slice(0, Swing.LEARN) if known is Array else []
	introduced = bool(c.get_value("game", "introduced", false))
	quality = clampi(int(c.get_value("game", "quality", 1)), 0, 2)
	fine = clampi(int(c.get_value("game", "fine", 2)), 0, 2)
	jumps = bool(c.get_value("game", "jumps", true))
	matched = bool(c.get_value("game", "match", false))
	format = clampi(int(c.get_value("game", "format", 0)), 0, Sides.FREE)
	chasing = bool(c.get_value("game", "chase", true))
	outfit = Look.from(c.get_value("game", "look", []))
	sw.way = -1.0 if outfit.lefty() else 1.0
	counting = bool(c.get_value("game", "fps", false))
	Sfx.muted = bool(c.get_value("game", "muted", false))
	for k: String in Sfx.KINDS: Sfx.set_level(k, float(c.get_value("sound", k, Sfx.FIRST[k])))
	# somebody who has not played yet, and only started a build from before the softer start, never chose that level
	if not introduced and not c.has_section_key("sound", "since") and is_equal_approx(Sfx.level.Master, Sfx.ONCE): Sfx.set_level("Master", Sfx.FIRST.Master)
	rounds.clear()
	for i in Courses.ALL.size():
		var r := {scores = [], mid = [], totals = [], wind = 0, fair = c.get_value(_part(i), "fair", false) == true}
		for k: String in ["scores", "totals"]:
			for n: Variant in c.get_value(_part(i), k, []): r[k].append(int(n))
		var same: bool = int(c.get_value(_part(i), "layout", 1)) == int(Courses.ALL[i].get("layout", 1))
		if r.scores.size() >= 18 or not same: r.scores.clear() # a part-played round is over if the holes have been laid out anew
		var mid: Variant = c.get_value(_part(i), "mid", [])
		if same and mid is Array and mid.size() == 4 and mid.all(func(q: Variant) -> bool: return (q is float or q is int) and is_finite(q)): r.mid = mid
		var wind: Variant = c.get_value(_part(i), "wind", 0)
		if wind is int: r.wind = clampi(wind, 0, 999_999)
		rounds.append(r)
	home = clampi(int(c.get_value("game", "course", 0)), 0, Courses.ALL.size() - 1)
	if Course.id != home: Course.use(home)
	_name = Party.tidy(c.get_value("game", "name", ""))

var _name := ""
## Where a course's round is in the settings. The first is where it was when there was only one course.
static func _part(i: int) -> String:
	return "course_%d" % i if i else "game"

## The hole you are on, so that you can leave and carry on from the same ball.
func _part_way() -> Array:
	if strokes == 0 or scores.size() != hole or Course.mats: return []
	var lost := ball.moving or phase == "wait" and (Course.is_wet(ball.x, ball.z) or Course.is_out(ball.x, ball.z)) # leaving with the ball in the air: the stroke counts, and you play it again
	return [hole, strokes, from.x, from.y] if lost else [hole, strokes, ball.x, ball.z]

func _save() -> void:
	if _building: return # closed while a course is put up
	var c := ConfigFile.new()
	if not party.on: _keep()
	else: rounds[Course.id].totals = totals.duplicate()
	for i in rounds.size():
		for k: String in rounds[i]: c.set_value(_part(i), k, rounds[i][k])
		c.set_value(_part(i), "layout", Courses.ALL[i].get("layout", 1))
	c.set_value("game", "course", home)
	c.set_value("game", "sensitivity", sens.camera); c.set_value("game", "swing_sensitivity", _own_sens()); c.set_value("game", "putting_sensitivity", sens.putting); c.set_value("game", "pace", sw.pace); c.set_value("game", "swing_short", _known()[0]); c.set_value("game", "swing_long", _known()[1]); c.set_value("game", "introduced", introduced); c.set_value("game", "quality", quality); c.set_value("game", "fine", fine); c.set_value("game", "chase", chasing); c.set_value("game", "jumps", jumps); c.set_value("game", "match", matched); c.set_value("game", "format", format); c.set_value("game", "fps", counting); c.set_value("game", "look", outfit.pack())
	c.set_value("game", "muted", Sfx.muted); c.set_value("game", "name", hud.nick.text)
	for k: String in Sfx.KINDS: c.set_value("sound", k, Sfx.level[k])
	c.set_value("sound", "since", 92) # the first build that starts softer
	Keys.to(c)
	c.save("user://settings.cfg")
	career.store()

func _options() -> void:
	hud.show_sens("camera", sens.camera)
	hud.show_sens("putting", sens.putting)
	hud.show_sens("swing", swing_sens())
	var tuned := _known()[1].size() >= Swing.LEARN
	hud.options.show_swing("Sets your swing sensitivity" if tuned else "Not known yet", not tuned)
	hud.show_options({pace = sw.pace, jumps = int(jumps), scoring = int(matched), format = format, chase = int(chasing), quality = quality, fine = fine, fps = int(counting), full = int(_is_full()), sound = int(not Sfx.muted)})
	if hud.meter.visible != counting: hud.meter.watch(counting)
	hud.show_sound()
	for i in world.grass.size():
		var o: MultiMeshInstance3D = world.grass[i].node
		o.multimesh.visible_instance_count = int(o.multimesh.instance_count * [.4, .75, 1.0][quality])
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if fine < 2 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = minf([.75, 1.0, 1.0][quality], [.67, .8, 1.0][fine])
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED # four points a dot cost a third of the frame, for blades of grass
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if quality > 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	(world.env.sky.sky_material as ShaderMaterial).set_shader_parameter("steps", [20, 40, 60][quality])
	world.mirrors = quality
	world.wild.few = quality == 0
	world.shadows(quality > 0)
	RenderingServer.directional_shadow_atlas_set_size(4096 if quality else 2048, true)

func _menu(what: String) -> void:
	match what:
		"go":
			_cover_round(Course.id, hole == 0 and strokes == 0)
			hud.start.visible = false
			hud.play.visible = true
			_capture(true)
			setup()
			buggy.park(ball.x, ball.z, aim)
		"fresh":
			pause(false)
			if party.on:
				if party.host: party.play()
				return
			if phase == "menu":
				scores.clear()
				hole = 0
				fair = true
				weather = _new_weather()
				new_hole()
				_menu("go")
			else: new_round()
		"resume": pause(false)
		"restart":
			pause(false)
			if not party.on and phase != "done": _over_again()
		"pace": sw.pace = (sw.pace + 1) % 3
		"relearn": _ask_tune()
		"quality": quality = (quality + 1) % 3
		"chase": chasing = not chasing
		"fps": counting = not counting
		"jumps":
			jumps = not jumps
			party.let_jump(jumps)
		"full": _fullscreen()
		"options": hud.open_options()
		"range": _play_course(Courses.practice(), true)
		"courses": hud.open_courses(_left_at())
		"sound": hud.open_options("Sound")
		"how": hud.open_options("How to play")
		"check": _check_update()
		"board": hud.board.open(hud.course_list.now if hud.picker.visible and hud.course_list.now >= 0 else Course.id)
		"look": hud.wardrobe.open(outfit)
		"keys": hud.controls.open()
		"career": hud.career.open()
		"mute": Sfx.muted = not Sfx.muted
		"start_game": if not _moving: party.play()
		"leave_game": party.leave()
		"play_on":
			party.play_on()
			pause(false)
		"title":
			_save()
			if party.net: party.leave() # which ends on the title screen as well
			else: _left("")
		"update":
			_save()
			if party.net:
				party.net.quit()
				await get_tree().create_timer(.3).timeout
			Update.restart()
		"quit":
			_save()
			if party.net: # say goodbye first
				party.net.quit()
				await get_tree().create_timer(.3).timeout
			get_tree().quit()
	if what in ["pace", "quality", "chase", "jumps", "fps", "mute", "levels"]:
		_options()
		_save()

## Something picked on the Options screen: see Options.PICKS.
func _choose(what: String, i: int) -> void:
	match what:
		"pace": sw.pace = i
		"quality": quality = i
		"fine": fine = i
		"chase": chasing = i == 1
		"fps": counting = i == 1
		"sound": Sfx.muted = i == 0
		"full": if int(_is_full()) != i: _fullscreen()
		"jumps":
			jumps = i == 1
			party.let_jump(jumps)
		"scoring":
			matched = i == 1
			party.let_match(matched)
		"format":
			format = i
			party.let_format(i)
	_options()
	_save()

## Puts on what was chosen on the character screen.
func dress(l: Look) -> void:
	outfit = l
	me.wear(l)
	held.wear(l)
	_hand()
	if party.net: party.net.mine.l = l.pack()
	_save()
	hud.back_from_wardrobe()

func _hand() -> void:
	sw.way = -1.0 if outfit.lefty() else 1.0
	hud.feedback.way = sw.way
	hud.feedback.queue_redraw()

## Asks for a newer build again, if the last time was that many seconds ago. The exe's own updater, which only asks once, does the rest.
func look_for_update(every: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not Update.on or not _started or Update.state in ["getting", "exe"] or now - _asked < every: return
	_asked = now
	if is_instance_valid(Update._ask): Update._ask.queue_free()
	Update.look()

## The button on the title screen: asks now, and says how it went.
func _check_update() -> void:
	if hud.checking or not Update.on or Update.state in ["getting", "exe", "ready"]: return
	hud.checking = true
	hud.asked = ""
	hud._news()
	look_for_update(0)
	var how := [-1, 0]
	if is_instance_valid(Update._ask): Update._ask.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		how[0] = result
		how[1] = code)
	var t := 0.0
	while how[0] < 0 and t < 12:
		await get_tree().create_timer(.1).timeout
		t += .1
	await get_tree().create_timer(.4).timeout # long enough to see that something happened
	hud.checking = false
	hud.asked = ", the newest" if how[0] == OK and how[1] == 200 else ". Could not check, try again"
	hud._news()

func _fullscreen() -> void:
	var w := get_window()
	w.mode = Window.MODE_MAXIMIZED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	hud.options.mark("full", int(_is_full()))

func _is_full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func pause(on: bool) -> void:
	if phase == "menu" or on == paused: return
	held.card_up = false
	hud.chart.visible = false
	scope(false)
	picking = false
	hud.wheel.visible = false
	if on: release()
	paused = on
	hud.open_menu(on, party)
	if phase == "done": hud._menu_b.restart.visible = false # there is no hole to play again
	hud.hide_drop(on or not relief)
	if on: look_for_update(60)
	_capture(not on and not relief and phase != "done")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): _save()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): pause(true)

# ---------- input ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and Keys.is_it(e, "fps"): _menu("fps")
	if e is InputEventKey and e.pressed and not e.echo and Keys.is_it(e, "full"):
		_fullscreen()
		return
	if e.is_action_pressed("ui_cancel") and hud.board.visible:
		hud.board.step_back()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel") and hud.wardrobe.visible:
		hud.wardrobe.close()
		return
	if e.is_action_pressed("ui_cancel") and hud.career.visible:
		hud.career.close()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel") and hud.controls.visible:
		hud.controls.close()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel") and hud.picker.visible:
		if not _moving: hud.close_courses()
		return
	if e.is_action_pressed("ui_cancel") and hud.options.visible:
		hud.options.close()
		get_viewport().set_input_as_handled()
		return
	if phase == "menu": return
	if e.is_action_pressed("ui_cancel"):
		if hud.chart.visible: hud.chart.visible = false
		elif held.card_up: held.card_up = false
		elif tuning and not paused: _stop_tuning()
		else: pause(not paused)
		get_viewport().set_input_as_handled()
		return
	if paused: return
	if tuning and not (e is InputEventMouseMotion or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventKey and Keys.is_it(e, "jump")): return # only the swing
	if e is InputEventMouseMotion:
		var d := scaled(e, _on_club())
		move(d.x, d.y)
	elif e is InputEventMouseButton:
		if relief: return # the pointer is free, to choose with
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and hud.wheel.visible: hold_wheel(false) # a click chooses as well
			elif e.pressed:
				_capture(true)
				press()
			else: release()
		elif e.button_index == MOUSE_BUTTON_MIDDLE: hold_pick(e.pressed)
		elif e.button_index == MOUSE_BUTTON_RIGHT: scope(e.pressed)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: set_club(mini(club + 1, Ball.PUTTER))
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: set_club(maxi(club - 1, 0))
	elif e is InputEventKey and not e.echo and relief and e.pressed and e.physical_keycode in [KEY_1, KEY_2]: take_drop(e.physical_keycode - KEY_1)
	elif e is InputEventKey and not e.echo and e.pressed and e.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5] and party.sides.ready(): party.sides.pick(e.physical_keycode - KEY_1)
	elif e is InputEventKey and not e.echo:
		if Keys.is_it(e, "jump") and phase == "drive": pass
		elif Keys.is_it(e, "jump"):
			if e.pressed:
				if phase == "roam" and (airborne or vel.length() > 1 or not near_ball()): hopping = true
				else: press()
			else: release()
		elif Keys.is_it(e, "crouch") and _may_duck(): pass # see _low
		elif Keys.is_it(e, "spin"): hold_pick(e.pressed)
		elif Keys.is_it(e, "shot"): hold_wheel(e.pressed)
		elif e.pressed:
			var k: int = e.physical_keycode
			if Keys.is_it(e, "ride") and phase in ["roam", "drive"]: ride()
			elif Keys.is_it(e, "radio") and phase == "drive": _press_radio()
			elif Keys.is_it(e, "practice"): rehearse(not practice)
			elif Keys.is_it(e, "prev"): set_club(posmod(club - 1, Ball.CLUBS.size()))
			elif Keys.is_it(e, "next"): set_club((club + 1) % Ball.CLUBS.size())
			elif Keys.is_it(e, "call"): call_buggy()
			elif Keys.is_it(e, "range"): scope(not held.scope_up)
			elif Keys.is_it(e, "map"): hud.chart.visible = not hud.chart.visible and not phase in ["swing", "done"]
			elif Keys.is_it(e, "putter"): set_club(Ball.PUTTER)
			elif Keys.is_it(e, "go"):
				if phase == "roam" and near_ball():
					if may_play() and _is_up(): line_up()
				elif phase in ["roam", "drive"] and not party.may_jump(): hud.say("", "The host turned off going straight to %s. Follow the arrow, or take the buggy." % ("your mat" if Course.mats else "the tee" if in_hand else "your ball"), 3)
				elif phase in ["roam", "drive"] and may_play(): walk(Callable())
			elif Keys.is_it(e, "restart"):
				if phase in ["aim", "roam", "drive"] and not party.on: _over_again()
			elif Keys.is_it(e, "card"): toggle_card()
			elif Keys.is_it(e, "mute"):
				_menu("mute")
				hud.say("Sound off" if Sfx.muted else "Sound on")
			# the number on the club; 5 again for the 5 wood, 0 again for the next wedge
			elif k == KEY_1: set_club(0)
			elif k == KEY_3: set_club(1)
			elif k == KEY_5: set_club(2 if club == 4 else 4)
			elif k in [KEY_4, KEY_6, KEY_7, KEY_8, KEY_9]: set_club(k - KEY_1)
			elif k == KEY_0: set_club(club + 1 if club >= Ball.WEDGE and club < Ball.PUTTER - 1 else Ball.WEDGE)

## The mouse moves the club now, not the view: the last case in move.
## What a movement of the mouse is worth, in the same units as a browser: physical pixels, less the screen's zoom.
func scaled(e: InputEventMouseMotion, club_too: bool) -> Vector2:
	return (e.screen_relative * float(sens.camera if not club_too else sens.putting if sw.club.putt else sens.swing) / maxf(1, DisplayServer.screen_get_dpi() / 96.0)).clampf(-250, 250)

func _on_club() -> bool:
	return phase == "swing" and not held.scope_up and not hud.wheel.visible

var _aimed := false ## the marks on the ground are out of date. A quick mouse moves many times in a frame, and they need drawing only once
func move(dx: float, dy: float) -> void:
	if hud.wheel.visible: hud.wheel.move(Vector2(dx, dy))
	elif held.scope_up:
		var k := .00045 if held.looking() else .0011
		if phase == "aim":
			aim += dx * k
			pitch = clampf(pitch - dy * k, -.75, .5)
			_aimed = true
		else:
			yaw += dx * k
			tilt = clampf(tilt - dy * k, -1.3, .9)
	elif phase in ["roam", "drive"]:
		yaw += dx * .0021
		tilt = clampf(tilt - dy * .0019, -1.3, .9)
		buggy.idle = 0
	elif phase == "aim" and picking:
		pick = (pick + Vector2(dx, -dy) * .006).limit_length(1)
		_picked += absf(dx) + absf(dy)
		_aimed = true
	elif phase == "aim":
		aim += dx * (.0011 if Ball.CLUBS[club].putt else .0019)
		pitch = clampf(pitch - dy * .0015, -.75, .3)
		_aimed = true
	elif phase == "swing" and sw.held and step >= .75:
		sw.move(dx, dy)

## How far your feet are off the ground.
func lift() -> float:
	return maxf(0, feet - Course.tread(P.x, P.z)) if airborne else 0.0

func press() -> void:
	if held.scope_up: return
	if held.card_up:
		held.card_up = false
		return
	if Course.mats and (phase == "wait" or ball.moving): # on the range you need not wait for the ball
		if time - _hit_at > 1.2: _next_ball()
		return
	match phase:
		"roam":
			var tee := Course.tee_here(P.x, P.z)
			if near_ball():
				if may_play() and _is_up(): line_up()
			elif in_hand and tee >= 0: hud.say("This is the %s tee" % nth(tee), "You play the %s next. Follow the arrow%s." % [nth(hole), ", or press %s to go there" % Keys.called("go") if party.may_jump() else ""], 3)
			elif in_hand: hud.say("", "Go to the %s tee to play. Follow the arrow%s." % [nth(hole), _or_go()], 2.2)
			else: hud.say("", "Go to your ball. Follow the arrow%s." % _or_go(), 2)
		"aim":
			if not loose() and not _is_up(): return
			_take_club()
		"swing", "back":
			if practice and (sw.done or phase == "back"): # straight into the next one, once the club is down again
				phase = "back"
				_next_try = true

func _take_club() -> void:
	phase = "swing"
	_next_try = false
	sw.reset()
	sw.held = true
	hud.feedback.clear()
	hud.feedback.visible = true
	hud.hush()

# ---------- practice swings ----------
const ASIDE := .32 ## how far you stand back from the ball for one, in metres, so that the club goes past it
var practice := false ## your swings do not count and leave the ball alone
var _next_try := false ## you want to swing again as soon as the club is back down
var _aside_now := 0.0 ## how much of that step back you have taken, 0 to 1
var _try_at := 0.0 ## when the club last came through

## While others play, or anywhere else on foot, you swing where you stand, with no ball there.
var _place := Vector2.INF ## where that is
var _faced := Vector2.ZERO ## and which way you looked before: yaw and tilt
var _called := false ## it was not your turn when you began, so you stop when it is

func loose() -> bool:
	return practice and _place.is_finite()

## Nobody else has to play first.
func _up_now() -> bool:
	return party.my_turn() and (not in_hand or party.open(hole))

func _swing_here() -> void:
	if airborne or sliding or held.scope_up or paused or _low(): return
	var next: int = lined.club if lined else auto_club() # what you will need, as a first guess
	practice = true
	_place = Vector2(P.x, P.z)
	_faced = Vector2(yaw, tilt)
	_called = not _up_now()
	_next_try = false
	vel = Vector2.ZERO
	aim = yaw
	pitch = clampf(tilt, -.75, .3)
	step = 0
	phase = "aim"
	sw.reset()
	hud.feedback.visible = false
	hud.hush()
	set_club(next)

## Your eyes are over the club when you swing, and before that in the same place, only higher and looking ahead.
func _eyes_from(c: Dictionary) -> float:
	return 1.0 if c.h == "wood" else .14 if c.putt else .82

## Turns practice swings on or off. Not halfway through a swing: over the ball that would hit it after all.
func rehearse(on: bool) -> void:
	if tuning or on == practice or hud.wheel.visible or held.card_up: return
	if on and phase == "roam":
		_swing_here()
		return
	if loose():
		if phase == "swing" and not sw.done: return
		_stop_here()
		return
	if on and phase != "aim" or not on and phase == "swing" and not sw.done: return
	practice = on
	_next_try = false
	phase = "aim"
	sw.reset()
	hud.feedback.visible = false
	hud.hush()

## Back on your feet, where you were.
func _stop_here() -> void:
	practice = false
	eye = Vector3(_place.x, Course.tread(_place.x, _place.y) + 1.66, _place.y)
	roam(false)
	if _aside.is_finite(): yaw = _faced.x; tilt = _faced.y # you still wait beside your ball, and will step up to it from here
	_place = Vector2.INF
	sw.reset()
	hud.feedback.visible = false

# ---------- tuning in ----------
var tuning := false ## your practice swings show the game how fast you swing
var _to_tune := false ## it starts once you stand over your ball
var _before := {} ## what was in your hands, and what the game knew of your swing

## What you see as your swing sensitivity: once your usual full swing is known, the number that makes it 100%. At 100% itself that is a swing of 2000 pixels a second.
## A little more or less and the same swing reads faster or slower.
func swing_sens() -> float:
	return _own_sens() / _geared()

func _set_swing_sens(to: float) -> void:
	var s := clampf(to * _geared(), .01, 40)
	if _half_tuned(): _before.sens = s
	else: sens.swing = s

func _half_tuned() -> bool:
	return tuning and sw.usual[1].size() < Swing.LEARN

## Your own setting: while you tune in, sens.swing is still being tried out.
func _own_sens() -> float:
	return _before.sens if _half_tuned() else sens.swing

## Turns the mouse up or down until your full swing so far is the same for the game as anyone else's: a mouse that counts four times as much gets a quarter, and takes the club back as far as any other.
func _fit_sens() -> void:
	var was: float = sens.swing
	sens.swing = clampf(was / (Swing.usually(sw.usual[1]) * Swing.PACE[sw.pace][1] / 2000), .01, 40)
	sw.rescale(sens.swing / was)
	if not _half_tuned(): # the short swings known before stay true
		for i in _before.usual[0].size(): _before.usual[0][i] *= sens.swing / _before.sens
		if _before.usual[1].size() < Swing.LEARN and is_equal_approx(sens.putting, _before.sens): sens.putting = sens.swing # a first guess for a new player's mouse. Tuning in again leaves putting alone

## How much further than that the mouse goes: 1 after tuning in, but whoever did so before Build 71, or was learnt while playing, keeps the feel they had.
func _geared() -> float:
	var long := _known()[1]
	return Swing.usually(long) * Swing.PACE[sw.pace][1] / 2000 if long.size() >= Swing.LEARN else 1.0

## Asked for in Options.
func _ask_tune() -> void:
	hud.options.close()
	if phase == "menu" and not party.net: # nothing is going on, so there is time for the range
		await _play_course(Courses.practice(), true)
		_to_tune = phase != "menu"
		return
	_to_tune = true
	pause(false)
	if phase == "menu": hud.lobby(party); return
	if phase != "aim": hud.say("Tune in your swing", "It starts when you next stand over your ball", 4)

func _start_tuning() -> void:
	_to_tune = false
	rehearse(false)
	_before = {club = club, shot = shot, pick = pick, pitch = pitch, usual = sw.usual.duplicate(true), sens = sens.swing}
	pick = Vector2.ZERO; shot = "normal"
	sw.forget()
	hud.tune.start(sw.way)
	_tuning_club()
	practice = true
	tuning = true

func _tuning_club() -> void:
	set_club(Tune.CLUB[hud.tune.step])
	pitch = -.07

## Whatever was not finished stays as the game knew it, unless it now knows more.
func _known() -> Array[Array]:
	if not tuning: return sw.usual
	var all: Array[Array] = [[], []]
	for i in 2: all[i] = sw.usual[i] if sw.usual[i].size() >= _before.usual[i].size() else _before.usual[i]
	return all

func _stop_tuning() -> void:
	sens.swing = _own_sens()
	sw.usual = _known()
	tuning = false
	introduced = true
	hud.tune.visible = false
	hud.feedback.visible = false
	if practice and phase in ["aim", "swing", "back"]: # back over your own ball, as you were
		phase = "aim"
		sw.reset()
		set_club(_before.club); set_shot(_before.shot)
		pick = _before.pick; pitch = _before.pitch
		aids()
	practice = false
	_options()
	_save()

## The club has come through. It is read as off a clean, flat lie, so that it shows the swing and not the ground.
func _tuned() -> void:
	sw.spin = Vector2.ZERO
	hud.feedback.result(sw, sw.strike(Ball.new(), aim, 0, 0, "fairway", 0, randf_range(-1, 1), randf()))
	sw.drag = 1
	_try_at = time
	var full := sw.usual[1].size()
	var turned := hud.tune.hit(sw)
	if sw.usual[1].size() > full: _fit_sens()
	if turned:
		if hud.tune.step == 2: hud.tune.outcome(swing_sens())
		_options()
		_save()

## The ball has been struck. After a practice swing it has not, however far the club went.
func hit_it() -> bool:
	return sw.done and not practice

## Where the club comes down: at the ball, or a step nearer to you for a practice swing.
func stance(o: Vector2) -> Vector2:
	return o - Vector2(R.x, R.z) * sw.way * ASIDE * _aside_now

## The place where the club comes down, now or in the shot you have just hit.
func swings_at() -> Vector2:
	if loose(): return _place + Vector2(R.x, R.z) * sw.way * _eyes_from(Ball.CLUBS[club])
	return stance(from if played() else Vector2(ball.x, ball.z))

## The club has come through where a ball would be. It is read like a real strike, but on a ball that is thrown away.
func _rehearsed() -> void:
	var c := bat()
	var lie := Course.surface(ball.x, ball.z)
	var s := lie_slope()
	sw.spin = spin()
	if loose(): # no ball, so no lie either: it is the swing alone that is read
		lie = "fairway"
		s = Vector2.ZERO
	var r := sw.strike(Ball.new(), aim, s.x, s.y, lie, 0, randf_range(-1, 1), randf())
	_say_toll(r, lie, 0)
	hud.feedback.result(sw, r)
	_try_at = time
	hud.say("Practice swing", r.note if r.note else "Stroke speed %d%%. %s" % [roundi(sw.rate * 100), hud.feedback.title])
	_learn() # it tells how fast you swing just as well, and says so instead
	sw.drag = _grip_of(c, lie)

## How much of its speed the club keeps through the ground.
func _grip_of(c: Dictionary, lie: String) -> float:
	return 1.0 if c.putt else {"rough": .7, "deep": .3, "sand": .25, "desert": .7}.get(lie, 1.0)

## In a group you wait on the tee until everyone has finished the last hole.
func may_play() -> bool:
	if not in_hand or party.open(hole): return true
	hud.say("", "Waiting for %s to finish the %s" % [Party.listed(party.behind(hole)), nth(hole - 1)], 2.5)
	return false

## In a group you stand over the ball only when it is your turn. Says who you are waiting for if it is not.
func _is_up() -> bool:
	if party.my_turn(): return true
	hud.say("", "One moment" if party._come_in() else party.wait_words(), 2)
	return false

var _aside := Vector3.INF ## where you stand while you wait beside your ball
## Whoever is not up steps back from the ball, and up to it again when their turn comes, if they have stayed there.
func _take_turns() -> void:
	if not party.on: return
	if phase == "aim" and not loose() and not party.my_turn():
		scope(false)
		if hud.wheel.visible: hold_wheel(false)
		picking = false
		roam(false)
		_aside = P
		hud.say("", party.wait_words(), 2)
	elif phase == "roam" and _aside.is_finite():
		if Vector2(P.x - _aside.x, P.z - _aside.z).length() > .4: _aside = Vector3.INF
		elif party.my_turn() and near_ball() and not paused and not held.scope_up and not held.card_up and (not in_hand or party.open(hole)): line_up()
	elif phase != "roam" and not loose(): _aside = Vector3.INF

func release() -> void:
	hopping = false
	_next_try = false
	if phase != "aim": picking = false
	if phase != "swing" or not sw.held: return
	sw.release()
	if not sw.committed and not sw.done: phase = "back"

# ---------- the hole ----------
func later(f: Callable, secs: float) -> void:
	_timers.append({t = secs, f = f})

static func nth(i: int) -> String:
	var n := i + 1
	return "%d%s" % [n, "th" if n in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]

func here() -> Dictionary:
	return Course.holes[target if Course.mats else hole]

## Gets the hole ready: no strokes, the wind of the round (none on the driving range), and the ball in your pocket for its tee.
func new_hole() -> void:
	_aside = Vector3.INF
	_no_relief()
	_timers.clear()
	drop = 0
	pick = Vector2.ZERO
	lined = {}
	strokes = 0
	shots.clear()
	career.begin()
	in_hand = true
	hud.feedback.visible = false
	world.clear_scars()
	Course.pin = here().pin
	ball.moving = false
	var side := (party.slot % 4 - 1.5) * 1.5 if party.on else 0.0 # side by side on the tee
	var back := party.slot / 4 * 2.2 if party.on else 0.0 # the fifth and on behind them
	ball.x = here().tx - here().dz * side - here().dx * back
	ball.z = here().tz + here().dx * side - here().dz * back
	if Course.mats:
		hits = 0
		longest = 0
		_to_mat(_free_mat())
	ball.y = Course.ground(ball.x, ball.z) + Ball.RADIUS
	hud.map.hole = hole
	hud.big_map.hole = hole
	set_wind(Vector2.ZERO if Course.mats else blow(party.g.w if party.on else weather, hole))

func new_round() -> void:
	_capture(true)
	scores.clear()
	hole = 0
	fair = true
	weather = _new_weather()
	_save()
	restart()

## The number the wind of a round comes from: never 0, which stands for none yet.
static func _new_weather() -> int:
	return randi_range(1, 999_999)

const VEER := deg_to_rad(8) ## how far the wind of a hole may turn from that of the round, either way
const GUST := .08 ## and how much stronger or weaker it may be, as a share

## The wind on a hole: one strength and one compass direction for the whole round, a little different on each hole. The same number gives everyone in a
## group the same wind, and gives a round you come back to the wind it had.
static func blow(number: int, on_hole: int) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = number * 100 + 99 # past the last hole
	var way := r.randf() * TAU
	var force := breeze(r.randf())
	r.seed = number * 100 + on_hole
	way += r.randf_range(-VEER, VEER)
	return Vector2.from_angle(way) * clampf(force * (1 + r.randf_range(-GUST, GUST)), CALMEST / 2.237, WILDEST / 2.237)

const CALMEST := 3.0 ## mph
const WILDEST := 20.0
## How hard it blows in a round, in m/s, for a number from 0 to 1: like an ordinary day in England. The average is England's, 9.6 mph (Met Office, 1991 to 2020:
## 8.35 knots at 10 m). How it spreads round that is what was measured each hour in Birmingham from 1982 to 2011 (CIBSE Guide A, table 2.20b), which a Weibull curve of
## shape 1.9 follows. Winds over 20 mph are left out, and those under 5 squeezed into 3 to 5, so that there is always some.
static func breeze(k: float) -> float:
	const SCALE := 10.83; const SHAPE := 1.9
	var most := 1 - exp(-pow(WILDEST / SCALE, SHAPE))
	var mph := SCALE * pow(-log(1 - k * most), 1 / SHAPE)
	return (mph if mph > 5 else CALMEST + mph * (5 - CALMEST) / 5) / 2.237

func set_wind(w: Vector2) -> void:
	ball.wind = w
	world.set_wind(w)
	Sfx.breeze(w.length())
	hud.show_wind(w.length() * 2.237)

## You play the hole again, which a round for the leaderboards does not allow.
func _over_again() -> void:
	if strokes > 0 and not Course.mats: fair = false
	restart()

func restart() -> void:
	_no_relief()
	_timers.clear()
	ball.moving = false
	drop = 0
	hud.hush()
	walk(new_hole)

## Fade out, do something, and line up at the ball.
func walk(then: Callable) -> void:
	scope(false)
	held.card_up = false
	_stays = phase == "wait"
	phase = "fading"
	later(func() -> void:
		if then.is_valid(): then.call()
		if Course.mats and in_hand and party.at_mat(Course.mats[mat]): _to_mat(_free_mat())
		elif in_hand and not Course.mats: _tee_up(Vector2(ball.x, ball.z)) # a friend may have teed up there
		setup()
		party.fleet.follow(Vector3(ball.x, 0, ball.z), aim)
		if not party.fleet.on and buggy.gap(ball.x, ball.z) > 14: buggy.park(ball.x, ball.z, aim, party.slot if party.on else 0), .4)

func setup() -> void:
	dirs()
	var to := Course.pin
	if ball.to_pin() > Ball.CLUBS[0].d * 1.14 and here().par > 3: # down the middle, a drive ahead
		var q := Course.along(here(), minf(Course.line_at(here(), ball.x, ball.z)[1] + Ball.CLUBS[0].d, here().length))
		to = Vector2(q[0], q[1])
	look_from = Vector3.INF
	_end_chase()
	aim = atan2(to.x - ball.x, -(to.y - ball.z)) if not Course.mats else 0.0
	phase = "aim"
	club = auto_club()
	pitch = -.24 if Ball.CLUBS[club].putt else -.07
	step = 0
	fov = 62
	_place = Vector2.INF
	practice = false # each time you step up it is for real, until you say so
	sw.reset()
	ball.moving = false
	ball.y = Course.ground(ball.x, ball.z) + Ball.RADIUS
	_path.clear()
	_trail.mesh = null
	_glow.mesh = null
	if lined and lined.x == ball.x and lined.z == ball.z:
		aim = lined.aim
		club = lined.club
		pitch = lined.pitch
	look_snap = true
	set_club(club)
	_lie = Course.surface(ball.x, ball.z)

func auto_club() -> int:
	if Course.mats: return Ball.IRON_7
	var lie := Course.surface(ball.x, ball.z)
	if here().par == 3 and in_hand: # the shortest club that gets there
		for i in range(Ball.PUTTER - 1, -1, -1):
			if Ball.CLUBS[i].d >= ball.to_pin() * .98: return i
	if lie == "green": return Ball.PUTTER
	if Course.pots and Course.d_pot(ball.x, ball.z) < 0: return Ball.PUTTER - 1 # over the wall first
	var b := Ball.PUTTER - 1
	for i in range(b, -1, -1):
		if Ball.CLUBS[i].d * Course.share(lie, Ball.CLUBS[i].l) <= ball.to_pin() * 1.06: b = i
	if b == 0 and strokes and Course.d_tee(ball.x, ball.z) >= 0: b = 1
	return maxi(b, Ball.IRON_7) if lie in ["sand", "deep"] else b

func set_club(i: int) -> void:
	if phase != "aim" or hud.wheel.visible: return
	club = i
	sw.club = bat()
	hud.set_club(i)
	aids()

## The kinds of shot this club can play from here, and the one you have.
func shots_here() -> Array[String]:
	if loose(): return ["normal"]
	return Ball.shots(club, Course.surface(ball.x, ball.z), Course.d_tee(ball.x, ball.z) < 0)

func shot_now() -> String:
	var all := shots_here()
	return shot if shot in all else all[0]

## The club in your hands, as it behaves for that shot.
func bat() -> Dictionary:
	return Ball.shaped(club, shot_now())

func set_shot(to: String) -> void:
	if phase != "aim": return
	shot = to
	set_club(club)

func dirs() -> void:
	F = Vector3(sin(aim), 0, -cos(aim))
	R = Vector3(cos(aim), 0, sin(aim))

## Slope under the ball in degrees: uphill along the shot, and across it (positive: ball above your feet).
func lie_slope() -> Vector2:
	dirs()
	var s := Course.slope(ball.x, ball.z)
	return Vector2(rad_to_deg(atan(s.x * F.x + s.y * F.z)), rad_to_deg(atan(s.x * R.x + s.y * R.z)))

func teed() -> bool:
	return Ball.CLUBS[club].h == "wood" and Course.d_tee(ball.x, ball.z) < 0 and not ball.moving and not hit_it() and not loose() and phase in ["aim", "swing", "back", "menu"]

## The spin the ball will get from here.
func spin() -> Vector2:
	if loose(): return Vector2.ZERO
	var l := Swing.limits(bat(), Course.surface(ball.x, ball.z))
	return Vector2(pick.x * l.x, pick.y * (l.z if pick.y > 0 else l.y))

## A full shot with that spin on flat ground: how many metres it curves to the right on its way, and how far it goes. It starts out as much to the left (see Swing.allow).
func reach() -> Vector2:
	var c := bat()
	if c.putt: return Vector2(0, c.d)
	var s := spin()
	if _far_for != [c.n, s]:
		_far_for = [c.n, s]
		_far = Vector2(0, Ball.flight(c, c.v, Swing.effect(Vector2(0, s.y))).y if s.y else float(c.d))
		if s.x: _far.x = Ball.flight(c, c.v, Swing.effect(s)).x
	return _far

## Where a full, straight shot with this club and spin comes down on the real ground, from the lie you have. The wind, the sideways push of a slope and the distance that long grass, sand and desert take are left out: judging them is up to you.
func landing() -> Vector3:
	var key := [club, shot_now(), spin(), ball.x, ball.z, aim, sw.way]
	if _spot_for == key: return _spot
	_spot_for = key
	_spot = _lands(0)
	return _spot

## The same for the two small misses with a driver off the ground, or nothing with any other shot.
func risks() -> Array[Vector3]:
	if shot_now() != "deck": return []
	landing()
	if _risks_for != _spot_for:
		_risks_for = _spot_for
		_risks = [_lands(Swing.MISS), _lands(-Swing.MISS)]
	return _risks

## Whether this shot gets over the face of the bunker you are in, hit as hard as it takes to reach the pin.
func _clears(c: Dictionary) -> bool:
	_guess.reset()
	_guess.club = c
	_guess.pace = sw.pace
	_guess.top = _guess.max_back() * clampf(pow(ball.to_pin() / (float(c.d) * Ball.share(c, "sand")), 1 / POWER), .15, 1)
	_guess.rate = 1
	_guess.way = sw.way
	_guess.spin = Vector2.ZERO
	var s := lie_slope()
	var b := Ball.new()
	b.x = ball.x; b.y = Course.ground(ball.x, ball.z) + Ball.RADIUS; b.z = ball.z
	_guess.strike(b, aim, s.x, s.y, "sand", 0)
	while b.vy > 0: # a face stops it on the way up, or not at all
		b.fly(1.0 / 200)
		if b.y < Course.ground(b.x, b.z) + Ball.RADIUS * .5: return false
		if Course.d_bunker(b.x, b.z) > 0: return true
	return true

## What to do about a face this shot runs into.
func face_words() -> String:
	if _clears(bat()): return ""
	if _clears(Ball.shaped(Ball.PUTTER - 1, "flop")): return ". Steep face: only a flop%s clears it" % ("" if club == Ball.PUTTER - 1 else " with a lob wedge")
	return ". Too steep a face this way: turn away from it"

func risk_words() -> String:
	var far: Array = risks().map(func(p: Vector3) -> float: return Course.hyp(p.x - ball.x, p.z - ball.z))
	return ("From a clean lie a clean strike" if costly() else "Clean strike") + " lands about %s away and runs on, a small miss %s" % [Course.dist_text(Course.hyp(landing().x - ball.x, landing().z - ball.z)), Course.dist_text(minf(far[0], far[1]))]

## Long grass, sand or desert, whose toll on the distance is yours to work out. The words above say how much it takes.
const COSTLY := ["rough", "deep", "sand", "desert"]
func costly() -> bool:
	return Course.surface(ball.x, ball.z) in COSTLY

## The ground a shot is worked out from on screen: those count as fairway for the distance.
func _shown_lie() -> String:
	return "fairway" if costly() or loose() else Course.surface(ball.x, ball.z)

var _pulls := {}
## How far round long grass brings the ball down from where it would off the fairway, in radians to the right, on flat ground. The marker does show that.
func _pull(off: float) -> float:
	var lie := Course.surface(ball.x, ball.z)
	var key := [club, shot_now(), spin(), lie, sw.way, off]
	if _pulls.has(key): return _pulls[key]
	if _pulls.size() > 200: _pulls.clear()
	var ways: Array[float] = []
	for l: String in [lie, "fairway"]:
		_ready_guess(off)
		var b := Ball.new()
		b.y = 1000
		_guess.strike(b, 0, 0, 0, l, 0)
		for i in 1500:
			b.fly(1.0 / 100)
			if b.vy < 0 and b.y <= 1000: break
		ways.append(atan2(b.x, -b.z))
	_pulls[key] = ways[0] - ways[1]
	return _pulls[key]

## Where a full shot comes down when the club is this far off line, as if the ball were level with your feet and not in long grass or sand. It does come down on the side the grass pulls it to.
func _lands(off: float) -> Vector3:
	var pull := _pull(off) if costly() else 0.0
	_ready_guess(off)
	var s := lie_slope()
	var b := Ball.new()
	b.x = ball.x; b.y = Course.ground(ball.x, ball.z) + Ball.RADIUS; b.z = ball.z
	_guess.strike(b, aim + pull, s.x, 0, _shown_lie(), 0)
	for i in 1500:
		b.fly(1.0 / 100)
		if b.vy < 0 and b.y <= Course.top(b.x, b.z) or i > 20 and b.y < Course.ground(b.x, b.z): break
	return Vector3(b.x, Course.top(b.x, b.z), b.z)

var _tolls := {}
## The share of its carry a straight shot at the right speed loses to that lie, on flat ground, against the same swing off a fairway. mess: the luck of the lie, -0.5 to 0.5. back: how much of a full backswing.
func toll(lie: String, mess := 0.0, back := 1.0) -> float:
	var c := bat()
	var key := [c.n, lie]
	var usual := mess == 0 and back == 1
	if usual and _tolls.has(key): return _tolls[key]
	var far: Array[float] = []
	for l: String in [lie, "fairway"]:
		_ready_guess(0)
		_guess.spin = Vector2.ZERO
		_guess.top *= back
		var b := Ball.new()
		b.y = 1000
		_guess.strike(b, 0, 0, 0, l, mess)
		for i in 1500:
			b.fly(1.0 / 100)
			if b.vy < 0 and b.y <= 1000: break
		far.append(Vector2(b.x, b.z).length())
	var gone := clampf(1 - far[0] / maxf(far[1], .1), 0, 1)
	if usual: _tolls[key] = gone
	return gone

## Puts what the lie took in distance, as the words before the shot have it. The swing only knows what it took in power.
func _say_toll(r: Dictionary, lie: String, mess: float) -> void:
	if r.gone: r.note = r.note.replace("took %d%%" % r.gone, "took %d%%" % roundi(toll(lie, mess, sw.top / sw.max_back()) * 100))

## A full swing at the right speed, this far off line.
func _ready_guess(off: float) -> void:
	_guess.reset()
	_guess.club = bat()
	_guess.pace = sw.pace
	_guess.top = _guess.max_back()
	_guess.rate = 1
	_guess.off = off
	_guess.way = sw.way
	_guess.spin = spin()

## The outline round where a clean strike and the small misses come down.
func _risk_edge() -> PackedVector2Array:
	var all: PackedVector2Array = []
	var spots := risks().duplicate()
	spots.append(landing())
	for p: Vector3 in spots:
		for i in 24: all.append(Vector2(p.x, p.z) + Vector2.from_angle(i * TAU / 24) * 5.5)
	return Geometry2D.convex_hull(all)

## The wheel of shots, open while the key is held. Letting go takes the one you point at.
func hold_wheel(on: bool) -> void:
	if on == hud.wheel.visible: return
	if not on:
		hud.wheel.visible = false
		if hud.wheel.on in shots_here(): set_shot(hud.wheel.on)
		return
	if phase != "aim" or loose() or picking or held.scope_up or held.card_up or hud.chart.visible: return
	if shots_here().size() < 2: hud.say("", "Only one kind of shot with this club from here", 1.5)
	else: hud.wheel.open(shots_here(), shot_now())

func hold_pick(on: bool) -> void:
	if on == picking or on and (hud.wheel.visible or phase != "aim" or loose() or Ball.CLUBS[club].putt or held.scope_up or held.card_up): return
	picking = on
	if on:
		_picked = 0
		_pick_t = time
	elif _picked < 4 and time - _pick_t < .3 and pick != Vector2.ZERO:
		pick = Vector2.ZERO
		if phase == "aim": aids()

const POWER := .68 ## a shorter backswing carries this power of its share as far
func metres(back: float) -> float:
	var c := bat()
	var k := back / sw.max_back()
	return c.d * k if c.putt else reach().y * pow(maxf(k, 0), POWER) * Ball.share(c, _shown_lie())

func aids() -> void:
	dirs()
	if loose():
		_where()
		return
	var lie := Course.surface(ball.x, ball.z)
	var tee := Course.d_tee(ball.x, ball.z) < 0
	var text := "Shot %d. %s" % [strokes + 1, "On the tee" if tee else WHERE.get(lie, "")]
	if lie in COSTLY and not Ball.CLUBS[club].putt:
		text += ", takes about %d%% off this %s" % [maxi(1, roundi(toll(lie) * 20)) * 5, "club" if shot_now() in ["normal", "deck"] else "shot"]
		if lie == "sand": text += ", more on a short swing"
	if not tee:
		var s := lie_slope()
		if absf(s.x) >= 1.5: text += ", %s %d°" % ["uphill" if s.x > 0 else "downhill", roundi(absf(s.x))]
		if absf(s.y) >= 1.5 and not Ball.CLUBS[club].putt: text += ", ball %s your feet" % ("above" if s.y * sw.way > 0 else "below")
	if shot_now() == "deck": text += ". Driver off the deck: a small miss costs a lot"
	if lie == "sand" and not Ball.CLUBS[club].putt: text += face_words()
	hud.sub.text = text
	hud.pin.text = "%s hole, par %d" % [nth(hole), here().par]
	if Course.mats: _range_words()
	var c := Ball.CLUBS[club]
	var length := minf(ball.to_pin(), 5) if c.putt else 2.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 24:
		var at := Vector3(ball.x, 0, ball.z) + F * (-.5 + (length + .5) * i / 23)
		at.y = Course.ground(at.x, at.z) + .012
		st.add_vertex(at - R * .005)
		st.add_vertex(at + R * .005)
	_aim_line.mesh = st.commit()
	_risk.mesh = null
	if c.putt: return
	var mid := landing()
	if risks():
		var edge := _risk_edge()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in edge.size() - 1:
			var go := edge[i + 1] - edge[i]
			var n := maxi(1, ceili(go.length() / 2))
			var out := go.orthogonal().normalized() * .25
			for k in n:
				var quad: Array[Vector3] = []
				for q: Vector2 in [edge[i] + go * k / n - out, edge[i] + go * k / n + out, edge[i] + go * (k + 1) / n - out, edge[i] + go * (k + 1) / n + out]: quad.append(Vector3(q.x, Course.top(q.x, q.y) + .25, q.y))
				for j: int in [0, 1, 2, 2, 1, 3]: st.add_vertex(quad[j])
		_risk.mesh = st.commit()
	if Course.mats: _aim_at(mid.x, mid.z)
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var d := Vector3(cos(i / 48.0 * TAU), 0, sin(i / 48.0 * TAU))
		for r: float in [3.8, 4.15]:
			var at: Vector3 = mid + d * r
			at.y = Course.top(at.x, at.z) + .25
			st.add_vertex(at)
	_ring.mesh = st.commit()
	_ghost_ring.mesh = _ring.mesh

func _impact() -> void:
	if tuning:
		_tuned()
		return
	if practice:
		_rehearsed()
		return
	var lie := Course.surface(ball.x, ball.z)
	var peg: bool = phase == "swing" and Ball.CLUBS[club].h == "wood" and Course.d_tee(ball.x, ball.z) < 0
	var s := lie_slope()
	var c := bat()
	sw.spin = spin()
	var mess := randf() - .5
	var r := sw.strike(ball, aim, s.x, s.y, lie, mess, randf_range(-1, 1), randf())
	_say_toll(r, lie, mess)
	_learn()
	pick = Vector2.ZERO # each shot starts from normal
	eff = r.eff
	sw.drag = _grip_of(c, lie)
	in_hand = false
	note = r.note
	hud.feedback.result(sw, r)
	if not c.putt: _tear(c, lie, ball.x, ball.z, aim, eff)
	party.struck(ball.x, ball.z, aim, club, eff)
	if peg: ball.y += PEG
	from = Vector2(ball.x, ball.z)
	ball.dry = from
	strokes += 1
	carry = -1
	_hit_y = ball.y
	_hit_at = time
	if Course.mats:
		hits += 1
		_same = {aim = aim, club = club, pitch = pitch, shot = shot}
	shots.append({c = club, d = -1.0, to = "", n = c.n})
	if party.sides.on(): shots[-1].who = party.name_
	career.struck(c, lie, r)
	shot = "normal"
	_path.clear()
	_flawless = r.perfect or r.pure
	shake = 0.0 if c.putt else eff
	Sfx.strike(c, eff, "fairway" if peg else lie, r.u, 1.0, _flawless)
	if c.putt: return
	if lie == "sand": # the club thumps down into it
		shake = maxf(shake, .5 + eff * .7)
	elif lie in ["rough", "deep"]: # and tears through grass
		shake = maxf(shake, eff * (1.1 if lie == "rough" else 1.6))

## A perfect speed is not yet a full shot: it also needs a full backswing.
func _short_of_full() -> String:
	var back := sw.top / sw.max_back()
	return ", %d%% back" % roundi(back * 100) if not sw.club.putt and back < .94 else ""

## Your first few swings show how fast you swing, and that is 100% from then on.
func _learn() -> void:
	var n := sw.learn()
	if not n: return
	if n == Swing.LEARN and sw._kind(): _options()
	var kind := "full swing" if sw._kind() else "short swing"
	hud.say("", "Learning your %s: %d of %d" % [kind, n, Swing.LEARN] if n < Swing.LEARN else "That is your usual %s, so it counts as 100%% now%s" % [kind, ". Swing sensitivity: " + Hud.percent(swing_sens()) if sw._kind() else ""], 3)
	_save.call_deferred()

func _tear(c: Dictionary, lie: String, x: float, z: float, dir: float, power: float) -> void:
	var at := Vector3(x, Course.ground(x, z), z)
	var f := Vector3(sin(dir), 0, -cos(dir))
	if Course.mats and Course.d_tee(x, z) < 0: return # a mat stays whole
	if lie == "sand":
		world.scar(at.x - f.x * .06, at.z - f.z * .06, dir, -(.26 + .16 * power))
		fx.burst("sand", 210, at, dir, 3.6 + 3.4 * power, 3.4 + 2.6 * power, .0085)
	elif c.h == "wood":
		if Course.d_tee(at.x, at.z) < 0: return
		world.scar(at.x, at.z, dir, .10)
		fx.burst("grass", 26, at, dir, 2.6, 1.8, .004)
	else: # a good iron strikes the ball first, so the turf goes from just in front of it
		world.scar(at.x + f.x * .012, at.z + f.z * .012, dir, (.12 + .12 * power) * (.8 if lie == "deep" else 1.0))
		fx.burst("soil" if lie != "desert" else "dust", int(46 * power + 10), at + f * .08, dir, 2.2 + 3.2 * power, 1.8 + 1.8 * power, .0068)
		if lie == "desert": return # no grass there
		if lie in ["rough", "deep"]: fx.burst("grass", 60 if lie == "rough" else 130, at, dir, 2.2 + 3 * power, 2.4 + 2 * power, .0062)
		fx.burst("grass", 34, at + f * .08, dir, 1.8 + 2.8 * power, 1.8 + 1.6 * power, .0042)

func _log(to: String) -> void:
	if shots: shots[-1].merge({d = Course.hyp(ball.x - from.x, ball.z - from.y), to = to}, true)
	career.ended(to, Course.hyp(ball.x - from.x, ball.z - from.y))

func _rest() -> void:
	phase = "wait"
	if Course.mats:
		_range_rest()
		return
	var lie := Course.surface(ball.x, ball.z)
	_lie = lie
	_log({"green": "Green", "path": "Path"}.get(lie, WHERE.get(lie, "")))
	hud.say(Course.dist_text(shots[-1].d, Ball.CLUBS[shots[-1].c].putt and Course.surface(from.x, from.y) == "green"), note)
	party.sides.landed(ball.x, ball.z)
	var near := Vector2(ball.x - eye.x, ball.z - eye.z).length() < 4
	if near and not (party.sides.on() and party.sides.members(party.sides.mine()).size() > 1): later(func() -> void: walk(Callable()), 1.7)
	else: _come_back(func() -> void: roam(true), 1.9)

## Does something after a while. If the camera is off with the ball by then, it fades out first.
func _come_back(then: Callable, wait: float) -> void:
	later(func() -> void: dimming = chase.on, wait - .36)
	later(then, wait)

func _penalty(title: String, text: String) -> void:
	phase = "wait"
	shots.append({pen = true})
	strokes += 1
	hud.say(title, text)

func _splash() -> void:
	splash_at(Vector2(ball.x, ball.z), Vector2(ball.vx, ball.vz), clampf(ball.vel().length() / 28, .2, 1))
	_log("Water")
	if Course.mats:
		phase = "wait"
		hud.say("In the water", "%s away" % Course.dist_text(shots[-1].d))
		_come_back(_next_ball, 2.2)
		return
	if party.sides.tries():
		var q := _by_the_water()
		_lost_try("In the water", q.x, q.z, 1)
		return
	_penalty("In the water", "One penalty stroke")
	later(func() -> void: _offer("In the water", [_again_here(), _by_the_water()]), 1.7)

## In a scramble your team decides which ball to play, and only pays for one that is lost if it picks that one.
func _lost_try(title: String, x: float, z: float, cost: int) -> void:
	phase = "wait"
	hud.say(title, "It costs your team nothing unless you pick this ball")
	party.sides.landed(x, z, cost)
	_come_back(func() -> void:
		_put_ball(x, z)
		roam(true), 2.0)

func _put_ball(x: float, z: float) -> void:
	ball.x = x
	ball.z = z
	ball.y = Course.ground(x, z) + Ball.RADIUS

## Where to drop after a ball in the water.
func _by_the_water() -> Dictionary:
	var x: float = ball.dry.x
	var z: float = ball.dry.y
	for i in 80:
		if Course.d_lake(x, z) >= 8: break
		var d := Vector2(Course.d_lake(x + .5, z) - Course.d_lake(x - .5, z), Course.d_lake(x, z + .5) - Course.d_lake(x, z - .5)).normalized()
		x += d.x * .6
		z += d.y * .6
	var isle := here().has("island")
	if isle: # nowhere to drop on the island, so there is a place for it on the near bank
		var s: float = here().length
		while s > 20 and Course.d_lake(x, z) < 8 or s == here().length:
			s -= 1
			var q := Course.along(here(), s)
			x = q[0]
			z = q[1]
	return _spot_to_drop("Drop on the bank in front of the island" if isle else "Drop by the water, where it went in", x, z, 0)

## how: from a ball that rolls in, .2, to a full shot, 1.
func splash_at(at: Vector2, going: Vector2, how: float) -> void:
	var p := Vector3(at.x, Course.level(at.x, at.y), at.y)
	fx.splash(p, going, how)
	world.ring(at, .45 + how * .75)
	Sfx.play("plunge", Sfx.PLUNGE * clampf(1.2 - p.distance_to(cam.position) / 220, .15, 1) * (.45 + .55 * how), 1.15 - .15 * how)

func _out() -> void:
	_log("Out of bounds")
	if Course.mats:
		_range_rest()
		return
	if party.sides.tries():
		var e := _edge_of_play()
		_lost_try("Out of bounds", e.x, e.y, 2)
		return
	_penalty("Out of bounds", "")
	later(func() -> void:
		var p := _edge_of_play()
		_offer("Out of bounds", [_again_here(), _spot_to_drop("Drop where it went out, at the edge of the fairway", p.x, p.y, 1)]), 1.5)

# ---------- where to play from after a penalty ----------
## The same shot again, which the rules always allow for one stroke.
func _again_here() -> Dictionary:
	var tee := Course.tee_here(from.x, from.y) == hole
	return {say = "Tee off again" if tee else "Play again from the same spot", x = from.x, z = from.y, cost = 0, walk = false}

func _spot_to_drop(say: String, x: float, z: float, cost: int) -> Dictionary:
	return {say = say, x = x, z = z, cost = cost, walk = true}

## Beside the fairway, level with where the ball crossed the edge of the course, measured along the hole.
func _edge_of_play() -> Vector2:
	var h := here()
	var out := Vector2(ball.x, ball.z)
	var s: float = Course.line_at(h, out.x, out.y)[1]
	var best := from
	while s > 0:
		var q := Course.along(h, s)
		var mid := Vector2(q[0], q[1])
		var across := Vector2(-q[3], q[2])
		var side := 1.0 if (out - mid).dot(across) >= 0 else -1.0
		for off: float in [2.0, 4.0, 0.0, 7.0, -4.0]:
			var p: Vector2 = mid + across * side * (h.wide + off)
			if Course.surface(p.x, p.y) in ["fairway", "rough"] and not Course.is_out(p.x, p.y) and Course.d_lake(p.x, p.y) > 8 and Course.d_house(p.x, p.y) > 3 and Course.tee_here(p.x, p.y) < 0 \
					and not Course.trees_near(p.x, p.y).any(func(t: Dictionary) -> bool: return Course.hyp(t.x - p.x, t.z - p.y) < 2.5): return p
		s -= 3
	return best

func _offer(title: String, spots: Array) -> void:
	relief.assign(spots)
	var next := party.sides.after()
	var list := []
	for r in relief:
		var n: int = 1 + r.cost
		list.append([r.say, "%d penalty stroke%s. %s %s shot, %s to the pin." % [n, "" if n == 1 else "s", next + " plays the" if next else "Your", nth(strokes + r.cost), Course.pin_text(r.x, r.z)]])
	hud.offer_drop(title, list)
	if not paused: _capture(false)

func _no_relief() -> void:
	dropping = false
	relief.clear()
	hud.offer_drop("", [])

func take_drop(i: int) -> void:
	if i >= relief.size() or paused: return
	var r := relief[i]
	_no_relief()
	_capture(true)
	for n: int in r.cost:
		strokes += 1
		shots.append({pen = true})
	dropping = true
	var put := func() -> void:
		dropping = false
		_put_ball(r.x, r.z)
		party.sides.landed(r.x, r.z)
	if not r.walk: walk(put)
	else:
		dimming = chase.on
		later(func() -> void:
			put.call()
			roam(true), .36)

func _holed() -> void:
	phase = "wait"
	_log("In the hole")
	if Course.mats:
		drop = .001
		Sfx.play("cup", .8)
		hud.say("In the hole", "%s, %s" % [shots[-1].n, Course.dist_text(shots[-1].d)], 4)
		_come_back(_next_ball, 3)
		return
	scores.append(strokes)
	career.hole_done(strokes)
	party.sides.holed()
	if scores.size() == 18 and scores.min() > 0 and not party.sides.on(): # what a team scored is not your own best round
		totals.append(total())
		if totals.size() > 200: totals = totals.slice(-200)
		career.round_done()
	_post()
	_save()
	drop = .001
	Sfx.play("cup", .8)
	_come_back(_finish, 1.5 if chase.on else .9)

## A whole round goes to the leaderboards.
func _post() -> void:
	if fair and not party.sides.on() and board_total() > 0: online.finished(Course.id, board_total())

## Your round as the leaderboards count it, conceded holes and all, or 0 if it is not a whole one.
func board_total() -> int:
	if scores.size() < 18: return 0
	var sum := 0
	for i in 18:
		var n: int = scores[i] if scores[i] > 0 else stood.get(i, 0)
		if n <= 0: return 0
		sum += n
	return sum

func total() -> int:
	return scores.reduce(func(a: int, b: int) -> int: return a + maxi(b, 0), 0)

## The hole is over: say how it went, and send you to the next tee.
func _finish() -> void:
	ended = time
	var over: int = strokes - here().par
	var n : String = "Hole in one" if strokes == 1 else {-3: "Albatross", -2: "Eagle", -1: "Birdie", 0: "Par", 1: "Bogey", 2: "Double bogey"}.get(over, "%d over par" % over)
	var par := 0
	for i in scores.size(): par += Course.holes[i].par if scores[i] > 0 else 0
	var so := "level par" if total() == par else "%d %s par" % [absi(total() - par), "over" if total() > par else "under"]
	var gone := scores[-1] < 0 # nobody holed out for you
	var giver := party.given() if scores[-1] == Tally.GIVEN else ""
	if gone: n = "The %s is yours" % nth(hole) if scores[-1] == Tally.GIVEN else "%s conceded the %s" % ["You" if not party.sides.on() or party.sides.ball.by == party.net.me else party.named(party.sides.ball.by), nth(hole)]
	if scores.size() >= 18:
		if phase in ["roam", "drive"]: from = Vector2(P.x, P.z) # a partner holed out: you stay where you are
		phase = "done"
		_end_chase() # or the screen would stay faded out behind a long putt
		held.card_up = false
		scope(false)
		hud.chart.visible = false
		hud.wheel.visible = false
		hud.pin.text = "Round finished"
		var whole: bool = scores.min() >= 0 # a conceded hole has no score
		hud.sub.text = "%d strokes, %s" % [total(), so] if whole else ""
		hud.hush()
		_ending = [n if gone else "%s on the last" % n, "Round finished in %d, %s" % [total(), so] if whole else "Round finished"]
		_round_page()
		if not paused: _capture(false)
		return
	hole += 1
	new_hole()
	if not phase in ["roam", "drive"]: roam(true) # unless you were on your way while a partner holed out
	if gone: hud.say(n, "%sThe %s tee is next." % [giver + " conceded it. " if giver else "", nth(hole)], 5)
	else: hud.say(n, "%d on the %s, %s so far. The %s tee is next." % [scores[-1], nth(hole - 1), so, nth(hole)], 5)

var _ending := ["", ""] ## how the last hole and the round went, in words

## Fills in the page after the round. In a group again and again, while the others come in.
func _round_page() -> void:
	var c := hud.round_end.card
	_fill(c)
	c.hole = -1
	var sum := RoundEnd.counted(scores)
	c.shots = [("You: " if party.on and not party.sides.on() else "") + sum] if sum else []
	career.result()
	var won := party.verdict() if party.on else ""
	var out: Array[String] = []
	if party.on: out = party.still_out()
	var note := ""
	if out: note = "Waiting for %s to finish." % Party.listed(out)
	elif party.on and party.host: note = party.not_yet()
	elif party.on: note = "The host starts the next round."
	if party.on: note += (" " if note else "") + "Exiting leaves the group."
	var sent := _sent_words()
	if sent: note += (" " if note else "") + sent
	hud.round_end.tell(won if won else _ending[1], "%s. %s." % [_ending[0], _ending[1]] if won else _ending[0] + ".", note, "Play again" if not party.on else "Next round" if party.host else "", out.is_empty() and not (party.on and party.host and party.not_yet()))

## What became of your round on the leaderboards.
func _sent_words() -> String:
	if not Online.on() or party.sides.on() or board_total() <= 0: return ""
	if not fair: return "It does not count for the leaderboards, as you played a hole again or started before they were there."
	if not online.known(): return "Join the leaderboards to add this round."
	var n := " as %d, with a score for the conceded holes" % board_total() if scores.min() < 0 else ""
	return "It is on its way to the leaderboards%s." % n if online.waiting.has(Online.board(Course.id)) else "Sent to the leaderboards%s." % n

var ended := -9.0 ## when your last hole ended
const HOLD := 1.5 ## seconds to hold the key before the hole is conceded
var conceding := 0.0

## Whether you may concede: in match play, with your ball on the green, and not in the middle of a shot. It need not be your turn.
func may_concede() -> bool:
	if not party.contest() or in_hand or paused or relief or not phase in ["aim", "roam", "drive"] or scores.size() != hole: return false
	if held.card_up or held.scope_up or hud.chart.visible: return false
	var b := Vector2(party.sides.ball.x, party.sides.ball.z) if party.sides.on() else Vector2(ball.x, ball.z)
	return (not party.sides.on() or party.sides.ball.n > 0) and Course.surface(b.x, b.y) == "green"

func _concede(dt: float) -> void:
	var may := may_concede()
	conceding = conceding + dt if may and Keys.down("concede") else 0.0
	if conceding >= HOLD:
		may = false
		_without_score(Tally.GAVE)
	elif phase in ["aim", "roam", "drive"] and scores.size() == hole and party.given():
		may = false
		_without_score(Tally.GIVEN)
	hud.show_concede(may, conceding / HOLD)

## The hole ends for you without holing out: you conceded it, or it was given to you.
func _without_score(n: int) -> void:
	conceding = 0
	stood[scores.size()] = Tally.stand_in(n, strokes, here().par, Course.hyp(ball.x - Course.pin.x, ball.z - Course.pin.y), Course.surface(ball.x, ball.z) == "green" and not in_hand)
	scores.append(n)
	career.hole_done(n)
	party.sides.holed()
	_post()
	_finish()

## A partner has played your team's ball, or the team has picked one: it lies there now, and everyone goes on from it. See Sides.
func take_over(b: Dictionary) -> void:
	var o: Array = b.o
	var lost := false
	if o.size() == scores.size() + 1 and o.slice(0, -1) == Array(scores) or o.size() >= 18:
		scores.assign(o)
		hole = scores.size() - 1
		strokes = scores[-1]
		career.hole_done(strokes)
		_finish()
		if phase == "done": return
	elif o.size() != scores.size() or o.slice(0) != Array(scores): # you have only just joined them
		lost = o.size() != scores.size()
		scores.assign(o)
		if lost:
			hole = o.size()
			new_hole()
	strokes = b.s
	shots = Sides.unpack(b.k)
	if b.n:
		var moved := in_hand or Vector2(ball.x - b.x, ball.z - b.z).length() > .01
		in_hand = false
		_put_ball(b.x, b.z)
		ball.dry = Vector2(b.x, b.z)
		_lie = Course.surface(b.x, b.z)
		if moved:
			_aside = Vector3.INF # you stand where it was
			if phase == "aim" and not loose(): roam(false)
			lined = {}
		elif phase == "aim": aids()
	if lost: walk(Callable())

func toggle_card() -> void:
	show_card(not held.card_up)

func show_card(on: bool) -> void:
	if on and phase in ["swing", "back", "menu", "fading", "done"]: return
	if on and Course.mats:
		hud.say("", "There is no scorecard on the driving range", 1.8)
		return
	if on == held.card_up: return
	held.card_up = on
	Sfx.play("paper", .3)
	if not on: return
	scope(false)
	hud.chart.visible = false
	print_card()

## Writes the scores on the card, which the others hold too.
func print_card() -> void:
	var c := held.card
	_fill(c)
	c.hole = hole
	c.shots = []
	var n := 0
	var green := false # where the last shot ended, and there a putt is told in feet
	for s in shots:
		n += 1
		c.shots.append("Shot %d: %s" % [n, "penalty stroke" if s.has("pen") else (s.who + ", " if s.get("who") else "") + "%s, %s, %s" % [s.n, Course.dist_text(s.d, green and Ball.CLUBS[s.c].putt), s.to.to_lower()] if s.d >= 0 else "%s, in the air" % s.n])
		green = s.get("to", "") == "Green"
	held.refresh()

## Everyone's scores, and what it says at the bottom.
func _fill(c: Card) -> void:
	c.players = _rows()
	c.foot = "Best round %d, average %d over %d." % [totals.min(), roundi(float(totals.reduce(func(a: int, b: int) -> int: return a + b, 0)) / totals.size()), totals.size()] if totals else "Finish all eighteen holes to post a round."
	_match_words(c)

func _match_words(c: Card) -> void:
	c.tally = {}
	if not party.match_play(): return
	var r := party.standing()
	c.tally = r.t
	if r.names.size() > 1: c.foot = "Match play. %s." % Tally.stands(r.names, r.t)

## Whose scores go on the card.
func _rows() -> Array:
	return party.rows() if party.on else [{n = "You", s = scores, now = strokes}]

# ---------- the driving range ----------
var target := 0 ## the green you play at, or that the ball is nearest to
var mat := 3 ## the one you hit from
var hits := 0
var longest := 0.0
var _hit_y := 0.0 ## and how high it lay
var carry := -1.0 ## how far the last ball flew. Below nought while it is in the air
var _hit_at := 0.0
var _same := {} ## the club and the line of the last ball, for the next one

func _range_words() -> void:
	hud.pin.text = "Driving range"
	hud.sub.text = "Ball %d" % (hits + 1) + (". Longest %s" % Course.dist_text(longest) if longest > 0 else "")

func _aim_at(x: float, z: float) -> void:
	var best := INF
	for i in Course.holes.size():
		var d := Course.hyp(Course.holes[i].gx - x, Course.holes[i].gz - z)
		if d < best: best = d; target = i
	Course.pin = here().pin

## The mat you stand at, if nobody else hits from it. Otherwise -1.
func _mat_here() -> int:
	for i in Course.mats.size():
		var m := Course.mats[i]
		if absf(P.x - m.x) < 2 and absf(P.z - m.y) < 2.8 and not party.at_mat(m): return i
	return -1

func _free_mat() -> int:
	for i in Course.mats.size():
		var m: int = [3, 4, 2, 5, 1, 6, 0, 7][(i + (party.slot if party.on else 0)) % 8]
		if not party.at_mat(Course.mats[m]): return m
	return 3

## Puts a ball on a mat, in its middle or as near as it can be to a place. There is a basket to the right, where a left-hander would stand.
func _to_mat(i: int, at := Vector2.INF) -> void:
	mat = i
	var m := Course.mats[i]
	var p := m if at == Vector2.INF else at.clamp(m - Vector2(.9, .5), m + Vector2(.9 if sw.way > 0 else .3, .5))
	ball.x = p.x
	ball.z = p.y
	ball.y = Course.ground(ball.x, ball.z) + Ball.RADIUS

## How the ball did, and then the next one.
func _range_rest() -> void:
	phase = "wait"
	_log("Range")
	world.bays.leave(ball.x, ball.z)
	var d: float = shots[-1].d
	var said := []
	if carry > 0 and not Ball.CLUBS[club].putt:
		longest = maxf(longest, d)
		said.append("Carried %s" % Course.dist_text(carry))
	var aside := (ball.x - from.x) * cos(aim) + (ball.z - from.y) * sin(aim)
	if absf(aside) > 2: said.append("%s %s of your line" % [Course.dist_text(absf(aside)), "right" if aside > 0 else "left"])
	elif d > 18: said.append("dead straight")
	var text := ", ".join(said)
	if ball.to_pin() < 14: text += ("\n" if text else "") + "%s from the %d yd flag" % [Course.pin_text(ball.x, ball.z), Course.yards(target)]
	hud.say(Course.dist_text(d), text)
	_come_back(_next_ball, 2.6)

func _next_ball() -> void:
	if phase != "wait" and not ball.moving: return
	_timers.clear()
	ball.moving = false
	if not chase.on: _lay_ball()
	else:
		_stays = true
		phase = "fading"
		later(_lay_ball, .4)

func _lay_ball() -> void:
	var was := eye
	var far := chase.on
	strokes = 0
	shots.clear()
	in_hand = true
	drop = 0
	hud.feedback.visible = false
	_to_mat(mat, from)
	lined = {x = ball.x, z = ball.z, aim = _same.aim, club = _same.club, pitch = _same.pitch}
	shot = _same.shot
	setup()
	if not far:
		look_snap = false
		look_from = was

# ---------- rangefinder ----------
func scope(on: bool) -> void:
	if on == held.scope_up or on and (paused or not phase in ["aim", "roam", "drive"]): return
	held.scope_up = on
	Sfx.play("click", .25)
	if not on: return
	held.card_up = false
	hud.chart.visible = false
	# start on the pin when it is roughly where you are facing
	var d := Course.pin - Vector2(eye.x, eye.z)
	var to := atan2(d.x, -d.y)
	if absf(Buggy.turned(to - (aim if phase == "aim" else yaw))) < .35:
		var up := atan2(Course.ground(Course.pin.x, Course.pin.y) + 1.2 - eye.y, d.length())
		if phase == "aim":
			aim += Buggy.turned(to - aim)
			pitch = up
			aids()
		else:
			yaw += Buggy.turned(to - yaw)
			tilt = up

## Can you see the top of the flag from here?
func _flag_clear(o: Vector3, pin: Vector2) -> bool:
	var top := Course.ground(pin.x, pin.y) + 2.1
	for i in range(1, 160):
		var k := i / 160.0
		if Course.ground(lerpf(o.x, pin.x, k), lerpf(o.z, pin.y, k)) > lerpf(o.y, top, k): return false
	return true

var _beam := 0.0
func _measure() -> void:
	var v := -cam.global_basis.z
	var o := cam.position
	var t := .6
	var what := ""
	var n := 0
	while t < 900 and n < 700:
		var at := o + v * t
		var h := at.y - Course.top(at.x, at.z)
		if h < .02: break
		var tree: Dictionary = {}
		for q: Dictionary in Course.trees_near(at.x, at.z):
			var y: float = (at.y - q.y) / q.s
			var d := Course.hyp(at.x - q.x, at.z - q.z)
			if d < Course.canopy(q.k, y) * .85 * q.s or d < q.tr * 1.2 and y < Course.SPECIES[q.k].y0 + 1: tree = q; break
		if tree: what = "Tree"; break
		t += clampf(h * .5, .12, 1.2 if at.y < Course.ground(at.x, at.z) + 20 else 5.0)
		n += 1
	var seen := t < 900 and n < 700
	var hit := o + v * t
	var pin := Course.pin
	if Course.mats: # the flag nearest to where you look
		var best := -1.0
		for q: Vector2 in Course.holes.map(func(h: Dictionary) -> Vector2: return h.pin) + Course.marks:
			var near := (Vector3(q.x, Course.ground(q.x, q.y) + 1.3, q.y) - o).normalized().dot(v)
			if near > best: best = near; pin = q
	var g := Course.ground(pin.x, pin.y)
	var p := Vector3(pin.x, g + 1.3, pin.y) - o
	if p.normalized().dot(v) > cos(maxf(.008, .8 / p.length())) and _flag_clear(o, pin):
		hit = Vector3(pin.x, g, pin.y)
		what = "Pin"
		seen = true
	var s := hud.scope
	if what == "Pin" and not s.locked: # it tells your hand that it has the flag
		s.beat = 1
		Sfx.play("click", .5, 1.5)
		later(func() -> void: Sfx.play("click", .5, 1.5), .11)
	s.locked = what == "Pin"
	s.distance = ""
	s.what = ""
	if not seen: return
	# over the ball you want the number from the ball, not from your feet
	var from_ball := phase == "aim" and not loose()
	var f := ball.pos() if from_ball else Vector3(o.x, Course.ground(o.x, o.z), o.z)
	var flat := Course.hyp(hit.x - f.x, hit.z - f.z)
	var up := hit.y - f.y
	var straight := Vector2(flat, up).length()
	var putt := on_green() and (what == "Pin" or Course.surface(hit.x, hit.z) == "green")
	var k := Course.FT if putt else Course.YD
	s.unit = "FT" if putt else "YD"
	s.distance = str(roundi(straight * k))
	s.angle = rad_to_deg(atan2(up, maxf(flat, .5)))
	s.plays = str(maxi(0, roundi((flat + up) * k))) # a ball comes down at about 45 degrees, so each yard up is a yard more
	s.what = what if what else {"green": "Green", "water": "Water", "path": "Path"}.get(Course.surface(hit.x, hit.z), WHERE.get(Course.surface(hit.x, hit.z), ""))

## Your ball is on the green, so you count in feet.
func on_green() -> bool:
	return not in_hand and Course.surface(ball.x, ball.z) == "green"

# ---------- walking ----------
func _or_go() -> String:
	return ", or press %s" % Keys.called("go") if party.may_jump() else ""

## Close enough to play: beside your ball, or standing on the right tee.
func near_ball() -> bool:
	if _aside.is_finite(): return true
	if in_hand and Course.mats: return _mat_here() >= 0
	if in_hand: return Course.d_tee_of(here(), P.x, P.z) < 1.2
	return Vector2(P.x - ball.x, P.z - ball.z).length() < 2.6

## Where a ball goes that you put down in front of you: as far ahead as you stand behind it, so that your view stays where it is.
func _before_you() -> Vector2:
	var ahead := 3.0 if lined and Ball.CLUBS[lined.club].putt else 2.7 # as in _view
	return Vector2(P.x + sin(yaw) * ahead + cos(yaw) * sw.way * .12, P.z - cos(yaw) * ahead + sin(yaw) * sw.way * .12)

## Tees the ball up there, or as near to it as you may.
func _tee_up(at: Vector2) -> void:
	var p := Course.tee_spot(here(), at, _clear)
	ball.x = p.x
	ball.z = p.y
	ball.y = Course.ground(p.x, p.y) + Ball.RADIUS

## No friend's ball there, and no buggy.
func _clear(p: Vector2) -> bool:
	return buggy.gap(p.x, p.y) > 1.8 and party.clear(p)

func roam(face: bool) -> void:
	if phase == "aim" and not _place.is_finite(): lined = {x = ball.x, z = ball.z, aim = aim, club = club, pitch = pitch}
	if look_snap: _view(0) # you have only just been put here, and your eyes are still where you were
	P = eye
	_end_chase()
	vel = Vector2.ZERO
	yaw = atan2(ball.x - P.x, -(ball.z - P.z)) if face else aim
	tilt = -.04 if face else pitch
	_land()
	phase = "roam"

func _end_chase() -> void:
	if chase.on: fov = 62
	chase.stop()
	dimming = false

func line_up() -> void:
	var was := eye
	if in_hand:
		if Course.mats: _to_mat(_mat_here(), _before_you())
		else: _tee_up(_before_you())
		if lined: lined.merge({x = ball.x, z = ball.z}, true) # you put it down somewhere else, for the same shot
	setup()
	look_snap = false
	look_from = was

func _key(a: Key, b: Key) -> float:
	if paused: return 0.0
	return float(Input.is_physical_key_pressed(a)) - float(Input.is_physical_key_pressed(b))

## Jumping works as in Counter-Strike. In the air you can only push up to a small speed in the direction you ask for. Turn with the mouse while holding A or D,
## and that push is always a little to one side of the way you are going, so it adds to your speed. The ground takes the extra speed away unless you jump again at once.
const HOP := 6.0 ## metres a second, upwards
const FALL := 17.0
const PUSH := .95 ## the most the air lets you push, metres a second
const GRIP := 60.0 ## how quickly, metres a second each second
const FASTEST := 21.0

func _stroll(dt: float) -> void:
	var turned := yaw - _yaw_was
	_yaw_was = yaw
	var n := maxi(1, ceili(dt / .01))
	for i in n: _stride(dt / n, yaw - turned * (1 - float(i + 1) / n))
	_where()

## Whether there is water here that you cannot walk into: a lake or the sea, but not a stream.
func _kept_out(x: float, z: float) -> bool:
	return Course.is_wet(x, z) and not Course.wading(x, z)

var _soaked := 0.0
## Into the stream with both feet. how: 0 to 1.
func _plunge(how: float) -> void:
	dip = .10 + .10 * how
	vel *= .5
	splash_at(Vector2(P.x, P.z) + Vector2(sin(yaw), -cos(yaw)) * .35, vel * .3, how * .8)

func _stride(dt: float, face: float) -> void:
	var d := Vector2(Keys.pull("right", "left"), Keys.pull("forward", "back")).limit_length(1)
	var v := 2.0 if duck > .5 else 7.2 if Keys.down("run") else 3.9
	v *= {"sand": .6, "deep": .85, "water": .55}.get(Course.surface(P.x, P.z), 1.0)
	var s := sin(face)
	var c := cos(face)
	var to := Vector2(s * d.y + c * d.x, -c * d.y + s * d.x)
	if hopping and not airborne:
		airborne = true
		sliding = false
		feet = Course.tread(P.x, P.z)
		rise = HOP
		Sfx.play("step", .12, 1.2)
	if airborne:
		if to != Vector2.ZERO:
			var short := PUSH - vel.dot(to.normalized())
			if short > 0: vel += to.normalized() * minf(short, GRIP * dt)
			vel = vel.limit_length(FASTEST)
	elif not _slide(dt, Vector2(s, -c)): vel += (to * v - vel) * (1 - exp(-dt * 7))
	var x := P.x + vel.x * dt
	var z := P.z + vel.y * dt
	var free := Vector2(x, z)
	if Course.is_out(x, z):
		x = P.x
		z = P.z
	if Course.d_house(x, z) < .4 and Course.d_house(x, z) < Course.d_house(P.x, P.z):
		x = P.x
		z = P.z
	# round the buggy, not through it
	var bn := sin(buggy.yaw)
	var bk := cos(buggy.yaw)
	var f := (x - buggy.x) * bn - (z - buggy.z) * bk
	var e := (x - buggy.x) * bk + (z - buggy.z) * bn
	if absf(f) < 1.5 and absf(e) < .92:
		if 1.5 - absf(f) < .92 - absf(e): f = 1.5 * signf(f)
		else: e = .92 * (signf(e) if e else 1.0)
		x = buggy.x + bn * f + bk * e
		z = buggy.z - bk * f + bn * e
	for t: Dictionary in Course.trees_near(x, z):
		var o := Vector2(x - t.x, z - t.z)
		var q: float = t.tr + .3
		if o.length_squared() < q * q and o != Vector2.ZERO:
			o = o.normalized() * q
			x = t.x + o.x
			z = t.z + o.y
	if Course.decks:
		var on := Course.railed(Vector2(P.x, P.z), Vector2(x, z), .3)
		x = on.x; z = on.y
	if _kept_out(x, z):
		if not _kept_out(x, P.z): z = P.z
		elif not _kept_out(P.x, z): x = P.x
		else:
			x = P.x
			z = P.z
	var went := Vector2(x - P.x, z - P.z)
	if not free.is_equal_approx(Vector2(x, z)): vel = (went / maxf(dt, .0001)).limit_length(vel.length()) # whatever you ran into takes your speed
	P.x = x
	P.z = z
	if not airborne and Course.streams:
		var low := Course.tread(x, z)
		if P.y - 1.66 - low > .45 and Course.wading(x, z): # off the edge and down into the stream
			airborne = true
			sliding = false
			feet = P.y - 1.66
			rise = 0
		elif low - (P.y - 1.66) > .45: vel *= exp(-dt * 9) # up over its wall, which takes a moment
	if airborne:
		rise -= FALL * dt
		feet += rise * dt
		var ground := Course.tread(x, z)
		if feet <= ground:
			feet = ground
			airborne = false
			if Course.wading(x, z): _plunge(clampf(-rise / 7, .12, 1))
			elif not hopping:
				dip = clampf(-rise * .016, 0, .16)
				_footstep(1.8, .85)
		return
	if sliding: return
	if _soaked > 0: _soaked -= dt
	if went.length() > .0001 and _soaked <= 0 and Course.wading(x, z): # wading leaves rings behind you
		_soaked = .22
		world.ring(Vector2(x, z), .32)
	var b := bob
	bob += went.length() / (Gait.step_of(maxf(vel.length(), 1) / outfit.tall()) * outfit.tall()) # as far as the legs of your shadow, and of friends, step at this speed
	if floorf(b) != floorf(bob): _footstep(1, 1)

## Crouched at a run, or crouched on the move down a steep enough slope, you slide: the hill speeds you up and the grass slows you down.
var sliding := false
var _swish := 0.0
func _slide(dt: float, face: Vector2) -> bool:
	var speed := vel.length()
	var down := Vector2(Course.ground(P.x - .4, P.z) - Course.ground(P.x + .4, P.z), Course.ground(P.x, P.z - .4) - Course.ground(P.x, P.z + .4)) / .8
	if Course.wading(P.x, P.z): sliding = false; return false
	if not sliding:
		sliding = _low() and (speed > 5.5 or speed > 1.2 and vel.dot(down) > .2 * speed)
		if not sliding: return false
		vel *= 1.12 # the push off
	elif not _low() or speed < 1.1: sliding = false; return false
	var ground := Course.surface(P.x, P.z)
	vel += down * 20 * dt
	speed = vel.length()
	var drag: float = {"sand": 9.0, "deep": 3.2, "rough": 2.6, "path": 4.5, "green": 1.7}.get(ground, 2.0) * (.65 if world.look.frost else 1.0) + speed * speed * .010
	vel = vel.limit_length(maxf(0, speed - drag * dt)).limit_length(FASTEST)
	if speed > 1 and vel.dot(face) > 0: vel = vel.slerp(face * vel.length(), 1 - exp(-dt * .9)) # you lean the way you look
	_swish -= dt
	if _swish <= 0 and speed > 2:
		_swish = .11
		Sfx.play("stepsand", clampf(speed * .008, .02, .14), .75 + speed * .02)
		fx.burst("sand" if ground == "sand" else "dust" if ground == "desert" else "grass", 5, Vector3(P.x, Course.ground(P.x, P.z), P.z) + Vector3(vel.x, 0, vel.y) * .06, atan2(vel.x, -vel.y), speed * .4, 1.3, .006)
	return true

func _low() -> bool:
	return Keys.down("crouch") and not paused and not held.scope_up and not hud.chart.visible

## Where crouching makes sense: on foot, and behind the ball with the putter.
func _may_duck() -> bool:
	return phase == "roam" or phase == "aim" and not loose() and Ball.CLUBS[club].putt
var duck := 0.0 ## how far down you are, 0 to 1

func _footstep(vol: float, pitch: float) -> void:
	var g := Course.surface(P.x, P.z)
	if g == "water":
		var at := Vector3(P.x, Course.level(P.x, P.z), P.z)
		fx.burst("water", 14, at + Vector3(vel.x, 0, vel.y) * .06, atan2(vel.x, -vel.y), 1.2 + vel.length() * .25, 1.6, .005)
		Sfx.play("splash", .09 * vol, 1.5 * pitch + randf() * .3)
		return
	Sfx.play("stepsand" if g == "sand" else "step", {"green": .05, "fairway": .08, "path": .07}.get(g, .15) * vol, pitch * (1.15 if g == "path" else 1.0))

func _land() -> void:
	airborne = false
	sliding = false
	hopping = false
	rise = 0
	dip = 0
	_yaw_was = yaw

## What the top left says while you are getting about.
func _where() -> void:
	if Course.mats:
		_range_words()
		if in_hand and not near_ball(): hud.sub.text = "Walk to any free mat to hit balls"
	elif in_hand:
		var on := Course.tee_here(P.x, P.z)
		hud.pin.text = "%s tee" % nth(hole)
		hud.sub.text = "Par %d, %d yd. " % [here().par, Course.yards(hole)] + (((party.wait_words() if not party.my_turn() else "Click to tee off") if party.open(hole) else "Waiting for %s" % Party.listed(party.behind(hole))) if near_ball() else "This is the %s tee. You play the %s next" % [nth(on), nth(hole)] if on >= 0 else Course.dist_text(Course.hyp(P.x - here().tx, P.z - here().tz)) + " away")
	else:
		hud.pin.text = "%s hole, par %d" % [nth(hole), here().par]
		hud.sub.text = ("At your ball" if near_ball() else "Ball %s away" % Course.dist_text(Vector2(P.x - ball.x, P.z - ball.z).length()))

# ---------- the buggy ----------
## One that you can drive.
func new_buggy() -> Buggy:
	var b := Buggy.new()
	b.keep_off.connect(func() -> void: if not b.loose: hud.say("", "Keep the buggy off the green", 1.5))
	b.bumped.connect(func(v: float) -> void: if not b.loose: shake = maxf(shake, v))
	return b

var _tooting := false
var aboard := "" ## whose buggy you are a passenger in

## The buggy you sit in, your own or a friend's.
func cart() -> Buggy:
	var c: Buggy = party.cart_of(aboard) if aboard else null
	return c if c else buggy

## What the radio calls this buggy.
func _radio_key(c: Buggy) -> String:
	if party.on and party.fleet.on and c in party.fleet.carts: return str(party.fleet.carts.find(c))
	return aboard if aboard and c == cart() else party.net.me if party.net else Radio.ALONE

func _press_radio() -> void:
	var i := radio.press(_radio_key(cart()))
	if i: hud.say(Radio.title(i), "The sound is off" if Sfx.silent("Radio") else Radio.stations[i - 1][1])
	else: hud.say("Radio off", "", 1.5)

## The buggies there are, by what the radio calls them.
func _radios() -> Dictionary:
	var all := {}
	if party.on and party.fleet.on:
		for i in party.fleet.carts.size(): all[str(i)] = party.fleet.carts[i]
		return all
	all[party.net.me if party.net else Radio.ALONE] = buggy
	if party.on: for id: String in party.players: if party.players[id].visible: all[id] = party.players[id].buggy
	return all

var _no_signal := false
func _play_radio(dt: float) -> void:
	radio.follow(dt, _radios(), cam.position, _radio_key(cart()) if phase == "drive" else "")
	var lost := radio.state() == "lost"
	if lost and not _no_signal and phase == "drive": hud.say("No signal", "%s cannot be reached right now" % Radio.title(radio.playing))
	_no_signal = lost

func _by_a_buggy() -> bool:
	if buggy.gap(P.x, P.z) < Dash.NEAR or party.fleet.gap(P.x, P.z) < Dash.NEAR: return true
	for o: Other in party.players.values(): if o.visible and o.buggy.gap(P.x, P.z) < Dash.NEAR: return true
	return false

## What the scorecard and the map in the buggy should say. Far from your own you read them in a friend's, but the hole and the scores are the same.
func _tell_dash() -> void:
	var m := dash.map
	var c := cart()
	m.hole = hole
	m.cart = Vector2(c.x, c.z)
	m.facing = c.yaw
	m.ball = Vector2(ball.x, ball.z) if not in_hand else Vector2.INF
	m.pin = Course.pin
	m.others = hud.map.others
	var k := dash.card
	k.hole = hole
	k.players = [] if Course.mats else _rows()
	k.tally = party.standing().t if not Course.mats and party.match_play() else {}
	k.range_words.assign(["Balls hit: %d" % hits, "Longest: " + (Course.dist_text(longest) if longest > 0 else "none yet")] if Course.mats else [])

## How much further off you can catch a buggy that moves this fast, in metres.
static func reach_for(v: float) -> float:
	return minf(absf(v) * .12, 2)

## The buggy whose wheel you can take from where you stand, or null. It may be rolling.
func _in_reach() -> Buggy:
	var best: Buggy = null
	var d := 4.0
	for c: Buggy in [buggy] + party.fleet.vacant():
		var q := c.gap(P.x, P.z) - reach_for(c.v if c.loose else party.fleet.pace(c))
		if q < d: best = c; d = q
	return best

## Whose buggy you could sit in from here, if it is nearer than one to drive.
func _lift_here() -> String:
	var c := _in_reach()
	return party.lift_near(P, minf(4.5, c.gap(P.x, P.z)) if c else 4.5) if party.on else ""

## Whether the buggy in reach is a moving one.
func _comes_past() -> bool:
	if _lift: return party.players[_lift].pace > JUMP
	var c := _in_reach()
	return absf(c.v) > JUMP and c.loose or party.fleet.pace(c) > JUMP

var _grab := -1.0 ## until when a buggy that comes past still counts for an early press
func ride() -> void:
	if phase == "roam":
		var lift_with := _lift_here()
		var c := _in_reach()
		if not lift_with and not c:
			if time > _grab: _grab = time + .35
			hud.say("", Keys.fill("Press {call} to call the buggy over"), 1.6)
			return
		_grab = -1
		held.card_up = false
		_land()
		phase = "drive"
		if lift_with:
			if party.fleet.on and buggy.loose: buggy.halt() # your own news now says whom you ride with
			aboard = lift_with
			_sat = cart()
			_cart_yaw = _sat.yaw
			_cart_at = Vector2(_sat.x, _sat.z)
			_cart_go = Vector2(sin(_cart_yaw), -cos(_cart_yaw)) * party.players[aboard].pace
			_cart_v = _cart_go.length()
			hud.say("", Keys.fill("Riding with %s. Press {ride} to get out" % party.named(aboard)), 2.4)
			return
		var v := c.v if c.loose else party.fleet.pace(c)
		var mv := c.mv if c.loose else c.yaw
		buggy = c
		buggy.halt()
		buggy.v = v # one that rolls keeps rolling
		buggy.mv = mv
		buggy.heard = 1
	elif aboard: _get_off()
	elif phase == "drive": _step_out()

var _cart_yaw := 0.0
var _sat: Buggy ## the shared one you are a passenger in
var _cart_at := Vector2.ZERO
var _cart_go := Vector2.ZERO ## which way and how fast it takes you
var _cart_v := 0.0

## Sits beside whoever drives. The view turns with the buggy, and you look round as you like.
func _passenger(dt: float) -> void:
	if party.fleet.on:
		var there := party.cart_of(aboard)
		if there: _sat = there
		elif party.players.has(aboard) and party.fleet.held_by(_sat, aboard): return # they are just getting out
		elif party.fleet.slide_over(_sat): # the driver got out, so it is yours now
			var who := party.named(aboard)
			aboard = ""
			_cart_v = 0
			buggy.halt()
			buggy.v = _cart_go.dot(Vector2(sin(buggy.yaw), -cos(buggy.yaw))) # they may have jumped out of it at speed
			buggy.heard = 1
			hud.say("", "%s got out. You have the wheel" % who, 2.4)
			return
	if not party.seat_kept(aboard): # they left, or two of you sat down at once
		_get_off()
		return
	var c := cart()
	var at := Vector2(c.x, c.z)
	if at.distance_to(_cart_at) > 12: # it was called away, or taken to the next tee
		_get_off(_cart_at)
		return
	_cart_go = _cart_go.lerp((at - _cart_at) / maxf(dt, .001), 1 - exp(-dt * 6))
	_cart_v = _cart_go.length()
	yaw += Buggy.turned(c.yaw - _cart_yaw)
	_cart_yaw = c.yaw
	_cart_at = at
	P.x = at.x
	P.z = at.y

var _wheel_here := false ## whether you could take the wheel of one from where you stand
var _lift := "" ## who you could ride with from where you stand

func _get_off(at := Vector2.INF) -> void:
	var go := _cart_go if at == Vector2.INF else Vector2.ZERO
	var c := cart()
	if at == Vector2.INF: at = Vector2(c.x, c.z) if party.cart_of(aboard) else _cart_at
	_alight(at, _cart_yaw, 1, go)

func _step_out() -> void:
	if phase != "drive": return
	var go := Vector2(sin(buggy.mv), -cos(buggy.mv)) * buggy.v
	if absf(buggy.v) > JUMP or buggy.air: buggy.let_go()
	else: buggy.halt()
	_alight(Vector2(buggy.x, buggy.z), buggy.yaw, -1, go)

## Somebody else was at the wheel first.
func leave_wheel() -> void:
	_alight(Vector2(buggy.x, buggy.z), buggy.yaw, -1, Vector2.ZERO)

const JUMP := 1.5 ## faster than this, metres a second, you jump out and keep the speed of the buggy
## Puts you on your feet beside a buggy, on your own side (-1 left, 1 right) unless there is water or a wall. go is how it moves.
func _alight(at: Vector2, facing: float, own_side: float, go: Vector2) -> void:
	var side := Vector2(cos(facing), sin(facing)) * own_side
	for s: float in [1, -1]:
		var to := at + side * s * 1.35
		P = Vector3(to.x, eye.y, to.y)
		if s < 0: side = -side
		if not Course.is_wet(to.x, to.y) and Course.d_house(to.x, to.y) > .4 and (not Course.decks or Course.railed(at, to, .3).is_equal_approx(to)): break
	if Course.decks:
		var on := Course.railed(at, Vector2(P.x, P.z), .3)
		P.x = on.x; P.z = on.y
	aboard = ""
	_cart_v = 0
	_cart_go = Vector2.ZERO
	vel = Vector2.ZERO
	_land()
	phase = "roam"
	if go.length() <= JUMP: return
	vel = (go + side * 1.6).limit_length(FASTEST) # a little away from it, so that it does not catch you
	airborne = true
	feet = maxf(Course.tread(P.x, P.z), eye.y - 1.66)
	rise = 2.6

func call_buggy() -> void:
	if phase != "roam": return
	if buggy.gap(P.x, P.z) < 6:
		hud.say("", "The buggy is right beside you", 1.4)
		return
	if party.fleet.on:
		if not party.fleet.call_over(P, yaw, party.slot % 2): hud.say("", party.fleet.refusal(), 1.8)
		return
	buggy.park(P.x, P.z, yaw)

func _drive(dt: float) -> void:
	var was := buggy.yaw
	buggy.drive(dt, clampf(Keys.pull("forward", "back") + _key(KEY_UP, KEY_DOWN), -1, 1), clampf(Keys.pull("right", "left") + _key(KEY_RIGHT, KEY_LEFT), -1, 1), not paused and Keys.down("jump"))
	if phase != "drive": return
	yaw += buggy.yaw - was
	# the view settles towards where you are heading once you stop looking around
	buggy.idle += dt
	if buggy.idle > .7 and absf(buggy.v) > 1.5 and not held.scope_up:
		var m := 1 - exp(-dt * 3)
		yaw += Buggy.turned(buggy.yaw + (Buggy.turned(buggy.mv - buggy.yaw) * .35 if buggy.drift else 0.0) - yaw) * m
		tilt += (-.07 - tilt) * m
	P.x = buggy.x
	P.z = buggy.z
	_where()

# ---------- every frame ----------
func _process(delta: float) -> void:
	# a slow computer gets simpler graphics by itself
	if phase == "menu": look_for_update(60)
	if Loading.up(): _slow = 0
	elif phase != "menu" and not paused and get_window().has_focus():
		_slow = _slow + delta if delta > 1.0 / 32 else maxf(0, _slow - delta * 2)
		if _slow > 4 and quality > 0:
			_slow = 0
			quality -= 1
			_options()
			_save()
			hud.say("", "Graphics lowered to keep the game smooth. You can change this in the Esc menu.", 4)
	var t := Time.get_ticks_usec()
	if not paused or party.on: tick(minf(delta, .05)) # a game with others goes on behind the menu
	hud.meter.game += (Time.get_ticks_usec() - t) / 1000.0

func tick(dt: float) -> void:
	time += dt
	for t in _timers.duplicate():
		t.t -= dt
		if t.t <= 0 and t in _timers:
			_timers.erase(t)
			t.f.call()
	if _greet.is_valid() and phase != "fading" and not Loading.up() and not hud.tune.visible:
		_greet.call()
		_greet = Callable()
	acc += dt
	const H := 1.0 / 240
	while acc >= H:
		acc -= H
		if phase == "swing" or phase == "wait" and sw.done: sw.step(H)
		elif phase == "back" and (sw.relax(H) or _next_try and absf(sw.a) < .25):
			phase = "aim"
			if tuning: _tuning_club()
			if _next_try: _take_club()
			elif not practice: hud.feedback.visible = false # what a practice swing was like stays to be read
			sw.a = 0
		if ball.moving:
			if Course.mats: _aim_at(ball.x, ball.z)
			ball.step(H)
	if practice and phase == "swing" and sw.done and time - _try_at > 1.2: phase = "back"
	if tuning and phase == "aim" and club != Tune.CLUB[hud.tune.step]: _tuning_club()
	if _to_tune and phase == "aim" and not loose() and time - _hit_at > .5 and party.my_turn() and not held.card_up and not held.scope_up and not hud.wheel.visible: _start_tuning()
	if loose() and _called and _up_now() and (phase in ["aim", "back"] or phase == "swing" and sw.done and time - _try_at > .6):
		_stop_here()
		if near_ball(): hud.say("Your turn", "", 2)
	_take_turns()
	if tuning and (not practice or not phase in ["aim", "swing", "back"]): _stop_tuning()
	if practice and not phase in ["aim", "swing", "back"]:
		practice = false
		hud.feedback.visible = false
	if not practice: _place = Vector2.INF
	if phase == "aim":
		var k := _key(KEY_RIGHT, KEY_LEFT)
		if k:
			aim += k * dt * .5
			aids()
		if not tuning and not held.scope_up and (Keys.pull("forward", "back") or Keys.pull("left", "right")): roam(false)
	if _aimed:
		_aimed = false
		if phase in ["aim", "swing"]: aids()
	if phase == "roam": _stroll(dt)
	elif phase == "drive" and aboard: _passenger(dt)
	elif phase == "drive": _drive(dt)
	if phase != "drive": aboard = ""
	_lift = _lift_here() if phase == "roam" else ""
	_wheel_here = phase == "roam" and _in_reach() != null
	if phase == "roam" and time < _grab and (_lift or _wheel_here) and _comes_past(): ride()
	if buggy.loose:
		buggy.heard = 1 / (1 + buggy.gap(cam.position.x, cam.position.z) / 10)
		buggy.drive(dt, 0, 0, false)
	buggy.pose(dt, buggy.loose or phase == "drive" and not aboard)
	if ball.moving:
		if not ball.rolling and not Ball.CLUBS[club].putt and _path.size() < 900: _path.append(ball.pos())
	fx.tick(dt)
	world.water(dt, cam.position)
	world.wild.tick(dt, cam, Vector2(cam.position.x, cam.position.z), ball.pos() if ball.moving else Vector3.INF, hole, fx)
	career.tick(dt)
	_concede(dt)
	_view(dt)
	_show(dt)

var _stays := false ## the screen fades out after a shot, so you are still where you hit it

## You have hit the ball and still stand where it lay, for yourself and for everybody else.
func played() -> bool:
	return ball.moving or phase in ["wait", "done"] or phase == "fading" and _stays

func _view(dt: float) -> void:
	dirs()
	duck = move_toward(duck, 1.0 if _may_duck() and _low() and not airborne else 0.0, dt / .22)
	var bent := smoothstep(0, 1, duck)
	_aside_now = move_toward(_aside_now, float(practice and not loose()), dt / .25)
	var o := swings_at()
	var org := Vector3(o.x, Course.ground(o.x, o.y), o.y)
	var over := phase in ["swing", "back", "wait", "done"]
	step += ((1.0 if over else 0.0) - step) * (1 - exp(-dt * (6.5 if over else 5.0)))
	if over and step > .995: step = 1
	var c := Ball.CLUBS[club]
	var putt: bool = c.putt
	var e := smoothstep(0, 1, step)
	var out := R * sw.way # from you to the ball: a left-hander stands on its other side
	var low := bent if putt else 0.0 # down behind the ball, to read the putt
	var behind := org - F * (3.0 if putt else 2.7) - out * .12 * (1 - low)
	behind.y = Course.ground(behind.x, behind.z) + lerpf(1.66, .42, low)
	if loose(): behind = Vector3(_place.x, Course.tread(_place.x, _place.y) + 1.66, _place.y)
	var tip := lerpf(pitch, pitch * .3 - .03, low)
	var above := org - out * _eyes_from(c) # your eyes are nearly over the ball when you putt, so your hands hang clear of the head
	above.y = org.y + (1.5 if putt else 1.58)
	if over: # the body turns a touch with the club, which sells the weight
		above -= F * clampf(sw.a, -2.5, 3.5) * .012
		above.y -= sin(clampf(sw.a, 0, 3.2)) * .018
	var at := behind.lerp(above, e)
	var q := Quaternion(Basis.looking_at(Vector3(F.x * cos(tip), sin(tip), F.z * cos(tip))))
	var down := Basis.looking_at(org + F * (.03 if putt else .05) + out * .12 - above) # how you look once you are over the ball
	if step > .001:
		q = q.slerp(Quaternion(Basis.looking_at(org + F * (.03 if putt else .05) + out * .12 - at)), e)
	var want := 62.0
	if hit_it() and over: # the head comes up to follow the ball
		if chasing: chase.tick(dt, ball, at, Vector2(ball.x, ball.z).distance_to(from), Vector2(F.x, F.z), putt)
		var d := ball.pos() - (chase.at if chase.on else at)
		follow = minf(1, follow + dt * (1.4 if putt else 2.6))
		q = q.slerp(Quaternion(Basis.looking_at(d)), smoothstep(0, 1, follow))
		want = clampf(70 - d.length() * 2.6, 24, 62) if putt else clampf(66 - d.length() * .32, 44 if chase.on else 13, 62)
	else: follow = 0
	var walking := phase in ["roam", "drive"]
	if phase == "roam":
		if airborne: P.y = feet + 1.66
		else:
			var to_ := Course.tread(P.x, P.z) + 1.66
			P.y += (to_ - P.y) * (1 - exp(-dt * (12 if to_ - P.y < .45 else 5))) # slower up a wall
		dip *= exp(-dt * 8)
		at = P + Vector3(0, (1 - cos((bob - .3) * TAU)) * .5 * lerpf(.022, .052, clampf((vel.length() - 2) / 5, 0, 1)) * clampf(vel.length() / 2, 0, 1) * (1 - bent) - dip - bent * (.95 if sliding else .72), 0)
		want += clampf((vel.length() - 7.2) / 12, 0, 1) * 12
		q = Quaternion(Basis.looking_at(Vector3(sin(yaw) * cos(tilt), sin(tilt), -cos(yaw) * cos(tilt))))
	elif phase == "drive":
		var car := cart()
		at = car.transform * Vector3(.27 if aboard else -.27, 1.5, .36)
		P.y = at.y
		q = Quaternion(Basis.looking_at(Vector3(sin(yaw) * cos(tilt), sin(tilt), -cos(yaw) * cos(tilt))))
		q = Quaternion(Vector3.UP, car.lean).slerp(Quaternion.IDENTITY, .45) * q
		want = 66 + clampf((_cart_v if aboard else absf(buggy.v)) / 15, 0, 1) * 9 + (9 if buggy.boost and not aboard else 0)
	if held.looking():
		want = 9.5
		q *= Quaternion(Vector3.UP, sin(time * 1.3) * .0008 + sin(time * 3.1) * .0003) * Quaternion(Vector3.RIGHT, sin(time * 1.7 + 1) * .0007) # a hand is never quite still
	if look_from != Vector3.INF:
		look_off = look_from - at
		look_from = Vector3.INF
	look_off *= 0.0 if walking else exp(-dt * 5)
	at += look_off
	if look_snap:
		look_off = Vector3.ZERO
		at = behind
		look = q
		look_snap = false
	look = look.slerp(q, 1 - exp(-dt * ((7.0 if look_off.length() > .2 else 26.0) if phase == "aim" or walking else 18.0))).normalized()
	fov += (want - fov) * (1 - exp(-dt * (14.0 if held.looking() or fov < 40 and walking or fov < 40 and phase == "aim" else 5.0 if phase == "drive" else 2.2)))
	eye = at
	cam.transform = Transform3D(Basis(look), chase.at if chase.on else at)
	if shake > .01:
		cam.rotate_object_local(Vector3.BACK, sin(time * 70) * shake * .007)
		cam.rotate_object_local(Vector3.RIGHT, cos(time * 83) * shake * .006)
		shake *= exp(-dt * 9)
	cam.fov = fov
	me.visible = walking or over and step > .03 and not (chase.on and chase.at.distance_to(at) > 1.5)
	held.follow(cam, dt, minf(vel.length(), 7.2) * (0.0 if airborne else 1.0) if phase == "roam" else (_cart_v if aboard else absf(buggy.v)) * .3 if phase == "drive" else 0.0)
	hud.scope.visible = held.looking()
	hud.play.visible = not phase in ["menu", "done"] and not held.looking() # after the round the page says it all
	hud.scope.beat = maxf(0, hud.scope.beat - dt * 5)
	_beam -= dt
	if not held.looking():
		_beam = 0
		hud.scope.locked = false
	elif _beam <= 0: # it reads a few times a second, like a real one
		_beam = .16
		_measure()
	if phase == "drive": me.sit(cart(), not aboard and not held.card_up and not held.scope_up)
	elif walking: me.stand(P.x, P.z, yaw, lift() - bent * .6, bob / 2)
	elif me.visible:
		var see := Transform3D.IDENTITY
		if step < 1: # your arms and club are where they will be in your view, and come up into it as you get there
			var over_ := Transform3D(down, above)
			see = Transform3D(cam.basis.orthonormalized(), at - cam.basis.y * .55 * (1 - e)).interpolate_with(over_, smoothstep(.9, 1, e)) * over_.affine_inverse()
		me.pose(club, sw, org, above, F, R, see)

func _show(dt: float) -> void:
	var at := ball.pos()
	var tee := teed()
	_peg.visible = tee
	if tee:
		at.y += PEG
		_peg.position = Vector3(ball.x, at.y - Ball.RADIUS - .012, ball.z)
	if drop > 0:
		drop += dt
		var rest := Course.pin + (from - Course.pin).normalized() * .045 # against the liner, beside the pole
		at = Vector3(lerpf(ball.x, rest.x, minf(1, drop * 8)), ball.y - minf(World.DEEP, drop * drop * 6), lerpf(ball.z, rest.y, minf(1, drop * 8)))
	_ball_mesh.position = at
	_spin(dt)
	_ball_mesh.basis = _turn.scaled(Vector3.ONE * (clampf((at.distance_to(cam.position) - 3) * .5, 1, 3) if chase.on and ball.moving else 1.0)) # a little larger in flight, or you would lose it
	_ball_mesh.visible = not in_hand or not loose() and phase in ["aim", "swing", "back", "menu"]
	if party.sides.mate_hits() and not ball.moving: _ball_mesh.visible = false # it is the one they are playing
	if not ball.moving and not in_hand and drop == 0: _ball_mesh.position.y -= {"deep": .012, "sand": .014, "rough": .005}.get(_lie, 0.0) # it sits down in grass and sand
	var putt: bool = Ball.CLUBS[club].putt
	var walking := phase in ["roam", "drive"]
	_aim_line.visible = not loose() and (phase == "aim" or phase == "swing" and not hit_it())
	_ring.visible = phase == "aim" and not putt and not tuning and not loose()
	_ghost_ring.visible = _ring.visible
	_risk.visible = _ring.visible
	_draw_trail()
	var far := at.distance_to(cam.position)
	var marked := not walking and ((ball.moving or phase == "wait") and far > 22) and drop == 0 and not cam.is_position_behind(at)
	hud.mark = cam.unproject_position(at) if marked else Vector2(-1, -1)
	hud.goal = Vector2.INF
	hud.row.visible = not walking and not held.card_up
	if held.card_up: hud.gauge.modulate.a = 0
	if walking and not near_ball() and not held.card_up and not party.sides.mate_hits(): # not where a partner is hitting your ball from, or has just hit it
		var start := Vector2(here().tx, here().tz) if not Course.mats else Course.mats[mat]
		var to := Vector3(start.x, 0, start.y) if in_hand else ball.pos()
		to.y = Course.ground(to.x, to.z) + (Ball.RADIUS if held.looking() else .4) # through the glass you see how far above the ball that is
		hud.goal_text = ("Your mat  " if Course.mats else "%s tee  " % nth(hole) if in_hand else "Ball  ") + Course.dist_text(Course.hyp(to.x - P.x, to.z - P.z))
		var local := cam.global_transform.affine_inverse() * to
		hud.goal = cam.unproject_position(to) if local.z < -.1 else hud.play.size / 2 + Vector2(signf(local.x) * 9999, 2000)
	hud.scope.goal = hud.goal if held.looking() else Vector2.INF
	hud.scope.goal_text = hud.goal_text
	var plan := phase == "aim" and not tuning and not loose() and not putt and not held.card_up and not held.scope_up
	hud.spot.visible = plan
	if plan:
		var mid := landing()
		var on := "Out of bounds" if Course.is_out(mid.x, mid.z) else "Water" if Course.is_wet(mid.x, mid.z) else str({"green": "Green", "path": "Path"}.get(Course.surface(mid.x, mid.z), WHERE.get(Course.surface(mid.x, mid.z), "")))
		var gone := Course.dist_text(Course.hyp(mid.x - ball.x, mid.z - ball.z))
		var bad := on in ["Out of bounds", "Water", "Bunker"]
		var said := on
		if risks() and not bad:
			var wet := risks().any(func(p: Vector3) -> bool: return Course.is_wet(p.x, p.z))
			var lost := risks().any(func(p: Vector3) -> bool: return Course.is_out(p.x, p.z))
			bad = wet or lost
			said = "Water with a small miss" if wet else "Out of bounds with a small miss" if lost else on + ", if hit clean"
		hud.spot.look(dt, mid, Vector3(Course.pin.x, Course.ground(Course.pin.x, Course.pin.y), Course.pin.y), aim, said, bad, risks())
		var ahead := cam.global_transform.affine_inverse() * mid
		if ahead.z < -.1:
			hud.goal = cam.unproject_position(mid + Vector3(0, .5, 0))
			hud.goal_text = "%s  %s" % [on, gone] + (" if hit clean" if risks() else "")
	for m: CourseMap in [hud.map, hud.big_map]:
		m.me = Vector2(eye.x, eye.z)
		m.facing = yaw if walking else aim
		var ours := party.fleet.ours() if party.fleet.on else buggy # which is nobody's in free play
		m.buggy = Vector2(ours.x, ours.z) if ours and (phase != "drive" or aboard) else Vector2.INF
		m.carts = party.fleet.carts.filter(func(c: Buggy) -> bool: return c != ours).map(func(c: Buggy) -> Vector2: return Vector2(c.x, c.z)) if party.fleet.on else []
		m.ball = Vector2(ball.x, ball.z) if not in_hand else Vector2.INF
		m.target = Course.mats[mat] if Course.mats and walking else Vector2(here().tx, here().tz) if in_hand and walking else Course.pin
	dash.follow(dt, phase == "drive" or phase == "roam" and _by_a_buggy(), _tell_dash)
	hud.map.visible = walking or phase in ["aim", "wait"] and club != Ball.PUTTER
	var about := walking or loose()
	var read := putt and not loose() and (phase in ["aim", "swing", "back"] or phase == "wait" and ball.moving) and Course.d_green(ball.x, ball.z) < 6 or about and Course.d_green(P.x, P.z) < 9
	if read and not ball.moving: read = _net(about)
	contour += ((1.0 if read else 0.0) - contour) * (1 - exp(-dt * (5 if read else 8)))
	world.follow(cam, at, contour)
	if phase in ["swing", "back"] or phase == "wait" and sw.done: hud.feedback.follow(sw)
	var horn: bool = phase == "drive" and not paused and Keys.down("horn") # the passenger can reach it too
	if horn: cart().honk(maxf(.06, dt * 2) if _tooting else Buggy.TOOT)
	_tooting = horn
	if party.on: party.honk(horn)
	_play_radio(dt)
	if aboard: Sfx.motor(_cart_v if not paused else 0.0, false, false, false)
	else: Sfx.motor(absf(buggy.v) if phase == "drive" and not paused else 0.0, buggy.boost > 0, buggy.air, buggy.drift != 0)
	Sfx.stream(Course.heard(eye))
	Sfx.woods(clampf(Course.trees_near(eye.x, eye.z).size() / 6.0, 0, 1))
	Sfx.swing(sw if phase == "swing" else null)
	if phase != "aim":
		picking = false
		hud.wheel.visible = false
	hud.spin.visible = not putt and not tuning and not loose() and not held.card_up and not held.scope_up and (phase == "aim" or phase in ["swing", "back"] and not hit_it())
	hud.lie.visible = hud.spin.visible and not picking and Course.d_tee(ball.x, ball.z) >= 0
	if hud.lie.visible and phase == "aim": hud.lie.show_lie(lie_slope(), sw.way)
	if hud.spin.visible: hud.spin.show_spin(spin(), Swing.limits(bat(), Course.surface(ball.x, ball.z)), reach().x * Ball.share(bat(), _shown_lie()) * Course.YD, picking)
	hud.show_shots(shots_here() if phase == "aim" and not tuning and not loose() and not held.card_up and not held.scope_up else [], shot_now())
	if tuning:
		hud.tune.follow(sw, phase == "swing")
		if hud.tune.step < 2: hud.feedback.visible = false # every swing counts as 100% until then
	var idle := phase == "roam" and party.on and vel.length() < 1 and not _up_now() # nothing to do but wait
	hud.show_practice(practice and not tuning, (phase == "aim" or idle) and not tuning and not held.card_up and not held.scope_up, loose())
	# words and the power line
	hud.arrow_angle = atan2(ball.wind.x, -ball.wind.y) - (yaw if walking else aim)
	var swinging := phase == "swing" and step > .6 and not ball.moving or phase == "back"
	var flying := ball.moving and not putt and sw.done
	hud.gauge.modulate.a = 1.0 if swinging or flying or phase in ["aim", "roam", "drive"] and not held.card_up else 0.0
	hud.track.modulate.a = 1.0 if swinging or flying or phase == "aim" else 0.0
	var top := sw.top if sw.w < -1 else sw.a
	hud.set_fill(sw.rate / Swing.MOST if flying or practice and sw.done else top / sw.max_back() if swinging else 0.0)
	hud.set_mark(Vector2.ZERO if phase == "drive" or bat().putt else Vector2(1 - Swing.CLEAN, 1 + Swing.CLEAN) / Swing.MOST if flying or practice and sw.done else Tune.AIM[1 if tuning and hud.tune.step == 1 else 0])
	if ball.moving and not ball.landed and not putt: hud.feedback.rise(ball.y - _hit_y)
	if tuning and (phase != "swing" or sw.done and hud.tune.step < 2): hud.gauge.text = "Click to swing"
	elif flying or practice and sw.done: hud.gauge.text = "Swing speed %d%%%s" % [roundi(sw.rate * 100), ", perfect" if Swing.perfect(sw.rate) else ""] + _short_of_full()
	elif aboard: hud.gauge.text = Keys.fill("{radio} for the radio, {ride} to get out") if _cart_v < 1.5 else "%d mph" % roundi(_cart_v * 2.237)
	elif phase == "drive":
		var b := buggy
		hud.track.modulate.a = 1.0 if b.drift else 0.0
		hud.set_fill(b.charge / Buggy.BOOST[1])
		hud.gauge.text = ("Let go for a big boost" if b.charge > Buggy.BOOST[1] else "Let go to boost" if b.charge > Buggy.BOOST[0] else "Drifting") if b.drift else Keys.fill("{walk} to drive, {horn} for the horn, {radio} for the radio, {ride} to get out") if absf(b.v) < .5 else "%d mph" % roundi(absf(b.v) * 2.237)
	elif loose() and phase == "aim": hud.gauge.text = "Click to swing"
	elif walking and (airborne or vel.length() > 7.6): hud.gauge.text = "%d mph" % roundi(vel.length() * 2.237)
	elif walking and party.sides.have_hit() and party.open(hole): hud.gauge.text = party.wait_words()
	elif walking: hud.gauge.text = (("Click to hit balls" if Course.mats else "Click to tee off" if party.open(hole) else "Waiting for the others") if in_hand else "Click to line up") if near_ball() and party.my_turn() else party.wait_words() if near_ball() else Keys.fill("{ride} to ride with ") + party.named(_lift) if _lift else Keys.fill("{ride} to drive") if _wheel_here else (Keys.fill("{go} to go to %s, {call} for the buggy") % ("your mat" if Course.mats else "the tee" if in_hand else "your ball") if party.may_jump() else Keys.fill("Go to %s, {call} for the buggy") % ("your mat" if Course.mats else "the tee" if in_hand else "your ball"))
	elif swinging: hud.gauge.text = "About " + Course.dist_text(metres(top), putt and on_green()) + (" from a clean lie" if costly() and not putt and not loose() else "") if top > .03 else "Take the club back"
	elif phase == "aim": hud.gauge.text = ("Full stroke rolls about %s here" % Course.dist_text(bat().d, on_green()) if bat().has("shot") else "Lines run downhill, red is steep") if putt else risk_words() if risks() else ("From a clean lie a full swing lands about %s away" if costly() else "Full swing lands about %s away") % Course.dist_text(Course.hyp(landing().x - ball.x, landing().z - ball.z))
	if held.card_up and party.on and fmod(time, 1) < dt: # the others play on while you read it
		held.card.players = _rows()
		_match_words(held.card)
		held.refresh()
	hud.round_end.visible = phase == "done" and not paused
	if hud.round_end.visible and party.on and fmod(time, 1) < dt: _round_page()
	hud.fade.modulate.a = move_toward(hud.fade.modulate.a, 1.0 if phase == "fading" or dimming else 0.0, dt / .36)

## Turns the ball with its spin. A real one spins too fast to see in the air, so there it is shown slower.
func _spin(dt: float) -> void:
	if not ball.moving:
		if phase in ["aim", "swing"] and not hit_it(): _turn = Basis(Vector3.UP, -aim) # the line points where you aim
		return
	var w := Vector3(ball.wx, ball.wy, ball.wz)
	if not ball.rolling: w *= .15
	if w.length() > .01: _turn = (Basis(w.normalized(), w.length() * dt) * _turn).orthonormalized()

func _draw_trail() -> void:
	if _path.size() < 2:
		_trail.mesh = null
		_glow.mesh = null
		return
	if _flawless: _draw_glow()
	else: _glow.mesh = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(0, _path.size(), 2 if _path.size() > 60 else 1):
		var p := _path[i]
		var d := _path[mini(i + 1, _path.size() - 1)] - _path[maxi(i - 1, 0)]
		var to := p - cam.position
		var side := d.cross(to).normalized() * to.length() * .0011 * fov / 62
		st.add_vertex(p - side)
		st.add_vertex(p + side)
	_trail.mesh = st.commit()

const GLOW := .30 ## how strong the blue round a perfect shot's line is, 0 to 1. George asked for very faint
const STARS := 4.0 ## metres from one star on it to the next

func _draw_glow() -> void:
	var at: PackedVector3Array = []; var uv: PackedVector2Array = []; var kind: PackedVector2Array = []; var colour: PackedColorArray = []
	var eye_at := cam.position; var thin := .0011 * fov / 62; var gone := 0.0; var next := STARS; var k := 0; var last := PackedVector3Array()
	for i in range(0, _path.size(), 2):
		var p := _path[i]
		var d := _path[mini(i + 1, _path.size() - 1)] - _path[maxi(i - 1, 0)]
		var to := p - eye_at
		var side := d.cross(to).normalized() * to.length() * thin * 11
		if last:
			for q: Array in [[last[0], -1], [last[1], 1], [p - side, -1], [last[1], 1], [p + side, 1], [p - side, -1]]:
				at.append(q[0]); uv.append(Vector2(0, q[1])); kind.append(Vector2.ZERO); colour.append(Color(1, 1, 1, GLOW))
			gone += p.distance_to(_path[i - 2])
		last = [p - side, p + side]
		if gone < next: continue
		next += STARS; k += 1
		var luck := fposmod(sin(k * 12.9898) * 43758.5453, 1); var more := fposmod(sin(k * 78.233) * 12543.123, 1)
		var lit := pow(.5 + .5 * sin(time * (3.0 + luck * 4) + more * TAU), 6) # each at its own pace, and dark for most of it
		if lit < .03: continue
		var big := to.length() * thin * (16 + 14 * luck) * (.6 + .4 * lit)
		var r := cam.global_basis.x * big; var u := cam.global_basis.y * big
		var c := p + side * (more - .5)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			at.append(c + r * q.x + u * q.y); uv.append(q); kind.append(Vector2(1, 0)); colour.append(Color(1, 1, 1, .85 * lit))
	if at.is_empty(): _glow.mesh = null; return
	var all := []; all.resize(Mesh.ARRAY_MAX); all[Mesh.ARRAY_VERTEX] = at; all[Mesh.ARRAY_TEX_UV] = uv; all[Mesh.ARRAY_TEX_UV2] = kind; all[Mesh.ARRAY_COLOR] = colour
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all); _glow.mesh = m

## Lays the net that shows the slopes over the green you are at: along the line from your ball to the hole, or the way the hole is played.
## It never turns while you can see it: the old one fades first. False until it has.
func _net(walking: bool) -> bool:
	var of := here()
	if walking:
		for h: Dictionary in Course.holes: if Vector2(h.gx - P.x, h.gz - P.z).length() < Vector2(of.gx - P.x, of.gz - P.z).length(): of = h
	var way: Vector2 = of.pin - Vector2(ball.x, ball.z)
	if way.length() < .3 or in_hand or of != here() or Course.d_green(ball.x, ball.z) > 6: way = Vector2(of.ex, of.ez)
	return world.lay_net(of.pin, way.normalized(), contour < .03)
