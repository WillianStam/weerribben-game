extends SceneTree
## The nature card: every animal has a place, quiet boats spot it, fast ones scare the shy, and it is kept.
const Map = preload("res://scripts/map.gd")
const Nature = preload("res://scripts/nature.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _run() -> void:
	seed(5)
	for a in OS.get_cmdline_user_args(): Map.go(a)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.waters = Map.place
	await process_frame
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	var nat = main.life.nature
	var boat = main.boat
	main.prizes.counts.clear()
	var many := {}
	for a in nat.list: many[a.kind] = many.get(a.kind, 0) + 1
	check(many.size() == (7 if Map.place == "zwartsluis" else 8) and many.values().min() >= (1 if Map.place == "beulaker" else 2), "ieder dier heeft een plek: %s" % many)
	for a in nat.list:
		var w := Map.water_distance(a.at)
		if (a.kind in ["ree", "ooievaar", "roerdomp"] and w <= 0.0) or (a.kind in ["otter", "ringslang"] and w > -1.0): check(false, "%s staat verkeerd: %.1f" % [a.kind, w])
	var got := []
	var fled := []
	nat.spotted.connect(func(k): got.append(k))
	nat.scared.connect(func(k): fled.append(k))
	for fast in [true, false]:
		main.life.arrive()
		got.clear()
		var speed := 19.0 if fast else 9.0
		# A whole lap over the water, at this speed.
		var at := 0.0
		var n := Map.route.size()
		while at < n:
			var i := int(at)
			var p: Vector2 = Map.route[i % n].lerp(Map.route[(i + 1) % n], at - i)
			var d: Vector2 = Map.route[(i + 2) % n] - Map.route[i % n]
			boat.pos = p
			boat.vel_yaw = atan2(-d.x, -d.y)
			boat.speed = speed
			boat.time += DT * 4
			nat.update(boat.time, DT * 4, p)
			nat.step(DT * 4, boat, main.life.birds.groups)
			at += speed * DT * 4 / 4.0
		var kinds := {}
		for k in got: kinds[k] = kinds.get(k, 0) + 1
		var shy := kinds.keys().filter(func(k): return Nature.KINDS[k].has("shy"))
		if fast: check(shy.is_empty() and fled.size() > (0 if Map.place == "beulaker" else 2), "te hard: %s, gevlucht %s" % [kinds, fled])
		else: check(kinds.size() >= (6 if Map.place == "beulaker" else 10),   # a wide lake: for the rest you go to the bank
			 "rustig: %d soorten %s" % [kinds.size(), kinds])
	for k in Nature.KINDS: nat.spotted.emit(k)
	check(main.prizes.counts.get("soort", 0.0) == 12.0, "twaalf soorten op de kaart: %s" % main.prizes.counts.get("soort", 0.0))
	print("KLAAR natuur ", Map.place, ", fouten: ", bad)
	quit()
