extends Node3D
## The rope in the tree. Lie still beside it and there is a button. Hold your thumb down and you swing out over the water;
## let go and you fly. In the air holding is rolling up, just as with a cannonball: rolled up you turn quickly.
## Metres count, a somersault counts, and there is a tyre on the water to come down in. Three swings, the best one counts.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Mate = preload("res://scripts/mate.gd")
const Bommetje = preload("res://scripts/bommetje.gd")

## In every village: the foot of the tree on the bank, and which way the water is, in twelfths of a turn.
const SPOTS := {"belt": [Vector2(-39.7, -153.6), 5], "giethoorn": [Vector2(-397.4, 393.7), 1], "kalenberg": [Vector2(134.8, 70.7), 3], "zwartsluis": [Vector2(322.8, 233.3), 9], "beulaker": [Vector2(335.1, 855.4), 9]}
## The knot on the branch: height above the water and metres from the bank; and the length of the rope down to your hands.
const KNOT := Vector2(8.45, 3.75)
const LONG := 6.0
const FROM := -1.05        # where you stand: the angle of the rope behind you
const PUSH := 0.55
const G := 11.0
const BODY := 1.0          # from your hands to the middle of you
const SLOW := 1.3
const QUICK := 6.6
const TURNS := 3
const TIRED := 3           # so many times out over the water, and your arms give up
const NAMES := {"bom": "Bommetje!", "potlood": "Potlood", "duik": "Snoekduik!", "plat": "Platte!", "half": "Half opgerold", "kant": "Op de kant!"}
const SAYS := {
	"bom": ["Die golf kwam tot in de tuin.", "Zo hoort dat.", "Mijn sokken zijn nat. Ik zit binnen."],
	"potlood": ["Netjes. Kaarsrecht.", "Er zit geen vlekje op het water.", "Geen spetter. Zonde."],
	"duik": ["Hé, dat was gewoon mooi!", "Zo deed ik het vroeger ook. Zei ik.", "Waar heb je dat geleerd?"],
	"plat": ["AU. Voor ons allemaal.", "Dat klonk als een pannenkoek.", "Rood staat je goed."],
	"half": ["Een deel van je was een bom.", "Bijna rond."],
	"kant": ["Je moet loslaten bóven het water.", "Dat gras was net gemaaid.", "De boom staat er al honderd jaar. Jij lag er zo."],
}
const SHOUTS := ["WOEHOE!", "LOSLATEN!", "Hoger!", "Tarzan!", "Pas op je hoed!"]

var main: Node
var on := false
## "sta" waiting for your thumb, "zwaai" on the rope, "lucht", "nat", "klaar"
var state := ""
var t := 0.0
var turn := 0
var held := false
## The rope: its angle, zero is straight down and forward is over the water, and how quickly that changes.
var angle := FROM
var speed := 0.0
var spin := 0.0
var points := 0
var best := 0
var metres := 0.0
var flips := 0
var in_ring := false
var what := ""
var ring := 8.5            # metres from the bank
var who: Person
var _spot := Vector2.INF
var _frame := Transform3D()
var _tree: Node3D
var _rope: MeshInstance3D
var _tail: MeshInstance3D
var _tyre: Node3D
var _folk: Array = []
var _at := Vector2.ZERO    # the middle of you: metres from the bank, height
var _v := Vector2.ZERO
var _outs := 0             # how often you were at the far end
var _latched := false
var _ask: Button
var _box: Control
var _tap: Control
var _end: Control
var _spray: CPUParticles3D
var _near := 0.0
var _shot := false
var _eye := Vector3.ZERO
var _record := 0
var _word := ""
var _idle := 0.0


func setup(new_main: Node) -> void:
	main = new_main
	var s: Array = SPOTS.get(Map.place, [])
	if not s.is_empty():
		_spot = s[0]
		var out := Vector2.from_angle(s[1] * TAU / 12.0)
		_frame = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(_spot.x, 0, _spot.y))
		_look_from()
		_plant()
	_ask = Look.button("Aan het touw!", Look.ORANGE, 30, begin)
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


## The tree and its rope; they stand there whether you use them or not.
func _plant() -> void:
	_tree = load("res://models/slingerboom.glb").instantiate()
	add_child(_tree)
	# The trunk on the far side of the rope, or it would stand in front of you.
	var side := Basis(Vector3.UP, PI)
	if _seat.x > 0.0: side = Basis.from_scale(Vector3(-1, 1, 1)) * side
	_tree.transform = _frame * Transform3D(side, Vector3(0, 0.15, 0))
	for m in _tree.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 330.0
		for k in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(k).resource_name == "leaf": m.set_surface_override_material(k, main.world.leaf())
	var hemp := World.material(Color(0.80, 0.68, 0.44))
	_rope = World.add(self, World.cyl(0.032, 1.0), hemp, Vector3.ZERO)
	_tail = World.add(self, World.cyl(0.032, 0.85), hemp, Vector3.ZERO)
	World.add(_tail, World.cyl(0.075, 0.13, 0.055), hemp, Vector3(0, -0.36, 0))
	for m in [_rope, _tail]: m.visibility_range_end = 160.0


## In the frame of the tree: x to the side, height, metres from the bank.
func _hands(a: float) -> Vector2: return Vector2(KNOT.y + LONG * sin(a), KNOT.x - LONG * cos(a))


func _hang(a: float) -> void:
	if not _rope: return
	var top := Vector3(0, KNOT.x, KNOT.y)
	var h := _hands(a)
	var low := Vector3(0, h.y, h.x)
	var turn_ := Basis(Vector3.RIGHT, -a)
	_rope.transform = _frame * Transform3D(turn_.scaled_local(Vector3(1, LONG, 1)), (top + low) * 0.5)
	_tail.transform = _frame * Transform3D(turn_, low + turn_ * Vector3(0, -0.40, 0))


func offer(dt: float) -> void:
	if on: return
	var b = main.boat
	var near: bool = _spot != Vector2.INF and main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and not main.day.on and main.astray.is_empty() and absf(b.speed) < 7.5 and b.pos.distance_to(_spot) < 21.0
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6 and not main.bom._ask.visible
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(310, 78)
		_ask.position = Vector2((view_.x - 310.0) * 0.5, view_.y - (330.0 if main.hud.tall else 214.0))


## Beside the tree, on the water: where the boat lies while you are up there.
func berth() -> Array:
	var out := _frame.basis * Vector3(0, 0, 1)
	var way := Vector2(out.x, out.z)
	# Of the places around it the one with the most water about it.
	var best_ := [_spot + way * 7.0, way.orthogonal()]
	var most := -99.0
	for along: float in [7.0, -7.0, 10.0, -10.0, 4.0, -4.0]:
		for off: float in [6.0, 8.0, 10.0]:
			var p := _spot + way * off + way.orthogonal() * along
			var deep := 9.0
			for k in 8: deep = minf(deep, -Map.water_distance(p + Vector2.from_angle(k * TAU / 8.0) * 2.5))
			if minf(deep, 2.0) > most + 0.3:
				most = minf(deep, 2.0)
				best_ = [p, way.orthogonal() * signf(along)]
	return best_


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
	_shot = false
	_record = int(main.prizes.counts.get("slinger", 0))
	if not who:
		who = Person.new()
		add_child(who)
	var mine: Array = Dress.parts(true)
	var ink: Dictionary = mine[1].duplicate()
	if Dress.me.kleren[0] != "hawaii": ink[1] = ink[0]
	who.wear("jij_nat", ink, mine[2], mine[0].filter(func(p): return p not in ["vest", "blok"]), mine[3])
	who.visible = true
	if main.turns.on: Mate.dress(who, main.turns.who[main.turns.now], true)
	if not _spray:
		_spray = main.splash.duplicate()
		_spray.amount = 200
		_spray.lifetime = 1.5
		_spray.emission_box_extents = Vector3(0.5, 0.1, 0.5)
		_spray.spread = 17.0
		_spray.gravity = Vector3(0, -G, 0)
		add_child(_spray)
	if not _tyre:
		_tyre = Node3D.new()
		add_child(_tyre)
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.72
		hoop.outer_radius = 1.22
		hoop.rings = 26
		hoop.ring_segments = 10
		World.add(_tyre, hoop, World.material(Color(0.98, 0.62, 0.10), 0.15), Vector3(0, 0.12, 0))
	_tyre.visible = true
	# Two friends on the bank, who know better.
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	for i in 2:
		var p := Person.new()
		add_child(p)
		Mate.dress(p, five[i])
		var at := _frame * Vector3((1.9 + i * 1.0) * -signf(_seat.x), 0.0, -0.9 - 0.5 * i)
		at.y = maxf(Map.ground(Vector2(at.x, at.z)), 0.2)
		p.global_transform = Transform3D(_frame.basis * Basis(Vector3.UP, PI - 0.5), at)
		_folk.append(p)
	visible = true
	_eye = Vector3.ZERO
	_wide = 30.0
	_next()


## A place for the camera out over the water, on the side where there is most of it.
var _seat := Vector2(12.6, 14.6)
var _wide := 30.0
func _look_from() -> void:
	var most := -1.0
	for s: float in [1.0, -1.0]:
		for q in [Vector2(12.6, 14.6), Vector2(10.0, 17.0), Vector2(13.0, 10.0), Vector2(8.0, 19.0), Vector2(7.0, 16.0)]:
			var at := _frame * Vector3(q.x * s, 0, q.y)
			var deep := minf(-Map.water_distance(Vector2(at.x, at.z)), 3.0)
			# Nothing that stands on the bank in between either.
			for k in [0.3, 0.6]:
				var p := _frame * Vector3(q.x * s * (1.0 - k), 0, lerpf(q.y, 8.0, k))
				deep = minf(deep, -Map.water_distance(Vector2(p.x, p.z)))
			if deep > most + 0.4:
				most = deep
				_seat = Vector2(q.x * s, q.y)


func leave() -> void:
	if not on: return
	on = false
	_box.visible = false
	for c in _end.get_children(): c.queue_free()
	for p in _folk: p.queue_free()
	_folk.clear()
	who.visible = false
	_tyre.visible = false
	main.hud.play_ui.visible = true
	main.started = true
	main.boat_node.visible = true
	_near = -4.0
	_clear_water(false)
	if main.turns.on:
		if state == "klaar": main.still_over(best)
		return
	if main.game == "story":
		if state == "klaar": main.story.swung(best)
		return
	if best > 0:
		main.prizes.add("slingers")
		main._on_event("Aan het touw: %d" % best, best * 5)
		main.boat.flow = 1.0


## Nobody sails through the place where you come down.
func _clear_water(yes: bool) -> void:
	var at := _frame * Vector3(0, 0, 8.0)
	for b in main.life.traffic.boats:
		if b.node and is_instance_valid(b.node) and b.pos.distance_squared_to(Vector2(at.x, at.z)) < 260.0: b.node.visible = not yes


func _next() -> void:
	for c in _end.get_children(): c.queue_free()
	state = "sta"
	t = 0.0
	turn += 1
	held = false
	angle = FROM
	speed = 0.0
	spin = 0.0
	what = ""
	_outs = 0
	_latched = false
	in_ring = false
	flips = 0
	ring = snappedf([10.8, 12.4, 14.0][clampi(turn - 1, 0, 2)] + randf_range(-0.5, 0.5), 0.1)
	_at = _middle()


func _middle() -> Vector2: return _hands(angle) + Vector2(sin(angle), -cos(angle)) * BODY


func press() -> void:
	match state:
		"sta":
			if t > 0.25:
				state = "zwaai"
				t = 0.0
				speed = PUSH
				held = true
				main.sound.one("whoosh", 0.7, 0.5)
		"zwaai":
			# Somebody who only taps: the second tap lets go.
			if _latched: _let_go()
		"lucht": held = true
		"nat":
			if t > 1.6: _on()


func release() -> void:
	held = false
	if state != "zwaai" or _latched: return
	if t < 0.35: _latched = true
	else: _let_go()


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e.pressed: press()
		else: release()


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or e.physical_keycode != KEY_SPACE: return
	if e.pressed: press()
	else: release()


func _let_go() -> void:
	_at = _middle()
	_v = Vector2(cos(angle), sin(angle)) * speed * (LONG + BODY)
	spin = angle
	state = "lucht"
	t = 0.0
	held = false
	_word = "Perfect losgelaten!" if angle > 0.48 and angle < 0.84 and speed > 0.25 else "Net te vroeg" if angle <= 0.48 and speed > 0.0 else "Op het hoogste punt" if angle > 0.5 else "Op de terugweg!"
	main.sound.one("whoosh", 1.15, 0.7)


func step(dt: float) -> void:
	if not on: return
	t += dt
	match state:
		"zwaai":
			var was := speed
			speed += (-G / LONG * sin(angle) - 0.05 * speed) * dt
			angle += speed * dt
			_at = _middle()
			if was > 0.0 and speed <= 0.0:
				_outs += 1
				if _outs >= TIRED:
					_let_go()
					_word = "Je armen zijn op!"
				elif _outs == 1: main.life.shout.call_out("LOSLATEN!", _frame * Vector3(2.2, 2.4, -0.9))
		"lucht":
			_v.y -= G * dt
			_at += _v * dt
			spin += (QUICK if held else SLOW) * dt
			if not _shot and turn >= 2 and _v.y < 0.6: _photo()
			# Over the grass it ends sooner.
			if _at.y <= (0.25 if _at.x > 0.4 else 0.75) and _v.y < 0.0: _down()


func _down() -> void:
	var off := wrapf(spin, -PI, PI)
	flips = int(floorf((spin + 0.9) / TAU))
	metres = snappedf(maxf(_at.x, 0.0), 0.1)
	in_ring = absf(_at.x - ring) < 1.05 and _at.x > 0.4
	if _at.x <= 0.4: what = "kant"
	elif held: what = "bom" if absf(off) < 1.0 else "half"
	else: what = "potlood" if absf(off) < 0.6 else "duik" if absf(off) > PI - 0.75 else "plat"
	points = 0
	if what != "kant": points = maxi(roundi(metres * 10.0) + 25 * flips + (30 if in_ring else 0) + {"bom": 15, "potlood": 10, "duik": 25, "plat": -20, "half": 0}[what], 1)
	best = maxi(best, points)
	state = "nat"
	t = 0.0
	held = false
	if not main.turns.on: main.prizes.most("slinger", points)
	if what == "kant":
		main.sound.one("thud", 1.0, 0.9)
		return
	var high: float = {"bom": 3.6, "half": 2.2, "plat": 2.6, "potlood": 0.9, "duik": 1.0}[what]
	var at := _frame * Vector3(0, 0.1, _at.x)
	var up := sqrt(2.0 * G * high)
	_spray.position = at
	_spray.initial_velocity_min = up * 0.45
	_spray.initial_velocity_max = up * 1.12
	_spray.scale_amount_max = 0.9 + 0.16 * high
	_spray.restart()
	_spray.emitting = true
	main.ring.position = Vector3(at.x, 0.22, at.z)
	main.ring.scale = Vector3.ONE * (1.8 + 0.8 * high)
	main.ring.set_meta("age", 0.0)
	main.sound.one("splash", 1.35 - 0.10 * high, 1.0)
	if what == "plat": main.sound.one("thud", 1.3, 0.9)
	if in_ring:
		main.sound.one("finish", 1.2, 0.5)
		main.prizes.add("slinger_band")
	if points > 120: main.life.shout.call_out(SHOUTS[randi() % 5], _frame * Vector3(2.4, 2.5, -1.0))


func _photo() -> void:
	_shot = true
	var at := _frame * Vector3(0, _at.y, _at.x)
	main.hud.album.take(_frame * Vector3(-5.2, 1.6, _at.x + 4.2), at + _frame.basis * Vector3(0.6, 0.3, -1.6), 46.0, ["Het touw zit er nog. Jij niet.", "Tarzan van de Wieden.", "Loslaten was het idee."].pick_random())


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
		_next()], ["Weer varen", Look.TEAL, leave]]:
		var b := Look.button(d[0], d[1], 28, d[2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view_.x - w) * 0.5 + (0.0 if d[0] == "Nog eens" else w * 0.5 + 8.0), y)
		_end.add_child(b)


## Every picture; the rope moves a little in the wind when nobody is on it.
func update(dt: float) -> void:
	if not _rope: return
	_idle += dt
	var me := Vector2(main.boat.pos)
	if not on:
		if me.distance_squared_to(_spot) < 26000.0: _hang(0.05 * sin(_idle * 1.3) + 0.03 * sin(_idle * 0.7))
		return
	_tap.queue_redraw()
	_clear_water(true)
	if state in ["sta", "zwaai"]: _hang(angle)
	else:
		# Let go: it swings back on its own and dies out.
		speed += (-G / LONG * sin(angle) - 0.35 * speed) * dt
		angle += speed * dt
		_hang(angle)
	var tyre := _frame * Vector3(0, 0, ring)
	_tyre.position = Vector3(tyre.x, Map.wave(Vector2(tyre.x, tyre.z), main.boat.time), tyre.z)
	_tyre.rotation = Vector3(0.04 * sin(_idle * 2.0), _idle * 0.1, 0.04 * cos(_idle * 1.7))
	for i in _folk.size():
		var glad: bool = state == "nat" and points > 90 or state == "lucht"
		_folk[i].pose({"hl": Vector3(-0.38, 1.85 + 0.10 * sin(_idle * 9.0 + i), -0.1), "hr": Vector3(0.38, 1.85 - 0.10 * sin(_idle * 9.0 + i), -0.1), "look": Vector3(0.25, 0, 0)} if glad else {"hl": Vector3(-0.30, 0.98, -0.12), "hr": Vector3(0.30, 1.0, -0.12), "look": Vector3(0.20 if state == "sta" else 0.1, 0.2 * sin(_idle + i), 0)}, dt)
	var p := {}
	var turn_ := Basis(Vector3.UP, PI)
	var at := Vector3(0, _at.y, _at.x)
	who.visible = true
	match state:
		"sta", "zwaai":
			var stand := 1.0 - smoothstep(0.0, 0.3, t) if state == "zwaai" else 1.0
			# Hanging: straight in line with the rope, legs a little ahead on the way out.
			var legs := clampf(speed * 0.35, -0.3, 0.5)
			p = {"hip": Vector3(0, 0.93, 0.02), "bend": Vector3(-0.05 - 0.1 * stand, 0, 0), "hl": Vector3(-0.07, 1.98, -0.16), "hr": Vector3(0.07, 2.10, -0.16), "fl": Vector3(-0.09, 0.12 + 0.25 * maxf(legs, 0.0), -0.75 * legs), "fr": Vector3(0.10, 0.05 + 0.3 * maxf(legs, 0.0), -0.95 * legs - 0.06), "look": Vector3(0.15, 0, 0)}
			if stand > 0.0: p.merge({"fl": Vector3(-0.12, 0.02, 0.10), "fr": Vector3(0.12, 0.02, -0.12)}, true)
			var lean := lerpf(angle, -0.10, stand)
			turn_ = turn_ * Basis(Vector3.RIGHT, lean)
			var grip := _hands(angle)
			at = Vector3(0, grip.y, grip.x) - turn_ * Vector3(0, 2.04, -0.16)
		"lucht":
			if held: p = Bommetje.ROLLED
			elif t > 0.45 and absf(wrapf(spin, -PI, PI)) > 1.9: p = {"hip": Vector3(0, 0.95, 0), "hl": Vector3(-0.10, 2.05, -0.02), "hr": Vector3(0.10, 2.05, -0.02), "fl": Vector3(-0.06, 0.0, 0.08), "fr": Vector3(0.06, 0.0, 0.08)}
			else: p = {"hip": Vector3(0, 0.95, 0), "hl": Vector3(-0.60, 1.55, -0.05), "hr": Vector3(0.60, 1.55, -0.05), "fl": Vector3(-0.12, 0.04, -0.15), "fr": Vector3(0.12, 0.02, 0.10)}
			turn_ = turn_ * Basis(Vector3.RIGHT, spin)
			at -= turn_ * Vector3(0, 0.95, 0)
		"nat", "klaar":
			if what == "kant":
				# On your back in the grass, arms wide.
				var ground := _frame * at
				turn_ = turn_ * Basis(Vector3.RIGHT, 1.45)
				at = Vector3(0, maxf(Map.ground(Vector2(ground.x, ground.z)), 0.2) + 0.20, minf(_at.x, -0.5) - 0.9)
				p = {"hl": Vector3(-0.75, 1.40, 0.0), "hr": Vector3(0.75, 1.40 + 0.1 * sin(t * 5.0), 0.0), "fl": Vector3(-0.28, 0.02, 0.0), "fr": Vector3(0.28, 0.02, 0.0)}
			else:
				who.visible = t > 0.75 or state == "klaar"
				var rise := smoothstep(0.75, 1.1, t) if state == "nat" else 1.0
				var wet := _frame * at
				at.y = -1.25 - 0.6 * (1.0 - rise) + Map.wave(Vector2(wet.x, wet.z), main.boat.time) + 0.03 * sin(t * 2.6)
				turn_ = Basis(Vector3.UP, 2.4)
				p = {"hl": Vector3(-0.46, 1.17, -0.3), "hr": Vector3(0.36 + 0.12 * sin(t * 9.0), 1.95, -0.1) if what != "plat" else Vector3(0.10, 1.25, -0.25)}
	who.global_transform = _frame * Transform3D(turn_, at)
	who.pose(p, dt, 16.0)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	# From the side, over the water: the tree on the left, the tyre on the right.
	var to := Vector3(0, clampf(_at.y * 0.62 + 1.3, 1.6, 5.2), clampf(_at.x * 0.66 + 1.7, 0.4, 11.5))
	if state in ["nat", "klaar"]: to = Vector3(0, 1.5 if not portrait else 2.2, clampf(_at.x, 0.0, 16.0) * 0.86 + 0.4)
	if _eye == Vector3.ZERO: _eye = to
	_eye = _eye.lerp(to, 1.0 - exp(-5.0 * dt))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	# Close by while you stand there, wider as you fly.
	_wide = lerpf(_wide, {"sta": 27.0, "zwaai": 34.0}.get(state, 43.0), 1.0 - exp(-3.0 * dt))
	cam.fov = _wide * (1.62 if portrait else 1.0)
	cam.position = _frame * Vector3(_seat.x * (1.06 if portrait else 1.0), 2.4, _seat.y + (1.6 if portrait else 0.0))
	if state in ["nat", "klaar"] and t < 0.35: cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05
	cam.look_at(_frame * _eye)


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var view_ := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (8.0 if not tall else 60.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > view_.x - 40.0: size = int(size * (view_.x - 40.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, 12, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, view_.x, size, colour)
	if state != "klaar": put.call("%s %d van %d" % ["Zwaai" if not main.turns.on else main.turns.name_(main.turns.now) + "   zwaai", turn, TURNS], top + 26, 24, Look.CREAM, f)
	match state:
		"sta":
			put.call("Houd vast om te zwaaien", top + 82, 46, Look.CREAM, f)
			put.call(["Laat los boven het water, als je omhoog gaat", "In de lucht vasthouden is oprollen: zo haal je een salto", "In de band landen is 30 punten extra"][turn - 1], top + 118, 23, Look.GOLD, small)
		"zwaai":
			var now := angle > 0.48 and angle < 0.84 and speed > 0.25
			put.call(("Tik om los te laten!" if _latched else "Laat los!") if angle > 0.1 and speed > 0.0 else "Vasthouden...", top + 82, 46, Look.GOLD if now else Look.CREAM, f)
		"lucht":
			put.call(_word, top + 82, 40, Look.CREAM, f)
			put.call("Vasthouden: oprollen" if not held else "Los: strekken", top + 118, 23, Look.GOLD, small)
		"nat", "klaar":
			var last := state == "klaar"
			put.call("Beste zwaai" if last else NAMES[what], top + (26 if last else 70), 40, Look.CREAM, f)
			put.call("%d punten" % (best if last else points), top + (92 if last else 128), 60, Look.GOLD, f)
			if last:
				if not main.turns.on: put.call("Je record!" if best > _record else "Record: %d punten" % maxi(_record, best), top + 126, 24, Look.CREAM, small)
				return
			var parts := ["%.1f meter ver" % metres]
			if flips > 0: parts.append("salto" if flips == 1 else "%d salto's" % flips)
			if in_ring: parts.append("in de band!")
			if what != "kant": put.call("   ".join(parts).replace(".", ","), top + 164, 25, Look.CREAM, small)
			if t > 1.2:
				var says: Array = SAYS[what]
				put.call("\"%s\"" % says[(turn + points) % says.size()], view_.y - (250.0 if tall else 92.0), 26, Look.CREAM, small)
			if t > 1.8: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 36.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)
