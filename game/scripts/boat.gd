extends "res://scripts/stunt.gd"
## Boat state and arcade physics. No nodes, so tests can run it faster than real time.
## Speed comes from clean driving ("flow"). Jumps only pay off when there was something to jump from.

const Map = preload("res://scripts/map.gd")

## Hit something that moves or was put there by the game: which one, and whether it was head on.
signal touched(id: int, hard: bool)
signal off_ramp(r: Dictionary)

## Every boat drives in its own way. turn: how sharp, quick: how fast it answers the helm,
## grip: how soon it stops sliding, wake: height of the wave behind it. bars: speed, steering, drift.
const TYPES := {
	"boat": {"name": "Roeiboot", "info": "Licht en speels. Gooi hem dwars en scheer door de bocht.", "bars": [0.35, 0.95, 1.0],
		"cruise": 18.0, "flow": 7.5, "accel": 9.5, "turn": 3.9, "quick": 13.0, "grip": 3.3, "lean": 0.34, "reeds": 0.82, "wake": 0.42, "tow": Vector3(0, 0.75, 2.1)},
	"fluister": {"name": "Fluisterboot", "info": "Gehuurd voor een dag. Drie weken geleden. Je hoort hem niet komen.", "bars": [0.10, 0.65, 0.30], "need": 2,
		"cruise": 15.5, "flow": 6.5, "accel": 6.5, "turn": 3.1, "quick": 9.5, "grip": 6.0, "lean": 0.14, "reeds": 0.80, "wake": 0.26, "quiet": 0.8, "tow": Vector3(0, 0.75, 2.5)},
	"punter": {"name": "Punter", "info": "Lang en smal. Schuift nauwelijks en glijdt door het riet.", "bars": [0.5, 0.5, 0.1], "need": 4,
		"cruise": 19.0, "flow": 8.5, "accel": 7.0, "turn": 2.5, "quick": 9.0, "grip": 10.0, "lean": 0.12, "reeds": 0.95, "wake": 0.34, "tow": Vector3(0, 0.75, 2.9)},
	"kanadees": {"name": "Kano", "info": "Geen motor. Tik links en rechts om en om, op de maat. De dieren blijven zitten.", "bars": [0.05, 0.75, 0.20], "need": 6, "oars": true,
		"cruise": 13.6, "flow": 5.6, "accel": 8.0, "turn": 3.5, "quick": 12.0, "grip": 6.6, "lean": 0.20, "reeds": 0.97, "wake": 0.12, "quiet": 0.45, "tow": Vector3(0, 0.55, 2.6)},
	"zwaan": {"name": "De Zwaan", "info": "Een waterfiets waar iemand een motor in heeft gehangen. Draait om zijn eigen snavel.", "bars": [0.15, 1.0, 0.70], "need": 8,
		"cruise": 15.8, "flow": 7.0, "accel": 9.5, "turn": 4.4, "quick": 14.0, "grip": 4.0, "lean": 0.22, "reeds": 0.80, "wake": 0.36, "tow": Vector3(0, 0.95, 2.0)},
	"jol": {"name": "Zeiljol", "info": "Geen motor, wel wind. Dwars erop gaat hij het hardst. De mast gaat vanzelf plat.", "bars": [0.45, 0.60, 0.25], "need": 9, "sail": true,
		"cruise": 18.4, "flow": 8.0, "accel": 6.5, "turn": 3.2, "quick": 9.5, "grip": 6.8, "lean": 0.12, "reeds": 0.80, "wake": 0.30, "quiet": 0.5, "tow": Vector3(0, 0.75, 2.6)},
	"visser": {"name": "Vissersschuit", "info": "Stoer staal van een palingvisser. Trekt zich van riet weinig aan.", "bars": [0.45, 0.70, 0.45], "need": 11,
		"cruise": 18.6, "flow": 8.0, "accel": 8.0, "turn": 3.2, "quick": 9.0, "grip": 5.5, "lean": 0.22, "reeds": 0.90, "wake": 0.46, "tow": Vector3(0, 0.85, 2.75)},
	"console": {"name": "Consoleboot", "info": "Zwaar en snel. Stuur op tijd in, want hij schuift lang door.", "bars": [1.0, 0.65, 0.55], "need": 14,
		"cruise": 24.0, "flow": 9.0, "accel": 7.5, "turn": 3.1, "quick": 7.0, "grip": 4.8, "lean": 0.42, "reeds": 0.74, "wake": 0.60, "tow": Vector3(0, 2.2, 1.6)},
	"sloep": {"name": "Sloep", "info": "Teak, touw en een hoop gezelligheid. Duwt een flinke golf voor zich uit.", "bars": [0.30, 0.40, 0.20], "need": 17,
		"cruise": 17.5, "flow": 7.5, "accel": 5.8, "turn": 2.7, "quick": 6.5, "grip": 7.5, "lean": 0.16, "reeds": 0.76, "wake": 0.58, "tow": Vector3(0, 1.1, 3.0)},
	"rubber": {"name": "Rubberboot", "info": "Licht, vlug en vol lucht. Stuitert overal overheen.", "bars": [0.60, 1.0, 0.85], "need": 20,
		"cruise": 20.5, "flow": 8.5, "accel": 11.0, "turn": 4.1, "quick": 14.0, "grip": 3.6, "lean": 0.36, "reeds": 0.86, "wake": 0.36, "tow": Vector3(0, 0.75, 2.2)},
	"ton": {"name": "Tonnenvlot", "info": "Acht blauwe tonnen en een tuinstoel. Hier kan alles op.", "bars": [0.20, 0.40, 0.95], "need": 23,
		"cruise": 16.8, "flow": 7.0, "accel": 6.5, "turn": 3.85, "quick": 9.5, "grip": 2.8, "lean": 0.08, "reeds": 0.72, "wake": 0.50, "tow": Vector3(0, 0.85, 2.3)},
	"koffer": {"name": "De Koffer", "info": "Een stuk van je eigen vlot, met de motor van Geert. Hij deed het al die tijd.", "bars": [0.35, 0.60, 0.95], "summer": true,
		"cruise": 18.0, "flow": 7.5, "accel": 7.5, "turn": 4.0, "quick": 10.5, "grip": 2.9, "lean": 0.10, "reeds": 0.80, "wake": 0.50, "tow": Vector3(0, 0.85, 2.3)},
	"ski": {"name": "Waterscooter", "info": "Klein, fel en overal te horen.", "bars": [0.85, 1.0, 0.60], "need": 26,
		"cruise": 22.8, "flow": 8.5, "accel": 12.0, "turn": 4.3, "quick": 15.0, "grip": 4.2, "lean": 0.48, "reeds": 0.70, "wake": 0.34, "tow": Vector3(0, 0.95, 1.6)},
	"moeras": {"name": "Moerasboot", "info": "Propeller achterop. Vliegt over riet en gras, maar luistert half.", "bars": [0.8, 0.55, 1.0], "need": 30,
		"cruise": 21.5, "flow": 8.5, "accel": 8.0, "turn": 4.2, "quick": 8.0, "grip": 2.6, "lean": 0.16, "reeds": 1.0, "land": 15.0, "wake": 0.24, "tow": Vector3(0, 2.4, 2.2)},
	"speed": {"name": "Speedboot", "info": "Uit 1986. Wit leer, een streep, en geen rem.", "bars": [1.0, 0.45, 0.75], "need": 36,
		"cruise": 26.0, "flow": 9.5, "accel": 8.5, "turn": 3.25, "quick": 9.5, "grip": 4.0, "lean": 0.34, "reeds": 0.70, "wake": 0.56, "tow": Vector3(0, 1.1, 2.5)},
}
const BOOST_SPEED := 6.0
const LAND_SPEED := 8.0
const GRAVITY := 14.0
const HOP := 4.9
const POP := 5.5
const TRICK_TIME := 0.62
const TRICKS := {
	"left": ["Spin links", Vector3(0, 1, 0), 200, 1.0],
	"right": ["Spin rechts", Vector3(0, -1, 0), 200, 1.0],
	"up": ["Backflip", Vector3(1, 0, 0), 300, 1.0],
	"down": ["Frontflip", Vector3(-1, 0, 0), 300, 1.0],
	"up_left": ["Vatenrol links", Vector3(0, 0, 1), 350, 1.05],
	"up_right": ["Vatenrol rechts", Vector3(0, 0, -1), 350, 1.05],
	"down_left": ["Kurkentrekker links", Vector3(1, 1, 0), 550, 1.4],
	"down_right": ["Kurkentrekker rechts", Vector3(1, -1, 0), 550, 1.4],
}

var type: Dictionary = TYPES.boat
var pos := Vector2.ZERO
var y := 0.0
var vy := 0.0
var yaw := 0.0
var vel_yaw := 0.0
var speed := 0.0
## Angle between where the bow points and where the boat goes.
var slip := 0.0
var flow := 0.0
var boost := 0.0
var time := 0.0
var steer := 0.0
var brake := false
## Brake on until you lie still, and you stay there until you touch something again.
var anchored := false
## Off again as soon as the brake is let go. With thumbs on glass main.gd does that instead, at the next touch.
var helm := true
var _brake_t := 0.0
## Sliding past a ramp: it does not lift you now.
var _aside := 0.0
## Below 1 where somebody wants you to take it easy (the village, in a chase).
var pace := 1.0
## And below 1 when you choose to sail quietly.
var calm := 1.0
## At walking pace: never faster than CRAWL, slow enough for people to step on board.
var crawl := false
## The lock keeper has you: no faster than this. Below zero he does not.
var hold := -1.0
const CRAWL := 3.9
## The engine of the rowing boat gets better as the story goes on.
var tune := 1.0
var on_land := false
var in_reeds := false
var near_edge := false
var immune := 0.0
var air_time := 0.0
var bank := -9.0
var tricks := TRICKS
## Other boats and things around: [x, z, yaw, width, length, height, id]. Filled in by life.gd.
var around: Array = []
## Waves made by others: x, z, radius, height.
var bumps: Array[Vector4] = []
var _since_ground := 0.0
var _since_slope := 9.0
var _last_surface := 0.0
var _last_steer := 0.0
var _turn := 0.0
var _turn_edge := 0.0
var _turn_slip := 0.0
var _yaw_rate := 0.0
var _bridge_done := []
var _over: Array = []
## The canoe: how well you keep time with it (0..1), where the paddle is in its stroke, on which side, and how many in a row.
var stroke := 0.0
var oar := 0.0
var side := 1.0
var beats := 0
const STROKE := 5.4
var _tap := 0.0
var _tap_side := 0.0
var _tap_t := 9.0
## Under sail: what the wind gives you on this course, which side it comes from (1: right), how open the water is, how far
## you heel, how long the gust still blows and how many you caught.
var draw := 1.0
## How hard the sail flaps: 1 straight into the wind.
var luff := 0.0
var windward := 1.0
var open := 0.0
var heel := 0.0
var gust := 0.0
var caught := 0
var _lull := 5.0
var _held := 0.0
const GUST := 2.6
## Course against the wind, from dead into it to straight before it.
const COURSE := [0.33, 1.00, 1.10, 1.08, 0.95]
## Boats with a name for shaking off the police get better at it: 0 to 3. See pursuit.gd.
var skill := 0


static func dir(angle: float) -> Vector2:
	return Vector2(-sin(angle), -cos(angle))


func place(p: Vector2, heading: Vector2, start_speed := 0.0) -> void:
	pos = p
	yaw = atan2(-heading.x, -heading.y)
	vel_yaw = yaw
	speed = start_speed
	y = 0.0
	vy = 0.0
	flow = 0.0
	boost = 0.0
	steer = 0.0
	no_tricks()
	anchored = false
	hold = -1.0
	immune = 0.0
	airborne = false
	launched = false
	_turn = 0.0
	_yaw_rate = 0.0
	stroke = 0.0
	beats = 0
	_tap_t = 9.0
	gust = 0.0
	_lull = 5.0
	slip = 0.0
	bank = Map.water_distance(pos)
	y = surface(pos, bank)
	_last_surface = y
	_since_ground = 0.0
	_since_slope = 9.0


func surface(p: Vector2, d: float) -> float:
	var s := maxf(Map.ground(p), Map.wave(p, time, d))
	for w in bumps:
		var r := Vector2(p.x - w.x, p.y - w.y).length_squared() / (w.z * w.z)
		if r < 6.0:
			s += w.w * exp(-r)
	if y > 0.4:
		var b := Map.bridge_at(p)
		if not b.is_empty() and y > b[5] - (0.5 if b[5] > Map.FIT_UNDER else 0.35):
			s = maxf(s, b[5] + 0.12)
	return s if immune > 0.0 or _aside > 0.0 else maxf(s, Map.ramp(p))


func jump() -> bool:
	anchored = false
	if _since_ground > 0.12:
		return false
	launched = _since_slope < 0.25
	vy = maxf(vy, 0.0) + (POP if launched else HOP)
	if not launched:
		flow = maxf(0.0, flow - 0.08)
	y += 0.02
	_since_ground = 1.0
	return true


func trick_book() -> Dictionary: return TRICKS
func _air_left() -> float: return (vy + sqrt(maxf(0.0, vy * vy + 2.0 * GRAVITY * maxf(y, 0.0)))) / GRAVITY
func trick_time() -> float: return TRICK_TIME


## Where and when you last sailed head on into something.
var _hit := Vector2.INF
var _hit_t := -99.0


func crash(reason: String) -> void:
	if immune > 0.0:
		return
	immune = 1.5
	speed *= 0.35
	boost = 0.0
	flow = 0.0
	no_tricks()
	_turn = 0.0
	crashed.emit(reason)


func step(dt: float) -> void:
	time += dt
	immune = maxf(0.0, immune - dt)
	_brake_t = _brake_t + dt if brake and absf(steer) < 0.45 else 0.0
	boost = maxf(0.0, boost - dt)
	_since_slope += dt
	if not airborne:
		_drive(dt)

	var before := pos
	pos += dir(vel_yaw) * speed * dt
	if Map.swell > 1.0 and not airborne: _shoved(dt)
	_keep_inside(dt)
	_houses()
	_round_ramp(dt)
	bank = Map.water_distance(pos)

	var s := surface(pos, bank)
	if s - y > 0.75 and s - _last_surface > 0.5:
		crash("Boem!")
		s = surface(pos, bank)
	vy -= GRAVITY * dt
	y += vy * dt
	_since_ground += dt
	if y <= s:
		var rise := clampf((s - _last_surface) / dt, -4.0, 8.0)
		if rise > 2.5:
			_since_slope = 0.0
		vy = rise
		y = s
		_since_ground = 0.0
		if airborne:
			_land()
		airborne = false
	# Skimming just over the slope is still going up it.
	elif not airborne and y - s <= 0.35 and (s - _last_surface) / dt > 2.5:
		_since_slope = 0.0
		_since_ground = 0.0
	elif y - s > 0.35 and not airborne:
		airborne = true
		air_time = 0.0
		if _since_slope < 0.25 and not launched and Map.near(before, "ramp").any(func(r): return r.has("crooked") and r.p.distance_to(before) < 4.0): event.emit("Van de kromme wilg", 80)
		if _since_slope < 0.25 and not launched:
			for r in Map.near(before, "ramp"):
				if r.has("look") and r.p.distance_to(before) < 5.5: off_ramp.emit(r)
		launched = launched or _since_slope < 0.25
	if airborne:
		air_time += dt
	_last_surface = s
	on_land = not airborne and bank > 0.0 and y < 1.5
	in_reeds = y < 1.4 and Map.reeds(pos)

	_turn_on(dt)
	_check_logs(before)
	_check_trunks(before)
	_check_bridges()


## Rollers push the boat down their slope and turn the bow away.
func _shoved(dt: float) -> void:
	var rough := Map.rough(pos)
	if rough <= 0.0: return
	var d := dir(yaw)
	var right := Vector2(-d.y, d.x)
	var up := (Map.wave(pos + d * 2.0, time) - Map.wave(pos - d * 2.0, time)) / 4.0
	var tilt := (Map.wave(pos + right * 1.4, time) - Map.wave(pos - right * 1.4, time)) / 2.8
	pos -= right * tilt * 11.0 * dt
	yaw += tilt * 2.2 * dt
	speed = maxf(speed - up * 11.0 * dt, 0.0)


## No engine: pressing left and right in turn is paddling. Keep it up and it goes like a train.
func _paddle(dt: float) -> void:
	_tap_t += dt
	var now := signf(steer) if absf(steer) > 0.30 else 0.0
	if now != 0.0 and now != _tap:
		if _tap_side == -now and _tap_t > 0.15 and _tap_t < 1.0:
			beats += 1
			if beats > 1:
				stroke = minf(1.0, stroke + 0.20)
				speed += 0.35
			if beats == 6 or beats > 6 and beats % 10 == 0: event.emit("Op de maat", 60)
		else: beats = 0
		_tap_side = now
		_tap_t = 0.0
		side = now
		oar = 0.0
	_tap = now
	if _tap_t > 1.1: beats = 0
	stroke = move_toward(stroke, 0.0, (0.10 if beats > 1 else 0.45) * dt)
	var was := oar
	if speed > 0.6: oar += dt * (2.6 + 0.16 * speed + 2.6 * stroke)
	# By itself it changes sides now and then.
	if _tap_t > 2.0 and int(was / (TAU * 4.0)) != int(oar / (TAU * 4.0)): side = -side


## What the wind gives you: into is -1 straight against it, 1 straight before it.
static func course(into: float) -> float:
	var at := (clampf(into, -1.0, 1.0) + 1.0) * 2.0
	var i := clampi(int(at), 0, 3)
	return lerpf(COURSE[i], COURSE[i + 1], clampf(at - i, 0.0, 1.0))


## The wind does the work: hardest straight across it, slowest against it, and between the houses it hardly matters.
## On open water there are gusts. Turn the bow towards the wind and you ride it, turn away and it lays you flat.
func _sail(dt: float) -> void:
	var fwd := dir(yaw)
	var over := Map.WIND.dot(Vector2(-fwd.y, fwd.x))
	if absf(over) > 0.08: windward = -signf(over)
	open = lerpf(open, smoothstep(-7.0, -14.0, bank), 1.0 - exp(-2.0 * dt))
	# With way on you get through the wind.
	draw = lerpf(draw, lerpf(0.93, course(Map.WIND.dot(fwd)), open), 1.0 - exp(-1.3 * dt))
	# Straight into the wind the cloth has nothing to lean on.
	luff = lerpf(luff, open * smoothstep(0.66, 0.90, -Map.WIND.normalized().dot(fwd)) if not airborne else 0.0, 1.0 - exp(-4.0 * dt))
	if gust > 0.0:
		gust -= dt
		_held += dt * (1.0 if steer * windward > 0.18 else -1.0 if steer * windward < -0.3 else 0.0)
		if _held > 0.35:
			gust = 0.0
			caught += 1
			boost = maxf(boost, 2.8)
			speed += 3.0
			event.emit("Vlaag gepakt", 120)
		elif _held < -0.8:
			gust = 0.0
			speed *= 0.72
	elif open > 0.6 and draw > 0.72 and speed > 6.0 and not airborne and boost <= 0.0:
		_lull -= dt
		if _lull <= 0.0:
			_lull = 10.0
			_held = 0.0
			gust = GUST
	var lay := -over * (0.05 + 0.10 * open) + windward * 0.20 * (1.0 if gust > 0.0 else 0.5 if boost > 0.0 else 0.0)
	heel = lerpf(heel, lay, 1.0 - exp(-4.0 * dt))


func _drive(dt: float) -> void:
	if type.has("oars"): _paddle(dt)
	elif type.has("sail"): _sail(dt)
	near_edge = bank > -3.2 and bank < -0.5
	var rate := 0.085
	if on_land:
		rate = -0.6
	elif in_reeds:
		rate = -0.22 if type.reeds < 1.0 else 0.04
	elif brake:
		rate = -0.4
	elif absf(steer) > 0.85:
		rate = -0.08
	elif near_edge and absf(steer) > 0.2:
		rate = 0.22
	if hold >= 0.0 or anchored: rate = 0.0
	flow = clampf(flow + rate * dt - (0.0 if beats > 1 else 0.05 * absf(steer - _last_steer)), 0.0, 1.0)
	_last_steer = steer

	var target: float = type.cruise + type.flow * flow + (BOOST_SPEED if boost > 0.0 else 0.0) + STROKE * stroke
	if on_land:
		target = type.get("land", LAND_SPEED)
	# On the rink nothing holds you: not the engine, not the brake, not the rudder.
	var icy := on_land and Map.icy(pos)
	if in_reeds:
		target *= type.reeds
	target *= pace * tune * calm
	if type.has("sail"): target *= draw
	if crawl and boost <= 0.0: target = minf(target, CRAWL)
	if brake: target *= 0.5 if _brake_t < 0.9 else 0.0
	if speed < 0.8 and _brake_t > 0.9: anchored = true
	elif anchored and not brake and helm: anchored = false
	if anchored: target = 0.0
	if hold >= 0.0: target = minf(target, hold)
	# Sliding sideways costs speed, so a drift has to be worth it.
	target *= 1.0 - 0.10 * steer * steer - 0.22 * minf(slip * slip, 1.0)
	speed = move_toward(speed, target, (17.0 if hold >= 0.0 and speed > hold else 1.0 + 0.4 * maxf(0.0, speed - 7.0) if icy and speed > 1.5 else 8.0 if speed > target else type.accel) * dt)
	_yaw_rate = lerpf(_yaw_rate, steer * type.turn * (1.35 if brake else 1.0) * (0.55 if crawl and speed < 7.0 else 1.0) * (1.0 - 0.45 * minf(absf(slip), 1.0)), 1.0 - exp(-type.quick * dt))
	var turn := _yaw_rate * dt
	if icy: turn *= 2.1
	yaw -= turn
	vel_yaw = lerp_angle(vel_yaw, yaw, 1.0 - exp(-type.grip * (0.06 if icy else 0.75 if brake else 1.0) * dt))
	slip = angle_difference(vel_yaw, yaw)
	_corner(turn)

	# Scraping along the bank turns the boat along it, instead of throwing it on the grass.
	if bank > -1.3 and bank < 0.8:
		var out := Map.to_bank(pos)
		var v := dir(vel_yaw)
		var hit := v.dot(out)
		# Behind the bank of the rink there is ice: up you go.
		if hit > 0.0 and hit < 0.8 and not (hit > 0.25 and Map.icy(pos + v * 6.0)):
			var along := (v - out * (hit + 0.10)).normalized()
			var a := atan2(-along.x, -along.y)
			var k := 1.0 - exp(-9.0 * dt * smoothstep(-1.3, 0.0, bank))
			vel_yaw = lerp_angle(vel_yaw, a, k)
			yaw = lerp_angle(yaw, a, k * 0.7)
			speed *= 1.0 - 0.8 * hit * dt
			_turn_edge = -99.0


## A real corner, driven close to the bank without touching it, earns points and flow.
func _corner(turn: float) -> void:
	if absf(steer) < 0.15 or signf(turn) != signf(_turn) and _turn != 0.0:
		if absf(_turn) > 0.75 and _turn_edge > -3.4 and _turn_edge < 0.0 and speed > type.cruise * 0.7:
			flow = minf(1.0, flow + 0.12)
			event.emit("Mooie drift" if _turn_slip > 0.5 else "Strakke bocht", 100)
		_turn = 0.0
		_turn_edge = -9.0
		_turn_slip = 0.0
	if absf(steer) >= 0.15 and not on_land and not in_reeds:
		_turn += turn
		_turn_slip = maxf(_turn_slip, absf(slip))
		if _turn_edge > -90.0:
			_turn_edge = maxf(_turn_edge, bank)


func _land() -> void:
	if not _touch_down(needed()):
		crash("Plons!")
		return
	if launched and air_time > 0.45:
		boost = minf(boost + 0.6 + 1.1 * tricks_in_air, 4.0)
		flow = minf(1.0, flow + 0.08)
	landed.emit(air_time)
	tricks_in_air = 0
	launched = false


func _check_logs(before: Vector2) -> void:
	for l in Map.near(pos, "log"):
		var at := Vector2(l[0], l[1])
		var d := dir(l[2])
		if ((before - at).dot(d) < 0.0) != ((pos - at).dot(d) < 0.0) and absf((pos - at).cross(d)) < l[3]:
			if y < Map.LOG_TOP:
				crash("Boomstam!")
			elif immune <= 0.0:
				event.emit("Over de boomstam", 100)


## Fallen trees hang just high enough. Jump and you bang your head.
func _check_trunks(before: Vector2) -> void:
	var at := Map.passed(before, pos)
	if at.is_empty() or immune > 0.0: return
	var free := Map.headroom(at[0], at[1])
	if y > free + 0.55: event.emit("Over de stam heen", 250)
	elif y + Map.HEAD > free: crash("Hoofd stoten!" if free > 1.6 else "Boomstam!")
	elif speed > 13.0: event.emit("Onder de stam door", 60)


## How high a bridge must be for this boat, with everybody flat on the floor.
func high() -> float:
	return type.get("high", 9.0)


func _check_bridges() -> void:
	var b := Map.bridge_at(pos)
	if b.is_empty():
		_bridge_done = []
	elif b[5] > Map.FIT_UNDER and y > Map.DECK_LOW and y < b[5] - 0.5:
		crash("Hoofd stoten!")
	elif b[5] <= Map.FIT_UNDER and y < b[5] - 0.35:
		if _bridge_done == b: return
		_bridge_done = b
		event.emit("Er net onderdoor", 200)
	elif y >= b[5] - 0.35 and _bridge_done != b:
		_bridge_done = b
		event.emit("Over de brug", 400)


## Against the high end or the side of a ramp you slide past it: the bow turns off, it costs some speed, and that is all.
func _round_ramp(dt: float) -> void:
	_aside = maxf(0.0, _aside - dt)
	if airborne or immune > 0.0 or y > 0.7: return
	for r in Map.near(pos, "ramp"):
		var rel: Vector2 = pos - r.p
		var along: float = rel.dot(r.d)
		var off: float = rel.dot(Vector2(-r.d.y, r.d.x))
		var both: bool = r.has("crooked")
		var half: float = (Map.CROOKED.l if both else Map.RAMP.l) * 0.5
		var wide: float = (Map.CROOKED.w if both else Map.RAMP.w) * 0.5
		var toward := dir(vel_yaw).dot(r.d)
		var against: bool = not both and toward < -0.2 and along > -half and along < half + 5.0 and absf(off) < wide + 0.8
		var sideways: bool = absf(along) < half and absf(off) < wide and _aside <= 0.0 and Map.ramp(pos) > y + 0.6
		if not against and not sideways and not (_aside > 0.0 and absf(along) < half and absf(off) < wide + 0.5): continue
		var side := Vector2(-r.d.y, r.d.x)
		var way := 1.0 if off >= 0.0 else -1.0
		# Towards the water, not into the bank.
		if Map.water_distance(r.p + side * way * (wide + 1.4)) > -0.9: way = -way
		if _aside <= 0.0: touched.emit(-1, false)
		_aside = 0.12
		pos += side * way * 11.0 * dt
		var to: Vector2 = (r.d * (1.0 if toward >= 0.0 else -1.0) + side * way * 0.25).normalized()
		vel_yaw = lerp_angle(vel_yaw, atan2(-to.x, -to.y), 1.0 - exp(-7.0 * dt))
		yaw = lerp_angle(yaw, vel_yaw, 1.0 - exp(-7.0 * dt))
		speed *= 1.0 - 0.5 * dt
		return


func _houses() -> void:
	for h in Map.near(pos, "house") + Map.near(pos, "block") + around:
		var rel := pos - Vector2(h[0], h[1])
		var u := Vector2(sin(h[2]), cos(h[2]))
		var v := Vector2(u.y, -u.x)
		var a := rel.dot(u)
		var b := rel.dot(v)
		var ha: float = h[4] * 0.5 + 0.9
		var hb: float = h[3] * 0.5 + 0.9
		if h[5] is float and h[5] < 2.3 and h.size() <= 7 and y >= h[5] and airborne and absf(a) < ha and absf(b) < hb and _over != h:
			# Right over a jetty, a moored boat or a blockade.
			_over = h
			if h.size() == 7 and h[6] >= 990: event.emit("Over de blokkade!", 500)
			elif h.size() == 6: event.emit("Over een bootje" if h[3] > 1.75 and h[3] < 2.0 else "Over de steiger", 120)
		var deck: float = Map.low.get(Vector2i(int(h[0]), int(h[1])), 0.0) if h.size() == 6 else 0.0
		if deck > 0.0 and high() <= deck: continue      # you fit under this one
		if absf(a) < ha and absf(b) < hb and y < (h[5] if h[5] is float else 4.5):
			var out := u * signf(a) if ha - absf(a) < hb - absf(b) else v * signf(b)
			if ha - absf(a) < hb - absf(b):
				a = ha * (1.0 if a >= 0.0 else -1.0)
			else:
				b = hb * (1.0 if b >= 0.0 else -1.0)
			pos = Vector2(h[0], h[1]) + u * a + v * b
			if h.size() > 6:
				touched.emit(int(h[6]), dir(vel_yaw).dot(out) <= -0.6)
			if (h.size() < 7 or h[6] >= 910 and h[6] < 990) and dir(vel_yaw).dot(out) < 0.0:
				# The bow turns off along what you hit, towards the deeper water: nobody stays stuck against a jetty, the police lying in wait, or between the boats at the raft.
				var side := Vector2(-out.y, out.x)
				var bias := 0.6 * dir(vel_yaw).dot(side) + 0.10 * (Map.water_distance(pos - side * 4.0) - Map.water_distance(pos + side * 4.0))
				var way := (side * (1.0 if bias >= 0.0 else -1.0) + out * 0.35).normalized()
				vel_yaw = lerp_angle(vel_yaw, atan2(-way.x, -way.y), 0.14)
				yaw = lerp_angle(yaw, vel_yaw, 0.14)
				# The same thing again within a few seconds: free, with the bow to open water.
				if immune <= 0.0 and dir(vel_yaw).dot(out) <= -0.6 and time - _hit_t < 6.0 and pos.distance_to(_hit) < 4.0:
					vel_yaw = atan2(-way.x, -way.y)
					yaw = vel_yaw
					pos += out * 0.5
					speed = maxf(speed, 7.0)
					immune = 1.0
					_hit_t = time
					continue
				if immune <= 0.0 and dir(vel_yaw).dot(out) <= -0.6:
					_hit = pos
					_hit_t = time
			# Right into a road block: it gives way, and so does most of your speed.
			if h.size() > 6 and h[6] >= 990 and dir(vel_yaw).dot(out) <= -0.6:
				if immune <= 0.0:
					speed *= 0.42
					flow = 0.0
					immune = 0.7
				continue
			# Brushing past a moored boat or a jetty only costs some speed.
			if h[5] is float and dir(vel_yaw).dot(out) > -0.6:
				speed *= 0.97
				continue
			crash("Hier past hij niet onder!" if deck > 0.0 else "Bonk!")


## Only a safety net: main.gd turns you round before you get here.
func _keep_inside(dt: float) -> void:
	var lo: Vector2 = Map.origin + Vector2(18, 18)
	var hi: Vector2 = Map.origin + Map.size - Vector2(18, 18)
	if pos.x < lo.x or pos.y < lo.y or pos.x > hi.x or pos.y > hi.y:
		pos = pos.clamp(lo, hi)
		var home := (lo + hi) * 0.5 - pos
		yaw = lerp_angle(yaw, atan2(-home.x, -home.y), 1.0 - exp(-4.0 * dt))
