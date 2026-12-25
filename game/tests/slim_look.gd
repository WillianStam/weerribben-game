extends SceneTree
## The boats side by side: above as they were, below with their colours in one mesh. Also counts what has to be drawn.
const Craft = preload("res://scripts/craft.gd")
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	var w := Node3D.new()
	root.add_child(w)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(5.2, 3.6, 7.5)
	cam.look_at(Vector3(0, 0.4, 0))
	cam.fov = 42
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.65, 0.75)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.75, 0.8)
	w.add_child(env)
	for slim in 2:
		for f in ["boat", "console", "punter", "moeras"]:
			var m: Node3D = load("res://models/%s.glb" % f).instantiate()
			w.add_child(m)
			Craft.paint(m, f, Color(0.85, 0.25, 0.12))
			if slim: Craft.slim(m, f)
			var n := 0
			for g in m.find_children("*", "MeshInstance3D", true, false): n += g.mesh.get_surface_count()
			print(f, " ", "na" if slim else "voor", " ", n)
			for i in 6: await process_frame
			root.get_texture().get_image().save_png("user://slim_%d_%s.png" % [slim, f])
			m.queue_free()
			await process_frame
	quit()
