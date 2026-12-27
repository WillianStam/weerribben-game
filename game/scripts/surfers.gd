extends Node3D
## What the wind does with people on the open water: kite surfers who jump off nothing, wind surfers, and an old sailing
## barge with brown sails. You see them from far away, so the lake is never empty. Where everybody is follows from the
## clock alone, like the other traffic. Sail into a surfer and he lies in the water for a moment, and nobody is angry.

const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Mate = preload("res://scripts/mate.gd")
const WIND := Map.WIND
const ACROSS := Vector2(-0.50, 0.86)
## Beside these points of the lap: [point, kind, colour].
const WHERE := {
	"beulaker": [[40, "vlieger", "geel"], [75, "vlieger", "rood"], [110, "surf", "roze"], [145, "vlieger", "blauw"], [185, "vlieger", "geel"], [212, "vlieger", "rood"], [250, "surf", "groen"], [300, "vlieger", "blauw"], [345, "surf", "roze"], [385, "vlieger", "rood"], [430, "vlieger", "geel"], [545, "vlieger", "geel"], [585, "vlieger", "rood"], [620, "surf", "roze"], [655, "vlieger", "blauw"], [705, "vlieger", "geel"], [745, "surf", "groen"], [790, "vlieger", "rood"], [840, "surf", "roze"], [880, "vlieger", "blauw"]],
	"belt": [[452, "surf", "roze"], [560, "vlieger", "blauw"]],
	"zwartsluis": [[175, "surf", "groen"], [640, "vlieger", "rood"], [905, "surf", "roze"]],
}
const FAR := 42.0          # metres to and fro
const PACE := 0.21         # so that is nearly 9 m/s in the middle
const REST := 8.5          # seconds from jump to jump
const HANG := 2.4
## Kites are drawn bigger than they are: on a phone you have to see them from the other side of the lake.
const BIG := 1.7
const HIGH := 4.4
const SOAK := 4.5
## The barge: the middle and the size of its round, and how many seconds that takes.
const ROUND := Rect2(150, 150, 300, 180)
const LAP := 620.0
const BARGE := 985
## The white line a board leaves behind.
const FOAM := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 white = vec3(0.93, 0.97, 0.98);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, w.xz * 0.9).r * 0.6 + texture(noise, w.xz * 0.33).r * 0.4;
	float side = abs(UV.x * 2.0 - 1.0);
	float wide = 0.22 + 0.72 * UV.y;
	ALBEDO = white;
	ALPHA = (1.0 - smoothstep(wide - 0.22, wide, side)) * smoothstep(0.10 + 0.50 * UV.y, 0.55 + 0.2 * UV.y, n + 0.10) * (1.0 - UV.y * UV.y);
}
"
signal fell(kind: String, at: Vector3)
signal passed(kind: String, who: int)
signal together

var riders: Array = []
var barge := {}
## In the dark and in a storm everybody is at home.
var away := false
## The ones you have sailed close by in this job, and where on its round the barge began.
var met := {}
var _turned := 5.6
var _foam: ShaderMaterial


func setup(world: Node = null) -> void:
	if world: _foam = world._shader(FOAM)
	for w in WHERE.get(Map.place, []):
		if w[0] >= Map.route.size(): continue
		var c := _room(w[0])
		if c == Vector2.INF: continue
		riders.append({"id": riders.size(), "kind": w[1], "colour": w[2], "c": c, "pos": c, "yaw": 0.0, "go": 0.0, "y": 0.0, "down": 0.0, "at": c, "back": 1.0, "last": 99.0, "node": null, "seed": 3.1 * riders.size()})
	if Map.place == "beulaker": barge = {"pos": Vector2.ZERO, "yaw": 0.0, "node": null, "crew": [], "last": 99.0}
	step(0.0, 0.0, null)


## Room beside this point of the lap to go to and fro, away from everything that stands in the lake.
func _room(i: int) -> Vector2:
	var d: Vector2 = (Map.route[(i + 2) % Map.route.size()] - Map.route[i]).normalized().orthogonal()
	for far: float in ([26.0, -26.0, 46.0, -46.0, 65.0, -65.0, 90.0, -90.0] if i % 2 else [-26.0, 26.0, -46.0, 46.0, -65.0, 65.0, -90.0, 90.0]):
		var c: Vector2 = Map.route[i] + d * far
		var free := true
		for k in range(-6, 7):
			var q: Vector2 = c + ACROSS * k * (FAR + 6.0) / 6.0
			if Map.water_distance(q) > -9.0 or Map.ramps.any(func(r): return r.p.distance_to(q) < 14.0): free = false
		if free: return c
	return Vector2.INF


## boat: only when somebody is sailing.
func step(dt: float, clock: float, boat) -> void:
	for r in riders:
		var a: float = clock * PACE + r.seed
		var way: Vector2 = ACROSS * FAR * sin(a) + WIND * 7.0 * sin(2.0 * a)
		var run: Vector2 = (ACROSS * FAR * cos(a) + WIND * 14.0 * cos(2.0 * a)) * PACE
		r.go = cos(a)
		r.yaw = atan2(-run.x, -run.y)
		r.last += dt
		if r.down > 0.0:
			r.down -= dt
			if r.down <= 0.0: r.back = 0.0
			r.y = 0.0
			continue
		r.back = minf(1.0, r.back + dt / 5.0)
		r.pos = r.at.lerp(r.c + way, smoothstep(0.0, 1.0, r.back))
		var u: float = fposmod(clock + r.seed * 2.3, REST) / HANG
		r.y = HIGH * 4.0 * u * (1.0 - u) if r.kind == "vlieger" and u < 1.0 and absf(r.go) > 0.35 else 0.0
	if not barge.is_empty():
		var a := clock / LAP * TAU + _turned
		barge.pos = ROUND.position + Vector2(cos(a), sin(a)) * ROUND.size
		var run := Vector2(-sin(a), cos(a)) * ROUND.size
		barge.yaw = atan2(-run.x, -run.y)
		barge.last += dt
	if boat and not away: _look(boat)


## Close by, right into them, or both in the air at the same time.
func _look(boat) -> void:
	for r in riders:
		if r.down > 0.0: continue
		var far: float = r.pos.distance_squared_to(boat.pos)
		if far > 900.0: continue
		if far < 4.8 and absf(r.y - boat.y) < 1.5:
			r.down = SOAK
			r.at = r.pos
			r.last = 0.0
			fell.emit(r.kind, Vector3(r.pos.x, 0.2, r.pos.y))
		elif r.last < 8.0: continue
		elif r.y > 1.2 and boat.y > 0.9 and boat.airborne:
			r.last = 0.0
			together.emit()
		elif far < 49.0 and boat.speed > 12.0:
			r.last = 0.0
			passed.emit(r.kind, r.id)
	if not barge.is_empty() and barge.last > 20.0 and barge.pos.distance_squared_to(boat.pos) < 130.0 and boat.speed > 10.0:
		barge.last = 0.0
		passed.emit("tjalk", -1)


## On their way home: your five friends instead of the crew.
func board(friends: bool) -> void:
	if barge.is_empty() or barge.get("friends", false) == friends: return
	barge.friends = friends
	if barge.node: _crew()


## The nearest one you have not been to yet, or null.
func next(me: Vector2):
	var best = null
	var least := INF
	for r in riders:
		var far: float = r.pos.distance_squared_to(me)
		if not met.has(r.id) and r.down <= 0.0 and far < least:
			least = far
			best = r.pos
	return best


## Lets the barge sail past this place right now.
func meet(at: Vector2, clock: float) -> void:
	if barge.is_empty(): return
	var off := (at - ROUND.position) / ROUND.size
	_turned = off.angle() - clock / LAP * TAU
	step(0.0, clock, null)


## How far it is from here to the side of the barge.
func beside(me: Vector2) -> float:
	if barge.is_empty(): return INF
	var way := Vector2(-sin(barge.yaw), -cos(barge.yaw))
	return me.distance_to(Geometry2D.get_closest_point_to_segment(me, barge.pos - way * 7.0, barge.pos + way * 7.0))


func blocks(me: Vector2) -> Array:
	if away or barge.is_empty() or barge.pos.distance_squared_to(me) > 1200.0: return []
	return [[barge.pos.x, barge.pos.y, barge.yaw, 4.0, 16.6, 4.0, BARGE]]


func near(me: Vector2, reach: float) -> Array:
	if away: return []
	var out: Array = riders.filter(func(r): return r.pos.distance_squared_to(me) < reach * reach).map(func(r): return r.pos)
	if not barge.is_empty() and barge.pos.distance_squared_to(me) < reach * reach: out.append(barge.pos)
	return out


func _build(r: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	r.node = n
	r.board = load("res://models/%s.glb" % ("wakeboard" if r.kind == "vlieger" else "surf_" + r.colour)).instantiate()
	n.add_child(r.board)
	r.sail = r.board.find_child("sail*", true, false) if r.kind == "surf" else null
	if r.kind == "vlieger":
		r.kite = load("res://models/vlieger_%s.glb" % r.colour).instantiate()
		add_child(r.kite)
		r.up = Vector3(0, 1, 0)
	r.foam = MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(1.5, 8.0)
	r.foam.mesh = strip
	r.foam.material_override = _foam
	r.foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(r.foam)
	r.who = Person.new()
	n.add_child(r.who)
	var i: int = r.id
	r.who.wear("feest", {0: Traffic.SKINS[i % Traffic.SKINS.size()], 1: Color(0.13, 0.14, 0.17), 2: Color(0.13, 0.14, 0.17), 3: Color(0.9, 0.9, 0.9), 4: [Color(0.22, 0.14, 0.08), Color(0.78, 0.60, 0.32), Color(0.45, 0.22, 0.10)][i % 3], 5: [Color(0.95, 0.45, 0.10), Color(0.20, 0.55, 0.85), Color(0.90, 0.80, 0.15)][i % 3]},
		false, ["shades" if i % 2 else "eyes", ["crop", "long", "krul", "staart"][i % 4], "sleeves", "cuffs", "palms", "trousers", "feet", "vest"], 0)


func update(dt: float, t: float, me: Vector3) -> void:
	var flat := Vector2(me.x, me.z)
	for r in riders:
		var gap: float = r.pos.distance_to(flat)
		var seen: bool = gap < 420.0 and not away
		if not seen:
			if r.node:
				r.node.visible = false
				r.foam.visible = false
				if r.kind == "vlieger": r.kite.visible = false
			continue
		# One new one at a time, so nothing stutters.
		if not r.node:
			_build(r)
			break
		r.node.visible = gap < 260.0
		r.foam.visible = gap < 160.0 and r.down <= 0.0 and r.y < 0.15 and absf(r.go) > 0.25
		if r.foam.visible:
			var back: Vector2 = r.pos + Vector2(sin(r.yaw), cos(r.yaw)) * 4.2
			r.foam.position = Vector3(back.x, 0.8 * Map.wave(back, t) + 0.17, back.y)
			r.foam.rotation.y = r.yaw
		if r.kind == "vlieger": _kite(r, dt, t, gap)
		else: _surf(r, dt, t, gap)
	if barge.is_empty(): return
	var far: float = barge.pos.distance_to(flat)
	if far > 520.0 or away:
		if barge.node: barge.node.visible = false
		return
	if not barge.node: _barge()
	var n: Node3D = barge.node
	n.visible = true
	n.position = Vector3(barge.pos.x, 0.5 * Map.wave(barge.pos, t) + 0.05, barge.pos.y)
	var over := WIND.dot(Vector2(cos(barge.yaw), -sin(barge.yaw)))
	var behind := WIND.dot(Vector2(-sin(barge.yaw), -cos(barge.yaw)))
	n.rotation = Vector3(0.012 * sin(t * 0.7), barge.yaw, -0.07 * over + 0.012 * sin(t * 0.9))
	# The big sail hangs to leeward: far out before the wind, close in against it.
	var want := clampf(over * 4.0, -1.0, 1.0) * lerpf(0.25, 1.05, 0.5 + 0.5 * behind) - 0.30
	barge.sail.rotation.y = lerp_angle(barge.sail.rotation.y, want + 0.015 * sin(t * 1.3), 1.0 - exp(-0.8 * dt))
	for c in barge.crew:
		c.who.visible = far < 85.0
		if not c.who.visible: continue
		var hi: float = 1.0 if barge.last < 6.0 or fmod(t + c.k * 3.0, 14.0) < 2.5 else 0.0
		var p := {"hip": Vector3(0, 0.92, 0), "hl": Vector3(-0.30, 0.98, -0.18), "hr": Vector3(0.30, 0.98, -0.18).lerp(Vector3(0.36 + 0.12 * sin(t * 8.0), 1.90, -0.1), hi)}
		if c.k == 0: p.hl = Vector3(-0.12, 1.02, -0.42)
		c.who.pose(p, dt, 8.0)


func _barge() -> void:
	var n: Node3D = load("res://models/tjalk.glb").instantiate()
	add_child(n)
	World.rough(n)
	barge.node = n
	barge.sail = n.find_child("sail*", true, false)
	_crew()


## The skipper at the helm, and whoever sails along.
func _crew() -> void:
	for c in barge.crew: c.who.queue_free()
	barge.crew.clear()
	var friends: bool = barge.get("friends", false)
	for k in 6 if friends else 3:
		var who := Person.new()
		barge.node.add_child(who)
		if friends and k > 0: Mate.dress(who, k - 1, true)
		else: who.wear(["man", "woman", "man"][k], {0: Traffic.SKINS[k], 1: [Color(0.16, 0.24, 0.40), Color(0.72, 0.20, 0.16), Color(0.85, 0.82, 0.74)][k], 2: Color(0.22, 0.22, 0.26), 4: [Color(0.75, 0.73, 0.70), Color(0.40, 0.24, 0.12), Color(0.85, 0.66, 0.36)][k]})
		who.position = [Vector3(0.2, 1.14, 6.75), Vector3(-0.8, 0.86, -5.6), Vector3(0.75, 0.86, -6.3), Vector3(0.0, 0.86, -5.0), Vector3(-1.62, 0.95, 1.6), Vector3(1.62, 0.95, 0.4)][k]
		who.rotation.y = [0.0, 0.7, -0.6, 0.1, PI * 0.5, -PI * 0.5][k]
		barge.crew.append({"who": who, "k": k})


## Leaning back against the pull, the kite ahead in the wind, and now and then very high.
func _kite(r: Dictionary, dt: float, t: float, gap: float) -> void:
	var n: Node3D = r.node
	var wind := Vector3(WIND.x, 0, WIND.y)
	var side := Vector3(ACROSS.x, 0, ACROSS.y)
	var wet: bool = r.down > 0.0
	var sea: float = Map.wave(r.pos, t) * 0.8
	n.position = Vector3(r.pos.x, sea + r.y, r.pos.y)
	n.rotation = Vector3(0, atan2(-WIND.x, -WIND.y), 0)
	var lean: float = 0.0 if wet else 0.42 * clampf(absf(r.go) * 2.0, 0.3, 1.0) * (0.3 if r.y > 0.4 else 1.0)
	r.board.rotation = Vector3(0, PI * 0.5 + (0.22 if r.go > 0.0 else -0.22), 0)
	r.board.position = Vector3(0, 0.05, 0) if not wet else Vector3(0.9, 0.04, -0.6)
	r.who.visible = gap < 130.0
	r.board.visible = gap < 130.0
	var hand := Vector3(0, 1.18, -0.42)
	if r.who.visible:
		var p := {}
		if wet:
			p = {"hip": Vector3(0, -0.42, 0), "hl": Vector3(-0.42, 0.75 + 0.1 * sin(t * 7.0), -0.1), "hr": Vector3(0.42, 0.75 - 0.1 * sin(t * 7.0), -0.1), "fl": Vector3(-0.15, -1.2, 0.1), "fr": Vector3(0.15, -1.2, 0.1)}
		elif r.y > 0.4: p = {"hip": Vector3(0, 0.80, 0.0), "fl": Vector3(-0.27, 0.16, -0.05), "fr": Vector3(0.27, 0.16, -0.05), "knee": Vector3(0, 0.8, -0.6), "hl": Vector3(-0.20, 1.55, -0.30), "hr": Vector3(0.20, 1.55, -0.30)}
		else: p = {"hip": Vector3(0, 0.72 + 0.03 * sin(t * 5.0 + r.id), 0.05), "fl": Vector3(-0.29, 0.08, -0.05), "fr": Vector3(0.29, 0.08, -0.05), "knee": Vector3(0, 0.6, -0.6), "hl": Vector3(-0.20, 1.12, -0.45), "hr": Vector3(0.20, 1.12, -0.45)}
		r.who.transform = Transform3D(Basis(Vector3.RIGHT, lean), Vector3(0, 0.03, 0))
		r.who.pose(p, dt, 9.0)
	hand = Basis(Vector3.RIGHT, lean) * (Vector3(0, 1.55, -0.30) if r.y > 0.4 else Vector3(0, 0.75, -0.2) if wet else hand)
	# Low in the wind while he races, straight up in a jump or when he lies in the water.
	var pull: Vector3 = (wind * 0.75 + Vector3.UP * 0.85 + side * 0.55 * clampf(r.go * 1.6, -1.0, 1.0)).normalized()
	if r.y > 0.4 or wet: pull = (wind * 0.25 + Vector3.UP).normalized()
	r.up = r.up.slerp(pull, 1.0 - exp(-1.8 * dt)).normalized()
	var y: Vector3 = r.up
	var lead := (Vector3.UP * 0.6 + side * clampf(r.go * 2.0, -1.0, 1.0) - wind * 0.3)
	lead = (lead - y * lead.dot(y)).normalized()
	var x := lead.cross(y)
	r.kite.visible = true
	r.kite.transform = Transform3D(Basis(x, y, -lead).orthonormalized().scaled(Vector3.ONE * BIG), n.transform * hand)


## Standing beside the mast, hanging on the boom.
func _surf(r: Dictionary, dt: float, t: float, gap: float) -> void:
	var n: Node3D = r.node
	var wet: bool = r.down > 0.0
	var lee := signf(WIND.dot(Vector2(cos(r.yaw), -sin(r.yaw))))
	r.lee = move_toward(r.get("lee", lee), lee, 1.6 * dt)
	n.position = Vector3(r.pos.x, Map.wave(r.pos, t) * 0.8 + 0.02, r.pos.y)
	n.rotation = Vector3(0.02 * sin(t * 2.1 + r.id), r.yaw, -0.05 * r.lee)
	if r.sail:
		# In the water the sail lies flat beside him.
		r.fall = move_toward(r.get("fall", 0.0), 1.0 if wet else 0.0, dt * (3.0 if wet else 0.6))
		r.sail.rotation = Vector3(0, 0.50 * r.lee, 0.16 * r.lee - 1.45 * r.lee * r.fall)
	r.who.visible = gap < 130.0
	if not r.who.visible: return
	var p := {"hip": Vector3(0, 0.80, 0.14), "fl": Vector3(-0.30, 0.06, -0.16), "fr": Vector3(0.34, 0.06, -0.12), "knee": Vector3(0, 0.6, -0.7), "hl": Vector3(-0.30, 1.30, -0.50), "hr": Vector3(0.30, 1.30, -0.50)}
	var at := Vector3(-0.42 * r.lee, 0.10, 0.62)
	var back := 0.30 + 0.05 * sin(t * 1.7 + r.id)
	if r.fall > 0.3:
		p = {"hip": Vector3(0, -0.40, 0), "hl": Vector3(-0.42, 0.80, -0.1), "hr": Vector3(0.42, 0.80 + 0.1 * sin(t * 7.0), -0.1), "fl": Vector3(-0.15, -1.2, 0.1), "fr": Vector3(0.15, -1.2, 0.1)}
		at.x = -1.1 * r.lee
		back = 0.0
	r.who.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 * (1.0 if lee > 0.0 else -1.0)) * Basis(Vector3.RIGHT, back), at)
	r.who.pose(p, dt, 9.0)
