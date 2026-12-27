extends "res://tests/ui_art.gd"
## Makes the picture of one course for the wall of courses: -- dorp. One a time, because every village is a world of its own.
## godot --path game --position -3000,0 --resolution 1280x720 --disable-vsync -s tests/baan_art.gd -- dorp

## Where on the lap, by what light, with which boat, and which side the eye is on.
const SHOTS := {"dag": ["belt", 190, "dag", "console", 1.0], "rond": ["belt", 0, "dag", "boat", -1.0], "dorp": ["belt", 60, "dag", "punter", 1.0], "wijde": ["belt", 420, "dag", "console", -1.0], "riet": ["belt", 665, "avond", "moeras", 1.0],
	"giet": ["giethoorn", 480, "dag", "boat", -1.0], "gracht": ["giethoorn", 100, "dag", "fluister", 1.0], "meer": ["beulaker", 420, "avond", "console", 1.0], "sluis": ["zwartsluis", 905, "dag", "console", -1.0],
	"petgat": ["kalenberg", 40, "dag", "boat", 1.0], "eigen": ["beulaker", 150, "dag", "boat", -1.0]}


func _run() -> void:
	var k: String = OS.get_cmdline_user_args()[0]
	if k == "cup":
		await _podium()
		return
	var q: Array = SHOTS[k]
	Map.go(q[0])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.all_boats = true
	main.lesson.known = {"varen": true, "ogen": true, "standen": true}
	main._choose("boat", q[3])
	main.lap = k if k in main.TRACKS and not k in ["dag", "eigen"] else "rond" if q[0] == "belt" else "meer"
	main.play(true)
	main.countdown = 0.0
	main.world.mood(q[2])
	# Just before the next gate.
	var at: int = q[1]
	var near := 99999
	for g in Map.gates:
		var d := posmod(g.i - q[1], Map.route.size())
		if d < near:
			near = d
			at = g.i
	var p := _start(posmod(at - 26, Map.route.size()), q[3])
	await _go(p, 100)
	for l in main.find_children("*", "Label3D", true, false):
		if l.outline_size > 12: l.visible = false
	main.life.traffic.visible = false
	var me := Vector3(main.boat.pos.x, main.boat.y, main.boat.pos.y)
	var f := Boat.dir(main.boat.yaw)
	var ahead := Vector3(f.x, 0, f.y)
	var side := Vector3(-f.y, 0, f.x) * float(q[4])
	_look(me - ahead * 6.2 + side * 3.0 + Vector3(0, 2.7, 0), me + ahead * 6.0 + Vector3(0, 0.7, 0), 54)
	await _card("baan_" + k, Vector2i(448, 224))
	quit()


## The blocks, with you on the highest.
func _podium() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	main.set_process(false)
	main.set_physics_process(false)
	main.play(false)
	var c = main.cup
	main.boat.place(c.LINE[0] + Vector2(0, 40), Vector2(0, -1), 0.0)
	main.world.mood("avond")
	main.world.arrive(main.boat.pos)
	c._build(["jij", "Sproet", "Krullie", "Lange", "Slof"])
	for i in 150:
		main._process(DT)
		await process_frame
	main.hud.visible = false
	main.boat_node.visible = false
	main.life.traffic.visible = false
	var at: Vector3 = c.position
	_look(at + Vector3(-2.2, 2.3, 6.6), at + Vector3(0, 1.75, 0), 40)
	await _card("baan_cup", Vector2i(448, 224))
	quit()
