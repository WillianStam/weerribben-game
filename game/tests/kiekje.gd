extends "res://tests/moods.gd"
## Where does the camera stand for a photo of the friends? Round the chip shop, from every side: never inside it.
## "beeld": the photos themselves.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	var look := "beeld" in OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.hud.album.folder = "user://proef_album"
	await process_frame
	main.play_day()
	main.set_physics_process(false)
	main.set_process(false)
	var g = main.life.guests
	var in_it := 0
	var dry := 0
	var n := 0
	for i in 12:
		for turn in [0.0, 1.6, 3.1, 4.7]:
			var a := i * TAU / 12.0
			var p: Vector2 = g.Snack.at + Vector2.from_angle(a) * 8.5
			main.boat.place(p, Vector2.from_angle(a + turn))
			g.appear(p, 3)
			g.board()
			g._photo(main.boat)
			n += 1
			var e := Vector2(g._from_there.x, g._from_there.z)
			for k in 6:
				if e.lerp(p, k / 5.0).distance_to(g.Snack.at) < 4.5:
					in_it += 1
					break
			if Map.water_distance(e) > 0.0: dry += 1
			if look and turn == 1.6 and i % 2 == 0:
				g._from_there = Vector3.INF
				g._photo(main.boat)
				for k in 60:
					main._process(DT)
					await process_frame
				await _shot("kiek%02d" % i)
	check(in_it == 0, "nergens door de patatzaak heen: %d van de %d" % [in_it, n])
	check(dry == 0, "altijd vanaf het water: %d van de %d niet" % [dry, n])
	main.hud.praise.praise("Middag", "Zoek een ree", Color.RED, 0)
	for k in 30: main._process(DT)
	check(main.hud.goal.modulate.a < 0.05, "de regel bovenin wijkt voor de grote kaart")
	# The pointer to something behind you.
	var over := 0
	main.boat.place(Map.route[300], Map.route[303] - Map.route[300])
	for k in 30: main._process(DT)
	for k in 24:
		var q: Dictionary = main._pin(main.boat.pos + Vector2.from_angle(k * TAU / 24.0) * 300.0)
		if not q.seen and absf(q.at.x - main.hud.play_ui.size.x * 0.5) < 200.0 and q.at.y > main.hud.play_ui.size.y * 0.5: over += 1
	check(over == 0, "de wijzer valt nooit over je eigen boot: %d van de 24" % over)
	var shown := 0
	for k in 7:
		main.hud.hint = 0.0
		main.play(false)
		if main.hud.hint > 0.0: shown += 1
	check(shown > 0 and shown <= 4 and main.hud.hint == 0.0, "de duimen-uitleg stopt na een paar keer: %d van de 7" % shown)
	print("KLAAR kiekje, fouten: ", bad)
	quit()
