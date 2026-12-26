extends Node3D
## The quiet spot of Riet, in the peat pits of Kalenberg. Between two signs an otter lives with six pups, each in a left boot.
## Whoever lets the motor drop hears the reed, and after a few seconds the pups dare to look. Who comes racing sees six empty boots.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const NEST := Vector2(-517, 194)
const WIDE := 38.0        # metres round the nest
const SLOW := 4.6         # m/s
const WAIT := 4.0         # seconds until they come out
signal seen
signal rushed

static var at := Vector2.INF
## 0 = just noise, 1 = only the reed.
var calm := 0.0
var _met := false
var _told := false
var _pups: Array = []
var _mother: Node3D
var _raft: Node3D
var _yaw := 0.0
var _open := Vector2.ZERO
var _lamp: OmniLight3D
var dark := false


func setup() -> void:
	at = Vector2.INF
	if Map.place != "kalenberg": return
	var i := _find()
	var n := Map.route.size()
	_raft = load("res://models/otternest.glb").instantiate()
	add_child(_raft)
	_raft.position = Vector3(at.x, 0, at.y)
	for k in 6:
		var p: Node3D = _raft.find_child("pup_%d*" % k, true, false)
		p.set_meta("low", p.position.y)
		_pups.append(p)
	# At night your own lamp shines on them, but only while you are looking.
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.82, 0.55)
	_lamp.omni_range = 7.0
	_lamp.visible = false
	add_child(_lamp)
	_lamp.position = Vector3(at.x + _open.x * 2.6, 2.6, at.y + _open.y * 2.6)
	var otter := load("res://models/otter.glb")
	_mother = otter.instantiate()
	add_child(_mother)
	_mother.scale = Vector3.ONE * 1.25
	for m in find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 90.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1, 1]:
		var r := Map.route[posmod(i + side * int(WIDE / 4.0), n)]
		var d := (Map.route[posmod(i + side * int(WIDE / 4.0) + 2, n)] - Map.route[posmod(i + side * int(WIDE / 4.0) - 2, n)]).normalized()
		_sign(r, d, at)


## Where the trail of the boot thief ends in the story, against the bank.
func _find() -> int:
	var i := Map.nearest_route(NEST)
	var d := (Map.route[i + 2] - Map.route[i - 2]).normalized()
	at = NEST
	_open = (Map.route[i] - NEST).normalized()
	_yaw = atan2(-d.x, -d.y)
	return i


func _sign(r: Vector2, d: Vector2, near: Vector2) -> void:
	var out := Vector2(-d.y, d.x)
	if out.dot(near - r) < 0.0: out = -out
	var p := r
	for f in 60:
		p = r + out * f * 0.5
		if Map.water_distance(p) > -0.7: break
	var post := Node3D.new()
	add_child(post)
	post.position = Vector3(p.x, 0, p.y)
	post.rotation.y = atan2(-d.x, -d.y)
	World.add(post, World.cyl(0.07, 0.08, 3.0), World.material(Color(0.40, 0.28, 0.17)), Vector3(0, 1.0, 0))
	World.add(post, World.box(1.9, 0.95, 0.08), World.material(Color(0.93, 0.90, 0.80)), Vector3(0, 2.3, 0))
	for side in [-1.0, 1.0]:
		for line in [["STIL GEBIED", 2.48, 58], ["maximaal zes", 2.12, 40]]:
			var word := Label3D.new()
			word.text = line[0]
			word.font = preload("res://scripts/look.gd").big()
			word.font_size = line[2]
			word.outline_size = 0
			word.pixel_size = 0.0048
			word.modulate = Color(0.12, 0.30, 0.20)
			word.double_sided = false
			word.position = Vector3(0, line[1], side * 0.05)
			word.rotation.y = 0.0 if side > 0.0 else PI
			post.add_child(word)
	for m in post.find_children("*", "GeometryInstance3D", true, false): m.visibility_range_end = 140.0


## Where the camera goes when it is quiet, or what it looks at.
func eye(me: Vector2, target := false) -> Vector3:
	if target: return Vector3(at.x, 0.95, at.y)
	# From the open water, a little towards the boat: never through the reed.
	var way := (_open + 0.6 * (me - at).normalized()).normalized()
	return Vector3(at.x + way.x * 5.2, 2.5, at.y + way.y * 5.2)


func blocks(me: Vector2) -> Array:
	return [[at.x, at.y, _yaw, 2.8, 2.8, 1.1, 973]] if me.distance_squared_to(at) < 900.0 else []


## A new trip.
func reset() -> void:
	calm = 0.0
	_met = false
	_told = false


func step(dt: float, boat) -> void:
	var gap: float = boat.pos.distance_to(at)
	if gap > WIDE:
		calm = move_toward(calm, 0.0, dt / 1.5)
		if gap > WIDE * 2.0: _told = false
		return
	calm = move_toward(calm, 1.0, dt / WAIT) if boat.speed < SLOW and not boat.airborne else move_toward(calm, 0.0, dt / 1.2)
	if calm >= 1.0 and not _met:
		_met = true
		seen.emit()
	if boat.speed > 14.0 and not _told and not _met:
		_told = true
		rushed.emit()


func update(t: float, dt: float, me: Vector2) -> void:
	if at == Vector2.INF: return
	var near := me.distance_squared_to(at) < 10000.0
	_raft.visible = near
	_mother.visible = near
	if not near: return
	_lamp.visible = dark and calm > 0.02
	_lamp.light_energy = 1.6 * calm
	var lift := Map.wave(at, t)
	_raft.position.y = lift * 0.6
	_raft.rotation = Vector3(0.02 * sin(t * 0.9), _yaw, 0.02 * cos(t * 0.7))
	for k in 6:
		# One after the other, and never all quite still.
		var up := smoothstep(0.30 + k * 0.09, 0.52 + k * 0.09, calm)
		var p: Node3D = _pups[k]
		p.visible = up > 0.01
		p.position.y = p.get_meta("low") + 0.20 - 0.54 * (1.0 - up) + 0.03 * up * sin(t * 2.6 + k * 1.9)
		p.rotation.y = 0.55 * up * sin(t * 0.8 + k * 2.1)
	# The mother swims her round, close by when it is quiet.
	var u := t * 0.32
	var far := lerpf(6.5, 3.2, calm)
	var way := Vector2(cos(u), sin(u)) * far
	var q := at + way
	if Map.water_distance(q) > -0.8: q = at + way * 0.5
	_mother.position = Vector3(q.x, Map.wave(q, t) + 0.02, q.y)
	_mother.rotation = Vector3(0.05 * sin(t * 2.0), PI - u, 0)
