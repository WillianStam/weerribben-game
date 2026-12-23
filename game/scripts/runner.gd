extends "res://scripts/rival.gd"
## Someone who runs from the police: that is you. Follows the lap, swerves away from you, jumps the logs and throws
## slippery things overboard.

signal threw(at: Vector2)

var line := ""
var sly := 0.0          # seconds between things thrown overboard; 0: never
var tough := 1.0        # how much more it takes to stop them
var stopped := 0.0
var _side := 1.0
var _swerve := 0.0
var _throw := 4.0
var _tired := 0.0


func flee(index: int, new_pace: float) -> void:
	line_up(index, INF, new_pace, 0.0)
	speed = 15.0
	stopped = 0.0
	_throw = 4.0
	_tired = 0.0


## gap: metres between you; side: on which side of them you are (-1..1).
func run(dt: float, gap: float, ahead: float, side: float) -> void:
	if not busy:
		speed = move_toward(speed, 0.0, 14.0 * dt)
		at += speed * dt
		lift = maxf(0.0, lift - 4.0 * dt)
		stopped += dt
		_place(dt)
		return
	var a := (_spot(at + 8.0) - _spot(at + 2.0)).normalized()
	var b := (_spot(at + 24.0) - _spot(at + 16.0)).normalized()
	var want := pace * (1.0 - 0.36 * clampf(absf(a.angle_to(b)) / 1.3, 0.0, 1.0))
	# Nobody keeps this up for ever.
	_tired = minf(_tired + 0.09 * dt, 4.0)
	want -= _tired
	# Fast when you are on their tail, careless when you are far away.
	want += clampf((16.0 - ahead) * 0.16, -6.0, 1.4)
	# Overtaken? Then they dash past you again, instead of dawdling behind your back.
	if ahead < -1.0: want += minf(2.0 - ahead * 0.7, 10.0)
	speed = move_toward(speed, want, 8.0 * dt)
	at += speed * dt
	_swerve -= dt
	if _swerve <= 0.0:
		_swerve = randf_range(1.1, 2.4)
		_side = -signf(side) if gap < 13.0 and absf(side) > 0.15 else [-1.0, 1.0].pick_random()
	offset = move_toward(offset, _side * 3.0, 4.2 * dt)
	for l in Map.near(pos, "log"):
		if lift <= 0.0 and Vector2(l[0], l[1]).distance_to(_spot(at + 5.0)) < 3.5: _v = 5.2
	lift = maxf(0.0, lift + _v * dt)
	_v = _v - 14.0 * dt if lift > 0.0 else maxf(_v, 0.0)
	_place(dt)
	if sly > 0.0 and gap < 26.0 and ahead > 6.0:
		_throw -= dt
		if _throw <= 0.0:
			_throw = sly
			threw.emit(pos - Boat.dir(yaw) * 3.5)


## Rammed.
func shove() -> void:
	speed *= 0.72
	_swerve = 0.0


func halt() -> void:
	busy = false
	stopped = 0.0
