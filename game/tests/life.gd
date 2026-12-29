extends SceneTree
## Traffic, police, fisherman, raft and birds, without a screen. Run: godot --headless --path game -s tests/life.gd

const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Party = preload("res://scripts/party.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node
var life: Node
var heard: Array = []


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _init() -> void:
	_run.call_deferred()


## Sails for a while from a point of the lap. style: "vol", "traag" (keeps stopping) or "stapvoets".
func sail(at: int, seconds: float, style := "vol", until := "") -> String:
	main.play(false)
	main.set_physics_process(false)
	main.boat.place(Map.route[at], Map.route[at + 2] - Map.route[at], 18.0 if style != "stapvoets" else 8.0)
	life.arrive()
	life._calm = 0.0
	heard.clear()
	var p := Pilot.new()
	p.at = at
	main.hud.labels.message.text = ""
	for i in int(seconds * 60):
		p.drive(main.boat, DT)
		if style == "traag" and main.pursuit.on and fmod(i * DT, 3.0) < 2.2: main.boat.brake = true
		if style == "stapvoets":
			main.boat.brake = main.boat.speed > 10.0
			main.boat.speed = minf(main.boat.speed, 11.0)
		life.step(DT, true)
		main.boat.step(DT)
		if main.pursuit.on: main.pursuit.step(DT)
		var m: String = main.hud.labels.message.text
		if m != "" and (heard.is_empty() or heard[-1] != m): heard.append(m)
		if until != "" and m.begins_with(until): return "ja"
	return ""


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main._choose("boat", "boat")
	life = main.life
	var t: Node = life.traffic
	var kinds := {}
	for b in t.boats: kinds[b.kind] = kinds.get(b.kind, 0) + 1
	print("      %d boten: %s, %d vogelfamilies, %d fuikpalen" % [t.boats.size(), kinds, life.birds.groups.size(), life.poles.size()])
	var stuck: int = life.birds.groups.filter(func(g): return g.birds[0].kind != "heron" and not life.birds._open(g.at)).size()
	print("OK    " if stuck == 0 else "FOUT  ", "geen vogel zwemt door een boom of schans: ", stuck)
	var dry := 0
	var close := 0
	var worst := 0.0
	for k in 400:
		var now := k * 1.7
		var at := []
		for b in t.boats:
			var q: Array = t.spot(b, now)
			var half: Vector2 = Traffic.KINDS[b.kind].half
			var d := Boat.dir(q[1])
			for e in [-0.8, 0.0, 0.8]:
				if Map.water_distance(q[0] + d * half.y * e) > -0.1: dry += 1
			at.append([q[0], half.y, b.a])
			worst = maxf(worst, q[0].distance_to(t.spot(b, now + DT)[0]) / DT)
		for i in at.size():
			for j in i:
				if at[i][0].distance_to(at[j][0]) < 1.6: close += 1
	check(dry < 400 * t.boats.size() * 3 * 0.03, "verkeer blijft in het water (%d van %d punten raakt de kant)" % [dry, 400 * t.boats.size() * 3])
	check(close == 0, "boten varen niet door elkaar (%d keer)" % close)
	check(worst < 4.0, "niemand verspringt (hooguit %.1f m/s)" % worst)
	var meet := 0
	for k in 60: meet += t.boats.filter(func(b): return t.spot(b, k * 9.0)[0].distance_to(Map.route[k * 13]) < 100.0).size()
	print("      gemiddeld %.1f boten binnen 100 m" % (meet / 60.0))

	var quiet := sail(128, 14.0, "stapvoets", "Netjes")
	check(quiet == "ja" and not main.pursuit.on, "rustig langs de politie: geen achtervolging %s" % [heard])
	for at in [128, 278, 380, 640]:
		var got := sail(at, 25.0, "vol", "Geflitst")
		check(got == "ja" and main.pursuit.on and main.pursuit.stars >= 1, "politie bij punt %d ziet je hard langskomen" % at)
	check(main.pursuit.units.size() > 0 and main.pursuit.units[0].pos.distance_to(main.boat.pos) < 40.0, "Wouter zelf komt achter je aan (%s)" % [main.pursuit.units.map(func(u): return snappedf(u.pos.distance_to(main.boat.pos), 0.1))])
	# Caught: a fine, and you sail on.
	main.score = 1000
	main.pursuit.points = 200.0
	main.pursuit.grip = 2.0
	main.pursuit.step(DT)
	await process_frame
	check(not main.pursuit.on and main.started and "Aangehouden" in main.hud.labels.message.text and main.score < 1000, "gepakt: boete en gewoon verder (score %d)" % main.score)
	for i in 200:
		life.step(DT, true)
		main.boat.step(DT)
	check(life.police.holding <= 0.0 and main.boat.speed > 8.0, "daarna mag je weer varen (%.0f km/u)" % (main.boat.speed * 3.6))
	# Tricks: nobody cares, unless he is looking.
	var stunts := func(look: float, times: int) -> int:
		main.play(false)
		main.set_physics_process(false)
		main.boat.place(Map.route[128], Map.route[130] - Map.route[128], 10.0)
		life.arrive()
		life._calm = 0.0
		life.step(DT, true)
		var p: Vector2 = life.police.pos
		for k in range(100, 170):      # the first spot with a clear view of him
			if Map.route[k].distance_to(p) < 34.0 and Map.route[k].distance_to(p) > 16.0 and life.Nav.clear(p, Map.route[k]):
				main.boat.pos = Map.route[k]
				break
		var to: Vector2 = main.boat.pos - life.police.pos
		life.police.yaw = atan2(-to.x, -to.y) + look
		life.clock = 0.0
		for k in times:
			main._on_event("Over de brug", 400)
			if main.pursuit.on: return k + 1
		return 0
	check(stunts.call(PI, 6) == 0, "achter zijn rug mag alles")
	check(life.cones().size() == 1 and not life.cones()[0][3], "op het kaartje zie je dat hij je niet ziet")
	var first: int = stunts.call(0.0, 1)
	check(first == 0 and "Wouter" in main.hud.labels.message.text, "eerst een waarschuwing (%s)" % main.hud.labels.message.text)
	var n_: int = stunts.call(0.0, 6)
	check(n_ == 2, "bij de tweede stunt komt hij (na %d)" % n_)
	main.score = 100
	main.pursuit.points = 300.0
	main._shook()
	await process_frame
	check(not main.pursuit.on and main.pursuit.units.is_empty() and main.score == 400 and main.started, "afgeschud: punten binnen en verder varen (score %d)" % main.score)
	check(life._calm > 20.0 and stunts.call(0.0, 0) == 0, "daarna laat hij je even met rust")

	# A fyke pole brings the fisherman.
	sail(240, 4.0)
	life._calm = 60.0
	main.pursuit.stop()
	main.boat.pos = life.poles.filter(func(p): return p.p.distance_to(Map.route[262]) < 12.0)[-1].p
	main.boat.y = 0.0
	life.step(DT, true)
	check(life.fisher.busy, "fuikpaal raken: de visser komt (%s)" % main.hud.labels.message.text)
	var n := 0
	while life.fisher.busy and n < 60 * 30:
		life.step(DT, true)
		n += 1
	check(not life.fisher.busy and n < 60 * 20, "de visser houdt na %.0f s op (%s)" % [n * DT, main.hud.labels.message.text])

	# Raft: the event starts, and the wave throws you up.
	main.play(false)
	main.set_physics_process(false)
	life._calm = 99.0
	var flew := 0
	for k in 8:
		life.clock = 0.0
		life.party._rest = 99.0
		var h: Dictionary = life.party._humps[0]
		var way: Vector2 = (h.at - Party.MID).normalized()
		main.boat.place(h.at + way * (14.0 + k * 9.0), -way.rotated(0.35), 23.0)
		main.boat.pos += way.rotated(0.35) * 0.0
		main.boat.place(h.at + way.rotated(0.35) * (14.0 + k * 9.0), -way.rotated(0.35), 23.0)
		for i in int((14.0 + k * 9.0 + 12.0) / 23.0 * 60.0):
			life.step(DT, true)
			main.boat.step(DT)
			if main.boat.airborne and main.boat.launched:
				flew += 1
				break
	check(flew >= 2, "de puntgolf gooit je omhoog als je op tijd bent (%d van 8 keer)" % flew)
	life.party._rest = 0.0
	main.boat.place(Party.MID + Vector2(0, 30), Vector2(1, 0), 10.0)
	life.step(DT, true)
	check(life.party.active(), "bij het vlot begint de puntgolf")
	life.scored(1600)
	var before: int = main.score
	for i in 60 * 46: life.party.step(DT, life.clock + i * DT, Vector2(0, 0), true)
	check(main.score == before + 1000, "doel gehaald geeft de bonus")

	# In a race nobody chases you, and the traffic is the same every time.
	main.play(true)
	main.countdown = 0.001
	main._physics_process(DT)
	main.racing = true
	life._calm = 0.0
	var a: Array = t.boats.map(func(b): return b.pos)
	life.step(DT, true)
	check(life.clock < 0.1 and not main.pursuit.on, "race: verkeer begint steeds hetzelfde, geen politie")
	for kind in Traffic.KINDS:
		var b = t.boats.filter(func(b): return b.kind == kind)
		if b.is_empty(): print("      let op: geen %s op de route" % kind)
	for i in 30: main._process(DT)
	# The sailing club: sails on deep water, keeps apart, gives points for a slalom, and buoys can be hit.
	var r: Node = life.regatta
	var least := 99.0
	var apart := 99.0
	for sec in range(0, 400, 5):
		r.step(0.0, float(sec), Vector2.ZERO)
		for s1 in r.boats:
			least = minf(least, -Map.water_distance(s1.pos))
			least = minf(least, s1.pos.distance_to(Map.route[Map.nearest_route(s1.pos)]))
			for b in r.boats:
				if b.id > s1.id: apart = minf(apart, s1.pos.distance_to(b.pos))
	check(least > 8.0, "de zeilboten houden %.1f m afstand van de kant en de geul" % least)
	check(apart > 9.0, "en %.1f m van elkaar" % apart)
	var won := [0]
	r.slalom.connect(func(): won[0] += 1)
	var fake := {"pos": Vector2.ZERO, "speed": 20.0}
	for b in r.boats:
		b.last = 9.0
	for k in 5:
		fake.pos = r.boats[k].pos + Vector2(4, 0)
		r.look(fake)
	check(won[0] == 1, "vijf zeilers rakelings: slalom geteld")
	var bump: Boat = Boat.new()
	bump.place(r.buoys[3].p - Vector2(0, 12), Vector2(0, 1), 20.0)
	var hurt := [0]
	bump.crashed.connect(func(_w): hurt[0] += 1)
	var danced := false
	for k in 60:
		bump.around = r.blocks(bump.pos)
		bump.step(DT)
		danced = r.knock(bump) or danced
	var soft: bool = danced and hurt[0] == 0 and bump.speed > 14.0
	check(r.buoys.size() >= 14 and soft, "%d boeien, en die geven mee" % r.buoys.size())
	print("KLAAR leven, fouten: ", bad)
	quit()
