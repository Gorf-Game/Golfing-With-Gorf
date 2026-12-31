class_name Other extends Node3D
## Another golfer as you see them: the body, the club, their ball, their buggy and a name tag, all posed from the news they send.
const COL := [Color("c2903f"), Color("4f7391"), Color("8a5570"), Color("ddd5c3"), Color("c23f33"), Color("35b5a8"), Color("f08fb8"), Color("6f5fd0")]
enum {X, LIFT, ## how high their feet are, or below 0 how far they crouch
	 Z, YAW, PITCH, BX, BY, BZ, CX, CY, CZ, CYAW, STEER, A, HAND, STEP, AIM, OFF, OX, OZ, SIZE} ## what v holds
const ANGLES := [YAW, CYAW, AIM]
const LEAD := .9 ## how far the body can be ahead of the club, or behind it
const LATE := .13 ## seconds behind, so there is always a next position to move towards
var slot := 0
var title := ""
var news := {} ## the last news, checked: r h c s d hl hand o
var raw: Variant ## the same news as it came
var hits := -1
var honks := -1 ## see Party.honks
var sunk := false ## their ball is in the water
var v: Array = []
var buggy := Buggy.new()
var cart: Buggy ## the one they are a passenger in, if they are, or that they drive if it is one of the Fleet
var shared := false ## buggies belong to nobody, so this one has none
var steers := false ## the shared one goes where they say
var rode := false ## beside you
var pace := 0.0 ## how fast their buggy goes
var ball: MeshInstance3D
var _buf: Array = [] ## [time, v]
var _t := 0.0
var _walk := 0.0
var _speed := 0.0
var _owed := 0.0 ## time since the last pose
var _skip := 0 ## frames until the next
var _was := Vector2.INF
var body: Figure = Hero.new()
var _wears: Variant = 0 ## the look they last sent, as it came
var _shaft: MeshInstance3D
var _grip: MeshInstance3D
var _clubs: Array[Node3D] = []
var _mark: Sprite3D
const DOT := .0006 ## how large the dot on their ball is
var _tag: Label3D
var _dir := Vector3.DOWN
var _right := Vector3.RIGHT
var _reads := 0.0 ## how far their scorecard is up, 0 to 1
var _looks := 0.0 ## and their rangefinder
var _card: Node3D
var _finder: Node3D
var _gaze := Vector3.ZERO ## where they look over the ball, for a right-hander
static var _dot: Texture2D

func _init(place: int, called: String) -> void:
	slot = place
	title = called

func _part(m: Mesh, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mat
	add_child(o)
	return o

func _ready() -> void:
	if body is Hero: body.ground = Course.tread
	add_child(body)
	dress(null)
	var steel := World.plain(Color("c9cccb"), .24, 1.0)
	_shaft = _part(Golfer.tube(.0078, .0047), steel)
	_grip = _part(Golfer.tube(.0148, .0106, .28), World.plain(Color("1b1d1e"), .92))
	for i in Ball.CLUBS.size():
		var c: Node3D = load("res://assets/meshes/club_%d.scn" % i).instantiate()
		add_child(c)
		_clubs.append(c)
	var bm := SphereMesh.new()
	bm.radius = Ball.RADIUS; bm.height = Ball.RADIUS * 2; bm.radial_segments = 20; bm.rings = 12
	ball = _part(bm, World.plain(Color.WHITE, .4))
	add_child(buggy)
	buggy.paint(COL[slot])
	if not _dot:
		var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32: im.set_pixel(x, y, Color(1, 1, 1, clampf(12.5 - Vector2(x - 15.5, y - 15.5).length(), 0, 1)))
		im.generate_mipmaps()
		_dot = ImageTexture.create_from_image(im)
	_mark = Sprite3D.new()
	_mark.texture = _dot
	_mark.modulate = COL[slot]
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.fixed_size = true
	_mark.no_depth_test = true
	_mark.pixel_size = DOT
	add_child(_mark)
	_tag = Label3D.new()
	_tag.text = title
	_tag.font = Hud.font(600)
	_tag.font_size = 40
	_tag.outline_size = 12
	_tag.modulate = Color("fbf8ef")
	_tag.outline_modulate = Color("20281fcc")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.fixed_size = true
	_tag.no_depth_test = true
	_tag.pixel_size = .0006
	add_child(_tag)
	visible = false

## Takes in the news. It comes from someone else's computer, so nothing in it is trusted.
static func check(p: Variant) -> Dictionary:
	if not p is Dictionary or not p.get("v") is Array or p.v.size() < SIZE: return {}
	var num := func(x: Variant, lo: float, hi: float) -> float: return clampf(x, lo, hi) if x is float and is_finite(x) else 0.0
	var o: Array[int] = []
	if p.get("o") is Array:
		for x: Variant in p.o.slice(0, 18): o.append(int(num.call(x, Tally.GIVEN, 99)))
	var ask: Array = [] # see Party._ask
	if p.get("x") is Array and p.x.size() > 2 and p.x[0] is float and is_finite(p.x[0]):
		ask = [int(p.x[0]), 1 if p.x[1] is float and p.x[1] == 1.0 else 0] + p.x.slice(2, 2 + Net.MAX).map(Party._passing).filter(func(q: Array) -> bool: return not q.is_empty())
	var hit: Array = []
	if p.get("k") is Array and p.k.size() == 6: hit = p.k.map(func(x: Variant) -> float: return num.call(x, -1e6, 1e6))
	return {q = p.get("q") if Net.ok_id(p.get("q")) else "", y = num.call(p.get("y"), 0, 600), r = int(num.call(p.get("r"), 0, 1e6)), h = int(num.call(p.get("h"), 0, 3)), c = clampi(int(num.call(p.get("c"), 0, 99)), 0, Ball.PUTTER), s = int(num.call(p.get("s"), 0, 99)),
		d = p.get("d") == 1.0, hl = int(num.call(p.get("hl"), 0, 17)), w = int(num.call(p.get("w"), 0, Fleet.MANY)), hand = p.get("t") == 1.0, b = p.get("b") == 1.0, f = int(num.call(p.get("f"), 0, 1e6)), u = int(num.call(p.get("u"), 0, 2)), k = hit, o = o, x = ask, v = p.v.slice(0, SIZE).map(func(x: Variant) -> float: return num.call(x, -2000, 2000))}

func hear(p: Dictionary) -> void:
	news = p
	_buf.append([_t, p.v])
	if _buf.size() > 12: _buf.pop_front()

func _sample(at: float) -> Array:
	while _buf.size() > 2 and _buf[1][0] <= at: _buf.pop_front()
	var a: Array = _buf[0]
	if _buf.size() < 2 or at <= a[0]: return a[1]
	var b: Array = _buf[1]
	var k := clampf((at - a[0]) / maxf(b[0] - a[0], .001), 0, 1)
	var out: Array = []
	for i in SIZE:
		var d: float = b[1][i] - a[1][i]
		if i in ANGLES: d = Buggy.turned(d)
		out.append(b[1][i] if absf(d) > 25 else a[1][i] + d * k)
	return out

func tick(dt: float, cam: Camera3D, plain_view: bool, glass := false) -> void: ## glass: you look through the rangefinder
	_t += dt
	if _buf.is_empty(): return
	v = _sample(_t - LATE)
	visible = true
	_drive(dt)
	_owed += dt
	_skip -= 1
	if _skip < 0:
		_pose(_owed)
		_owed = 0
		_skip = _rest(cam)
	var at := Vector3(v[BX], v[BY], v[BZ])
	ball.position = at
	ball.visible = not news.hand and v[BY] > -30
	_mark.position = at
	_mark.visible = ball.visible and (plain_view or glass) and at.distance_to(cam.position) > 9
	_mark.pixel_size = DOT * (tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(31)) if glass else 1.0) # the glass makes the course larger, not the dot
	var far := body.head.position.distance_to(cam.position)
	_tag.position = body.head.position + Vector3(0, .30 + far * .012, 0)
	_tag.visible = plain_view and far < 400

## Takes out what they say they are looking at, and puts it away again. Their hand is empty on the way back, once it is down.
func _show(dt: float, club: int, driving: bool, sits: bool) -> void:
	var hero := body as Hero
	if not hero: return
	var up: int = news.get("u", 0) if news.h != 1 else 0
	_reads = move_toward(_reads, 1.0 if up == 1 and _looks == 0 else 0.0, dt / .55)
	_looks = move_toward(_looks, 1.0 if up == 2 and _reads == 0 else 0.0, dt / .45)
	hero.takes = [{}, {}]
	if _reads > 0:
		var much := smoothstep(0, 1, _reads)
		for i in 2:
			if driving and i == 1: continue # that one stays on the wheel
			hero.takes[i] = {pose = "pinch", much = much, side = .10 if driving else 0.0, at = Transform3D(Basis(Vector3.UP, .11 if i == 0 else -.11), Vector3((-1 if i == 0 else 1) * (WIDE / 2 - .012), -.035, .015))}
	elif _looks > 0:
		var i := 1 if sits else 1 - club # the free hand
		hero.takes[i] = {pose = "hold", much = smoothstep(0, 1, _looks), side = 1.0 if i == 0 else -1.0}

const WIDE := .32 ## a smaller card than your own, which has to be read

## Puts the things in the hands that hold them.
func _lay_things() -> void:
	var hero := body as Hero
	if not hero: return
	if _reads > 0 and not _card: _card = _paper(); add_child(_card)
	if _looks > 0 and not _finder:
		_finder = Held.finder(); add_child(_finder)
		for o: GeometryInstance3D in _finder.get_children(): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _card:
		_card.visible = _reads > .22
		if _card.visible: _card.transform = hero.kept_at[0]
	if _finder:
		_finder.visible = _looks > .22
		if _finder.visible: _finder.transform = hero.kept_at[0 if hero.takes[0] else 1]

## The scorecard: what yours says on the inside, and a green cover for whoever stands in front of them.
static func _paper() -> Node3D:
	var to := Node3D.new()
	var high := WIDE * Card.SIZE.y / Card.SIZE.x
	var m := World.plain(Color.WHITE if Held.printed else Color("f4efdf"), .95)
	m.albedo_texture = Held.printed
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	Held._add(Held._sheet(WIDE, high), Vector3.ZERO, m, to)
	var cover := World.plain(Color("4a8a58"), .85)
	cover.cull_mode = BaseMaterial3D.CULL_FRONT # the same sheet from behind
	Held._add(Held._sheet(WIDE, high), Vector3(0, 0, -.0012), cover, to).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for q: Array in [["GOLFING WITH GORF", .022, 34], ["SCORECARD", -.022, 22]]:
		var t := Label3D.new()
		t.text = q[0]; t.font = Hud.font(700); t.font_size = q[2]; t.outline_size = 0; t.pixel_size = .0006
		t.modulate = Color("e9dcae"); t.double_sided = false; t.shaded = true
		t.position = Vector3(0, q[1], -.004); t.rotation.y = PI
		t.visibility_range_end = 25
		to.add_child(t)
	return to

## For how many frames their body can stay as it is. Working out a pose is most of what a friend costs, and there may be seven:
## one far away or behind you does not need a new one every frame.
func _rest(cam: Camera3D) -> int:
	var to := Vector3(v[X], cam.position.y, v[Z]) - cam.position
	var d := to.length()
	if d < 15: return 0
	if to.dot(-cam.global_basis.z) < d * .3: return 5 # outside the picture, but their shadow may be in it
	var big := d * cam.fov / 62 # as large as it looks through the rangefinder
	return 0 if big < 45 else 1 if big < 110 else 3

func _drive(dt: float) -> void:
	buggy.visible = not shared
	if shared and not steers: pace = 0; return
	var b := cart if shared else buggy
	var d: float = (v[CX] - b.x) * sin(v[CYAW]) - (v[CZ] - b.z) * cos(v[CYAW])
	pace = lerpf(pace, minf(absf(d) / maxf(dt, .001), 20), 1 - exp(-dt * 6))
	if absf(d) < 4: b.roll += d / .235
	else: b.snap = true
	b.x = v[CX]; b.z = v[CZ]; b.yaw = v[CYAW]; b.steer = v[STEER]
	b.pose(dt, false)
	b.position.y = maxf(b.position.y, v[CY])

## Puts on the clothes they say they wear.
func dress(raw_look: Variant) -> void:
	if typeof(raw_look) == typeof(_wears) and raw_look == _wears: return
	_wears = raw_look
	body.wear(Look.from(raw_look, slot))

func _pose(dt: float) -> void:
	var how: int = news.h
	var club: int = news.c
	var putt: bool = Ball.CLUBS[club].putt
	var px: float = v[X]
	var pz: float = v[Z]
	var yaw: float = v[YAW]
	var tilt: float = v[PITCH]
	var up := Vector3.UP
	var ground := func(x: float, z: float) -> float: return Course.tread(x, z)
	if body is Hero: body.ground = Course.tread
	var g0: float = ground.call(px, pz)
	var moved := 0.0 if _was == Vector2.INF else Vector2(px, pz).distance_to(_was)
	_was = Vector2(px, pz)
	if moved < 4: _speed += (moved / maxf(dt, .001) - _speed) * (1 - exp(-dt * 8))
	var hip: Vector3
	var lean: Vector3
	var x: Vector3
	var f: Vector3
	var feet: Array[Vector3] = []
	var hands: Array[Transform3D] = []
	var f_flat := Vector3.FORWARD # the way the toes point
	var gaze := Vector3(sin(yaw) * cos(tilt), sin(tilt), -cos(yaw) * cos(tilt))
	var held := Vector3.INF
	var lefty := body.look.lefty()
	var c := 0 if lefty else 1 # the hand that carries the club
	var m := Transform3D.IDENTITY
	var tip := Vector3.ZERO
	if how == 3: # sitting in the buggy
		var beside: bool = news.q != "" # with somebody else at the wheel
		var on := cart if cart else buggy
		m = on.transform
		var e := .27 if beside else -.27
		hip = m * Vector3(e, .88, .42)
		lean = (m * Vector3(e, 1.38, .50) - hip).normalized()
		x = m.basis.x.normalized()
		f = lean.cross(x)
		feet = [m * Vector3(e - .11, .47, -.36), m * Vector3(e + .11, .47, -.36)]
		var w := m * _within(on.wheel, on)
		var turn := Basis(-w.basis.x, -w.basis.y, w.basis.z).orthonormalized()
		hands = [Transform3D(turn, w * Vector3(-.165, .02, .01)), Transform3D(turn, w * Vector3(.165, .02, .01))]
		if beside: # hands on the knees
			var over := (-m.basis.z * .9 + m.basis.y * .1).normalized()
			hands = [Figure.grip(over, m.basis.y, m * Vector3(e - .13, 1.00, .02)), Figure.grip(over, m.basis.y, m * Vector3(e + .13, 1.00, .02))]
	elif how == 1: # over the ball, with the same club arc the player sees
		var am: float = v[AIM]
		var a: float = v[A]
		var hand: float = a + LEAD * tanh((v[HAND] - a) / LEAD) # a quick mouse has the hands all the way through while the club is still at the top, and no body can follow that
		var F := Vector3(sin(am), 0, -cos(am))
		var R := Vector3(cos(am), 0, sin(am))
		if body is Hero: body.ground = Course.ground # a ball can lie lower than the water of a lake
		var o := Vector3(v[OX], Course.ground(v[OX], v[OZ]), v[OZ])
		if lefty: m = Golfer.mirror(o, R) # posed as a right-hander, then turned into the mirror image
		var rc := 1.0 if Ball.CLUBS[club].h == "wood" else .62 if putt else .82
		var s := o - R * (rc - .17) + up * (1.33 if putt else 1.37)
		f_flat = R
		hip = o - R * (rc + .13) + up * .90 + F * (clampf(-a, -1, 2) * .03 - .055) # behind the ball
		lean = (s - hip).normalized()
		var tr := clampf(hand, -3, 3.4) * (.85 if putt else .42)
		f = R * cos(tr) - F * sin(tr)
		x = (f.cross(up) - up * .20).normalized() # the hand further down the club has its shoulder lower
		for k: float in [1, -1]:
			var p := o - R * (rc + .02) + F * (k * (.15 if putt else .23) - .055)
			var there := m * p
			p.y = Course.ground(there.x, there.z) + .075
			feet.append(p)
		var far := smoothstep(.4, 1.8, absf(lerpf(a, hand, .35))) # 0 at the ball, 1 at either end of the swing
		var rise := up * clampf((feet[0].y + feet[1].y) / 2 - .075 - o.y, -.5, .5) # on a side slope you stand higher or lower than the ball, and only bend down to it, or up, at the ball
		hip += rise * lerpf(.6, 1, far)
		lean = (s + rise * lerpf(.5, 1, far) - hip).normalized()
		var hd: Vector3 = o + R * (-.035 + v[OFF]) - F * .055 + up * .012
		var r0: Vector3 = hd - s
		var length: float = r0.length()
		r0 = r0.normalized()
		var back: Vector3 = (-F + r0 * r0.dot(F)).normalized()
		var at := func(t: float) -> Vector3: return r0 * cos(t) + back * sin(t)
		var hn: Vector3 = s + at.call(clampf(lerpf(a, hand, .35) * (.95 if putt else .62), -2.3, 2.2)) * (.60 if putt else .64) - back.cross(r0).normalized() * (.09 if putt else .14) # the arms hang, so the hands are below the line from the shoulders to the ball
		tip = s + at.call(a) * length
		var low: Vector3 = ((hn - (o - R * (rc + .02) - F * .055)) * minf(body.tall - 1, 0) + rise) * far # and somebody short cannot reach as high at either end
		hn += low + (rise * .65 * (1 - far) if rise.y > 0 else Vector3.ZERO) # with the ball far below them they hold the club higher, or they would sit on their heels
		tip += low
		_dir = (tip - hn).normalized()
		_right = R
		held = hn
		var turn := Golfer.on_club(_dir, r0, back, a, putt)
		hands = [Transform3D(Basis(_dir, -Golfer.SPREAD.x) * turn, hn - _dir * Golfer.HIGH), Transform3D(Basis(_dir, Golfer.SPREAD.y) * turn, hn + _dir * Golfer.LOW)]
		# the head stays down through the strike, then comes up and goes with the ball
		var flown := m * Vector3(v[BX], v[BY], v[BZ])
		var eye := s + up * .22
		var after := F if news.hand or not news.get("b", true) or v[BY] < -30 or flown.distance_to(o) < .5 else (flown - eye).normalized()
		if after.dot(F) < -.2: after = F
		var watch := (o - eye).normalized().slerp(after, smoothstep(.5, 1.5, -a))
		_gaze = watch if _gaze == Vector3.ZERO or _gaze.dot(watch) < -.9 else _gaze.slerp(watch, 1 - exp(-dt * 6)).normalized()
		gaze = _gaze
	else:
		f = Vector3(sin(yaw), 0, -cos(yaw))
		x = Vector3(cos(yaw), 0, sin(yaw))
		var k := clampf(_speed / 3.2, 0, 1)
		var run := clampf((_speed - 4.5) / 3, 0, 1)
		_walk += moved * (1.9 if run > .5 else 2.35)
		var off := clampf(v[LIFT], 0, 6) # in the air: legs tucked, not stepping
		if off > .05: _walk = .9
		hip = Vector3(px, g0 + off + .938 - .035 * k - run * .03 + absf(sin(_walk)) * .03 * k, pz)
		var low := clampf(-v[LIFT], 0, 1)
		var sliding := low * clampf((_speed - 3) / 2, 0, 1) # on one hip, feet first
		hip += up * (-.44 * low - .22 * sliding) - f * (.16 * low + .15 * sliding)
		lean = (up + f * (.04 * k + .16 * run + .45 * low - .85 * sliding)).normalized()
		var s := hip + lean * .47
		var hang: Array[Vector3] = []
		for i in 2:
			var e := -1.0 if i == 0 else 1.0
			var w := _walk + i * PI
			var p := Vector3(px, 0, pz) + x * e * .095 + f * sin(w) * (.33 + run * .13) * k
			p = p.lerp(Vector3(px, 0, pz) + x * e * .13 + f * (.62 - .18 * i), sliding)
			p.y = ground.call(p.x, p.z) + off + .075 + maxf(0, cos(w)) * (.09 + run * .16) * k + minf(off, .22) * (.6 if i == 0 else 1.0)
			feet.append(p)
			var sw := -sin(w) * (.24 + run * .1) * k
			hang.append(s + x * e * .27 + up * (-.50 + run * .2 + absf(sw) * .12) + f * (.07 + sw + run * .1))
		hang[c] += up * (-.05 * (1 - run)) - f * .03
		held = hang[c]
		var slope := lerpf(.96, 1.95, run) # about 50 degrees in front of the arm, wherever that swings
		_dir = f * sin(slope) - up * cos(slope)
		_right = x
		var loose := -1.0 if c == 1 else 1.0
		hands = [Figure.hang(up - f * (.25 + run * .8), x * loose + f * .25, loose, hang[1 - c]), Figure.grip(-_dir, up, held)]
		if lefty: hands.reverse()
	if how != 1: _gaze = Vector3.ZERO
	if how == 1 and lefty:
		hip = m * hip
		lean = m.basis * lean
		x = -(m.basis * x)
		f = m.basis * f
		f_flat = m.basis * f_flat
		gaze = m.basis * gaze
		feet = [m * feet[1], m * feet[0]]
		hands = Golfer.swapped(m, hands)
	_show(dt, c, how == 3 and news.q == "", how == 3)
	if _reads > 0: gaze = gaze.slerp((x.cross(up) * -1 - up * 1.05).normalized(), smoothstep(0, 1, _reads)).normalized()
	var elbows: Array[Vector3] = []
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		elbows.append(-up + x * e * .5 if how == 1 else -up * .5 - f + x * e * .4)
		if how == 1: elbows[i] = body.elbow(hands[i], i, hip + lean * .485 + x * e * .185, elbows[i])
	body.put(hip, lean, x, gaze, feet, x.cross(up) * -1 if how != 1 else f_flat, hands, up if how == 3 else f, elbows, Figure.SEAT if how == 3 else Figure.HOLD if how == 1 else Figure.FREE)
	_lay_things()
	var on := held != Vector3.INF
	body.holding(how == 1 or how == 3 and news.q == "" or on and lefty, how == 1 or how == 3 and news.q == "" or on and not lefty, "grip" if how == 1 or how == 3 else "carry")
	if on and how != 1: # the club goes where the hand is
		held = hands[c].origin
		tip = held + _dir * minf(.92, (held.y - g0 - clampf(v[LIFT], 0, 6) - .03) / maxf(-_dir.y, .01))
		if _reads > 0: # both hands are on the card, so the club goes under the arm
			var pit := (body as Hero).armpit(c); var much := smoothstep(0, 1, _reads)
			var to := (pit.basis * Vector3(-.08 if c == 0 else .08, -.62, -.78)).normalized()
			var end := tip
			held = held.lerp(pit.origin, much) + f * sin(much * PI) * .12
			_dir = _dir.slerp(to, much).normalized()
			tip = held + _dir * end.distance_to(hands[c].origin)
	_shaft.visible = on
	_grip.visible = on
	for i in _clubs.size(): _clubs[i].visible = on and i == club
	if not on: return
	Golfer.between(_shaft, tip - _dir * Golfer.NECK if putt else tip, held - _dir * (Golfer.BUTT if how == 1 else .12))
	_grip.transform = Transform3D(Golfer.along(-_dir), held + _dir * ((.13 - Golfer.BUTT if how == 1 else 0.0) + .01))
	var u := -_dir
	var out := (_right - u * _right.dot(u)).normalized()
	var turned := Basis(out, u, out.cross(u))
	if how == 1:
		turned = Basis(u, Golfer.open(v[A], putt)) * turned
		turned = turned.slerp(Figure.frame(_right, up), clampf(1 - absf(v[A]) * 5, 0, 1))
	_clubs[club].transform = Transform3D(turned.orthonormalized() * Basis.from_scale(Vector3(-1 if lefty and how != 1 else 1, 1, 1)), tip)
	if how == 1 and lefty:
		for n: Node3D in [_shaft, _grip, _clubs[club]]: n.transform = m * n.transform

func _within(o: Node3D, top: Buggy) -> Transform3D: # where a part of the buggy sits inside it
	var t := o.transform
	var p := o.get_parent() as Node3D
	while p != top:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t.orthonormalized()
