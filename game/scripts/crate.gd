extends RefCounted
## The crate of beer on the floor of the boat. It stays where it is until you throw the boat about: then it slides to the
## outside, bangs against the side and rattles.

const GRIP := 3.2        # what the floor holds, m/s2
const Craft = preload("res://scripts/craft.gd")
const Namen = preload("res://scripts/namen.gd")

## The same crates with orange bottles, for who sails with lemonade.
static var _orange := {}

signal bang(hard: float)

var node: Node3D
var _home := Vector3.ZERO
var _plain: Mesh
var _room := 0.4
var x := 0.0
var v := 0.0
var _y := 0.0
var _vy := 0.0
var _yaw := 0.0
var _spin := 0.0
var _was_vy := 0.0


func take(model: Node3D, kind: String) -> void:
	node = model.find_child("krat*", true, false)
	_room = Craft.BOATS[kind].room if Craft.BOATS.has(kind) else 0.35
	x = 0.0
	v = 0.0
	_y = 0.0
	_vy = 0.0
	_yaw = 0.0
	if node: _home = node.position
	_plain = node.mesh if node is MeshInstance3D else null
	fill()


## Beer or lemonade, also when you change your mind on the way.
func fill() -> void:
	if is_instance_valid(node) and _plain: node.mesh = _juice(_plain) if Namen.sweet else _plain


static func _juice(mesh: Mesh) -> Mesh:
	if _orange.has(mesh): return _orange[mesh]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_COLOR] != null:
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in col.size():
				if col[i].g > col[i].r * 1.4 and col[i].g > col[i].b * 1.2: col[i] = Color(0.80, 0.33, 0.05, col[i].a)
			a[Mesh.ARRAY_COLOR] = col
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	_orange[mesh] = out
	return out


## push: how hard the boat throws it to the right (m/s2). vy: how fast the boat goes up.
func update(dt: float, push: float, vy: float, air: bool) -> void:
	if not is_instance_valid(node): return
	dt = minf(dt, 0.05)
	var loose := _y > 0.01
	var a := push
	if not loose:
		if absf(v) < 0.05 and absf(push) < GRIP: a = -v / maxf(dt, 0.001)
		else: a -= signf(v if absf(v) > 0.05 else push) * GRIP
	var before := v
	v += a * dt
	if not loose and absf(push) < GRIP and signf(before) != signf(v): v = 0.0
	x += v * dt
	if absf(x) > _room:
		x = signf(x) * _room
		if absf(v) > 0.45:
			bang.emit(clampf(absf(v) / 3.0, 0.15, 1.0))
			_spin += v * 1.4
			if absf(v) > 1.6: _vy = maxf(_vy, 0.7)
		v *= -0.32
	# The boat drops away under it, or comes up with a blow.
	var jolt := _was_vy - vy
	_was_vy = vy
	if not air and jolt < -2.5:
		_vy = minf(-jolt * 0.28, 2.6)
		bang.emit(0.5)
	_vy -= 14.0 * dt
	_y += _vy * dt
	if _y <= 0.0:
		_y = 0.0
		if _vy < -1.0: bang.emit(clampf(-_vy / 4.0, 0.1, 0.7))
		_vy = -_vy * 0.25 if _vy < -0.8 else 0.0
	_spin += -_yaw * 60.0 * dt
	_spin *= exp(-7.0 * dt)
	_yaw = clampf(_yaw + _spin * dt, -0.5, 0.5)
	node.position = _home + Vector3(x, _y, 0)
	node.rotation = Vector3(0, _yaw, clampf(-v * 0.06, -0.2, 0.2))
