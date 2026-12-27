extends Node3D
## De Natte Hap: a chip shop on oil drums out on the lake. Sail close past a hatch and they throw you a bag of bitterballen:
## the boost is full at once.

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
const Person = preload("res://scripts/person.gd")
const SPOTS := {"belt": Vector2(675, 630), "giethoorn": Vector2(-130, 645), "beulaker": Vector2(504, 599), "zwartsluis": Vector2(108, 442), "kalenberg": Vector2(-368, 764)}
const NEAR := 11.5
const REST := 25.0
signal served

static var at := Vector2.ZERO
var node: Node3D
var _cooks: Array = []
var _bag: MeshInstance3D
var _fly := -1.0
var _from := Vector3.ZERO
var _rest := 0.0
var _glad := 0.0
var _yaw := 0.0


func setup() -> void:
	at = SPOTS[Map.place]
	node = load("res://models/snackbar.glb").instantiate()
	add_child(node)
	World.rough(node)
	var i := Map.nearest_route(at)
	var d := Map.route[(i + 3) % Map.route.size()] - Map.route[posmod(i - 3, Map.route.size())]
	_yaw = atan2(-d.x, -d.y)
	node.position = Vector3(at.x, 0, at.y)
	node.rotation.y = _yaw
	for m in node.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 380.0
	for side in [-1.0, 1.0]:
		var who := Person.new()
		node.add_child(who)
		who.wear("man", {1: Color(0.94, 0.93, 0.88), 2: Color(0.24, 0.26, 0.30), 4: Color(0.42, 0.24, 0.12) if side > 0.0 else Color(0.14, 0.11, 0.10)})
		who.position = Vector3(side * 1.05, 0.55, 0.15)
		who.rotation.y = -side * PI * 0.5
		for m in who.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 90.0
		_cooks.append(who)
		var word := Label3D.new()
		word.text = "DE NATTE HAP"
		word.font = preload("res://scripts/look.gd").big()
		word.font_size = 72
		word.outline_size = 0
		word.pixel_size = 0.0052
		word.modulate = Color(1.0, 0.94, 0.80)
		word.double_sided = false
		word.position = Vector3(0, 2.45, side * 2.62)
		word.rotation.y = 0.0 if side > 0.0 else PI
		word.visibility_range_end = 120.0
		node.add_child(word)
	_bag = World.add(self, World.cyl(0.13, 0.34, 0.20), World.material(Color(0.94, 0.90, 0.78)), Vector3.ZERO)
	var ball := SphereMesh.new()
	ball.radius = 0.085
	ball.height = 0.17
	ball.radial_segments = 8
	ball.rings = 4
	for k in 4: World.add(_bag, ball, World.material(Color(0.52, 0.27, 0.08)), Vector3(0.08 * cos(k * 1.6), 0.19, 0.08 * sin(k * 1.6)))
	_bag.visible = false


func blocks(me: Vector2) -> Array:
	return [[at.x, at.y, _yaw, 6.4, 9.0, 3.4, 972]] if me.distance_squared_to(at) < 1600.0 else []


func step(dt: float, boat) -> void:
	_rest = maxf(0.0, _rest - dt)
	if _rest > 0.0 or boat.speed < 4.0 or boat.y > 3.0 or boat.pos.distance_squared_to(at) > NEAR * NEAR: return
	_rest = REST
	_fly = 0.0
	_glad = 3.0
	var side := signf((boat.pos - at).dot(Vector2(cos(_yaw), -sin(_yaw))))
	_from = node.to_global(Vector3(side * 2.0, 1.9, 0))
	served.emit()


func update(dt: float, t: float, boat) -> void:
	var gap: float = boat.pos.distance_to(at)
	if gap > 420.0: return
	node.position.y = Map.wave(at, t) * 0.4
	node.rotation.z = 0.012 * sin(t * 0.9)
	_glad = maxf(0.0, _glad - dt)
	if gap < 90.0:
		for i in 2:
			var up := 0.35 + 0.16 * sin(t * 13.0 + i) if _glad > 0.0 or gap < 26.0 else 0.0
			_cooks[i].pose({"hip": Vector3(0, 0.93, 0), "fl": Vector3(-0.11, 0.08, 0), "fr": Vector3(0.11, 0.08, 0), "hl": Vector3(-0.22, 1.06 + 0.03 * sin(t * 3.0 + i), -0.42), "hr": Vector3(0.30, 1.10 + up * 1.7, -0.40), "look": Vector3(-0.06, 0.25 * sin(t * 0.6 + i * 2.0), 0)}, dt)
	if _fly < 0.0: return
	_fly += dt / 0.55
	_bag.visible = _fly < 1.0
	if _fly >= 1.0:
		_fly = -1.0
		return
	_bag.position = _from.lerp(Vector3(boat.pos.x, boat.y + 0.9, boat.pos.y), _fly) + Vector3(0, 2.2 * sin(_fly * PI), 0)
	_bag.rotation = Vector3(_fly * 7.0, _fly * 3.0, 0)
