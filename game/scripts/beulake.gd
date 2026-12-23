extends Node3D
## The drowned village in the lake: a crooked church tower and one roof still stand above the water. Sail close past it
## and the bell rings. (The village of Beulake really did drown, in 1775 and 1776, one lake further on, in the Beulakerwijde. This
## tower is made up, so it only shows itself in the part of the story that is about it.)

const Map = preload("res://scripts/map.gd")
const World = preload("res://scripts/world.gd")
static var AT := Vector2(872, 238)
const ROOF := Vector2(-8.5, 6.0)      # the roof, seen from the tower
const NEAR := 11.0
signal rang

var node: Node3D
var _bell: Node3D
var _halo: Array = []
var swing := 0.0
var _rest := 0.0
var shown := false


func setup() -> void:
	AT = {"belt": Vector2(872, 238), "beulaker": Vector2(-542, -313)}.get(Map.place, Vector2(90000, 90000))
	node = load("res://models/kerktoren.glb").instantiate()
	add_child(node)
	node.position = Vector3(AT.x, 0, AT.y)
	node.rotation = Vector3(0.055, 0.5, -0.075)
	_bell = node.find_child("bell*", true, false)
	for m in node.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 420.0


func show_up(yes: bool) -> void:
	shown = yes
	node.visible = yes


func _roof() -> Vector2: return AT + ROOF.rotated(-0.5)


func blocks(me: Vector2) -> Array:
	if not shown or me.distance_squared_to(AT) > 1600.0: return []
	var r := _roof()
	return [[AT.x, AT.y, 0.5, 4.6, 4.6, 14.0, 970], [r.x, r.y, 0.5, 3.2, 7.4, 2.4, 971]]


func step(dt: float, boat) -> void:
	_rest = maxf(0.0, _rest - dt)
	if shown and _rest <= 0.0 and boat.speed > 9.0 and boat.pos.distance_squared_to(AT) < NEAR * NEAR: ring()


func ring() -> void:
	_rest = 9.0
	swing = 1.0
	rang.emit()


func update(dt: float, t: float) -> void:
	swing = maxf(0.0, swing - dt / 9.0)
	if _bell: _bell.rotation.x = 0.55 * swing * sin(t * 3.3) + 0.02 * sin(t * 0.7)
