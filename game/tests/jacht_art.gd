extends "res://tests/ui_art.gd"
## Makes the picture of one chase for the wall of chases: -- dorp. One a time, because every village is a world of its own.
## godot --path game --position -3000,0 --resolution 1280x720 --disable-vsync -s tests/jacht_art.gd -- dorp

const Pursuit = preload("res://scripts/pursuit.gd")
## How far from the start of the chase it looks best, and from where: [steps, in front, beside, high, wide].
const SHOTS := {"dorp": [40, 5.4, 0.8, 2.2, 50], "nacht": [60, 5.6, -1.4, 2.0, 50], "mist": [90, 5.6, 1.4, 2.0, 50], "wraak": [120, 6.4, 0.6, 2.6, 56],
	"sneeuw": [60, 5.6, 1.6, 2.2, 52], "onweer": [90, 6.0, -1.6, 1.7, 52], "giethoorn": [120, 5.8, 1.2, 2.4, 54], "meer": [90, 5.6, -1.6, 1.7, 52],
	"sluis": [20, 6.0, 1.2, 2.6, 56], "petgat": [330, 5.6, 0.8, 3.0, 56], "smokkel": [60, 5.2, 1.6, 2.2, 50], "dienst": [30, 7.0, -1.6, 2.4, 52]}


func _run() -> void:
	var k: String = OS.get_cmdline_user_args()[0]
	var lv: Dictionary = Pursuit.LEVELS[k]
	Map.go(lv.get("place", "belt"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.lesson.known = {"varen": true, "ogen": true, "standen": true}
	main._choose("boat", "boat")
	main.pursuit.level = k
	main.play_chase()
	main.countdown = 0.0
	var q: Array = SHOTS[k]
	var p := _start(lv.at + (60 if lv.has("cop") else 0))
	if lv.has("cop"): main.duty.start()
	else: main.pursuit.start(4, 5)
	await _go(p, q[0])
	var me := Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)
	var f := Boat.dir(main.boat.yaw)
	var ahead := Vector3(f.x, 0, f.y)
	var side := Vector3(-f.y, 0, f.x)
	for i in mini(3, main.pursuit.units.size()):
		var u = main.pursuit.units[i]
		u.pos = main.boat.pos - f * (6.0 + 2.5 * i) + Vector2(-f.y, f.x) * [-2.2, 2.4, 0.4][i]
		u.yaw = main.boat.yaw
		u.update(DT, 1.0, me, 200.0)
		for l in u.lamps: l.emission_energy_multiplier = 6.0
	main.life.traffic.visible = k == "giethoorn"
	for l in main.find_children("*", "Label3D", true, false):
		if l.outline_size > 12: l.visible = false
	if lv.has("cop"):
		# The other way round: you behind, and the one you are after in front.
		var it = main.duty.it
		it.pos = main.boat.pos + f * 9.0 + Vector2(-f.y, f.x) * 0.8
		it.yaw = main.boat.yaw
		it.update(DT, 1.0, me, 200.0)
		main.duty.update(DT, 1.0, me)
		_look(me + ahead * 15.5 - side * 1.4 + Vector3(0, 2.4, 0), me + Vector3(0, 0.9, 0) + ahead * 4.0, 50)
	elif k == "sluis":
		# In the chamber, with the gate shut behind you.
		var S = main.life.sluis
		var a: Vector2 = S.at(Map.LOCK_LONG * 0.55, 0.6)
		main.boat.place(a, -Map.LOCK_D, 4.0)
		main.boat.step(DT)
		main._process(DT)
		for u in main.pursuit.units: u.visible = false
		var to := Vector3(a.x, 0.6, a.y)
		var up := Vector3(-Map.LOCK_D.x, 0, -Map.LOCK_D.y)
		_look(to + up * 6.0 + Vector3(up.z, 0, -up.x) * 1.4 + Vector3(0, 2.6, 0), to - up * 3.0, 56)
	else: _look(me + ahead * q[1] + side * q[2] + Vector3(0, q[3], 0), me + Vector3(0, 0.9, 0) - ahead * 5.0, q[4])
	await _card("jacht_" + k, Vector2i(448, 224))
	quit()
