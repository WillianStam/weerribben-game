extends SceneTree
## Pictures of Wouter jumping aboard, on every boat.
var main: Node


func _init() -> void: _run.call_deferred()


func shot(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("res://../blender/preview/enter_%s.png" % name)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5: await process_frame
	for k in ["boat", "punter", "console", "moeras"]:
		main._choose("boat", k)
		main.pursuit.level = "dorp"
		main.play_chase()
		main.countdown = 0.0
		var b = main.boat
		b.speed = 18.0
		await create_timer(0.7).timeout
		main.pursuit.start(2, 2)
		for u in main.pursuit.units: u.pos = b.pos + Vector2(3.5, 2)
		main.pursuit.wouter.leap(b.pos + Vector2(3.5, 2))
		if k == "boat":
			await create_timer(0.3).timeout
			await shot("sprong")
		await create_timer(1.6).timeout
		main.pursuit.wouter.swing = 0.6
		await create_timer(0.3).timeout
		await shot(k)
		if k == "boat":
			main.pursuit.wouter.throw_off()
			await create_timer(0.45).timeout
			await shot("vlucht")
			await create_timer(0.7).timeout
			await shot("plons")
	quit()
