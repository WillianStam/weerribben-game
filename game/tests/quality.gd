extends SceneTree
## The game looks after its own speed. Run: godot --headless --path game -s tests/quality.gd
var bad := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("boat", "boat")
	main.play(false)
	main.countdown = 0.0
	main.started = true
	main.set_process(false)
	main.set_physics_process(false)
	main.options.beeld = 0.0
	var reset := func():
		main._enough = false
		main._vain = 0
		main._was = 0.0
		main._pace = 0.02
		main._slow = 0.0
		main._quality(0)
	reset.call()
	for i in 600: main._keep_up(1.0 / 60.0)
	check(main.step_ == 0 and main.world.mirrors, "op 60 beelden blijft alles mooi, met de oever in het water")
	# A slow phone that gets quicker with every step.
	for i in 3000: main._keep_up([0.040, 0.034, 0.029, 0.021, 0.018][main.step_])
	check(main.step_ == 3 and not main.world.mirrors, "een trage telefoon zakt tot het soepel is, en laat eerst de spiegeling los: stap %d" % main.step_)
	check(main.world._close.size() >= 3 and main.world._close.all(func(m): return m.get_shader_parameter("near_by") == 0.0), "en de pollen en blaadjes dichtbij ook")
	reset.call()
	for i in 3000: main._keep_up(1.0 / 30.0)
	check(main.step_ == 0 and main._enough, "vast op 30 beelden (spaarstand): beeld blijft mooi")
	for n in 3:
		main.world.detail(n)
		var stems := 0
		for c in main.world.plants._chunks.values():
			if c:
				for m in c.get_children(): stems += m.multimesh.visible_instance_count
		print("      detail %d: %d planten" % [n, stems])
	# What is new comes in with the settings of the engine, and those are far too heavy to download.
	var fat := []
	for dir in ["models", "ui", "ui/figuren"]:
		for n in DirAccess.get_files_at("res://" + dir):
			if not n.ends_with(".import"): continue
			var text := FileAccess.get_file_as_string("res://%s/%s" % [dir, n])
			if "ensure_tangents=true" in text or dir != "models" and (".jpg" in n or ".webp" in n) and "compress/mode=0" in text: fat.append(n.trim_suffix(".import"))
	check(fat.is_empty(), "niets onnodig zwaar ingepakt %s" % [fat])
	# Triangles that do not share their corners cost the phone two to six times the work.
	var loose := {}
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else (g.mesh if g is MeshInstance3D else null)
		if m == null or m is PrimitiveMesh: continue
		for i in m.get_surface_count():
			if m.surface_get_array_index_len(i) == 0 and m.surface_get_array_len(i) * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1) > 20000: loose["%s %s v%d" % [g.get_parent().get_script().resource_path.get_file() if g.get_parent().get_script() else g.get_parent().get_parent().get_script().resource_path.get_file(), g.name, m.surface_get_array_len(i)]] = g.global_position
	check(loose.is_empty(), "driehoeken delen hun hoekpunten %s" % loose)
	print("KLAAR snelheid, fouten: ", bad)
	quit()
