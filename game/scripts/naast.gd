extends Node3D
## A friend on a second rope, a bit ahead of you, in the trick run behind the boat. They show you something, you do the same,
## they shout. Three in a row is worth more than one. Nobody ever learned a trick on this water in any other way.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Rider = preload("res://scripts/rider.gd")
const World = preload("res://scripts/world.gd")
const Crew = preload("res://scripts/crew.gd")
const Line = preload("res://scripts/line.gd")
const Feest = preload("res://scripts/feest.gd")
const Mate = preload("res://scripts/mate.gd")

const ROPE := 11.0
const ASK_TIME := 13.0
const DID := ["\"Zie je wel dat je het kan!\"", "\"Niet slecht voor een neef!\"", "\"Die had ik je geleerd!\"", "\"Hahaha! Nog een!\""]
const MISS := ["\"Hij is ook moeilijk.\"", "\"Kijk dan nog eens goed.\"", "\"Mijn beurt weer!\""]

var main: Node
var on := false
## "wacht" riding along, "toon" in the air with something to show, "jij" your turn
var state := ""
var key := ""
var done := 0
var asked := 0
var row := 0
var left := 0.0
var who := 0
var angle := 0.0
var y := 0.0
var _swing := 0.0
var _vy := 0.0
var _side := 1.0
var _t := 0.0
var _rest := 0.0
var _air := false
var _air_t := 0.0
var _air_all := 1.0
var _show := false
var _good := 0.0
## How many turns, and whether it goes wrong half way.
var _times := 1
var _fails := false
var _pos := Vector2.ZERO
var _was := Vector2.ZERO
var _was_y := 0.0
var _lean := 0.0
var _hold: Node3D
var _crew: Node3D
var _rope: MeshInstance3D
var _spray: CPUParticles3D
var _card: Control
var _rng := RandomNumberGenerator.new()


func setup(new_main: Node) -> void:
	main = new_main
	_rng.randomize()
	visible = false
	_hold = Node3D.new()
	add_child(_hold)
	_rope = World.add(self, ImmediateMesh.new(), World.material(Color(0.95, 0.80, 0.25), 0.2), Vector3.ZERO)
	_rope.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rope.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 40, 6000))
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	_card.draw.connect(_paint)
	main.hud.play_ui.add_child(_card)


func name_() -> String: return Mate.FRIENDS[who].name if who < Mate.FRIENDS.size() else "Wouter"


## With the same kind of board as you have, or there is nothing to copy.
func begin(friend := -1) -> void:
	stop()
	on = true
	visible = true
	who = _rng.randi() % Mate.FRIENDS.size()
	for i in Mate.FRIENDS.size():
		if Mate.FRIENDS[i].board == main.plank and (Mate.FRIENDS[who].board != main.plank or _rng.randf() < 0.5): who = i
	if friend >= 0: who = friend
	var m: Node3D = load("res://models/%s.glb" % main.plank).instantiate()
	m.position.y = 0.06 if main.plank != "band" else -0.02
	_hold.add_child(m)
	_crew = Crew.new()
	m.add_child(_crew)
	_crew.ride(main.plank)
	if who < Mate.FRIENDS.size(): Mate.dress(_crew.who, who)
	else: _crew.who.wear(main.scene.CAST.wouter[1], main.scene.CAST.wouter[2])
	if not _spray:
		_spray = main.spray.duplicate()
		_spray.amount = 36
		add_child(_spray)
	state = "wacht"
	_rest = 5.0
	done = 0
	asked = 0
	row = 0
	_side = 1.0
	angle = 0.0
	_swing = 0.0
	y = 0.0
	_air = false
	_good = 0.0
	_times = 1
	_fails = false
	_place()
	_was = _pos


func stop() -> void:
	on = false
	visible = false
	state = ""
	_card.visible = false
	for c in _hold.get_children(): c.queue_free()


func _place() -> void:
	var b = main.boat
	_pos = b.tow_pos - Boat.dir(b.tow_yaw + angle) * ROPE


func _surface() -> float:
	var b = main.boat
	var x := absf(sin(angle)) * ROPE
	var crest: float = 0.9 + ROPE / maxf(b.tow_speed, 6.0) * 1.9
	return maxf(Map.wave(_pos, b.time) * 0.6 + b.type.wake * exp(-pow((x - crest) / 0.6, 2.0)) * clampf(b.tow_speed / 14.0, 0.0, 1.0) + b.roller(_pos), Map.ramp(_pos))


func step(dt: float) -> void:
	if not on: return
	var b = main.boat
	_t += dt
	_good = maxf(0.0, _good - dt)
	_was = _pos
	_was_y = y
	# On the other side of the wake from you, so that you can always see them.
	if absf(b.angle) > 0.14 and signf(b.angle) == _side and not _air: _side = -_side
	# Upright there is less room beside you in the picture.
	var want := _side * ((0.22 + 0.06 * sin(_t * 1.1)) if main.hud.tall else (0.40 + 0.13 * sin(_t * 1.1)))
	# About to show something: to the middle, where you are looking.
	if main.hud.tall and state == "wacht" and _rest < 1.6: want = _side * 0.07
	if not _air: _swing = lerpf(_swing, clampf((want - angle) * 1.6, -0.62, 0.62), 1.0 - exp(-3.0 * dt))
	angle += _swing * dt
	_lean = lerpf(_lean, clampf(_swing * 1.5, -1.0, 1.0), 1.0 - exp(-6.0 * dt))
	_place()
	var s := _surface()
	if _air:
		_air_t += dt
		_vy -= Boat.GRAVITY * dt
		y += _vy * dt
		if y <= s:
			y = s
			_air = false
			main._drip(Vector3(_pos.x, 0.1, _pos.y), 0.5)
			if _show:
				_show = false
				_your_turn()
	elif s < y - 0.35: _hop(5.0)
	else: y = s
	_turn(dt)


## Whose turn it is.
func _turn(dt: float) -> void:
	var b = main.boat
	match state:
		"wacht":
			_rest -= dt
			if _rest <= 0.0 and not _air and b.tow_speed > 9.0 and b.immune <= 0.0:
				if main.race_time > main.run_time() - 9.0: _rest = 99.0
				else: _demo()
		"jij":
			left -= dt
			# Time does not run out in the middle of a jump.
			if left <= 0.0 and not b.airborne: _missed()


func _hop(up: float) -> void:
	_air = true
	_air_t = 0.0
	_air_all = 2.0 * up / Boat.GRAVITY
	_vy = up
	y += 0.03


## Everybody starts in the water, and is pulled out of it.
func _under() -> float: return main.down()


## First the simple ones; who can do those gets the rest.
func _demo() -> void:
	var keys: Array = Rider.BOARDS[main.plank].tricks.keys()
	var last := key
	while key == last: key = keys[_rng.randi() % (4 if done < 3 else keys.size())]
	state = "toon"
	_show = true
	_hop(7.6)
	main.sound.one("whoosh", 1.15, 0.6)
	main.hud.say("Kijk, %s!" % name_(), trick())


func trick() -> String: return Rider.BOARDS[main.plank].tricks[key][0]


func _your_turn() -> void:
	state = "jij"
	left = ASK_TIME
	main.hud._message = 0.0
	asked += 1
	main.sound.one("beep", 1.3, 0.5)


func _missed() -> void:
	state = "wacht"
	_rest = 2.5
	row = 0
	main.hud.say("Volgende keer beter", MISS[_rng.randi() % MISS.size()])


## You did something: was that it?
func saw(kind: String) -> void:
	if not on or state != "jij" or not kind.to_lower().ends_with(trick().to_lower()): return
	state = "wacht"
	_rest = 3.5
	done += 1
	row += 1
	_good = 2.0
	main.prizes.add("nadoen")
	main.life.shout.call_out(["Jaaaa!", "WHOEHOE!", "Nog zo een!"][_rng.randi() % 3], Vector3(_pos.x, y + 2.2, _pos.y))
	main._on_event("Nagedaan!" if row == 1 else "%d op rij nagedaan!" % row, 200 + 100 * mini(row, 5))
	main.hud.labels.sub.text = DID[_rng.randi() % DID.size()]


## Every picture.
func update(dt: float) -> void:
	if not on: return
	var b = main.boat
	visible = main.mode == "board"
	_card.visible = state == "jij" and main.started
	if _card.visible:
		var all: Vector2 = main.hud.play_ui.size
		_card.size = Vector2(300, 84)
		_card.position = Vector2((all.x - 300.0) * 0.5, 304.0 if main.hud.tall else 24.0)
		_card.queue_redraw()
	var f := Engine.get_physics_interpolation_fraction()
	var p := _was.lerp(_pos, f)
	var high := lerpf(_was_y, y, f)
	var from: Vector3 = main.tow_node.transform * ((b.type.tow as Vector3) + Vector3(0.18 * _side, 0, 0))
	var yaw: float = b.tow_yaw + angle * 0.35 - _swing * 0.5
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.42 * _lean)
	var doing := ""
	if _air and _show:
		var q: Array = Rider.BOARDS[main.plank].tricks[key]
		var axis: Vector3 = q[1]
		if axis.length() > 0.1: turn = turn * Basis(axis.normalized(), TAU * _times * smoothstep(0.08, 0.88, _air_t / _air_all) * (0.6 if _fails else 1.0))
		doing = key.get_slice("_", 0)
	# You both start in the water.
	var under: float = _under() if not _air else 0.0
	var w: Array = main.WAIT[main.plank]
	turn = turn * Basis(Vector3.RIGHT, w[0] * under)
	_hold.transform = Transform3D(turn, Vector3(p.x, high + 0.02 - w[1] * under, p.y))
	_spray.emitting = not _air and b.tow_speed > 7.0
	_spray.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, high + 0.05, p.y))
	_crew.ride_pose(dt, {"steer": -_lean, "edge": -_lean, "air": _air, "speed": clampf(b.tow_speed / 20.0, 0.0, 1.0), "trick": doing, "cheer": _good > 0.0, "down": under}, (_hold.transform.affine_inverse() * from).normalized())
	Line.lay(_rope.mesh, from, _crew.global_transform * _crew.tie(), 0.10 + (0.25 if _air else 0.0))


## What you have to do: which way to swipe, what it is called, and how long you have.
func _paint() -> void:
	var c := _card
	c.draw_style_box(Look.plate(Look.PAPER, 18, 0, 5, Look.WOOD), Rect2(Vector2.ZERO, c.size))
	main.hud.menus._arrow(c, key, Vector2(44, 40), 22.0, Look.ORANGE, 9.0)
	var f := Look.big()
	c.draw_string(Look.body(), Vector2(84, 30), "Nu jij! Spring en veeg", HORIZONTAL_ALIGNMENT_LEFT, 206, 18, Look.INK)
	var size := 28
	while f.get_string_size(tr(trick()), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 204.0: size -= 1
	c.draw_string(f, Vector2(84, 58), tr(trick()), HORIZONTAL_ALIGNMENT_LEFT, 206, size, Look.WOOD)
	c.draw_rect(Rect2(84, 66, 200, 7), Color(Look.INK, 0.15))
	c.draw_rect(Rect2(84, 66, 200 * clampf(left / ASK_TIME, 0.0, 1.0), 7), Look.TEAL if left > 4.0 else Look.ORANGE)
