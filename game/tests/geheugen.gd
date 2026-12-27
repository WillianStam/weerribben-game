extends "res://tests/race.gd"
## Does anything stay behind? Everything you can start is started and stopped again, over and over; some
## things are made only once, on the way, so it may take a few rounds before it stands still. But still it has to stand.
func _now() -> Array:
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]

func _run() -> void:
	Map.go("belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	var all := {
		"vrij": func(): main.mode = "boat"; main._set_player(); main.play(false),
		"race": func(): main.lap = "gracht" if false else "dorp"; main.play(true),
		"strijd": func(): main.Strijd.wanted = true; main.lap = "dorp"; main.play(true),
		"plank": func(): main.mode = "board"; main._set_player(); main.play(true),
		"jacht": func(): main.mode = "boat"; main._set_player(); main.play_chase(),
		"banaan": func(): main.play_banana(),
		"nat": func(): main.play_fight(),
		"zoek": func(): main.play_hide("belt"),
		"kalender": func(): main.play_calendar("belt"),
		"gitaar": func(): main.play_guitar(),
		"bak": func(): main.play_grill(),
		"koor": func(): main.play_choir(),
		"keil": func(): main.play_still("keil"),
		"bom": func(): main.play_still("bom"),
		"touw": func(): main.play_still("touw"),
		"fierljep": func(): main.play_still("fierljep"),
		"mand": func(): main.play_still("mand"),
		"zeilen": func(): main.play_sailing(),
		"steek": func(): main.play_still("steek"),
		"helling": func(): main.play_still("helling"),
		"dag": func(): main.play_day(),
		"klus": func(): main.play_job(0, false),
		"vlot": func(): main.play_job(70, false),
		"menus": func(): for p in ["home", "verhaal", "race", "plank", "jacht", "schuur", "water", "vrij", "prijzen", "album"]: main._page(p),
	}
	var only := OS.get_cmdline_user_args()
	for name in all:
		if not only.is_empty() and name not in only: continue
		var seen := []
		var still := 0
		for k in 16:
			all[name].call()
			for i in 90:
				main._physics_process(DT)
				if i % 3 == 0: main._process(DT * 3.0)
				if i % 30 == 0: await process_frame
			main._main_menu()
			for i in 3: await process_frame
			main._process(DT)
			await process_frame
			seen.append(_now())
			if k > 0 and absi(seen[k][0] - seen[k - 1][0]) <= 1 and absi(seen[k][1] - seen[k - 1][1]) <= 3: still += 1
			else: still = 0
			if still >= 2: break
		var a: Array = seen[0]
		var b: Array = seen[-1]
		check(still >= 2, "%-9s staat stil na %d keer: nodes %+d, dingen %+d, bronnen %+d, wezen %+d, %+.2f MB  (nu %d nodes, %.0f MB)" % [name, seen.size(), b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3], b[4] - a[4], b[0], b[4]])
	print("KLAAR geheugen, fouten: %d" % bad)
	quit()
