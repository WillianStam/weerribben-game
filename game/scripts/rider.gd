extends "res://scripts/stunt.gd"
## Someone on a plank behind a boat. The boat drives a fixed circuit; the player swings on the rope.
## Has the same outside as boat.gd, so camera, dials and score work for both.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")

const ROPE := 15.0
## Upwards at most (m/s) when you let the wake do it.
const FLAT := 3.0
## wide: furthest out to the side, carve: how fast it gets there (radians, per second), answer: how quickly it turns over.
## hop and pop: jump from flat water and from a wave. land: how much of a trick must be done when it comes down.
const BOARDS := {
	"plank": {"name": "Plankje", "info": "Zelf getimmerd. Vergeeft veel en doet van alles een beetje.", "wide": 1.0, "carve": 0.58, "answer": 4.0, "hop": 3.6, "pop": 3.8, "land": 0.8, "time": 0.62,
		"tricks": {"left": ["Spin links", Vector3(0, 1, 0), 200, 1.0], "right": ["Spin rechts", Vector3(0, -1, 0), 200, 1.0], "up": ["Backflip", Vector3(1, 0, 0), 300, 1.0], "down": ["Frontflip", Vector3(-1, 0, 0), 300, 1.0], "up_left": ["Schroef links", Vector3(0, 0, 1), 400, 1.1], "up_right": ["Schroef rechts", Vector3(0, 0, -1), 400, 1.1], "down_left": ["Kurkentrekker links", Vector3(1, 1, 0), 550, 1.35], "down_right": ["Kurkentrekker rechts", Vector3(1, -1, 0), 550, 1.35]}},
	"kneeboard": {"name": "Kneeboard", "info": "Laag en stabiel. Draait snel rond en valt bijna nooit.", "wide": 0.95, "carve": 0.52, "answer": 5.0, "hop": 3.2, "pop": 4.2, "land": 0.6, "time": 0.50,
		"tricks": {"left": ["Knie-spin links", Vector3(0, 1, 0), 150, 1.0], "right": ["Knie-spin rechts", Vector3(0, -1, 0), 150, 1.0], "up": ["Backroll", Vector3(0, 0, 1), 250, 1.0], "down": ["Frontroll", Vector3(0, 0, -1), 250, 1.0], "up_left": ["Knie-salto", Vector3(1, 0, 0), 350, 1.2], "up_right": ["Knie-salto voorover", Vector3(-1, 0, 0), 350, 1.2], "down_left": ["Tolroll links", Vector3(0, 1, 1), 450, 1.4], "down_right": ["Tolroll rechts", Vector3(0, -1, 1), 450, 1.4]}},
	"wakeboard": {"name": "Wakeboard", "info": "Snijdt hard en springt het hoogst. Land wel op tijd.", "wide": 1.08, "carve": 0.74, "answer": 5.5, "hop": 4.0, "pop": 4.9, "land": 0.88, "time": 0.70,
		"tricks": {"left": ["Backside 360", Vector3(0, 1, 0), 300, 1.0], "right": ["Frontside 360", Vector3(0, -1, 0), 300, 1.0], "up": ["Tantrum", Vector3(1, 0, 0), 450, 1.0], "down": ["Frontflip", Vector3(-1, 0, 0), 450, 1.0], "up_left": ["Raley links", Vector3(0, 0, 1), 550, 1.1], "up_right": ["Raley rechts", Vector3(0, 0, -1), 550, 1.1], "down_left": ["Mobe links", Vector3(1, 1, 0), 750, 1.35], "down_right": ["Mobe rechts", Vector3(1, -1, 0), 750, 1.35]}},
	"band": {"name": "Trekkerband", "info": "Je ligt op je buik en houdt je vast. Hij glijdt lang door en stuitert op elke golf.", "wide": 0.92, "carve": 0.62, "answer": 1.6, "hop": 2.6, "pop": 5.0, "land": 0.5, "time": 0.60,
		"tricks": {"left": ["Rondje links", Vector3(0, 1, 0), 150, 1.0], "right": ["Rondje rechts", Vector3(0, -1, 0), 150, 1.0], "up": ["Superman", Vector3(0.0, 0, 0), 200, 1.0], "down": ["Losse handen", Vector3(0.0, 0, 0), 200, 1.0], "up_left": ["Pannenkoek links", Vector3(0, 0, 1), 350, 1.2], "up_right": ["Pannenkoek rechts", Vector3(0, 0, -1), 350, 1.2], "down_left": ["Koprol", Vector3(1, 0, 0), 400, 1.3], "down_right": ["Koprol achterover", Vector3(-1, 0, 0), 400, 1.3]}},
	"deur": {"name": "De voordeur", "info": "Huisnummer 13, met brievenbus. Springt niet hoog, maar plat op het water tellen je draaien dubbel.", "wide": 0.96, "carve": 0.50, "answer": 2.8, "hop": 3.0, "pop": 4.2, "land": 0.62, "time": 0.60, "door": true,
		"tricks": {"left": ["Tochtdeur links", Vector3(0, 1, 0), 200, 1.0], "right": ["Tochtdeur rechts", Vector3(0, -1, 0), 200, 1.0], "up": ["Open deur", Vector3(1, 0, 0), 300, 1.0], "down": ["Deur dicht", Vector3(-1, 0, 0), 300, 1.0], "up_left": ["Klapdeur links", Vector3(0, 0, 1), 400, 1.15], "up_right": ["Klapdeur rechts", Vector3(0, 0, -1), 400, 1.15], "down_left": ["Uit zijn hengsels", Vector3(1, 1, 0), 550, 1.35], "down_right": ["Met de deur in huis", Vector3(1, -1, 0), 550, 1.35]}},
	"surf": {"name": "Wakesurf", "info": "Zoek de hoge golf vlak achter de boot. Zit je er lekker op, dan gooi je het touw weg en surf je door.", "wide": 0.80, "carve": 0.50, "answer": 3.6, "hop": 3.0, "pop": 4.0, "land": 0.66, "time": 0.58, "surf": true,
		"tricks": {"left": ["Shove-it links", Vector3(0, 1, 0), 250, 1.0], "right": ["Shove-it rechts", Vector3(0, -1, 0), 250, 1.0], "up": ["Achterover van de golf", Vector3(1, 0, 0), 400, 1.05], "down": ["Kopje onder, net niet", Vector3(-1, 0, 0), 400, 1.05], "up_left": ["Kickflip links", Vector3(0, 0, 1), 400, 1.0], "up_right": ["Kickflip rechts", Vector3(0, 0, -1), 400, 1.0], "down_left": ["Rodeo links", Vector3(1, 1, 0), 600, 1.3], "down_right": ["Rodeo rechts", Vector3(1, -1, 0), 600, 1.3]}},
}

## On the wave, without a rope, both hands are free.
const SURF := {"left": ["Rondje op de golf links", 110, 0.95], "right": ["Rondje op de golf rechts", 110, 0.95], "up": ["Tien tenen over de rand", 130, 1.3], "down": ["Achterstevoren surfen", 160, 1.9]}
## The rope of a surfer, how close behind the boat you can get, and how far back the wave is gone.
const SHORT_ROPE := 7.0
const CLOSE := 4.6
const GONE := 10.5
const RIDE := 3.0          # seconds on the wave for a row of points

## The front door of somebody's old house: heavy and wide, so it does not climb, but flat on the water nothing beats it.
const DOOR := {"left": ["Draaideur links", 160, 0.95], "right": ["Draaideur rechts", 160, 0.95], "up": ["Aanbellen", 120, 1.1], "down": ["Achterdeur", 240, 1.9]}

## Flat on the water, between two jumps: small things that keep your combo going. [name, points, seconds]
const SKIMS := {"left": ["Platte draai links", 80, 0.85], "right": ["Platte draai rechts", 80, 0.85], "up": ["Eén hand los", 60, 1.0], "down": ["Achterstevoren", 120, 1.9]}

signal let_go
signal lost_wave

var board: Dictionary = BOARDS.plank
## How far behind the boat you are; with a rope that is its length.
var reach := ROPE
## Surfing: the rope is gone, how long already, and how well you are on the wave, 0 to 1.
var loose := false
var surfed := 0.0
var grip := 0.0
var _drift := 0.0
var _seat := 0.0
var _rows := 0
var _side := 1.0
var tricks: Dictionary:
	get: return board.tricks
var skims: Dictionary:
	get: return flat(board)

var type: Dictionary = Boat.TYPES.boat
var pos := Vector2.ZERO
var y := 0.0
var vy := 0.0
var yaw := 0.0
var vel_yaw := 0.0
var speed := 0.0
var slip := 0.0
var flow := 0.0
var boost := 0.0
var time := 0.0
var steer := 0.0
var brake := false
var on_land := false
var in_reeds := false
var immune := 0.0
var air_time := 0.0

## The boat in front.
var tow_at := 0.0
## Where on the lap it begins, in metres.
var from := 0.0
var tow_pos := Vector2.ZERO
var tow_yaw := 0.0
var tow_speed := 0.0
var angle := 0.0
var swing := 0.0
## How far the board is on its edge; follows the thumb with some weight.
var edge := 0.0
## How well the last jump was timed on the wake, 0 to 1.
var timing := 0.0
## What you are doing on the water, and how far along, 0 to 1.
var skim := ""
var skim_t := 0.0
var _skims: Array = []
## Behind the boat through a village: banks to slide over, and things that are in the way.
var canal := false
## Metres over the grass since you left the water.
var garden := 0.0
const START := {"kalenberg": 3336.0, "giethoorn": 200.0}
const GARDEN := 5.0       # metres before anybody notices
var _over := -9.0
var _bridge := -9.0
## On top of a jetty or a moored boat: how high that is, and metres over it. 0: on nothing.
var deck := 0.0
var rail := 0.0
var _rail_of := ""
## The slides on the lake, see glij.gd.
var slides: Node
var _sideways := 0.0
var _worth := 10
var _off_rail := 0.0
static var _trees := {}
static var _trees_of := ""
## Double waves on the lake: [place, direction, how far it has risen]. See dubbel.gd.
var rollers: Array = []
const ROLLER := 1.1        # metres
var _since_ground := 0.0
var _since_slope := 9.0
var _last_surface := 0.0


## The way the boat takes: the loop on the open lake, or in a village the lap.
static func line() -> PackedVector2Array: return Map.circuit if Map.home() else Map.route


func place(_p := Vector2.ZERO, _heading := Vector2.ZERO, start_speed := 0.0) -> void:
	reach = SHORT_ROPE if board.has("surf") else ROPE
	_take_rope()
	canal = not Map.home()
	if canal: _look_for_trees()
	garden = 0.0
	deck = 0.0
	rail = 0.0
	on_land = false
	tow_at = from if not canal else float(START.get(Map.place, 0.0))
	tow_speed = start_speed
	angle = 0.0
	swing = 0.0
	edge = 0.0
	steer = 0.0
	flow = 0.0
	vy = 0.0
	no_tricks()
	skim = ""
	immune = 0.0
	airborne = false
	launched = false
	_since_slope = 9.0
	_since_ground = 0.0
	_tow(0.0)
	tow_yaw = _path_yaw()
	vel_yaw = tow_yaw
	yaw = tow_yaw
	pos = tow_pos - Boat.dir(tow_yaw) * reach
	y = surface(pos)
	_last_surface = y


func _path_yaw() -> float:
	var n := line().size()
	var i := int(tow_at / 4.0) % n
	var f := fmod(tow_at, 4.0) / 4.0
	var a := (line()[(i + 1) % n] - line()[(i - 1 + n) % n]).normalized()
	var b := (line()[(i + 2) % n] - line()[i]).normalized()
	var d := a.lerp(b, f)
	return atan2(-d.x, -d.y)


func _tow(dt: float) -> void:
	var n := line().size()
	tow_at = fposmod(tow_at + tow_speed * dt, n * 4.0)
	var i := int(tow_at / 4.0) % n
	tow_pos = line()[i].lerp(line()[(i + 1) % n], fmod(tow_at, 4.0) / 4.0)


## Where the crest of the wake runs, sideways from the middle, at the end of the rope.
func crest() -> float:
	return 0.9 + reach / maxf(tow_speed, 6.0) * 1.9


## How high the wave behind the boat is. For a surfer they all sit on one side with a full tank.
func wake() -> float: return maxf(type.wake, 0.95) if board.has("surf") else type.wake


## Where the wave carries you best, metres from the middle. It never stands still, and the longer you ride the wilder it gets.
func pocket() -> float: return clampf(crest() - 0.75 + (0.55 * sin(time * 0.8) + 0.30 * sin(time * 1.37)) * (1.0 + 1.0 * smoothstep(3.0, 40.0, surfed)), 0.55, crest() - 0.05)


func _take_rope() -> void:
	loose = false
	surfed = 0.0
	grip = 0.0
	_drift = 0.0
	_seat = 0.0
	_rows = 0


## That place on the water, on the side you are on.
func sweet() -> Vector2:
	if absf(angle) > 0.04: _side = signf(angle)
	return tow_pos - Boat.dir(tow_yaw + _side * asin(clampf(pocket() / reach, 0.0, 0.9))) * (reach - 0.9)


## With the rope you look for the wave; on it you throw the rope away, and from then on it is the water that pulls.
func _surf(dt: float) -> void:
	var off := absf(sin(angle)) * reach - pocket()
	grip = lerpf(grip, 0.0 if immune > 0.0 else exp(-pow(off / 0.62, 2.0)), 1.0 - exp(-6.0 * dt))
	if immune > 0.0:
		_take_rope()
	if not loose:
		reach = move_toward(reach, SHORT_ROPE, 2.5 * dt)
		_seat = _seat + dt if grip > 0.55 and not airborne else 0.0
		if _seat > 0.9:
			loose = true
			event.emit("Touw los!", 100)
			let_go.emit()
		return
	surfed += dt
	# On the good spot you creep up to the boat, off it you sink back.
	_drift = lerpf(_drift, 0.0 if airborne else lerpf(2.6, -0.7, smoothstep(0.15, 0.75, grip)), 1.0 - exp(-2.5 * dt))
	reach = maxf(CLOSE, reach + _drift * dt)
	flow = minf(1.0, flow + 0.05 * grip * dt)
	if int(surfed / RIDE) > _rows and not airborne:
		_rows += 1
		event.emit("Op de golf, %d s" % int(_rows * RIDE), mini(40 + 20 * _rows, 200) + (60 if reach < 5.5 else 0))
	if reach > GONE and not airborne:
		_take_rope()
		flow *= 0.6
		skim = ""
		lost_wave.emit()


## How high the double wave stands at p.
func roller(p: Vector2) -> float:
	for r in rollers:
		if r[2] <= 0.02: continue
		var to: Vector2 = p - r[0]
		var along := to.dot(r[1])
		if absf(along) > 8.0: continue
		return ROLLER * r[2] * exp(-pow(along / 3.0, 2.0)) * (1.0 - smoothstep(0.62, 1.0, absf(to.cross(r[1])) / 11.0))
	return 0.0


func surface(p: Vector2) -> float:
	var x := absf(sin(angle)) * reach
	var h: float = wake() * exp(-pow((x - crest()) / 0.6, 2.0)) * clampf(tow_speed / 14.0, 0.0, 1.0)
	var s := Map.wave(p, time) * 0.6 + maxf(h, roller(p))
	if canal:
		var d := Map.water_distance(p)
		# No wake on the grass, and up over the boards of the bank.
		s = maxf(lerpf(s, Map.ground(p) + 0.14, smoothstep(-0.7, 0.3, d)), deck)
	elif deck > 0.0: s = deck
	return s if immune > 0.0 else maxf(s, Map.ramp(p))


func jump() -> bool:
	if _since_ground > 0.12:
		return false
	var high := roller(pos) / ROLLER
	launched = _since_slope < 0.25 or deck > 0.0 or high > 0.25
	timing = 0.0
	if launched:
		# Best right on the crest, and the harder you come across it the more it gives.
		timing = 1.0 - smoothstep(0.25, 1.5, absf(absf(sin(angle)) * reach - crest()))
		if Map.ramp(pos) > 0.0 or deck > 0.0: timing = 1.0
		if high > 0.25: timing = smoothstep(0.25, 0.72, high)
		vy = minf(maxf(vy, 0.0), FLAT) + board.pop * (0.80 + 0.45 * timing) + 1.5 * clampf(absf(swing) * reach / 10.0, 0.0, 1.0)
		if high > 0.25:
			vy += 3.4 * timing
			if timing > 0.75:
				flow = minf(1.0, flow + 0.15)
				event.emit("Dubbele golf!", 250)
		elif timing > 0.75:
			flow = minf(1.0, flow + 0.05)
			event.emit("Perfecte afzet", 60)
	else: vy = maxf(vy, 0.0) + board.hop
	y += 0.02
	_since_ground = 1.0
	return true


func do_trick(which: String) -> bool:
	if airborne: return super(which)
	if skim != "" or immune > 0.0 or _since_ground > 0.12 or not skims.has(which): return false
	skim = which
	skim_t = 0.0
	return true


## What a board can do flat on the water.
static func flat(b: Dictionary) -> Dictionary: return DOOR if b.has("door") else SURF if b.has("surf") else SKIMS


## How far round you are on the water.
func skim_yaw() -> float:
	match skim:
		"left": return TAU * smoothstep(0.0, 1.0, skim_t)
		"right": return -TAU * smoothstep(0.0, 1.0, skim_t)
		"down": return PI * smoothstep(0.0, 0.24, skim_t) * (1.0 - smoothstep(0.76, 1.0, skim_t))
	return 0.0


func _skim(dt: float) -> void:
	if skim == "": return
	# A jump or a fall comes in between: then it was nothing.
	if airborne or immune > 0.0:
		skim = ""
		return
	# On top of a slide there is less time: there it goes quicker.
	skim_t += dt / skims[skim][2] * (1.35 if deck > 0.0 else 1.0)
	if skim_t < 1.0: return
	var q: Array = skims[skim]
	_skims.append(skim)
	if _skims.size() > 5: _skims.pop_front()
	skim = ""
	flow = minf(1.0, flow + 0.03)
	event.emit(q[0] + (" erbovenop" if deck > 0.0 else ""), (2 if deck > 0.0 else 1) * maxi(10, int(q[1] * WORN[mini(_skims.count(_skims[-1]) - 1, 3)] / 10.0) * 10))


func trick_book() -> Dictionary: return board.tricks
func _air_left() -> float: return (vy + sqrt(maxf(0.0, vy * vy + 2.0 * Boat.GRAVITY * maxf(y, 0.0)))) / Boat.GRAVITY
func trick_time() -> float: return board.time
func needed() -> float: return board.land


## Thrown up by something that gives.
func bounce(up: float) -> void:
	vy = up
	y += 0.2
	airborne = true
	launched = true
	air_time = 0.0
	_since_ground = 1.0


func crash(reason: String) -> void:
	if immune > 0.0:
		return
	immune = 1.6
	skim = ""
	flow = 0.0
	tow_speed *= 0.45
	swing = 0.0
	no_tricks()
	crashed.emit(reason)


func step(dt: float) -> void:
	time += dt
	immune = maxf(0.0, immune - dt)
	_since_slope += dt
	# The better you ride, the harder your mate pulls.
	flow = maxf(0.0, flow - 0.02 * dt)
	var target: float = type.cruise * 0.8 + 5.0 * flow
	if board.has("surf"): target = 9.6 + 1.2 * flow      # any faster and the wave lies down flat
	if immune > 0.5:
		target *= 0.5
	tow_speed = move_toward(tow_speed, target, 6.0 * dt)
	_tow(dt)
	var turned := angle_difference(tow_yaw, _path_yaw())
	tow_yaw += turned

	edge = lerpf(edge, 0.0 if immune > 0.8 else steer, 1.0 - exp(-(5.0 if absf(steer) > absf(edge) else 3.5) * dt))
	if not airborne:
		# The board carves out to the place that fits its edge and hangs there against the rope.
		# Flat on the water it only drifts back behind the boat, slowly. It never springs across.
		var want := clampf((board.wide * edge - angle) * 1.5, -board.carve, board.carve)
		if absf(steer) < 0.05:
			want = clampf(-angle * 0.35, -0.10, 0.10)
		if brake:
			want *= 0.4
		swing = lerpf(swing, want, 1.0 - exp(-board.answer * dt))
	else:
		swing *= 1.0 - 0.15 * dt
	angle = clampf(angle + swing * dt - turned * 0.6, -1.15, 1.15)
	# In a canal your mate hauls you off the bank at once.
	if canal and immune > 0.4: angle = lerpf(angle, 0.0, 1.0 - exp(-3.5 * dt))
	slip = -edge * 0.55
	if board.has("surf"): _surf(dt)

	var before := pos
	pos = tow_pos - Boat.dir(tow_yaw + angle) * reach
	var v := (pos - before) / dt
	speed = v.length()
	vel_yaw = lerp_angle(vel_yaw, tow_yaw + angle * 0.25, 1.0 - exp(-6.0 * dt))
	if speed > 2.0 and not airborne:
		yaw = lerp_angle(yaw, atan2(-v.x, -v.y), 1.0 - exp(-12.0 * dt))

	if canal: _find_deck(dt)
	elif slides: _find_slide(dt)
	var s := surface(pos)
	if s - y > 0.6 and s - _last_surface > 0.45:
		crash("Boem!")
		s = surface(pos)
	vy -= Boat.GRAVITY * dt
	y += vy * dt
	_since_ground += dt
	if y <= s:
		var rise := clampf((s - _last_surface) / dt, -4.0, 7.0)
		# On a slide you stay on it: only the end of it, or your own jump, gets you off.
		if deck > 0.0 and not canal: rise = 0.0
		if rise > 2.0:
			_since_slope = 0.0
		# The wake alone only gives you a flat little hop. A real ramp throws you.
		vy = rise if Map.ramp(pos) > 0.0 else minf(rise, FLAT)
		y = s
		_since_ground = 0.0
		if airborne:
			_land()
		airborne = false
	elif deck > 0.0 and not canal and not airborne and y - s < 0.5:
		y = s
		vy = 0.0
		_since_ground = 0.0
	# Skimming just over the slope is still going up it.
	elif not airborne and y - s <= 0.3 and (s - _last_surface) / dt > 2.0:
		_since_slope = 0.0
		_since_ground = 0.0
	elif y - s > 0.3 and not airborne:
		airborne = true
		air_time = 0.0
		launched = launched or _since_slope < 0.25
	if airborne:
		air_time += dt
	_last_surface = s
	if canal: _ashore(dt)
	_turn_on(dt)
	_skim(dt)


## Trees along the way, in squares of eight metres.
static func trees_at(p: Vector2) -> PackedVector2Array:
	_look_for_trees()
	return _trees.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), PackedVector2Array())


static func _look_for_trees() -> void:
	if _trees_of == Map.place: return
	_trees_of = Map.place
	_trees = {}
	for t in Map.trees:
		var key := Vector2i(floori(t[0] / 8.0), floori(t[1] / 8.0))
		if not _trees.has(key): _trees[key] = PackedVector2Array()
		_trees[key].append(Vector2(t[0], t[1]))


const LIP := 0.42        # so much too low and you still come up on it
## Whoever comes high enough slides over jetties and moored boats. Several in a row count as one.
func _find_deck(dt: float) -> void:
	deck = 0.0
	if immune <= 0.0 and y > 0.2:
		for h in Map.near(pos, "block"):
			if not h[5] is float or h[5] > 2.3 or y < h[5] - LIP: continue
			var rel := pos - Vector2(h[0], h[1])
			var u := Vector2(sin(h[2]), cos(h[2]))
			if absf(rel.dot(u)) > h[4] * 0.5 + 0.35 or absf(rel.cross(u)) > h[3] * 0.5 + 0.35: continue
			deck = h[5] + 0.04
			_rail_of = "bootje" if h[3] > 1.75 and h[3] < 1.95 else "steiger"
	if deck > 0.0 and y <= deck + 0.12:
		rail += speed * dt
		_off_rail = 0.0
	elif rail > 0.0:
		_off_rail += dt
		if _off_rail < 0.35 and immune <= 0.0: return
		if immune <= 0.0 and rail > 1.0: event.emit("Glijden over een " + _rail_of, 200 + 10 * int(rail))
		rail = 0.0


## The lake: up over the beginning of a slide, or down on top of it out of the air. The rope no longer pulls you sideways then.
func _find_slide(dt: float) -> void:
	var was := deck
	deck = 0.0
	if immune <= 0.0:
		var r: Array = slides.under(pos)
		if not r.is_empty() and y > r[0] - LIP:
			if y <= r[0] + 0.12 or was > 0.0 and not airborne: deck = maxf(r[0], 0.02)
			if deck > 0.0:
				_rail_of = slides.KINDS[r[2]][0]
				_worth = slides.KINDS[r[2]][2]
				_sideways = r[1]
		elif not r.is_empty():
			# Too low for it, from the side: you scrape along and the rope keeps you off.
			angle -= (1.0 if r[1] >= 0.0 else -1.0) * (slides.WIDE + 0.05 - absf(r[1])) / reach
			swing = 0.0
		if deck <= 0.0 and not airborne:
			# Whoever is aiming for it gets a little help.
			var a: Array = slides.ahead(pos)
			if not a.is_empty(): angle += a[0] / reach * 2.4 * dt
	if deck > 0.0:
		angle += _sideways / reach * 7.0 * dt
		swing *= exp(-8.0 * dt)
		rail += speed * dt
		_off_rail = 0.0
	elif rail > 0.0:
		_off_rail += dt
		if was > 0.0 and y > 0.45 and vy < 2.0:
			# Off the end: a bit of air for one more trick.
			vy = 3.4
			airborne = true
			launched = true
			air_time = 0.0
			_since_ground = 1.0
		if _off_rail < 0.2 and immune <= 0.0: return
		if immune <= 0.0 and rail > 3.0: event.emit("Glijden over " + _rail_of, 50 + int(rail) * _worth)
		rail = 0.0


func _ashore(dt: float) -> void:
	on_land = Map.water_distance(pos) > 0.0
	in_reeds = not airborne and Map.reeds(pos)
	if in_reeds: flow = maxf(0.0, flow - 0.12 * dt)
	if on_land and not airborne:
		garden += speed * dt
		flow = maxf(0.0, flow - 0.08 * dt)
	elif garden > 0.0 and not on_land:
		if garden > GARDEN and immune <= 0.0: event.emit("Door de tuin, %d m" % int(garden), clampi(int(garden) * 10, 50, 400))
		garden = 0.0
	if immune > 0.0: return
	if on_land and y < 3.0:
		var c := Vector2i(floori(pos.x / 8.0), floori(pos.y / 8.0))
		for i in range(-1, 2):
			for j in range(-1, 2):
				for t in _trees.get(c + Vector2i(i, j), PackedVector2Array()):
					if t.distance_squared_to(pos) < 0.7: return crash("Boem, een boom!")
	if airborne and y > 0.6:
		var b := Map.bridge_at(pos)
		if not b.is_empty() and y >= b[5] - 0.4:
			# High enough: you just touch the planks and are across.
			if time - _bridge > 1.5: event.emit("Over de brug", 400)
			_bridge = time
			vy = maxf(vy, 1.5)
		elif not b.is_empty() and y + 1.5 > b[5]: return crash("Hoofd stoten!")
	for h in Map.near(pos, "house") + Map.near(pos, "block"):
		var rel := pos - Vector2(h[0], h[1])
		var u := Vector2(sin(h[2]), cos(h[2]))
		var high: float = h[5] if h[5] is float else 4.5
		var room := 0.35 if high > 2.3 else 0.12
		if absf(rel.dot(u)) > h[4] * 0.5 + room or absf(rel.cross(u)) > h[3] * 0.5 + room: continue
		if y < high - (0.25 if high > 2.3 else LIP + 0.05): return crash("Bonk!")
		if airborne and high < 2.3 and rail <= 0.0 and time - _over > 1.5:
			_over = time
			event.emit("Over een bootje" if h[3] > 1.75 and h[3] < 2.0 else "Over de steiger", 150)


func _land() -> void:
	if not _touch_down(needed()):
		crash("Plons!")
		return
	if launched and air_time > 0.4:
		flow = minf(1.0, flow + 0.06 + 0.10 * tricks_in_air)
		if tricks_in_air == 0:
			event.emit("Lekker sprongetje", 50)
	landed.emit(air_time)
	tricks_in_air = 0
	launched = false
