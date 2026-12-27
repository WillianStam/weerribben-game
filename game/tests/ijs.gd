extends "res://tests/moods.gd"
## The ice in winter: lies on the water, breaks where you sail, is there again later, and never stops a boat. -- <place>
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = Map.place
	main.all_boats = true
	main.play(false)
	main.lesson.stop()
	var ice = main.world.ijs
	main.world.mood("dag")
	check(not ice.on and not ice.visible, "overdag geen ijs")
	main.world.mood("winter")
	check(ice.on and ice.fields.size() >= (2 if Map.place in ["beulaker", "zwartsluis"] else 6), "%d velden, %d schotsen" % [ice.fields.size(), ice._many.instance_count if ice._many else 0])
	check(ice.fields.all(func(f): return f.floes.all(func(q): return Map.water_distance(q.p) < -0.6)), "allemaal in het water")
	var trees: Array = main.world.winter.find_children("kerstboom*", "MeshInstance3D", true, false)
	check(not trees.is_empty() and trees.all(func(g): return g.material_override is ShaderMaterial and g.material_override.get_shader_parameter("bright") > 1.0), "de lampjes in %d kerstbomen branden" % trees.size())
	var first := [0]
	ice.broke.connect(func(yes): first[0] += int(yes))
	var b = main.boat
	var slow := 0
	var ms := 0
	var n := 0
	for f in ice.fields:
		var i := Map.nearest_route(f.p)
		var from: Vector2 = Map.route[posmod(i - 3, Map.route.size())]
		b.place(from, f.p - from, 14.0)
		for k in 110:
			b.steer = 0.0
			b.step(DT)
			var t := Time.get_ticks_usec()
			ice.step(DT, b)
			ice.update(DT, k * DT, b)
			ms += Time.get_ticks_usec() - t
			n += 1
		if b.speed < 5.0: slow += 1
	check(first[0] >= ice.fields.size() * 0.8, "%d van de %d gebroken" % [first[0], ice.fields.size()])
	check(slow <= ice.fields.size() / 4, "je vaart gewoon door (%d keer traag)" % slow)
	var out := 0
	for f in ice.fields: out += f.floes.filter(func(q): return Map.water_distance(q.p) > -0.3).size()
	check(out == 0, "geen schots op de kant")
	b.pos = Vector2(-900, -600)
	ice.step(DT, b)
	check(ice.fields.all(func(f): return not f.done), "later weer dichtgevroren")
	print("      %.0f us per beeld" % (float(ms) / n))
	print("KLAAR ijs, fouten: %d" % bad)
	quit()
