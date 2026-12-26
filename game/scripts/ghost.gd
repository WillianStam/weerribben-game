extends Node3D
## Your own fastest race, sailing along as a see-through boat.

const STEP := 0.1
const MARK := 1

var total := 0.0
var frames := PackedFloat32Array()
var splits := PackedFloat32Array()
var _new := PackedFloat32Array()
var _new_splits := PackedFloat32Array()
var _paint: StandardMaterial3D


func _ready() -> void:
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color(0.72, 0.93, 1.0, 0.4)
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	hide()


func path(key: String) -> String:
	return "user://geest_%s.dat" % key


## Gets the stored race of this boat ready, if there is one.
func fetch(key: String, kind: String) -> void:
	hide()
	total = 0.0
	frames = PackedFloat32Array()
	splits = PackedFloat32Array()
	var f := FileAccess.open(path(key), FileAccess.READ)
	if f:
		var d = f.get_var()
		if d is Dictionary and d.get("mark") == MARK and d.frames.size() >= 8 and d.frames.size() % 4 == 0:
			total = d.total
			frames = d.frames
			splits = d.splits
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if total > 0.0: _body(kind)


func _body(kind: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var m: Node3D = load("res://models/%s.glb" % kind).instantiate()
	m.position.y = 0.1
	add_child(m)
	for g in m.find_children("*", "MeshInstance3D", true, false):
		g.material_override = _paint
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Somebody else's race instead of your own. gates: the marks from the start to the finish.
func take(run: Dictionary, gates: Array) -> void:
	total = run.time
	frames = run.frames
	splits = PackedFloat32Array()
	var i := 0
	for g in gates.slice(1, -1):
		while i < frames.size() - 4 and Vector2(frames[i], frames[i + 2]).distance_to(g.p) > g.half + 5.0: i += 4
		splits.append(i / 4 * STEP)
	_body(run.kind)
	var l := Label3D.new()
	l.text = run.name
	l.font = preload("res://scripts/look.gd").big()
	l.font_size = 64
	l.pixel_size = 0.011
	l.outline_size = 16
	l.modulate = Color(0.80, 0.95, 1.0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 2.7
	add_child(l)


func begin() -> void:
	_new = PackedFloat32Array()
	_new_splits = PackedFloat32Array()


func record(t: float, boat) -> void:
	while t >= _new.size() / 4 * STEP:
		_new.append_array([boat.pos.x, boat.y, boat.pos.y, boat.yaw])


## Called at every gate. Gives the difference with the ghost, or NAN when there is nothing to compare.
func split(t: float) -> float:
	_new_splits.append(t)
	var i := _new_splits.size() - 1
	return t - splits[i] if i < splits.size() else NAN


## Keeps this race when it beats the stored one.
func finish(t: float, key: String) -> bool:
	if total > 0.0 and t >= total or _new.size() < 8:
		return false
	var f := FileAccess.open(path(key), FileAccess.WRITE)
	if f:
		f.store_var({"mark": MARK, "total": t, "frames": _new, "splits": _new_splits})
		f.close()
	return true


## The run with which a course was laid out: always kept, with the times at its gates.
func keep_as(t: float, key: String, marks: Array) -> void:
	total = 0.0
	_new_splits = PackedFloat32Array()
	var i := 0
	for g in marks.slice(1, -1):
		while i < _new.size() - 4 and Vector2(_new[i], _new[i + 2]).distance_to(g.p) > g.half + 5.0: i += 4
		_new_splits.append(i / 4 * STEP)
	finish(t, key)


func spot(t: float) -> Vector3:
	var i := clampi(int(t / STEP), 0, frames.size() / 4 - 2) * 4
	var a := Vector3(frames[i], frames[i + 1], frames[i + 2])
	return a.lerp(Vector3(frames[i + 4], frames[i + 5], frames[i + 6]), clampf(t / STEP - i / 4, 0.0, 1.0))


func show_at(t: float, me: Vector3) -> void:
	visible = total > 0.0 and t < total
	if not visible:
		return
	position = spot(t)
	var i := clampi(int(t / STEP), 0, frames.size() / 4 - 2) * 4
	rotation.y = lerp_angle(frames[i + 3], frames[i + 7], clampf(t / STEP - i / 4, 0.0, 1.0))
	# Never in the way: it fades when you sail through it.
	_paint.albedo_color.a = 0.42 * smoothstep(1.5, 7.0, position.distance_to(me))
