extends "res://tests/moods.gd"
## The cargo ship at Zwartsluis: it stays in the water for its whole round, its waves throw you up, its side stops you.
## "beeld": pictures (add "staand" for upright).
var bad := 0
var look := false
var shots := 0
var s

func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _pic() -> void:
	if not look: return
	for i in 2: await process_frame
	await _shot("sc%02d" % shots)
	shots += 1

func _tick() -> void:
	main._physics_process(DT)
	main._process(DT)

## From beside or behind the ship, straight across a roller. Returns how high and how many times "Over de grote golf".
func _across(forward: float, off: float, way: Vector2, sec: float, pics := []) -> Array:
	var ax: Array = s._axes()
	var b = main.boat
	main.gear = 2
	b.crawl = false
	b.calm = 1.0
	b.place(s.pos + ax[0] * forward + ax[1] * off, ax[0] * way.x + ax[1] * way.y, 18.0)
	b.immune = 0.0
	var had: float = main.prizes.counts.get("boeggolf", 0.0)
	var top := 0.0
	for i in 6: await _tick()
	for i in int(sec * 60.0):
		# At full speed until the wave is there.
		if s._hit < 0.05 and not b.airborne: b.speed = 18.0
		_tick()
		if look: await process_frame
		if b.airborne: top = maxf(top, b.y)
		if i in pics: await _pic()
	return [top, main.prizes.counts.get("boeggolf", 0.0) - had]

func _run() -> void:
	look = "beeld" in OS.get_cmdline_user_args()
	Map.go("zwartsluis")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in OS.get_cmdline_user_args(): root.size = Vector2i(390, 844)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = Map.place
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.life._calm = 999.0
	s = main.life.schip
	check(s.on, "in Zwartsluis vaart een schip")
	# The whole round: every corner of the hull in the water, away from the lane of the others, no sudden turns.
	var dry := 99.0
	var spin := 0.0
	var was := INF
	var step := 0.0
	var gone := Vector2.INF
	var clear := 99.0
	for k in 1250:
		s.sail(k * 0.35)
		var ax: Array = s._axes()
		for q in [[23, 0], [16, 3.3], [16, -3.3], [0, 3.3], [0, -3.3], [-22, 3], [-22, -3]]:
			var p: Vector2 = s.pos + ax[0] * q[0] + ax[1] * q[1]
			if -Map.water_distance(p) < 0.4 and look == false and k % 4 == 0: print("      droog bij punt %d, %s, kracht %.1f, hoek %s: %.1f" % [Map.nearest_route(s.pos), s.pos, s.power, q, -Map.water_distance(p)])
			dry = minf(dry, -Map.water_distance(p))
		if was != INF: spin = maxf(spin, absf(angle_difference(was, s.yaw)) / 0.35)
		if gone != Vector2.INF: step = maxf(step, gone.distance_to(s.pos) / 0.35)
		was = s.yaw
		gone = s.pos
		if s.power > 0.9:
			for r in Map.ramps: clear = minf(clear, s.side(r.p))
	check(dry > 0.4, "overal genoeg water onder de kiel (%.1f m)" % dry)
	check(spin < 0.25 and step < 9.0, "geen rare sprongen: %.2f rad/s, %.1f m/s, rondje van %d s" % [spin, step, s._long / s.PACE])
	check(clear > 2.0, "de schansen blijven vrij (%.1f m)" % clear)
	# Somewhere halfway its straight, at full strength.
	var at := 0.0
	for k in 400:
		s.sail(k * 1.0)
		if s.power >= 1.0 and absf(Map.nearest_route(s.pos) - 130) < 6:
			at = k * 1.0
			break
	main.life.clock = at
	s.sail(at)
	# From the middle of the channel towards its side, through the bow wave.
	var bow: Array = await _across(2.0, -26.0, Vector2(0.25, 1.0).normalized(), 1.5, [2, 20, 40, 60])
	check(bow[0] > 0.5 and bow[1] >= 1.0, "van de boeggolf: %.1f m hoog, %d keer" % bow)
	main.life.clock = at
	s.sail(at)
	var stern: Array = await _across(-62.0, 0.0, Vector2(1.0, 0.0), 2.6, [2, 40, 70, 100])
	check(stern[0] > 0.7 and stern[1] >= 1.0, "over de hekgolven: %.1f m hoog, %d keer" % stern)
	# Straight into its side: you stop, it does not.
	main.life.clock = at
	s.sail(at)
	var b = main.boat
	s.sail(at)
	var before: Vector2 = s.pos
	await _across(-4.0, -16.0, Vector2(0.0, 1.0), 2.0, [50])
	check(s.side(b.pos) > -0.8, "je vaart er niet doorheen (%.1f m)" % s.side(b.pos))
	check(before.distance_to(s.pos) > 6.0, "en hij vaart gewoon door")
	# In front of the bow: the horn, and he does not sail over you.
	main.life.clock = at
	s.sail(at)
	s._hail = 0.0
	var ax: Array = s._axes()
	b.place(s.pos + ax[0] * 48.0, ax[1], 0.0)
	for i in 60 * 12:
		b.speed = 0.0
		b.anchored = true
		_tick()
		if look: await process_frame
		if i in [30, 400]: await _pic()
	check(s._hail > 0.0 or s.last < 12.0, "wie ervoor ligt krijgt de hoorn")
	check(s.side(b.pos) > -0.8, "en wordt opzij geduwd (%.1f m)" % s.side(b.pos))
	# Not in a race.
	main.game = "race"
	check(s.blocks(s.pos).is_empty() and s.bumps(s.pos).is_empty(), "in een race vaart hij niet in de weg")
	print("KLAAR schip, fouten: ", bad)
	quit()
