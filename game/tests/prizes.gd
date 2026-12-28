extends SceneTree
## Ducks can be reached and picked up, medals are given once, the job of the day changes and everything is kept.
## Run: godot --headless --path game -s tests/prizes.gd
var bad := 0

func _init() -> void: _run.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _run() -> void:
	var keep := FileAccess.get_file_as_bytes("user://best.cfg") if FileAccess.file_exists("user://best.cfg") else PackedByteArray()
	if not keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var p = main.prizes
	var won := []
	p.won.connect(func(a, _b, _c): won.append(a))
	main.mode = "boat"
	main._set_player()
	main.play(false)
	# From the lap to every duck over the water.
	var nav = preload("res://scripts/nav.gd").new()
	var seen := {}
	var list: Array[int] = [nav.afloat(main.Map.route[2])]
	seen[list[0]] = true
	var at := 0
	while at < list.size():
		var c := list[at]
		at += 1
		for i in 8:
			if nav._bytes[c * 4] >> i & 1:
				var n: int = c + nav.WAYS[i].y * nav.nx + nav.WAYS[i].x
				if not seen.has(n):
					seen[n] = true
					list.append(n)
	for i in p.DUCKS.size():
		var c: int = nav.afloat(p.DUCKS[i], 1)
		check(c >= 0 and seen.has(c), "eendje %d over water bereikbaar, %.1f m van de kant" % [i + 1, -main.Map.water_distance(p.DUCKS[i])])
	var before: int = main.radio.total
	for i in p.DUCKS.size():
		main.boat.place(p.DUCKS[i] + Vector2(6, 0), Vector2(-1, 0))
		for k in 90: main._physics_process(1.0 / 60.0)
	check(p.ducks.size() == 20, "alle eendjes opgepakt: %d %s" % [p.ducks.size(), range(20).filter(func(i): return not p.ducks.has(i))])
	for k in 900: p.step(1.0 / 60.0, main.boat)
	check(won.count("Medaille: Badmeester") == 1 and won.count("Medaille: Eendenkoning") == 1, "eendenmedailles precies een keer: %s" % [won])
	check(main.radio.total - before >= 20 * p.DUCK_POINTS + 2 * p.MEDAL_POINTS, "punten voor de radio: %d" % (main.radio.total - before))
	check(main.body.get_children().filter(func(n): return n.has_meta("model")).size() == 2, "eend op de boeg")
	main._set_player()
	check(main.body.get_children().filter(func(n): return n.has_meta("model")).size() == 2, "eend op de boeg na wisselen van boot")
	for e in [["Over de boomstam", "stam"], ["Over de sloep!", "over"], ["Over de brug", "brug"], ["Rakelings langs de kano", "langs"], ["Helikopter kwijt!", "heli"]]:
		var had: float = p.counts.get(e[1], 0.0)
		main._on_event(e[0], 50)
		check(p.counts.get(e[1], 0.0) == had + 1.0, "'%s' telt als %s" % e)
	# A day later there is another job, and doing it pays once.
	var names := {}
	for d in 40:
		p.new_day(30000 + d)
		names[p.job()[2]] = true
	check(names.size() == p.DAILY.size(), "alle dagklussen komen voorbij: %d" % names.size())
	# First hand out what is still waiting: on some dates the real job of today was done further up already.
	for k in 900: p.step(1.0 / 60.0, main.boat)
	won.clear()
	for k in 30: p.add(p.job()[0], 1.0)
	for k in 900: p.step(1.0 / 60.0, main.boat)
	check(won.count("Klus van de dag klaar!") == 1, "dagklus telt een keer: %s" % [won])
	# The small jobs: always three different ones, each finished once and then replaced by another.
	won.clear()
	var said := []
	p.went.connect(func(i): said.append(i))
	var had_done: int = p.chores_done
	for round_ in 40:
		var c: Array = p.CHORES[p.chores[round_ % 3][0]]
		for k in p.chore_size(round_ % 3): p.add(c[0], 1.0)
		var now: Array = p.chores.map(func(d): return d[0])
		check(now[0] != now[1] and now[1] != now[2] and now[0] != now[2], "drie verschillende klusjes: %s" % [now])
	for k in 9000: p.step(1.0 / 60.0, main.boat)
	check(p.chores_done - had_done >= 40 and won.count("Klusje klaar!") == p.chores_done - had_done and said.size() >= 40, "klusjes klaar: %d, gemeld %d" % [p.chores_done - had_done, won.count("Klusje klaar!")])
	check(p.chore_size(0) <= p.CHORES[p.chores[0][0]][1] * 3, "klusjes groeien niet door: %d" % p.chore_size(0))
	p.save()
	var q = p.get_script().new()
	root.add_child(q)
	q.day = p.day
	q.setup()
	var k: int = q.CHORES.find_custom(func(c): return c[0] == "sleep")
	var kept: Array = q.chores[0]
	q.chores[0] = [k, 2.0]
	check(q.chore_unit(0) == 100 and str(q.chore_size(0) * 100) in q.chore_text(0), "slepen telt in meters: %s" % q.chore_text(0))
	q.chores[0] = kept
	var row: Array = q.order()
	var groups: Array = row.map(func(i): return 1 if q.has(i) else 0 if q.counts.get(q.MEDALS[i][0], 0.0) / q.MEDALS[i][1] >= 0.5 else 2)
	var sorted_: Array = groups.duplicate()
	sorted_.sort()
	check(row.size() == q.MEDALS.size() and groups == sorted_, "in de kast: bijna binnen, binnen, de rest")
	check(q.ducks.size() == 20 and q.medals() == p.medals() and q.medals() > 2, "bewaard: %d eendjes, %d medailles" % [q.ducks.size(), q.medals()])
	if keep.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://best.cfg"))
	else: FileAccess.open("user://best.cfg", FileAccess.WRITE).store_buffer(keep)
	print("KLAAR prijzen, fouten: ", bad)
	quit()
