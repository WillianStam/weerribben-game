extends "res://tests/drukte_look.gd"
## The photo album: photos come by themselves, are kept, and can be thrown away. Run with a window; "staand" for upright.
func _page_shot(n: String) -> void:
	for i in 10:
		main._process(DT)
		await process_frame
	await _shot(n)

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	look = true
	main.set_process(false)
	var tall := "staand" in OS.get_cmdline_user_args()
	var n := "albumv" if tall else "album"
	var a = main.hud.album
	a.folder = "user://album_test%d" % (1 if tall else 0)
	for q in a.photos.duplicate(): a.photos.erase(q)
	a.fetch()
	while not a.photos.is_empty(): a.remove(0)
	main._page("album")
	await _page_shot(n + "0")
	main.play(false)
	main.world.mood("dag")
	main.set_physics_process(false)
	main.hud.chores.hide_now()
	await _go(430, 10)
	var p := Pilot.new()
	p.at = 430
	var g = main.life.guests
	g.appear(main.boat.pos + Vector2(3, 0), 3)
	g.board()
	await _tick(p, 60, "clean", true)
	g._wish = 3
	g._wish_t = 20.0
	g._done = 0.0
	for i in 600:
		main.boat.speed = 0.0
		main.life.step(DT, true)
		main._process(DT)
		await process_frame
		if a.photos.size() == 1 and a._t > 0.6: break
	check(a.photos.size() == 1, "de foto waar ze om vroegen")
	await _shot(n + "1")
	main.life.mate.appear(main.boat.pos + Boat.dir(main.boat.yaw) * 12.0, 0)
	await _tick(p, 130, "clean", true)
	for i in 1500:
		await _tick(p, 1)
		if a.waiting(): break
	await _shot(n + "2")
	check(a.photos.size() == 1, "nog niet bewaard zolang je hard vaart")
	a.settle()
	check(a.photos.size() == 2, "je vriend midden in een truc")
	for i in 2: a.image(i).save_png("res://../blender/preview/mood_print%d%s.png" % [i, "v" if tall else ""])
	var again = load("res://scripts/album.gd").new()
	again.folder = a.folder
	root.add_child(again)
	check(again.photos.size() == 2 and again.image(1).get_size() == Vector2i(800, 600), "bewaard voor de volgende keer")
	var one: Image = a.image(0)
	for i in 26: a.keep(one.duplicate(), "Vol %d" % i)
	check(a.photos.size() == 24 and DirAccess.get_files_at(a.folder).size() == 25, "niet meer dan 24, de oudste gaat weg")
	# What one costs, picture by picture, and the saving of it.
	var times := []
	for i in 4: await process_frame
	var t := Time.get_ticks_usec()
	a.take(main.cam.global_position, main.body.global_position, 40.0, "Meting")
	for i in 6:
		await process_frame
		times.append("%.1f" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
	a.settle()
	print("ms per beeld rond een foto: ", times, "  bewaren: %.1f" % ((Time.get_ticks_usec() - t) / 1000.0))
	main._page("album")
	await _page_shot(n + "3")
	main.hud.menus._hold(a, 23, main._share)
	await _page_shot(n + "4")
	var kept: int = a.photos.size()
	var card: Image = await a.card(23)
	card.save_png("res://../blender/preview/mood_kaartje.png")
	check(card.get_size() == Vector2i(1080, 1350) and a.photos.size() == kept, "een kaart om te delen, het album blijft zoals het was")
	while not a.photos.is_empty(): a.remove(0)
	check(DirAccess.get_files_at(a.folder).size() == 1, "weggegooid is weg")
	print("KLAAR album, fouten: %d" % bad)
	quit()
