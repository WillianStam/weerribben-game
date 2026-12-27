extends Node3D
## Fierljeppen, as they do it up here: run up the planks, into the pole that stands in the ditch, climb while it goes over, and
## let go in time. Left and right in turn is running, and climbing as well. A swipe up, or the button, is letting go.
## Run too slowly and the pole comes back. Climb too early and it stops at the top. Three jumps, the furthest one counts.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Mate = preload("res://scripts/mate.gd")
const Bommetje = preload("res://scripts/bommetje.gd")

## In every village: the edge of the bank where you jump, which way the water is in 24ths of a turn, and how wide the ditch is.
const SPOTS := {"belt": [Vector2(-169.09, -101.8), 11, 9.8], "giethoorn": [Vector2(-540.35, -376.6), 0, 9.5], "beulaker": [Vector2(450.25, 777.33), 14, 10.5], "kalenberg": [Vector2(340.23, 244.04), 1, 9.8], "zwartsluis": [Vector2(333.7, 210.77), 4, 10.5]}
const RUN := 9.0           # metres of plank
const DECK := 1.0
const FOOT := 2.3          # where the pole stands, from the edge
const DEEP := 1.5
const LONG := 9.4
const GRIP := 4.3          # how far up the pole you grab it
const TOP := 8.6
const G := 9.8
const FAST := 8.2
const TURNS := 3
const DRY := 30
const SAYS := {
	"droog": ["Droge sokken! Hoe dan?", "In Friesland huilen ze nu.", "Mijn opa deed dat met klompen aan."],
	"nat": ["Bijna. Zei de sloot.", "Je was er. Met je handen.", "Er zit kroos in je baard."],
	"terug": ["Die stok had er geen zin in.", "Je kwam terug. Dat is ook trouw.", "Rennen. Dat was het idee."],
	"lang": ["Je mag hem ook loslaten.", "Hij was al bij de overkant. Jij ook, ooit.", "De stok ligt. Jij ook."],
}
const SHOUTS := ["KLIMMEN!", "LOS! LOS!", "Hoger, joh!", "Kijk uit voor de koe!"]

var main: Node
var on := false
## "sta", "ren", "stok", "lucht", "nat" (dry or not), "klaar"
var state := ""
var t := 0.0
var turn := 0
var side := -1             # which foot was last
var run := 0.0             # speed on the planks
var _back := 0.0
## Behind the runner on the other side, and lower: there a tree or the laundry would be in the way.
const OTHER := ["belt", "giethoorn", "beulaker"]
var _close := 0.0          # upright, how near the camera is
var at_ := -RUN            # where you are on them
var angle := 0.0           # of the pole; zero is upright, forward is over the water
var speed := 0.0
var high := GRIP           # your hands along the pole
var goal := GRIP
var metres := 0.0
var points := 0
var best := 0
var far := 0.0             # the metres of the best one
var dry := false
var what := ""
var wide := 10.0
var who: Person
var _spot := Vector2.INF
var _frame := Transform3D()
var _pole: Node3D
var _folk: Array = []
var _at := Vector2.ZERO    # the middle of you: metres from the edge, height
var _v := Vector2.ZERO
var _step := 0.0
var _seat := 1.0
var _ask: Button
var _off: Button
var _box: Control
var _tap: Control
var _end: Control
var _spray: CPUParticles3D
var _near := 0.0
var _shot := false
var _eye := Vector3.ZERO
var _lens := 34.0
var _record := 0
var _idle := 0.0
var _down := {}            # finger -> where it came down


func setup(new_main: Node) -> void:
	main = new_main
	var s: Array = SPOTS.get(Map.place, [])
	if not s.is_empty():
		_spot = s[0]
		wide = s[2]
		var out := Vector2.from_angle(s[1] * TAU / 24.0)
		_frame = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(_spot.x, 0, _spot.y))
		# The camera hangs over the ditch, on the side where that goes on the longest.
		var most := -999.0
		for q: float in [1.0, -1.0]:
			# And not behind a bridge.
			var deep := 0.0
			for k in range(4, 19, 2): deep += clampf(-Map.water_distance(_flat(Vector3(q * k, 0, wide * 0.5))), 0.0, 3.0) - (15.0 if not Map.bridge_at(_flat(Vector3(q * k, 0, wide * 0.5))).is_empty() else 0.0)
			if deep > most:
				most = deep
				_seat = q
		_plant()
	_ask = Look.button("Fierljeppen!", Look.ORANGE, 30, begin)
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
	_off = Look.button("Los!", Look.ORANGE, 34, let_go)
	_off.visible = false
	_box.add_child(_off)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)


func _flat(p: Vector3) -> Vector2:
	var q := _frame * p
	return Vector2(q.x, q.z)


func _land(z: float) -> float: return maxf(Map.ground(_flat(Vector3(0, 0, z))), 0.15)


## Planks on trestles, a bed of sand across the water, and the pole. They are there whether you jump or not.
func _plant() -> void:
	var all := Node3D.new()
	add_child(all)
	all.transform = _frame
	var wood := World.material(Color(0.48, 0.32, 0.18))
	var dark := World.material(Color(0.40, 0.27, 0.16))
	var sand := World.material(Color(0.60, 0.43, 0.24))
	var parts := []
	for i in 6: parts.append(World.add(all, World.box(1.34, 0.07, RUN / 6.0 - 0.05), wood if i % 2 else World.material(Color(0.56, 0.38, 0.22)), Vector3(0, DECK - 0.035, -RUN + (i + 0.5) * RUN / 6.0 + 0.2)))
	for z: float in [-8.4, -5.6, -2.8, -0.1]:
		var low := _land(z) if z < -0.5 else -0.6
		for x: float in [-0.55, 0.55]: parts.append(World.add(all, World.box(0.11, DECK - low, 0.11), dark, Vector3(x, (DECK + low) * 0.5 - 0.06, z)))
	# A step up behind it.
	parts.append(World.add(all, World.box(1.1, 0.5, 0.5), dark, Vector3(0, 0.45 + _land(-9.3) * 0.5, -RUN - 0.1)))
	var lift := _land(wide + 3.0)
	parts.append(World.add(all, World.box(4.6, 0.30, 7.0), sand, Vector3(0, lift - 0.03, wide + 3.8)))
	for x: float in [-2.35, 2.35]: parts.append(World.add(all, World.box(0.14, 0.42, 7.2), dark, Vector3(x, lift, wide + 3.8)))
	for z: float in [wide + 0.25, wide + 7.35]: parts.append(World.add(all, World.box(4.8, 0.42, 0.14), dark, Vector3(0, lift, z)))
	# A flag to aim for.
	parts.append(World.add(all, World.cyl(0.035, 2.4), wood, Vector3(-2.35, lift + 1.2, wide + 0.3)))
	parts.append(World.add(all, World.box(0.75, 0.45, 0.02), World.material(Color(0.93, 0.46, 0.12)), Vector3(-1.95, lift + 2.15, wide + 0.3)))
	_pole = Node3D.new()
	add_child(_pole)
	for i in 6: parts.append(World.add(_pole, World.cyl(0.055, LONG / 6.0), World.material(Color(0.95, 0.92, 0.84) if i % 2 else Color(0.86, 0.20, 0.14)), Vector3(0, (i + 0.5) * LONG / 6.0, 0)))
	parts.append(World.add(_pole, World.cyl(0.24, 0.05), dark, Vector3(0, 0.25, 0)))
	for m in parts: m.visibility_range_end = 220.0
	_rest()


## Out of the way of everybody who sails past: in the grass beside the planks.
func _rest() -> void:
	_pole.transform = _frame * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.02), Vector3(-1.25 * _seat, _land(-5.0) + 0.12, -0.6))


func _stand() -> void:
	_pole.transform = _frame * Transform3D(Basis(Vector3.RIGHT, angle), Vector3(0, -DEEP, FOOT))


func offer(dt: float) -> void:
	if on: return
	var b = main.boat
	var near: bool = _spot != Vector2.INF and main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and not main.day.on and main.astray.is_empty() and absf(b.speed) < 7.5 and b.pos.distance_to(_flat(Vector3(0, 0, wide * 0.5))) < 20.0
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6 and not main.slinger._ask.visible
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(290, 78)
		_ask.position = Vector2((view_.x - 290.0) * 0.5, view_.y - (330.0 if main.hud.tall else 214.0))


## Where the boat lies meanwhile, and which way it points.
func berth() -> Array:
	var p := _flat(Vector3(-8.0 * _seat, 0, wide * 0.5))
	var most := 0.0
	for x: float in [-8.0, -6.0, -10.0, 8.0, 10.0]:
		for z: float in [0.5, 0.35, 0.65]:
			var q := _flat(Vector3(x * _seat, 0, wide * z))
			var deep := 9.0
			for k in 8: deep = minf(deep, -Map.water_distance(q + Vector2.from_angle(k * TAU / 8.0) * 2.0))
			if minf(deep, 2.0) > most + 0.2:
				most = minf(deep, 2.0)
				p = q
	return [p, (_flat(Vector3.ZERO) - _flat(Vector3(_seat, 0, 0))).normalized()]


func record() -> int: return int(main.prizes.counts.get("fierljep", 0))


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
	turn = 0
	best = 0
	far = 0.0
	_shot = false
	_record = record()
	if not who:
		who = Person.new()
		add_child(who)
	var mine: Array = Dress.parts(false)
	who.wear("jij", mine[1], mine[2], mine[0], mine[3])
	who.visible = true
	if main.turns.on: Mate.dress(who, main.turns.who[main.turns.now], true)
	if not _spray:
		_spray = main.splash.duplicate()
		_spray.amount = 160
		_spray.lifetime = 1.4
		_spray.emission_box_extents = Vector3(0.5, 0.1, 0.5)
		_spray.spread = 18.0
		_spray.gravity = Vector3(0, -G, 0)
		add_child(_spray)
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	for i in 3:
		var p := Person.new()
		add_child(p)
		Mate.dress(p, five[i])
		var z := wide + 1.6 + i * 1.5
		p.global_transform = _frame * Transform3D(Basis(Vector3.UP, 0.5 * _seat), Vector3((-3.0 - 0.3 * (i % 2)) * _seat, _land(z), z))
		_folk.append(p)
	visible = true
	_eye = Vector3.ZERO
	_next()


func leave() -> void:
	if not on: return
	on = false
	_box.visible = false
	_down.clear()
	for c in _end.get_children(): c.queue_free()
	for p in _folk: p.queue_free()
	_folk.clear()
	who.visible = false
	_rest()
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	_near = -4.0
	_clear_water(false)
	if main.turns.on:
		if state == "klaar": main.still_over(best)
		return
	if main.game == "story":
		if state == "klaar": main.story.vaulted(far)
		return
	if best > 0:
		main._on_event("Fierljeppen: " + _long(far), best * 5)
		main.boat.flow = 1.0


## Nobody sails through a jump.
func _clear_water(yes: bool) -> void:
	var at := _flat(Vector3(0, 0, wide * 0.5))
	for b in main.life.traffic.boats:
		if b.node and is_instance_valid(b.node) and b.pos.distance_squared_to(at) < 500.0: b.node.visible = not yes


func _long(m: float) -> String: return ("%.1f meter" % m).replace(".", ",")


func _next() -> void:
	for c in _end.get_children(): c.queue_free()
	state = "sta"
	t = 0.0
	turn += 1
	side = -1
	run = 0.0
	at_ = -RUN + 0.4
	high = GRIP
	goal = GRIP
	angle = -asin((FOOT + 0.3) / GRIP)
	speed = 0.0
	what = ""
	dry = false
	_step = 0.0
	_off.visible = false
	_at = Vector2(at_, DECK + 0.95)
	_stand()


## A thumb on the left (0) or on the right (1). In turn is running; the same one again is hopping.
func tap(which: int) -> void:
	var good := which != side
	match state:
		"sta":
			if t < 0.3: return
			state = "ren"
			t = 0.0
			side = which
			run = 1.6
		"ren":
			side = which
			run = minf(run + (1.08 if good else 0.25), FAST)
			main.sound.one("thud", randf_range(1.5, 1.8), 0.16)
		"stok":
			side = which
			goal = minf(goal + (0.34 if good else 0.10), TOP)
			main.sound.one("krat", randf_range(1.3, 1.6), 0.12)
		"nat":
			if t > 1.6: _on()


func _touch(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var finger: int = e.index if e is InputEventScreenTouch else 0
		if e.pressed:
			_down[finger] = e.position
			tap(0 if e.position.x < _tap.size.x * 0.5 else 1)
		else: _down.erase(finger)
	elif e is InputEventScreenDrag or e is InputEventMouseMotion:
		var finger: int = e.index if e is InputEventScreenDrag else 0
		if state == "stok" and _down.has(finger) and _down[finger].y - e.position.y > 70.0:
			_down.erase(finger)
			let_go()


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or not e.pressed: return
	match e.physical_keycode:
		KEY_LEFT, KEY_A: tap(0)
		KEY_RIGHT, KEY_D: tap(1)
		KEY_SPACE: if state == "stok": let_go()
		else: tap(1 - maxi(side, 0))


## Into the pole, with whatever speed you have.
func _grab() -> void:
	state = "stok"
	t = 0.0
	side = -1
	speed = run * cos(angle) / high
	main.sound.one("whoosh", 0.8, 0.6)
	main.sound.one("krak", 1.5, 0.25)


func let_go() -> void:
	if state != "stok" or t < 0.25: return
	_at = _middle()
	# Everybody gives a push.
	_v = Vector2(speed * high * cos(angle) + 1.2, -speed * high * sin(angle) + 1.6)
	state = "lucht"
	t = 0.0
	_off.visible = false
	main.sound.one("whoosh", 1.15, 0.7)
	if turn >= 2 and not _shot and angle > 0.1: _photo()


func _middle() -> Vector2: return Vector2(FOOT + (high - 0.9) * sin(angle) - 0.22 * cos(angle), -DEEP + (high - 0.9) * cos(angle) + 0.22 * sin(angle))


func step(dt: float) -> void:
	if not on: return
	t += dt
	match state:
		"ren":
			run *= exp(-0.55 * dt)
			at_ += run * dt
			_step += run * dt
			_at = Vector2(at_, DECK + 0.95)
			# Standing still on the planks is no use to anybody.
			if run < 0.5: run = 0.5
			if at_ >= -0.35: _grab()
		"stok":
			var was := high
			high = minf(goal, high + 2.6 * dt)
			var up := (high - was) / dt
			speed += (G / high * sin(angle) - 2.0 * up * speed / high) * dt
			angle += speed * dt
			_at = _middle()
			if angle < -0.70 and speed < 0.0 or t > 8.0:
				what = "terug"
				_at = Vector2(maxf(_at.x, 0.7), _at.y)
				_fall()
			elif angle > 1.2:
				what = "lang"
				_fall()
		"lucht":
			_v.y -= G * dt
			_at += _v * dt
			if angle < 1.45:
				speed += G / 6.0 * sin(angle) * dt
				angle += speed * dt
			var floor_ := _land(_at.x) + 0.75 if _at.x > wide + 0.15 else 0.45
			if _at.y <= floor_ and _v.y < 0.0: _land_()


## Off the pole without wanting to.
func _fall() -> void:
	_v = Vector2.ZERO
	state = "lucht"
	t = 0.0
	_off.visible = false


func _land_() -> void:
	metres = snappedf(maxf(_at.x, 0.0), 0.1)
	dry = _at.x > wide + 0.15
	if what == "": what = "droog" if dry else "nat"
	if what == "terug": metres = 0.0
	points = 0 if what == "terug" else maxi(roundi(metres * 10.0) + (DRY if dry else 0), 1)
	if points > best:
		best = points
		far = metres
	state = "nat"
	t = 0.0
	if not main.turns.on:
		main.prizes.most("fierljep", points)
		if dry: main.prizes.add("fierljep_droog")
	if dry:
		main.sound.one("thud", 0.9, 0.9)
		main.sound.one("finish", 1.1, 0.5)
		main.life.shout.call_out(["DROOG!", "JAAA!", "Wat een sprong!"][turn % 3], _frame * Vector3(-3.0 * _seat, 2.4, wide + 2.0))
		return
	var at := _frame * Vector3(0, 0.1, _at.x)
	_spray.position = at
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 7.5
	_spray.scale_amount_max = 1.3
	_spray.restart()
	_spray.emitting = true
	main.ring.position = Vector3(at.x, 0.22, at.z)
	main.ring.scale = Vector3.ONE * 3.4
	main.ring.set_meta("age", 0.0)
	main.sound.one("splash", 1.1, 1.0)


func _photo() -> void:
	_shot = true
	var at := _frame * Vector3(0, _at.y, _at.x + 0.4)
	main.hud.album.take(_frame * Vector3(7.5 * _seat, 1.4, _at.x + 3.0), at, 46.0, ["Los van de stok. Los van alles.", "Halverwege leek het een goed plan.", "De sloot keek toe."].pick_random())


func _on() -> void:
	if turn < TURNS: _next()
	else: _finish()


func _finish() -> void:
	state = "klaar"
	t = 0.0
	var view_: Vector2 = main.hud.play_ui.size
	var w := minf(view_.x - 60.0, 560.0)
	var y := view_.y * (0.60 if main.hud.tall else 0.70)
	if main.turns.on or main.game == "story":
		var on_ := Look.button("Verder", Look.ORANGE, 28, leave)
		on_.size = Vector2(w * 0.5, 80)
		on_.position = Vector2((view_.x - w * 0.5) * 0.5, y)
		_end.add_child(on_)
		return
	for d in [["Nog eens", Look.ORANGE, func():
		turn = 0
		_record = maxi(_record, best)
		best = 0
		far = 0.0
		_next()], ["Weer varen", Look.TEAL, leave]]:
		var b := Look.button(d[0], d[1], 28, d[2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view_.x - w) * 0.5 + (0.0 if d[0] == "Nog eens" else w * 0.5 + 8.0), y)
		_end.add_child(b)


## Now is a good time: past the top, not yet lying down.
func ripe() -> bool: return state == "stok" and angle > 0.38 and angle < 0.92


func update(dt: float) -> void:
	if not on: return
	_idle += dt
	_tap.queue_redraw()
	_clear_water(true)
	_stand()
	_off.visible = state == "stok" and angle > 0.0
	if _off.visible:
		_off.size = Vector2(230, 92)
		_off.position = Vector2((_box.size.x - 230.0) * 0.5, _box.size.y - (300.0 if main.hud.tall else 118.0))
	for i in _folk.size():
		var glad := state == "lucht" or state == "nat" and dry or state == "stok" and angle > 0.0
		_folk[i].pose({"hl": Vector3(-0.38, 1.85 + 0.10 * sin(_idle * 9.0 + i), -0.1), "hr": Vector3(0.38, 1.85 - 0.10 * sin(_idle * 9.0 + i), -0.1)} if glad else {"hl": Vector3(-0.30, 0.98, -0.12), "hr": Vector3(0.30, 1.0, -0.12), "look": Vector3(0.05, 0.2 * sin(_idle + i), 0)}, dt)
	var p := {}
	var way := Basis(Vector3.UP, PI)
	var at := Vector3(0, _at.y - 0.95, _at.x)
	who.visible = true
	match state:
		"sta": p = {"hip": Vector3(0, 0.88 + 0.02 * sin(_idle * 4.0), 0), "bend": Vector3(-0.2, 0, 0), "fl": Vector3(-0.12, 0.02, -0.25), "fr": Vector3(0.12, 0.02, 0.25), "hl": Vector3(-0.32, 1.0, -0.2), "hr": Vector3(0.32, 1.0, 0.1)}
		"ren":
			var a := _step * 2.6
			p = {"hip": Vector3(0, 0.90 + 0.05 * absf(sin(a)), 0), "bend": Vector3(-0.26, 0, 0), "fl": Vector3(-0.12, 0.10 + 0.30 * maxf(0.0, cos(a)), -0.46 * sin(a)), "fr": Vector3(0.12, 0.10 + 0.30 * maxf(0.0, -cos(a)), 0.46 * sin(a)), "hl": Vector3(-0.30, 1.15, 0.36 * sin(a) - 0.1), "hr": Vector3(0.30, 1.15, -0.36 * sin(a) - 0.1)}
		"stok":
			# Hand over hand, the feet around the pole.
			var k := sin(high * 9.0)
			p = {"hip": Vector3(0, 0.95, 0.06), "bend": Vector3(-0.10, 0, 0), "hl": Vector3(-0.05, 1.82 + 0.14 * k, -0.22), "hr": Vector3(0.05, 1.82 - 0.14 * k, -0.22), "fl": Vector3(-0.07, 0.28 + 0.10 * k, -0.24), "fr": Vector3(0.07, 0.28 - 0.10 * k, -0.24), "knee": Vector3(0, 0.6, -0.5), "look": Vector3(0.2, 0, 0)}
			way = way * Basis(Vector3.RIGHT, -angle)
			at = Vector3(0, _at.y, _at.x) - way * Vector3(0, 0.95, 0)
		"lucht": p = {"hip": Vector3(0, 0.92, 0), "bend": Vector3(-0.35, 0, 0), "hl": Vector3(-0.62, 1.60 + 0.2 * sin(t * 22.0), -0.15), "hr": Vector3(0.62, 1.60 - 0.2 * sin(t * 22.0), -0.15), "fl": Vector3(-0.14, 0.22, -0.50), "fr": Vector3(0.14, 0.18, -0.34)}
		"nat", "klaar":
			if dry:
				var up := smoothstep(0.5, 1.0, t) if state == "nat" else 1.0
				at.y = _land(_at.x) + 0.12
				p = {"hip": Vector3(0, lerpf(0.36, 0.93, up), 0), "bend": Vector3(lerpf(-0.6, 0.0, up), 0, 0), "hl": Vector3(-0.45, lerpf(0.4, 1.95, up), -0.2), "hr": Vector3(0.45, lerpf(0.4, 1.95 + 0.06 * sin(t * 9.0), up), -0.2)}
				way = Basis(Vector3.UP, lerpf(PI, PI * 0.5 * _seat, up))
			else:
				who.visible = t > 0.7 or state == "klaar"
				var rise := smoothstep(0.7, 1.05, t) if state == "nat" else 1.0
				at.y = -1.25 - 0.6 * (1.0 - rise) + Map.wave(_flat(at), main.boat.time) + 0.03 * sin(t * 2.6)
				at.z = clampf(at.z, 1.0, wide - 1.0)
				way = Basis(Vector3.UP, PI * 0.5 * -_seat)
				p = {"hl": Vector3(-0.46, 1.17, -0.3), "hr": Vector3(0.36 + 0.12 * sin(t * 9.0), 1.95, -0.1)}
	who.global_transform = _frame * Transform3D(way, at)
	who.pose(p, dt, 16.0)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	# Along the ditch: the planks on one side, the sand on the other.
	var to := Vector3(0, clampf(_at.y * 0.55 + 1.0, 1.7, 4.6), clampf(_at.x * 0.8 + 1.6, -5.0, wide + 1.0))
	if portrait and state in ["sta", "ren"]: to = Vector3(0, 1.9, clampf(_at.x + 2.2, -6.8, 2.0))
	if state in ["nat", "klaar"]: to = Vector3(0, 1.6 if not portrait else 2.2, clampf(_at.x, 0.0, wide + 3.0))
	if _eye == Vector3.ZERO: _eye = to
	_eye = _eye.lerp(to, 1.0 - exp(-5.0 * dt))
	_lens = lerpf(_lens, {"sta": 38.0, "ren": 40.0, "stok": 46.0, "lucht": 42.0}.get(state, 34.0), 1.0 - exp(-3.0 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	# Upright there is little width: closer in on whoever has to run.
	_close = lerpf(_close, 1.0 if portrait and state in ["sta", "ren"] else 0.0, 1.0 - exp(-3.0 * dt))
	cam.fov = _lens * (1.7 - 0.25 * _close if portrait else 1.0)
	cam.position = _frame * Vector3(15.0 * _seat, 2.6, wide * 0.5 + (_eye.z - wide * 0.5) * 0.35)
	if state in ["nat"] and t < 0.35: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05
	cam.look_at(_frame * _eye)
	# Behind you, over the planks; from the pole on back to the side.
	_back = move_toward(_back, 1.0 if state in ["sta", "ren"] else 0.0, dt / 0.7) if state != "sta" or _back > 0.0 or t > 0.1 else 1.0
	if _back <= 0.0: return
	var k := smoothstep(0.0, 1.0, _back)
	var place := Vector3(-0.7, 2.5, -3.9) if Map.place in OTHER else Vector3(1.5, 3.5, -5.2)
	cam.position = cam.position.lerp(_frame * Vector3(place.x * _seat, place.y, _at.x + place.z), k)
	cam.look_at((_frame * _eye).lerp(_frame * Vector3(0, 1.7 + _at.y * 0.5, _at.x + 6.0 * k), maxf(k, minf(_back * 3.0, 1.0))))
	cam.fov = lerpf(cam.fov, 74.0 if portrait else 52.0, smoothstep(0.0, 1.0, _back))


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var view_ := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var long := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if long > view_.x - 40.0: size = int(size * (view_.x - 40.0) / long)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	if state != "klaar": put.call("%s %d van %d" % ["Sprong" if not main.turns.on else main.turns.name_(main.turns.now) + "   sprong", turn, TURNS], top + 26, 24, Look.CREAM, f)
	# Which thumb is next.
	if state in ["sta", "ren", "stok"]:
		for i in 2:
			var next := side != i or state == "sta"
			var at := Vector2(m.x + 92.0 if i == 0 else view_.x - m.x - 92.0, view_.y - (250.0 if tall else 110.0))
			c.draw_circle(at, 62.0 if next else 52.0, Color(Look.INK, 0.45))
			c.draw_circle(at, 54.0 if next else 44.0, Color(Look.ORANGE, 0.95) if next else Color(Look.CREAM, 0.25))
			c.draw_string(f, at + Vector2(-60, 9), tr(["Links", "Rechts"][i]), HORIZONTAL_ALIGNMENT_CENTER, 120, 25, Look.INK if next else Color(Look.CREAM, 0.7))
	match state:
		"sta":
			put.call("Links, rechts, links: rennen!", top + 82, 44, Look.CREAM, f)
			put.call(["In de stok is links, rechts: klimmen. Veeg omhoog om los te laten", "Te langzaam gerend? Dan komt de stok weer terug", "Hoe hoger in de stok, hoe verder je komt"][turn - 1], top + 118, 23, Look.GOLD, small)
		"ren":
			put.call("Rennen!" if run < 6.4 else "Hard zat!", top + 82, 46, Look.CREAM if run < 6.4 else Look.GOLD, f)
			var w := minf(view_.x * 0.5, 420.0)
			var r := Rect2((view_.x - w) * 0.5, top + 104, w, 18)
			c.draw_rect(r.grow(4), Color(Look.INK, 0.6))
			c.draw_rect(Rect2(r.position, Vector2(w * run / FAST, 18)), Look.TEAL if run > 6.0 else Look.ORANGE)
			# As fast as you need to be to come over the top.
			c.draw_rect(Rect2(r.position + Vector2(w * 6.0 / FAST - 2.0, -5), Vector2(4, 28)), Look.CREAM)
		"stok": put.call("Los! Veeg omhoog!" if ripe() else "Klimmen!" if angle < 0.38 else "Nu dan!", top + 82, 46, Look.GOLD if ripe() else Look.CREAM, f)
		"lucht": if what == "": put.call(("%.1f" % maxf(_at.x, 0.0)).replace(".", ","), top + 90, 54, Look.GOLD, f)
		"nat", "klaar":
			var last := state == "klaar"
			put.call("Verste sprong" if last else {"droog": "Droog aan de overkant!", "nat": "In de sloot!", "terug": "De stok kwam terug!", "lang": "Te lang gewacht!"}[what], top + (26 if last else 70), 40, Look.CREAM, f)
			put.call(_long(far if last else metres), top + (92 if last else 128), 60, Look.GOLD, f)
			if last:
				if not main.turns.on: put.call("%d punten. %s" % [best, "Je record!" if best > _record else "Je record is %d" % maxi(_record, best)], top + 126, 24, Look.CREAM, small)
				return
			put.call("%d punten%s" % [points, ", waarvan %d voor droge sokken" % DRY if dry else ""], top + 164, 25, Look.CREAM, small)
			if t > 1.2:
				var says: Array = SAYS[what]
				put.call("\"%s\"" % says[(turn + points) % says.size()], view_.y - (250.0 if tall else 92.0), 26, Look.CREAM, small)
			if t > 1.8: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 36.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
