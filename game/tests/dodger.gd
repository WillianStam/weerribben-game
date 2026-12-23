extends RefCounted
## Automatic skipper that tries to shake off the police: turns into ditches where nobody can see it. Steers like a person:
## with the same helm, looks ahead over the water, and decides anew every second and a half.
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Nav = preload("res://scripts/nav.gd")
var nav := Nav.new()
var rng := RandomNumberGenerator.new()
var path := PackedVector2Array()
var _think := 0.0


func _choose(b: Boat, units: Array) -> void:
	nav.tick(b.pos, true)
	var best := -INF
	for k in 9:
		var c := nav.pick(rng, 16, 34)
		if c < 0: continue
		var line := nav.trail(c)
		if line.size() < 8: continue
		var to := (line[5] - b.pos).normalized()
		var goal := Nav.place(c)
		var v := 1.6 * to.dot(Boat.dir(b.vel_yaw))      # turning round costs speed
		for u in units:
			if u.block or u.idle: continue
			if not Nav.clear(u.pos, goal): v += 0.8
			v += minf(u.pos.distance_to(line[6]), 40.0) * 0.03
		# Corners are what you hide behind.
		for i in range(4, line.size() - 4, 4): v += 0.25 * absf((line[i] - line[i - 4]).angle_to(line[i + 4] - line[i]))
		if v > best:
			best = v
			path = line


func drive(b: Boat, dt: float, units: Array) -> void:
	_think -= dt
	if _think <= 0.0 or path.size() < 3:
		_think = 6.0
		_choose(b, units)
	while path.size() > 2 and path[0].distance_to(b.pos) < 4.0 + 0.22 * b.speed: path.remove_at(0)
	if path.is_empty(): return
	var to := path[0] - b.pos
	var off := angle_difference(lerp_angle(b.yaw, b.vel_yaw, 0.35), atan2(-to.x, -to.y))
	b.steer = lerpf(b.steer, clampf(-off * 2.2, -1.0, 1.0), 1.0 - exp(-14.0 * dt))
	b.brake = absf(off) > 0.9 and b.speed > 12.0
	for l in Map.near(b.pos, "log"):
		var d := (Vector2(l[0], l[1]) - b.pos).dot(Boat.dir(b.vel_yaw))
		if d > 0.0 and d < b.speed * 0.38: b.jump()
