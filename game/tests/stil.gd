extends SceneTree
## The quiet spot in Kalenberg: racing by gives a hush, floating brings out the pups, once per trip.
## Run: godot --path game -s tests/stil.gd  (with a window it also takes pictures)
const Map = preload("res://scripts/map.gd")
const DT := 1.0 / 60.0
var bad := 0

func _init() -> void: _run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	for place in ["belt", "kalenberg"]:
		Map.go(place)
		var main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		main._choose("boat", "boat")
		main.waters = place
		main.play(false)
		main.world.mood("dag")
		main.countdown = 0.0
		var stil = main.life.stil
		if place == "belt":
			check(stil.at == Vector2.INF and stil.blocks(main.boat.pos).is_empty(), "belt: geen stil gebied")
			main.life.step(DT, true)
			main.queue_free()
			await process_frame
			continue
		var at: Vector2 = stil.at
		var i := Map.nearest_route(at)
		print("      plek ", at.round(), " bij punt ", i, ", water ", snappedf(Map.water_distance(at), 0.1))
		check(at != Vector2.INF and Map.water_distance(at) < -1.4 and Map.route[i].distance_to(at) > 6.0, "ligt in het water, naast het rondje")
		check(at.distance_to(main.life.snack.at) > 80.0, "ver van De Natte Hap")
		var said := [0, 0]
		stil.seen.connect(func(): said[0] += 1)
		stil.rushed.connect(func(): said[1] += 1)
		var n := Map.route.size()
		var from: Vector2 = Map.route[posmod(i - 14, n)]
		main.boat.place(from, Map.route[posmod(i - 12, n)] - from)
		for k in 130:
			var p: Vector2 = Map.route[posmod(i - 14 + k / 4, n)]
			main.boat.pos = p
			main.boat.speed = 17.0
			main.life.step(DT, true)
		check(said == [0, 1] and stil.calm == 0.0, "hard voorbij: Ssst, een keer")
		var r: Vector2 = Map.route[posmod(i - 3, n)]
		main.boat.place(r, at - r)
		main.boat.speed = 0.0
		for k in 60 * 6:
			main.boat.speed = 1.0
			main.life.step(DT, true)
			main._process(DT)
			if k == 60 * 5 and DisplayServer.get_name() != "headless":
				main.world.arrive(main.boat.pos)
				for z in 60:
						main._process(DT)
						await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://../blender/preview/stil_0.png")
				main.set_process(false)
				for eye in [[Vector3(3.2, 2.0, 3.2), "1"], [Vector3(9, 5, 9), "2"]]:
					main.cam.position = Vector3(at.x, 0, at.y) + eye[0]
					main.cam.look_at(Vector3(at.x, 0.4, at.y))
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://../blender/preview/stil_%s.png" % eye[1])
		check(said[0] == 1 and stil.calm == 1.0 and main.prizes.counts.get("stil", 0.0) == 1.0, "stil liggen: de pups komen kijken, een keer")
		check(stil._pups.all(func(p): return p.visible), "alle zes te zien")
		check(main.radio.soft > 0.9, "de radio zakt weg")
		main.boat.speed = 15.0
		for k in 90:
			main.boat.speed = 15.0
			main.life.step(DT, true)
		main._process(DT)
		check(stil.calm < 0.05 and not stil._pups.any(func(p): return p.visible), "gas erop: laarzen leeg")
		stil.reset()
		check(not stil._met, "volgende tocht weer")
	print("KLAAR stil gebied, fouten: ", bad)
	quit()
