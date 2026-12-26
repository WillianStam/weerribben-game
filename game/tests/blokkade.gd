extends SceneTree
## Every road block leaves a way through that is really free, and there are enough places for one. -- <place>
const Map = preload("res://scripts/map.gd")
var bad := 0


func _init() -> void: _run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args(): Map.go(a)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false)
	main.set_process(false)
	var q = main.pursuit
	var tried := 0
	var made := 0
	var shut := 0
	for i in range(0, Map.route.size(), 12):
		var at: Vector2 = Map.route[i]
		main.boat.place(at, Map.route[(i + 2) % Map.route.size()] - at, 15.0)
		tried += 1
		q._barricade()
		if q._gate.is_empty(): continue
		made += 1
		if not q.way_through(q._gate.open, q._gate.d): shut += 1
		q._no_gate()
		for u in q.units: u.queue_free()
		q.units.clear()
	print("      %s: %d keer geprobeerd, %d blokkades, %d dicht" % [Map.place, tried, made, shut])
	if shut > 0: bad += 1
	if made < (4 if Map.place in ["beulaker", "zwartsluis"] else 12): bad += 1
	print("KLAAR blokkade, fouten: %d" % bad)
	quit()
