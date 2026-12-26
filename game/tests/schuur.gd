extends SceneTree
## The shed: every boat in its own place, the new colour on it at once, extras with the stars, and nothing left behind when you sail.
const Workshop = preload("res://scripts/workshop.gd")
const Craft = preload("res://scripts/craft.gd")
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func extras() -> int:
	return main.workshop._places[main.workshop.place].find_children("extra*", "", true, false).filter(func(c): return c.visible).size()


## Is there fresh red paint on what stands there: as a material, or in the corners of the mesh.
func red() -> bool:
	var want: Color = main.PAINTS[1].show
	var deep := Vector3(want.r, want.g, want.b)
	for g in main.workshop.stand.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var m: Material = g.get_active_material(i)
			if m is StandardMaterial3D and m.albedo_color.is_equal_approx(want): return true
			var cols = g.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
			if cols != null:
				for c in cols:
					# The same red, or that red in the shade.
					var q := Vector3(c.r, c.g, c.b)
					var k := q.dot(deep) / deep.length_squared()
					if k > 0.75 and q.distance_to(deep * k) < 0.012: return true
	return false


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.story.done = {}
	main._page("schuur")
	await process_frame
	check(main.workshop.visible, "de schuur staat er")
	main.all_boats = true
	main.story.done = {0: 3}
	for k in Craft.BOATS:
		main._choose_tab("boot")
		main._choose_item(k)
		await process_frame
		check(main.workshop.place == Craft.BOATS[k].place and main.kind == k and main.hud.menus.page == "schuur", "%s in %s" % [k, Workshop.NAMES[main.workshop.place]])
		main._choose_paint(1)
		check(red(), "%s meteen rood" % k)
		main._choose_paint(0)
		# Everything that fits on it can be bolted on, and shows.
		main._choose_tab("bouw")
		for q in Craft.BOATS[k].mounts:
			main._choose_slot(q)
			for part in Craft.fits(k, q):
				main._choose_item(part)
				var there: bool = main.workshop.stand.find_child("deel_" + q, true, false) != null
				if part not in ["", "dubbel"] and not there: check(false, "%s: %s %s zit er niet op" % [k, q, part])
				var tuned: Dictionary = main.Craft.tuned(k, main.Boat.TYPES[k], main.parts[k])
				if tuned.high > Craft.TOP + 0.001 or tuned.cruise < 10.0 or tuned.turn < 1.5: check(false, "%s met %s: onbestuurbaar" % [k, part])
			main._choose_item(Craft.fits(k, q)[-1])
		await process_frame
		await process_frame
		check(main._rings().size() == Craft.BOATS[k].mounts.size(), "%s vol gebouwd: %s" % [k, ", ".join(main.parts[k].values())])
	main.parts = {}
	main.all_boats = false
	main.story.done = {}
	# What you have not earned you may try on, but not take along.
	main._choose("boat", "boat")
	main._choose_tab("bouw")
	main._choose_slot("motor")
	var dear: Array = Craft.PARTS.motor.keys().filter(func(q): return Craft.PARTS.motor[q].need > 0 and Craft.fits("boat", "motor").has(q))
	main._choose_item(dear[0])
	check(main.workshop.stand.find_child("motor", true, false) != null and main.parts.boat.motor == dear[0], "%s gepast" % dear[0])
	main._page("home")
	check(main.parts.boat.get("motor", "") == "", "en weer afgegeven bij de deur")
	# A boat that is not yours yet can be looked at.
	main._choose_tab("boot")
	var had: Dictionary = main.story.done.duplicate()
	main.story.done = {}
	for k in 23: main.story.done[main.Story.FIRST + k] = 1
	check(not main._owned("koffer") and "nog 1 opdracht." in main._lack("koffer"), "De Koffer komt pas als het vlot af is")
	main.story.done[main.Story.FIRST + 23] = 1
	check(main._owned("koffer"), "en dan is hij van jou")
	main.story.done = had
	main._choose_item("speed")
	check(main.workshop._what == "speed" and main.kind == "boat", "speedboot bekeken, roeiboot blijft van jou")
	main._choose_tab("ik")
	for q in main.Dress.WHAT:
		main._choose_slot(q)
		for w in main.Dress.WHAT[q]:
			main._choose_item(w)
			await process_frame
			if main.Dress.me[q][0] != w: check(false, "%s %s niet aan" % [q, w])
		main._choose_colour(2)
	check(main.Dress.me.vest[1] == 2 and not main.Dress.plain(), "poppetje aangekleed")
	main.Dress.set_all({})
	main._choose_tab("plank")
	main._choose_item("plank")
	check(main.workshop.place == "werk_gras", "plankje op het gras")
	main._choose_item("band")
	check(main.workshop.place == "werk_hok", "trekkerband in het schuurtje")
	main._choose_item("wakeboard")
	check(main.plank == "wakeboard" and main.workshop.place == "werk_winkel" and main.hud.menus.page == "schuur", "wakeboard gekozen, nog steeds in de schuur")
	# Weather comes with the stars.
	main.mood = "nacht"
	main._page("vrij")
	check(main.mood == "dag" and main.waters == "belt", "zonder sterren: overdag, vanuit Belt-Schutsloot")
	main._page("schuur")
	check(extras() == 0, "zonder sterren is het kaal")
	for q in [[2, 1], [4, 2], [9, 3], [15, 4]]:
		for i in q[0]: main.story.done[i] = 3
		main._page("schuur")
		check(extras() == q[1], "%d sterren: %d extra's" % [main.story.total(), q[1]])
	main._page("home")
	await process_frame
	check(not main.workshop.visible, "hoofdmenu: schuur weg")
	main._page("schuur")
	main.play(false)
	await process_frame
	await process_frame
	check(not main.workshop.visible and main.mode == "boat" and main.cam.position.y < 60.0, "varen: camera terug op het water")
	print("KLAAR schuur, fouten: ", bad)
	quit()
