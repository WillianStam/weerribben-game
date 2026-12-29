extends Node
## All sound. Loops follow the boat; short sounds are played by name. The files come from sound/make_sounds.py.

const LOOPS := ["motor_boat", "motor_punter", "motor_console", "motor_moeras", "water", "wind", "slide", "reeds", "marsh", "siren", "regen", "vuur", "kikkers", "braden"]
const SHORT := ["splash", "sis", "plop", "thud", "whoosh", "point", "bank", "gate", "beep", "go", "finish", "click", "quack", "klok", "boe", "bee", "blaf", "donder", "krat", "zeil", "knal", "carbid", "pijl", "krak", "bel", "hoorn", "brabbel_a", "brabbel_e", "brabbel_i", "brabbel_o", "brabbel_u"]
## How high somebody mumbles in a conversation. Whoever is not here says nothing.
const PITCH := {"geert": 0.72, "truus": 1.26, "rinus": 1.00, "wouter": 0.84, "siem": 0.78, "sjaak": 0.88, "riet": 1.34, "loes": 1.44, "barones": 1.18, "schipper": 0.60, "harm": 0.66, "wim": 0.95, "gijs": 1.08, "oma": 1.52, "sproet": 1.12, "lange": 0.80, "krullie": 1.30, "slof": 0.92, "bolle": 0.70, "jij": 1.03}

var players := {}
var _dipped := 0             # which stroke of the paddle has been heard
var _oar := 0.0
var level := {}
var on := true
## What people shout, by the letters of the line. Made by sound/make_voices.py from the lines in the scripts.
var _calls := {}
var _mouth: Array[AudioStreamPlayer] = []
var _loud := [0.0, 0.0]
## Loops from outside, like the siren: name -> loudness.
var extra := {}
## The motor of whoever sails close by: how loud, and how high. It drops the moment they have passed you.
var _other: AudioStreamPlayer
var _far := INF
var _near := 0.0
var _tone := 1.0
var _whose: Object


## Of all these boats, the one you hear best. Each has a pos and a speed.
func beside(dt: float, me: Vector2, boats: Array) -> void:
	var best = null
	var least := 46.0
	for b in boats:
		var d: float = b.pos.distance_to(me)
		# Stay with the same one, unless another is clearly closer.
		if b == _whose: d -= 3.0
		if b.speed > 3.0 and d < least:
			least = d
			best = b
	var goal := 0.0
	if best != null:
		var d: float = best.pos.distance_to(me)
		var k := clampf(1.0 - d / 46.0, 0.0, 1.0)
		goal = 0.40 * k * k * clampf(0.4 + best.speed / 30.0, 0.4, 1.1)
		var closing := clampf((_far - d) / maxf(dt, 0.001), -24.0, 24.0) if best == _whose else 0.0
		_far = d
		_tone = lerpf(_tone, (0.74 + 0.36 * best.speed / 24.0) * (1.0 + closing * 0.0085), 1.0 - exp(-9.0 * dt))
	_whose = best
	_near = lerpf(_near, goal if on else 0.0, 1.0 - exp(-8.0 * dt))
	if _near < 0.004:
		if _other.playing: _other.stop()
		return
	_other.volume_db = linear_to_db(_near)
	_other.pitch_scale = clampf(_tone, 0.4, 1.8)
	if not _other.playing: _other.play()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in LOOPS + SHORT:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamWAV = load("res://sounds/%s.wav" % n)
		if n in LOOPS:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(round(s.get_length() * s.mix_rate))
			level[n] = 0.0
		else:
			p.max_polyphony = 3
		p.stream = s
		add_child(p)
		players[n] = p
	_other = AudioStreamPlayer.new()
	_other.stream = players.motor_console.stream
	add_child(_other)


## What stays of a line in the name of its file.
static func slug(text: String) -> String:
	var out := ""
	for c in text.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"): out += c
	return out


## Somebody shouts this, if there is a voice for it. Two at a time at most; the loudest stay.
## Reads a voice from disk before somebody has to shout it.
func learn(text: String) -> void:
	var s := slug(text)
	if _calls.has(s): return
	var f := "res://sounds/roep_%s.ogg" % s
	_calls[s] = load(f) if ResourceLoader.exists(f) else null


func call_out(text: String, volume: float) -> bool:
	if not on or volume < 0.06 or not preload("res://scripts/namen.gd").dry(text): return false
	var s := slug(text)
	learn(text)
	if _calls[s] == null: return false
	if _mouth.is_empty():
		for i in 2:
			var p := AudioStreamPlayer.new()
			add_child(p)
			_mouth.append(p)
	var i := 0 if not _mouth[0].playing or (_mouth[1].playing and _loud[0] <= _loud[1]) else 1
	if _mouth[i].playing and _loud[i] > volume: return false
	_loud[i] = volume
	_mouth[i].stream = _calls[s]
	_mouth[i].pitch_scale = randf_range(0.93, 1.09)
	_mouth[i].volume_db = linear_to_db(volume)
	_mouth[i].play()
	return true


func switch(new_on: bool) -> void:
	on = new_on
	if not on:
		hush()


## Silence at once, without waiting for a next frame.
func hush() -> void:
	for p in _mouth: p.stop()
	_near = 0.0
	if _other: _other.stop()
	for n in players:
		players[n].stop()
		if level.has(n):
			level[n] = 0.0


var _flap := 0.0


func one(n: String, pitch := 1.0, volume := 1.0) -> void:
	if not on or volume < 0.02:
		return
	var p: AudioStreamPlayer = players[n]
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(volume)
	p.play()


## One syllable of what somebody says. lift: up at the end of a question.
func mumble(who: String, letter: String, lift: float) -> void:
	if PITCH.has(who): one("brabbel_" + letter, PITCH[who] * lift * randf_range(0.95, 1.06), 0.34)


## driving: the game runs. waiting: counting down.
func update(dt: float, boat, kind: String, board: bool, driving: bool, waiting: bool, away: bool) -> void:
	var want := {"marsh": 0.0 if away else (0.30 if driving else 0.6)}
	var speed: float = boat.tow_speed if board else boat.speed
	var rev: float = speed / boat.type.cruise
	var pitch := 0.62
	if waiting and (boat.type.has("oars") or boat.type.has("sail")) and not board: pass
	elif waiting:
		want["motor_" + kind] = 0.22
	elif driving and boat.type.has("oars") and not board:
		# Nothing but the paddle.
		var n := int(boat.oar / TAU)
		if n != _dipped or boat.oar < _oar:
			if boat.speed > 1.0 and not boat.airborne: one("plop", randf_range(0.62, 0.78), 0.20 + 0.16 * boat.stroke)
			_dipped = n
		_oar = boat.oar
	elif driving and boat.type.has("sail") and not board:
		_flap -= dt
		if boat.luff > 0.3 and _flap <= 0.0:
			_flap = randf_range(0.13, 0.30)
			one("zeil", randf_range(0.80, 1.25), randf_range(0.35, 0.75) * boat.luff)
		# The wind in the sail and the water along the planks.
		var run := clampf(boat.speed / 26.0, 0.0, 1.2)
		want["wind"] = 0.10 + 0.22 * boat.open + (0.45 if boat.gust > 0.0 else 0.0)
		if not boat.airborne: want["water"] = 0.10 + 0.75 * run * run * (0.3 if boat.on_land else 1.0)
		if boat.in_reeds: want["reeds"] = 0.9 * minf(run * 1.5, 1.0)
	elif driving:
		# Out of the water the propeller has nothing to push against and the motor races.
		pitch = 0.62 + 0.42 * rev + (0.10 if boat.boost > 0.0 else 0.0) + (0.32 if boat.airborne and not board else 0.0)
		want["motor_" + kind] = (0.26 + 0.22 * minf(rev, 1.2)) * (0.55 if board else 1.0)
		want["wind"] = 0.75 * smoothstep(12.0, 34.0, speed) + (0.2 if boat.airborne else 0.0)
		if not boat.airborne:
			var run := clampf(boat.speed / 26.0, 0.0, 1.2)
			want["water"] = 0.75 * run * run * (0.3 if boat.on_land else 1.0)
			want["slide"] = 0.85 * smoothstep(0.12, 0.7, absf(boat.slip)) * minf(run * 1.3, 1.0)
			if boat.in_reeds:
				want["reeds"] = 0.9 * minf(run * 1.5, 1.0)
	# In the quiet spot the motor drops away and the reed gets louder.
	var still: float = extra.get("stil", 0.0)
	if still > 0.0 and driving and not away:
		if want.has("motor_" + kind): want["motor_" + kind] *= 1.0 - 0.85 * still
		want["marsh"] = lerpf(want.marsh, 0.95, still)
		want["reeds"] = maxf(want.get("reeds", 0.0), 0.22 * still)
	# After sunset the birds make room for the frogs.
	var late: float = extra.get("avond", 0.0)
	if late > 0.0:
		want["kikkers"] = want.marsh * 1.1 * late
		want["marsh"] *= 1.0 - 0.85 * late
	if extra.get("regen", 0.0) > 0.0 and not away:
		want["kikkers"] = 0.0
		want["regen"] = extra.regen
		want["marsh"] = 0.0
	if extra.has("vuur") and not away: want["vuur"] = extra.vuur
	if extra.has("braden") and not away: want["braden"] = extra.braden
	if driving and not away and extra.has("siren"):
		want["siren"] = extra.siren
	for n in LOOPS:
		var goal: float = want.get(n, 0.0) if on else 0.0
		level[n] = lerpf(level[n], goal, 1.0 - exp(-(16.0 if goal > level[n] else 9.0) * dt))
		var p: AudioStreamPlayer = players[n]
		if level[n] < 0.004:
			if p.playing:
				p.stop()
			continue
		p.volume_db = linear_to_db(level[n])
		if n.begins_with("motor") and n.ends_with(kind):
			p.pitch_scale = lerpf(p.pitch_scale, pitch, 1.0 - exp(-7.0 * dt)) if p.playing else pitch
		elif n == "water" or n == "slide" or n == "wind":
			p.pitch_scale = 0.8 + 0.35 * clampf(boat.speed / 30.0, 0.0, 1.0)
		if not p.playing:
			p.play()
