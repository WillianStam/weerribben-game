extends SceneTree
## Every page of the menu must fit on the screen, upright and lying down, and keep its place while switching.
## Run: godot --headless --path game -s tests/menu.gd
var bad := 0

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

## Everything you can press or read must lie on the screen, unless it is in a list you can scroll.
func _outside(n: Node, view: Rect2, out: Array) -> void:
	for c in n.get_children():
		if c is ScrollContainer:
			if not view.grow(1).encloses(c.get_global_rect()): out.append(c)
			continue
		if c is Control and c.is_visible_in_tree() and (c is Button or c is Label or c is PanelContainer or c is Slider) and not view.grow(1).encloses(c.get_global_rect()): out.append("%s '%s' %s" % [c.get_class(), c.get("text") if c.get("text") else "", c.get_global_rect()])
		_outside(c, view, out)

func _run() -> void:
	var keep := FileAccess.get_file_as_bytes("user://best.cfg") if FileAccess.file_exists("user://best.cfg") else PackedByteArray()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var m = main.hud.menus
	for size in [Vector2i(1266, 585), Vector2i(1200, 900), Vector2i(585, 1266)]:
		root.size = size
		for i in 6: await process_frame
		var view: Rect2 = root.get_visible_rect()
		for page in ["home", "race", "races", "jachten", "water", "vrij", "jacht", "plank", "schuur", "verhaal", "lessen", "prijzen", "kaart", "radio", "album", "opties", "nieuw", "doelen", "kopie", "natuur", "trucs"]:
			main._page(page)
			for i in 4: await process_frame
			var out := []
			_outside(m, view, out)
			check(out.is_empty() and m.page == page, "%s %s %s" % [size, page, out])
		# The shed with every boat, every spot on it and every tab.
		main.all_boats = true
		for k in main.Boat.TYPES:
			main._choose("boat", k)
			for t in ["boot", "bouw", "ik", "plank"]:
				main.tab = t
				for q in main.Craft.BOATS[k].mounts.keys() + ["verf"] if t == "bouw" else main.Dress.SLOTS.keys() if t == "ik" and k == "boat" else [""]:
					if q != "": main._choose_slot(q)
					else: main._page("schuur")
					for i in 2: await process_frame
					var out := []
					_outside(m, view, out)
					if m.panel.get_combined_minimum_size().y > m.panel.size.y + 1.0 or m.panel.get_global_rect().end.y > view.end.y + 1.0: out.append("te lang %.0f" % m.panel.get_combined_minimum_size().y)
					if not out.is_empty(): check(false, "%s schuur %s %s %s %s" % [size, k, t, q, out])
		main.all_boats = false
		main._page("race")
		var rects := []
		for k in ["boat", "punter", "console", "moeras"]:
			main._choose("boat", k)
			for i in 3: await process_frame
			rects.append(m.panel.get_global_rect())
		check(rects[0] == rects[1] and rects[1] == rects[2], "%s wisselen van boot verschuift niets" % size)
		# The longest conversation line has to fit above the edge of its paper.
		var worst := -999.0
		var bare := []
		for j in main.story.JOBS:
			for l in j.before + j.after:
				m.me = "jij2" if j.part >= 3 else "jij"
				m.talk([l], Callable())
				# Everybody has a drawing with the right face.
				if m._cast.size() != 1 or m._cast.values()[0].art == null: bare.append(l)
				await process_frame
				await process_frame
				worst = maxf(worst, m._words.position.y + m._words.get_combined_minimum_size().y - m.panel.size.y)
		check(bare.is_empty(), "%s iedereen getekend %s" % [size, bare])
		check(worst < -8.0, "%s langste zin past, ruimte %.0f" % [size, -worst])
		# Every chase and every track: the paper with its big button stays on the screen.
		var low := 0.0
		for k in main.Pursuit.LEVELS:
			main.pursuit.level = k
			main._page("jacht")
			for z in 3: await process_frame
			if m.panel.get_global_rect().end.y > m.get_global_rect().end.y: print("      te lang: ", k, " ", m.panel.get_global_rect().end.y - m.get_global_rect().end.y)
			low = maxf(low, m.panel.get_global_rect().end.y - m.get_global_rect().end.y)
		for k in main.TRACKS:
			main.lap = k
			main._page("race")
			for z in 3: await process_frame
			if m.panel.get_global_rect().end.y > m.get_global_rect().end.y: print("      te lang: ", k, " ", m.panel.get_global_rect().end.y - m.get_global_rect().end.y)
			low = maxf(low, m.panel.get_global_rect().end.y - m.get_global_rect().end.y)
		main.pursuit.level = "dorp"
		check(low <= 0.0, "%s startknop in beeld bij alle banen, %.0f over" % [size, -low])
		main.play_job(4, false)
		main.countdown = 0.0
		main.story.go()
		main._pause()
		for i in 3: await process_frame
		var o := []
		_outside(m, view, o)
		check(o.is_empty() and m.page == "uitslag", "%s pauze %s" % [size, o])
		# From the pause to the photo and the options and back, and the game is still there.
		var was: Vector2 = main.boat.pos
		main._photo()
		await process_frame
		check(m.page == "foto" and not main.shot.is_empty(), "%s foto" % size)
		main._page("pauze")
		m.options(main.options, "pauze")
		main._page("pauze")
		main._resume()
		check(main.started and main.shot.is_empty() and main.boat.pos.distance_to(was) < 1.0, "%s na foto en opties gaat het spel verder" % size)
		main._pause()
		main._job_done(true, 2, 1800, "")
		m._end_talk()
		for i in 3: await process_frame
		o = []
		_outside(m, view, o)
		check(o.is_empty() and m.page == "uitslag", "%s uitslag %s" % [size, o])
		main._main_menu()
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	# The bar of the browser comes and goes: the same way up, another size.
	root.size = Vector2i(1266, 585)
	for i in 4: await process_frame
	main.play(false)
	main.countdown = 0.0
	main._paused()
	for i in 4: await process_frame
	for size in [Vector2i(1266, 480), Vector2i(1500, 640), Vector2i(1266, 585)]:
		root.size = size
		for i in 4: await process_frame
		var out := []
		_outside(m, root.get_visible_rect(), out)
		check(out.is_empty() and m.page == "uitslag" and absf(m.panel.get_global_rect().get_center().x - root.get_visible_rect().size.x * 0.5) < 2.0, "pauze schuift mee naar %s %s" % [size, out])
	main._main_menu()
	main._page("verhaal")
	root.size = Vector2i(1266, 480)
	for i in 4: await process_frame
	var out_ := []
	_outside(m, root.get_visible_rect(), out_)
	check(out_.is_empty() and m.page == "verhaal", "en een lijst ook %s" % [out_])
	# Cards: what is written below has to fit, in two lines if need be, on narrow ones too.
	var Menus = load("res://scripts/menus.gd")
	for q in main.OUTING_CARDS:
		for w in [150.0, 170.0, 250.0]:
			for s in Menus.lines(preload("res://scripts/look.gd").body(), main.OUTING_CARDS[q][0], w, 15):
				check(preload("res://scripts/look.gd").body().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= w, "op de kaart van %s past: %s" % [q, s])
	# Two sides, and everything is on one of them.
	var there := []
	for on in ["vrij", "bak"]:
		main.outing = on
		main._page("water")
		there.append(main.hud.menus.panel.get_child_count())
	check(there[0] + there[1] == main.OUTINGS.size() and there.max() <= 8, "varen en spelletjes: %s" % [there])
	print("KLAAR menu, fouten: ", bad)
	quit()
