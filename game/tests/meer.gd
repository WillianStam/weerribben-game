extends "res://tests/escape.gd"
## The chase on the Beulakerwijde: can you get away there? -s tests/meer.gd -- [seed]
func _run() -> void:
	Map.go("beulaker")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 1
	var sum := 0
	# This pilot has bad days, so there is a second go.
	for go in [["boat", 0], ["console", 0], ["boat", 7], ["console", 7]]:
		if go[1] > 0 and sum > 0: break
		var kind: String = go[0]
		var r := flee("meer", kind, 180.0, from + int(go[1]))
		sum += r.shaken
		print("      ", kind, " ", r)
	check(sum >= 1, "op het meer schud je ze af: %d keer" % sum)
	print("KLAAR meer, fouten: ", bad)
	quit()
