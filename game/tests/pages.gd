extends SceneTree
## Pictures of every page of the menu. Run: godot --path game --position -3000,0 --resolution 1266x585 --disable-vsync -s tests/pages.gd [-- page page]
var main: Node

func _init() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../blender/preview/page_%s%s.png" % ["t_" if root.size.y > root.size.x else "", name])

func _run() -> void:
	if OS.has_environment("DORP"): preload("res://scripts/map.gd").go(OS.get_environment("DORP"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.story.done = {0: 3, 1: 2, 2: 1, 3: 3}
	main.radio.total = 27000
	main.jacht_times = {"dorp": 96.4}
	main.jacht_medals = {"dorp": 2}
	main.prizes.ducks = {0: true, 3: true, 7: true, 11: true, 12: true, 15: true}
	main.prizes.clogs = {1: true, 4: true, 15: true}
	main.prizes.counts = {"eend": 6.0, "stam": 14.0, "bocht": 61.0, "km": 38.2, "langs": 30.0, "combo": 5.0, "dag": 5.0, "dag_vlot": 7.3, "dag_bui": 8.1, "dag_dier": 10.0, "dag_twee": 10.0, "vis_voorn": 24.0, "vis_snoek": 88.0, "vis_paling": 61.0, "vis_baars": 31.0, "vis_laars": 29.0, "vis_meerval": 187.0, "vis_pet": 24.0, "vis_brasem": 44.0, "dier_ijsvogel": 2.0}
	main.prizes.day_count = 3.0
	main.outing = "vrij" if "vrij" in OS.get_cmdline_user_args() else main.outing
	var only := OS.get_cmdline_user_args()
	for p in ["home", "water", "nieuw", "races", "jachten", "race", "vrij", "jacht", "plank", "schuur", "verhaal", "prijzen", "natuur", "kaart", "pauze", "radio", "album", "opties", "kopie", "doelen"]:
		if not only.is_empty() and not p in only: continue
		if p == "pauze":
			main.play(false)
			main._pause()
		else: main._page(p)
		await _shot(p)
	if only.is_empty() or "reis" in only:
		main.hud.menus.journey("Giethoorn")
		main.hud.menus.travelled(0.6)
		await _shot("reis")
	if only.is_empty() or "foto" in only:
		main.play(false)
		main.boat.speed = 20.0
		main.boat.jump()
		for i in 40: await process_frame
		main._pause()
		main._photo()
		main._process(0.016)
		await _shot("foto")
		main.hud.menus.stamp()
		await _shot("stempel")
		main._main_menu()
	if only.is_empty() or "praat" in only:
		main.play_job(5)
		main.hud.menus._letters = 999.0
		await _shot("praat")
		main.hud.menus._next_line()
		main.hud.menus._next_line()
		main.hud.menus._letters = 999.0
		await _shot("praat2")
	if only.is_empty() or "uitslag" in only:
		main.play_job(5, false)
		main.countdown = 0.0
		main.story.go()
		var keep: Dictionary = main.story.done.duplicate()
		main._job_done(true, 2, 2.4, "")
		main.hud.menus._end_talk()
		main.hud.menus._pop = 3.0
		await _shot("uitslag")
	quit()
