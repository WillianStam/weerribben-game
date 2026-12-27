extends Node3D
## The slipway, and the whole campsite is watching. You back the car with the trailer behind it into the water: a thumb on
## the left swings the tail of the car to the left, and the trailer does the opposite. Both thumbs pull you forward a bit,
## and somebody counts how often. Is the boat afloat? Then the handbrake. Three boats, and each stands more awkwardly.
## Everything is reckoned flat: u metres to the right and s metres towards the water, from the middle of the water's edge.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const Mate = preload("res://scripts/mate.gd")

const SPOTS := Map.SLIP
## The slab and everything on it as painted, only the yard is real gravel: stones, moss, and ruts of all those trailers.
const YARD := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
global uniform float snow;
global uniform float fall;
varying vec3 at;
varying float flat_;
void vertex() {
	at = VERTEX;
	flat_ = (MODEL_NORMAL_MATRIX * NORMAL).y;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float fine = texture(noise, at.xz * 1.7).r;
	float mid = texture(noise, at.zx * 0.31 + 0.4).r;
	if (flat_ > 0.7 && c.r > c.g * 1.12 && c.g > c.b * 1.12 && at.z > 3.0) {
		c = vec3(0.255, 0.230, 0.190) * (0.68 + 0.64 * fine) * (0.78 + 0.44 * mid);
		// Moss and grass where nobody drives.
		float edge = smoothstep(4.2, 7.4, abs(at.x)) + smoothstep(27.0, 32.0, at.z);
		float moss = smoothstep(0.62, 0.80, mid * 0.6 + texture(noise, at.xz * 0.83).r * 0.4 + 0.26 * edge);
		c = mix(c, mix(vec3(0.085, 0.120, 0.030), vec3(0.15, 0.12, 0.035), fall) * (0.5 + 1.1 * fine), moss);
		float rut = exp(-pow((abs(at.x + 0.35 * sin(at.z * 0.21)) - 0.80) * 4.5, 2.0));
		c *= 1.0 - 0.28 * rut * (0.6 + 0.8 * mid);
	}
	c *= 0.88 + 0.24 * fine;
	ALBEDO = mix(c, vec3(0.56, 0.61, 0.70) * (0.75 + 0.4 * mid), snow * smoothstep(0.5, 0.8, flat_) * (0.55 + 0.45 * fine));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
"
const BASE := 2.7          # between the axles of the car
const BALL := 1.31         # from the rear axle to the ball
const BACK := 1.75         # m/s
const AHEAD := 2.3
const LOCK := 0.62
const FOLDED := 1.22       # so crooked, and it is stuck
const AFLOAT := 3.1        # the axle of the trailer so far into the water
## What you launch: model, name, length of the drawbar to the axle, and where it stands: u, s, angle.
const JOBS := [["speed", "De speedboot", 3.9, -1.0, -19.0, 0.10], ["boat", "Het visbootje", 3.4, 4.0, -20.5, -0.42], ["rubber", "De rubberboot", 2.6, -4.2, -15.0, 0.95]]
const HINTS := ["Duim links: de kont van de auto gaat naar links. De trailer doet het omgekeerde", "Beide duimen: een stukje vooruit. Kijk naar de stippen, daar gaat hij heen", "Een korte trailer draait sneller. Stuur dus minder"]
const SHOUTS := ["Andere kant op!", "STUREN!", "Naar links! Nee, jouw links!", "Zal ik even?", "Tegensturen!", "Mijn zwager kan dit.", "Rustig, we kijken allemaal."]
const SAYS := {
	"mooi": ["In één keer. Hier valt niks te lachen.", "Dat heb jij vaker gedaan.", "De hele camping is er stil van."],
	"goed": ["Hij ligt erin. Daar gaat het om.", "Zesje. Zes is zes.", "Mijn koffie is nog warm. Netjes."],
	"lang": ["Mijn koffie is koud. Mijn tweede ook.", "Mooi. Hoe laat is het eigenlijk?", "We hebben de stoelen er maar bij gepakt."],
	"nat": ["De auto hoefde er niet in, hoor.", "Er zit een snoek in het handschoenenvak.", "Hij startte toch al slecht."],
}

var main: Node
var on := false
## "rij" with your hands on the wheel, "los" the boat is off and the car still rolls, "uit" how it went, "klaar"
var state := ""
var t := 0.0
var clock := 0.0
var turn := 0
var total := 0
var points := 0
var pulls := 0
var jams := 0
var drowned := false
var hands := [false, false]
## u and s of the rear axle, the way the tail of the car points, the way the trailer lies, the front wheels.
var car := {"u": 0.0, "s": 0.0, "h": 0.0, "g": 0.0, "d": 0.0}
var bar := 3.4
var _way := 0              # 1 backwards, -1 forward, 0 still
var _stuck := ""
var _spot := Vector2.INF
var _frame := Transform3D()
var _slip: Node3D
var _car: Node3D
var _cart: Node3D
var _wheels: Array = []    # [node, steers]
var _boat: Node3D
var _keel := 0.0
var _free := Vector3.ZERO  # the boat on its own: u, s, how far off the trailer
var _folk: Array = []
var _ask: Button
var _box: Control
var _tap: Control
var _end: Control
var _near := 0.0
var _idle := 0.0
var _roll := 0.0
var _eye := Vector3.INF
var _record := 0
var _fingers := {}
var _said := 0.0
var _word := ""
var _parts := {}


func setup(new_main: Node) -> void:
	main = new_main
	var s: Array = SPOTS.get(Map.place, [])
	if not s.is_empty():
		_spot = s[0]
		_frame = Transform3D(Basis(Vector3.UP, atan2(-s[1].x, -s[1].y)), Vector3(_spot.x, 0, _spot.y))
		var m: Node3D = load("res://models/trailer.glb").instantiate()
		for g in m.find_children("*", "MeshInstance3D", true, false): _parts[String(g.name)] = g.mesh
		m.free()
		var park := preload("res://scripts/parkeer.gd").new()
		add_child(park)
		park.setup(_parts)
		_slip = _piece("helling", self)
		_slip.transform = _frame
		_slip.material_override = main.world._shader(YARD)
		_slip.visibility_range_end = 300.0
	_ask = Look.button("Trailer erin!", Look.ORANGE, 30, begin)
	_ask.visible = false
	main.hud.play_ui.add_child(_ask)
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.add_child(_box)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	_box.add_child(_tap)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)


func _piece(what: String, at: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _parts[what]
	at.add_child(m)
	return m


## Where the boat you came with lies meanwhile: off to the side, out of the way of the slip.
func berth() -> Array:
	var out := _frame.basis * Vector3(0, 0, -1)
	var way := Vector2(out.x, out.z)
	return [_spot + way * 13.0 - way.orthogonal() * 12.0, way.orthogonal()]


func offer(dt: float) -> void:
	if on: return
	var b = main.boat
	var near: bool = _spot != Vector2.INF and main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and not main.day.on and main.astray.is_empty() and absf(b.speed) < 7.5 and b.pos.distance_to(_spot) < 24.0
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6 and not main.bom._ask.visible
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(310, 78)
		_ask.position = Vector2((view_.x - 310.0) * 0.5, view_.y - (330.0 if main.hud.tall else 214.0))


func begin() -> void:
	if on or _spot == Vector2.INF: return
	on = true
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	main.boat_node.visible = false
	_box.visible = true
	_record = int(main.prizes.counts.get("trailer", 0))
	_car = Node3D.new()
	add_child(_car)
	_piece("wagen", _car)
	_wheels = []
	for y in [-1.35, 1.35]:
		for x in [-0.79, 0.79]:
			var w := _piece("wiel", _car)
			w.position = Vector3(x, 0.32, y)
			_wheels.append([w, y < 0.0])
	_cart = Node3D.new()
	add_child(_cart)
	_piece("kar", _cart)
	for x in [-0.94, 0.94]:
		var w := _piece("wiel", _cart)
		w.position = Vector3(x, 0.32, 3.4)
		_wheels.append([w, false])
	# Two on the jetty who know how to do it, and the regulars in their chairs.
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	for i in 5:
		var p := Person.new()
		add_child(p)
		if i < 2: Mate.dress(p, five[i], true)
		else:
			var c: Array = main.scene.CAST[["truus", "rinus", "oma"][i - 2]]
			p.wear(c[1], c[2])
		var at: Vector3 = [Vector3(3.6, 0.65, -1.6), Vector3(3.7, 0.65, 0.1), Vector3(-6.6, 0.40, 2.9), Vector3(-7.7, 0.40, 2.7), Vector3(-8.8, 0.40, 2.9)][i]
		p.global_transform = _frame * Transform3D(Basis(Vector3.UP, [2.0, 1.7, PI - 0.35, PI - 0.45, PI - 0.55][i]), at)
		p.set_meta("sits", i >= 2)
		_folk.append(p)
	turn = 0
	total = 0
	_eye = Vector3.INF
	_next()


func leave() -> void:
	if not on: return
	on = false
	_box.visible = false
	for c in _end.get_children(): c.queue_free()
	for p in _folk + [_car, _cart, _boat]: if is_instance_valid(p): p.queue_free()
	_folk.clear()
	_wheels.clear()
	_fingers.clear()
	hands = [false, false]
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	_near = -4.0
	if main.turns.on:
		if state == "klaar": main.still_over(total)
		return
	if main.game == "story":
		if state == "klaar": main.story.backed(total)
		return
	if state == "klaar": main._on_event("Trailer erin: %d" % total, total * 5)


func _next() -> void:
	for c in _end.get_children(): c.queue_free()
	var j: Array = JOBS[turn]
	turn += 1
	_eye = Vector3.INF
	state = "rij"
	t = 0.0
	clock = 0.0
	pulls = 0
	jams = 0
	drowned = false
	points = 0
	bar = j[2]
	car = {"u": j[3], "s": j[4], "h": j[5], "g": j[5], "d": 0.0}
	_way = 0
	_stuck = ""
	_word = ""
	_free = Vector3.ZERO
	_fingers.clear()
	hands = [false, false]
	if is_instance_valid(_boat): _boat.queue_free()
	_boat = load("res://models/%s.glb" % j[0]).instantiate()
	add_child(_boat)
	var box := AABB()
	for m in _boat.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _in(m) * m.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	_keel = -maxf(box.position.y, -0.45)
	_cart.get_child(0).scale.z = bar / 3.4
	for k in [4, 5]: _wheels[k][0].position.z = bar
	_place(0.0)


func _in(m: Node3D) -> Transform3D:
	var out := m.transform
	var p := m.get_parent()
	while p != _boat:
		out = p.transform * out
		p = p.get_parent()
	return out


# --- How it rolls -------------------------------------------------------------

static func tail(a: float) -> Vector2: return Vector2(sin(a), cos(a))
## The ball, and the middle of the axle of the trailer.
static func ball(c: Dictionary) -> Vector2: return Vector2(c.u, c.s) + tail(c.h) * BALL
static func axle(c: Dictionary, long: float) -> Vector2: return ball(c) + tail(c.g) * long


## One step of the car and what hangs behind it. v above zero is backwards.
static func roll(c: Dictionary, v: float, long: float, dt: float) -> void:
	var at := Vector2(c.u, c.s) + tail(c.h) * v * dt
	var dh: float = v / BASE * tan(c.d)
	var dg: float = (v * sin(c.g - c.h) - BALL * dh * cos(c.g - c.h)) / long
	c.u = at.x
	c.s = at.y
	c.h = wrapf(c.h + dh * dt, -PI, PI)
	c.g = wrapf(c.g + dg * dt, -PI, PI)


static func fold(c: Dictionary) -> float: return wrapf(c.g - c.h, -PI, PI)


## Why it cannot go on this way, or "".
func _blocked(back: bool) -> String:
	var a := axle(car, bar)
	if back:
		if absf(fold(car)) > FOLDED: return "Geschaard!"
		if a.y > -3.0 and absf(a.x) > 1.45 and a.y < 6.0: return "Naast de helling!"
		if a.y > -2.0 and absf(car.g) > 0.75: return "Te scheef!"
		if car.s > -2.6 and absf(car.u) > 1.6: return "Naast de helling!"
	for p in [a + tail(car.g) * 1.2, Vector2(car.u, car.s) - tail(car.h) * 3.4]:
		if absf(p.x) > 7.2 and signf(p.x) == signf((p - Vector2(car.u, car.s)).x + 0.001) and (p == a + tail(car.g) * 1.2) == back: return "Einde van het erf!"
	if not back and car.s - cos(car.h) * 3.4 < -31.0: return "Verder kan niet!"
	return ""


func step(dt: float) -> void:
	if not on: return
	t += dt
	if state == "uit" or state == "klaar":
		_free.y += (0.9 if state == "uit" else 0.3) * dt * exp(-t * 0.4)
		return
	var both: bool = hands[0] and hands[1] or Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
	if state == "los":
		# The boat is off. The car would like to go as well.
		_free.y += 1.5 * dt
		if t > 0.25:
			roll(car, minf(0.5 + 0.9 * t, 2.2), bar, dt)
			car.d = move_toward(car.d, 0.0, dt)
			if car.s > 1.9: _drown()
		return
	if t < 0.7: return      # first have a look
	clock += dt
	var side := (1.0 if hands[1] else 0.0) - (1.0 if hands[0] else 0.0)
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): side = 1.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): side = -1.0
	var was := _way
	_way = -1 if both else 1
	if both:
		# Forward it straightens out by itself: the wheel follows the trailer a little.
		car.d = move_toward(car.d, clampf(fold(car) * -0.35, -0.3, 0.3), 1.6 * dt)
		if was != -1: pulls += 1
	elif side != 0.0: car.d = move_toward(car.d, side * LOCK, 1.5 * dt)
	else: car.d = move_toward(car.d, 0.0, 1.9 * dt)
	var why := _blocked(not both)
	if why != "":
		if why != _stuck:
			_stuck = why
			if why != "Verder kan niet!":
				jams += 1
				main.sound.one("krak" if why == "Geschaard!" else "thud", 0.8, 0.9)
				_shout(true)
		_way = 0
		return
	if both or _stuck == "Verder kan niet!": _stuck = ""
	if _stuck != "" and not both: _stuck = ""
	var v := -AHEAD if both else BACK
	roll(car, v, bar, dt)
	_roll += v * dt / 0.32
	_said -= dt
	if clock > 6.0 and _said <= 0.0 and (absf(fold(car)) > 0.6 or randf() < 0.002): _shout(false)
	if axle(car, bar).y > AFLOAT: _afloat()


func _shout(now: bool) -> void:
	if _said > 0.0 and not now: return
	_said = 5.5
	main.life.shout.call_out(SHOUTS.pick_random(), _frame * Vector3([-6.6, -7.7, 3.6].pick_random(), 2.2, 2.0))


func _afloat() -> void:
	state = "los"
	t = 0.0
	hands = [false, false]
	_fingers.clear()
	var a := axle(car, bar)
	_free = Vector3(a.x, a.y, car.g)
	main.sound.one("splash", 1.2, 0.8)
	main._drip(_frame * Vector3(a.x, 0.2, -a.y - 1.0), 1.4)


func _brake() -> void:
	if state != "los" or t < 0.25: return
	main.sound.one("krat", 0.8, 0.9)
	_over()


func _drown() -> void:
	drowned = true
	main.sound.one("splash", 0.8, 1.0)
	main._drip(_frame * Vector3(car.u, 0.4, -car.s), 2.4)
	if not main.turns.on: main.prizes.add("trailer_nat")
	main.hud.album.take(_frame * Vector3(-5.0, 2.6, -car.s - 4.5), _frame * Vector3(car.u, 0.5, -car.s + 0.6), 44.0, ["Hij stond op de handrem. Zei jij.", "Er zit een snoek in het handschoenenvak.", "Een amfibievoertuig, sinds vanmiddag."].pick_random())
	_over()


## Out of a hundred: every time forward costs, being crooked costs, and so does the time of everybody who is watching.
func _over() -> void:
	var crooked := absf(rad_to_deg(car.g))
	points = clampi(100 - 7 * pulls - 6 * jams - roundi(minf(crooked * 0.6, 18.0)) - roundi(clampf((clock - 26.0) * 0.8, 0.0, 24.0)) - (25 if drowned else 0), 5, 100)
	total += points
	state = "uit"
	t = 0.0
	_word = "nat" if drowned else "mooi" if points >= 85 else "goed" if points >= 55 else "lang"
	main.sound.one("finish" if points >= 55 else "boe", 1.0, 0.7)


func _on() -> void:
	if turn < JOBS.size():
		_next()
		return
	state = "klaar"
	t = 0.0
	if not main.turns.on:
		main.prizes.most("trailer", total)
		main.prizes.add("trailers")
		main.prizes.save()
	var view_: Vector2 = main.hud.play_ui.size
	var w := minf(view_.x - 60.0, 560.0)
	var y := view_.y * (0.60 if main.hud.tall else 0.72)
	var todo := [["Verder", Look.ORANGE, leave]] if main.game == "story" or main.turns.on else [["Nog eens", Look.ORANGE, func():
		_record = maxi(_record, total)
		turn = 0
		total = 0
		_next()], ["Weer varen", Look.TEAL, leave]]
	for i in todo.size():
		var b := Look.button(todo[i][0], todo[i][1], 28, todo[i][2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2(view_.x * 0.5 + (i - todo.size() * 0.5) * (w * 0.5 + 8.0), y)
		_end.add_child(b)


# --- Thumbs -------------------------------------------------------------------

func press(side: int) -> void:
	match state:
		"rij": hands[side] = true
		"los": _brake()
		"uit": if t > 1.4: _on()


func release(side: int) -> void: hands[side] = false


func _touch(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.device == InputEvent.DEVICE_ID_EMULATION or e.button_index != MOUSE_BUTTON_LEFT: return
	elif not e is InputEventScreenTouch: return
	var finger: int = e.index if e is InputEventScreenTouch else 99
	if e.pressed:
		var side := 0 if e.position.x < _tap.size.x * 0.5 else 1
		_fingers[finger] = side
		press(side)
	elif _fingers.has(finger):
		var side: int = _fingers[finger]
		_fingers.erase(finger)
		if not _fingers.values().has(side): release(side)


func _unhandled_key_input(e: InputEvent) -> void:
	if on and e.pressed and not e.is_echo() and state != "rij": press(0)


# --- What you see -------------------------------------------------------------

## Height of the yard and the slab. The same line as in make_models.py.
static func high(s: float) -> float:
	if s < -1.2: return 0.48
	return 0.48 - 0.17 * (s + 1.2)


static func _spin(a: float, rise: float) -> Basis: return Basis(Vector3.UP, PI - a) * Basis(Vector3.RIGHT, rise)


func _place(dt: float) -> void:
	var r := tail(car.h)
	var back := Vector2(car.u, car.s)
	var front := back - r * BASE
	var rise := atan2(high(front.y) - high(back.y), BASE)
	var mid := (back + front) * 0.5
	var sink := 0.0 if not drowned else 0.25 * smoothstep(0.0, 1.5, t)
	_car.transform = _frame * Transform3D(_spin(car.h, rise), Vector3(mid.x, (high(back.y) + high(front.y)) * 0.5 - sink, -mid.y))
	var b := ball(car)
	var a := axle(car, bar)
	var hook := high(back.y) + 0.0 - BALL * sin(rise)
	var up := atan2(hook - high(a.y), bar)
	_cart.transform = _frame * Transform3D(_spin(car.g, up), Vector3(b.x, hook - sink, -b.y))
	for w in _wheels:
		w[0].basis = Basis(Vector3.UP, car.d * 1.0 if w[1] else 0.0) * Basis(Vector3.RIGHT, _roll)
	if state == "rij":
		var seat := Transform3D(Basis.IDENTITY, Vector3(0, 0.60 + _keel, bar - 0.25))
		_boat.global_transform = _cart.global_transform * seat
	else:
		# Off it goes, and the water takes over.
		var way := tail(_free.z)
		var gone := smoothstep(0.0, 1.2, t) if state == "los" else 1.0
		var p := Vector2(_free.x, 0.0) + Vector2(way.x * (_free.y - AFLOAT), _free.y)
		var from := _cart.global_transform * Vector3(0, 0.60 + _keel, bar - 0.25)
		var w2 := _frame * Vector3(p.x, 0, -p.y)
		var float_ := Vector3(w2.x, Map.wave(Vector2(w2.x, w2.z), main.boat.time) + 0.02, w2.z)
		_boat.global_transform = Transform3D(_frame.basis * _spin(_free.z, 0.03 * sin(_idle * 1.7) * gone), from.lerp(float_, gone) if state == "los" else float_)


func update(dt: float) -> void:
	if not on: return
	_idle += dt
	_tap.queue_redraw()
	_place(dt)
	for i in _folk.size():
		var glad: bool = state in ["uit", "klaar"] and (points >= 55 or drowned)
		var sits: bool = _folk[i].get_meta("sits")
		var ph := _idle * 1.2 + i * 1.8
		var p := {"look": Vector3(0.05, 0.3 * sin(ph * 0.5), 0)}
		var low := 0.30 if not sits else 0.0
		if sits: p.merge({"hip": Vector3(0, 0.48, 0.02), "turn": Vector3(0.10, 0, 0), "fl": Vector3(-0.15, 0.02, -0.52), "fr": Vector3(0.16, 0.02, -0.46), "knee": Vector3(0, 0.8, -0.6)})
		if glad: p.merge({"hl": Vector3(-0.36, 1.38 + low + 0.09 * sin(_idle * 9.0 + i), -0.1), "hr": Vector3(0.36, 1.38 + low - 0.09 * sin(_idle * 9.0 + i), -0.1)})
		elif not sits and state == "rij":
			# Waving you in, each in a direction of his own.
			p.merge({"hl": Vector3(-0.45 - 0.22 * sin(_idle * 4.0 + i * 2.0), 1.35, -0.25), "hr": Vector3(0.45 - 0.22 * sin(_idle * 4.0 + i * 2.0), 1.35, -0.25)})
		else: p.merge({"hl": Vector3(-0.22, 0.60 + low * 1.4, -0.34), "hr": Vector3(0.20, 0.86 + low * 0.6, -0.30) if fmod(ph, 7.0) < 1.6 else Vector3(0.22, 0.60 + low * 1.4, -0.34)})
		_folk[i].pose(p, dt, 9.0)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	# High behind the nose of the car, looking over it at the water.
	var a := axle(car, bar)
	var mid := Vector2(car.u, car.s).lerp(a, 0.5)
	var to := Vector3(mid.x * 0.75, 0.0, mid.y)
	if state in ["uit", "klaar"]: to = Vector3(0.0, 0.0, 1.5)
	if _eye == Vector3.INF: _eye = to
	_eye = _eye.lerp(to, 1.0 - exp(-2.6 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0 if portrait else -0.7
	cam.fov = 62.0 if portrait else 46.0
	var far := 12.5 if portrait else 11.5
	cam.position = _frame * Vector3(_eye.x * 1.05, 9.2 if portrait else 7.4, -(_eye.z - far))
	cam.look_at(_frame * Vector3(_eye.x, 0.4, -(_eye.z + 2.2)))


## Where the axle of the trailer goes if you hold the wheel like this.
func _ahead() -> PackedVector2Array:
	var c := car.duplicate()
	var out := PackedVector2Array()
	for k in 130:
		roll(c, BACK, bar, 0.05)
		if absf(fold(c)) > FOLDED: break
		if k % 8 == 7 and k > 20: out.append(axle(c, bar) + tail(c.g) * 1.3)
	return out


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var v := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 40.0: size = int(size * (v.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	if state != "klaar": put.call("%s%s   %d van %d" % [main.turns.name_(main.turns.now) + "   " if main.turns.on else "", JOBS[turn - 1][1], turn, JOBS.size()], top + 26, 24, Look.CREAM, f)
	match state:
		"rij":
			if _stuck != "":
				put.call(_stuck, top + 74, 44, Color(1.0, 0.62, 0.45), f)
				put.call("Beide duimen: vooruit" if _stuck != "Verder kan niet!" else "Weer achteruit", top + 108, 24, Look.GOLD, small)
			elif clock < 9.0:
				var words: String = HINTS[turn - 1]
				if tall:
					for k in 2: put.call(words.split(". ")[mini(k, words.split(". ").size() - 1)], top + 62 + 30 * k, 23, Look.GOLD, small)
				else: put.call(words, top + 62, 23, Look.GOLD, small)
			if pulls > 0: put.call("%d keer vooruit" % pulls, top + (142.0 if _stuck != "" or clock < 9.0 and tall else 96.0), 21, Look.CREAM, small)
			var cam: Camera3D = main.cam
			var path := _ahead() if _way >= 0 else PackedVector2Array()
			for i in path.size():
				var w := _frame * Vector3(path[i].x, high(path[i].y) + 0.05, -path[i].y)
				if cam.is_position_behind(w): continue
				var good := path[i].y < -2.5 or absf(path[i].x) < 1.45
				var dot := cam.unproject_position(w) * (v / Vector2(main.get_viewport().get_visible_rect().size))
				c.draw_circle(dot, 11.0 - 0.35 * i, Color(Look.INK, 0.6), true, -1.0, true)
				c.draw_circle(dot, 8.0 - 0.30 * i, Look.GOLD if good else Color(1.0, 0.40, 0.28), true, -1.0, true)
			_wheel(c, Vector2(v.x * 0.5, v.y - (150.0 if tall else 56.0) - m.y), 40.0)
			for k in 2:
				var x := m.x + 90.0 if k == 0 else v.x - m.x - 90.0
				var y := v.y - (170.0 if tall else 92.0) - m.y
				c.draw_circle(Vector2(x, y), 54.0, Color(Look.INK, 0.62 if hands[k] else 0.36), true, -1.0, true)
				c.draw_arc(Vector2(x, y), 54.0, 0, TAU, 36, Color(Look.ORANGE if hands[k] else Look.CREAM, 0.9), 4.0, true)
				var d := -1.0 if k == 0 else 1.0
				if hands[0] and hands[1]: c.draw_colored_polygon(PackedVector2Array([Vector2(x - 22, y - 12), Vector2(x + 22, y - 12), Vector2(x, y + 22)]), Look.CREAM)
				else: c.draw_colored_polygon(PackedVector2Array([Vector2(x - d * 12, y - 22), Vector2(x - d * 12, y + 22), Vector2(x + d * 22, y)]), Look.CREAM)
		"los":
			var big_ := 1.0 + 0.12 * sin(t * 18.0)
			put.call("HANDREM!", v.y * 0.42, int(76 * big_), Look.GOLD, f)
			put.call("Tik!", v.y * 0.42 + 48, 34, Look.CREAM, f)
		"uit":
			put.call({"mooi": "Strak erin!", "goed": "Hij ligt erin!", "lang": "Eindelijk!", "nat": "Handrem vergeten!"}[_word], top + 78, 44, Look.CREAM, f)
			put.call("%d punten" % points, top + 136, 56, Look.GOLD, f)
			var parts := ["%d s" % roundi(clock), "in één keer" if pulls == 0 else "%d keer vooruit" % pulls]
			if absf(car.g) > 0.12: parts.append("%d graden scheef" % roundi(absf(rad_to_deg(car.g))))
			if drowned: parts.append("en de auto erbij")
			put.call("   ".join(parts), top + 172, 24, Look.CREAM, small)
			if t > 0.8: put.call("\"%s\"" % SAYS[_word][(turn + points) % 3], v.y - (250.0 if tall else 92.0), 26, Look.CREAM, small)
			if t > 1.6: put.call("Tik om verder te gaan", v.y - (150.0 if tall else 36.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
		"klaar":
			put.call("Alle drie erin", top + 26, 40, Look.CREAM, f)
			put.call("%d punten" % total, top + 92, 60, Look.GOLD, f)
			if not main.turns.on: put.call("Je record!" if total > _record else "Record: %d punten" % maxi(_record, total), top + 126, 24, Look.CREAM, small)


## The steering wheel, seen by the driver looking over his shoulder: it turns the way your thumb pushes.
func _wheel(c: Control, at: Vector2, r: float) -> void:
	var a: float = car.d / LOCK * 1.9
	c.draw_circle(at, r + 7.0, Color(Look.INK, 0.45), true, -1.0, true)
	c.draw_arc(at, r, 0, TAU, 40, Look.CREAM, 9.0, true)
	for k in 3: c.draw_line(at, at + Vector2.from_angle(a + PI * 0.5 + k * TAU / 3.0) * r, Look.CREAM, 8.0, true)
	c.draw_circle(at, 13.0, Look.ORANGE, true, -1.0, true)
