extends "res://tests/beurt.gd"
## The seven games on one phone: the stones and the big splash are really played, of the others only that they start.
## "beeld": pictures (add "staand" for upright).
var look := false
var shots := 0

func _pic() -> void:
	if not look: return
	await process_frame
	await _shot("ws%02d" % shots)
	shots += 1

func _ticks(n: int) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)

func _stones() -> void:
	var q = main.keil
	var n := 0
	while q.on and n < 60 * 90:
		n += 1
		if q.state == "gooi" and q.t > 0.6: q.throw(0.9)
		elif q.state == "vlucht" and q.left < 0.03 or q.state == "zonk" and q.t > 1.0: q.press()
		elif q.state == "klaar" and q.t > 0.5:
			await _pic()
			q.leave()
			break
		_ticks(1)
		if n in [30, 130]: await _pic()
	check(not q.on, "keilen is klaar na %d s" % (n / 60))

func _jumps() -> void:
	var b = main.bom
	var n := 0
	while b.on and n < 60 * 90:
		n += 1
		if b.state == "sta" and b.t > 0.4: b.press()
		elif b.state == "ren" and b._z > 5.3: b.press()
		elif b.state == "lucht": b.held = b.t < 0.42 or b.t > 1.35
		elif b.state == "nat" and b.t > 1.8: b.press()
		elif b.state == "klaar" and b.t > 0.5:
			await _pic()
			b.leave()
			break
		_ticks(1)
		if n in [20, 110]: await _pic()
	check(not b.on, "drie bommetjes na %d s" % (n / 60))

func _ropes() -> void:
	var b = main.slinger
	var n := 0
	while b.on and n < 60 * 90:
		n += 1
		if b.state == "sta" and b.t > 0.4: b.press()
		elif b.state == "zwaai" and b.angle > 0.65 and b.speed > 0.0: b.release()
		elif b.state == "nat" and b.t > 1.8: b.press()
		elif b.state == "klaar" and b.t > 0.5:
			await _pic()
			b.leave()
			break
		_ticks(1)
	check(not b.on, "drie keer aan het touw na %d s" % (n / 60))

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.lesson.known = {"varen": 1, "ogen": 1, "standen": 1, "plank": 1}
	main.outing = "kamp"
	main.players = 2
	main.plan = "zes"
	main._page("vrij")
	_ticks(2)
	await _pic()
	var had := [main.prizes.counts.get("keil", 0.0), main.prizes.counts.get("bom", 0.0)]
	main._begin("kamp")
	var t = main.turns
	check(t.parts.size() == 7 and t.parts[-1] == "race", "zeven onderdelen, de race als laatste")
	for part in 7:
		for i in 2:
			await process_frame
			check(t.at == part and t.now == i and _words().contains(t.name_(i) + " is aan de beurt"), "%s: %s" % [t.PARTS[t.parts[part]][0], t.name_(i)])
			_button("Klaar voor de start").pressed.emit()
			if t.parts[part] == "keil":
				check(main.keil.on, "de stenen liggen klaar")
				await _stones()
			elif t.parts[part] == "bom":
				check(main.bom.on, "op de plank")
				await _jumps()
			elif t.parts[part] == "touw":
				check(main.slinger.on, "bij het touw")
				await _ropes()
			else:
				check(main.started and not main.keil.on and not main.bom.on, "het begint gewoon")
				_ticks(30)
				main.started = false
				t.came(100 + i if t.parts[part] != "race" else -9000 - i)
			check(t.had[i] != null and not main.started, "%s heeft %s" % [t.name_(i), t._show(i)])
		await process_frame
		if t.parts[part] in ["keil", "bom", "race"]: await _pic()
		if part < 6:
			var all: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Verder:") and not b.is_queued_for_deletion())
			all[-1].pressed.emit()
	check(_words().contains("wint!") or _words().contains("Gelijkspel"), "er is een winnaar: %s" % [t.sum])
	check(main.prizes.counts.get("zeskamp", 0.0) == 1.0, "een beker voor alle zeven")
	check(had == [main.prizes.counts.get("keil", 0.0), main.prizes.counts.get("bom", 0.0)], "je eigen records blijven van jou")
	main._main_menu()
	check(not t.on and not main.keil.on and not main.bom.on and not main.slinger.on, "en dan is het klaar")
	var seen := {}
	for i in 120:
		var d: Array = t.draw()
		for p in d: seen[p] = 1
		if d.size() != 3 or "race" in d and d[-1] != "race": check(false, "raar lot: %s" % [d])
	check(seen.size() == 13, "alles kan uit de hoed komen")
	main.plan = "lot"
	main._begin("kamp")
	check(t.on and t.parts.size() == 3, "het lot kiest: %s" % [t.parts])
	main._main_menu()
	print("KLAAR waterspelen, fouten: ", bad)
	quit()
