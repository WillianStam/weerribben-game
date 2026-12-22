extends "res://scripts/chase.gd"
## A police boat that thinks for itself: finds its way over the water, tries to come alongside and spins out on eels.

const Nav = preload("res://scripts/nav.gd")

signal spun
## ski: one officer on a jet ski, quicker and smaller.
var ski := false
var quick := 26.0
## Which side of you this one likes to be, -1 to 1.
var flank := 0.0
var spin := 0.0
var dazed := 0.0
## Lies across the water and waits for you to pass.
var block := false
var gone := false
var sees := false
var _aim := Vector2.ZERO
var _think := 0.0
var _bow := Vector2.ZERO
var _low := 0.0


func appear(at: Vector2, way: float, pace: float) -> void:
	pos = at
	yaw = way
	speed = pace
	busy = true
	gone = false
	block = false
	spin = 0.0
	dazed = 0.0
	_aim = at
	_think = 0.0


func half() -> Vector2:
	return Vector2(0.55, 1.5) if ski else Vector2(1.1, 2.8)


func hit(why := 1.0) -> void:
	if spin > 0.0: return
	spin = 1.1 * why
	dazed = 3.2 * why
	spun.emit()


func hunt(dt: float, boat, nav: Nav, others: Array) -> void:
	if gone: return
	if spin > 0.0 or dazed > 0.0:
		spin = maxf(0.0, spin - dt)
		dazed -= dt
		yaw += 10.0 * dt * clampf(spin * 2.0, 0.0, 1.0)
		speed = move_toward(speed, 0.0, 16.0 * dt)
		_slide(Boat.dir(_low) * speed * dt)
		return
	if block: return
	var gap := pos.distance_to(boat.pos)
	_think -= dt
	if _think <= 0.0:
		_think = 0.16 + 0.08 * absf(flank)
		sees = gap < 60.0 and Nav.clear(pos, boat.pos)
		if sees:
			# Aim beside you, and a little ahead of where you are now.
			var lead := Boat.dir(boat.vel_yaw)
			var ahead: float = clampf(gap / 26.0, 0.0, 1.0) * boat.speed * 0.8
			_aim = boat.pos + lead * ahead + Vector2(-lead.y, lead.x) * flank * clampf(gap * 0.3, 2.0, 5.0)
			if Map.water_distance(_aim) > -1.2: _aim = boat.pos
		else:
			_aim = nav.toward(pos)
	var to := _aim - pos
	var want := atan2(-to.x, -to.y)
	for o in others:
		if o != self and not o.gone:
			var d: Vector2 = pos - o.pos
			if d.length_squared() < 30.0: want = lerp_angle(want, atan2(-d.x, -d.y), 0.35)
	var off := absf(angle_difference(yaw, want))
	var turn := (4.2 if ski else 3.1) * dt
	var was := yaw
	yaw += clampf(angle_difference(yaw, want), -turn, turn)
	_turn = lerpf(_turn, clampf(-angle_difference(was, yaw) / maxf(turn, 0.0001), -1.0, 1.0), 1.0 - exp(-8.0 * dt))
	var pace := quick * (1.0 - 0.55 * clampf(off, 0.0, 1.4) / 1.4)
	if gap > 55.0: pace += 5.0
	if gap < 8.0 and sees: pace = minf(pace, maxf(boat.speed + 2.0, 6.0))
	speed = move_toward(speed, pace, (15.0 if pace > speed else 20.0) * dt)
	_low = yaw
	_slide(Boat.dir(yaw) * speed * dt)


func _slide(move: Vector2) -> void:
	pos += move
	var d := Map.water_distance(pos)
	if d > -1.1:
		pos -= Map.to_bank(pos) * (d + 1.1) * 0.7
		speed *= 0.985
