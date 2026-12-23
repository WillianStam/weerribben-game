extends SceneTree
## Makes the little pictures of the nature card: figures/dier_*.png
const Birds = preload("res://scripts/birds.gd")
const Nature = preload("res://scripts/nature.gd")


func _init() -> void: _run.call_deferred()


func _run() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(512, 512)
	v.transparent_bg = true
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.80, 0.88, 1.0)
	env.environment.ambient_light_energy = 0.55
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 2.6, 0)
	sun.light_energy = 1.1
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	var birds := Birds.new()
	root.add_child(birds)
	birds.setup()
	for kind in Nature.KINDS:
		var n: Node3D
		if Nature.KINDS[kind].has("many"): n = load("res://models/%s.glb" % kind).instantiate()
		else:
			n = MeshInstance3D.new()
			var b: String = {"eend": "drake", "meerkoet": "coot", "zwaan": "swan", "reiger": "heron"}[kind]
			n.mesh = birds._multi[b].mesh
			n.material_override = birds.get_children().filter(func(c): return c is MultiMeshInstance3D and c.multimesh == birds._multi[b])[0].material_override
		v.add_child(n)
		if kind == "vuurvlinder": n.rotation = Vector3(-0.2, 0.5, 0)
		var from := Vector3(1.3, 0.75, -1.5) if kind not in ["zeearend", "otter", "ringslang", "vuurvlinder"] else (Vector3(0.6, 2.2, -0.9) if kind == "vuurvlinder" else Vector3(0.8, 1.6, -1.3))
		cam.look_at_from_position(from * 4.0, Vector3.ZERO)
		cam.size = 12.0
		# Measure what it covers, then move in.
		for i in 4: await process_frame
		var r := v.get_texture().get_image().get_used_rect()
		var px := 12.0 / 512.0
		var c := (Vector2(r.position) + Vector2(r.size) * 0.5 - Vector2(256, 256)) * px
		cam.position += cam.basis.x * c.x - cam.basis.y * c.y
		cam.size = maxf(r.size.x, r.size.y) * px * 1.10
		if kind == "ijsvogel":
			cam.look_at_from_position(from * 4.0 + Vector3(0, 1.0, 0), Vector3(0, 1.0, 0))
			cam.size = 0.85
		for i in 4: await process_frame
		var img := v.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.linear_to_srgb()
		img.resize(192, 192, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://figures/dier_%s.png" % kind)
		n.free()
	print("KLAAR portretten")
	quit()
