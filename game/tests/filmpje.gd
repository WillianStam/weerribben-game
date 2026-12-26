extends "res://tests/moods.gd"
## A jump with the boat as a film: from the bank, slowly from the side, the name. Every village, a few ramps each. "beeld": pictures.
var bad := 0
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _press(text: String) -> bool:
	for q in main.hud.menus.find_children("*", "Button", true, false):
		if text in q.text and not q.is_queued_for_deletion():
			q.pressed.emit()
			return true
	return false

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var look := "beeld" in args
	var place := "belt"
	for p in ["zwartsluis", "giethoorn", "kalenberg"]: if p in args: place = p
	if place != "belt": Map.go(place)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = place
	main.play(false)
	main.world.mood("dag")
	main.countdown = 0.0
	main.life._calm = 999.0
	check(not main._filmed(), "zonder opnemen wordt er niets bijgehouden")
	main.film.pretend = true
	var a = main.again
	var b = main.boat
	var done_ := 0
	var pics := 0
	for r in range(0, Map.ramps.size(), maxi(1, Map.ramps.size() / 5)):
		if done_ >= 3: break
		var q: Dictionary = Map.ramps[r]
		a.clear()
		b.place(q.p - q.d * 34.0, q.d, 22.0)
		b.immune = 0.0
		var way := 0
		for i in 60 * 5:
			b.steer = 0.0
			if not b.airborne and b.pos.distance_to(q.p) > 3.0 and i < 100:
				b.speed = 22.0
				b.vel_yaw = atan2(-(q.p - b.pos).x, -(q.p - b.pos).y) if (q.p - b.pos).dot(q.d) > 0.0 else b.vel_yaw
				b.yaw = b.vel_yaw
			if b.airborne and b.air_time > 0.1 and b.trick == "" and b.tricks_in_air == 0: b.do_trick(["left", "up", "right"][done_ % 3])
			main._physics_process(DT)
			main._process(DT)
			if a.ready(): break
		if not a.ready():
			print("      schans %d: geen sprong" % r)
			continue
		done_ += 1
		main._paused()
		await process_frame
		check(_press("ilmpje") and a.on and a.film and a.helm, "schans %d, %s: %s, %d beelden" % [r, place, a.name_, a._clip.size()])
		var real: Vector2 = a._keep[0]
		var t := 0.0
		var seen := 0
		var blocked := 0
		var last_ := -1.0
		var kinds := {}
		while a.on and t < 30.0:
			main._physics_process(DT)
			main._process(DT)
			t += DT
			kinds[a.shot] = kinds.get(a.shot, 0) + 1
			var me := Vector3(b.pos.x, maxf(b.y, 0.0) + 0.6, b.pos.y)
			if a.on and main.cam.is_position_in_frustum(me): seen += 1
			if a.on and a._shut(Vector2(main.cam.position.x, main.cam.position.z)): blocked += 1
			if look and t > last_ + 1.4 and a.on:
				last_ = t
				await process_frame
				await _shot("fb%02d" % pics)
				pics += 1
		check(kinds.size() == 3 and t > 4.0 and t < 16.0 and seen > t * 60.0 * 0.95, "%.1f s, %.0f%% in beeld" % [t, seen / t / 0.6])
		check(blocked < t * 60.0 * 0.15, "de camera staat vrij (%.0f%% ergens in)" % (blocked / t / 0.6))
		for i in 4: await process_frame
		check(b.pos == real and main.hud.menus.page == "uitslag", "de boot ligt weer waar hij lag")
		check(_press("Terug") and _press("Verder") and main.started, "en je vaart verder")
	check(done_ >= 2, "%d sprongen gefilmd" % done_)
	main.play(false)
	check(not a.ready(), "een nieuwe tocht begint leeg")
	print("KLAAR filmpje, fouten: ", bad)
	quit()
