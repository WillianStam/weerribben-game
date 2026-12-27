extends Node3D
## Friends on a raft on the lake. Two of them sail round it in opposite directions; where they pass, their waves
## pile up into a peak. Come close and you get 45 seconds to score off those waves.

const Craft = preload("res://scripts/craft.gd")
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Crew = preload("res://scripts/crew.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
static var MID := Vector2(884, 216)
const RING := 27.0
const PACE := 13.0
const TIME := 45.0
const GOAL := 1500
const HUMP := "
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float high = 0.0;
varying vec3 w;
varying float r;
void vertex() {
	r = length(VERTEX.xz) / 3.4;
	float h = exp(-r * r);
	VERTEX.y = high * h - 0.10 * smoothstep(1.2, 2.0, r);
	NORMAL = normalize(vec3(VERTEX.x * high * h * 0.17, 1.0, VERTEX.z * high * h * 0.17));
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float n = texture(noise, w.xz * 0.30).r * 0.6 + texture(noise, w.xz * 0.95).r * 0.4;
	float foam = smoothstep(0.62, 0.40, r + n * 0.5 - 0.15) + smoothstep(0.10, 0.0, abs(r - 0.95 - n * 0.3)) * 0.6;
	ALBEDO = mix(vec3(0.05, 0.17, 0.18), vec3(0.88, 0.93, 0.92), clamp(foam, 0.0, 1.0));
	ROUGHNESS = 0.25;
	ALPHA = smoothstep(1.7, 1.2, r) * smoothstep(0.05, 0.35, high);
}
"

signal begun
signal ended(points: int, good: bool)

var left := 0.0
var points := 0
var _rest := 0.0
var _friends: Array = []
var _boats: Array = []
var _humps: Array = []
var _raft: Node3D
var _t := 0.0


func setup(noise: Texture2D) -> void:
	MID = {"belt": Vector2(884, 216), "beulaker": Vector2(-349, 542)}.get(Map.place, Vector2(90000, 90000))
	_raft = load("res://models/vlot.glb").instantiate()
	_raft.position = Vector3(MID.x, 0, MID.y)
	add_child(_raft)
	World.rough(_raft)
	for d in [["swimmer", Vector3(-0.55, 0.73, 1.25), true, Color(0.16, 0.45, 0.50)], ["woman", Vector3(0.20, 0.73, 1.25), true, Color(0.78, 0.35, 0.28)], ["tourist", Vector3(-1.0, 0.35, -1.0), false, Color(0.85, 0.70, 0.25)], ["swimmer", Vector3(0.6, 0.35, -1.3), false, Color(0.70, 0.20, 0.30)]]:
		var who := Person.new()
		_raft.add_child(who)
		who.wear(d[0], {1: d[3], 2: d[3].darkened(0.3) if d[0] == "swimmer" else Color(0.25, 0.32, 0.45), 4: [Color(0.40, 0.24, 0.12), Color(0.68, 0.52, 0.30)][_friends.size() % 2]})
		_friends.append([who, d[1], d[2]])
	var flags := Node3D.new()
	add_child(flags)
	for i in 2:
		var kind := "boat" if i == 0 else "console"
		var m: Node3D = load("res://models/%s.glb" % kind).instantiate()
		add_child(m)
		Craft.slim(m)
		var c := Crew.new()
		m.add_child(c)
		c.helm(kind, m, "skipper", {1: Color(0.20, 0.38, 0.62) if i == 0 else Color(0.32, 0.48, 0.22), 5: Color(0.15, 0.35, 0.60) if i == 0 else Color(0.80, 0.70, 0.20), 4: Color(0.62, 0.46, 0.26) if i == 0 else Color(0.18, 0.12, 0.08)})
		_boats.append({"node": m, "crew": c, "pos": Vector2.ZERO, "yaw": 0.0, "kind": kind})
		var flat := PlaneMesh.new()
		flat.size = Vector2(12, 12)
		flat.subdivide_width = 22
		flat.subdivide_depth = 22
		var paint := ShaderMaterial.new()
		paint.shader = Shader.new()
		paint.shader.code = HUMP
		paint.set_shader_parameter("noise", noise)
		var hump := World.add(self, flat, null, Vector3.ZERO)
		hump.material_override = paint
		hump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at := MID + Vector2(0, 1 if i == 0 else -1).rotated(0.6) * RING
		hump.position = Vector3(at.x, 0.05, at.y)
		_humps.append({"node": hump, "at": at, "high": 0.0})
		# Two flags show where the wave comes.
		for side in [-1.0, 1.0]:
			var q: Vector2 = at + (at - MID).normalized().orthogonal() * side * 5.5
			World.add(flags, World.cyl(0.05, 2.6), World.material(Color(0.95, 0.95, 0.92)), Vector3(q.x, 0.9, q.y))
			World.add(flags, World.box(0.8, 0.5, 0.03), World.material(Color(1.0, 0.45, 0.10)), Vector3(q.x + 0.4, 1.95, q.y))
	World.melt(flags)


func active() -> bool:
	return left > 0.0


func reset() -> void:
	left = 0.0
	_rest = 0.0


func step(dt: float, clock: float, me: Vector2, may: bool) -> void:
	_t = clock
	_rest = maxf(0.0, _rest - dt)
	var turn := TAU * RING / PACE
	var a := fposmod(clock, turn) / turn * TAU
	for i in 2:
		var b: Dictionary = _boats[i]
		var way := 1.0 if i == 0 else -1.0
		var r := RING + (2.6 if i == 0 else -2.6)
		var out := Vector2(0, 1).rotated(0.6 + a * way)
		b.pos = MID + out * r
		var d := out.orthogonal() * -way
		b.yaw = atan2(-d.x, -d.y)
		# They pass at 0 and half way round; just after that the wave stands up.
		var since := fposmod(a - (0.0 if i == 0 else PI), TAU) / TAU * turn
		_humps[i].high = 1.45 * smoothstep(0.15, 0.9, since) * (1.0 - smoothstep(3.6, 5.0, since))
	if left > 0.0:
		left -= dt
		if left <= 0.0:
			_rest = 40.0
			ended.emit(points, points >= GOAL)
	elif may and _rest <= 0.0 and me.distance_to(MID) < RING + 9.0:
		left = TIME
		points = 0
		begun.emit()


func bumps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for h in _humps:
		if h.high > 0.02: out.append(Vector4(h.at.x, h.at.y, 3.4, h.high))
	return out


func blocks() -> Array:
	var out := [[MID.x, MID.y, 0.0, 5.2, 4.2, 1.3, 900]]
	for i in 2: out.append([_boats[i].pos.x, _boats[i].pos.y, _boats[i].yaw, 1.9, 4.6, 1.3, 901 + i])
	return out


func update(dt: float, t: float, me: Vector3) -> void:
	var far := MID.distance_to(Vector2(me.x, me.z))
	visible = far < 260.0
	if not visible: return
	_raft.position.y = Map.wave(MID, t) * 0.6
	_raft.rotation = Vector3(0.012 * sin(t * 0.9), 0, 0.014 * sin(t * 1.1 + 1.0))
	for i in 2:
		var b: Dictionary = _boats[i]
		b.node.transform = Transform3D(Basis(Vector3.UP, b.yaw) * Basis(Vector3.BACK, -0.10 if i == 1 else 0.10) * Basis(Vector3.RIGHT, 0.05), Vector3(b.pos.x, Map.wave(b.pos, t) + 0.08, b.pos.y))
		if far < 120.0: b.crew.helm_pose(dt, {"steer": 0.35 if i == 1 else -0.35, "speed": 0.55, "cheer": left > 0.0 and fmod(t + i, 6.0) < 1.6})
		_humps[i].node.visible = _humps[i].high > 0.03
		_humps[i].node.material_override.set_shader_parameter("high", _humps[i].high)
	if far > 90.0: return
	for i in _friends.size():
		var who: MeshInstance3D = _friends[i][0]
		var at: Vector3 = _friends[i][1]
		var hop := absf(sin(t * 5.5 + i)) * (0.12 if left > 0.0 else 0.0)
		var up := 1.0 if left > 0.0 or far < 40.0 else 0.0
		var to := atan2(-(me.x - MID.x - at.x), -(me.z - MID.y - at.z))
		if _friends[i][2]:
			var look := clampf(angle_difference(0.0, to), -1.2, 1.2)
			who.pose({"hip": at + Vector3(0, 0.10, 0), "turn": Vector3(0.18, 0, 0), "fl": at + Vector3(-0.15, -0.30, -0.55), "fr": at + Vector3(0.15, -0.30, -0.50), "knee": Vector3(0, 0.7, -0.7), "look": Vector3(0, look, 0),
				"hl": at + Vector3(-0.20, 0.22, -0.35), "hr": at + Vector3(0.32, 1.12 if up > 0.0 else 0.25, -0.10 if up > 0.0 else -0.35) + Vector3(0.12 * sin(t * 8.0 + i) * up, 0, 0)}, dt, 9.0)
		else:
			var f := Basis(Vector3.UP, to)
			who.pose({"hip": at + Vector3(0, 0.92 + hop, 0), "turn": Vector3(0, to, 0), "fl": at + f * Vector3(-0.13, 0.08 + hop * 0.6, 0), "fr": at + f * Vector3(0.13, 0.08 + hop * 0.6, 0),
				"hl": at + f * Vector3(-0.34, 0.95 + 0.95 * up, -0.05 + 0.1 * sin(t * 7.0 + i)), "hr": at + f * Vector3(0.34, 0.95 + 0.95 * up, -0.05 - 0.1 * sin(t * 7.0 + i))}, dt, 9.0)
