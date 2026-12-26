extends "res://tests/moods.gd"
## Skipping stones: only where there is room, tapping on time goes further than not tapping, drumming does not help, your
## friend throws too, and afterwards you sail on. "beeld": pictures (add "staand" for upright).
var bad := 0
var look := false
var shots := 0
var keil: Node3D
func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)

func _tick(n := 1) -> void:
	for i in n:
		main._physics_process(DT)
		main._process(DT)
		if look: await process_frame

func _pic() -> void:
	if not look: return
	await _shot("keil%02d" % shots)
	shots += 1

## how: "raak" taps on time, "laat" just after, "trommel" on every frame, "" not at all. Gives the number of bounces.
func _stone(how: String) -> int:
	while keil.state != "gooi" or not keil.mine: await _tick()
	await _tick(30)
	await _pic()
	keil.swipe(Vector2(20, -0.5 * keil._tap.size.y), 0.19)
	var was := -1
	while keil.state == "vlucht":
		if how == "raak" and keil.left <= 0.03 and was != keil.hops:
			was = keil.hops
			keil.press()
		if how == "laat" and keil.hops > 0 and keil.since > 0.05 and keil.since < 0.08 and was != keil.hops:
			was = keil.hops
			keil.press()
		if how == "trommel": keil.press()
		await _tick()
		if keil.hops in [1, 4, 9] and keil.since > 0.10 and keil.since < 0.13: await _pic()
	var n: int = keil.hops
	await _tick(50)
	await _pic()
	return n

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	look = "beeld" in a
	Map.go("belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if "staand" in a: root.size = Vector2i(390, 844)
	main.set_process(false)
	main.set_physics_process(false)
	main.sound.on = false
	main.waters = "belt"
	main.mood = "dag"
	main._news("keil")
	main.world.mood("dag")
	main.countdown = 0.01
	keil = main.keil
	keil.crowded = false
	main.life._calm = 999.0
	check(keil.room(main.boat.pos, main.boat.dir(main.boat.vel_yaw)) != Vector2.ZERO, "de knop bij Nieuw brengt je naar open water")
	for k in 400:
		main.boat.speed = 0.0
		await _tick()
		if keil._ask.visible: break
	check(keil._ask.visible, "lig je stil, dan komt de knop")
	await _pic()
	if true:
		var narrow := 0
		for i in range(0, Map.route.size(), 20): if keil.room(Map.route[i], Vector2(1, 0)) == Vector2.ZERO: narrow += 1
		check(narrow > 5, "in een smalle sloot niet (%d plekken)" % narrow)
	keil._ask.pressed.emit()
	check(keil.on and not main.started, "en dan sta je klaar")
	var none := await _stone("")
	while keil.mine: await _press()
	check(true, "zonder tikken %d keer" % none)
	var good := await _stone("raak")
	while keil.mine: await _press()
	var late := await _stone("laat")
	print("      op tijd %d, net erna %d" % [good, late])
	check(good >= none * 2 and good >= 12, "op tijd tikken komt veel verder")
	check(late > none * 1.6, "net na de stuiter telt ook")
	while keil.mine: await _press()
	for k in 60 * 25:
		if keil.state == "klaar": break
		await _tick()
	check(keil.state == "klaar" and keil.best[1] >= 3, "je vriend gooit ook drie keer (%d)" % keil.best[1])
	await _tick(20)
	await _pic()
	keil._end.get_child(0).pressed.emit()
	var drum := await _stone("trommel")
	check(drum <= none + 1, "trommelen helpt niet (%d)" % drum)
	main._pause()
	check(not keil.on and main.crew.visible, "bij pauze is het afgelopen")
	main._off()
	main.countdown = 0.0
	check(main.prizes.counts.get("keil", 0) == good or main.prizes.counts.get("keil", 0) == late, "het record is bewaard")
	await _tick(30)
	check(main.started and main.hud.play_ui.visible, "en je vaart weer verder")
	print("KLAAR keilen, fouten: ", bad)
	quit()

func _press() -> void:
	keil.press()
	await _tick()
