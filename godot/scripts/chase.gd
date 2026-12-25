class_name Chase extends RefCounted
## The camera that leaves you at the ball's old spot and flies behind the ball until it stops.
var on := false
var at := Vector3.ZERO ## where it is
var _way := Vector2.UP ## which way the ball is heading, smoothed
var _t := 0.0 ## since it set off

func stop() -> void:
	on = false

## from: your eyes. left: how far the ball is from where you hit it. aim: the way you were facing.
func tick(dt: float, ball: Ball, from: Vector3, left: float, aim: Vector2, putt: bool) -> void:
	if not on:
		if left < (2.0 if putt else 4.0): return # tap-ins and duffs are watched from where you stand
		on = true
		at = from
		_way = aim
		_t = 0
	_t += dt
	var v := Vector2(ball.vx, ball.vz)
	if ball.moving and v.length() > (.4 if putt else 3.0) and v.dot(_way) > 0: # not when it spins back
		_way = _way.slerp(v.normalized(), 1 - exp(-dt * 3)).normalized()
	var b := ball.pos()
	var air := not putt and not ball.rolling and ball.moving
	var back := 2.3 if putt else 4.6 if air else 3.2
	var up := .95 if putt else 1.5 + clampf(-ball.vy * .11, 0, 2.6) if air else 1.35
	var to := _clear(b + Vector3(-_way.x * back, up, -_way.y * back), b)
	at = at.lerp(to, 1 - exp(-dt * (3.0 if putt else 7.5) * smoothstep(0, .9, _t)))
	at.y = maxf(at.y, _floor(at.x, at.z) + .5)

func _floor(x: float, z: float) -> float:
	var g := maxf(Course.ground(x, z), Course.WATER)
	if Course.d_house(x, z) < 1: g = maxf(g, Course.ground(Course.house[0], Course.house[1]) + Course.house[5] + 3)
	return g

## Moves a spot out of trees, buildings and banks, to where the ball can be seen from it.
func _clear(p: Vector3, b: Vector3) -> Vector3:
	for t: Dictionary in Course.trees_near(p.x, p.z):
		var o := Vector2(p.x - t.x, p.z - t.z)
		var r: float = maxf(Course.canopy(t.k, (p.y - t.y) / t.s) * t.s, t.tr) + .5
		if p.y < t.y + Course.SPECIES[t.k].y1 * t.s + .5 and o.length() < r:
			o = (o.normalized() if o.length() > .01 else -_way) * r
			p.x = t.x + o.x
			p.z = t.z + o.y
	p.y = maxf(p.y, _floor(p.x, p.z) + .8)
	for i in 4: # a bank or bunker lip in between
		var k := (i + 1) / 5.0
		var g := _floor(lerpf(b.x, p.x, k), lerpf(b.z, p.z, k)) + .15
		p.y = maxf(p.y, b.y + (g - b.y) / k)
	p.y = minf(p.y, maxf(b.y + 9, _floor(p.x, p.z) + .8))
	return p
