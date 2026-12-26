extends SceneTree
## Pictures of the page with the tricks, and a check that every one of them comes round. -s tests/trucs_look.gd [-- alles]
var main: Node
var faults := 0


func _init() -> void: _run.call_deferred()


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/truc_%s%s.png" % ["t_" if root.size.y > root.size.x else "", name])


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	main._page("home")
	for i in 10: await process_frame
	if DisplayServer.get_name() != "headless": await snap("home")
	var score: int = main.score
	main._page("trucs")
	if DisplayServer.get_name() != "headless":
		for q in [["boat", "1", 2, 0.55], ["boat", "combo", 3, 1.0], ["wakeboard", "2", 6, 0.8], ["kneeboard", "1", 4, 0.45], ["boat", "basis", 1, 1.4], ["band", "3", 0, 0.7], ["kneeboard", "water", 0, 0.55], ["kneeboard", "water", 3, 1.0], ["wakeboard", "water", 2, 0.6], ["wakeboard", "dorp", 0, 0.5], ["kneeboard", "dorp", 1, 0.5], ["plank", "dorp", 2, 0.05]]:
			main._trick_with(q[0])
			main.show.turn_to(q[1])
			main.show.choose(q[2])
			main.hud.menus.tricks(main.show)
			for i in 4000:
				await process_frame
				if main.show.t > q[3]: break
			await snap("%s_%s" % [q[0], q[1]] if q[1] != "dorp" else "dorp_%d" % q[2])
	# All of them, quickly.
	var made := {}
	for who in ["boat", "plank", "kneeboard", "wakeboard", "band"]:
		main._trick_with(who)
		main.boat.event.connect(func(_a, _b): faults += 1)
		for k in main.show.kinds():
			main.show.turn_to(k[0])
			for i in main.show.list().size():
				main.show.choose(i)
				var most := 0
				var turns := 0.0
				var top := 0.0
				for f in 260:
					main.show.step(1.0 / 60.0, main.boat)
					most = maxi(most, main.boat.moves.size())
					turns = maxf(turns, main.boat.tricks_in_air)
					top = maxf(top, main.boat.y)
					if main.show.t > main.show._long + 0.1: break
				var want: int = 2 if k[0] == "combo" else int(i != 1) if k[0] == "dorp" else int(k[0]) if k[0] != "basis" else 1 if i == 2 else 0
				if int(turns) != want:
					faults += 1
					print("FOUT ", who, " ", k[0], " ", main.show.title(), " draait ", turns, " van ", want)
				made[who + k[0]] = snappedf(maxf(made.get(who + k[0], 0.0), top), 0.1)
	print("hoogste sprong ", made)
	main._page("home")
	for i in 5: await process_frame
	if main.score != score or main.show.on or main.mode != "boat" or main.pending != 0: faults += 1; print("FOUT na afloop ", main.score, main.mode, main.pending)
	print("KLAAR trucs, fouten: ", faults)
	quit()
