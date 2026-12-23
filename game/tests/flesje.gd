extends SceneTree
## Throwing the bottle: only in the air, once a jump, more over a bridge, with a trick or on the police; a fall costs it all.
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node
var got := {}


func _init() -> void: _run.call_deferred()


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func _touch(id: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = at
	e.pressed = down
	main._input(e)


func leap(how: Callable) -> void:
	got.clear()
	main.boat.place(Map.route[450], Map.route[452] - Map.route[450], 22.0)
	main.toss.rest = 0.0
	main.toss.reset()
	main.boat.y = 3.5
	main.boat.vy = 4.0
	main.boat.airborne = true
	main.boat.launched = true
	for i in 130:
		if i == 10: how.call()
		main.boat.step(DT)
		main.toss.step(DT, main.pursuit.units)
		if not main.boat.airborne: break


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._choose("boat", "boat")
	main.play(false)
	main.set_physics_process(false)
	main.countdown = 0.0
	main.toss.done.connect(func(k, p): got[k] = p)
	main._toss()
	check(not main.toss.gone, "op het water houd je hem vast")
	leap(func(): pass)
	check(got.is_empty(), "niets gegooid, niets verdiend")
	leap(func():
		_touch(7, Vector2(900, 300), true)
		_touch(7, Vector2(902, 301), false))
	check(got == {"Weg statiegeld!": 50}, "tik in de lucht: %s" % got)
	leap(func():
		main._toss()
		main.toss._node.visible = false
		main._toss()
		check(not main.toss._node.visible, "maar een per sprong"))
	leap(func():
		main._toss()
		main.boat.do_trick("up"))
	check(got == {"Flesje met truc!": 250}, "met een truc: %s" % got)
	leap(func():
		main._toss()
		main._on_event("Over de brug", 400)
		main.boat.do_trick("left"))
	check(got == {"Flesje over de brug!": 500}, "over een brug met truc: %s" % got)
	leap(func():
		main._toss()
		main.boat.crash("Plons!"))
	check(got.is_empty(), "gevallen: niets")
	main.pursuit.level = "dorp"
	main.play_chase()
	main.set_physics_process(false)
	main.countdown = 0.0
	main.pursuit.start(1)
	var u = main.pursuit.units[0]
	leap(func():
		u.appear(main.boat.pos - Boat.dir(main.boat.vel_yaw) * 9.0, main.boat.vel_yaw, 0.0)
		u.visible = true
		main._toss()
		for i in 55:
			u.pos += Boat.dir(main.boat.vel_yaw) * main.boat.speed * 0.8 * DT / 0.9 * 1.0
			main.toss.step(DT, [u]))
	check(u.dazed > 1.0, "politieboot geraakt")
	print("KLAAR flesje, fouten: ", bad)
	quit()
