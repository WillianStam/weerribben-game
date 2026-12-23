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
var _light: Node3D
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


## Somebody is home. Only in the last part of the story, and after it.
func lit() -> bool:
	return Map.place == "beulaker" and get_parent().main.story.done.has(42)


func lamp(yes: bool) -> void:
	if not _light:
		_light = Node3D.new()
		node.add_child(_light)
		var warm := World.material(Color(1.0, 0.70, 0.30), 2.4)
		World.add(_light, World.box(0.5, 0.7, 0.5), warm, Vector3(0, 4.3, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var halo := MeshInstance3D.new()
		var flat := QuadMesh.new()
		flat.size = Vector2(6, 6)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.62, 0.24, 0.8))
		g.set_color(1, Color(1.0, 0.62, 0.24, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = tex
		halo.mesh = flat
		halo.material_override = m
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light.add_child(halo)
		halo.position.y = 4.3
	_light.visible = yes


func show_up(yes: bool) -> void:
	if yes: lamp(lit())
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
