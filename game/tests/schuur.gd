extends SceneTree
## The shed: every boat in its own place, the new colour on it at once, extras with the stars, and nothing left behind when you sail.
const Workshop = preload("res://scripts/workshop.gd")
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func extras() -> int:
	return main.workshop._places[main.workshop.place].find_children("extra*", "", true, false).filter(func(c): return c.visible).size()


func colour(part: String) -> Color:
	for g in main.workshop.stand.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var m: Material = g.mesh.surface_get_material(i)
			if m and m.resource_name == part: return g.get_active_material(i).albedo_color
	return Color.TRANSPARENT


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.story.done = {}
	main._page("schuur")
	await process_frame
	check(main.workshop.visible, "de schuur staat er")
	for k in Workshop.PLACE_OF:
		if main.Rider.BOARDS.has(k): continue
		main._choose_bench(k)
		await process_frame
		check(main.workshop.place == Workshop.PLACE_OF[k] and main.kind == k and main.hud.menus.page == "schuur", "%s in %s" % [k, Workshop.NAMES[main.workshop.place]])
		main._choose_paint(1)
		check(colour(main.COAT[k]).is_equal_approx(main.PAINTS[1].show), "%s meteen rood" % k)
		main._choose_paint(0)
	main._choose_bench("board")
	main._choose_bench("plank")
	check(main.workshop.place == "werk_gras" and main.bench, "plankje op het gras")
	main._choose_bench("band")
	check(main.workshop.place == "werk_hok", "trekkerband in het schuurtje")
	main._choose_bench("wakeboard")
	check(main.plank == "wakeboard" and main.workshop.place == "werk_winkel" and main.hud.menus.page == "schuur", "wakeboard gekozen, nog steeds in de schuur")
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
