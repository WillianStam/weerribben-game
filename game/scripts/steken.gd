extends Node3D
## Tilting on the water: two punts come at each other, on each a plank with somebody on it, and a long pole with a buoy at the
## end. Drag to keep your buoy on their belly until it hits; then stay on your feet by pressing the other side of the glass.
## Five of the village wait for you, each better than the one before. Three dry pairs of trousers.

const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")
const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Chase = preload("res://scripts/chase.gd")
const Mate = preload("res://scripts/mate.gd")
const Feest = preload("res://scripts/feest.gd")
const Dress = preload("res://scripts/dress.gd")

## who (scene.gd CAST), name, how much your buoy sways, how hard they hit, how well they stand, what they say before and after
const FOES := [
	["gijs", "Gijs", 0.24, 0.35, 0.32, "Ik heb dit op vakantie geleerd. Van een folder.", "Stond niet in de folder!"],
	["siem", "Siem Fuik", 0.40, 0.55, 0.45, "Ik sta al veertig jaar in een boot. Zelden droog.", "Mijn pet! Red mijn pet!"],
	["riet", "Riet", 0.55, 0.75, 0.55, "Kom maar, jongen. Ik heb schoon ondergoed bij me.", "Nou. Dat was opfrissend."],
	["geert", "Ome Geert", 0.70, 0.95, 0.66, "Neef. Dit is geen spelletje. Dit is familie.", "Dat was de golfslag! De GOLFSLAG!"],
	["wouter", "Brigadier Wouter", 0.85, 1.15, 0.78, "Ik sta hier niet als agent. Maar ik onthoud wel alles.", "Dit komt in het proces-verbaal!"],
]
const LIVES := 3
const APART := 2.3         # metres from one keel to the other
const REACH := 2.5         # so far in front of you the poles meet
const COME := 3.9          # seconds from the start until then
const FAST := 5.2
const BELLY := 1.22
const WOBBLE := 2.5        # seconds on one leg
const OVER := 0.62         # further than this and you go
const LONG := 3.35
const HITS := ["Mis!", "Schampschot", "Raak!", "Vol op de buik!"]
const G := 9.8

var main: Node
var on := false
## "praat", "aan", "klap", "wankel", "plons", "klaar"
var state := ""
var t := 0.0
var round_ := 0
var lives := LIVES
var won := 0
var points := 0
var aim := Vector2.ZERO      # how far your buoy is from their belly, metres
var tilt := 0.0
var fell := ""               # "jij", "zij"
var quality := 0.0
var hold := 0.0
var pass_ := 0
var _sway := 0.0
var _lean := 0.0
var _drag := Vector2.ZERO
var _finger := -1
var _side := 0
var _push := 0.0
var _word := ""
var _new := false
var _spot := Vector2.ZERO
var _way := Vector2(0, -1)
var _boats: Array = []       # yours, theirs
var _who: Array = []         # the two on the planks
var _poles: Array = []
var _foe_t := 0.0
var _box: Control
var _tap: Control
var _end: Control
var _spray: CPUParticles3D
var _eye := Vector3.ZERO
var _slow := 1.0
var _wind := 0.0
var _shot := false
var _ask: Button
var _near := 0.0


func setup(new_main: Node) -> void:
	main = new_main
	visible = false
	_ask = Look.button("Steekspel!", Look.TEAL, 26, func(): begin())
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


static func record() -> int: return int(Book.open().get_value("race", "steken", 0))


## Beside the big raft there is always somebody with a pole.
func offer(dt: float) -> void:
	if on: return
	_near = _near + dt if main.bom._ask.visible and main.bom._here.is_empty() and main.boat.pos.distance_to(Feest.MID) < 26.0 else 0.0
	_ask.visible = _near > 0.1
	if _ask.visible:
		_ask.size = Vector2(210, 62)
		_ask.position = main.bom._ask.position + Vector2(50.0, -74.0)


func begin() -> void:
	if on or Map.place != "belt": return
	on = true
	visible = true
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	main.boat_node.visible = false
	_box.visible = true
	_spot = Feest.MID + Vector2(-4.0, 17.0)
	_way = Vector2(1, 0)
	main.boat.place(_spot + Vector2(0, 9.0), _way, 0.0)
	main.world.arrive(main.boat.pos)
	if _boats.is_empty(): _build()
	_dress_you()
	round_ = 0
	lives = LIVES
	won = 0
	points = 0
	_shot = false
	_eye = Vector3.ZERO
	_clear(true)
	_meet()


func _build() -> void:
	var wood := World.material(Color(0.62, 0.44, 0.24))
	var red := World.material(Color(0.86, 0.16, 0.10), 0.1)
	var blue := World.material(Color(0.10, 0.34, 0.66), 0.1)
	var pale := World.material(Color(0.78, 0.62, 0.38))
	for i in 2:
		var a := Chase.new()
		add_child(a)
		var c: Array = main.scene.CAST["neef" if i == 0 else "schipper"]
		a.build("punter", c[1], c[2] if i == 0 else {1: Color(0.44, 0.36, 0.26), 2: Color(0.22, 0.28, 0.36)})
		a._wake.material_override = main.world._shader(World.WAKE)
		# The plank they stand on, well above the sides, with a strip of colour.
		World.add(a.body, World.box(1.05, 0.07, 1.25), wood, Vector3(0, 0.98, -1.35))
		World.add(a.body, World.box(1.09, 0.10, 0.06), red if i == 0 else blue, Vector3(0, 0.98, -1.98))
		World.add(a.body, World.box(1.09, 0.10, 0.06), red if i == 0 else blue, Vector3(0, 0.98, -0.72))
		for x: float in [-0.40, 0.40]: World.add(a.body, World.box(0.08, 0.62, 0.95), wood, Vector3(x, 0.66, -1.35))
		_boats.append(a)
		var p := Person.new()
		a.body.add_child(p)
		_who.append(p)
		var pole := Node3D.new()
		a.body.add_child(pole)
		World.add(pole, World.cyl(0.026, LONG), pale, Vector3(0, 0, -LONG * 0.5 + 0.35), Vector3(PI * 0.5, 0, 0))
		var ball := SphereMesh.new()
		ball.radius = 0.19
		ball.height = 0.40
		ball.radial_segments = 14
		ball.rings = 8
		World.add(pole, ball, red if i == 0 else blue, Vector3(0, 0, -LONG + 0.32))
		World.add(pole, World.cyl(0.195, 0.07), World.material(Color(0.95, 0.94, 0.90), 0.1), Vector3(0, 0, -LONG + 0.32), Vector3(PI * 0.5, 0, 0))
		_poles.append(pole)
	_spray = main.splash.duplicate()
	_spray.amount = 160
	_spray.lifetime = 1.3
	_spray.emission_box_extents = Vector3(0.5, 0.1, 0.5)
	_spray.spread = 20.0
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 7.6
	_spray.gravity = Vector3(0, -G, 0)
	add_child(_spray)


func _dress_you() -> void:
	var mine: Array = Dress.parts(true)
	var ink: Dictionary = mine[1].duplicate()
	if Dress.me.kleren[0] != "hawaii": ink[1] = ink[0]
	_who[0].wear("jij_nat", ink, mine[2], mine[0].filter(func(p): return p not in ["vest", "blok"]), mine[3])
	if main.turns.on: Mate.dress(_who[0], main.turns.who[main.turns.now], true)


## Nobody sails through the lane, and the dinghies at the raft keep still.
func _clear(yes: bool) -> void:
	for b in main.life.traffic.boats:
		if b.node and is_instance_valid(b.node) and b.pos.distance_squared_to(_spot) < 2400.0: b.node.visible = not yes


func leave() -> void:
	if not on: return
	on = false
	visible = false
	_box.visible = false
	for c in _end.get_children(): c.queue_free()
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	_near = -4.0
	_clear(false)
	if main.turns.on:
		if state == "klaar": main.still_over(points)
		return
	if main.game == "story":
		if state == "klaar": main.story.jousted(won)
		return
	if points > 0:
		main._on_event("Steekspel: %d" % points, points * 3)
		main.boat.flow = 1.0


func foe() -> Array: return FOES[mini(round_, FOES.size() - 1)]


## The next one climbs on the plank.
func _meet() -> void:
	for c in _end.get_children(): c.queue_free()
	var c: Array = main.scene.CAST[foe()[0]]
	_who[1].wear(c[1], c[2])
	hold = foe()[4]
	pass_ = 0
	state = "praat"
	t = 0.0
	_word = ""
	_from_far()


func _from_far() -> void:
	tilt = 0.0
	_lean = 0.0
	fell = ""
	_side = 0
	_finger = -1
	_slow = 1.0
	_foe_t = 0.0
	# Never on the belly by itself: up and to a side, or down and to a side.
	aim = Vector2.from_angle([0.6, 2.5, -0.5, -2.6][randi() % 4] + randf_range(-0.2, 0.2)) * randf_range(1.0, 1.2)
	_drag = aim
	_wind = randf() * 9.0
	quality = 0.0
	_lay(-(COME + 0.3) * FAST)


## z: how far you are before the middle, both at the same time.
func _lay(z: float) -> void:
	var side := _way.orthogonal()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var a = _boats[i]
		var lane := side * APART * 0.5 * s
		# The plank is a bit ahead of the middle of the boat: that is what meets.
		a.pos = _spot + lane + _way * s * (z - REACH * 0.5 - 1.35)
		var d := _way * s
		a.yaw = atan2(-d.x, -d.y)
		a.update(0.016, main.boat.time, Vector3(_spot.x, 2.0, _spot.y), 260.0)


func start() -> void:
	if state != "praat" or t < 0.4: return
	state = "aan"
	t = 0.0
	_lay(-COME * FAST)
	main.sound.one("hoorn", 1.7, 0.35)


## How well it hits: right on the belly is 1, half a metre off is nothing.
static func worth(off: Vector2) -> float: return clampf(1.12 - off.length() / 0.52, 0.0, 1.0)


func _hit() -> void:
	quality = worth(aim)
	var k := 0 if quality <= 0.0 else 1 if quality < 0.40 else 2 if quality < 0.80 else 3
	_word = HITS[k]
	pass_ += 1
	main.sound.one("thud" if k > 0 else "whoosh", 1.2 - 0.12 * k, 0.5 + 0.17 * k)
	if k > 1: main.sound.one("krat", 0.8, 0.5)
	points += roundi(quality * 20.0)
	_slow = 0.22
	state = "klap"
	t = 0.0
	# Whoever hits well takes the sting out of theirs.
	_push = foe()[3] * randf_range(0.85, 1.10) * (1.0 - 0.45 * quality)
	tilt = 0.10 * (1.0 if randf() < 0.65 else -1.0)
	_lean = signf(tilt) * (0.30 + 0.75 * _push)
	hold -= quality * 0.52
	if quality * 0.62 + randf_range(0.0, 0.10) >= hold + quality * 0.52 or hold <= 0.0: fell = "zij"
	main.cheer = 1.6


func step(dt: float) -> void:
	if not on or main.away: return
	dt = minf(dt, 0.05)
	_slow = move_toward(_slow, 1.0, dt * (0.35 if state == "klap" else 2.5))
	t += dt
	_wind += dt
	if state == "praat":
		_glide(dt * 0.12)
		return
	if state == "aan":
		_glide(dt)
		# The wind, the waves, and the way he steers.
		var s: float = foe()[2] * smoothstep(0.0, 1.2, t)
		_drag += Vector2(sin(_wind * 1.7) + 0.6 * sin(_wind * 2.9 + 1.0), cos(_wind * 1.3) + 0.6 * sin(_wind * 3.3)) * s * 1.35 * dt
		_drag = _drag.limit_length(1.5)
		aim = aim.lerp(_drag, 1.0 - exp(-16.0 * dt))
		if t >= COME: _hit()
		return
	if state == "klap":
		_glide(dt * _slow)
		if fell == "zij": _foe_t += dt * _slow
		if t > 0.55:
			state = "wankel"
			t = 0.0
		return
	if state == "wankel":
		_glide(dt * 0.42)
		if fell == "zij": _foe_t += dt
		# Upside down on your feet: it wants to go over, and you push the other way.
		_lean += (3.4 * tilt + 5.6 * _side + 0.9 * _push * sin(_wind * 3.1)) * dt
		_lean *= exp(-0.9 * dt)
		tilt += _lean * dt
		if absf(tilt) > OVER:
			if fell == "": fell = "jij"
			_splash(0)
			_end_round("jij")
		elif t > WOBBLE: _end_round("")
		return
	if state == "plons":
		_glide(dt * 0.10)
		_foe_t += dt
		if t > 2.6: _on()


func _glide(dt: float) -> void:
	for i in 2:
		var a = _boats[i]
		a.speed = FAST * 1.5
		a.pos += _way * (1.0 if i == 0 else -1.0) * FAST * dt


## Which side somebody goes over: he away from you, you the way you were leaning.
func _out(i: int) -> float: return -1.0 if i == 1 or tilt < 0.0 else 1.0


func _splash(i: int) -> void:
	var b: Vector3 = _boats[i].body.to_global(Vector3(_out(i) * 1.75, 0, -1.35))
	_spray.position = Vector3(b.x, 0.15, b.z)
	_spray.restart()
	_spray.emitting = true
	main.ring.position = _spray.position + Vector3(0, 0.08, 0)
	main.ring.scale = Vector3.ONE * 3.0
	main.ring.set_meta("age", 0.0)
	main.sound.one("splash", 0.9, 1.0)


## who went over last: "jij", or nobody any more.
func _end_round(me: String) -> void:
	var they := fell == "zij"
	state = "plons"
	t = 0.0
	_side = 0
	if me == "jij":
		lives -= 1
		_word = "Allebei nat!" if they else "Plons!"
	elif they: _word = "Die ligt!"
	else: _word = "Nog een keer!"
	if they:
		won += 1
		points += 50 + (25 if pass_ == 1 else 0) + (15 if me == "" else 0)
		if not main.turns.on: main.prizes.add("steken")
		main.cheer = 3.0
		main.life.shout.call_out(["WHOEHOE!", "Hahaha!", "Jaaaa!"][randi() % 3], Vector3(Feest.MID.x, 2.4, Feest.MID.y))
	fell = me if me != "" else fell
	if they: fell = "zij" if me == "" else "allebei"


func _on() -> void:
	if fell in ["zij", "allebei"]:
		round_ += 1
		if round_ >= FOES.size() or lives <= 0: _finish()
		else: _meet()
	elif lives <= 0: _finish()
	else:
		# The same one again; what you did to him so far counts.
		_word = ""
		state = "praat"
		t = 0.0
		_from_far()


func stars() -> int: return 3 if won >= 5 else 2 if won >= 4 else 1 if won >= 2 else 0


func _finish() -> void:
	state = "klaar"
	t = 0.0
	points += lives * 30 if won >= FOES.size() else 0
	_new = points > record() and not main.turns.on
	if _new:
		Book.open().set_value("race", "steken", points)
		Book.keep()
	if not main.turns.on:
		if won >= FOES.size(): main.prizes.add("steken_af")
		if won >= FOES.size() and lives == LIVES: main.prizes.add("steken_droog")
		main.prizes.save()
	main.sound.one("finish" if won > 1 else "boe", 1.0, 0.7)
	var view_: Vector2 = main.hud.menus.view
	var w := minf(view_.x - 60.0, 560.0)
	var y := view_.y * (0.62 if main.hud.tall else 0.72)
	var todo := [["Verder", Look.ORANGE, leave]] if main.turns.on or main.game == "story" else [["Nog eens", Look.ORANGE, func():
		round_ = 0
		lives = LIVES
		won = 0
		points = 0
		_meet()], ["Klaar", Look.TEAL, leave]]
	for i in todo.size():
		var b := Look.button(todo[i][0], todo[i][1], 28, todo[i][2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view_.x - w) * 0.5 + (w * 0.25 if todo.size() == 1 else i * (w * 0.5 + 8.0)), y)
		_end.add_child(b)


func update(dt: float) -> void:
	if not on: return
	_tap.queue_redraw()
	var clock: float = main.boat.time
	for i in 2: _boats[i].update(dt, clock, Vector3(_spot.x, 2.0, _spot.y), 260.0)
	for i in 2: _stand(i, dt)


## How they stand there: knees bent, the pole under the arm, pointing at the other one. Or not any more.
func _stand(i: int, dt: float) -> void:
	var p: Person = _who[i]
	var pole: Node3D = _poles[i]
	var deck := Vector3(0, 1.015, -1.35)
	var down := i == 0 and fell in ["jij", "allebei"] and state in ["plons", "klaar"] or i == 1 and fell in ["zij", "allebei"]
	var s := t if i == 0 else _foe_t
	pole.visible = true
	if down:
		# Over the side: arms wide, turning, and then a head above the water.
		var out := _out(i)
		var u := s / 0.75
		pole.position = deck + Vector3(out * 1.2, -0.9, -0.6)
		pole.rotation = Vector3(0.05, 0.6, 0.1)
		pole.visible = s > 0.4
		if u < 1.0:
			p.position = deck + Vector3(out * (0.25 + 1.35 * u), 0.55 * u - 2.2 * u * u, 0.5 * u if i == 1 else -0.3 * u)
			p.rotation = Vector3(-0.5 * u if i == 0 else 0.7 * u, 0, -out * (0.6 + 1.5 * u))
			p.pose({"hl": Vector3(-0.65, 1.62, -0.1), "hr": Vector3(0.65, 1.62, -0.1), "fl": Vector3(-0.30, 0.12, -0.2), "fr": Vector3(0.30, 0.02, 0.2)}, dt, 16.0)
		else:
			if i == 1 and not p.get_meta("wet", false): _splash(1)
			var up := smoothstep(1.0, 1.7, u)
			p.position = deck + Vector3(out * 1.75, -2.35 - 0.5 * (1.0 - up) + 0.03 * sin(main.boat.time * 2.6), 0.4 if i == 1 else -0.2)
			p.rotation = Vector3(0, PI * 0.5, 0)
			p.visible = up > 0.05
			p.pose({"hl": Vector3(-0.46, 1.17, -0.3), "hr": Vector3(0.36 + 0.12 * sin(main.boat.time * 9.0), 1.9, -0.1), "look": Vector3(0.2, 0, 0)}, dt, 12.0)
		p.set_meta("wet", u >= 1.0)
		return
	p.visible = true
	p.set_meta("wet", false)
	var off := aim if i == 0 else Vector2(0.12 * sin(_wind * 1.9), 0.12 * cos(_wind * 1.5))
	var grip := deck + Vector3(0.24, 0.98, 0.18)
	var goal := deck + Vector3(APART + off.x * (1.0 if i == 0 else -1.0), BELLY + off.y, -REACH)
	# Resting on the shoulder until it starts; straight up when it is over.
	var ready := 1.0 if state in ["aan", "klap"] else smoothstep(0.0, 1.2, t) * 0.8 if state == "praat" else maxf(0.0, 1.0 - t * 2.0)
	var way := (goal - grip).normalized().slerp(Vector3(0.10, 0.96, -0.25).normalized(), 1.0 - ready).normalized()
	var roll := tilt if i == 0 else 0.0
	if i == 1 and state in ["klap", "wankel"] and pass_ > 0: roll = -0.40 * quality * exp(-t * 0.9) * cos(t * 7.0)
	var lean := Basis(Vector3.BACK, -roll)
	var hand := func(k: float) -> Vector3: return deck + lean * (grip + way * k - deck)
	pole.transform = Transform3D(Basis.looking_at(lean * way, Vector3.UP), hand.call(0.0))
	p.position = deck
	p.rotation = Vector3(0, 0, -roll)
	var glad: bool = state in ["plons", "klaar"] and (fell == "zij" if i == 0 else fell == "jij")
	var want := {"hip": Vector3(0.02, 0.84, 0.02), "bend": Vector3(-0.16, -0.25, 0), "look": Vector3(0.05, -0.30, 0), "knee": Vector3(0, 0, -1),
		"fl": Vector3(-0.16, 0.0, -0.26), "fr": Vector3(0.20, 0.0, 0.24),
		"hr": grip + way * 0.02 - deck, "hl": grip + way * 0.52 - deck}
	if glad:
		want.hl = Vector3(-0.34, 1.78 + 0.08 * sin(t * 10.0), -0.1)
		want.bend = Vector3(0.05, 0, 0)
	elif i == 0 and state == "wankel":
		# One arm out as a balancing pole.
		want.hl = Vector3(-0.72, 1.32 + 0.5 * tilt, -0.05)
		want.hip = Vector3(0.02 - 0.12 * tilt, 0.82, 0.02)
		if absf(tilt) > 0.28: want["fl" if tilt > 0.0 else "fr"] = Vector3(-0.36 if tilt > 0.0 else 0.40, 0.26, 0.0)
	p.pose(want, dt, 14.0)


func view(cam: Camera3D, tall: bool, dt: float) -> void:
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	var me: Vector3 = _boats[0].body.position
	var they: Vector3 = _boats[1].body.position
	var ahead := Vector3(_way.x, 0, _way.y)
	var side := Vector3(_way.orthogonal().x, 0, _way.orthogonal().y)
	var from := me + ahead * (-2.6 if not tall else -3.6) - side * (0.75 if not tall else 0.6) + Vector3(0, 3.1 if not tall else 3.7, 0)
	var to := me + ahead * 6.0 - side * 1.0 + Vector3(0, 1.7, 0)
	var wide := 50.0
	if state == "praat":
		# First a look at who is coming.
		from = they - ahead * 4.6 + side * 1.1 + Vector3(0, 2.3, 0)
		to = they + ahead * 1.35 + Vector3(0, 1.95, 0)
		wide = 40.0
	elif state in ["klap", "wankel", "plons", "klaar"]:
		# Right behind you, so that left is left; and after that a look at whoever is swimming.
		from = me - ahead * 3.6 + side * 0.9 + Vector3(0, 3.3, 0)
		to = me + ahead * 1.9 - side * 1.15 + Vector3(0, 1.7, 0)
		wide = 52.0
		if state in ["plons", "klaar"] and fell == "zij":
			from = they - ahead * 4.6 - side * 4.9 + Vector3(0, 2.5, 0)
			to = they - ahead * 1.0 - side * 1.1 + Vector3(0, 0.9, 0)
	if _eye == Vector3.ZERO or state == "praat" and t < 0.05 or state == "aan" and t < 0.05:
		cam.position = from
		_eye = to
	var quick := 1.0 - exp(-(4.5 if state != "aan" else 14.0) * dt)
	cam.position = cam.position.lerp(from, quick)
	_eye = _eye.lerp(to, quick)
	cam.fov = lerpf(cam.fov, wide * (1.5 if tall else 1.0), quick)
	if state == "klap" and t < 0.25: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05 * quality
	cam.look_at(_eye)


# ---------------------------------------------------------------- fingers

func press(side: int) -> void:
	match state:
		"praat": start()
		"wankel": _side = side
		"plons": if t > 1.1: t = 9.0


## Dragging moves your buoy, wherever the finger is.
func drag(by: Vector2) -> void:
	if state == "aan": _drag += Vector2(by.x, -by.y) / (150.0 if not main.hud.tall else 135.0)


func _touch(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: press(-1 if e.position.x < _tap.size.x * 0.5 else 1)
		else: _side = 0
	elif e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: drag(e.relative)


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo(): return
	var s := -1 if e.physical_keycode in [KEY_LEFT, KEY_A] else 1 if e.physical_keycode in [KEY_RIGHT, KEY_D] else 0
	if e.pressed:
		if e.physical_keycode == KEY_SPACE or s != 0: press(s)
	else: _side = 0


## Where something is on the glass.
func _glass(p: Vector3) -> Vector2: return main.cam.unproject_position(p) * _tap.size / Vector2(_tap.get_viewport_rect().size)


func belly() -> Vector3: return _boats[1].body.to_global(Vector3(0, 1.015 + BELLY, -1.35))


func _paint() -> void:
	if not on: return
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var v := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (60.0 if tall else 8.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 40.0: size = int(size * (v.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	if state == "klaar":
		put.call("Kampioen van het steekspel!" if won >= FOES.size() else "%d van de %d in het water" % [won, FOES.size()], top + 34, 38, Look.CREAM, f)
		for k in 3: Look.star(c, Vector2(v.x * 0.5 + (k - 1) * 76.0, top + 92), 30, k < stars())
		put.call("%d punten%s" % [points, ". Je beste tot nu toe!" if _new else ""], top + 162, 27, Look.GOLD, f)
		if not main.turns.on and not _new: put.call("Je beste: %d" % record(), top + 192, 21, Look.CREAM, small)
		return
	# Dry trousers on the line.
	for k in LIVES: _trousers(c, Vector2(v.x - m.x - 36.0 - 46.0 * k, top + 28), k < lives)
	if main.turns.on: put.call(main.turns.name_(main.turns.now), top + 24, 22, Look.CREAM, f)
	match state:
		"praat":
			put.call("%d. %s" % [round_ + 1, foe()[1]], top + 62, 42, Look.CREAM, f)
			put.call("\"%s\"" % foe()[5] if pass_ == 0 else "\"Ik sta nog!\"", top + 98, 24, Look.CREAM, small)
			var low := v.y - m.y - (150.0 if tall else 58.0)
			if round_ == 0: put.call("Sleep de bal op de buik en hou hem daar tot het klapt", low - 32.0, 23, Look.GOLD, small)
			put.call("Tik om te varen", low, 28, Color(Look.CREAM, 0.7 + 0.3 * sin(t * 4.0)), f)
		"aan":
			var at := _glass(belly())
			var near := _glass(belly() + Vector3(0, 0.5, 0)).distance_to(at)
			var r := maxf(near * 0.62, 26.0)
			# What your finger moves is always as big on the glass; far away it only looks bigger.
			var dot := at + Vector2(aim.x, -aim.y) * maxf(near * 2.0, 100.0)
			var good := worth(aim)
			c.draw_arc(at, r, 0, TAU, 44, Color(Look.INK, 0.5), 10.0, true)
			c.draw_arc(at, r, 0, TAU, 44, Look.GOLD if good > 0.8 else Look.CREAM, 6.0, true)
			c.draw_line(at, dot, Color(Look.CREAM, 0.35), 3.0, true)
			c.draw_circle(dot, 17.0, Color(Look.INK, 0.6), true, -1.0, true)
			c.draw_circle(dot, 14.0, Color(0.92, 0.20, 0.12).lerp(Look.GOLD, good), true, -1.0, true)
			c.draw_circle(dot + Vector2(-4, -5), 4.0, Color(1, 1, 1, 0.6), true, -1.0, true)
			# How long still.
			c.draw_arc(at, r + 13.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - clampf(t / COME, 0.0, 1.0)), 44, Look.ORANGE, 5.0, true)
			if t < 1.8 and round_ == 0: put.call("Sleep!", v.y - m.y - (150.0 if tall else 50.0), 30, Look.CREAM, f)
		"klap", "wankel", "plons":
			put.call(_word, top + 66, 46, Look.GOLD if quality > 0.4 or fell == "zij" else Look.CREAM, f)
			if state == "plons" and fell in ["zij", "allebei"]: put.call("\"%s\"" % foe()[6], top + 102, 24, Look.CREAM, small)
	if state in ["klap", "wankel"]:
		# The needle: in the middle you stand, at the ends you swim.
		var mid := Vector2(v.x * 0.5, v.y - m.y - (210.0 if tall else 86.0))
		var half := minf(v.x * 0.34, 250.0)
		c.draw_rect(Rect2(mid.x - half - 5, mid.y - 17, half * 2 + 10, 34), Color(Look.INK, 0.75))
		c.draw_rect(Rect2(mid.x - half, mid.y - 12, half * 2, 24), Color(0.75, 0.20, 0.14))
		c.draw_rect(Rect2(mid.x - half * 0.72, mid.y - 12, half * 1.44, 24), Look.ORANGE)
		c.draw_rect(Rect2(mid.x - half * 0.38, mid.y - 12, half * 0.76, 24), Color(0.36, 0.68, 0.32))
		var x := mid.x + half * clampf(tilt / OVER, -1.0, 1.0)
		c.draw_circle(Vector2(x, mid.y), 21.0, Look.INK, true, -1.0, true)
		c.draw_circle(Vector2(x, mid.y), 16.0, Look.CREAM, true, -1.0, true)
		if state == "wankel":
			# Which side to press.
			for s: int in [-1, 1]:
				var need := absf(tilt) > 0.06 and signf(tilt) != s
				var p := Vector2(mid.x + s * (half + 52.0), mid.y)
				if tall: p = Vector2(mid.x + s * half * 0.62, mid.y + 78.0)
				c.draw_circle(p, 34.0, Color(Look.ORANGE if need else Look.INK, 0.95 if need else 0.45), true, -1.0, true)
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 15, 0), p + Vector2(-s * 9, -14), p + Vector2(-s * 9, 14)]), Look.CREAM)
			if round_ == 0: put.call("Hou je staande: druk op de andere kant", mid.y - 34.0, 23, Look.CREAM, small)


func _trousers(c: Control, at: Vector2, dry: bool) -> void:
	var ink := Look.ORANGE if dry else Color(Look.INK, 0.55)
	var leg := PackedVector2Array([Vector2(-15, -14), Vector2(15, -14), Vector2(18, 15), Vector2(4, 15), Vector2(0, -1), Vector2(-4, 15), Vector2(-18, 15)])
	var big := PackedVector2Array()
	for q in leg: big.append(at + q * 1.22 + Vector2(0, 0))
	c.draw_colored_polygon(big, Color(Look.INK, 0.8 if dry else 0.3))
	for k in leg.size(): leg[k] += at
	c.draw_colored_polygon(leg, ink)
	if dry: c.draw_rect(Rect2(at.x - 15, at.y - 14, 30, 5), Look.CREAM)
