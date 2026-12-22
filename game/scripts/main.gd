extends Node3D
## Game loop: touch input, score, race, camera. The dials and menus live in hud.gd.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Hud = preload("res://scripts/hud.gd")
const SAVE := "user://best.cfg"
const TRACK := "belt_schutsloot_v2"
const TAP_TIME := 0.22
const TAP_MOVE := 28.0
const SWIPE := 55.0
const COMBO_TIME := 2.5
const HELP := "Sleep om te sturen, tik om te springen\nSwipe na een schans voor een trick\nTwee duimen vasthouden om te remmen\n\nVaar strak en vloeiend: dat geeft flow en snelheid"

var boat := Boat.new()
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
	boat.event.connect(_on_event)
	boat.crashed.connect(_on_crash)
	boat.landed.connect(func(power): if power > 0.3: splash.restart())
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("race", TRACK, 0.0)
	get_viewport().size_changed.connect(_layout)
	_layout()
	to_start()
	_main_menu()


func to_start() -> void:
	var a: Vector2 = Map.route[2]
	boat.place(a, Map.route[5] - a)
	route_at = 2
	next_gate = 0
	trail.clear()
	touches.clear()
	world.arrive(a)
	var f := Boat.dir(boat.yaw)
	cam.position = Vector3(a.x - f.x * 8.0, 3.6, a.y - f.y * 8.0)


func play(race: bool) -> void:
	hud.hide_menu()
	touches.clear()
	_bank()
	racing = false
	countdown = 0.0
	if race:
		to_start()
		countdown = 3.0
	started = true


func _main_menu() -> void:
	started = false
	var rows := [["Varen rond Belt-Schutsloot", 26], [HELP, 22]]
	if best > 0.0:
		rows.append(["Record " + Hud.clock(best), 26])
	rows.append(["Kaart: BRT en BGT, Kadaster via PDOK", 15])
	hud.show_menu("Weerribben", rows, [["Tijdrace", true, play.bind(true)], ["Vrij varen", false, play.bind(false)]])


func _pause() -> void:
	if not started:
		return
	started = false
	hud.show_menu("Pauze", [[HELP, 22]], [["Verder", true, _resume], ["Opnieuw racen", false, play.bind(true)]])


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
			boat.speed = Boat.CRUISE * 0.6
			hud.say("Varen!")
		return
	_read_controls()
	boat.step(dt)
	route_at = Map.nearest_route(boat.pos, route_at)
	_race(dt)
	if combo > 0 and not boat.airborne:
		combo_left -= dt
		if combo_left <= 0.0:
			_bank()


func _process(dt: float) -> void:
	_trail()
	world.update(boat, trail, next_gate if racing or countdown > 0.0 else -1)
	boat_node.position = Vector3(boat.pos.x, boat.y, boat.pos.y)
	boat_node.rotation.y = boat.yaw
	# The bow rises with speed and on slopes.
	var pitch := clampf(boat.vy * 0.05, -0.35, 0.45) if boat.airborne else 0.03 + 0.05 * boat.speed / 28.0
	var spin := Vector3.ZERO
	if boat.trick != "":
		spin = Boat.TRICKS[boat.trick][1] * boat.trick_t * TAU
	var lean := -boat.steer * 0.30 if not boat.airborne else 0.0
	var k := 1.0 - exp(-10.0 * dt)
	body.set_meta("pitch", lerpf(body.get_meta("pitch", 0.0), pitch, k))
	body.set_meta("lean", lerpf(body.get_meta("lean", 0.0), lean, k))
	body.rotation = Vector3(body.get_meta("pitch") + spin.x, spin.y, body.get_meta("lean"))
	body.visible = boat.immune <= 0.0 or fmod(boat.immune, 0.2) > 0.08
	fluff.emitting = started and boat.in_reeds and boat.speed > 3.0
	spray.emitting = not boat.airborne and not boat.on_land and boat.speed > 4.0

	var fwd := Boat.dir(boat.vel_yaw)
	var portrait: bool = hud.tall
	var back := 9.0 if portrait else 7.2
	var want := Vector3(boat.pos.x - fwd.x * back, maxf(boat.y, 0.0) * 0.7 + 3.2, boat.pos.y - fwd.y * back)
	# Stay with the boat at speed; only the turning lags a little.
	cam.position += Vector3(fwd.x, 0, fwd.y) * (boat.speed * dt if started and countdown <= 0.0 else 0.0) * 0.8
	cam.position = cam.position.lerp(want, 1.0 - exp(-8.0 * dt))
	cam.look_at(Vector3(boat.pos.x + fwd.x * 6.0, boat.y * 0.7 + 1.1, boat.pos.y + fwd.y * 6.0))
	var fov := (76.0 if portrait else 62.0) + 12.0 * boat.flow + (8.0 if boat.boost > 0.0 else 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-3.0 * dt))

	var target := _aim()
	arrow.visible = racing and started
	if racing:
		arrow.position = boat_node.position + Vector3(0, 3.0, 0)
		var to := target - boat.pos
		arrow.rotation = Vector3(0.6, atan2(-to.x, -to.y), 0)
	hud.update(dt, {
		"boat": boat, "score": score, "pending": pending, "combo": combo, "racing": racing, "race_time": race_time, "best": best,
		"count": str(ceili(countdown)) if countdown > 0.0 else "", "target": Map.gates[next_gate].p,
		"progress": float((next_gate - 1 + Map.gates.size()) % Map.gates.size()) / Map.gates.size(),
	})


## Point on the route a little ahead, never beyond the next gate: the arrow follows the water.
func _aim() -> Vector2:
	var n := Map.route.size()
	var left := posmod(Map.gates[next_gate].i - route_at, n)
	return Map.route[(route_at + mini(left, 11)) % n] if left < n / 2 and boat.pos.distance_to(Map.route[route_at]) < 25.0 else Map.gates[next_gate].p


## Recent positions, newest first: x, z, time, 1 when touching the water.
func _trail() -> void:
	var now := Vector4(boat.pos.x, boat.pos.y, boat.time, 0.0 if boat.airborne or boat.on_land else 1.0)
	if trail.size() < 2 or Vector2(trail[1].x, trail[1].y).distance_to(boat.pos) > 1.1:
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
	_bank()
	racing = false
	started = false
	var title := "Nieuw record!" if best <= 0.0 or race_time < best else "Gehaald!"
	var rows := [[Hud.clock(race_time), 44]]
	if best > 0.0:
		rows.append(["%+.1f s ten opzichte van je record" % (race_time - best), 22])
	rows.append(["Score %d" % score, 26])
	if best <= 0.0 or race_time < best:
		best = race_time
		var cfg := ConfigFile.new()
		cfg.set_value("race", TRACK, best)
		cfg.save(SAVE)
	next_gate = 0
	hud.show_menu(title, rows, [["Nog een keer", true, play.bind(true)], ["Vrij varen", false, play.bind(false)]])


# --- Building ----------------------------------------------------------------

func _build_boat() -> void:
	boat_node = Node3D.new()
	add_child(boat_node)
	body = Node3D.new()
	boat_node.add_child(body)
	var model: Node3D = load("res://models/boat.glb").instantiate()
	model.position.y = 0.1
	body.add_child(model)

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
	hud.layout(get_viewport().get_visible_rect().size, is_tall)
