extends SceneTree
## Does every word fit? Every page of the menu, lying down or upright: no text beyond the screen, no button smaller than its
## words, no line of the story too long for its card. godot --headless --path game -s tests/past.gd
const Menus := preload("res://scripts/menus.gd")
const Map := preload("res://scripts/map.gd")
const Look := preload("res://scripts/look.gd")
const Story := preload("res://scripts/story.gd")
var main: Node
var bad := 0
var seen := 0


func _init() -> void:
	_run.call_deferred()


func _text(c: Control) -> void:
	if str(c.text).strip_edges() == "" or not c.is_visible_in_tree(): return
	seen += 1
	var r := c.get_global_rect()
	var wide: float = root.get_visible_rect().size.x
	var need: Vector2 = c.get_combined_minimum_size()
	var why := ""
	if r.end.x > wide + 1.0 or r.position.x < -1.0: why = "buiten beeld"
	elif need.x > c.size.x + 1.0 or need.y > c.size.y + 1.0: why = "past niet"
	elif c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var p := c.get_parent()
		if p is Control and not p is Container and p.size.x > 4.0 and r.end.x > p.get_global_rect().end.x + 1.0: why = "buiten de kaart"
	if why == "": return
	bad += 1
	print("FOUT   %s: '%s' %s (%s)" % [main.hud.menus.page, str(c.text).left(50), why, r])


func _run() -> void:
	# Without a screen the window keeps its own size unless you say so.
	for shape in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(1024, 768)]:
		root.size = shape
		await _all()
		main.free()
		await process_frame
	print("KLAAR past, fouten: %d  (%d teksten)" % [bad, seen])
	quit()


func _all() -> void:
	Map.go("belt")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for full in [false, true]:
		if full:
			for i in Story.JOBS.size(): main.story.done[i] = 3
		for p in ["home", "water", "nieuw", "races", "jachten", "race", "vrij", "jacht", "plank", "schuur", "verhaal", "prijzen", "natuur", "kaart", "radio", "album", "opties", "kopie", "doelen"]:
			main._page(p)
			for i in 40: await process_frame
			for c in main.hud.menus.find_children("*", "Control", true, false):
				if c is Label or c is Button: _text(c)
	# Every part and job as it stands on the big card at the start.
	var m = main.hud.menus
	var room: float = (600.0 if not m.tall else 640.0) - 90.0
	for j in Story.JOBS:
		var s := "%s: %s" % [Story.PARTS[j.part].name if Story.PARTS[j.part] is Dictionary else str(Story.PARTS[j.part]), j.name]
		var at := Menus.fit(Look.body(), s, room, 20)
		if at < 15:
			bad += 1
			print("FOUT   kaart: '%s' wordt %d groot" % [s, at])
