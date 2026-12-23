extends SceneTree
## Bridges that open, the edge of the map, stranding, leaks, canoes, police against jetties, feints and jumping a blockade. Headless.
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node
var heard := {}


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func go(p: Vector2, d: Vector2, speed := 20.0) -> void:
	main.astray = {}
	main.boat.place(p, d, speed)
	main._still = 0.0
	main._dry = 0.0
	heard.clear()


func run_(seconds: float, steer := 0.0) -> void:
	for i in int(seconds * 60):
		main.controls.clear()
		main.life.step(DT, true)
		main.boat.steer = steer
		if main.astray.is_empty():
			main.world.bridges.step(DT, main.boat, main.world.people.folk)
			main.boat.step(DT)
			main.pursuit.step(DT)
			main._watch(DT)
			main._shortcut(DT)
		else: main._bring_back(DT)


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.boat.event.connect(func(k, _p): heard[k] = true)
	var bridges = main.world.bridges
	check(bridges.list.size() == 2, "twee ophaalbruggen")
	for o in bridges.list:
		check(not Map.bridge_at(o.p).is_empty(), "brug dicht: er ligt een dek")
		bridges._open(o, true)
		main.boat.place(Map.route[600], Vector2(1, 0), 0.0)
		for i in 240: bridges.step(DT, main.boat, main.world.people.folk)
		check(o.up > 0.99 and Map.bridge_at(o.p).is_empty(), "brug open: vrije doorgang")
		for i in 1000: bridges.step(DT, main.boat, main.world.people.folk)
		check(o.up == 0.0 and not Map.bridge_at(o.p).is_empty(), "brug weer dicht")
		o.fresh = 1.0
		var u := Vector2(cos(o.b[2]), -sin(o.b[2]))
		check(bridges.shut(o.p - u * 0.3, o.p + u * 0.3) and not bridges.shut(o.p + u * 3.0, o.p + u * 3.3), "politie komt er niet onderdoor")
	# The four edges of the map.
	var lo: Vector2 = Map.origin
	var hi: Vector2 = Map.origin + Map.size
	for q in [[Vector2(lo.x + 70, 100), Vector2(-1, 0)], [Vector2(hi.x - 70, 100), Vector2(1, 0)], [Vector2(100, lo.y + 70), Vector2(0, -1)], [Vector2(100, hi.y - 70), Vector2(0, 1)]]:
		go(q[0], q[1])
		main.boat.type = Boat.TYPES.moeras
		run_(9.0)
		check(main._to_edge(main.boat.pos) > 40.0 and main.astray.is_empty() and Map.water_distance(main.boat.pos) < 0.5, "rand %s: terug op %s, %.0f m van de rand" % [q[1], main.boat.pos.round(), main._to_edge(main.boat.pos)])
	main.boat.type = Boat.TYPES.boat
	# On the grass.
	var land := Vector2.ZERO
	for i in range(0, Map.route.size(), 3):
		for s in [30.0, -30.0]:
			var p: Vector2 = Map.route[i] + Vector2(s, 0)
			if land == Vector2.ZERO and Map.water_distance(p) > 14.0 and Map.near(p, "house").is_empty(): land = p
	go(land, Vector2(1, 0), 4.0)
	main._wet = Vector2.ZERO
	main.boat.type = Boat.TYPES.boat
	for i in 60 * 4:
		if main.astray.is_empty(): main.boat.pos = land
		run_(DT * 1.01)
	run_(3.0)
	check(Map.water_distance(main.boat.pos) < 0.0, "te lang op het gras: terug in het water")
	go(Map.route[450], Map.route[452] - Map.route[450])
	main.damage = 0.0
	main.leak()
	main.leak()
	check(main.astray.is_empty() and main.damage > 0.6, "twee klappen: lek, maar je drijft")
	main.leak()
	check(main.astray.get("why", "") == "zink", "derde klap: gezonken")
	run_(3.0)
	check(main.astray.is_empty() and main.boat.speed > 5.0, "en weer boven water")
	# Over a canoe: no speed lost.
	var c: Dictionary = main.life.traffic.boats.filter(func(b): return b.kind == "kano")[0]
	main.life.step(DT, false)
	var d := Boat.dir(c.yaw)
	go(c.pos - d * 6.0, d, 20.0)
	main.score = 500
	for i in 30:
		main.life.step(DT, true)
		main.boat.step(DT)
	check(main.score == 500 - main.life.RUDE and main.boat.speed > 17.0 and main.damage < 0.9, "kano opzij: score %d, %.0f km/u" % [main.score, main.boat.speed * 3.6])
	# A police boat straight at a jetty.
	main.pursuit.level = "dorp"
	main.play_chase()
	main.set_physics_process(false)
	main.countdown = 0.0
	main.pursuit.start(2)
	var u = main.pursuit.units[0]
	var said := [0]
	u.bashed.connect(func(_w): said[0] += 1)
	var through := 0
	var tried := 0
	for h in main.Map.houses.slice(0, 0) + Map._near.values().reduce(func(a, k): return a + k.block, []).slice(0, 60):
		var way := Vector2(cos(h[2]), -sin(h[2]))
		var from := Vector2(h[0], h[1]) - way * 6.0
		if Map.water_distance(from) > -1.5: continue
		tried += 1
		u._dent = 0.0
		u.appear(from, atan2(-way.x, -way.y), 16.0)
		for i in 40:
			u._slide(way * 16.0 * DT)
			var rel: Vector2 = u.pos - Vector2(h[0], h[1])
			if absf(rel.dot(way)) < h[3] * 0.5 + 0.3 and absf(rel.dot(Vector2(sin(h[2]), cos(h[2])))) < h[4] * 0.5: through += 1
	check(tried > 5 and through == 0 and said[0] > 3, "politie door een steiger: %d keer in %d pogingen, %d keer gebotst" % [through, tried, said[0]])
	# Side by side they never lie in each other.
	main.pursuit.start(1)
	u = main.pursuit.units[0]
	go(Map.route[450], Map.route[453] - Map.route[450])
	u.appear(main.boat.pos + Vector2(0.5, 0.5), main.boat.vel_yaw, 18.0)
	main.pursuit._units(DT, main.boat)
	main.pursuit._units(DT, main.boat)
	var left: float = u.overlap(u.hull(main.boat), u.shape()).length()
	check(left < 0.15, "boten schuiven niet in elkaar: %.2f m over" % left)
	# Lean right, then left.
	main.pursuit.time = 20.0
	u.appear(main.boat.pos - Boat.dir(main.boat.vel_yaw) * 12.0, main.boat.vel_yaw, 18.0)
	u.sees = true
	main.pursuit._wise = 0.0
	for i in 45:
		main.boat.steer = 0.7
		main.pursuit._feint(DT, main.boat)
	main.boat.steer = -0.9
	main.pursuit._feint(DT, main.boat)
	check(u.fooled > 1.0, "schijnbeweging: hij trapt erin")
	# Over a blockade with the pontoon.
	var over := 0
	var gates := 0
	for at in range(20, 800, 20):
		main.pursuit.start(3)
		go(Map.route[at], Map.route[at + 2] - Map.route[at])
		main.pursuit._barricade()
		var g: Dictionary = main.pursuit._gate
		if not g.has("ramp") or Map.water_distance(g.ramp.p - g.ramp.d * 12.0) > -1.2: continue
		gates += 1
		go(g.ramp.p - g.ramp.d * 9.0, g.ramp.d, 24.0)
		for i in 100:
			if i == 30: main.boat.jump()
			main.boat.around = main.pursuit.around(main.boat.pos)
			main.boat.step(DT)
			if main.boat.airborne and main.boat.y > 1.2 and main.boat.trick == "": pass
		over += int(heard.has("Over de blokkade!"))
	check(gates > 3 and over >= gates * 0.6, "over de blokkade: %d van %d" % [over, gates])
	main.pursuit.stop()
	check(Map.ramps.size() > 0 and Map._near.values().all(func(k): return k.ramp.all(func(r): return r in Map.ramps or r in Map.crooked)), "schansen weer opgeruimd")
	# Three times is out.
	main.play_chase()
	main.set_physics_process(false)
	main.countdown = 0.0
	main.pursuit.start(1)
	for i in 3:
		main.pursuit._lose_them(5.0)
		main.pursuit.shakes += 1
		main.pursuit.shaken.emit()
	check(not main.started and main.hud.menus.page == "uitslag" and main.jacht_medals.get("dorp", 0) == 3, "drie keer afgeschud: ontsnapt met drie sterren")
	print("KLAAR ronde, fouten: ", bad)
	quit()
