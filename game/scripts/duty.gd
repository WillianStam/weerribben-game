extends Node3D
## The chase the other way round: you are the water police. Stay close behind someone, or ram them, until they stop.
## Every arrest gives time for the next one.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const Chase = preload("res://scripts/chase.gd")
const Runner = preload("res://scripts/runner.gd")
const Pursuit = preload("res://scripts/pursuit.gd")
const TIME := 50.0
## The police boat: as fast as the console boat, but it turns in sooner.
const CRAFT := {"name": "Politieboot", "info": "", "bars": [1.0, 0.8, 0.4],
	"cruise": 24.0, "flow": 8.5, "accel": 10.5, "turn": 3.4, "quick": 9.0, "grip": 5.2, "lean": 0.36, "reeds": 0.76, "wake": 0.60, "tow": Vector3(0, 2.2, 1.6)}
const FISHER := {1: Color(0.42, 0.44, 0.40), 2: Color(0.22, 0.30, 0.20), 4: Color(0.62, 0.60, 0.57), 5: Color(0.80, 0.68, 0.42)}
## who: name, what they did, boat, clothes, colours, what they say when they stop, seconds between throws, how tough.
const CAST := {
	"siem": ["Siem Fuik", "Te veel fuiken, te weinig vergunning", "visser", "fisher", FISHER, "\"IK STOND STIL!\"", 0.0, 1.0],
	"gerrit": ["Gladde Gerrit", "Verkoopt groene zeep als paling", "punter", "man", {0: Color(0.80, 0.58, 0.42), 1: Color(0.30, 0.48, 0.26), 2: Color(0.26, 0.24, 0.22), 4: Color(0.20, 0.14, 0.10)}, "\"Hij glipte zelf in mijn emmer\"", 4.5, 1.0],
	"rinus": ["Rinus Reuring", "Reclame maken met luidsprekers", "console", "man", {0: Color(0.86, 0.56, 0.38), 1: Color(0.92, 0.90, 0.86), 2: Color(0.75, 0.20, 0.42), 4: Color(0.86, 0.70, 0.32), 3: Color(0.95, 0.94, 0.92)}, "\"Ik ken de burgemeester. Van gezicht.\"", 0.0, 1.15],
	"toerist": ["Verdwaalde toerist", "Huurboot drie jaar te laat terug", "boat", "man", {0: Color(0.90, 0.62, 0.52), 1: Color(0.92, 0.42, 0.16), 2: Color(0.76, 0.70, 0.55), 4: Color(0.62, 0.42, 0.20)}, "\"Is this Giethoorn?\"", 0.0, 0.8],
	"tukker": ["Tinus de Tukker", "Sliep en voer toch 80", "boat", "man", {0: Color(0.76, 0.54, 0.40), 1: Color(0.18, 0.30, 0.52), 2: Color(0.20, 0.20, 0.24), 4: Color(0.40, 0.38, 0.36)}, "\"Huh? Zijn we er al?\"", 0.0, 1.0],
	"bakker": ["Bakker Bram", "Oliebollen zonder keurmerk", "punter", "man", {0: Color(0.86, 0.64, 0.50), 1: Color(0.93, 0.92, 0.88), 2: Color(0.93, 0.92, 0.88), 4: Color(0.52, 0.34, 0.16)}, "\"Eentje proeven, agent?\"", 3.6, 1.1],
	"loes": ["Loes van de Gemeente", "Tweehonderd badeendjes. Gestolen.", "politieski", "man", {0: Color(0.84, 0.62, 0.48), 1: Color(0.20, 0.42, 0.40), 2: Color(0.16, 0.18, 0.24), 4: Color(0.34, 0.18, 0.10)}, "\"Ze dreven zonder vergunning!\"", 3.4, 1.7],
	"berta": ["Berta", "Koe. Geen vaarbewijs, wel haast.", "berta", "koe", {}, "\"Boe.\"", 4.2, 0.75],
	"schipper": ["De bleke schipper", "Vaart uit als de klok luidt", "punter", "man", {}, "\"Oeoe... au, mijn laken!\"", 0.0, 1.5],
	"barones": ["Barones van Beulake", "Zeilboot met tractormotor. Doet 90.", "zeilboot", "man", {0: Color(0.88, 0.68, 0.58), 1: Color(0.42, 0.16, 0.42), 2: Color(0.88, 0.86, 0.80), 4: Color(0.86, 0.84, 0.80)}, "\"Weet u wel wie mijn overgrootvader was?\"", 3.2, 1.6],
}

signal arrested(n: int)
signal over

var main: Node
## You sail the police boat: also in the menu, before it starts.
var aboard := false
var on := false
var count := 0
var left := 0.0
var points := 0
var grip := 0.0
var time := 0.0
var it: Node3D
var _who := ""
var _order: Array = []
var _solo := false
var _bump := 0.0
var _next := 0.0
var _slip := 0.0
var _old: Array = []
var _soap: Array = []
var _lamps: Array = []
var _mate: Node3D


func setup(new_main: Node) -> void:
	main = new_main


## The police boat for the player, with Wouter's crew.
func dress(m: Node3D, crew: Node3D) -> void:
	crew.helm("politie", m, "officer", Pursuit.COATS.merged({0: Color(0.80, 0.58, 0.44)}, true), false)
	_lamps = Chase.badge(m)
	_mate = Person.new()
	m.add_child(_mate)
	_mate.wear("officer", Pursuit.COATS.merged({0: Color(0.55, 0.36, 0.26)}, true))


## who: in which order; empty means everybody, by chance. solo: a job of the story keeps its own time.
func start(who := [], solo := false, from := 9) -> void:
	stop()
	on = true
	_solo = solo
	count = 0
	points = 0
	time = 0.0
	left = TIME
	_order = who.duplicate()
	if _order.is_empty():
		_order = CAST.keys()
		_order.erase("loes")
		_order.erase("schipper")
		_order.erase("barones")   # her mast does not fit under the bridges
		_order.shuffle()
		# Someone easy to begin with.
		_order.erase("toerist")
		_order.push_front("toerist")
	_send(from)


func stop() -> void:
	on = false
	grip = 0.0
	_next = 0.0
	_slip = 0.0
	if it: it.queue_free()
	it = null
	for r in _old: r.queue_free()
	_old.clear()
	for s in _soap: s.node.queue_free()
	_soap.clear()


func _send(ahead: int) -> void:
	_who = _order[count % _order.size()]
	var c: Array = CAST[_who]
	it = Runner.new()
	add_child(it)
	it.build(c[2], c[3], c[4])
	if _who == "schipper": it.haunt()
	it.name_ = c[0]
	it.line = c[5]
	it.sly = c[6]
	it.tough = c[7]
	it._wake.material_override = main.world._shader(World.WAKE)
	it.threw.connect(_drop)
	it.flee(main.route_at + ahead, 20.4 + minf(count * 0.6, 5.0) - (2.4 if _who == "berta" else 0.0) - 1.4 * main.story.mild())
	grip = 0.0
	main.hud.say(c[0], c[1])
	main.sound.one("beep", 1.3)
	if _who == "berta": main.sound.one("boe", 1.0, 0.9)


## What a cow leaves behind: a brown pancake in three layers.
func _pat(at: Vector2) -> void:
	var node := Node3D.new()
	add_child(node)
	node.position = Vector3(at.x, 0.10, at.y)
	for k in 3:
		var disc := World.cyl(1.9 - 0.55 * k, 0.16, 1.7 - 0.55 * k)
		World.add(node, disc, World.material(Color(0.13, 0.085, 0.03).lerp(Color(0.19, 0.14, 0.05), k * 0.5)), Vector3(0.14 * k, 0.11 * k, 0.10 * k), Vector3(0, k * 1.3, 0))
	_soap.append({"pos": at, "age": 0.0, "node": node, "pat": true})
	main.sound.one("plop", 0.6, 0.8)
	main.sound.one("boe", randf_range(0.95, 1.1), 0.7)


func _drop(at: Vector2) -> void:
	if _who == "berta":
		_pat(at)
		return
	var flat := PlaneMesh.new()
	flat.size = Vector2(5.4, 5.4)
	var node := World.add(self, flat, main.world._shader(Pursuit.SLICK), Vector3(at.x, 0.16, at.y))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soap.append({"pos": at, "age": 0.0, "node": node})
	main.sound.one("splash", 1.4, 0.4)


## Metres along the lap from you to them; less than zero when you are in front.
func ahead() -> float:
	var n := Map.route.size() * 4.0
	return fposmod(it.at - main.route_at * 4.0 + n * 0.5, n) - n * 0.5


func step(dt: float) -> void:
	if not on: return
	var boat = main.boat
	time += dt
	_bump = maxf(0.0, _bump - dt)
	for r in _old.duplicate():
		r.run(dt, 99.0, 0.0, 0.0)
		if r.pos.distance_to(boat.pos) > 140.0:
			r.queue_free()
			_old.erase(r)
	_slick(dt, boat)
	if not _solo:
		var was := ceili(left)
		left -= dt
		if left < 5.0 and ceili(left) < was and left > 0.0: main.sound.one("beep", 0.9)
		if left <= 0.0:
			on = false
			over.emit()
			return
	if _next > 0.0:
		_next -= dt
		if _next <= 0.0: _send(18)
		return
	if not it: return
	var gap: float = it.pos.distance_to(boat.pos)
	var way := Boat.dir(it.yaw)
	it.run(dt, gap, ahead(), clampf(way.cross(boat.pos - it.pos) / 3.0, -1.0, 1.0))
	if gap < 8.0 and boat.y < 1.8: grip += dt * lerpf(0.56, 0.10, smoothstep(3.0, 8.0, gap)) / it.tough
	else: grip -= dt * 0.06
	if gap < 2.9 and boat.y < 1.2 and _bump <= 0.0 and boat.immune <= 0.0:
		_bump = 1.0
		it.shove()
		boat.speed *= 0.93
		grip += 0.26 / it.tough
		main.shake = maxf(main.shake, 0.5)
		main.sound.one("thud", 1.15, 0.8)
	grip = clampf(grip, 0.0, 1.0)
	if grip >= 1.0: _arrest()
	elif gap > 150.0 or ahead() < -45.0:
		main.hud.say("Ontsnapt!", "%s zwaait nog even" % it.name_)
		it.queue_free()
		it = null
		_next = 1.2


func _arrest() -> void:
	count += 1
	it.halt()
	_old.append(it)
	var bonus := maxi(18 - count, 10)
	if not _solo: left += bonus
	points += 400 + 100 * count
	main._on_event("Aangehouden!", 400 + 100 * count)
	main.hud.say("%s aangehouden!" % it.name_, it.line + ("" if _solo else "   +%d s" % bonus))
	main.hud._message = 2.4
	main.sound.one("finish", 1.25, 0.7)
	if _who == "berta": main.sound.one("boe", 0.9, 1.0)
	it = null
	grip = 0.0
	_next = 2.2
	arrested.emit(count)


func _slick(dt: float, boat) -> void:
	_slip = maxf(0.0, _slip - dt)
	for s in _soap.duplicate():
		s.age += dt
		if s.age > 0.2 and _slip <= 0.0 and boat.y < 0.8 and boat.immune <= 0.0 and s.pos.distance_to(boat.pos) < 2.7:
			_slip = 1.5
			boat.speed *= 0.72
			boat.flow = 0.0
			boat.vel_yaw += [-0.22, 0.22].pick_random()
			main.shake = maxf(main.shake, 0.35)
			main.hud.say("Vlaai!" if s.has("pat") else "Glad!", "Spring eroverheen of stuur eromheen")
			main.sound.one("whoosh", 0.8)
		if s.age > 9.0:
			s.node.queue_free()
			_soap.erase(s)


func target():
	return it.pos if on and it else null


func siren() -> float:
	return 0.13 if on and aboard else 0.0


func update(dt: float, t: float, me: Vector3) -> void:
	if aboard:
		for i in _lamps.size(): _lamps[i].emission_energy_multiplier = (6.0 if fmod(t * 3.2 + i * 0.5, 1.0) < 0.5 else 0.2) if on or main.menu_open else 0.0
		if is_instance_valid(_mate):
			var lean: float = clampf(main.boat.steer, -1.0, 1.0)
			var close: bool = on and it != null and it.pos.distance_to(main.boat.pos) < 22.0
			var hip := Vector3(0.05 * lean, 1.05, 1.25)
			_mate.pose({"hip": hip, "turn": Vector3(-0.10, 0, -0.16 * lean), "bend": Vector3(-0.08, 0, -0.08 * lean), "look": Vector3(0.05, -0.3 * lean, 0), "fl": Vector3(-0.32, 0.30, 1.10), "fr": Vector3(0.32, 0.30, 1.35),
				"hl": Vector3(-0.24, 1.02, 0.95), "hr": hip + (Vector3(0.34 + 0.16 * sin(t * 6.0), 1.12, -0.15) if close else Vector3(0.24, 0.0, -0.30)), "pr": Vector3(0, 0, -1)}, dt, 9.0)
	if it: it.update(dt, t, me, 220.0)
	for r in _old: r.update(dt, t, me, 220.0)
	for s in _soap:
		if s.has("pat"):
			s.node.position.y = Map.wave(s.pos, t) + 0.10 - 0.5 * smoothstep(8.0, 9.0, s.age)
			continue
		s.node.material_override.set_shader_parameter("t", t)
		s.node.material_override.set_shader_parameter("age", s.age / 9.0)


func dots() -> Array:
	var out := []
	if it: out.append([it.pos, Color(1.0, 0.55, 0.13), 6.5])
	return out
