extends Node3D
## Game loop: touch input, score, race, camera and on-screen text.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const SAVE := "user://best.cfg"
const TAP_TIME := 0.22
const TAP_MOVE := 28.0
const SWIPE := 55.0
const COMBO_TIME := 2.5
const HELP := "Sleep om te sturen\nTik om te springen\nSwipe in de lucht voor een trick\nTwee duimen vasthouden om te remmen"

var boat := Boat.new()
var world: Node3D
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
var next_gate := 0
var race_time := 0.0
var best := 0.0
var message_left := 0.0

var l_score: Label
var l_race: Label
var l_combo: Label
var l_message: Label
var l_help: Label


func _ready() -> void:
	world = World.new()
	add_child(world)
	world.build()
	_build_boat()
	_build_hud()
	cam = Camera3D.new()
	cam.far = 500.0
	add_child(cam)
	cam.position = Vector3(0, 4, 20)
	boat.event.connect(_on_event)
	boat.crashed.connect(_on_crash)
	boat.landed.connect(func(_n): splash.restart())
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("race", "belt_schutsloot", 0.0)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _physics_process(dt: float) -> void:
	if not started:
		boat.time += dt
		return
	_read_controls()
	boat.step(dt)
	_race(dt)
	if combo > 0 and not boat.airborne:
		combo_left -= dt
		if combo_left <= 0.0:
			_bank()


func _process(dt: float) -> void:
	_trail()
	world.update(boat, trail)
	boat_node.position = Vector3(boat.pos.x, boat.y, boat.pos.y)
	boat_node.rotation.y = boat.yaw
	var pitch := clampf(boat.vy * 0.05, -0.35, 0.45) if boat.airborne else 0.06
	var spin := Vector3.ZERO
	if boat.trick != "":
		spin = Boat.TRICKS[boat.trick][1] * boat.trick_t * TAU
	var lean := -boat.steer * 0.28 if not boat.airborne else 0.0
	var k := 1.0 - exp(-10.0 * dt)
	body.set_meta("pitch", lerpf(body.get_meta("pitch", 0.0), pitch, k))
	body.set_meta("lean", lerpf(body.get_meta("lean", 0.0), lean, k))
	body.rotation = Vector3(body.get_meta("pitch") + spin.x, spin.y, body.get_meta("lean"))
	body.visible = boat.immune <= 0.0 or fmod(boat.immune, 0.2) > 0.08
	fluff.emitting = started and boat.in_reeds and boat.speed > 3.0
	spray.emitting = not boat.airborne and not boat.on_land and boat.speed > 4.0

	var fwd := Boat.dir(boat.vel_yaw)
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	var back := 9.5 if portrait else 7.5
	var want := Vector3(boat.pos.x - fwd.x * back, maxf(boat.y, 0.0) * 0.7 + 3.4, boat.pos.y - fwd.y * back)
	cam.position = cam.position.lerp(want, 1.0 - exp(-7.0 * dt))
	cam.look_at(Vector3(boat.pos.x + fwd.x * 5.0, boat.y * 0.7 + 1.0, boat.pos.y + fwd.y * 5.0))
	var fov := (78.0 if portrait else 66.0) + (12.0 if boat.boost > 0.0 else 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-4.0 * dt))

	arrow.visible = racing
	if racing:
		var g: Vector2 = Map.GATES[next_gate]
		arrow.position = boat_node.position + Vector3(0, 3.0, 0)
		var to := g - boat.pos
		arrow.rotation = Vector3(0.6, atan2(-to.x, -to.y), 0)
	for i in world.gates.size():
		world.gates[i].visible = racing and i == next_gate
	_update_hud(dt)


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
		# The first touch only starts the game.
		if (e is InputEventScreenTouch and not e.pressed) or (e is InputEventKey and e.pressed):
			started = true
			l_help.hide()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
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
		var s := clampf((f.pos.x - f.start.x) / 130.0, -1.0, 1.0)
		if absf(s) > absf(steer):
			steer = s
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer = -1.0
	elif Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer = 1.0
	boat.steer = lerpf(boat.steer, steer, 1.0 - exp(-14.0 * dt))
	boat.brake = held >= 2 or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)


func _jump() -> void:
	if boat.jump():
		l_help.visible = false


# --- Score and race ----------------------------------------------------------

func _on_event(kind: String, points: int) -> void:
	combo += 1
	pending += points
	combo_left = COMBO_TIME
	_say(kind + "  +" + str(points))


func _on_crash(reason: String) -> void:
	_say(reason + ("  combo kwijt" if pending > 0 else ""))
	pending = 0
	combo = 0


func _bank() -> void:
	score += pending * combo
	if combo > 1:
		_say("Combo x%d  +%d" % [combo, pending * combo])
	pending = 0
	combo = 0


func _race(dt: float) -> void:
	if racing:
		race_time += dt
		if race_time > 180.0:
			racing = false
			next_gate = 0
			_say("Race gestopt")
			return
	if boat.pos.distance_to(Map.GATES[next_gate]) > Map.GATE_R:
		return
	if next_gate == 0:
		if racing:
			_finish()
		elif Boat.dir(boat.vel_yaw).y > -0.3:
			return
		else:
			_say("Tijdrace! Volg de pijl")
		racing = true
		race_time = 0.0
	next_gate = (next_gate + 1) % Map.GATES.size()


func _finish() -> void:
	if best <= 0.0 or race_time < best:
		best = race_time
		var cfg := ConfigFile.new()
		cfg.set_value("race", "belt_schutsloot", best)
		cfg.save(SAVE)
		_say("Nieuw record  %.1f s" % race_time)
	else:
		_say("%.1f s  (+%.1f)" % [race_time, race_time - best])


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


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.13, 0.10, 0.85))
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	l_score = _label(40, HORIZONTAL_ALIGNMENT_LEFT)
	l_race = _label(32, HORIZONTAL_ALIGNMENT_RIGHT)
	l_combo = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	l_message = _label(48, HORIZONTAL_ALIGNMENT_CENTER)
	l_help = _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	l_help.text = HELP + "\n\nTik om te beginnen"
	for l in [l_score, l_race, l_combo, l_message, l_help]:
		layer.add_child(l)


func _layout() -> void:
	var win := get_window()
	var tall := win.size.y > win.size.x
	win.content_scale_size = Vector2i(720, 1280) if tall else Vector2i(1280, 720)
	# Phones report very dense pixels: draw the 3D part at a size they can keep up with.
	get_viewport().scaling_3d_scale = clampf(1500.0 / maxf(win.size.x, win.size.y), 0.5, 1.0)
	var s := get_viewport().get_visible_rect().size
	# Room for the notch: beside the screen in landscape, above it in portrait.
	var mx := 28.0 if tall else 80.0
	var my := 90.0 if tall else 24.0
	_place(l_score, mx, my, s.x * 0.5 - mx)
	_place(l_race, s.x * 0.5, my, s.x * 0.5 - mx)
	_place(l_message, 0, s.y * 0.2, s.x)
	_place(l_combo, 0, s.y * 0.2 + 64, s.x)
	_place(l_help, 0, s.y * (0.14 if tall else 0.04), s.x)


func _place(l: Label, x: float, y: float, w: float) -> void:
	l.position = Vector2(x, y)
	l.size = Vector2(w, 50)


func _say(text: String) -> void:
	l_message.text = text
	message_left = 1.6


func _update_hud(dt: float) -> void:
	message_left -= dt
	l_message.visible = message_left > 0.0
	l_score.text = str(score)
	l_combo.text = "%d x %d" % [pending, combo] if combo > 0 else ""
	var lines := []
	if racing:
		lines.append("%.1f s" % race_time)
	if best > 0.0:
		lines.append("Record %.1f s" % best)
	l_race.text = "\n".join(lines)
