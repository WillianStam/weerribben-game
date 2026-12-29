extends SceneTree
## Takes the pictures of the two trees that stand far away: summer and winter, from two sides. Copy to game/tests to run; OUT = folder. Then bomenfoto.py.
const World = preload("res://scripts/world.gd")
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	var out := OS.get_environment("OUT")
	for file in ["alder", "willow"]:
		var box := AABB()
		var node := Node3D.new()
		var painted := Image.new()
		painted.load_png_from_buffer(FileAccess.get_file_as_bytes("res://map/leaf_%s.bin" % file))
		painted.generate_mipmaps()
		var leaf := ShaderMaterial.new()
		leaf.shader = Shader.new()
		var code: String = World.LEAF.replace("render_mode cull_disabled;", "render_mode cull_disabled, unshaded;")
		code = code.replace("own = 0.86 + 0.28 * fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 437.5);", "own = 1.0;").replace("	EMISSION = bare * LAMP * shone * 2.2;\n", "")
		leaf.shader.code = code
		leaf.set_shader_parameter("leaves", ImageTexture.create_from_image(painted))
		if file == "willow": leaf.set_shader_parameter("straight", 1.0)
		for mesh in World._meshes(file):
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			box = box.merge(mesh.get_aabb())
			for k in mesh.get_surface_count():
				var m: Material = mesh.surface_get_material(k)
				if not m.albedo_texture: mi.set_surface_override_material(k, leaf)
				else:
					var b: StandardMaterial3D = m.duplicate()
					b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mi.set_surface_override_material(k, b)
			node.add_child(mi)
		print("MEET ", file, " ", box)
		var view := SubViewport.new()
		view.size = Vector2i(1024, 1024)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		view.add_child(node)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var side: float = {"alder": 7.6, "willow": 6.6}[file]
		cam.size = side
		cam.far = 60.0
		cam.position = Vector3(0, side * 0.5 - 0.3, 30)
		view.add_child(cam)
		cam.current = true
		for cold in 2:
			RenderingServer.global_shader_parameter_set("snow", float(cold))
			RenderingServer.global_shader_parameter_set("fall", 0.0)
			RenderingServer.global_shader_parameter_set("bloom", 0.0)
			for k in 2:
				node.rotation.y = k * 1.9
				for i in 6: await process_frame
				view.get_texture().get_image().save_png("%s/%s_%d%d.png" % [out, file, cold, k])
		view.queue_free()
	quit()
