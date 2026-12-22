extends Node3D
## Game loop: touch input, score, race, camera. The dials and menus live in hud.gd.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const World = preload("res://scripts/world.gd")
const Sound = preload("res://scripts/sound.gd")
const Ghost = preload("res://scripts/ghost.gd")
const Controls = preload("res://scripts/controls.gd")
const Hud = preload("res://scripts/hud.gd")
const Crew = preload("res://scripts/crew.gd")
const Life = preload("res://scripts/life.gd")
const Radio = preload("res://scripts/radio.gd")
const SAVE := "user://best.cfg"
const TRACK := "belt_schutsloot_v4_"
const RUN_TIME := 90.0
const COMBO_TIME := 2.5
const RING := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float age = 1.0;
uniform float power = 1.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float edge = mix(0.25, 0.92, sqrt(age));
	float wob = 0.05 * sin(atan(q.y, q.x) * 9.0 + power * 7.0);
	ALBEDO = vec3(0.95, 0.98, 0.98);
	ALPHA = clamp((1.0 - smoothstep(0.0, 0.16 * (1.1 - age), abs(r - edge - wob * edge))) * (1.0 - age) * 0.8, 0.0, 1.0);
}
"
const HELP := {
	"boat": "Duim halverwege: flauwe bocht. Duim onderin: scherpe bocht\nBeide duimen tegelijk: springen\nSwipe na een schans voor een trick\nTweede duim erbij houden: remmen\n\nVaar strak en vloeiend: dat geeft flow en snelheid",
	"board": "Duim halverwege: rustig naar buiten. Duim onderin: hard snijden\nBeide duimen tegelijk op de golf of schans: hoger springen\nSwipe in de lucht voor een trick\n\nLand netjes: dan trekt je maat harder",
}
const ROPE_BITS := 12

## The player: a boat.gd or a rider.gd, which look the same from here.
var boat = null
var mode := "boat"
var kind := "boat"
var plank := "plank"
var tow_node: Node3D
var rope: MeshInstance3D
var crew: Node3D
var tow_crew: Node3D
var life: Node3D
var radio: Node
var cheer := 0.0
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
var ring: MeshInstance3D
var sound: Node
var ghost: Node3D
## How hard the picture shakes, 0 to 1. Fades by itself.
var shake := 0.0
var roll := 0.0
## The boat sinks into the water after a landing and comes back up, like on a spring.
var dip := 0.0
var dip_speed := 0.0
var split := NAN
var away := false
var controls := Controls.new()
var bow: Array[CPUParticles3D] = []
## Beat of the hull on the chop, and how hard the boat is pulling away.
var beat := 0.0
var pull_away := 0.0
var last_speed := 0.0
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
## Sharpness of the 3D picture; goes down by itself on a phone that cannot keep up.
var sharp := 1.0
var _slow := 0.0


func _ready() -> void:
	sound = Sound.new()
	add_child(sound)
	radio = Radio.new()
	add_child(radio)
	ghost = Ghost.new()
	add_child(ghost)
	world = World.new()
	add_child(world)
	world.build()
	life = Life.new()
	life.main = self
	add_child(life)
	life.setup(world)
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
	hud.choose_board.connect(_choose_board)
	controls.jump.connect(_jump)
	controls.swipe.connect(func(which): _trick(which))
	hud.sound.connect(func(): _set_sound(not sound.on, true))
	hud.radio.connect(_next_station)
	radio.unlocked.connect(func(s):
		hud.say("Radio vrijgespeeld!", s.station)
		sound.one("finish", 1.2, 0.7))
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		mode = cfg.get_value("last", "mode", mode)
		kind = cfg.get_value("last", "kind", kind)
		plank = cfg.get_value("last", "board", plank)
		_set_sound(cfg.get_value("last", "sound", true), false)
	if not Rider.BOARDS.has(plank):
		plank = "plank"
	if not Boat.TYPES.has(kind) or not HELP.has(mode):
		mode = "boat"
		kind = "boat"
	_set_player()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_main_menu()


func _set_sound(is_on: bool, keep: bool) -> void:
	sound.switch(is_on)
	hud.set_sound(is_on)
	if keep:
		sound.one("click")
		var cfg := ConfigFile.new()
		cfg.load(SAVE)
		cfg.set_value("last", "sound", is_on)
		cfg.save(SAVE)


func _next_station() -> void:
	radio.next()
	sound.one("click")
	hud.show_radio(6.0)


## Builds the chosen player and puts the right models in place.
func _set_player() -> void:
	boat = Rider.new() if mode == "board" else Boat.new()
	boat.type = Boat.TYPES[kind]
	if mode == "board":
		boat.board = Rider.BOARDS[plank]
	else:
		boat.touched.connect(life.touched)
	boat.event.connect(_on_event)
	boat.crashed.connect(_on_crash)
	boat.landed.connect(_on_landed)
	for holder in [body, tow_node]:
		for c in holder.get_children():
			if c.has_meta("model"):
				holder.remove_child(c)
				c.queue_free()
	crew = Crew.new()
	tow_crew = null
	if mode == "board":
		_model(body, plank, 0.06 if plank != "band" else -0.02).add_child(crew)
		crew.ride(plank)
		tow_crew = Crew.new()
		var m := _model(tow_node, kind, 0.1)
		m.add_child(tow_crew)
		tow_crew.helm(kind, m)
	else:
		var m := _model(body, kind, 0.1)
		m.add_child(crew)
		crew.helm(kind, m)
	tow_node.visible = mode == "board"
	rope.visible = mode == "board"
	hud.s_line = "LEKKER BEZIG" if mode == "board" else "LEKKERE LIJN"
	var small := mode == "board"
	spray.position = Vector3(0, 0.05, 0.5) if small else Vector3(0, 0.1, boat.type.tow.z)
	spray.emission_box_extents = Vector3(0.15, 0.03, 0.4) if small else Vector3(0.5, 0.05, 0.2)
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	best = cfg.get_value("race", _key(), 0.0)


func _model(holder: Node3D, file: String, height: float) -> Node3D:
	var m: Node3D = load("res://models/%s.glb" % file).instantiate()
	m.position.y = height
	m.set_meta("model", true)
	holder.add_child(m)
	return m


func _key() -> String:
	return TRACK + mode + "_" + kind + ("_" + plank if mode == "board" and plank != "plank" else "")


func _choose_board(new_board: String) -> void:
	plank = new_board
	_choose("board", kind)


func _choose(new_mode: String, new_kind: String) -> void:
	sound.one("click")
	mode = new_mode
	kind = new_kind
	_set_player()
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("last", "mode", mode)
	cfg.set_value("last", "kind", kind)
	cfg.set_value("last", "board", plank)
	cfg.save(SAVE)
	_main_menu()


func to_start() -> void:
	route_at = 2
	# For testing: free riding with #plek=118 behind the web address starts at that point of the lap.
	if OS.has_feature("web") and mode == "boat" and countdown <= 0.0:
		var spot := str(JavaScriptBridge.eval("location.hash"))
		if spot.begins_with("#plek="):
			route_at = posmod(int(spot.trim_prefix("#plek=")), Map.route.size() - 5)
	var a: Vector2 = Map.route[route_at]
	boat.place(a, Map.route[route_at + 3] - a)
	next_gate = 0
	score = 0
	pending = 0
	combo = 0
	trail.clear()
	controls.clear()
	split = NAN
	shake = 0.0
	dip = 0.0
	dip_speed = 0.0
	if mode == "boat":
		ghost.fetch(_key(), kind)
	else:
		ghost.hide()
	world.arrive(boat.pos)
	life.arrive()
	var f := Boat.dir(boat.vel_yaw)
	cam.position = Vector3(boat.pos.x - f.x * 8.0, 3.6, boat.pos.y - f.y * 8.0)


func play(race: bool) -> void:
	sound.one("click")
	hud.hide_menu()
	menu_open = false
	racing = false
	countdown = 0.0
	race_time = 0.0
	countdown = 3.0 if race else 0.0
	to_start()
	if race:
		sound.one("beep")
	started = true
	hud.hint = 5.0


func _main_menu() -> void:
	started = false
	racing = false
	countdown = 0.0
	menu_open = true
	to_start()
	hud.show_start(mode, kind, Boat.TYPES, plank, Rider.BOARDS, "Record " + _best_text() if best > 0.0 else "")


func _best_text() -> String:
	return Hud.clock(best) if mode == "boat" else "%d punten" % best


func _pause() -> void:
	if not started:
		return
	radio.save()
	started = false
	hud.show_menu("Pauze", [[HELP[mode], 22]], [["Verder", true, _resume], ["Opnieuw", false, play.bind(true)], ["Menu", false, _main_menu]])


func _resume() -> void:
	sound.one("click")
	controls.clear()
	hud.hide_menu()
	started = true


func _notification(what: int) -> void:
	if not hud or not OS.has_feature("web"):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		away = true
		_pause()
		sound.hush()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		away = false


func _physics_process(dt: float) -> void:
	if not started:
		boat.time += dt
		life.step(dt, false)
		return
	if countdown > 0.0:
		var number := ceili(countdown)
		countdown -= dt
		boat.time += dt
		if countdown > 0.0 and ceili(countdown) < number:
			sound.one("beep")
		if countdown <= 0.0:
			sound.one("go")
			life.clock = 0.0
			boat.speed = boat.type.cruise * 0.6
			hud.say("Varen!" if mode == "boat" else "Gaan!")
			if mode == "board":
				boat.tow_speed = 9.0
				racing = true
		return
	_read_controls()
	life.step(dt, true)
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


## Three seconds in a row below about 42 pictures a second: draw the 3D part a little coarser.
func _keep_up(dt: float) -> void:
	if not started or away or countdown > 0.0 or dt > 0.25:
		_slow = 0.0
		return
	_slow = maxf(0.0, _slow + (dt if dt > 0.024 else -2.0 * dt))
	if _slow > 3.0 and sharp > 0.62:
		sharp *= 0.86
		_slow = 0.0
		_layout()


func _process(dt: float) -> void:
	if OS.has_feature("web"):
		_keep_up(dt)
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
		spin = boat.tricks[boat.trick][1] * boat.trick_t * TAU
	var lean: float = 0.0 if boat.airborne else -(boat.edge * 0.62 if board else steer * boat.type.lean)
	# 0 when slow, 1 flat out. Everything that shows speed hangs on this.
	var pace: float = boat.tow_speed * 1.12 if board else boat.speed
	var fast := smoothstep(9.0, 31.0, pace) if started and countdown <= 0.0 else 0.0
	pull_away = lerpf(pull_away, clampf((pace - last_speed) / maxf(dt, 0.001), -8.0, 12.0), 1.0 - exp(-3.0 * dt))
	last_speed = pace
	var floating: float = 0.0 if boat.airborne or boat.on_land else 1.0
	beat += dt * (3.0 + 0.55 * pace)
	var chop := (sin(beat) + 0.6 * sin(beat * 1.73 + 1.0)) * fast * floating
	var k := 1.0 - exp(-10.0 * dt)
	body.set_meta("pitch", lerpf(body.get_meta("pitch", 0.0), pitch, k))
	body.set_meta("lean", lerpf(body.get_meta("lean", 0.0), lean, k))
	body.rotation = Vector3(body.get_meta("pitch") + spin.x + 0.030 * chop, spin.y, body.get_meta("lean") + 0.022 * fast * floating * sin(beat * 0.61))
	var pull := -170.0 * dip - 13.0 * dip_speed
	dip_speed += pull * minf(dt, 0.03)
	dip += dip_speed * minf(dt, 0.03)
	body.position.y = dip + 0.055 * chop
	body.visible = boat.immune <= 0.0 or fmod(boat.immune, 0.2) > 0.08
	fluff.emitting = started and boat.in_reeds and boat.speed > 3.0
	# Sliding or edging throws a sheet of water to the outside.
	var moving: bool = started and countdown <= 0.0 and boat.speed > 4.0
	spray.emitting = moving and not boat.airborne and not boat.on_land
	spray.direction = Vector3(clampf(slip * 3.2, -1.6, 1.6), 1.0, 0.7)
	spray.initial_velocity_max = 4.0 + 6.0 * minf(absf(slip), 0.8)
	spray.scale_amount_max = 1.4 + 1.6 * minf(absf(slip), 0.8)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		bow[i].emitting = moving and not board and floating > 0.0 and boat.speed > 13.0
		# The outside of the turn throws up the most water.
		bow[i].direction = Vector3(side * 1.2, 0.8 + 0.5 * fast, 0.5)
		bow[i].initial_velocity_max = 2.0 + 4.5 * fast * (1.0 + 0.8 * maxf(0.0, side * slip))
	_move_crew(dt, fast, floating)
	if board:
		_place_tow()
	life.update(dt)
	ring.set_meta("age", minf(ring.get_meta("age", 1.0) + dt / 0.8, 1.0))
	ring.visible = ring.get_meta("age") < 1.0
	ring.material_override.set_shader_parameter("age", ring.get_meta("age"))
	sound.update(dt, boat, kind, board, started and countdown <= 0.0, started and countdown > 0.0, away)
	radio.update(dt, sound.on and not away)
	hud.set_radio(dt, radio.now, radio.text(), started or menu_open)
	ghost.visible = false
	if racing and not board:
		ghost.show_at(race_time, boat_node.position)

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
		# At speed the camera drops towards the water and the view gets wider; pulling away leaves it behind.
		var back := (6.4 if portrait else 5.4) if board else lerpf(9.4 if portrait else 7.8, 7.6 if portrait else 6.1, fast)
		back += 0.11 * maxf(pull_away, 0.0) + (0.7 if boat.boost > 0.0 else 0.0)
		var height := 2.3 if board else lerpf(3.5, 2.35, fast)
		var want := Vector3(boat.pos.x - fwd.x * back, maxf(boat.y, 0.0) * 0.7 + height, boat.pos.y - fwd.y * back)
		# Stay with the boat at speed; only the turning lags a little.
		cam.position += Vector3(fwd.x, 0, fwd.y) * (boat.speed * dt if moving else 0.0) * 0.8
		cam.position = cam.position.lerp(want, 1.0 - exp(-8.0 * dt))
		cam.look_at(Vector3(boat.pos.x + fwd.x * 6.0, boat.y * 0.7 + 1.15, boat.pos.y + fwd.y * 6.0))
		var fov: float = (70.0 if portrait else 57.0) + (19.0 if portrait else 24.0) * fast + (9.0 if boat.boost > 0.0 else 0.0)
		cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-3.5 * dt))
		# Lean into the turn, shake after a blow, and a fine tremble at top speed.
		roll = lerpf(roll, 0.0 if boat.airborne else (-0.05 * boat.edge) if board else (-0.075 * steer - 0.07 * slip), 1.0 - exp(-5.0 * dt))
		shake = maxf(0.0, shake - 1.7 * dt)
		var hit := shake * shake + floating * fast * fast * (0.10 if boat.boost > 0.0 else 0.055)
		var now: float = boat.time * 31.0
		cam.rotate_object_local(Vector3.BACK, roll + 0.055 * hit * sin(now * 1.13))
		cam.rotate_object_local(Vector3.RIGHT, 0.045 * hit * sin(now * 1.37 + 1.0))
		cam.rotate_object_local(Vector3.RIGHT, 0.0045 * chop)
		cam.h_offset = 0.28 * hit * sin(now * 0.91 + 2.0)
		cam.v_offset = 0.35 * dip - 0.035 * chop + 0.28 * hit * sin(now + 4.0)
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
		"record": "Record " + _best_text() if racing and best > 0.0 else "", "show_next": racing and not board, "touches": controls.touches.values(),
		"rush": clampf(smoothstep(0.55, 1.0, fast) * 0.75 + (0.45 if boat.boost > 0.0 else 0.0), 0.0, 1.0) if started else 0.0,
		"split": split if racing else NAN, "ghost": Vector2(ghost.position.x, ghost.position.z) if ghost.visible else null,
		"dots": life.dots(), "alarm": life.alarm(), "count": str(ceili(countdown)) if countdown > 0.0 else "", "target": Map.gates[next_gate].p,
		"progress": float((next_gate - 1 + Map.gates.size()) % Map.gates.size()) / Map.gates.size(),
	})


## The boat in front, and the rope from its tow point to the rider's hands.
func _place_tow() -> void:
	tow_node.position = Vector3(boat.tow_pos.x, Map.wave(boat.tow_pos, boat.time), boat.tow_pos.y)
	tow_node.rotation = Vector3(0.03 + 0.04 * boat.tow_speed / 24.0, boat.tow_yaw, 0)
	var from: Vector3 = tow_node.transform * (boat.type.tow as Vector3)
	var hands: Vector3 = crew.global_transform * crew.tie()
	# A real rope: it hangs through a little when the pull is off, most of all in a jump or a fall.
	var slack := 0.10 + 0.9 * clampf(boat.immune, 0.0, 1.0) + (0.25 if boat.airborne else 0.0)
	var mesh: ImmediateMesh = rope.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := (hands - from).cross(Vector3.UP).normalized()
	for turn in 2:
		var wide := (side if turn == 0 else Vector3.UP) * 0.022
		for i in ROPE_BITS + 1:
			var f := float(i) / ROPE_BITS
			var p := from.lerp(hands, f) - Vector3(0, slack * 4.0 * f * (1.0 - f), 0)
			p.y = maxf(p.y, 0.12)
			if turn == 1 and i == 0:
				mesh.surface_add_vertex(p - wide)
			mesh.surface_add_vertex(p - wide)
			mesh.surface_add_vertex(p + wide)
		if turn == 0:
			mesh.surface_add_vertex(hands + wide)
	mesh.surface_end()


## Tells the people on board what the boat is doing.
func _move_crew(dt: float, fast: float, floating: float) -> void:
	cheer = maxf(0.0, cheer - dt)
	var s := {"steer": boat.steer, "slip": boat.slip, "speed": fast, "air": boat.airborne, "dip": dip, "boost": boat.boost > 0.0 and not boat.airborne, "brake": boat.brake, "trick": boat.trick, "fall": boat.immune > 0.9, "cheer": cheer > 0.0}
	if mode != "board":
		if menu_open:
			s = {"steer": 0.35 * sin(boat.time * 0.6)}
		crew.helm_pose(dt, s)
		return
	s.edge = boat.edge
	var tow: Vector3 = tow_node.transform * (boat.type.tow as Vector3)
	var to: Vector3 = crew.global_transform.affine_inverse() * tow
	crew.ride_pose(dt, s, to.normalized())
	# Your mate keeps an eye on you, and more so when you jump.
	var glance := 1.0 if boat.airborne or boat.immune > 0.0 or fmod(boat.time, 5.0) < 1.3 else 0.25
	tow_crew.helm_pose(dt, {"steer": clampf(-angle_difference(boat.tow_yaw, boat._path_yaw()) * 20.0, -0.6, 0.6), "speed": 0.6, "back": -glance if boat.angle > 0.0 else glance, "cheer": cheer > 0.0})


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
		if not e.pressed:
			controls.release(e.index)
		elif not hud.on_button(e.position):
			controls.press(e.index, e.position)
	elif e is InputEventScreenDrag:
		controls.move(e.index, e.position, boat.airborne)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: _jump()
			KEY_ESCAPE, KEY_P: _pause()
			KEY_LEFT, KEY_A: _trick("left")
			KEY_RIGHT, KEY_D: _trick("right")
			KEY_UP, KEY_W: _trick("up")
			KEY_DOWN, KEY_S: _trick("down")


func _read_controls() -> void:
	var dt := get_physics_process_delta_time()
	var read := controls.read(dt)
	var steer: float = read[0]
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		steer = -1.0
	elif Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		steer = 1.0
	boat.steer = lerpf(boat.steer, steer, 1.0 - exp(-14.0 * dt))
	boat.brake = read[1] or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)


func _jump() -> void:
	if countdown <= 0.0 and boat.jump():
		sound.one("plop", 0.9 if boat.launched else 1.25, 0.8 if boat.launched else 0.45)


func _trick(which: String) -> bool:
	if not boat.do_trick(which):
		return false
	sound.one("whoosh", randf_range(0.92, 1.1), 0.9)
	return true


# --- Score and race ----------------------------------------------------------

func _on_event(kind: String, points: int) -> void:
	combo += 1
	pending += points
	combo_left = COMBO_TIME
	life.scored(points)
	if points >= 200:
		cheer = 1.6
	hud.say(kind, "+%d" % points)
	# Every next one in a row sounds a step higher.
	sound.one("point", pow(2.0, mini(combo - 1, 8) / 6.0), 0.7)


func _on_crash(reason: String) -> void:
	hud.say(reason, "combo kwijt" if pending > 0 else "")
	shake = 1.0
	if reason == "Plons!":
		_blow_water(1.0)
		sound.one("splash", 0.85)
	else:
		sound.one("thud", randf_range(0.92, 1.08))
		_blow_water(0.5)
	pending = 0
	combo = 0


## air: seconds off the water. A hop only plops, a real jump comes down with a wall of water.
func _on_landed(air: float) -> void:
	var power := clampf((air - 0.3) / 0.9, 0.0, 1.0)
	dip_speed -= 1.2 + 2.6 * power
	shake = maxf(shake, 0.25 + 0.5 * power if power > 0.3 else 0.12)
	if mode == "boat" and boat.bank > 0.0:
		sound.one("thud", 1.3, 0.35 + 0.4 * power)
		return
	_blow_water(power)
	if power > 0.45:
		sound.one("splash", 1.15 - 0.3 * power, 0.55 + 0.45 * power)
	else:
		sound.one("plop", 0.8, 0.5 + 0.4 * power)


func _blow_water(power: float) -> void:
	splash.initial_velocity_max = 3.0 + 5.5 * power
	splash.scale_amount_max = 0.9 + 1.1 * power
	splash.restart()
	ring.position = Vector3(boat.pos.x, 0.22, boat.pos.y)
	ring.scale = Vector3.ONE * (2.6 + 3.4 * power)
	ring.set_meta("age", 0.0)
	ring.material_override.set_shader_parameter("power", randf())


func _bank() -> void:
	score += pending * combo
	if combo > 1:
		sound.one("bank", 1.0, 0.7)
		hud.say("Combo x%d" % combo, "+%d" % (pending * combo))
	radio.earn(pending * combo)
	pending = 0
	combo = 0


func _race(dt: float) -> void:
	if racing:
		race_time += dt
		ghost.record(race_time, boat)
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
		ghost.begin()
		ghost.record(0.0, boat)
	else:
		split = ghost.split(race_time)
		sound.one("gate", 1.0 if is_nan(split) else (1.19 if split < 0.0 else 0.84), 0.7)
	next_gate = (next_gate + 1) % Map.gates.size()


func _finish() -> void:
	ghost.finish(race_time, _key())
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
	sound.one("finish", 1.0 if better else 0.8)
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
	rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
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

	for side in [-1.0, 1.0]:
		var b: CPUParticles3D = spray.duplicate()
		b.emitting = false
		b.amount = 34
		b.lifetime = 0.55
		b.position = Vector3(side * 0.75, 0.12, -0.7)
		b.emission_box_extents = Vector3(0.08, 0.03, 0.7)
		b.spread = 20.0
		b.scale_amount_max = 1.0
		boat_node.add_child(b)
		bow.append(b)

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

	ring = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(2, 2)
	ring.mesh = flat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = RING
	ring.material_override = paint
	add_child(ring)

	arrow = Node3D.new()
	add_child(arrow)
	var tip := World.cyl(0.4, 1.3, 0.0)
	World.add(arrow, tip, World.material(Color(1.0, 0.60, 0.10), 1.0), Vector3.ZERO, Vector3(-PI * 0.5, 0, 0))


func _layout() -> void:
	var win := get_window()
	var is_tall := win.size.y > win.size.x
	win.content_scale_size = Vector2i(720, 1280) if is_tall else Vector2i(1280, 720)
	# Phones report very dense pixels: draw the 3D part at a size they can keep up with.
	get_viewport().scaling_3d_scale = maxf(clampf(1500.0 / maxf(win.size.x, win.size.y), 0.5, 1.0) * sharp, 0.35)
	var turned: bool = hud.tall != is_tall
	controls.size = get_viewport().get_visible_rect().size
	hud.layout(controls.size, is_tall)
	if turned and menu_open:
		_main_menu()
