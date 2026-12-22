extends Node3D
## Game loop: touch input, score, race, camera. The dials and menus live in hud.gd.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const World = preload("res://scripts/world.gd")
const Hud = preload("res://scripts/hud.gd")
const SAVE := "user://best.cfg"
const TRACK := "belt_schutsloot_v3_"
const RUN_TIME := 90.0
const TAP_TIME := 0.22
const TAP_MOVE := 28.0
const SWIPE := 55.0
const COMBO_TIME := 2.5
const HELP := {
	"boat": "Sleep om te sturen, tik om te springen\nSwipe na een schans voor een trick\nTwee duimen vasthouden om te remmen\n\nVaar strak en vloeiend: dat geeft flow en snelheid",
	"board": "Sleep om naar links of rechts te zwaaien\nTik op de golf of schans voor een hogere sprong\nSwipe in de lucht voor een trick\n\nLand netjes: dan trekt je maat harder",
}

## The player: a boat.gd or a rider.gd, which look the same from here.
var boat = null
var mode := "boat"
var kind := "boat"
var tow_node: Node3D
var rope: MeshInstance3D
var menu_turn := 0.6
var menu_open := false
var world: Node3D
var hud: CanvasLayer
var boat_node: Node3D
var body: Node3D
var spray: CPUParticles3D
var splash: CPUParticles3D
var fluff: CPUParticles3D
var trail: Array[Vector4] = []
var cam: Camera3D
var arrow: Node3D
var touches := {}
var started := false

var score := 0
var pending := 0
var combo := 0
var combo_left := 0.0
var racing := false
var countdown := 0.0
var next_gate := 0
var race_time := 0.0
var best := 0.0
var route_at := 0


func _ready() -> void:
	world = World.new()
	add_child(world)
	world.build()
	_build_boat()
	cam = Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	hud = Hud.new()
	add_child(hud)
	hud.build()
	hud.play.connect(play)
	hud.paused.connect(func(_on): _pause())
	hud.choose.connect(_choose)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		mode = cfg.get_value("last", "mode", mode)
		kind = cfg.get_value("last", "kind", kind)
	if not Boat.TYPES.has(kind) or not HELP.has(mode):
		mode = "boat"
		kind = "boat"
	_set_player()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_main_menu()


## Builds the chosen player and puts the right models in place.
func _set_player() -> void:
	boat = Rider.new() if mode == "board" else Boat.new()
	boat.type = Boat.TYPES[kind]
	boat.event.connect(_on_event)
	boat.crashed.connect(_on_crash)
	boat.landed.connect(func(power): if power > 0.3: splash.restart())
	for holder in [body, tow_node]:
		for c in holder.get_children():
			if c.has_meta("model"):
				holder.remove_child(c)
				c.queue_free()
	_model(body, "rider" if mode == "board" else kind, 0.02 if mode == "board" else 0.1)
	if mode == "board":
		_model(tow_node, kind, 0.1)
	tow_node.visible = mode == "board"
	rope.visible = mode == "board"
	hud.s_line = "LEKKER BEZIG" if mode == "board" else "LEKKERE LIJN"
	var small := mode == "board"
	spray.position = Vector3(0, 0.05, 0.5) if small else Vector3(0, 0.1, boat.type.tow.z)
	spray.emission_box_extents = Vector3(0.15, 0.03, 0.4) if small else Vector3(0.5, 0.05, 0.2)
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	best = cfg.get_value("race", _key(), 0.0)


func _model(holder: Node3D, file: String, height: float) -> void:
	var m: Node3D = load("res://models/%s.glb" % file).instantiate()
	m.position.y = height
	m.set_meta("model", true)
	holder.add_child(m)


func _key() -> String:
	return TRACK + mode + "_" + kind


func _choose(new_mode: String, new_kind: String) -> void:
	mode = new_mode
	kind = new_kind
	_set_player()
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("last", "mode", mode)
	cfg.set_value("last", "kind", kind)
	cfg.save(SAVE)
	_main_menu()


func to_start() -> void:
	var a: Vector2 = Map.route[2]
	boat.place(a, Map.route[5] - a)
	route_at = 2
	next_gate = 0
	score = 0
	pending = 0
	combo = 0
	trail.clear()
	touches.clear()
	world.arrive(boat.pos)
	var f := Boat.dir(boat.vel_yaw)
	cam.position = Vector3(boat.pos.x - f.x * 8.0, 3.6, boat.pos.y - f.y * 8.0)


func play(race: bool) -> void:
	hud.hide_menu()
	menu_open = false
	racing = false
	countdown = 0.0
	race_time = 0.0
	to_start()
	if race:
		countdown = 3.0
	started = true


func _main_menu() -> void:
	started = false
	racing = false
	countdown = 0.0
	menu_open = true
	to_start()
	hud.show_start(mode, kind, Boat.TYPES, "Record " + _best_text() if best > 0.0 else "")


func _best_text() -> String:
	return Hud.clock(best) if mode == "boat" else "%d punten" % best


func _pause() -> void:
	if not started:
		return
	started = false
	hud.show_menu("Pauze", [[HELP[mode], 22]], [["Verder", true, _resume], ["Opnieuw", false, play.bind(true)], ["Menu", false, _main_menu]])


func _resume() -> void:
	touches.clear()
	hud.hide_menu()
	started = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud and OS.has_feature("web"):
		_pause()


func _physics_process(dt: float) -> void:
	if not started:
		boat.time += dt
		return
	if countdown > 0.0:
		countdown -= dt
		boat.time += dt
		if countdown <= 0.0:
			boat.speed = boat.type.cruise * 0.6
			hud.say("Varen!" if mode == "boat" else "Gaan!")
			if mode == "board":
				boat.tow_speed = 9.0
				racing = true
		return
	_read_controls()
	boat.step(dt)
	if mode == "boat":
		route_at = Map.nearest_route(boat.pos, route_at)
		_race(dt)
	elif racing:
		_run(dt)
	if combo > 0 and not boat.airborne:
		combo_left -= dt
		if combo_left <= 0.0:
			_bank()


func _process(dt: float) -> void:
	var board := mode == "board"
	_trail()
	world.update(boat, trail, next_gate if not board and (racing or countdown > 0.0) else -1)
	boat_node.position = Vector3(boat.pos.x, boat.y, boat.pos.y)
	boat_node.rotation.y = boat.yaw
	var slip: float = boat.slip
	var steer: float = boat.steer
	# The bow rises with speed and on slopes.
	var pitch: float = clampf(boat.vy * 0.05, -0.35, 0.45) if boat.airborne else 0.03 + 0.05 * boat.speed / 28.0
	var spin := Vector3.ZERO
	if boat.trick != "":
		spin = Boat.TRICKS[boat.trick][1] * boat.trick_t * TAU
	var lean: float = 0.0 if boat.airborne else -steer * (0.55 if board else boat.type.lean)
	var k := 1.0 - exp(-10.0 * dt)
	body.set_meta("pitch", lerpf(body.get_meta("pitch", 0.0), pitch, k))
	body.set_meta("lean", lerpf(body.get_meta("lean", 0.0), lean, k))
	body.rotation = Vector3(body.get_meta("pitch") + spin.x, spin.y, body.get_meta("lean"))
	body.visible = boat.immune <= 0.0 or fmod(boat.immune, 0.2) > 0.08
	fluff.emitting = started and boat.in_reeds and boat.speed > 3.0
	# Sliding or edging throws a sheet of water to the outside.
	var moving: bool = started and countdown <= 0.0 and boat.speed > 4.0
	spray.emitting = moving and not boat.airborne and not boat.on_land
	spray.direction = Vector3(clampf(slip * 3.2, -1.6, 1.6), 1.0, 0.7)
	spray.initial_velocity_max = 4.0 + 6.0 * minf(absf(slip), 0.8)
	spray.scale_amount_max = 1.4 + 1.6 * minf(absf(slip), 0.8)
	if board:
		_place_tow()

	var fwd := Boat.dir(boat.vel_yaw)
	var here := Vector3(boat.pos.x, boat.y, boat.pos.y)
	var portrait: bool = hud.tall
	if menu_open:
		# Walk around the boat while choosing; the menu covers the other half of the screen.
		menu_turn += dt * 0.25
		var far := (6.4 if board else 8.2) * (1.35 if portrait else 1.0)
		cam.fov = 50.0
		cam.position = here + Vector3(sin(menu_turn) * far, 5.2 if portrait else 2.6, cos(menu_turn) * far)
		cam.look_at(here + Vector3(0, 0.7, 0))
		cam.h_offset = 0.0 if portrait else 2.5
		cam.v_offset = -2.2 if portrait else 0.0
		arrow.visible = false
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
		var back := (6.4 if portrait else 5.4) if board else (9.0 if portrait else 7.2)
		var want := Vector3(boat.pos.x - fwd.x * back, maxf(boat.y, 0.0) * 0.7 + (2.5 if board else 3.2), boat.pos.y - fwd.y * back)
		# Stay with the boat at speed; only the turning lags a little.
		cam.position += Vector3(fwd.x, 0, fwd.y) * (boat.speed * dt if moving else 0.0) * 0.8
		cam.position = cam.position.lerp(want, 1.0 - exp(-8.0 * dt))
		cam.look_at(Vector3(boat.pos.x + fwd.x * 6.0, boat.y * 0.7 + 1.1, boat.pos.y + fwd.y * 6.0))
		var fov: float = (76.0 if portrait else 62.0) + 12.0 * boat.flow + (8.0 if boat.boost > 0.0 else 0.0)
		cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-3.0 * dt))
		var target := _aim()
		arrow.visible = racing and started and not board
		if arrow.visible:
			arrow.position = boat_node.position + Vector3(0, 3.0, 0)
			var to: Vector2 = target - boat.pos
			arrow.rotation = Vector3(0.6, atan2(-to.x, -to.y), 0)

	var clock := ""
	if racing:
		clock = Hud.clock(maxf(RUN_TIME - race_time, 0.0) if board else race_time)
	hud.update(dt, {
		"boat": boat, "speed": boat.tow_speed if board else boat.speed, "score": score, "pending": pending, "combo": combo, "clock": clock,
		"record": "Record " + _best_text() if racing and best > 0.0 else "", "show_next": racing and not board,
		"count": str(ceili(countdown)) if countdown > 0.0 else "", "target": Map.gates[next_gate].p,
		"progress": float((next_gate - 1 + Map.gates.size()) % Map.gates.size()) / Map.gates.size(),
	})


## The boat in front, and the rope from its tow point to the rider's hands.
func _place_tow() -> void:
	tow_node.position = Vector3(boat.tow_pos.x, Map.wave(boat.tow_pos, boat.time), boat.tow_pos.y)
	tow_node.rotation = Vector3(0.03 + 0.04 * boat.tow_speed / 24.0, boat.tow_yaw, 0)
	var from: Vector3 = tow_node.transform * (boat.type.tow as Vector3)
	var hands: Vector3 = body.global_transform * Vector3(0, 1.0, -0.45)
	var line := hands - from
	rope.position = (from + hands) * 0.5
	rope.basis = Basis.looking_at(line.normalized()).scaled_local(Vector3(1, 1, line.length()))


## Point on the route a little ahead, never beyond the next gate: the arrow follows the water.
func _aim() -> Vector2:
	var n := Map.route.size()
	var left := posmod(Map.gates[next_gate].i - route_at, n)
	return Map.route[(route_at + mini(left, 11)) % n] if left < n / 2 and boat.pos.distance_to(Map.route[route_at]) < 25.0 else Map.gates[next_gate].p


## Recent positions of the boat, newest first: x, z, time, 1 when touching the water.
func _trail() -> void:
	var board := mode == "board"
	var at: Vector2 = boat.tow_pos if board else boat.pos
	var now := Vector4(at.x, at.y, boat.time, 1.0 if board or not (boat.airborne or boat.on_land) else 0.0)
	if trail.size() < 2 or Vector2(trail[1].x, trail[1].y).distance_to(at) > 1.1:
		trail.push_front(now)
		if trail.size() > 44:
			trail.pop_back()
	else:
		trail[0] = now


# --- Input -------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if not started:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if hud.pause_button.get_global_rect().has_point(e.position):
				return
			touches[e.index] = {"start": e.position, "pos": e.position, "flick": e.position, "t": 0.0, "used": false}
		elif touches.has(e.index):
			var f: Dictionary = touches[e.index]
			touches.erase(e.index)
			if not f.used and f.t < TAP_TIME and f.start.distance_to(e.position) < TAP_MOVE:
				_jump()
	elif e is InputEventScreenDrag and touches.has(e.index):
		var f: Dictionary = touches[e.index]
		f.pos = e.position
		var d: Vector2 = f.pos - f.flick
		if boat.airborne and d.length() > SWIPE:
			var which := ("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up")
			if boat.do_trick(which):
				f.used = true
				f.start = f.pos
			f.flick = f.pos
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: _jump()
			KEY_ESCAPE, KEY_P: _pause()
			KEY_LEFT, KEY_A: boat.do_trick("left")
			KEY_RIGHT, KEY_D: boat.do_trick("right")
			KEY_UP, KEY_W: boat.do_trick("up")
			KEY_DOWN, KEY_S: boat.do_trick("down")


func _read_controls() -> void:
	var dt := get_physics_process_delta_time()
	var steer := 0.0
	var held := 0
	for f in touches.values():
		f.t += dt
		# The flick origin trails the thumb: slow steering never counts as a swipe.
		f.flick = f.flick.lerp(f.pos, 1.0 - exp(-5.0 * dt))
		if f.t > TAP_TIME:
			held += 1
		var s := clampf((f.pos.x - f.start.x) / 150.0, -1.0, 1.0)
		if absf(s) > absf(steer):
			steer = s
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer = -1.0
	elif Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer = 1.0
	boat.steer = lerpf(boat.steer, steer, 1.0 - exp(-14.0 * dt))
	boat.brake = held >= 2 or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)


func _jump() -> void:
	if countdown <= 0.0:
		boat.jump()


# --- Score and race ----------------------------------------------------------

func _on_event(kind: String, points: int) -> void:
	combo += 1
	pending += points
	combo_left = COMBO_TIME
	hud.say(kind, "+%d" % points)


func _on_crash(reason: String) -> void:
	hud.say(reason, "combo kwijt" if pending > 0 else "")
	pending = 0
	combo = 0


func _bank() -> void:
	score += pending * combo
	if combo > 1:
		hud.say("Combo x%d" % combo, "+%d" % (pending * combo))
	pending = 0
	combo = 0


func _race(dt: float) -> void:
	if racing:
		race_time += dt
		if race_time > 420.0:
			racing = false
			next_gate = 0
			hud.say("Race gestopt")
			return
	var g: Dictionary = Map.gates[next_gate]
	if boat.pos.distance_to(g.p) > g.half + 5.0:
		return
	if next_gate == 0:
		if racing:
			_finish()
			return
		if Boat.dir(boat.vel_yaw).dot(g.d) < 0.3:
			return
		hud.say("Tijdrace!", "Volg de pijl")
		racing = true
		race_time = 0.0
	next_gate = (next_gate + 1) % Map.gates.size()


func _finish() -> void:
	_result(race_time, best <= 0.0 or race_time < best)


## Trick run behind the boat: as many points as you can before the time is up.
func _run(dt: float) -> void:
	race_time += dt
	if race_time < RUN_TIME or boat.airborne and race_time < RUN_TIME + 3.0:
		return
	_bank()
	_result(score, score > best)


func _result(value: float, better: bool) -> void:
	_bank()
	racing = false
	started = false
	next_gate = 0
	var rows := [[Hud.clock(value) if mode == "boat" else "%d punten" % value, 44]]
	if best > 0.0:
		rows.append([("%+.1f s ten opzichte van je record" if mode == "boat" else "%+d punten ten opzichte van je record") % (value - best), 22])
	if mode == "boat":
		rows.append(["Score %d" % score, 26])
	if better and value > 0.0:
		best = value
		var cfg := ConfigFile.new()
		cfg.load(SAVE)
		cfg.set_value("race", _key(), best)
		cfg.save(SAVE)
	hud.show_menu("Nieuw record!" if better and value > 0.0 else "Gehaald!", rows, [["Nog een keer", true, play.bind(true)], ["Menu", false, _main_menu]])


# --- Building ----------------------------------------------------------------

func _build_boat() -> void:
	boat_node = Node3D.new()
	add_child(boat_node)
	body = Node3D.new()
	boat_node.add_child(body)
	tow_node = Node3D.new()
	add_child(tow_node)
	rope = World.add(self, World.box(0.03, 0.03, 1.0), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	spray = CPUParticles3D.new()
	spray.amount = 90
	spray.lifetime = 0.8
	spray.local_coords = false
	spray.position = Vector3(0, 0.1, 2.1)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.5, 0.05, 0.2)
	spray.direction = Vector3(0, 1, 0.7)
	spray.spread = 32.0
	spray.initial_velocity_min = 1.5
	spray.initial_velocity_max = 4.0
	spray.gravity = Vector3(0, -9, 0)
	spray.scale_amount_min = 0.5
	spray.scale_amount_max = 1.4
	spray.mesh = World.puff(0.34, Color(0.93, 0.97, 0.98, 0.55))
	boat_node.add_child(spray)

	splash = spray.duplicate()
	splash.emitting = false
	splash.one_shot = true
	splash.explosiveness = 0.95
	splash.amount = 70
	splash.position = Vector3.ZERO
	splash.emission_box_extents = Vector3(1.1, 0.05, 1.8)
	splash.direction = Vector3.UP
	splash.spread = 55.0
	splash.initial_velocity_min = 2.5
	splash.initial_velocity_max = 6.5
	boat_node.add_child(splash)

	fluff = spray.duplicate()
	fluff.emitting = false
	fluff.amount = 40
	fluff.lifetime = 1.3
	fluff.position = Vector3(0, 0.9, -1.2)
	fluff.emission_box_extents = Vector3(1.1, 0.6, 0.6)
	fluff.direction = Vector3(0, 1, 0)
	fluff.spread = 80.0
	fluff.initial_velocity_max = 3.0
	fluff.gravity = Vector3(0.6, -2.2, 0)
	fluff.mesh = World.puff(0.14, Color(0.86, 0.74, 0.50, 0.9))
	boat_node.add_child(fluff)

	arrow = Node3D.new()
	add_child(arrow)
	var tip := World.cyl(0.4, 1.3, 0.0)
	World.add(arrow, tip, World.material(Color(1.0, 0.60, 0.10), 1.0), Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))


func _layout() -> void:
	var win := get_window()
	var is_tall := win.size.y > win.size.x
	win.content_scale_size = Vector2i(720, 1280) if is_tall else Vector2i(1280, 720)
	# Phones report very dense pixels: draw the 3D part at a size they can keep up with.
	get_viewport().scaling_3d_scale = clampf(1500.0 / maxf(win.size.x, win.size.y), 0.5, 1.0)
	var turned: bool = hud.tall != is_tall
	hud.layout(get_viewport().get_visible_rect().size, is_tall)
	if turned and menu_open:
		_main_menu()
