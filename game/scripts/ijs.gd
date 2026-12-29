extends Node3D
## Ice on the ditches in winter: floes from bank to bank. Your bow breaks them up, they shove aside, tilt and drift off.
## A hop over them is allowed as well; landing on them cracks just as nicely.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const EVERY := 24          # points of the lap between two fields
const GAP := 1.95          # metres from one floe to the next
const MOST := 26           # floes in a field
const NEAR := 45.0

signal broke(first: bool)

var on := false
## Every field: its middle, its floes and whether you went through it. Floe: place, speed, turn, spin, tilt, size.
var fields: Array = []
var _many: MultiMesh
var _rest := 0.0
var _beat := 0


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var n := Map.route.size()
	for i in range(10, n - 8, EVERY):
		for k in 10:
			var at := i + k
			var p := Map.route[at % n]
			var half := -Map.water_distance(p)
			if half < 2.0 or half > 7.5 or not Map.near(p, "ramp").is_empty() or not Map.near(p, "log").is_empty() or not Map.bridge_at(p).is_empty(): continue
			var d := (Map.route[(at + 1) % n] - Map.route[at - 1]).normalized()
			var o := d.orthogonal()
			var floes := []
			for row in 3:
				for col in range(-6, 7):
					var q: Vector2 = p + d * (row - 1) * GAP * 0.88 + o * (col + 0.5 * (row % 2)) * GAP
					if floes.size() >= MOST or Map.water_distance(q) > -0.7: continue
					if (Map.near(q, "block") + Map.near(q, "house")).any(func(h): return Vector2(h[0], h[1]).distance_to(q) < maxf(h[3], h[4]) * 0.5 + 0.8): continue
					floes.append({"p": q, "home": q, "v": Vector2.ZERO, "yaw": rng.randf() * TAU, "spin": 0.0, "tilt": 0.0, "size": rng.randf_range(0.90, 1.16), "ph": rng.randf() * TAU})
			if floes.size() < 5: continue
			fields.append({"p": p, "floes": floes, "done": false, "still": false, "first": 0})
			break
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.mesh = _plate()
	var all := 0
	for f in fields:
		f.first = all
		all += f.floes.size()
	_many.instance_count = all
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.material_override = get_parent()._shader(ICE)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3000, -5, -3000), Vector3(6000, 20, 6000))
	add_child(node)


## Cloudy ice with bubbles and cracks in it, and a dusting of snow that the wind left lying on one side.
const ICE := "
shader_type spatial;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying flat vec2 own;
void vertex() {
	at = VERTEX;
	own = vec2(fract(float(INSTANCE_ID) * 0.377), fract(float(INSTANCE_ID) * 0.619)) * 7.0;
}
void fragment() {
	vec2 p = at.xz * 0.16 + own;
	float soft = texture(noise, p).r;
	float a = texture(noise, p * 1.7 + 0.3).r;
	float b = texture(noise, p.yx * 1.5 + 0.6).r;
	float crack = smoothstep(0.022, 0.0, abs(a - b)) * smoothstep(0.35, 0.60, soft);
	float edge = length(at.xz);
	vec3 ice = mix(vec3(0.20, 0.37, 0.44), vec3(0.38, 0.52, 0.58), soft);
	ice = mix(ice, vec3(0.62, 0.70, 0.74), crack * 0.8 + 0.35 * smoothstep(0.84, 1.02, edge));
	float snowy = smoothstep(0.46, 0.60, soft * 0.6 + a * 0.4 + 0.10 * at.x);
	vec3 top = mix(ice, vec3(0.46, 0.50, 0.56) * (0.85 + 0.3 * b), snowy);
	float side = step(COLOR.r, 0.75);
	ALBEDO = mix(top, vec3(0.16, 0.36, 0.44), side);
	ROUGHNESS = mix(0.18, 0.9, snowy * (1.0 - side));
	SPECULAR = 0.5;
}
"


## An uneven slab: a lighter top, a blue rim.
static func _plate() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for k in 7:
		var a := TAU * k / 7.0
		var r: float = [1.10, 0.94, 1.16, 1.0, 1.12, 0.90, 1.05][k]
		rim.append(Vector3(cos(a) * r, 0, sin(a) * r))
	var up := Vector3(0, 0.09, 0)
	for k in 7:
		var a: Vector3 = rim[k]
		var b: Vector3 = rim[(k + 1) % 7]
		for v in [[up, Color(1, 1, 1)], [a * 0.93 + up, Color(0.94, 0.98, 1)], [b * 0.93 + up, Color(0.94, 0.98, 1)]]:
			st.set_normal(Vector3.UP)
			st.set_color(v[1])
			st.add_vertex(v[0])
		var side := (a + b).normalized()
		for v in [a * 0.93 + up, a - up, b - up, a * 0.93 + up, b - up, b * 0.93 + up]:
			st.set_normal((side + Vector3.UP * 0.6).normalized())
			st.set_color(Color(0.56, 0.78, 0.92))
			st.add_vertex(v)
	st.index()
	return st.commit()


func show_up(yes: bool) -> void:
	on = yes
	visible = yes
	if not yes: return
	if not _many: _build()
	for f in fields: _heal(f)


## Frozen over again.
func _heal(f: Dictionary) -> void:
	f.done = false
	f.still = false
	for q in f.floes:
		q.p = q.home
		q.v = Vector2.ZERO
		q.spin = 0.0
		q.tilt = 0.0


func step(dt: float, boat) -> void:
	if not on: return
	_rest = maxf(0.0, _rest - dt)
	for f in fields:
		var far: float = f.p.distance_squared_to(boat.pos)
		if far > NEAR * NEAR:
			if f.done and far > 160.0 * 160.0: _heal(f)
			continue
		# Still whole and out of reach of the bow: nothing happens there.
		if not f.done and far > 169.0: continue
		var ahead := Vector2(-sin(boat.yaw), -cos(boat.yaw))
		for q in f.floes:
			var to: Vector2 = q.p - boat.pos
			var along := to.dot(ahead)
			var aside := to.dot(ahead.orthogonal())
			if boat.y < 0.5 and absf(along) < 3.2 and absf(aside) < 1.75:
				var push: float = 0.8 + boat.speed * 0.16
				q.v = ahead.orthogonal() * (1.0 if aside >= 0.0 else -1.0) * push + ahead * push * 0.45
				q.spin = (1.0 if aside >= 0.0 else -1.0) * push * 0.5
				q.tilt = minf(0.5, 0.12 + boat.speed * 0.02)
				if not f.done or _rest <= 0.0:
					_rest = 0.35
					broke.emit(not f.done)
					f.done = true
			if q.v.length_squared() < 0.0004: continue
			var next: Vector2 = q.p + q.v * dt
			# Against the bank it stops.
			if Map.water_distance(next) > -0.5: q.v *= -0.2
			else: q.p = next
			q.v *= exp(-0.9 * dt)
			q.yaw += q.spin * dt
			q.spin *= exp(-0.8 * dt)


func update(dt: float, t: float, boat) -> void:
	if not on: return
	_beat = (_beat + 1) % 3
	for f in fields:
		var near: bool = f.p.distance_squared_to(boat.pos) < 6400.0
		# Far off it lies still: written once.
		if not near and f.still: continue
		f.still = not near
		# Whole ice hardly moves: a third of it per picture will do.
		var whole: bool = near and not f.done
		for i in f.floes.size():
			if whole and i % 3 != _beat: continue
			var q: Dictionary = f.floes[i]
			q.tilt *= exp(-0.8 * dt)
			var rock: float = q.tilt + (0.02 if f.done else 0.004)
			var turn := Basis(Vector3.UP, q.yaw) * Basis(Vector3(cos(q.ph), 0, sin(q.ph)), rock * sin(t * 3.1 + q.ph))
			_many.set_instance_transform(f.first + i, Transform3D(turn.scaled(Vector3.ONE * q.size), Vector3(q.p.x, 0.05 + Map.wave(q.p, t) * 0.5, q.p.y)))
