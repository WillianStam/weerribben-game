extends Node3D
## Modder, the dog on the bow. He waits on a bank until you come alongside, and from then on he sails along: ears in the
## wind, barking at whoever goes by. Throw a bottle and he jumps after it, and swims back to you along your own wake.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Craft = preload("res://scripts/craft.gd")
const Dress = preload("res://scripts/dress.gd")
const Book = preload("res://scripts/boek.gd")
const World = preload("res://scripts/world.gd")
const SIZE := 1.35
const NAME := "Modder"
const FETCH := 150

var main
## weg: nobody has met him yet. kant: waiting on the bank. boord: on the bow. sprong: in the air. zwem: after a bottle. terug: on his way back.
var state := "weg"
var pos := Vector2.ZERO
var _y := 0.0
var _yaw := 0.0
var _t := 0.0
var _clock := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _next := ""
var _goal := Vector2.ZERO
var _bark := 6.0
var _open := 0.0
var _shake := 0.0
var _wet := 0.0
var _look := 0.0
var _squash := 0.0
var _hinted := false
var _passed := false
var _what: Node3D
var _seek := 0.0
## Where on the lap he is waiting.
var near_at := 0
var _place := Vector3.ZERO
var _sit: Node3D
var _run: Node3D
var _head: Node3D
var _tail: Node3D
var _ears: Array = []
var _bottle: Node3D
var _cloth: Array = []


## The dog himself, also for the mirror in the shed: a holder with zit, loop, kop and staart.
static func make(holder: Node3D) -> Dictionary:
	var m: Node3D = load("res://models/hond.glb").instantiate()
	holder.add_child(m)
	m.scale = Vector3.ONE * SIZE
	var d := {"all": m, "sit": m.find_child("zit*", true, false), "run": m.find_child("loop*", true, false), "head": m.find_child("kop*", true, false), "tail": m.find_child("staart*", true, false), "ears": []}
	d.run.position = Vector3.ZERO
	d.run.visible = false
	for n in ["oor_l*", "oor_r*"]:
		var e: Node3D = m.find_child(n, true, false)
		var at: Vector3 = e.position - d.head.position
		e.get_parent().remove_child(e)
		d.head.add_child(e)
		e.owner = null
		e.position = at
		d.ears.append(e)
	return d


static func dye(d: Dictionary, c: Color) -> void:
	if d.get("dyed", Color.BLACK.inverted()) == c: return
	d.dyed = c
	for m in d.head.find_children("*", "MeshInstance3D", true, false) + ([d.head] if d.head is MeshInstance3D else []):
		for i in m.mesh.get_surface_count():
			var was: Material = m.mesh.surface_get_material(i)
			if was and was.resource_name.begins_with("doek"):
				var mine: StandardMaterial3D = was.duplicate()
				mine.albedo_color = c
				m.set_surface_override_material(i, mine)


static func known() -> bool: return bool(Book.open().get_value("last", "modder", false))
static func home() -> bool: return Dress.me.has("hond") and Dress.me.hond[0] == "thuis"


func setup() -> void:
	visible = false


func _build() -> void:
	if _sit: return
	var d := make(self)
	_sit = d.sit
	_run = d.run
	_head = d.head
	_tail = d.tail
	_ears = d.ears
	_cloth = [d]
	_bottle = Node3D.new()
	_head.add_child(_bottle)
	_bottle.position = Vector3(0, 0.075, -0.245)
	_bottle.rotation.z = PI * 0.5
	var glass := preload("res://scripts/namen.gd").glass()
	World.add(_bottle, World.cyl(0.035, 0.20, 0.030), glass, Vector3.ZERO)
	World.add(_bottle, World.cyl(0.026, 0.10, 0.015), glass, Vector3(0, 0.145, 0))
	_bottle.visible = false
	coat()


func coat() -> void:
	if _cloth and Dress.me.has("hond"): dye(_cloth[0], Dress.CLOTH[Dress.me.hond[1]])


## Where he may come along: your own boat, and nothing else on the bow that matters.
func welcome() -> bool:
	# Behind the boat too, once you know each other: then he sits looking back at you.
	return (main.mode == "boat" or main.mode == "board" and known()) and not main.duty.aboard and (main.game in ["vrij", "race", "jacht"] or on_the_job()) and Craft.BOATS.has(main.kind)


## A job in the story that is about him.
func on_the_job() -> bool: return main.game == "story" and main.story.now >= 0 and main.story.job.has("dog")


## For the story: he sits down on the next bank along the course.
func wait_ahead() -> bool:
	_build()
	coat()
	if not _wait_here(): return false
	state = "kant"
	visible = true
	_hinted = true
	_bottle.visible = false
	return true


func aboard() -> bool: return visible and state == "boord"


func reset() -> void:
	state = "weg"
	visible = false
	_hinted = false
	_smell = {}
	_sniff = _clock + 6.0
	_passed = false


## A bottle overboard: that is his.
## what: the one that was floating there already.
func fetch(at: Vector3, what: Node3D = null) -> void:
	if state != "boord" or not visible or main.mode == "board" or not (main.game == "vrij" or on_the_job()) or main.pursuit.on: return
	if Map.water_distance(Vector2(at.x, at.z)) > -0.6: return
	_goal = Vector2(at.x, at.z)
	_what = what
	_leap(Vector3(at.x, 0.0, at.z).move_toward(global_position, 3.0) if global_position.distance_to(at) > 4.0 else at, "zwem")
	main.life.shout.call_out("WOEF!", global_position + Vector3(0, 1.0, 0), self, 0.34)
	main.sound.one("blaf", randf_range(1.15, 1.3), 0.6)


func _leap(to: Vector3, then: String) -> void:
	_from = global_position
	_to = to
	_next = then
	_t = 0.0
	state = "sprong"


## His place on the bow, in the world.
func _seat() -> Transform3D:
	var duck: Vector3 = Craft.BOATS[main.kind].duck
	var at := duck + Vector3(0, 0, -0.12)
	var full = main.life.guests
	if full.state in ["in", "on"]:
		# A friend sits there already: right on the tip then.
		var seats: Array = full.seats()
		for i in mini(full._who.size(), seats.size()):
			if Vector2(seats[i][0].x - at.x, seats[i][0].z - at.z).length() < 0.62: at = Craft.BOATS[main.kind].mounts.boeg[0] + Vector3(0, -0.06, 0.04)
	_place = at if _place.distance_to(at) > 2.0 else _place.move_toward(at, 0.03)
	if main.mode == "board": return main.tow_node.global_transform * Transform3D(Basis(Vector3.UP, PI), _place)
	return main.body.global_transform * Transform3D(Basis.IDENTITY, _place)


## You came down behind the boat. A big one he finds worth a bark, a fall he finds terrible.
func saw(air: float) -> void:
	if main.mode != "board" or not aboard() or main.scene.on: return
	if air > 0.9 and _bark < 6.0 or air < 0.0: _woof(8.0)


## A bank a bit further along the lap, where there is room to come alongside: [where, how high, looking which way, where on the lap].
static func bank(main_, close := 62.0, away := 520.0) -> Array:
	var n: int = Map.route.size()
	for i in range(10, 180, 2):
		var a: Vector2 = Map.route[(main_.route_at + i) % n]
		var d: Vector2 = (Map.route[(main_.route_at + i + 2) % n] - a).normalized()
		for side in [1.0, -1.0]:
			var out: Vector2 = d.orthogonal() * side
			for k in 14:
				var p: Vector2 = a + out * float(k)
				var off := Map.water_distance(p)
				if off < 0.7: continue
				var far: float = p.distance_to(main_.boat.pos)
				# Mown grass behind a timber bank: in the reed nobody would see him.
				if off < 1.8 and k < 11 and far > close and far < away and Map._sample(p, 3) < 30.0 and Map.ground(p) < 1.0 and not Map.reeds(p) and Map.trees.all(func(q): return Vector2(q[0], q[1]).distance_squared_to(p) > 9.0):
					return [p, maxf(Map.ground(p), 0.35), atan2(out.x, out.y), (main_.route_at + i) % n]
				break
	return []


func _wait_here() -> bool:
	var there := bank(main)
	if there.is_empty(): return false
	pos = there[0]
	_y = there[1]
	_yaw = there[2]
	near_at = there[3]
	return true


## Does he dare? Now and then.
var _dares := 0.0
func brave() -> bool:
	if _clock < _dares: return false
	_dares = _clock + 9.0
	_woof(3.0)
	return randf() < 0.4


func update(dt: float) -> void:
	var boat = main.boat
	var ok: bool = main.started and welcome() and (on_the_job() or not (known() and home()))
	if not ok:
		if visible or state != "weg": reset()
		return
	_clock += dt
	if state == "weg":
		if known() and not on_the_job() or on_the_job() and main.story.job.type != "hond":
			_build()
			coat()
			state = "boord"
			_shake = 0.0
			_wet = 0.0
			visible = true
			_bottle.visible = false
		elif main.game == "vrij" and not main.lesson.on and not main.day.on and main.countdown <= 0.0 and _clock > _seek:
			# Looking along the banks is a lot of work: not every picture, where there is none.
			_seek = _clock + 20.0
			if not _wait_here(): return
			_build()
			state = "kant"
			visible = true
		else: return
	_bark -= dt
	_shake = maxf(0.0, _shake - dt)
	_wet = maxf(0.0, _wet - dt)
	var fast := smoothstep(6.0, 26.0, boat.speed) if state == "boord" else 0.0
	var turn := 0.0
	var wag := 0.35
	match state:
		"kant": wag = _on_bank(dt, boat)
		"boord":
			global_transform = _seat()
			pos = Vector2(global_position.x, global_position.z)
			turn = _watch(boat) if main.mode == "boat" else _watch_you(boat)
			wag = 0.15 + 0.45 * (1.0 - fast)
			_squash = lerpf(_squash, clampf(-0.10 * boat.vy, -0.25, 0.25) if boat.airborne and main.mode == "boat" else 0.0, 1.0 - exp(-9.0 * dt))
		"sprong":
			_t += dt / 0.62
			var end: Vector3 = _seat().origin if _next == "boord" else _to
			var p := _from.lerp(end, minf(_t, 1.0)) + Vector3.UP * 1.5 * sin(PI * minf(_t, 1.0))
			var way := end - _from
			if Vector2(way.x, way.z).length() > 0.3: _yaw = lerp_angle(_yaw, atan2(-way.x, -way.z), 1.0 - exp(-14.0 * dt))
			global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, 0.55 * cos(PI * minf(_t, 1.0))), p)
			if _t >= 1.0: _arrive()
		"zwem", "terug": _swim(dt, boat)
	_pose(dt, fast, turn, wag)


## Waiting for somebody with a boat. Gives back how hard he wags.
func _on_bank(dt: float, boat) -> float:
	var far: float = boat.pos.distance_to(pos)
	var to: Vector2 = boat.pos - pos
	if far < 60.0: _yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), 1.0 - exp(-3.0 * dt))
	global_transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3(pos.x, _y, pos.y))
	if far < 45.0 and _bark <= 0.0: _woof(2.6)
	if far < 38.0 and not _hinted:
		_hinted = true
		main.hud.say("Een hond op de kant", "Vaar rustig langs hem. Hij wil mee")
	if far < 30.0: _passed = true
	if far < 9.5 and boat.speed < 16.0 and not boat.airborne and not boat.on_land:
		Book.open().set_value("last", "modder", true)
		Book.keep()
		_leap(Vector3.ZERO, "boord")
	elif far > (75.0 if _passed else 600.0):
		# Sailed on: he runs ahead and is waiting at the next bank.
		var told := _hinted
		reset()
		_hinted = told
		_seek = _clock + 1.0
	return 1.0 if far < 30.0 else 0.4


func _arrive() -> void:
	if _next == "boord":
		var first: bool = _wet <= 0.0 and not _bottle.visible
		state = "boord"
		_squash = 0.22
		if _bottle.visible:
			_bottle.visible = false
			main.prizes.add("modder")
			main.story.fetched()
			main._on_event("%s: statiegeld!" % NAME, FETCH)
			_shake = 1.1
			main._drip(global_position + Vector3(0, 0.4, 0), 0.5)
			main.sound.one("splash", 1.8, 0.35)
		elif first:
			main.hud.say("%s vaart mee!" % NAME, "Gooi eens een flesje: tik in een sprong")
			main.sound.one("bank", 1.25, 0.8)
		return
	state = _next
	pos = Vector2(_to.x, _to.z)
	_wet = 30.0
	main._drip(Vector3(pos.x, 0.1, pos.y), 0.6)
	main.sound.one("splash", 1.35, 0.6)


func _swim(dt: float, boat) -> void:
	var to: Vector2 = _goal if state == "zwem" else boat.pos
	var far := pos.distance_to(to)
	var home_: float = pos.distance_to(boat.pos)
	if state == "zwem" and far < 0.7:
		state = "terug"
		_bottle.visible = true
		if _what and is_instance_valid(_what): _what.visible = false
		_what = null
		main.sound.one("plop", 1.3, 0.5)
		return
	if state == "terug" and far > 12.0:
		# Back along your own wake: that way he never gets lost in the canals.
		var trail: Array = main.life._crumbs
		var best := -1
		var least := 900.0
		for i in trail.size():
			var d: float = pos.distance_squared_to(trail[i][0])
			if d <= least:
				least = d
				best = i
		if best >= 0: to = trail[mini(best + 3, trail.size() - 1)][0]
	# The further you are, the harder he paddles. Nobody knows how he does it.
	var pace := 5.5 if state == "zwem" else clampf(maxf(4.0 + 0.62 * home_, boat.speed + 6.0), 6.0, 36.0)
	var way := to - pos
	if way.length() > 0.05:
		_yaw = lerp_angle(_yaw, atan2(-way.x, -way.y), 1.0 - exp(-7.0 * dt))
		pos += way.normalized() * minf(pace * dt, way.length())
	var dry := Map.water_distance(pos)
	var deep := Map.wave(pos, boat.time) - 0.40 * SIZE + 0.03 * sin(_clock * 9.0)
	_y = lerpf(_y if absf(_y - deep) < 3.0 else deep, Map.ground(pos) if dry > 0.0 else deep, 1.0 - exp(-9.0 * dt))
	global_transform = Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, 0.10 if dry <= 0.0 else 0.0), Vector3(pos.x, _y, pos.y))
	_open -= dt
	if _open <= 0.0 and dry <= 0.0 and home_ < 60.0:
		_open = 0.28 if pace > 12.0 else 0.5
		main._drip(Vector3(pos.x, 0.05, pos.y), clampf((pace - 6.0) / 30.0, 0.0, 0.8))
	if state == "terug" and home_ < 5.5 and boat.speed < 21.0 and not boat.airborne: _leap(Vector3.ZERO, "boord")
	elif home_ > 230.0:
		state = "boord"
		_bottle.visible = false


## His eyes on the one at the end of the rope.
func _watch_you(boat) -> float:
	var way: Vector2 = boat.pos - boat.tow_pos
	return clampf(angle_difference(boat.tow_yaw + PI, atan2(-way.x, -way.y)), -1.35, 1.35)


## Looks at whoever is close, and has an opinion about it.
func _watch(boat) -> float:
	var at := Vector2.INF
	var near := 26.0
	for b in main.life.traffic.near(boat.pos, near):
		var d: float = b.pos.distance_to(boat.pos)
		if d < near:
			near = d
			at = b.pos
	for u in main.pursuit.units:
		if u.visible and u.pos.distance_to(boat.pos) < near:
			near = u.pos.distance_to(boat.pos)
			at = u.pos
	var turn: float = -0.55 * boat.steer
	if _nose(boat):
		# He has it in his nose: he points, and he keeps quiet.
		var way: Vector2 = Vector2(_smell.node.position.x, _smell.node.position.z) - boat.pos
		return clampf(angle_difference(boat.yaw, atan2(-way.x, -way.y)), -1.6, 1.6)
	if at != Vector2.INF:
		var way: Vector2 = at - boat.pos
		turn = clampf(angle_difference(boat.yaw, atan2(-way.x, -way.y)), -1.35, 1.35)
		if near < 15.0 and _bark <= 0.0: _woof(randf_range(7.0, 13.0))
	return turn


## An animal that is not on your nature card yet: he smells it long before you see it.
var _smell := {}
var _sniff := 6.0
var _sniffed := 0.0
func _nose(boat) -> bool:
	if main.game != "vrij" or main.pursuit.on or main.day.on: return false
	var beat: float = _clock - _sniffed
	if not _smell.is_empty():
		var gone: bool = not is_instance_valid(_smell.node) or _smell.seen or _smell.gone > 0.0 or not _smell.node.visible
		if gone or Vector2(_smell.node.position.x, _smell.node.position.z).distance_to(boat.pos) > 95.0:
			_smell = {}
			_sniff = _clock + (25.0 if gone else 45.0)
		return not _smell.is_empty()
	if beat < 0.5 or _clock < _sniff: return false
	_sniffed = _clock
	var best := 78.0
	for a in main.life.nature.list:
		if a.seen or a.gone > 0.0 or not a.node.visible or a.kind == "zeearend" or main.prizes.counts.get("dier_" + a.kind, 0.0) >= 1.0: continue
		var way: Vector2 = Vector2(a.node.position.x, a.node.position.z) - boat.pos
		# Not what already lies behind you.
		if way.length() < best and way.normalized().dot(boat.dir(boat.yaw)) > 0.1:
			best = way.length()
			_smell = a
	if _smell.is_empty(): return false
	var to: Vector2 = Vector2(_smell.node.position.x, _smell.node.position.z) - boat.pos
	var off: float = angle_difference(boat.yaw, atan2(-to.x, -to.y))
	main.life.shout.call_out("Snuf snuf", global_position + Vector3(0, 1.0, 0), self, 0.34)
	main.hud.say("%s ruikt iets" % NAME, "%s, een meter of %d. Vaar rustig" % ["Recht vooruit" if absf(off) < 0.3 else "Links" if off > 0.0 else "Rechts", int(snappedf(best, 10.0))])
	main.sound.one("blaf", 1.75, 0.16)
	return true


func _woof(again: float) -> void:
	_bark = again
	_open = 0.35
	_squash = -0.10
	main.life.shout.call_out("WOEF!", global_position + Vector3(0, 1.0, 0), self, 2.4 if main.mode == "board" else 1.0 if state == "kant" else 0.34)
	main.sound.one("blaf", randf_range(1.1, 1.3), 0.5)


func _pose(dt: float, fast: float, turn: float, wag: float) -> void:
	var flat: bool = state in ["sprong", "zwem", "terug"]
	var wet: bool = state in ["zwem", "terug"] and Map.water_distance(pos) <= 0.0
	_sit.visible = not flat
	_run.visible = flat
	# Stretched out his head is further forward and lower.
	_head.position = Vector3(0, 0.535, -0.335) if flat else Vector3(0, 0.54, -0.04)
	_tail.position = Vector3(0, 0.42, 0.36) if flat else Vector3(0, 0.13, 0.26)
	# Always round by the front: the shortest way is sometimes over his back, and a neck does not do that.
	_look = lerpf(_look, wrapf(turn, -PI, PI), 1.0 - exp(-5.0 * dt))
	var shiver := sin(_clock * 46.0) * minf(_shake, 0.6)
	_head.rotation = Vector3(-0.10 + 0.05 * sin(_clock * 6.5) + 0.12 * fast if not flat else 0.0, _look, 0.7 * shiver)
	_sit.rotation.z = 0.28 * shiver
	_tail.rotation = Vector3(-0.9 if flat else 0.0, sin(_clock * (7.0 + 9.0 * wag)) * (0.25 + 0.6 * wag), 0)
	scale = Vector3.ONE
	_cloth[0].all.scale = Vector3(SIZE * (1.0 + 0.4 * _squash), SIZE * (1.0 - _squash), SIZE)
	if state != "boord": _squash = lerpf(_squash, 0.0, 1.0 - exp(-9.0 * dt))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var up := fast * (1.0 + 0.18 * sin(_clock * 19.0 + i)) + (0.8 if state == "sprong" else 0.0) + 0.5 * absf(shiver)
		_ears[i].rotation = Vector3(-0.5 * up, 0, s * (1.05 * up + (0.35 if wet else 0.0)))
