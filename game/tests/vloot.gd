extends SceneTree
## Every boat from close by, in front and behind, with what it costs. With a window:
## godot --path game --position -3000,0 --resolution 1000x500 -s tests/vloot.gd [-- boat punter]   -> blender/preview/vloot_*.png
const ALL := ["boat", "punter", "console", "sloep", "visser", "fluister", "speed", "rubber", "ton", "ski", "zwaan", "moeras", "politie", "politieski", "rondvaart", "zeilboot", "kano", "sup", "berta", "koepont", "ijsvogel", "otter", "roerdomp", "ree", "ooievaar", "zeearend", "molen", "tjasker", "toren", "kerktoren", "weidemolen", "speeltuin", "werk_schuur", "werk_zaak", "werk_gras", "werk_hok", "sneeuwpop", "kerstboom", "otternest", "ringslang", "banaan", "verhuizing", "heli", "eiland", "vlot", "snackbar", "klomp", "eend", "plank", "kneeboard", "wakeboard", "band", "hoepel", "kaplaars"]


func _init() -> void: _run.call_deferred()


func _run() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.68, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.70, 0.80)
	env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.7, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.42, 0.42)
	floor_.material_override = m
	floor_.position.y = -0.02
	root.add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	var only := OS.get_cmdline_user_args()
	for name_ in ALL:
		if not only.is_empty() and not name_ in only: continue
		if not ResourceLoader.exists("res://models/%s.glb" % name_): continue
		var b: Node3D = load("res://models/%s.glb" % name_).instantiate()
		root.add_child(b)
		var tris := 0
		var draws := 0
		var box := AABB()
		for g in b.find_children("*", "MeshInstance3D", true, false):
			for s in g.mesh.get_surface_count():
				var a: Array = g.mesh.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
				draws += 1
			var q: AABB = g.global_transform * g.get_aabb()
			box = q if box.size == Vector3.ZERO else box.merge(q)
		print("%-11s %6d driehoeken  %2d keer tekenen  %s" % [name_, tris, draws, box.size.snapped(Vector3.ONE * 0.01)])
		var far := maxf(box.size.z, box.size.y * 1.8) * 1.72
		var mid := box.get_center()
		for k in 2:
			cam.position = mid + Vector3([-0.62, 0.66][k], 0.42, [-0.78, 0.76][k]).normalized() * far
			cam.look_at(mid)
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../blender/preview/vloot_%s_%d.png" % [name_, k])
		b.free()
	quit()
