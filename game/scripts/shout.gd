extends Node3D
## Balloons over people's heads: what they shout at you when you race past.

const TEXT := {
	"kant": ["Rustig aan!", "Zes is zes!", "Mijn sloffen!", "Hé! Gek!", "Ik ken je oom!", "Kijk uit, joh!", "Mijn koffie!", "Asociaal!", "Ik bel Wouter!", "Doe normaal!"],
	# Everybody comes to Giethoorn.
	"gast": ["Sorry! Sorry!", "Wow! Amazing!", "Ist das hier Venedig?", "Achtung! Boot!", "Oh là là!", "Attention, le canard!", "Mamma mia!", "¡Más despacio!", "Slow down, please!", "Best holiday ever!", "Wo ist die Bremse?", "One more photo!", "Is this Giethoorn?", "Bravo!", "Sugoi!", "¡Qué bonito!"],
	# Friends on the big raft.
	"vlot": ["HÉÉÉ!", "Nog een keer!", "Bommetje!", "Die telt!", "Gooi maar los!", "Kom erbij!", "Wie heeft er ijs?", "Dat was een zes!"],
	"boot": ["Hé!", "Idioot!", "Mijn lak!", "Golven!", "Ben jij gek?", "Mijn wijn!", "Kan het wat zachter?", "Ik heb voorrang!"],
	"visser": ["Mijn vis!", "Weg zijn ze!", "Drie uur!", "Mijn dobber!"],
}
var _pool: Array = []   # [label, seconds left, place, follows]
var _turn := 0
const Naam = preload("res://scripts/naam.gd")
## What your boat is called; "" for nothing.
var boat_name := ""
var _named := 0
## What makes the sound of it: call_out(text, volume).
var voice: Node
## A panel on the glass that nobody shouts through: a Control, or null.
var panel: Control


func _ready() -> void:
	for i in 5:
		var l := Label3D.new()
		l.font = preload("res://scripts/look.gd").big()
		l.font_size = 64
		l.outline_size = 22
		l.pixel_size = 0.0085
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = Color(1.0, 0.93, 0.80)
		l.outline_modulate = Color(0.55, 0.08, 0.05)
		l.visible = false
		add_child(l)
		l.layers = 1 << 9   # not on photos, see album.gd
		_pool.append([l, 0.0, Vector3.ZERO, null])


## who: "kant", "boot" or "visser", or the text itself. follows: something with a place on the water that moves, or null.
func call_out(who: String, at: Vector3, follows = null) -> void:
	var p: Array = _pool[_turn % _pool.size()]
	# One balloon per head.
	for q in _pool:
		if q[1] > 0.0 and q[2].distance_to(at) < 5.0: p = q
	_turn += 1
	p[0].text = TEXT[who][(_turn * 7 + randi() % 3) % TEXT[who].size()] if TEXT.has(who) else who
	# Now and then somebody reads your stern.
	if who in ["kant", "boot"] and boat_name != "":
		_named += 1
		if _named % 6 == 3: p[0].text = Naam.CALLS[_named / 6 % Naam.CALLS.size()] % boat_name
	p[1] = 1.7
	p[0].set_meta("wide", p[0].font.get_string_size(p[0].text, HORIZONTAL_ALIGNMENT_LEFT, -1, p[0].font_size).x * p[0].pixel_size)
	var cam := get_viewport().get_camera_3d() if voice else null
	if cam: voice.call_out(p[0].text, clampf(1.15 - cam.global_position.distance_to(at) / 48.0, 0.0, 0.9))
	p[2] = at
	p[3] = follows


## Right beside the camera somebody's "Mijn sokken!" would fill the whole screen: never wider than half of it.
func fit(wide: float, far: float) -> float:
	var cam := get_viewport().get_camera_3d()
	if not cam: return 1.0
	var s := get_viewport().get_visible_rect().size
	var seen := 2.0 * far * tan(deg_to_rad(cam.fov) * 0.5) * (s.x / maxf(s.y, 1.0) if cam.keep_aspect == Camera3D.KEEP_HEIGHT else 1.0)
	return clampf(0.5 * seen / maxf(wide, 0.1), 0.05, 1.0)


## How far to move a balloon, in metres to the right, so that it stays clear of the panel.
func beside(l: Label3D, wide: float) -> float:
	var cam := get_viewport().get_camera_3d()
	if not cam or not panel or not panel.is_visible_in_tree() or cam.is_position_behind(l.global_position): return 0.0
	var glass := get_viewport().get_visible_rect().size
	var on := panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)
	var mid := cam.unproject_position(l.global_position)
	var metre := mid.distance_to(cam.unproject_position(l.global_position + cam.global_basis.x))
	var half := 0.5 * wide * metre + 8.0
	var high := 0.4 * l.scale.y * metre + 4.0
	if mid.y + high < on.position.y or mid.y - high > on.end.y or mid.x + half < on.position.x or mid.x - half > on.end.x: return 0.0
	# To the open side of the glass, but not off it.
	return (maxf(on.position.x - half, minf(half, glass.x * 0.5)) - mid.x) / maxf(metre, 0.01)


func update(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for p in _pool:
		p[1] -= dt
		p[0].visible = p[1] > 0.0
		if p[1] <= 0.0: continue
		if p[3] != null: p[2] = Vector3(p[3].pos.x, p[2].y, p[3].pos.y)
		var age: float = 1.7 - p[1]
		p[0].position = p[2] + Vector3(0.05 * sin(age * 40.0) * maxf(0.0, 0.5 - age), 0.5 * minf(age * 5.0, 1.0), 0)
		var small := 1.0
		if cam: small = fit(p[0].get_meta("wide", 1.0), -cam.to_local(p[0].global_position).z)
		p[0].scale = Vector3.ONE * minf(1.0, age * 7.0) * small
		if cam and panel: p[0].position += cam.global_basis.x * beside(p[0], p[0].get_meta("wide", 1.0) * p[0].scale.x)
		p[0].modulate.a = clampf(p[1] * 3.0, 0.0, 1.0)
