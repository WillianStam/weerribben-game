extends SceneTree
## A picture of every shot of the films, two thirds in. Run without --headless, one place at a time:
## -s tests/scene_look.gd -- 0 1 2   (parts of the story, or slot)
const Map = preload("res://scripts/map.gd")
const Scene = preload("res://scripts/scene.gd")


func _init() -> void: _run.call_deferred()


func _run() -> void:
	var picks := Array(OS.get_cmdline_user_args()).map(func(a): return a if a in ["slot", "vlot"] else int(a))
	Map.go("beulaker" if picks[0] is String and picks[0] == "slot" or picks[0] is int and picks[0] == 10 else "giethoorn" if picks[0] is int and picks[0] == 9 else "zwartsluis" if picks[0] is int and picks[0] == 12 else "kalenberg" if picks[0] is int and picks[0] in [13, 14] else "belt")
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main._choose("boat", "boat")
	main.game = "story"
	for w in picks:
		main.menu_open = true
		main.hud.menu_open(true)
		var ended := [0]
		main.scene.begin(w, func(): ended[0] += 1)
		for i in Scene.FILMS[w].shots.size():
			var wait: float = Scene.FILMS[w].shots[i].sec * 0.66
			while main.scene.on and main.scene.shot == i and main.scene.t < wait:
				main._process(0.05)
				main.boat.time += 0.05
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png("res://../blender/preview/film_%s_%d.png" % [w, i])
			while main.scene.on and main.scene.shot == i: main._process(0.05)
		print("film %s: klaar %d keer" % [w, ended[0]])
	quit()
