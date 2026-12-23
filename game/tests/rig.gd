extends SceneTree
## Pictures of skippers and riders up close. Run: godot --path game --position -3000,0 --resolution 1500x1000 -s tests/rig.gd

const Crew = preload("res://scripts/crew.gd")
const World = preload("res://scripts/world.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.68, 0.76)
	env.environment.ambient_light_color = Color(0.7, 0.78, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy = 0.7
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	var turns := {"rust": {"speed": 0.2}, "rechts": {"steer": 1.0, "slip": 0.4, "speed": 0.8}, "links": {"steer": -1.0, "slip": -0.4, "speed": 0.8}, "sprong": {"air": true, "speed": 0.9, "boost": true}}
	for sheet in ["schippers", "planken"]:
		var made: Array[Node3D] = []
		var col := 0
		for name in (["boat", "punter", "console", "moeras"] if sheet == "schippers" else ["plank", "kneeboard", "wakeboard", "band"]):
			var row := 0
			for state in turns:
				for view in 2 if sheet == "planken" else 2:
					var m: Node3D = load("res://models/%s.glb" % name).instantiate()
					stage.add_child(m)
					made.append(m)
					var c := Crew.new()
					m.add_child(c)
					var s: Dictionary = turns[state].duplicate()
					if sheet == "schippers":
						c.helm(name, m)
						for i in 60: c.helm_pose(1.0 / 60.0, s)
						m.position = Vector3(col * 3.7 + view * 1.8, -row * 2.4, 0)
						m.rotation.y = 2.5 if view == 0 else 0.5
						m.position -= m.basis * Vector3(0, 0, [1.2, 1.7, 0.4, 0.4][col])
					else:
						s.edge = s.get("steer", 0.0)
						if state == "sprong": s.trick = "left"
						c.ride(name)
						for i in 60: c.ride_pose(1.0 / 60.0, s, Vector3(0, 0.3, -1))
						m.position = Vector3(col * 2.8 + view * 1.35, -row * 2.4, 0)
						m.rotation.y = 2.3 if view == 0 else 0.7
						m.rotate_object_local(Vector3.BACK, -s.edge * 0.5)
				row += 1
			col += 1
		cam.size = 9.8 if sheet == "planken" else 11.5
		cam.position = Vector3(6.6 if sheet == "schippers" else 4.9, -1.3, 20)
		cam.position += Vector3(0, 7.0, 0)
		cam.look_at(Vector3(cam.position.x, -2.75, 0))
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../blender/preview/rig_%s.png" % sheet)
		for m in made: m.queue_free()
	quit()
