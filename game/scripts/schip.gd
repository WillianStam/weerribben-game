extends Node3D
## The cargo ship at Zwartsluis: forty-six metres, a hold full of potatoes, a house and a car on top. It sails up and down
## the wide water, and where it is follows from the clock alone. It does not give way. Its waves do something for you:
## two long rollers from the bow and four behind the stern, and whoever takes them at speed leaves the water.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")

const ID := 986
const PLACE := "zwartsluis"
## Between these points of the lap, and so far to the right of it: always the starboard side, like a decent skipper.
const FROM := 44
const TO := 220
const LANE := 13.0
const PACE := 4.4
const LEAN := 9.0
const SLOW := 1.7           # in the turns
const HALF := 23.0
const BEAM := 3.35
const TALL := 2.9
## Where it is when the clock starts, as a part of the round: coming towards you.
const START := 0.86
## The rollers of the bow: how much they widen per metre, how long (to port, where the room is, and to starboard).
const OPEN := 0.40
const PORT := 62.0
const STAR := 15.0
const HIGH := 0.92
const WIDE := 2.1
const ASTERN := [6.0, 13.0, 20.0, 27.5]
const SAYS := ["Ik rem hier pas volgende week, jongen.", "Kijk uit voor de verf!", "Je zit in mijn dode hoek. Die is heel groot.", "Dit zijn negenhonderd ton piepers!", "Mooi bootje. Bij mij past dat in de keuken."]
const WAVES := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 middle; uniform vec3 low;
uniform float t = 0.0;
uniform float power = 1.0;
varying vec2 at; varying vec3 w; varying float h;
void vertex() {
	at = UV;
	h = COLOR.r * power;
	VERTEX.y += h * (0.92 + 0.08 * sin(UV.y * 0.7 - t * 2.4));
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// The same water as the wake behind your own boat: dark on this side, the sky in its back, torn foam on the top.
	float big = texture(noise, w.xz * 0.21).r;
	float small = texture(noise, w.xz * 0.9 + big * 0.35 + vec2(0.0, t * 0.04)).r;
	float crest = COLOR.g;
	float day = dot(middle, vec3(0.33));
	vec3 deep = vec3(0.035, 0.175, 0.185) * (0.62 + 0.76 * small) + vec3(0.04, 0.17, 0.15) * smoothstep(0.55, 1.0, crest) * smoothstep(0.15, 0.7, h);
	deep = mix(deep * clamp(0.10 + 1.25 * day, 0.0, 1.0), mix(low, middle, 0.6) * 0.72, 0.05 + 0.32 * smoothstep(0.46, 0.70, small));
	float foam = smoothstep(0.80, 0.98, crest) * smoothstep(0.40, 0.58, small * 0.6 + big * 0.4) * smoothstep(0.12, 0.45, h) * 0.9;
	foam = max(foam, smoothstep(0.35, 0.8, crest) * (1.0 - smoothstep(0.0, 0.10, abs(small - 0.5))) * smoothstep(0.2, 0.6, h) * 0.25);
	vec3 froth = vec3(0.93, 0.93, 0.89) * clamp(0.30 + 1.3 * day, 0.0, 1.0);
	float body = clamp(COLOR.b * power, 0.0, 1.0) * 0.72;
	ALBEDO = mix(deep, froth, foam / max(max(foam, body), 0.001));
	ALPHA = max(foam, body);
}
"

var main: Node
var on := false
var pos := Vector2.INF
var yaw := 0.0
## How high its waves stand: less in the turns.
var power := 1.0
var last := 99.0
var _path := Curve2D.new()
var _long := 0.0
var _ends: Array = []      # stretches of the path that are a turn: [from, to]
var _node: Node3D
var _mat: ShaderMaterial
var _hit := 0.0            # the wave under the boat a moment ago
var _flown := false
var _near := false
var _hail := 0.0
var _from := START        # where it is when the clock starts


func setup(new_main: Node) -> void:
	main = new_main
	if Map.place != PLACE: return
	on = true
	var go := PackedVector2Array()
	var back := PackedVector2Array()
	for i in range(FROM, TO + 1, 4):
		var d := (Map.route[i + 3] - Map.route[i - 3]).normalized()
		var side := Vector2(-d.y, d.x) * LANE
		go.append(Map.route[i] + side)
		back.append(Map.route[i] - side)
	back.reverse()
	_line(go)
	# The channel is wider on the right of the lap: there it swings its stern.
	_turn(go[-1], back[0], (go[-1] - go[-2]).normalized(), (go[-1] - back[0]).normalized() * LEAN)
	_line(back)
	_turn(back[-1], go[0], (back[-1] - back[-2]).normalized(), (go[0] - back[-1]).normalized() * LEAN)
	_path.add_point(go[0])
	_long = _path.get_baked_length()
	sail(0.0)


func _line(points: PackedVector2Array) -> void:
	for p in points: _path.add_point(p)


func _turn(a: Vector2, b: Vector2, way: Vector2, lean: Vector2) -> void:
	var from := _path.get_baked_length()
	var mid := (a + b) * 0.5
	var r := (a - b) * 0.5
	for k in range(1, 8): _path.add_point(mid + r * cos(k * PI / 8.0) + way * r.length() * sin(k * PI / 8.0) + lean * sin(k * PI / 8.0))
	_ends.append([from, _path.get_baked_length()])


## Where it is at this moment of the clock.
func sail(clock: float) -> void:
	if not on: return
	# Straight on at its pace, and the turns with patience.
	var round_ := _long / PACE
	for e in _ends: round_ += (e[1] - e[0]) * (1.0 / SLOW - 1.0 / PACE)
	var s := 0.0
	var left := fposmod(_from * round_ + clock, round_)
	for e in _ends:
		var go: float = (e[0] - s) / PACE
		if left < go: break
		left -= go
		s = e[0]
		var bend: float = (e[1] - e[0]) / SLOW
		if left < bend:
			s += left * SLOW
			left = 0.0
			break
		left -= bend
		s = e[1]
	s = fposmod(s + left * PACE, _long)
	# The bow and the stern both follow the line: that is how something so long goes round a corner.
	var bow := _path.sample_baked(fposmod(s + 15.0, _long), true)
	var stern := _path.sample_baked(fposmod(s - 15.0, _long), true)
	pos = (bow + stern) * 0.5
	yaw = atan2(-(bow - stern).x, -(bow - stern).y)
	power = 1.0
	for e in _ends:
		var off := maxf(e[0] - s, s - e[1])
		power = minf(power, smoothstep(12.0, 55.0, off))


func here() -> bool: return on and main.mode == "boat" and (main.game == "vrij" or main.game == "story" and main.story.now >= 0 and main.story.job.type == "schip")


## In the story it starts just ahead of you, on its way out: at this point of the lap. -1: as always.
func lead(i: int) -> void:
	_from = START
	if on and i >= 0:
		var round_ := _long / PACE
		for e in _ends: round_ += (e[1] - e[0]) * (1.0 / SLOW - 1.0 / PACE)
		var d := (Map.route[i + 3] - Map.route[i - 3]).normalized()
		_from = _path.get_closest_offset(Map.route[i] + Vector2(-d.y, d.x) * LANE) / PACE / round_


## The nearest place where its waves are worth it: behind the stern, or over the arm on the side with the room.
func crest(me: Vector2) -> Vector2:
	var f: Vector2 = _axes()[0]
	return pos - f * (HALF + 9.0) if (me - pos).dot(f) < -HALF else pos - f * (HALF + 24.0)


## The ways across: forward and to the right, on the map.
func _axes() -> Array:
	var f := Vector2(-sin(yaw), -cos(yaw))
	return [f, Vector2(-f.y, f.x)]


## How high the bow wave is, so far behind the bow.
func _bow(k: float) -> float: return HIGH * smoothstep(0.0, 6.0, k) * exp(-k / 46.0)
func _stern(d: float) -> float: return HIGH * 0.88 * exp(-d / 30.0)


## The waves near this place, for the boat: the nearest point of every roller, as a round bump.
func bumps(p: Vector2) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if not here() or power <= 0.05 or p.distance_squared_to(pos) > 8100.0: return out
	var ax := _axes()
	var to := p - pos
	var along: float = to.dot(ax[0])
	var off: float = to.dot(ax[1])
	for side: float in [-1.0, 1.0]:
		var reach := PORT if side < 0.0 else STAR
		# Along the arm: from beside the bow, back and outwards.
		var way := Vector2(-1.0, OPEN).normalized()
		var from := Vector2(HALF - 5.0, BEAM - 0.6)
		var k := clampf((Vector2(along, off * side) - from).dot(way), 0.0, reach)
		var q := from + way * k
		var h: float = _bow(k) * power * (1.0 - smoothstep(reach - 8.0, reach, k))
		if h > 0.04: out.append(Vector4(pos.x + ax[0].x * q.x + ax[1].x * q.y * side, pos.y + ax[0].y * q.x + ax[1].y * q.y * side, WIDE, h))
	for d: float in ASTERN:
		var half := 4.2 + 0.16 * d
		var x := clampf(off, -half, half)
		var h: float = _stern(d) * power
		var y := -HALF - d
		out.append(Vector4(pos.x + ax[0].x * y + ax[1].x * x, pos.y + ax[0].y * y + ax[1].y * x, WIDE, h))
	return out


## What you can sail into: a long hull, for the boat (life.gd).
func blocks(me: Vector2) -> Array:
	if not here() or pos.distance_squared_to(me) > 2500.0: return []
	return [[pos.x, pos.y, yaw, BEAM * 2.0, HALF * 2.0 - 1.0, TALL, ID]]


func side(me: Vector2) -> float:
	var f: Vector2 = _axes()[0]
	return me.distance_to(Geometry2D.get_closest_point_to_segment(me, pos - f * (HALF - 3.0), pos + f * (HALF - 3.0))) - BEAM


func step(dt: float, clock: float, playing: bool) -> void:
	if not on: return
	sail(clock)
	if not playing or not here(): return
	last += dt
	_hail -= dt
	var b = main.boat
	var far: float = b.pos.distance_to(pos)
	if far > 95.0:
		_hit = 0.0
		return
	# In front of the bow you get the horn.
	var f: Vector2 = _axes()[0]
	var to: Vector2 = b.pos - pos
	if _hail <= 0.0 and to.dot(f) > HALF and to.dot(f) < HALF + 45.0 and absf(to.dot(_axes()[1])) < 7.0:
		_hail = 14.0
		main.sound.one("hoorn", 1.0, 0.9)
		main.life.shout.call_out("TOET!", Vector3(pos.x, 6.6, pos.y) - Vector3(f.x, 0, f.y) * 18.0)
	var under := 0.0
	for w in bumps(b.pos): under = maxf(under, w.w * exp(-Vector2(b.pos.x - w.x, b.pos.y - w.y).length_squared() / (w.z * w.z)))
	if b.airborne and not _flown and maxf(_hit, under) > 0.22 and b.immune <= 0.0:
		_flown = true
		main.prizes.add("boeggolf")
		main._on_event("Over de grote golf", 150)
		if main.game == "story": main.story.note("schip")
	if not b.airborne: _flown = false
	_hit = under
	var gap := side(b.pos)
	if gap < 3.6 and b.speed > 9.0 and b.y < TALL and last > 9.0:
		last = 0.0
		main._on_event("Rakelings langs het vrachtschip", 100)
		main.life.shout.call_out(SAYS[randi() % SAYS.size()], Vector3(pos.x, 6.6, pos.y) - Vector3(f.x, 0, f.y) * 18.0)


## Bumped into it; the ship did not notice.
func touched() -> void:
	if last < 1.5: return
	last = 0.0
	main.sound.one("thud", 0.5, 0.9)
	main.hud.say("Bonk!", "\"%s\"" % SAYS[0])


func update(dt: float, t: float, eye: Vector3) -> void:
	if not on: return
	var far := pos.distance_to(Vector2(eye.x, eye.z))
	var see: bool = far < 330.0 and here()
	if not see:
		if _node: _node.visible = false
		return
	if not _node: _build()
	_node.visible = true
	_node.position = Vector3(pos.x, 0.35 * Map.wave(pos, t), pos.y)
	_node.rotation = Vector3(0.0, yaw, 0.004 * sin(t * 0.8))
	_mat.set_shader_parameter("t", fmod(t, 600.0))
	_mat.set_shader_parameter("power", power)
	for k in ["low", "middle"]: _mat.set_shader_parameter(k, main.world._wake_mat.get_shader_parameter(k))


func _build() -> void:
	_node = Node3D.new()
	add_child(_node)
	_node.add_child(load("res://models/schip.glb").instantiate())
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = WAVES
	_mat.set_shader_parameter("noise", main.world._wake_mat.get_shader_parameter("noise"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := [-2.0, -1.25, -0.6, 0.0, 0.6, 1.25, 2.0]
	# One roller: points along it, the way across it, and its height there.
	var roll := func(points: Array):
		for i in points.size() - 1:
			for j in across.size() - 1:
				for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var q: Array = points[c[0]]
					var u: float = across[c[1]] * WIDE / 1.45
					var g := exp(-u * u / (WIDE * WIDE))
					st.set_color(Color(q[2] * g, g, smoothstep(0.03, 0.30, q[2] * g) if absf(across[c[1]]) < 1.9 else 0.0))
					st.set_uv(Vector2(u, q[3]))
					st.set_normal((Vector3(0, 1, 0) + q[1] * (2.0 * u / (WIDE * WIDE) * g * q[2])).normalized())
					st.add_vertex(q[0] + q[1] * u + Vector3(0, 0.05, 0))
	for side_: float in [-1.0, 1.0]:
		var reach := PORT if side_ < 0.0 else STAR
		var way := Vector3(OPEN * side_, 0, 1).normalized()
		var cross := Vector3(way.z, 0, -way.x) * side_
		var list := []
		for i in 25:
			var k := reach * i / 24.0
			list.append([Vector3((BEAM - 0.6) * side_, 0, -(HALF - 5.0)) + way * k, cross, _bow(k) * (1.0 - smoothstep(reach - 8.0, reach, k)), k])
		roll.call(list)
	for d: float in ASTERN:
		var half := 4.2 + 0.16 * d
		var list := []
		for i in 11:
			var x := lerpf(-half, half, i / 10.0)
			list.append([Vector3(x, 0, HALF + d), Vector3(0, 0, 1), _stern(d) * (1.0 - smoothstep(0.7, 1.0, absf(x) / half)), x + d])
		roll.call(list)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.sorting_offset = 1.0
	_node.add_child(m)


func dots(me: Vector2) -> Array:
	if not here() or pos.distance_to(me) > 190.0: return []
	var f: Vector2 = _axes()[0]
	return [-14.0, -5.0, 5.0, 14.0].map(func(k): return [pos + f * k, Color(0.20, 0.32, 0.55), 5.0])
