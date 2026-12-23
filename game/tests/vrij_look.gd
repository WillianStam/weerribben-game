extends SceneTree
## Pictures of an offence in free sailing: the cone, the warning, the chase. godot --path game --resolution 1266x585 -s tests/vrij_look.gd
const Map = preload("res://scripts/map.gd")
const Pilot = preload("res://tests/pilot.gd")


func _init() -> void: _run.call_deferred()


func _run() -> void:
	Map.go("beulaker")
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = "beulaker"
	main._choose("boat", "boat")
	main.mood = "dag"
	main.play(false)
	main.set_physics_process(false)
	var at: int = main.life.WAIT["beulaker"][0] - 18
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 11.0)
	main.life.arrive()
	main.life._calm = 0.0
	var p := Pilot.new()
	p.at = at
	var shot := 0
	var wait := 90
	var n := 0
	while shot < 4 and n < 2400:
		n += 1
		if not main.pursuit.on: main.boat.speed = minf(main.boat.speed, 11.0)
		p.drive(main.boat, 1.0 / 60.0)
		main._physics_process(1.0 / 60.0)
		wait -= 1
		if n % 2 == 0: await process_frame
		var go := false
		match shot:
			0: go = main.life.seen() and wait < 0
			1: go = wait < 0
			2: go = wait < 0 and main.pursuit.on
			3: go = wait < 0
		if go:
			if shot == 1 or shot == 2: pass
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://../blender/preview/vrij_%d.jpg" % shot)
			shot += 1
			wait = 20
			if shot == 1: main._on_event("Over een bootje", 120)
			if shot == 2:
				for k in 4:
					if not main.pursuit.on and main.life.seen(): main._on_event("Over een bootje", 120)
				wait = 45
			if shot == 3: wait = 200
	print(shot, " beelden na ", n)
	quit()
