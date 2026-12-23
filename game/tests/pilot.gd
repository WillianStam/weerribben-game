extends RefCounted
## Automatic skipper that follows the mapped route. style: "clean", "hop" or "weave".

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
var at := 0
var travelled := 0
var t := 0.0


func drive(b: Boat, dt: float, style := "clean") -> void:
	t += dt
	var i := Map.nearest_route(b.pos, at)
	travelled += posmod(i - at + 400, Map.route.size()) - 400
	at = i
	var ahead := 3 + int(b.speed * (0.13 if b.type.grip > 4.5 or b.type.grip < 3.5 else 0.16))
	var to: Vector2 = Map.route[(i + ahead) % Map.route.size()] - b.pos
	var want := atan2(-to.x, -to.y)
	# Steer on where the boat really goes, and look past the drift.
	var s := clampf(-angle_difference(lerp_angle(b.yaw, b.vel_yaw, 0.35), want) * 2.4, -1.0, 1.0)
	if style == "weave":
		s = clampf(s + (0.9 if fmod(t, 0.8) < 0.4 else -0.9), -1.0, 1.0)
	b.steer = lerpf(b.steer, s, 1.0 - exp(-14.0 * dt))
	b.brake = absf(angle_difference(b.vel_yaw, want)) > 0.75
	for l in Map.near(b.pos, "log"):
		var rel := Vector2(l[0], l[1]) - b.pos
		var d := rel.dot(Boat.dir(b.vel_yaw))
		if d > 0.0 and d < b.speed * 0.38:
			b.jump()
	if style == "hop" and Map.near(b.pos, "bridge").is_empty():
		b.jump()
		if b.tricks_in_air < 2 and b.trick == "": b.do_trick("left")
