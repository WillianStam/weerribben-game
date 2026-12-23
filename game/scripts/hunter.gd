extends "res://scripts/chase.gd"
## A police boat that thinks for itself: finds its way over the water, tries to come alongside and spins out on eels.

const Nav = preload("res://scripts/nav.gd")

signal spun
signal bonked
## Sailed into a jetty, a house or a closed bridge.
signal bashed(what: String)
## The drawbridges, see bridges.gd.
var bridges: Node3D
var _dent := 0.0
## ski: one officer on a jet ski, quicker and smaller.
var ski := false
## Half the angle in which they look while searching.
const LOOK := 1.05
## On open water (m/s): quicker than anything you can sail, except a console boat in full swing.
const OPEN := 30.5
var quick := 26.0
## Which side of you this one likes to be, -1 to 1.
var flank := 0.0
var spin := 0.0
var dazed := 0.0
## Lies across the water and waits for you to pass.
var block := false
var gone := false
var sees := false
## Third in line: this one stays behind the others, so that there is always a way out.
var wait := false
## Between two attacks they ease off a little: that is your moment.
var ease := false
## Lights off and going home, after you shook them off.
var idle := false
var _trail := PackedVector2Array()
var _bonk := 0.0
## Seconds close to you, and seconds of getting their breath back after that.
var _close := 0.0
var _puff := 0.0
var _tight := false
## Missing a corner: seconds still to go, and how long until the next chance of it.
var _wide := 0.0
var _sure := 4.0
## Where he thinks you are heading: he only finds out a moment after you turn. fooled: seconds that he believes a feint.
var _guess := 0.0
var fooled := 0.0
var _trap := Vector2.ZERO
var _town := false
var _aim := Vector2.ZERO
var _think := 0.0
var _bow := Vector2.ZERO
var _low := 0.0


func appear(at: Vector2, way: float, pace: float) -> void:
	pos = at
	yaw = way
	speed = pace
	_guess = way
	fooled = 0.0
	busy = true
	gone = false
	block = false
	spin = 0.0
	dazed = 0.0
	wait = false
	idle = false
	sees = false
	_trail = PackedVector2Array()
	_bonk = 0.0
	_close = 0.0
	_puff = 0.0
	_aim = at
	_think = 0.0


## You leaned one way and shot off the other: he goes where you were going to go. side: 1 right, -1 left.
func fool(boat, side: float) -> void:
	var f := Boat.dir(boat.vel_yaw)
	var r := Vector2(-f.y, f.x) * side
	fooled = 1.15
	_trap = boat.pos + f * 14.0 + r * 11.0
	for wide in [8.0, 5.0, 2.0]:
		if Map.water_distance(_trap) > -1.2: _trap = boat.pos + f * 14.0 + r * wide


func half() -> Vector2:
	return Vector2(0.55, 1.5) if ski else Vector2(1.1, 2.8)


func hit(why := 1.0) -> void:
	if spin > 0.0: return
	spin = 1.1 * why
	dazed = 3.2 * why
	spun.emit()


## Do these eyes reach the boat? Reed hides you, and so does every corner.
func look(boat, eyes: float, alert: bool) -> bool:
	var gap := pos.distance_to(boat.pos)
	# Engine off, close to the bank: easily taken for one of the moored boats, unless they had you already.
	if boat.speed < 1.5 and not boat.airborne and not alert and boat.bank > -4.5 and gap > (6.0 if boat.in_reeds else 16.0): return false
	if gap > eyes or (boat.in_reeds or boat.on_land and boat.type.has("land")) and gap > (9.0 - 2.0 * boat.skill if boat.type.has("land") else 12.0): return false
	# Whoever is still looking for you does not have eyes in the back of the head.
	if not alert and gap > 14.0 and absf(angle_difference(yaw, atan2(pos.x - boat.pos.x, pos.y - boat.pos.y))) > LOOK: return false
	return Nav.clear(pos, boat.pos)


## Nobody sees you: first to where you were last, then into the ditches around it.
func _seek(nav: Nav, rng: RandomNumberGenerator) -> Vector2:
	while not _trail.is_empty() and _trail[0].distance_to(pos) < 7.0: _trail.remove_at(0)
	if not _trail.is_empty(): return _trail[0]
	var left := nav.far(Nav.afloat(pos))
	if left > 2: return nav.toward(pos)
	var c := nav.pick(rng, 9, 24)
	if c >= 0: _trail = nav.trail(c)
	return nav.toward(pos)


## seen: somebody has you in sight. eyes: how far they can see.
func hunt(dt: float, boat, nav: Nav, others: Array, seen: bool, eyes: float, rng: RandomNumberGenerator) -> void:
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
	fooled = maxf(0.0, fooled - dt)
	_guess = lerp_angle(_guess, boat.vel_yaw, 1.0 - exp(-2.6 * dt))
	_bonk = maxf(0.0, _bonk - dt)
	_dent = maxf(0.0, _dent - dt)
	if _think <= 0.0:
		_think = 0.16 + 0.08 * absf(flank)
		sees = look(boat, eyes, seen)
		_tight = Nav.room(Nav.cell(pos)) < 4.2
		_town = Nav.room(Nav.cell(pos)) < 7.0 and Map.near(pos, "house").any(func(h): return Vector2(h[0], h[1]).distance_squared_to(pos) < 500.0)
		if sees and not idle:
			_trail = PackedVector2Array()
			# Aim beside you, and a little ahead of where you are now.
			var lead := Boat.dir(_guess)
			var ahead: float = clampf(gap / 26.0, 0.0, 1.0) * boat.speed * 0.8
			_aim = boat.pos + lead * ahead + Vector2(-lead.y, lead.x) * flank * clampf(gap * 0.3, 2.0, 5.0)
			if Map.water_distance(_aim) > -1.2: _aim = boat.pos
		else:
			_aim = _seek(nav, rng) if not seen else nav.toward(pos)
	var to := (_trap if fooled > 0.0 else _aim) - pos
	var want := atan2(-to.x, -to.y)
	for o in others:
		if o != self and not o.gone:
			var d: Vector2 = pos - o.pos
			if d.length_squared() < 30.0: want = lerp_angle(want, atan2(-d.x, -d.y), 0.35)
	var off := absf(angle_difference(yaw, want))
	var turn := (3.5 if ski else 2.3) * dt     # wide in the corners: that is where you win
	var was := yaw
	if _wide > 0.0: turn *= 0.25
	yaw += clampf(angle_difference(yaw, want), -turn, turn)
	_turn = lerpf(_turn, clampf(-angle_difference(was, yaw) / maxf(turn, 0.0001), -1.0, 1.0), 1.0 - exp(-8.0 * dt))
	var pace := quick * (1.0 - 0.55 * clampf(off, 0.0, 1.4) / 1.4)
	# A patrol boat is wide: in the ditches it has to take care, a jet ski does not.
	# A patrol boat is wide: in the ditches it has to take care, a jet ski does not.
	var narrow := 1.0 - smoothstep(3.2, 6.5, Nav.room(Nav.cell(pos)))
	pace *= 1.0 - (0.10 if ski else 0.27) * narrow
	# They are only human: now and then they see a corner too late, and more so in the ditches.
	_wide = maxf(0.0, _wide - dt)
	_sure = maxf(0.0, _sure - dt)
	if seen and off > 0.55 and _sure <= 0.0 and speed > 12.0 and gap < 60.0:
		_sure = rng.randf_range(3.5, 8.0)
		if rng.randf() < 0.30 + 0.35 * narrow: _wide = rng.randf_range(0.35, 0.7)
	if _wide > 0.0: pace *= 0.6
	# Between the houses even the police takes it easy; on open water they are in their element.
	var wide := -Map.water_distance(pos)
	if _town: pace *= 0.79 if ski else 0.74
	elif wide > 9.0: pace *= lerpf(1.0, maxf(1.08, OPEN / quick), smoothstep(9.0, 20.0, wide))
	if ease and seen: pace *= 0.84
	if not seen: pace *= 0.45 if idle else 0.85 if _trail.is_empty() else 0.62
	elif gap > 70.0 and sees: pace += 2.0
	# Nobody sits on your tail for ever.
	_puff = maxf(0.0, _puff - dt)
	_close = _close + dt if gap < 9.0 else maxf(0.0, _close - dt)
	if _close > (4.5 if ski else 6.0):
		_close = 0.0
		_puff = 6.0
	if (wait or _puff > 0.0) and sees and gap < (24.0 if _puff > 0.0 else 17.0): pace = minf(pace, maxf(boat.speed - 2.0, 4.0))
	# You lie still after a blow: no need to sail over you.
	if boat.immune > 0.0 and gap < 15.0: pace = minf(pace, 5.0)
	if gap < 8.0 and sees and not idle: pace = minf(pace, maxf(boat.speed + 2.0, 6.0))
	speed = move_toward(speed, pace, (15.0 if pace > speed else 20.0) * dt)
	# Weight: the boat goes on a little the way it was going.
	_low = lerp_angle(_low, yaw, 1.0 - exp(-(7.0 if ski else 4.0) * dt))
	var before := pos
	_slide(Boat.dir(_low) * speed * dt)
	if bridges and not ski and bridges.shut(before, pos):
		pos = before
		speed = 0.0
		if dazed <= 0.0:
			dazed = 3.0
			bashed.emit("brug")
	if _bonk <= 0.0:
		var tree := Map.passed(before, pos)
		if not tree.is_empty() and Map.headroom(tree[0], tree[1]) < (1.7 if ski else 2.6):
			_bonk = 4.0
			dazed = 1.7
			speed *= 0.35
			bonked.emit()


## What this boat looks like to others, see overlap().
func shape() -> Array:
	return [pos, yaw, 0.60 if ski else 1.10, 0.9 if ski else 1.8]


func _slide(move: Vector2) -> void:
	pos += move
	# Jetties, moored boats and houses are as hard for them as they are for you.
	var fat := 0.6 if ski else 1.0
	for h in Map.near(pos, "house") + Map.near(pos, "block"):
		var rel := pos - Vector2(h[0], h[1])
		var u := Vector2(sin(h[2]), cos(h[2]))
		var v := Vector2(u.y, -u.x)
		var a := rel.dot(u)
		var b := rel.dot(v)
		var ha: float = h[4] * 0.5 + fat
		var hb: float = h[3] * 0.5 + fat
		if absf(a) >= ha or absf(b) >= hb: continue
		var out := u * signf(a) if ha - absf(a) < hb - absf(b) else v * signf(b)
		pos += out * minf(ha - absf(a), hb - absf(b))
		var hard := -Boat.dir(yaw).dot(out) * speed
		if hard > 9.0 and _dent <= 0.0 and move.length_squared() > 0.0:
			_dent = 5.0
			dazed = maxf(dazed, 1.5)
			speed *= 0.25
			bashed.emit("steiger" if h.size() == 6 else "huis")
		elif hard > 0.0: speed *= 0.96
	var d := Map.water_distance(pos)
	if d > -1.1:
		pos -= Map.to_bank(pos) * (d + 1.1) * 0.7
		speed *= 0.985
