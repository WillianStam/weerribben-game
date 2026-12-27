extends Node3D
## Animals to spot. Sail past quietly and they go on your nature card; the shy ones are gone when you come too fast.
## Ducks, coots, swans and herons come from birds.gd, the rest lives here and sits somewhere else every time.

const Map = preload("res://scripts/map.gd")
## name, where to look, what is true about it, from how far you see it (m), shy, how many there are, also in winter.
const KINDS := {
	"eend": {"name": "Wilde eend", "where": "Langs elke oever", "fact": "Het harde gekwaak komt van het vrouwtje.", "far": 22.0},
	"meerkoet": {"name": "Meerkoet", "where": "Dicht bij het riet", "fact": "Geen zwemvliezen, maar lobben aan zijn tenen.", "far": 22.0},
	"zwaan": {"name": "Knobbelzwaan", "where": "Altijd met zijn tweeën", "fact": "Blaast hij? Dan ben je te dichtbij.", "far": 36.0},
	"reiger": {"name": "Blauwe reiger", "where": "Stil aan de waterkant", "fact": "Staat doodstil tot er een vis voorbijkomt.", "far": 24.0},
	"ooievaar": {"name": "Ooievaar", "where": "In het natte weiland", "fact": "Heeft bijna geen stem en kleppert met zijn snavel.", "far": 34.0, "many": 4, "winter": true},
	"ijsvogel": {"name": "IJsvogel", "where": "Op een kale tak boven het water", "fact": "Duikt vanaf een tak zijn vis uit het water.", "far": 21.0, "shy": true, "many": 6, "winter": true},
	"otter": {"name": "Otter", "where": "Zwemt langs de kant", "fact": "Was uit Nederland verdwenen. Keerde in 2002 juist hier terug.", "far": 24.0, "shy": true, "many": 5, "winter": true},
	"ringslang": {"name": "Ringslang", "where": "Zwemt over, in de zomer", "fact": "Niet giftig. In het nauw speelt hij dat hij dood is.", "far": 18.0, "many": 5},
	"roerdomp": {"name": "Roerdomp", "where": "Rechtop tussen het riet", "fact": "Doet alsof hij riet is en klinkt als een misthoorn.", "far": 20.0, "shy": true, "many": 5, "winter": true},
	"ree": {"name": "Ree", "where": "Op de wal, bij rustig water", "fact": "Kan verrassend goed zwemmen.", "far": 34.0, "shy": true, "many": 4, "winter": true},
	"zeearend": {"name": "Zeearend", "where": "Cirkelt hoog boven het water", "fact": "Meer dan twee meter van vleugel tot vleugel.", "far": 60.0, "many": 2, "winter": true},
	"vuurvlinder": {"name": "Grote vuurvlinder", "where": "Bij bloemen langs het riet, in de zomer", "fact": "Komt in Nederland alleen in deze streek voor.", "far": 17.0, "many": 6},
}
const BIRD := {"drake": "eend", "hen": "eend", "chick": "eend", "coot": "meerkoet", "swan": "zwaan", "heron": "reiger"}
const QUIET := 13.0      # m/s: faster than this and the shy ones leave
const NEW := 1000
const AGAIN := 100

signal spotted(kind: String)
signal scared(kind: String)

var list: Array = []     # {kind, node, at, way, seen, gone, look, wings}
var _hush := 0.0
## One thing at a time: seconds before the next animal gets your attention.
var rest := 0.0
var _winter := false
## Somebody wants a picture: they are more on their guard.
var keen := false
## How long a frightened animal stays away then.
const AWAY := 20.0
## And how long it puts up with somebody who comes too fast.
const NERVE := 1.2


func setup() -> void:
	var n := Map.route.size()
	var k := 0
	for kind in KINDS:
		if not KINDS[kind].has("many"): continue
		var file := load("res://models/%s.glb" % kind)
		for i in KINDS[kind].many:
			k += 1
			var s := _place(kind, posmod(int((i + randf()) * n / KINDS[kind].many) + k * 7, n))
			# Rather far off than nowhere: you may sail everywhere.
			if s.is_empty(): s = _place(kind, posmod(k * 61, n), 100)
			if s.is_empty(): continue
			var node: Node3D = file.instantiate()
			add_child(node)
			node.position = Vector3(s.p.x, s.get("y", 0.0), s.p.y)
			node.rotation.y = s.yaw
			node.scale = Vector3.ONE * {"ijsvogel": 1.7, "otter": 1.25, "ringslang": 1.5, "roerdomp": 1.15, "zeearend": 1.8, "vuurvlinder": 2.4}.get(kind, 1.0)
			for m in node.find_children("*", "MeshInstance3D", true, false):
				m.visibility_range_end = 220.0 if kind == "zeearend" else 110.0
				if kind not in ["ree", "ooievaar"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			list.append({"kind": kind, "node": node, "at": s.p, "yaw": s.yaw, "seen": false, "gone": 0.0, "look": 0.0, "phase": randf() * TAU,
				"wings": [node.find_child("wing_l*", true, false), node.find_child("wing_r*", true, false)], "body": node.find_child("dier*", true, false)})


## Somewhere this animal could be, near point i of the lap. Empty if there is no such place.
func _place(kind: String, i: int, most := 0) -> Dictionary:
	for step in 150:
		var at := posmod(i + step * 3, Map.route.size())
		var r: Vector2 = Map.route[at]
		var d := (Map.route[(at + 2) % Map.route.size()] - r).normalized()
		if Map.near(r, "house").size() > 1 or not Map.bridge_at(r).is_empty() or list.any(func(q): return q.at.distance_to(r) < (45.0 if q.kind == kind else 20.0)): continue
		if kind == "zeearend": return {"p": r, "yaw": 0.0, "y": 21.0}
		for side in ([1.0, -1.0] if step % 2 else [-1.0, 1.0]):
			var out: Vector2 = Vector2(-d.y, d.x) * side
			# Not further off than you can see from the middle of the water.
			for f in range(2, most if most > 0 else mini(100, int(KINDS[kind].far * 1.5))):
				var p: Vector2 = r + out * f * 0.5
				var w := Map.water_distance(p)
				if kind in ["otter", "ringslang"]:
					if w > -2.6 and w < -1.4 and f > 3: return {"p": p, "yaw": atan2(-d.x, -d.y), "y": 0.02}
					continue
				if w > 18.0: break
				var fits := false
				match kind:
					"ijsvogel": fits = w > -0.15 and w < 0.35
					"roerdomp": fits = w > 0.1 and w < 0.7 and Map.cover(p, 0) > 0.45
					"vuurvlinder": fits = w > 0.0 and w < 2.0
					"ree": fits = w > 1.6 and w < 14.0 and Map.cover(p, 0) < 0.3
					"ooievaar": fits = w > 3.0 and w < 17.0 and Map.cover(p, 0) < 0.15 and Map.forest(p) < 0.1
				if fits and kind in ["ree", "ooievaar"] and not _open(r, p): continue
				if not fits or Map.road_distance(p) < (6.0 if kind == "ree" else 1.5): continue
				if (Map.near(p, "house") + Map.near(p, "block")).any(func(h): return Vector2(h[0], h[1]).distance_to(p) < maxf(h[3], h[4]) * 0.5 + 3.0): continue
				if Map.trees.any(func(t): return absf(t[0] - p.x) < 1.5 and absf(t[1] - p.y) < 1.5): continue
				# The kingfisher's branch reaches out over the water; the others look at you.
				var yaw := atan2(out.y, -out.x) if kind == "ijsvogel" else atan2(out.x, out.y) + (0.9 if kind in ["ree", "ooievaar"] else 0.0)
				return {"p": p, "yaw": yaw, "y": maxf(Map.ground(p), 0.1) if kind != "ijsvogel" else 0.25}
	return {}


## No reed in between, or you sail past without knowing.
func _open(from: Vector2, to: Vector2) -> bool:
	var steps := int(from.distance_to(to))
	for k in steps:
		var q := from.lerp(to, float(k) / steps)
		if Map.water_distance(q) > -1.5 and Map.cover(q, 0) > 0.12: return false
	return true


func winter(on: bool) -> void:
	_winter = on


## A new trip: everybody is back.
func reset() -> void:
	for a in list:
		a.gone = 0.0
		a.look = 0.0
		a.seen = false


## birds: the families of birds.gd. boat has a place, a speed and a direction.
var _beat := 0
var _saved := 0.0
func step(dt: float, boat, birds: Array) -> void:
	# Looking around four times as rarely sees just as much.
	_beat += 1
	_saved += dt
	if _beat % 4: return
	dt = _saved
	_saved = 0.0
	_hush = maxf(0.0, _hush - dt)
	rest = maxf(0.0, rest - dt)
	var ahead := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
	# With a camera, the one you have already seen can still take fright.
	if keen:
		for a in list:
			if a.gone <= 0.0:
				if a.node.visible: _flee(a, boat, ahead, dt)
				continue
			# With none of its kind left they come back when it has been quiet for a while, where you are not looking.
			if list.any(func(q): return q.kind == a.kind and q.gone <= 0.0): continue
			a.back = a.get("back", 0.0) + dt
			var to: Vector2 = a.at - boat.pos
			if a.back > AWAY and (to.length() > KINDS[a.kind].far * 1.3 or to.dot(ahead) < 0.0):
				a.gone = 0.0
				a.back = 0.0
	if rest > 0.0: return
	for g in birds:
		if g.get("seen", false) or not g.has("at"): continue
		var kind: String = BIRD[g.birds[0].kind]
		if _sees(boat, ahead, g.at, KINDS[kind].far):
			g.look = g.get("look", 0.0) + dt
			if g.look > 0.3:
				g.seen = true
				rest = 4.0
				spotted.emit(kind)
				return
	for a in list:
		if not a.node.visible or a.gone > 0.0 or a.seen: continue
		var far: float = KINDS[a.kind].far
		var at := Vector2(a.node.position.x, a.node.position.z)
		if not _sees(boat, ahead, at, far): continue
		if _flee(a, boat, ahead): continue
		a.look += dt
		if a.look > 0.35:
			a.seen = true
			rest = 4.0
			spotted.emit(a.kind)
			return


## Too fast for a shy one: from near by it leaves, from further off you do not get to see it.
func _flee(a: Dictionary, boat, ahead: Vector2, dt := 0.0) -> bool:
	if not KINDS[a.kind].has("shy") or boat.speed <= QUIET * (0.75 if keen else 1.7 if boat.type.has("oars") or boat.type.has("sail") else 1.0):
		a.nerve = 0.0
		return false
	var at := Vector2(a.node.position.x, a.node.position.z)
	var far: float = KINDS[a.kind].far
	if not _sees(boat, ahead, at, far): return false
	if at.distance_to(boat.pos) < far * 0.8:
		# With the camera out it first looks up: time enough to let go of the gas.
		if keen:
			a.nerve = a.get("nerve", 0.0) + dt
			if a.nerve < NERVE: return true
		a.gone = 0.01
		a.back = 0.0
		if _hush <= 0.0:
			_hush = 12.0
			scared.emit(a.kind)
	return true


func _sees(boat, ahead: Vector2, at: Vector2, far: float) -> bool:
	var to: Vector2 = at - boat.pos
	var d := to.length()
	return d < far and to.dot(ahead) > d * 0.15


func update(t: float, dt: float, me: Vector2) -> void:
	for a in list:
		var n: Node3D = a.node
		n.visible = a.gone < 3.0 and (KINDS[a.kind].has("winter") or not _winter) and a.at.distance_squared_to(me) < 48000.0
		if not n.visible: continue
		var p: float = t + a.phase
		if a.gone > 0.0: a.gone += dt
		match a.kind:
			"otter", "ringslang":
				# Along the bank and back again.
				var u := p * (0.16 if a.kind == "otter" else 0.12)
				var d := Vector2(-sin(a.yaw), -cos(a.yaw))
				var q: Vector2 = a.at + d * sin(u) * 6.0
				n.position = Vector3(q.x, Map.wave(q, t) + (0.02 if a.kind == "otter" else 0.0) - 1.2 * smoothstep(0.0, 0.7, a.gone), q.y)
				n.rotation = Vector3(0.05 * sin(p * 2.0) - 0.9 * smoothstep(0.0, 0.4, a.gone), a.yaw + (0.0 if cos(u) > 0.0 else PI) + (0.10 if a.kind == "otter" else 0.22) * sin(p * 5.0), 0)
			"zeearend":
				var u := p * 0.22
				n.position = Vector3(a.at.x + cos(u) * 24.0, 20.0 + 2.0 * sin(p * 0.3), a.at.y + sin(u) * 24.0)
				n.rotation = Vector3(0, PI - u, 0.22)
				_flap(a, 0.10 * sin(p * 2.2) + 0.25 * maxf(0.0, sin(p * 0.7) - 0.7) * sin(p * 9.0))
			"vuurvlinder":
				n.position = Vector3(a.at.x + 0.7 * sin(p * 0.9) + 0.25 * sin(p * 3.1), maxf(Map.ground(a.at), 0.1) + 1.25 + 0.28 * sin(p * 2.3), a.at.y + 0.7 * cos(p * 0.7))
				n.rotation = Vector3(0.9, a.yaw + 0.6 * sin(p * 0.5), 0)
				_flap(a, 0.35 + 0.75 * sin(p * 15.0))
			"ijsvogel":
				if a.gone > 0.0 and a.body:
					# A blue streak along the water.
					a.body.position = Vector3(6.0 * a.gone, 0.6 * sin(a.gone * 2.0) - 0.3 * a.gone, 14.0 * a.gone)
				elif a.body: a.body.position = Vector3.ZERO
				if a.gone <= 0.0: n.rotation.z = 0.02 * sin(p * 1.1)
			"roerdomp":
				# Sways along with the reed.
				n.rotation.z = 0.05 * sin(p * 1.2)
				n.position.y = maxf(Map.ground(a.at), 0.1) - 1.3 * smoothstep(0.0, 0.8, a.gone)
			"ree":
				if a.gone > 0.0:
					var away := -Vector2(Map.to_bank(a.at)) if Map.water_distance(a.at) < 0.0 else Vector2(a.at - Map.route[Map.nearest_route(a.at)]).normalized()
					var q: Vector2 = a.at + away * 8.0 * a.gone
					n.position = Vector3(q.x, maxf(Map.ground(q), 0.1) + 0.55 * absf(sin(a.gone * 7.0)), q.y)
					n.rotation.y = atan2(-away.x, -away.y)
				else:
					n.position = Vector3(a.at.x, maxf(Map.ground(a.at), 0.1), a.at.y)
					n.rotation.y = a.yaw


func _flap(a: Dictionary, k: float) -> void:
	if a.wings[0]: a.wings[0].rotation.z = -k
	if a.wings[1]: a.wings[1].rotation.z = k
