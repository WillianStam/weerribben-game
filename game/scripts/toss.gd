extends Node3D
## A tap in the air: the bottle goes overboard. Over a bridge, together with a trick or on a patrol boat it earns more.
## What it was worth you hear when you are back on the water.

const World = preload("res://scripts/world.gd")
const PLAIN := 50
const BRIDGE := 250
const TRICK := 200
const HIT := 200
const REST := 2.5        # before there is a new one from the crate

signal done(what: String, points: int)
signal hit(unit)
signal splash(at: Vector3)

var gone := false        # thrown in this jump
var rest := 0.0
var _bridge := false
var _trick := false
var _raak := false
var _fly := Vector3.ZERO
var _node: Node3D
var _side := 1.0


func setup() -> void:
	_node = Node3D.new()
	add_child(_node)
	var glass := preload("res://scripts/namen.gd").glass()
	World.add(_node, World.cyl(0.055, 0.30, 0.046), glass, Vector3.ZERO)
	World.add(_node, World.cyl(0.042, 0.15, 0.022), glass, Vector3(0, 0.22, 0))
	World.add(_node, World.cyl(0.058, 0.12, 0.056), World.material(Color(0.92, 0.88, 0.74)), Vector3.ZERO)
	_node.visible = false


func ready() -> bool:
	return not gone and rest <= 0.0


## units: the patrol boats. Is one close, then that is what you aim at.
func throw(boat, units: Array) -> void:
	gone = true
	rest = REST
	_raak = false
	var from := Vector3(boat.pos.x, boat.y + 1.1, boat.pos.y)
	var ahead := Vector2(-sin(boat.vel_yaw), -cos(boat.vel_yaw))
	_side = -_side
	var to: Vector2 = boat.pos + ahead * 13.0 + ahead.orthogonal() * 5.0 * _side
	var best := 17.0
	for u in units:
		var far: float = u.pos.distance_to(boat.pos)
		if u.visible and far < best:
			best = far
			to = u.pos + ahead * boat.speed * 0.8
	var time := 0.9
	_node.position = from
	_node.visible = true
	_fly = Vector3((to.x - from.x) / time, (0.8 - from.y) / time + 0.5 * 12.0 * time, (to.y - from.z) / time)


## Something you did in this jump.
func note(kind: String, trick: bool) -> void:
	if kind.begins_with("Over de brug"): _bridge = true
	if trick: _trick = true


func step(dt: float, units: Array) -> void:
	rest = maxf(0.0, rest - dt)
	if not _node.visible: return
	_fly.y -= 12.0 * dt
	_node.position += _fly * dt
	_node.rotation += Vector3(11.0, 3.0, 7.0) * dt
	for u in units:
		if u.visible and not _raak and _node.position.y < 2.6 and u.pos.distance_to(Vector2(_node.position.x, _node.position.z)) < 2.6:
			_raak = true
			_node.visible = false
			hit.emit(u)
			return
	if _node.position.y < 0.1:
		_node.visible = false
		splash.emit(_node.position)


func landed() -> void:
	if gone:
		var points := PLAIN + (BRIDGE if _bridge else 0) + (TRICK if _trick else 0)
		done.emit("Flesje over de brug!" if _bridge else "Flesje met truc!" if _trick else "Weg statiegeld!", points)
	reset()


## A crash: no points.
func reset() -> void:
	gone = false
	_bridge = false
	_trick = false
