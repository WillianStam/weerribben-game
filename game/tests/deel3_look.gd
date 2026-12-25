extends SceneTree
## Pictures of round 17, part 3. -s tests/deel3_look.gd -- schuur | boten | ik | vrij | laag
var main: Node
var tag := ""


func _init() -> void: _run.call_deferred()


func snap(name: String, frames := 20) -> void:
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/d3_%s%s.png" % [tag, name])


func _run() -> void:
	if root.size.y > root.size.x: tag = "t_"
	if OS.get_cmdline_user_args().has("toerist"): load("res://scripts/map.gd").go("giethoorn")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var args := OS.get_cmdline_user_args()
	for i in 12: main.story.done[i] = 3
	if args.has("schuur"):
		main.tab = "boot"
		for k in ["boat", "ton", "speed"]:
			main._page("schuur")
			main._choose_item(k)
			await snap("boot_" + k)
		main._choose_item("ton")
		main._choose_tab("bouw")
		await snap("bouw_leeg")
		for q in [["motor", "dubbel"], ["boeg", "draak"], ["achter", "vlag"], ["dak", "rieten"], ["binnen", "bbq"]]:
			main._choose_slot(q[0])
			main._choose_item(q[1])
		await snap("bouw_vol")
		main._choose_slot("verf")
		main._choose_item("4")
		await snap("bouw_verf")
		main._choose_tab("plank")
		await snap("plank")
	if args.has("ik"):
		main.tab = "ik"
		main._page("schuur")
		await snap("ik_0")
		var n := 1
		for d in [{"haar": ["krul", 1], "gezicht": ["snor2", 3], "hoed": ["bloot", 0], "vest": ["blok", 0], "kleren": ["bloem", 2]}, {"haar": ["staart", 2], "gezicht": ["glad", 1], "hoed": ["muts", 2], "vest": ["vest", 5], "kleren": ["streep", 3]}, {"haar": ["lang", 5], "gezicht": ["snor", 5], "hoed": ["schipper", 0], "vest": ["geen", 0], "kleren": ["slip", 2]}, {"haar": ["kort", 4], "gezicht": ["bril", 4], "hoed": ["stro", 4], "vest": ["geen", 0], "kleren": ["hawaii", 5]}]:
			main.Dress.set_all(d)
			main._page("schuur")
			await snap("ik_%d" % n)
			n += 1
	if args.has("vrij"):
		for p in ["vrij", "race", "jacht", "plank", "opties"]:
			main._page(p)
			await snap("blz_" + p)
	if args.has("boten"):
		main.all_boats = true
		var sets := {"boat": {"motor": "opgevoerd", "boeg": "hoorns", "binnen": "kabouter", "achter": "vleugel"}, "fluister": {"motor": "stil", "dak": "parasol"}, "zwaan": {}, "visser": {"boeg": "maai", "achter": "ballast"}, "sloep": {"dak": "lichtjes", "binnen": "bar"}, "rubber": {"motor": "dubbel", "achter": "toren"}, "ton": {"motor": "straal", "dak": "rieten", "binnen": "bad", "boeg": "banden"}, "ski": {"achter": "vlag"}, "speed": {"motor": "straal", "achter": "vleugel"}, "punter": {"dak": "rieten", "boeg": "lamp"}, "console": {"dak": "parasol", "binnen": "box", "boeg": "draak"}, "moeras": {"binnen": "bbq"}}
		for k in sets:
			main.parts = {k: sets[k]}
			main._choose("boat", k)
			main.play(false)
			main.countdown = 0.0
			main.boat.steer = 0.0
			for i in 40: await process_frame
			var b = main.boat
			var fwd := Vector3(-sin(b.yaw), 0, -cos(b.yaw))
			var right := Vector3(-fwd.z, 0, fwd.x)
			main.set_process(false)
			main.set_physics_process(false)
			var at: Vector3 = main.body.global_position
			main.cam.position = at + right * 4.2 + fwd * 3.4 + Vector3(0, 2.6, 0)
			main.cam.look_at(at + Vector3(0, 0.9, 0))
			main.cam.fov = 55
			await snap("vaar_" + k, 3)
			main.set_process(true)
			main.set_physics_process(true)
	if args.has("vlot"):
		main.play(false)
		main.countdown = 0.0
		var mid: Vector2 = main.Life.Feest.MID
		main.boat.pos = mid + Vector2(-6, 26)
		for i in 60: await process_frame
		main.set_process(false)
		main.set_physics_process(false)
		for v in [["ver", Vector3(-14, 9, 24), 0], ["dicht", Vector3(3, 4.5, 13), 0], ["bar", Vector3(-9, 4, 3), 0], ["glij", Vector3(10, 4, 10), 0]]:
			for i in 50:
				main.life.feest.update(0.033, 3.6 + i * 0.02, Vector3(main.boat.pos.x, 1, main.boat.pos.y))
			main.cam.position = Vector3(mid.x, 0, mid.y) + v[1]
			main.cam.look_at(Vector3(mid.x, 0.8, mid.y))
			main.cam.fov = 58
			await snap("vlot_" + v[0], 3)
	if args.has("toerist"):
		main.waters = "giethoorn"
		main.set_process(false)
		main.set_physics_process(false)
		main._choose("boat", "boat")
		main.play(false)
		main.countdown = 0.0
		main.hud.visible = false
		var people = main.world.people
		var where: Vector2 = Vector2(-447, 175)
		people.arrive(where)
		for i in 240: people.update(where, i * 0.05, 0.05)
		var g: Array = people.folk.filter(func(f): return f.has("trail") and f.edge >= 0)
		print("GIDSEN ", g.size(), " op straat ", people.folk.filter(func(f): return f.edge >= 0).size(), " bij de boot ", people.folk.filter(func(f): return Vector2(f.at.x, f.at.z).distance_to(where) < 60.0).size())
		for k in mini(3, g.size()):
			var f: Dictionary = g[k]
			var b := Basis(Vector3.UP, f.yaw)
			main.world.position = main.world.position
			main.boat.pos = Vector2(f.at.x, f.at.z)
			main.cam.position = f.at + b * Vector3(2.6, 2.6, -3.4)
			main.cam.look_at(f.at + b * Vector3(0, 1.0, 1.5))
			main.cam.fov = 62
			await snap("toer_%d" % k, 5)
	quit()
