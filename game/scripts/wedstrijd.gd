extends Node3D
## A sailing race on the lake: two laps round three buoys, against three friends in the same boat as yours. The first leg goes
## straight into the wind, so there you have to zigzag. They sail by the same wind as you do, and catch a gust now and then.

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const World = preload("res://scripts/world.gd")
const Rival = preload("res://scripts/rival.gd")
const Craft = preload("res://scripts/craft.gd")
const Book = preload("res://scripts/boek.gd")
const Zeil = preload("res://scripts/zeil.gd")

## The middle of the course. From here the first buoy lies so far into the wind, the second so far aside.
const MID := Vector2(760, 220)
const LONG := 115.0
const WIDE := 58.0
const LAPS := 2
## So close to a buoy is round it.
const ROUND := 15.0
## As close to the wind as they dare, in radians.
const CLOSE := 0.92
## Who, how fast next to you, how often they catch a gust, the colour of the boat, and what they say.
const CREW := [
	{"id": "krullie", "name": "Krullie", "pace": 0.940, "luck": 0.70, "paint": Color(0.80, 0.18, 0.14), "over": "Mijn wind!", "under": "Dat is MIJN boei!", "first": "\"Zeilen is gewoon beter kijken.\""},
	{"id": "lange", "name": "Lange", "pace": 0.905, "luck": 0.50, "paint": Color(0.94, 0.70, 0.12), "over": "Sorry, ik kan niet remmen!", "under": "Ga maar, hoor!", "first": "\"Heb ik gewonnen? Ik zat klem onder het zeil.\""},
	{"id": "slof", "name": "Slof", "pace": 0.865, "luck": 0.25, "paint": Color(0.20, 0.50, 0.24), "over": "Welke kant op is de wind?", "under": "Waren we al begonnen?", "first": "\"Ik ben alleen maar blijven zitten.\""},
]
## Once you have won twice she takes the place of the last one. She never zigzags. Nobody says the word engine.
const LADY := {"id": "barones", "name": "De barones", "pace": 0.865, "luck": 0.0, "paint": Color(0.40, 0.16, 0.42), "over": "Karakter, jongeman! Karakter!", "under": "Onbehoorlijk!", "first": "\"Een motor? Ik hoorde niets. U wel?\"", "motor": true}
const NOBLE := 2
## Her speed straight into the wind, as part of what the wind gives at best.
const TRACTOR := 0.60
const FASTER := 0.012        # for every time you won
const MOST := 5

var main: Node
var on := false
var time := 0.0
var leg := 0
var place := 1
var with_lady := false
var foes: Array = []
var spots: Array[Vector2] = []
var _buoys: Array = []
var _ring: MeshInstance3D
var _quiet := 0.0
var _in := 0                 # how many of them are home
var _over := 0.0


func setup(new_main: Node) -> void:
	main = new_main
	visible = false


static func wins() -> int: return int(Book.open().get_value("race", "zeil_winst", 0))
static func noble() -> bool: return wins() >= NOBLE
static func record() -> float: return Book.open().get_value("race", "zeil", 0.0)


## Lays the buoys, puts everybody at the start and gives back where you lie: [place, heading].
## lady: the baroness takes part. ease: how often you lost this in the story, or -1 for a race of your own.
func begin(lady := noble(), ease := -1) -> Array:
	stop()
	with_lady = lady
	on = true
	visible = true
	time = 0.0
	leg = 0
	_in = 0
	_over = 0.0
	_quiet = 4.0
	var w := Map.WIND.normalized()
	var side := w.orthogonal()
	spots = [MID - w * LONG, MID + side * WIDE, MID + w * LONG]
	if _buoys.is_empty():
		for i in 3:
			var n: Node3D = load("res://models/boei_%s.glb" % ["rood", "groen", "rood"][i]).instantiate()
			add_child(n)
			n.scale = Vector3.ONE * 2.1
			_buoys.append(n)
		var t := TorusMesh.new()
		t.inner_radius = ROUND - 0.5
		t.outer_radius = ROUND
		t.rings = 48
		t.ring_segments = 4
		var gold := World.material(Color(1.0, 0.74, 0.20))
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring = World.add(self, t, gold, Vector3.ZERO)
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3: _buoys[i].position = Vector3(spots[i].x, 0, spots[i].y)
	var way := -w.rotated(-0.8)
	var won: float = mini(wins(), MOST) if ease < 0 else -1.6 * ease
	for k in CREW.size():
		var c: Dictionary = LADY if k == CREW.size() - 1 and lady else CREW[k]
		var look: Array = main.scene.CAST[c.id]
		var r := Rival.new()
		add_child(r)
		r.build("jol", look[1], look[2])
		r._wake.material_override = main.world._shader(World.WAKE)
		var m: Node3D = r.body.get_child(0)
		Craft.paint(m, "jol", c.paint)
		Craft.slim(m, "jol")
		var rig := Zeil.new()
		rig.rig(m)
		# In front of you: you see what they do, and none of them is in your picture from behind.
		r.pos = spots[2] - w * 9.0 - side * 7.0 + way * [9.0, 14.0, 20.0][k] + way.orthogonal() * [-6.0, 5.0, -2.0][k]
		r.yaw = atan2(-way.x, -way.y)
		r.speed = 0.0
		foes.append({"r": r, "rig": rig, "who": c, "leg": 0, "tack": 1.0, "pace": c.pace + FASTER * won, "gust": 0.0, "lull": 5.0 + 2.0 * k, "boost": 0.0, "home": 0.0, "side": -1.0, "ahead": false, "t": k * 1.7, "up": 1.0, "heel": 0.0})
	return [spots[2] - w * 9.0 - side * 7.0, way]


func stop() -> void:
	on = false
	visible = false
	for f in foes: f.r.queue_free()
	foes.clear()


## Whether you are in front of her.
func beat_her() -> bool: return with_lady and order().find("Jij") < order().find(LADY.name)
func total() -> int: return LAPS * 3
func goal() -> Vector2: return spots[leg % 3]
func done() -> bool: return on and _over > 1.6
func stars() -> int: return maxi(0, 4 - place)


## How far it still is to the finish, straight from buoy to buoy.
func _left(at: Vector2, n: int) -> float:
	if n >= total(): return 0.0
	var far := at.distance_to(spots[n % 3])
	for i in range(n + 1, total()): far += spots[(i - 1) % 3].distance_to(spots[i % 3])
	return far


func step(dt: float, boat) -> void:
	if not on or main.countdown > 0.0: return
	_quiet = maxf(0.0, _quiet - dt)
	if _over > 0.0: _over += dt
	else: time += dt
	for f in foes: _sail(f, dt, boat)
	if _over <= 0.0 and boat.pos.distance_to(goal()) < ROUND:
		leg += 1
		if leg >= total():
			_over = 0.01
			place = 1 + _in
			main.sound.one("finish")
		else:
			main.sound.one("point", 0.9 + 0.06 * leg, 0.8)
			if leg == 3: main.hud.say("Nog een ronde!", "Je ligt %se" % ["eerst", "tweed", "derd", "vierd"][place - 1] if place > 1 else "Je ligt eerste")
	if _over > 0.0: return
	var mine := _left(boat.pos, leg)
	place = 1
	for f in foes:
		var ahead: bool = f.leg >= total() or _left(f.r.pos, f.leg) < mine
		if ahead: place += 1
		if ahead != f.ahead:
			f.ahead = ahead
			if _quiet <= 0.0 and time > 6.0 and f.r.pos.distance_to(boat.pos) < 26.0:
				_quiet = 5.0
				main.life.shout.call_out(f.who.over if ahead else f.who.under, Vector3(f.r.pos.x, 2.6, f.r.pos.y), f.r)


func _sail(f: Dictionary, dt: float, boat) -> void:
	var r: Node3D = f.r
	f.t += dt
	var w := Map.WIND.normalized()
	var to: Vector2 = (spots[f.leg % 3] if f.leg < total() else MID + w * 160.0 + w.orthogonal() * 30.0 * f.tack) - r.pos
	if f.leg < total() and to.length() < ROUND * 0.62:
		f.leg += 1
		if f.leg >= total() and f.home <= 0.0:
			_in += 1
			f.home = time + _over
		return
	var want := atan2(-to.x, -to.y)
	var into := atan2(w.x, w.y)
	var off := angle_difference(into, want)
	var tug: bool = f.who.has("motor") and absf(off) < CLOSE
	if absf(off) < CLOSE and not tug:
		# Too close to the wind: zigzag, wide at first and narrower towards the buoy.
		var aside := -to.dot(w.orthogonal())
		var room := 7.0 + 0.16 * to.length() + 3.0 * sin(f.t * 0.3)
		if aside * f.side > room: f.tack = -f.tack
		var go := Boat.dir(into + CLOSE * f.tack)
		# Which way that carries it, so that it turns on the right side.
		f.side = signf(go.dot(w.orthogonal()))
		if aside * f.side > room:
			f.tack = -f.tack
			f.side = -f.side
		want = into + CLOSE * f.tack
	# Not through each other.
	for g in foes:
		var d: Vector2 = r.pos - g.r.pos
		if g != f and d.length() < 7.0: r.pos += d.normalized() * 1.2 * dt
	f.gust = maxf(0.0, f.gust - dt)
	f.boost = maxf(0.0, f.boost - dt)
	f.lull -= dt
	if f.lull <= 0.0:
		f.lull = 10.0
		f.gust = 1.2
		if randf() < f.who.luck: f.boost = 2.6
	var turn := clampf(angle_difference(r.yaw, want) * 2.4, -1.5, 1.5) * dt
	r._face(r.yaw + turn / maxf(1.0 - exp(-6.0 * dt), 0.01), dt)
	var type: Dictionary = Boat.TYPES.jol
	var most: float = (type.cruise + 4.6) * (TRACTOR if tug else Boat.course(Map.WIND.dot(Boat.dir(r.yaw)))) * f.pace + (4.5 if f.boost > 0.0 else 0.0)
	if f.leg >= total(): most = 7.0
	r.speed = move_toward(r.speed, most, 5.5 * dt)
	var next: Vector2 = r.pos + Boat.dir(r.yaw) * r.speed * dt
	if Map.water_distance(next) < -2.0: r.pos = next
	else: r.pos += (MID - r.pos).normalized() * 3.0 * dt
	if boat.y < 1.2:
		var push: Vector2 = Rival.overlap(Rival.hull(boat), [r.pos, r.yaw, 0.9, 1.9])
		if push != Vector2.ZERO: r.pos += push * 0.6


func update(dt: float, boat) -> void:
	if not visible: return
	var me := Vector3(boat.pos.x, 1.0, boat.pos.y)
	var eye := Vector2(main.cam.global_position.x, main.cam.global_position.z)
	for f in foes:
		var r: Node3D = f.r
		var over := Map.WIND.dot(Boat.dir(r.yaw).orthogonal() * -1.0)
		if absf(over) > 0.08: f.up = -signf(over)
		var up: float = f.up
		var push := 1.0 if f.gust > 0.0 else 0.6 if f.boost > 0.0 else 0.0
		r.act = {"windward": up, "hang": maxf(push, 0.25), "cheer": f.leg >= total() and f.t > 0.0, "angry": false}
		r.update(dt, boat.time, me, 420.0)
		if not r.visible: continue
		# With the camera right in a sail you would see nothing but cloth.
		var gap: float = r.pos.distance_squared_to(eye)
		r.visible = gap > 16.0
		if f.rig.sail: f.rig.sail.visible = gap > 42.0
		f.rig.update(dt, {"yaw": r.yaw, "pos": r.pos, "y": 0.0, "time": boat.time + f.t, "windward": up, "gust": f.gust, "luff": 0.0 if not f.who.has("motor") else smoothstep(0.66, 0.90, -Map.WIND.normalized().dot(Boat.dir(r.yaw)))})
		f.heel = lerpf(f.heel, -over * 0.15 + up * 0.20 * push, 1.0 - exp(-4.0 * dt))
		r.body.rotate_object_local(Vector3.BACK, f.heel)
	for i in 3:
		var p: Vector2 = spots[i]
		_buoys[i].position.y = Map.wave(p, boat.time) * 0.8
		_buoys[i].rotation = Vector3(0.05 * sin(boat.time * 1.3 + i), 0, 0.05 * cos(boat.time * 1.1 + i))
	_ring.visible = _over <= 0.0
	_ring.position = Vector3(goal().x, 0.22, goal().y)
	var s := 1.0 + 0.015 * sin(boat.time * 4.0)
	_ring.scale = Vector3(s, 1.0, s)


func blocks(at: Vector2) -> Array:
	var out := []
	if on:
		for i in foes.size():
			var r: Node3D = foes[i].r
			if r.pos.distance_squared_to(at) < 600.0: out.append([r.pos.x, r.pos.y, r.yaw, 1.7, 5.0, 1.6, 980 + i])
	return out


func target() -> Variant: return goal() if on and _over <= 0.0 else null
func dots() -> Array: return foes.map(func(f): return [f.r.pos, f.who.paint, 6.0]) if on else []
func line() -> String: return "Plek %d van 4   Boei %d van %d" % [place, mini(leg + 1, total()), total()]


## The names in the order they came in, you among them; whoever is still out comes by how far it is.
func order() -> Array:
	var all := foes.map(func(f): return [f.home if f.home > 0.0 else 9000.0 + _left(f.r.pos, f.leg), f.who.name])
	all.append([time, "Jij"])
	all.sort_custom(func(a, b): return a[0] < b[0])
	return all.map(func(q): return q[1])


func says() -> String:
	for f in foes: if f.who.name == order()[0]: return f.who.first
	return "\"Jij had de goede wind. Alleen de goede wind.\""
