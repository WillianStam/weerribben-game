extends SceneTree
## Every boat has its own height: a rowing boat slips under the low bridges, a console boat does not.
## Also: whatever you build, every bridge on every lap stays high enough.
const Map = preload("res://scripts/map.gd")
const Craft = preload("res://scripts/craft.gd")
const DT := 1.0 / 60.0
var bad := 0


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.all_boats = true
	await process_frame
	# Low bridges with open water straight ahead on both sides.
	var spots := []
	for b in Map.bridges:
		if b[5] >= Map.FIT_UNDER: continue
		var mid := Vector2(b[0], b[1])
		var way := Vector2(cos(b[2]), -sin(b[2]))
		var clear := true
		for k in range(-6, 6):
			if Map.water_distance(mid + way * k * 1.5) > -0.9: clear = false
		if clear: spots.append([mid, way, b[5]])
	check(spots.size() >= 2, "%d lage bruggen met recht water" % spots.size())
	spots.sort_custom(func(x, y): return x[2] > y[2])
	for kind in ["boat", "rubber", "console", "moeras"]:
		var good := 0
		var want := 0
		for s in spots.slice(0, 6):
			main._choose("boat", kind)
			main.play(false)
			main.countdown = 0.0
			main.set_physics_process(false)
			var boat = main.boat
			boat.place(s[0] - s[1] * 9.0, s[1], 11.0)
			boat.around = []
			var fits: bool = boat.high() <= s[2]
			var over := false
			for i in 130:
				boat.steer = 0.0
				boat.step(DT)
				if (boat.pos - s[0]).dot(s[1]) > 4.0: over = true
			want += 1
			if over == fits: good += 1
			else: print("      %s %.2f m, brug %.2f m op %s: %s" % [kind, boat.high(), s[2], s[0], "erdoor" if over else "gestopt"])
		check(good == want, "%s (%.2f m hoog): %d van %d bruggen zoals het hoort" % [kind, main.boat.high(), good, want])
	var lowest := 9.0
	for b in Map.bridges:
		if b[5] < Map.FIT_UNDER: continue
		lowest = minf(lowest, b[5])
	check(lowest > Craft.TOP, "de laagste hoge brug is %.2f m, het hoogste bouwsel %.2f m" % [lowest, Craft.TOP])
	print("KLAAR laag, fouten: ", bad)
	quit()
