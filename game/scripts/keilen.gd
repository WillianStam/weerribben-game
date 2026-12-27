extends Node3D
## Skipping stones. Lie still on open water and there is a button. You and a friend stand up in the boat, and in turn you
## throw a flat stone: swipe over the water, the faster the further. Then it is all rhythm: tap every time the stone
## touches the water and it keeps its speed. Three stones each, most bounces with one stone wins it.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const Dress = preload("res://scripts/dress.gd")
const Mate = preload("res://scripts/mate.gd")

const TURNS := 3
const G := 9.8
## Off the water it goes up and down quicker, so every hop is high enough to see.
const HOP := 20.0
const START := 14.0        # m/s of a good swipe
const SLOW := 4.2          # slower than this and it sinks
## What is left of the speed after a bounce: tapped right on time, nearly, or not.
const KEEP := [0.955, 0.92, 0.80]
const PERFECT := 0.065
const NEARLY := 0.14
const ROOM := 42.0         # metres of open water you need
const HIT := ["Hé! Wie gooit daar?", "Mijn lak!", "Aardige worp. Verkeerde kant."]
const SAYS := {
	"veel": ["Die steen is nog onderweg.", "Heb je dit thuis geoefend?", "Oké. Die was goed."],
	"goed": ["Netjes!", "Lekker plat.", "Bijna net zo goed als ik."],
	"slecht": ["Plons.", "Dat was een baksteen.", "Die telt als vissen voeren.", "Mijn oma keilt verder."],
}

var main: Node
var on := false
## "gooi" your turn, "vlucht" the stone is on its way, "zonk" it sank, "klaar"
var state := ""
var t := 0.0
var turn := 0
var mine := true
var hops := 0
var best := [0, 0]         # yours and your friend's
var pal := 0
var way := Vector2(0, -1)
var stone := Vector3.ZERO
var speed := 0.0
var word := ""
## Seconds until the stone touches the water, and since it last did.
var left := 0.0
var since := 9.0
## What the last bounce was: 0 on time, 1 nearly, 2 not; -1 for a stone of your friend.
var how := 2
## Boats that sail by can be hit; off for tests.
var crowded := true
var _full := 0.5
var _vy := 0.0
var _go := Vector2.ZERO
var _tapped := false
## Tapped for the last bounce already, so no second chance.
var _used := false
var _early := 9.0         # how early the tap for the next bounce was
var _skill := 0.85
var _from := Vector2.INF
var _when := 0
var _reach := 0.0
var _record := 0.0
var _swing := 9.0
var _say := ""
var _you: Person
var _friend: Person
var _rock: MeshInstance3D
var _rings: Array = []
var _next_ring := 0
var _spray: CPUParticles3D
var _ask: Button
var _box: Control
var _tap: Control
var _end: Control
var _near := 0.0
var _look := 0.0
var _open := Vector2.ZERO
var _eye := Vector3.ZERO
var _cam := Vector3.ZERO


func setup(new_main: Node) -> void:
	main = new_main
	_ask = Look.button("Steentje keilen", Look.TEAL, 30, func(): begin(_open))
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


## The way with the most open water, as near to straight ahead as it goes; zero when there is nowhere.
static func room(at: Vector2, ahead: Vector2) -> Vector2:
	if Map.water_distance(at) > -2.0: return Vector2.ZERO
	for k in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
		var d := ahead.rotated(k * PI / 6.0)
		var free := true
		for m in range(4, int(ROOM) + 24, 4):
			# Near the end a stone may come down in the reeds.
			if Map.water_distance(at + d * m) > (-2.5 if m < ROOM else 0.0):
				free = false
				break
		if free: return d
	return Vector2.ZERO


func may() -> bool:
	return main.started and main.game == "vrij" and main.mode == "boat" and main.countdown <= 0.0 and not main.pursuit.on and not main.duty.aboard and not main.day.on and main.astray.is_empty() \
		and absf(main.boat.speed) < 1.5 and not main.boat.airborne and not main.vissen.on() and not main.bom.on and not main.bom._ask.visible and not main.vlot._ask.visible and main.world.now not in ["winter", "kerst", "storm"]


func offer(dt: float) -> void:
	if on: return
	var near := may()
	if near:
		_look -= dt
		if _look <= 0.0:
			_look = 0.5
			_open = room(main.boat.pos, main.boat.dir(main.boat.vel_yaw))
		near = _open != Vector2.ZERO
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 1.2
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(290, 78)
		_ask.position = Vector2((view_.x - 290.0) * 0.5, view_.y - (330.0 if main.hud.tall else 214.0))


func begin(to: Vector2) -> void:
	if on or to == Vector2.ZERO: return
	on = true
	way = to
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.hud.play_ui.visible = false
	main.boat.speed = 0.0
	_box.visible = true
	visible = true
	turn = 0
	best = [0, 0]
	_record = main.prizes.counts.get("keil", 0.0)
	if not _you: _build()
	var me: Array = Dress.parts(false)
	_you.wear("jij", me[1], me[2], me[0], me[3])
	pal = main.story.job.pal if main.game == "story" else main.day.group[0] if main.day.on else randi() % Mate.FRIENDS.size()
	if main.turns.on:
		# With the phone going round everybody throws their own three, and the next one watches.
		var them: Array = main.turns.who
		Mate.dress(_you, them[main.turns.now], true)
		pal = them[(main.turns.now + 1) % them.size()]
	Mate.dress(_friend, pal, true)
	_eye = Vector3.ZERO
	mine = true
	_next()


func _build() -> void:
	_you = Person.new()
	add_child(_you)
	_friend = Person.new()
	add_child(_friend)
	_rock = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.11
	ball.radial_segments = 14
	ball.rings = 6
	_rock.mesh = ball
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.30, 0.31, 0.35)
	grey.roughness = 0.6
	_rock.material_override = grey
	add_child(_rock)
	for i in 12:
		var r: MeshInstance3D = main.ring.duplicate()
		r.material_override = main.ring.material_override.duplicate()
		r.visible = false
		r.set_meta("age", 1.0)
		add_child(r)
		_rings.append(r)
	_spray = main.splash.duplicate()
	_spray.amount = 34
	_spray.lifetime = 0.7
	_spray.emission_box_extents = Vector3(0.12, 0.05, 0.12)
	_spray.gravity = Vector3(0, -G, 0)
	add_child(_spray)


## Back to sailing.
func leave() -> void:
	if not on: return
	on = false
	visible = false
	_box.visible = false
	for c in _end.get_children(): c.queue_free()
	main.hud.play_ui.visible = true
	main.started = true
	main.crew.visible = true
	for w in main.life.guests._who: w.visible = true
	_near = -6.0
	if main.turns.on:
		if state == "klaar": main.still_over(best[0])
		return
	if best[0] > 0:
		main._on_event("Keilen: %d keer" % best[0], best[0] * 50)
		main.prizes.add("keilen")
	if main.game == "story" and state == "klaar": main.story.skipped(best[0], best[1])
	if main.day.on and state == "klaar": main.day.skipped(best[0], best[1])


func friend() -> String: return Mate.FRIENDS[pal].name


## The next stone: first yours, then the one of your friend.
func _next() -> void:
	for c in _end.get_children(): c.queue_free()
	if mine: turn += 1
	state = "gooi"
	t = 0.0
	hops = 0
	how = 2
	word = ""
	_say = ""
	_swing = 9.0
	_from = Vector2.INF
	_eye = Vector3.ZERO       # a cut back to the boat
	_place_stone()


## Where you both stand, and the stone in the hand of whoever is up.
func _stand(yours: bool) -> Vector3:
	var side := way.orthogonal() * (0.45 if yours else -0.45)
	return Vector3(main.boat.pos.x + side.x, main.boat_node.position.y + 0.30, main.boat.pos.y + side.y)


func _place_stone() -> void:
	stone = _stand(mine) + Vector3(way.x * 0.7, 0.85, way.y * 0.7)


## power: 0 to 1. aside: how far off straight ahead, in radians.
func throw(power: float, aside := 0.0) -> void:
	if state != "gooi": return
	state = "vlucht"
	t = 0.0
	_swing = 0.0
	_go = way.rotated(clampf(aside, -0.30, 0.30))
	speed = lerpf(8.0, START, clampf(power, 0.0, 1.0))
	_place_stone()
	_vy = 0.4
	# How long it falls to the water.
	left = (_vy + sqrt(_vy * _vy + 2.0 * G * (stone.y - 0.05))) / G
	_full = left
	_reach = 0.0
	_tapped = false
	_early = 9.0
	since = 9.0
	main.sound.one("whoosh", 1.5, 0.6)


## A tap in the air. Only the first one for every bounce counts, so drumming on the glass does not help.
func press() -> void:
	match state:
		"vlucht":
			if not mine or _tapped: return
			if since < NEARLY and how == 2 and hops > 0 and not _used and left > since:
				# Just after the bounce is just as good as just before it.
				_used = true
				_mark(since, true)
				return
			_tapped = true
			_early = left
		"zonk":
			if t > 0.8: _on()


## off: how many seconds next to it. late: the stone has already bounced, so it gets its speed back.
func _mark(off: float, late := false) -> void:
	how = 0 if off <= PERFECT else 1 if off <= NEARLY else 2
	if late: speed = speed / KEEP[2] * KEEP[how]
	word = ["Raak!", "Bijna", ""][how]


func _bounce() -> void:
	hops += 1
	since = 0.0
	var at := Vector2(stone.x, stone.z)
	stone.y = 0.05
	_ring(at, 0.5 + speed * 0.04)
	_spray.position = stone
	_spray.initial_velocity_min = 1.0
	_spray.initial_velocity_max = 1.2 + speed * 0.12
	_spray.restart()
	_spray.emitting = true
	main.sound.one("plop", 0.9 + 0.045 * minf(hops, 16.0), 0.9)
	if mine:
		_used = _tapped
		_mark(_early if _tapped else 9.0)
		# It gets harder: water wins in the end.
		speed *= KEEP[how] - 0.0016 * hops
	else:
		how = -1
		speed *= _skill + randf_range(-0.04, 0.04)
	_tapped = false
	_early = 9.0
	for b in main.life.traffic.boats if crowded else []:
		if b.pos.distance_squared_to(at) < 7.0:
			main.sound.one("thud", 1.6, 0.8)
			speed = 0.0
			word = "Tok!"
			how = 2
			_sink()
			_say = HIT.pick_random()
			return
	if Map.water_distance(at) > -0.4:
		speed = 0.0
		word = "In het riet"
	if speed < SLOW:
		_sink()
		return
	# Every hop is shorter than the one before.
	left = 0.16 + 0.024 * speed
	_full = left
	_vy = 0.5 * HOP * left


func _sink() -> void:
	state = "zonk"
	t = 0.0
	_rock.visible = false
	var i := 0 if mine else 1
	best[i] = maxi(best[i], hops)
	if mine and not main.turns.on: main.prizes.most("keil", hops)
	main.sound.one("splash", 1.9, 0.5)
	_say = SAYS["veel" if hops >= 12 else "goed" if hops >= 7 else "slecht"].pick_random() if mine else ["Kijk en leer.", "Zo doe je dat."].pick_random() if hops >= 9 else "Die gleed uit mijn hand." if hops < 6 else "Jij weer."


func _ring(at: Vector2, size: float) -> void:
	var r: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _rings.size()
	r.position = Vector3(at.x, 0.12 + Map.wave(at, main.boat.time) * 0.8, at.y)
	r.scale = Vector3.ONE * size
	r.set_meta("age", 0.0)


func _on() -> void:
	if (not mine or main.turns.on) and turn >= TURNS:
		_finish()
		return
	if not main.turns.on: mine = not mine
	_next()


func _finish() -> void:
	state = "klaar"
	t = 0.0
	_eye = Vector3.ZERO
	if best[0] > best[1] and not main.turns.on: main.prizes.add("keil_winst")
	var view_: Vector2 = main.hud.play_ui.size
	var w := minf(view_.x - 60.0, 560.0)
	var y := view_.y * (0.60 if main.hud.tall else 0.70)
	# In the story it counts at once, and a day goes on as well.
	if main.game == "story" or main.day.on or main.turns.on:
		var on_ := Look.button("Verder", Look.ORANGE, 28, leave)
		on_.size = Vector2(w * 0.5, 80)
		on_.position = Vector2((view_.x - w * 0.5) * 0.5, y)
		_end.add_child(on_)
		return
	for d in [["Nog eens", Look.ORANGE, func():
		turn = 0
		_record = maxf(_record, best[0])
		best = [0, 0]
		mine = true
		_next()], ["Weer varen", Look.TEAL, leave]]:
		var b := Look.button(d[0], d[1], 28, d[2])
		b.size = Vector2(w * 0.5 - 8.0, 80)
		b.position = Vector2((view_.x - w) * 0.5 + (0.0 if d[0] == "Nog eens" else w * 0.5 + 8.0), y)
		_end.add_child(b)


func _touch(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
	# A finger also arrives as a mouse: count it once.
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if e.pressed:
		_from = e.position
		_when = Time.get_ticks_msec()
		press()
	elif state == "gooi" and mine and _from != Vector2.INF:
		swipe(e.position - _from, (Time.get_ticks_msec() - _when) / 1000.0)
		_from = Vector2.INF


## A swipe up the glass is a throw; a slow or a short one is only a careful one. Down or a tap is nothing.
func swipe(path: Vector2, took: float) -> void:
	var tall: float = maxf(_tap.size.y, 300.0)
	if path.y > -0.06 * tall: return
	throw(clampf(path.length() / tall / maxf(took, 0.04) / 2.6, 0.15, 1.0), atan2(path.x, -path.y) * 0.5)


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or not e.pressed or e.physical_keycode != KEY_SPACE: return
	if state == "gooi" and mine: throw(0.9)
	else: press()


func step(dt: float) -> void:
	if not on: return
	t += dt
	_swing += dt
	since += dt
	match state:
		"gooi":
			if not mine and t > 0.9:
				# In the story your friend gets milder every time you lose.
				_skill = randf_range(0.82, 0.915) - (0.02 * main.story.mild() if main.game == "story" else 0.0)
				throw(randf_range(0.7, 1.0), randf_range(-0.1, 0.1))
		"vlucht":
			_vy -= (HOP if hops > 0 else G) * dt
			stone += Vector3(_go.x * speed, _vy, _go.y * speed) * dt
			_reach += speed * dt
			left -= dt
			if left <= 0.0: _bounce()
		"zonk":
			# The stone of your friend does not wait for a tap.
			if not mine and t > 2.4: _on()


func update(dt: float) -> void:
	for r in _rings:
		var age := minf(r.get_meta("age") + dt / 1.6, 1.0)
		r.set_meta("age", age)
		r.visible = age < 1.0
		r.material_override.set_shader_parameter("age", age)
	if not on: return
	_tap.queue_redraw()
	main.crew.visible = false
	main.beam.visible = false
	# Friends in the boat: whoever sits where you two are standing, or right in front of the camera, ducks for a moment.
	for w in main.life.guests._who:
		var at: Vector2 = Vector2(w.global_position.x, w.global_position.z) - main.boat.pos
		w.visible = at.dot(way) > 0.65
	_rock.visible = state in ["gooi", "vlucht"]
	_rock.global_position = stone
	_rock.rotation.y += 24.0 * dt
	for who in [_you, _friend]:
		var yours: bool = who == _you
		var up: bool = yours == mine
		var p := {"hip": Vector3(0, 0.92 + 0.01 * sin(t * 2.2), 0), "hl": Vector3(-0.30, 0.95, -0.12), "hr": Vector3(0.30, 0.95, -0.12)}
		var turned := 0.0
		if up and state == "gooi":
			# Low and sideways, the stone behind you.
			p = {"hip": Vector3(0, 0.80, 0.06), "bend": Vector3(-0.25, 0, 0), "hl": Vector3(-0.42, 1.05, -0.30), "hr": Vector3(0.55, 0.85, 0.34)}
			turned = -0.7
		elif up and _swing < 0.7:
			var k := smoothstep(0.0, 0.16, _swing)
			p = {"hip": Vector3(0, 0.82, -0.05), "bend": Vector3(-0.35, 0, 0), "hl": Vector3(-0.40, 1.0, 0.15), "hr": Vector3(0.55, 0.85, 0.34).lerp(Vector3(-0.20, 1.05, -0.55), k)}
			turned = lerpf(-0.7, 0.5, k)
		elif state == "zonk" and up and hops >= 9 or state == "klaar" and (best[0] >= best[1]) == yours:
			p.hl = Vector3(-0.40, 1.85 + 0.08 * sin(t * 9.0), -0.1)
			p.hr = Vector3(0.40, 1.85 - 0.08 * sin(t * 9.0), -0.1)
		who.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y) + turned), _stand(yours))
		who.pose(p, dt, 22.0 if _swing < 0.3 else 9.0)
	if state == "gooi": stone = (_you if mine else _friend).global_transform * Vector3(0.56, 0.86, 0.30)


func view(cam: Camera3D, portrait: bool, dt: float) -> void:
	var ahead := Vector3(way.x, 0, way.y)
	var side := Vector3(-way.y, 0, way.x)
	var here := Vector3(main.boat.pos.x, 0, main.boat.pos.y)
	var from := here - ahead * (5.4 if portrait else 4.4) + side * 0.6 + Vector3(0, 2.9, 0)
	var to := here + ahead * 9.0 + Vector3(0, 0.9 if portrait else 0.6, 0)
	if state in ["vlucht", "zonk"] and _reach > 1.0:
		# Low behind the stone, over the water.
		var going := Vector3(_go.x, 0, _go.y)
		var flat := Vector3(stone.x, 0, stone.z)
		from = flat - going * (5.0 if portrait else 4.2) + Vector3(0, 1.9, 0)
		to = flat + going * 5.0 + Vector3(0, 0.3, 0)
	if state == "klaar":
		# Turned round: the two of you, and who won.
		from = here + ahead * (6.4 if portrait else 4.6) + side * 1.2 + Vector3(0, 1.9, 0)
		to = here + Vector3(0, 0.6 if portrait else 1.35, 0)
	if _eye == Vector3.ZERO:
		_eye = to
		_cam = from
	var k := 1.0 - exp(-(7.0 if state == "vlucht" else 3.0) * dt)
	_eye = _eye.lerp(to, k)
	_cam = _cam.lerp(from, k)
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 60.0 if portrait else 48.0
	cam.position = _cam
	cam.look_at(_eye)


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
	var name_: String = Mate.FRIENDS[pal].name
	if state == "klaar" and main.turns.on:
		put.call(main.turns.name_(main.turns.now), top + 30, 46, Look.CREAM, f)
		put.call("%d keer" % best[0], top + 100, 64, Look.GOLD, f)
		return
	if state == "klaar":
		put.call("Gewonnen!" if best[0] > best[1] else "Gelijk!" if best[0] == best[1] else name_ + " wint", top + 30, 46, Look.CREAM, f)
		put.call("%d - %d" % best, top + 100, 64, Look.GOLD, f)
		put.call("Je record!" if best[0] > _record else "Record: %d keer" % int(maxf(_record, best[0])), top + 136, 24, Look.CREAM, small)
		return
	put.call("%s   steen %d van %d   beste %d" % [main.turns.name_(main.turns.now), turn, TURNS, best[0]] if main.turns.on else "Steen %d van %d    Jij %d   %s %d" % [turn, TURNS, best[0], name_, best[1]], top + 26, 24, Look.CREAM, f)
	match state:
		"gooi":
			put.call("Veeg over het water" if mine else name_ + " gooit", top + 82, 46, Look.CREAM, f)
			if mine:
				put.call(["Snel vegen is ver gooien", "Tik telkens als de steen het water raakt", "Eén tik per keer. Te vroeg is ook mis"][turn - 1], top + 118, 23, Look.GOLD, small)
				# A finger that shows it.
				var k := fmod(t, 1.6) / 1.6
				var y := view_.y * lerpf(0.86, 0.62, smoothstep(0.1, 0.6, k))
				var see := smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.6, 0.85, k))
				c.draw_line(Vector2(view_.x * 0.5, view_.y * 0.86), Vector2(view_.x * 0.5, y), Color(Look.CREAM, 0.5 * see), 10.0, true)
				c.draw_circle(Vector2(view_.x * 0.5, y), 24.0, Color(Look.CREAM, 0.9 * see), true, -1.0, true)
		"vlucht", "zonk":
			var pop := maxf(0.0, 1.0 - since / 0.18)
			put.call(str(hops) if hops > 0 or state == "zonk" else "", top + 112, int(76 + 22 * pop), Look.GOLD, f)
			if word != "": put.call(word, top + 152, 28, Look.CREAM if how != 0 else Color(0.55, 0.95, 0.55), f)
			if state == "vlucht" and mine: _target(c)
			if state == "zonk" and t > 0.35: put.call("\"%s\"" % _say, view_.y - (260.0 if tall else 90.0), 28, Look.CREAM, small)
			if state == "zonk" and mine and t > 0.8: put.call("Tik om verder te gaan", view_.y - (150.0 if tall else 26.0), 21, Color(Look.CREAM, 0.6 + 0.4 * sin(t * 4.0)), small)


## Where it comes down: a ring that closes, and when it is shut you tap.
func _target(c: Control) -> void:
	var cam: Camera3D = main.cam
	var at := stone + Vector3(_go.x, 0, _go.y) * speed * left
	at.y = 0.08
	if cam.is_position_behind(at): return
	var s := cam.unproject_position(at) * c.size / Vector2(c.get_viewport_rect().size)
	var k := clampf(left / maxf(_full, 0.01), 0.0, 1.0)
	var near := left < NEARLY
	var paint := Color(0.55, 0.95, 0.55) if near else Look.CREAM
	c.draw_arc(s, 30.0, 0, TAU, 32, Color(paint, 0.9), 5.0, true)
	c.draw_arc(s, 30.0 + 70.0 * k, 0, TAU, 40, Color(paint, 0.75 * (1.0 - 0.5 * k)), 4.0, true)
	if _tapped: c.draw_circle(s, 12.0, Color(Look.ORANGE, 0.9), true, -1.0, true)
