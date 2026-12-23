extends SceneTree
## The figures of the icon and the loading page, cut out: every one a PNG without a background.
## godot --path game -s tests/title_art.gd   then   python art/title.py
const Crew = preload("res://scripts/crew.gd")
const Person = preload("res://scripts/person.gd")
const Pursuit = preload("res://scripts/pursuit.gd")
const Chase = preload("res://scripts/chase.gd")


func _init() -> void: _run.call_deferred()


func _shot(name: String, thing: Node3D, from: Vector3, to: Vector3, fov: float, size := Vector2i(1600, 1200)) -> void:
	var v := SubViewport.new()
	v.size = size
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.78, 0.70, 0.86)
	env.environment.ambient_light_energy = 0.5
	v.add_child(env)
	# A warm low sun from the front left, and a hot rim from behind.
	for q in [[Vector3(-28, 215, 0), Color(1.0, 0.90, 0.72), 0.62, true], [Vector3(-14, 20, 0), Color(1.0, 0.52, 0.22), 0.9, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = q[0]
		sun.light_color = q[1]
		sun.light_energy = q[2]
		sun.shadow_enabled = q[3]
		v.add_child(sun)
	v.add_child(thing)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.fov = fov
	cam.position = from
	cam.look_at(to)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	img.save_png("res://../blender/preview/art_%s.png" % name)
	v.queue_free()
	await process_frame


func _boat(kind: String, pose: Dictionary, outfit := "skipper", colours := {}, plaid := true) -> Node3D:
	var m: Node3D = load("res://models/%s.glb" % kind).instantiate()
	root.add_child(m)
	var crew := Crew.new()
	m.add_child(crew)
	crew.helm(kind, m, outfit, colours, plaid)
	if kind == "politie": Chase.badge(m)
	for i in 40: crew.helm_pose(0.04, pose)
	root.remove_child(m)
	return m


func _run() -> void:
	await process_frame
	var coats: Dictionary = Pursuit.COATS.merged({0: Color(0.80, 0.58, 0.44)}, true)
	var fly := {"speed": 0.8, "cheer": true, "air": true, "steer": -0.3}
	var h := _boat("boat", fly)
	h.rotation = Vector3(0.20, 0.0, 0.20)
	await _shot("sprong", h, Vector3(-4.6, 2.3, -4.3), Vector3(0.0, 0.62, 0.1), 38)
	h = _boat("boat", fly)
	h.rotation = Vector3(0.16, 0.0, 0.22)
	await _shot("icoon", h, Vector3(-2.7, 2.25, -2.9), Vector3(-0.15, 0.92, 0.55), 40, Vector2i(1400, 1400))
	h = _boat("boat", fly)
	await _shot("kop", h, Vector3(-1.5, 1.75, -1.3), Vector3(0.1, 1.25, 1.3), 34, Vector2i(1400, 1400))
	var p := _boat("politie", {"speed": 0.9, "steer": 0.3}, "officer", coats, false)
	p.rotation = Vector3(0.10, 0.0, 0.05)
	await _shot("politie", p, Vector3(-2.6, 2.6, -6.6), Vector3(0, 1.0, 0), 40)
	var cow: Node3D = load("res://models/berta.glb").instantiate()
	await _shot("berta", cow, Vector3(2.6, 2.2, -6.2), Vector3(0, 1.2, 0), 42)
	quit()
