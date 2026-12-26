extends SceneTree
## Every Dutch line in a balloon has a voice, and shouting it does not get in the way.
func _init() -> void:
	_run()

func _run() -> void:
	var bad := 0
	var Shout = load("res://scripts/shout.gd")
	var Mate = load("res://scripts/mate.gd")
	var Guests = load("res://scripts/guests.gd")
	var Sound = load("res://scripts/sound.gd")
	var all: Array = []
	for who in ["kant", "vlot", "boot", "visser"]: all.append_array(Shout.TEXT[who])
	for list in [Mate.ASK, Mate.WHEE, Mate.OFF, Guests.ASK, Guests.WHEE, Guests.WISH, load("res://scripts/sluis.gd").WORDS, load("res://scripts/vissen.gd").WOW]: all.append_array(list)
	var s = Sound.new()
	root.add_child(s)
	await process_frame
	var most := 0
	for t in all:
		var t0 := Time.get_ticks_usec()
		if not s.call_out(t.replace("\"", ""), 0.9):
			bad += 1
			print("FOUT geen stem: ", t)
		most = maxi(most, Time.get_ticks_usec() - t0)
		s.hush()
	print("OK zinnen: %d, traagste keer laden %.1f ms" % [all.size(), most / 1000.0])
	if s.call_out("Sugoi!", 0.9):
		bad += 1
		print("FOUT stem voor een zin zonder stem")
	s.switch(false)
	if s.call_out("Vol gas!", 0.9):
		bad += 1
		print("FOUT roept met geluid uit")
	print("KLAAR stemmen, fouten: %d" % bad)
	quit()
