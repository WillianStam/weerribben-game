extends Node
## The guitar at the fire. Notes roll from the middle to your two thumbs, and every one you touch in time is a note of the
## tune, so it is really you who plays it. As long as it goes well your friends join in: first the wood, then clapping,
## then they sing. The tunes are old ones that belong to everybody; the words are our own.

const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")
const Mate = preload("res://scripts/mate.gd")

## name, beats a minute, beats in a bar, lines of [notes, words, chords]. A note is pitch:beats, two at once with a +.
const SONGS := [
	{"key": "tank", "name": "De tank is leeg", "tune": "Altijd is Kortjakje ziek", "pace": 100.0, "bar": 4, "lines": [
		["C4:1 C4:1 G4:1 G4:1 A4:1 A4:1 G4:2", "Al-tijd is de tank weer leeg", "C:4 F:2 C:2"],
		["F4:1 F4:1 E4:1 E4:1 D4:1 D4:1 C4:2", "mid-den op het gro-te meer", "F:2 C:2 G:2 C:2"],
		["G4:1 G4:1 F4:1 F4:1 E4:1 E4:1 D4:2", "Roep maar naar een an-d're boot", "C:2 F:2 C:2 G:2"],
		["G4:1 G4:1 F4:1 F4:1 E4:1 E4:1 D4:2", "die ligt daar al sinds de lunch", "C:2 F:2 C:2 G:2"],
		["C4:1 C4:1 G4:1 G4:1 A4:1 A4:1 G4:2", "Al-tijd is de tank weer leeg", "C:4 F:2 C:2"],
		["F4:1 F4:1 E4:1 E4:1 D4:1 D4:1 C4:2", "roei-en met een hal-ve plank", "F:2 C:2 G:2 C:2"]]},
	{"key": "broek", "name": "Mijn zwembroek", "tune": "My Bonnie", "pace": 144.0, "bar": 3, "up": 1, "lines": [
		["G3:1 E4:1.5 D4:0.5 C4:1 D4:1 C4:1 A3:1 G3:1 E3:4", "Mijn zwem-broek die dreef naar de o-ver", "C:1 C:3 F:3 C:5"],
		["G3:1 E4:1.5 D4:0.5 C4:1 C4:1 B3:1 C4:1 D4:5", "mijn zwem-broek die dreef mij voor-bij", "C:1 C:3 G:3 G:5"],
		["G3:1 E4:1.5 D4:0.5 C4:1 D4:1 C4:1 A3:1 G3:1 E3:4", "Een rei-ger die liep er-mee ver-der", "C:1 C:3 F:3 C:5"],
		["G3:1 A3:1 D4:1 C4:1 B3:1 A3:1 B3:1 C4:5", "hij staat hem veel be-ter dan mij", "C:1 F:3 G:3 C:5"],
		["G3:3 C4:3 A3:3 D4:2 D4:1", "Breng hem, breng hem, ach", "C:3 C:3 F:3 G:3"],
		["B3:1 B3:1 B3:1 B3:1 A3:1 B3:1 C4:1 D4:1 E4:4", "breng toch mijn zwem-broek te-rug, te-rug", "G:6 C:6"],
		["G3:3 C4:3 A3:3 D4:2 C4:1", "Breng hem, breng hem, ach", "C:3 C:3 F:3 G:3"],
		["B3:1 B3:1 B3:1 B3:1 A3:1 B3:1 C4:3", "breng toch mijn zwem-broek te-rug", "G:6 C:3"]]},
	{"key": "vlot", "name": "En als het vlot", "tune": "When the saints", "pace": 152.0, "bar": 4, "up": 3, "lines": [
		["C4:1 E4:1 F4:1 G4:5", "En als het vlot", "C:3 C:5"],
		["C4:1 E4:1 F4:1 G4:5", "straks on-der gaat", "C:3 C:5"],
		["C4:1 E4:1 F4:1 G4:2 E4:2 C4:2 E4:2 D4:5", "dan zit ik op de hoog-ste kist", "C:3 C:4 C:4 G:5"],
		["E4:1 E4:1 D4:1 C4:3 C4:1 E4:2 G4:1 G4:1 F4:5", "met een pan soep en al mijn vrien-den", "G:3 C:4 C:4 F:5"],
		["E4:1 F4:1 G4:2 E4:2 C4:2 D4:2 C4:4", "en we wa-ren net zo droog", "F:2 C:4 G:4 C:4"]]},
	{"key": "schipper", "name": "De natte schipper", "tune": "Drunken sailor", "pace": 112.0, "bar": 4, "twice": true, "lines": [
		["A4:0.5 A4:0.25 A4:0.25 A4:0.5 A4:0.25 A4:0.25 A4:0.5 D4:0.5 F4:0.5 A4:0.5", "Wat doen we toch met de nat-te schip-per", "Dm:4"],
		["G4:0.5 G4:0.25 G4:0.25 G4:0.5 G4:0.25 G4:0.25 G4:0.5 C4:0.5 E4:0.5 G4:0.5", "wat doen we toch met de nat-te schip-per", "C:4"],
		["A4:0.5 A4:0.25 A4:0.25 A4:0.5 A4:0.25 A4:0.25 A4:0.5 B4:0.5 C5:0.5 D5:0.5", "wat doen we toch met de nat-te schip-per", "Dm:4"],
		["C5:0.5 A4:0.5 G4:0.5 E4:0.5 D4:1 D4:1", "vroeg al in de mor-gen", "C:2 Dm:2"],
		["A4:1 A4:0.5 A4:0.5 A4:0.5 D4:0.5 F4:0.5 A4:0.5", "Hang hem o-ver de re-ling", "Dm:4"],
		["G4:1 G4:0.5 G4:0.5 G4:0.5 C4:0.5 E4:0.5 G4:0.5", "hang hem o-ver de re-ling", "C:4"],
		["A4:1 A4:0.5 A4:0.5 A4:0.5 B4:0.5 C5:0.5 D5:0.5", "geef hem soep en een han-doek", "Dm:4"],
		["C5:0.5 A4:0.5 G4:0.5 E4:0.5 D4:1 D4:1", "vroeg al in de mor-gen", "C:2 Dm:2"]]},
	{"key": "vlooien", "name": "De Vlooienmars", "tune": "maar dan op een gitaar", "pace": 150.0, "bar": 4, "twice": true, "lines": [
		["D5:0.5 C5:0.5 F4:1 A4+F5:1 A4+F5:1", "_ _ _ _ _", "C:1 F:3"],
		["D5:0.5 C5:0.5 F4:1 A4+F5:1 A4+F5:1", "_ _ _ _ _", "C:1 F:3"],
		["D5:0.5 C5:0.5 F4:1 A4+F5:1 D4:1 A4+F5:1", "_ _ _ _ _ _", "C:1 F:2 Dm:2"],
		["C4:1 Bb4+E5:1 Bb4+E5:1", "_ _ _", "C:3"],
		["D5:0.5 C5:0.5 C4:1 Bb4+E5:1 Bb4+E5:1", "_ _ _ _ _", "C:4"],
		["D5:0.5 C5:0.5 C4:1 Bb4+E5:1 Bb4+E5:1", "_ _ _ _ _", "C:4"],
		["D5:0.5 C5:0.5 C4:1 Bb4+E5:1 D4:1 Bb4+E5:1", "_ _ _ _ _ _", "C:3 G:2"],
		["F4:1 A4+F5:1 A4+F5:1", "_ _ _", "F:3"]]},
	{"key": "maarten", "name": "Lampion op stok", "tune": "zoals ze het zingen aan de deur", "pace": 138.0, "bar": 4, "up": 2, "lines": [
		["G4:1 G4:1 A4:1 G4:1 E4:4", "Lam-pi-on op stok", "C:4 C:4"],
		["G4:1 G4:1 A4:1 G4:1 E4:4", "wij staan in de boot", "C:4 C:4"],
		["F4:1 F4:1 E4:1 F4:1 D4:1 D4:1 G4:2", "heb je snoep of heb je soep", "G:4 G:4"],
		["E4:1 E4:1 D4:1 E4:1 C4:4", "zeg het dan maar vlug", "C:4 C:4"],
		["A4:1 A4:1 B4:1 A4:1 G4:4", "Geef een man-da-rijn", "F:4 C:4"],
		["F4:1 F4:1 A4:1 F4:1 E4:4", "liefst niet drie of vier", "F:4 C:4"],
		["G4:1 G4:1 A4:1 G4:1 E4:1 F4:1 D4:2", "want mijn jas zit al zo vol", "C:4 G:4"],
		["E4:1 E4:1 D4:1 D4:1 C4:4", "en we zijn pas hier", "C:2 G:2 C:4"],
		["C5:1 C5:1 B4:1 A4:1 G4:4", "Waait het licht-je uit", "F:4 C:4"],
		["A4:1 A4:1 G4:1 F4:1 E4:4", "dan doen wij hem aan", "F:4 C:4"],
		["G4:1 G4:1 A4:1 G4:1 E4:1 F4:1 D4:2", "Ook al zie je ons niet meer", "C:4 G:4"],
		["E4:1 E4:1 D4:1 D4:1 C4:4", "ie-der hoort ons wel", "C:2 G:2 C:4"]]},
	{"key": "weekend", "name": "Eén weekend", "tune": "van niemand anders", "pace": 126.0, "bar": 4, "twice": true, "lines": [
		["E4:1 G4:1 G4:1 A4:1 G4:2 E4:2", "Een week-end zou het zijn", "C:4 C:4"],
		["E4:1 D4:1 D4:1 E4:1 F4:1 D4:1 D4:2", "een kof-fer en een zak chips", "G:4 G:4"],
		["D4:1 F4:1 A4:1 A4:1 G4:1 F4:1 A4:2", "maar het vlot had nog een plek", "F:4 F:4"],
		["G4:1 F4:1 E4:1 D4:1 E4:1 D4:1 C4:2", "en de soep was nog niet op", "G:4 C:4"],
		["G4:1 C5:1 C5:1 C5:1 A4:1 A4:1 G4:2", "Schuif maar op, schuif maar weer op", "C:4 F:2 C:2"],
		["G4:1 A4:1 G4:1 E4:1 F4:1 E4:1 D4:2", "er kan al-tijd ie-mand bij", "C:4 G:4"],
		["G4:1 C5:1 C5:1 C5:1 A4:1 A4:1 G4:2", "Het jaar is om, wij nog niet", "C:4 F:2 C:2"],
		["G4:1 A4:1 G4:1 F4:1 E4:1 D4:1 C4:2", "en mor-gen zijn we er nog", "C:2 G:4 C:2"]]},
]
const CHORDS := {"C": [48, 55, 60, 64], "F": [41, 53, 57, 60], "G": [43, 50, 55, 59], "Dm": [50, 57, 62, 65]}
const STEP := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
const PERFECT := 0.085
const NEARLY := 0.19
## Seconds a note is on its way, and the shortest time between two that you have to play yourself.
const ROLL := 1.55
const GAP := 0.27
## From how warm it is somebody joins in: [warmth, friend, how many octaves away, how far off the tune, loudness]
const CHOIR := [[7.0, 2, 0, 0.0, 0.34], [12.0, 1, -1, 0.02, 0.42], [17.0, 0, 0, -0.32, 0.30]]
const WARM := 24.0
const STARS := [0.45, 0.70, 0.88]
const SAYS := [["De kikkers zijn gestopt. Uit beleefdheid.", "Mooi. Was dat een liedje?", "Lange heeft zijn oren weer opengedaan."], ["Ik herkende het bij de tweede regel.", "Mijn oma speelt dit ook. Zij is iets sneller klaar."],
	["Nog een! Nog een!", "Hé, ik kreeg er zin van in een tweede zak chips."], ["Jij hebt dit thuis geoefend. Geef het toe.", "Aan de overkant deden ze hun raam open. Om te luisteren!"]]

var main: Node
var on := false
var song := 0
## "speel" or "klaar"
var state := ""
var clock := 0.0
var end := 0.0
var warm := 0.0
var streak := 0
var longest := 0
var points := 0.0
var need := 0
var strays := 0
var stars := 0
## Everything that has to sound: [{t, side (0 left, 1 right, 2 both), pitch: [], word, yours, got: [left, right], done}]
var notes: Array = []
## The seat at the fire that has the guitar.
var seat := 0
var _beats: Array = []       # [t, what, pitch or loudness], what the others do of their own accord
var _lines: Array = []       # [t from, t to, [[syllable, t], ...]]
var _next := 0
var _beat := 0
var _bpm := 100.0
## How far behind the music your thumbs are on average: glass and speakers take their time. It is learnt while you play.
var lag := 0.0
var _said := ["", 0.0, Look.CREAM]
var _joined := {}
var _flash := [9.0, 9.0]
var _good := [0, 0]
var _verdict := ""
var _new := false
var _after: Callable
var _box: Control
var _tap: Control
var _end: Control
var _strings: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer] = []
var _others: Array[AudioStreamPlayer] = []
var _turn := [0, 0, 0]
var _wav := {}
var _wood: Node3D
var _ask: Button


func setup(new_main: Node) -> void:
	main = new_main
	main.fire.band = self
	_box = Control.new()
	_box.visible = false
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.hud.add_child(_box)
	_tap = Control.new()
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.mouse_filter = Control.MOUSE_FILTER_STOP
	_tap.gui_input.connect(_touch)
	_tap.draw.connect(_paint)
	_box.add_child(_tap)
	_end = Control.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_end)
	# At the end of a whole day the guitar lies beside the fire.
	_ask = Look.button("Pak de gitaar", Look.TEAL, 26, func():
		var day = main.day
		begin(next_song(), 2, day._page))
	_ask.visible = false
	main.hud.add_child(_ask)


static func pitch(text: String) -> int:
	var at: int = STEP[text[0]]
	if text.length() > 2: at += 1 if text[1] == "#" else -1
	return at + 12 * (int(text[-1]) + 1)


static func hz(note: float) -> float: return 440.0 * pow(2.0, (note - 69.0) / 12.0)


static func record(key: String) -> int: return int(Book.open().get_value("gitaar", key, 0))


## The first one you have not played yet, and otherwise the one with the fewest stars.
static func next_song() -> int:
	var best := 0
	for i in SONGS.size():
		if record(SONGS[i].key) < record(SONGS[best].key): best = i
	return best


## Writes out a song: when each note comes, on which side, and what everybody else does.
func read(which: int) -> void:
	song = which
	var s: Dictionary = SONGS[which]
	_bpm = s.pace
	notes.clear()
	_beats.clear()
	_lines.clear()
	var one := 60.0 / _bpm
	var up: int = s.get("up", 0)
	var t := 0.0
	var last := -9.0
	var before := 0
	var side := 0
	for round_ in 2 if s.get("twice", false) else 1:
		# The second time round a little faster, because that is how it always goes.
		if round_ == 1: one *= 0.86
		for l in s.lines:
			var words: Array = Array(l[1].replace("-", " -").split(" ", false))
			var from := t
			var said := []
			var many: PackedStringArray = l[0].split(" ")
			for i in many.size():
				var q := many[i].split(":")
				var tones: Array = Array(q[0].split("+")).map(func(p): return pitch(p) + up)
				var word: String = words[i] if i < words.size() else "_"
				var yours := t - last >= GAP - 0.001
				if yours:
					# Up in the tune is to the right, down to the left; the same note twice in a hurry goes to the other hand.
					if tones[-1] > before: side = 1
					elif tones[-1] < before: side = 0
					elif t - last < 0.48: side = 1 - side
					last = t
					before = tones[-1]
				notes.append({"t": t, "side": 2 if tones.size() > 1 else side, "pitch": tones, "word": word, "yours": yours, "got": [false, false], "done": false})
				if word != "_": said.append([word, t])
				t += float(q[1]) * one
			var c := from
			for h in l[2].split(" "):
				var q: PackedStringArray = h.split(":")
				var n := int(q[1])
				for b in n:
					# The bass on one, the rest of the hand on the others.
					if b % int(s.bar) == 0 or n <= 2 and b == 0: _beats.append([c, "bas", CHORDS[q[0]][0] + up])
					else: _beats.append([c, "slag", [CHORDS[q[0]][1] + up, CHORDS[q[0]][2] + up, CHORDS[q[0]][3] + up]])
					_beats.append([c, "hout" if b % 2 == 0 else "klap", 0.0])
					c += one
			_lines.append([from, t, said])
	end = t
	need = notes.reduce(func(a, n): return a + (1 if n.yours else 0), 0)


## Starts a song at the fire that burns. at_seat: who holds the guitar. after: when you have had enough.
func begin(which: int, at_seat: int, after: Callable) -> void:
	read(which)
	seat = at_seat
	_after = after
	on = true
	state = "speel"
	_ask.visible = false
	main.hud.menus.close()
	main.fire.stays = seat >= 0
	_box.visible = true
	for c in _end.get_children(): c.queue_free()
	var away := Look.button("Stoppen", Color(Look.INK, 0.8), 20, done)
	away.size = Vector2(130, 56)
	away.position = main.hud.menus.edge + Vector2(14, 14)
	_end.add_child(away)
	clock = -maxf(ROLL + 0.5, 60.0 / _bpm * int(SONGS[which].bar) + 0.4)
	warm = 4.0
	streak = 0
	longest = 0
	points = 0.0
	stars = 0
	strays = 0
	_next = 0
	_beat = 0
	_joined = {}
	_flash = [9.0, 9.0]
	_said = ["", 0.0, Look.CREAM]
	_load()
	if not is_instance_valid(_wood) and seat >= 0 and seat < main.fire._folk.size():
		_wood = preload("res://models/gitaar.glb").instantiate()
		main.fire._folk[seat].add_child(_wood)
		_wood.position = Vector3(0.12, 0.62, -0.31)
		_wood.rotation = Vector3(-0.22, 0.0, -0.20)


func _load() -> void:
	if not _wav.is_empty(): return
	for n in ["snaar", "snaar_dof", "hout", "klap", "zing_a", "zing_e", "zing_i", "zing_o", "zing_u"]: _wav[n] = load("res://sounds/%s.wav" % n)
	for d in [[_strings, 6], [_voices, 4], [_others, 6]]:
		for k in d[1]:
			var p := AudioStreamPlayer.new()
			add_child(p)
			d[0].append(p)


func _play(which: int, what: String, high: float, loud: float) -> void:
	if not main.sound.on or main.away: return
	var all: Array = [_strings, _voices, _others][which]
	var p: AudioStreamPlayer = all[_turn[which] % all.size()]
	_turn[which] += 1
	p.stream = _wav[what]
	p.pitch_scale = clampf(high, 0.2, 4.0)
	# Everybody together is loud: leave some room, so nothing crackles.
	p.volume_db = linear_to_db(loud * 0.78)
	p.play()


func _pluck(note: Dictionary, loud: float) -> void:
	for p in note.pitch: _play(0, "snaar", hz(p) / 261.63, loud / sqrt(note.pitch.size()))


## Your friends sing one syllable, without a guitar.
func choir(pitch_: int, letter: String) -> void:
	_load()
	for c in CHOIR: _play(1, "zing_" + letter, hz(pitch_ + 12.0 * c[2] + c[3]) / 196.0, c[4] * 0.9)


## Everybody who feels like it sings the syllable, each at their own height.
func _sing(note: Dictionary) -> void:
	if note.word == "_": return
	var letter := "a"
	for c in note.word.to_lower():
		if c in "aeiou":
			letter = c
			break
	for c in CHOIR:
		if warm >= c[0]: _play(1, "zing_" + letter, hz(note.pitch[-1] + 12.0 * (c[2] - (1 if note.pitch[-1] > 69 else 0)) + c[3]) / 196.0, c[4])


func press(side: int) -> void:
	if not on or state != "speel": return
	_flash[side] = 0.0
	var now := clock - lag
	var best = null
	for n in notes:
		if n.t > now + NEARLY: break
		if n.done or not n.yours or n.t < now - NEARLY or n.side != 2 and n.side != side or n.got[side]: continue
		if best == null or absf(n.t - now) < absf(best.t - now): best = n
	if best == null:
		# Touched for nothing: the hand lies on the strings.
		_good[side] = 0
		if clock > -0.5:
			strays += 1
			warm = maxf(0.0, warm - 1.0)
		_play(0, "snaar_dof", 1.0 + 0.2 * side, 0.4)
		return
	best.got[side] = true
	_good[side] = 2 if absf(best.t - now) < PERFECT else 1
	var clean := absf(best.t - now) < PERFECT
	var early: bool = best.t > now
	lag = clampf(lag + (clock - best.t - lag) * 0.12, 0.0, 0.10)
	if best.side == 2 and not (best.got[0] and best.got[1]): return
	best.done = true
	points += 1.0 if clean else 0.72
	streak += 1
	longest = maxi(longest, streak)
	warm = minf(WARM, warm + (1.0 if clean else 0.6))
	_pluck(best, 0.9)
	_sing(best)
	_say("Zuiver!" if clean else "Vroeg" if early else "Laat", Color(0.55, 0.95, 0.55) if clean else Look.CREAM)


func _say(text: String, paint: Color) -> void: _said = [text, 0.7, paint]


func step(dt: float) -> void:
	if not on or main.away: return
	dt = minf(dt, 0.1)
	for k in 2: _flash[k] += dt
	_said[1] = maxf(0.0, _said[1] - dt)
	if state != "speel": return
	var was := clock
	clock += dt
	# Counting in on the wood.
	var one := 60.0 / _bpm
	for k in int(SONGS[song].bar):
		var at := -one * (k + 1)
		if was < at and clock >= at: _play(2, "hout", 1.5, 0.5)
	while _beat < _beats.size() and _beats[_beat][0] <= clock:
		_play_beat(_beats[_beat])
		_beat += 1
	for i in range(_next, notes.size()):
		var n: Dictionary = notes[i]
		if n.t > clock: break
		if not n.yours and not n.done:
			# Too quick to touch: they come along by themselves as long as you are in the tune.
			n.done = true
			if streak > 0:
				_pluck(n, 0.7)
				_sing(n)
		elif n.yours and not n.done and n.t < clock - NEARLY - lag:
			n.done = true
			streak = 0
			warm = maxf(0.0, warm - 2.2)
			_say("Mis", Color(1.0, 0.62, 0.45))
		if n.done and i == _next: _next += 1
	for c in CHOIR:
		if warm >= c[0] and not _joined.has(c[1]):
			_joined[c[1]] = clock
			main.sound.one("point", 1.2, 0.25)
	if clock > end + 0.9: finish()


func score() -> float: return clampf((points - 0.15 * strays) / maxf(need, 1), 0.0, 1.0)


func finish() -> void:
	state = "klaar"
	var got := score()
	stars = STARS.filter(func(q): return got >= q).size()
	var key: String = SONGS[song].key
	_new = stars > record(key)
	if _new:
		Book.open().set_value("gitaar", key, stars)
		Book.keep()
	if stars > 0: main.prizes.add("gitaar")
	if stars == 3: main.prizes.most("gitaar_ster", SONGS.filter(func(q): return record(q.key) == 3).size())
	main.prizes.most("gitaar_reeks", longest)
	main.prizes.save()
	_verdict = SAYS[stars].pick_random()
	main.sound.one("finish" if stars > 0 else "boe", 1.0, 0.7)
	for c in _end.get_children(): c.queue_free()
	var view_: Vector2 = main.hud.menus.view
	var w := minf(view_.x - 40.0, 760.0)
	var tall: bool = main.hud.tall
	var on_ := (song + 1) % SONGS.size()
	var todo := [["Nog eens", Look.WOOD, func(): begin(song, seat, _after)], [SONGS[on_].name, Look.ORANGE, func(): begin(on_, seat, _after)], ["Klaar", Look.TEAL, done]]
	for i in 3:
		var b := Look.button(todo[i][0], todo[i][1], 26, todo[i][2])
		b.size = Vector2(w, 74) if tall else Vector2((w - 24.0) / 3.0, 80)
		b.position = Vector2((view_.x - w) * 0.5, view_.y * 0.66 + i * 86.0) if tall else Vector2((view_.x - w) * 0.5 + i * (b.size.x + 12.0), view_.y - 110.0 - main.hud.menus.edge.y)
		_end.add_child(b)


## Away with the guitar, and on with whatever came after it.
## A song that plays itself, under a film: everybody knows it by now, so everybody joins in.
var hums := false
func hum(which: int) -> void:
	_load()
	read(which)
	_beat = 0
	_next = 0
	clock = -0.05
	hums = true


func hush() -> void:
	if not hums: return
	hums = false
	for p in _strings + _voices + _others: p.stop()


func _process(dt: float) -> void:
	if not hums or main.away: return
	clock += minf(dt, 0.1)
	# First one voice, and with every line more of them.
	warm = 2.0 + clock * 0.9
	while _beat < _beats.size() and _beats[_beat][0] <= clock:
		_play_beat(_beats[_beat])
		_beat += 1
	while _next < notes.size() and notes[_next].t <= clock:
		_pluck(notes[_next], 0.6)
		_sing(notes[_next])
		_next += 1
	if clock > end + 1.0: hush()


func _play_beat(b: Array) -> void:
	match b[1]:
		"bas": _play(2, "snaar", hz(b[2]) / 261.63, 0.42)
		"slag": for k in 3: _play(2, "snaar", hz(b[2][k]) / 261.63, 0.13)
		"hout": if warm >= 6.0: _play(2, "hout", 1.0, 0.30)
		"klap": if warm >= 10.0: _play(2, "klap", randf_range(0.95, 1.05), 0.26)


func done() -> void:
	if not on: return
	var after := _after
	stop()
	after.call()


func stop() -> void:
	if _ask: _ask.visible = false
	if not on: return
	on = false
	state = ""
	_box.visible = false
	main.fire.stays = false
	if is_instance_valid(_wood): _wood.queue_free()
	_wood = null
	for p in _strings + _voices + _others: p.stop()


func _touch(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not e.pressed: return
	# A finger also arrives as a mouse: count it once.
	if e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION: return
	press(0 if e.position.x < _tap.size.x * 0.5 else 1)


func _unhandled_key_input(e: InputEvent) -> void:
	if not on or e.is_echo() or not e.pressed: return
	if e.physical_keycode in [KEY_LEFT, KEY_A]: press(0)
	elif e.physical_keycode in [KEY_RIGHT, KEY_D]: press(1)


## How everybody at the fire sits as long as there is music.
func sits(i: int, p: Dictionary) -> Dictionary:
	var beat := clock * _bpm / 60.0
	var glad := clampf(warm / WARM, 0.0, 1.0) if state == "speel" else 0.8 if stars > 0 else 0.1
	if i == seat:
		var hit := minf(_flash[0], _flash[1])
		var down := exp(-hit * 9.0)
		p.bend = Vector3(-0.10, 0, 0.05 * sin(beat * PI))
		p.look = Vector3(-0.22, -0.30 + 0.12 * sin(beat * PI * 0.5), 0)
		p.hl = Vector3(-0.42 + 0.06 * sin(floorf(beat) * 2.4), 0.76, -0.40)
		p.hr = Vector3(0.15, 0.74 - 0.13 * down, -0.46)
		return p
	# Along with the music, from side to side; the warmer the wider.
	p.bend = Vector3(-0.12, 0, (0.05 + 0.13 * glad) * sin(beat * PI * 0.5 + 0.2 * i))
	p.look = Vector3(0.05, 0.25 * sin(beat * 0.4 + i), 0)
	if warm < 2.5 and state == "speel" and i % 2 == 1:
		# Hands over the ears.
		p.hl = Vector3(-0.17, 1.13, -0.10)
		p.hr = Vector3(0.17, 1.13, -0.10)
	elif state == "klaar" and stars > 0 or glad > 0.85 and i % 2 == 0:
		p.hl = Vector3(-0.34, 1.42 + 0.08 * sin(beat * PI + i), -0.10)
		p.hr = Vector3(0.34, 1.42 - 0.08 * sin(beat * PI + i), -0.10)
	elif warm >= 10.0:
		var apart := 0.03 + 0.15 * absf(sin(beat * PI * 0.5))
		p.hl = Vector3(-apart, 0.86, -0.40)
		p.hr = Vector3(apart, 0.86, -0.40)
	return p


func update() -> void:
	if on: _tap.queue_redraw()
	var may: bool = not on and main.fire.on and not main.fire.told and not main.fire.stays and main.day.on
	if _ask.visible != may: _ask.visible = may
	if may:
		_ask.size = Vector2(220, 64)
		_ask.position = main.hud.menus.edge + Vector2(14, 8)


func _paint() -> void:
	var c := _tap
	var tall: bool = main.hud.tall
	var m: Vector2 = main.hud.menus.edge
	var v := c.size
	var f := Look.big()
	var small := Look.body()
	var top := m.y + (74.0 if tall else 8.0)
	var put := func(text: String, y: float, size: int, colour: Color, font: Font):
		var wide := font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 30.0: size = int(size * (v.x - 30.0) / wide)
		c.draw_string_outline(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, 10, Color(Look.INK, 0.85 * colour.a))
		c.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, v.x, size, colour)
	var s: Dictionary = SONGS[song]
	put.call(s.name, top + 30, 34, Look.CREAM, f)
	if state == "klaar":
		for k in 3: Look.star(c, Vector2(v.x * 0.5 + (k - 1) * 76.0, top + 86), 30, k < stars)
		put.call("\"%s\"" % _verdict, top + 156, 24, Look.CREAM, small)
		put.call("%d%% raak, %d achter elkaar%s" % [roundi(score() * 100.0), longest, ". Je beste tot nu toe!" if _new else ""], top + 190, 21, Look.GOLD, small)
		return
	put.call("op de wijs van: " + s.tune if s.key != "vlooien" else s.tune, top + 56, 19, Color(Look.CREAM, 0.85), small)
	# How warm it is around the fire: who is singing along.
	var who := CHOIR.filter(func(q): return warm >= q[0]).map(func(q): return Mate.FRIENDS[q[1]].name)
	var band := Rect2(v.x * 0.5 - 130.0, top + 68, 260.0, 12.0)
	c.draw_rect(band.grow(3.0), Color(Look.INK, 0.7))
	c.draw_rect(Rect2(band.position, Vector2(band.size.x * warm / WARM, band.size.y)), Look.ORANGE.lerp(Look.GOLD, warm / WARM))
	for q in CHOIR: c.draw_rect(Rect2(band.position.x + band.size.x * q[0] / WARM - 1.5, band.position.y, 3.0, band.size.y), Color(Look.INK, 0.7))
	if not who.is_empty(): put.call(("%s zingt mee" % who[0]) if who.size() == 1 else "Iedereen zingt mee!" if who.size() == CHOIR.size() else "%s en %s zingen mee" % who, top + 106, 21, Look.GOLD, small)
	# The neck of the guitar, from thumb to thumb.
	var y := v.y * (0.78 if tall else 0.72)
	var mid := v.x * 0.5
	var ends := [m.x + (62.0 if tall else 120.0), v.x - m.x - (62.0 if tall else 120.0)]
	c.draw_rect(Rect2(0, y - 38, v.x, 76), Color(0.25, 0.14, 0.08, 0.80))
	c.draw_rect(Rect2(0, y - 38, v.x, 4), Color(0.85, 0.66, 0.36, 0.7))
	c.draw_rect(Rect2(0, y + 34, v.x, 4), Color(0.85, 0.66, 0.36, 0.7))
	for k in range(-4, 5): c.draw_rect(Rect2(mid + k * v.x * 0.095 - 1.5, y - 34, 3, 68), Color(0.80, 0.78, 0.72, 0.30))
	for k in range(-1, 2): c.draw_line(Vector2(0, y + k * 14.0), Vector2(v.x, y + k * 14.0), Color(0.92, 0.90, 0.82, 0.42), 1.6)
	for k in 2:
		var pop := exp(-_flash[k] * 8.0)
		var paint: Color = [Look.CREAM, Look.GOLD, Color(0.55, 0.95, 0.55)][_good[k]] if _flash[k] < 0.35 else Look.CREAM
		c.draw_circle(Vector2(ends[k], y), 44.0 + 10.0 * pop, Color(Look.INK, 0.55), true, -1.0, true)
		c.draw_arc(Vector2(ends[k], y), 42.0 + 10.0 * pop, 0, TAU, 40, paint, 6.0, true)
	for i in range(notes.size() - 1, _next - 1, -1):
		var n: Dictionary = notes[i]
		if n.done or not n.yours or n.t > clock + ROLL: continue
		var k: float = 1.0 - (n.t - clock) / ROLL
		var see := smoothstep(0.0, 0.12, k)
		if n.side == 2: c.draw_line(Vector2(lerpf(mid, ends[0], k), y), Vector2(lerpf(mid, ends[1], k), y), Color(Look.GOLD, 0.5 * see), 6.0, true)
		for side in 2:
			if n.side != 2 and n.side != side or n.got[side]: continue
			_cap(c, Vector2(lerpf(mid, ends[side], k), y), Look.GOLD if n.side == 2 else [Look.ORANGE, Look.TEAL][side], see)
	if clock < 0.0:
		var left := ceili(-clock * _bpm / 60.0)
		if left <= int(s.bar): put.call(str(left), y - 58.0, 60, Look.GOLD, f)
		elif notes[0].t - clock > 0.0: put.call("Tik als de dop in de ring rolt", y - 58.0, 26, Look.CREAM, f)
	elif _said[1] > 0.0: put.call(_said[0], y - 54.0, 30, Color(_said[2], minf(1.0, _said[1] * 3.0)), f)
	_words(c, y + (92.0 if not tall else 100.0), v)


## The top of a bottle, seen from above.
func _cap(c: Control, at: Vector2, paint: Color, see: float) -> void:
	var edge := PackedVector2Array()
	for k in 36: edge.append(at + Vector2.from_angle(k * TAU / 36.0) * (29.0 if k % 2 == 0 else 25.5))
	c.draw_colored_polygon(edge, Color(paint.darkened(0.35), see))
	c.draw_circle(at, 22.0, Color(paint, see), true, -1.0, true)
	c.draw_circle(at + Vector2(-6, -7), 5.0, Color(1, 1, 1, 0.45 * see), true, -1.0, true)


## The words, and how far you are in them.
func _words(c: Control, y: float, v: Vector2) -> void:
	var at := 0
	while at < _lines.size() - 1 and clock > _lines[at][1] - 0.15: at += 1
	var f := Look.big()
	for row in 2:
		if at + row >= _lines.size(): break
		var line: Array = _lines[at + row][2]
		if line.is_empty(): continue
		var text := ""
		for q in line: text += (q[0].substr(1) if q[0].begins_with("-") else (" " if text != "" else "") + q[0])
		var size := 30 if row == 0 else 20
		var wide := f.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if wide > v.x - 36.0:
			size = int(size * (v.x - 36.0) / wide)
			wide = f.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var x := (v.x - wide) * 0.5
		var below := y + row * 32.0
		c.draw_string_outline(f, Vector2(x, below), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(Look.INK, 0.85))
		c.draw_string(f, Vector2(x, below), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Look.CREAM, 1.0 if row == 0 else 0.6))
		if row > 0: continue
		var sung := ""
		for q in line:
			if q[1] <= clock: sung += (q[0].substr(1) if q[0].begins_with("-") else (" " if sung != "" else "") + q[0])
		if sung != "": c.draw_string(f, Vector2(x, below), tr(sung), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Look.GOLD)
