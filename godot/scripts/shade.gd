class_name Shade extends Other
## What throws your own shadow: you, just as the others would see you, in your clothes and with your club, but only the shadow of it.
static var on := true ## not on low graphics, which draws no shadows
var _what: Look

func _init() -> void:
	super(0, "")
	news = {h = 2, c = 0, q = "", hand = false}
	for i in SIZE: v.append(0.0)
	v[BY] = -50.0 # no ball to look after: you look where it was hit

func _ready() -> void:
	super()
	visible = true
	for n: Node3D in [buggy, ball, _mark, _tag]: n.visible = false
	for o: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if _what: wear(_what)

func wear(l: Look) -> void:
	_what = l
	if not is_inside_tree(): return
	body.wear(l)
	for o: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for n: String in ["eyes", "brows"]: if n in (body as Hero)._parts: (body as Hero)._parts[n].visible = false # inside the outline of the head

## On your feet. up is how high they are, or below 0 how far your eyes have come down. steps: how many pairs of steps you have taken, so that you hear a foot as it comes down.
func stand(x: float, z: float, yaw: float, up: float, steps: float) -> void:
	news.h = 2; v[X] = x; v[Z] = z; v[YAW] = yaw; v[PITCH] = 0.0; v[LIFT] = up if up > 0 else up / .6
	gait.led = true; gait.phase = fposmod(steps, 1)
	_pose(maxf(get_process_delta_time(), .004))
	for n: Node3D in [_shaft, _grip] + _clubs: n.visible = false # you do not see one while you walk either

## Over the ball, with the club where yours is.
func swing(club: int, sw: Swing, org: Vector3, F: Vector3) -> void:
	news.h = 1; news.c = club
	v[X] = org.x; v[Z] = org.z; v[LIFT] = 0.0; v[OX] = org.x; v[OZ] = org.z; v[AIM] = atan2(F.x, -F.z); v[YAW] = v[AIM]
	v[A] = sw.a; v[HAND] = sw.hand; v[OFF] = sw.off
	_pose(maxf(get_process_delta_time(), .004))

func _pose(dt: float) -> void:
	if on: super(dt)
