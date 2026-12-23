extends "res://tests/moods.gd"
## Pictures of the conversations with the drawn people. Run without --headless, landscape or portrait:
## -s tests/talk_look.gd -- name job:line job:line ...   (job from 0; line -1, -2: from the end, after the job)
func _run() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sound.on = false
	for i in 10: await process_frame
	var m = main.hud.menus
	var a := OS.get_cmdline_user_args()
	for q in a.slice(1):
		var j: Dictionary = main.Story.JOBS[int(q.get_slice(":", 0))]
		var n := int(q.get_slice(":", 1))
		var lines: Array = j.before if n >= 0 else j.after
		if n < 0: n += lines.size()
		m.me = "jij2" if j.part >= 3 else "jij"
		m.talk(lines, func(): pass, "%s. %s" % [int(q.get_slice(":", 0)) + 1, j.name])
		for i in n:
			for k in 6: await process_frame
			m._letters = 9999.0
			await process_frame
			m._next_line()
		for k in 45: await process_frame
		m._letters = 9999.0
		await process_frame
		await _shot("%s_%s" % [a[0], q.replace(":", "_")])
	main._page("verhaal")
	for i in 20: await process_frame
	await _shot("%s_verhaal" % a[0])
	quit()
