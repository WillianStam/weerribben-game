extends RefCounted
## Tricks in the air, the same for the boat and for the planks behind it.
## Eight ways to swipe. Swipe the same way again while you turn: a double, and then a triple. Swipe another way: that one
## comes right after it, and together they are a combo. The same trick over and over brings in less and less.

signal event(kind: String, points: int)
signal landed(power: float)
signal crashed(reason: String)

const TIMES := ["", "", "Dubbele ", "Driedubbele "]
const WORTH := [0.0, 1.0, 2.6, 4.8]
const WORN := [1.0, 0.7, 0.5, 0.3]      # the same trick so many times among the last ones
const NEXT_TURN := 0.72                 # the second turn goes quicker than the first
const JUST := 0.30                      # done this shortly before the water: a clean landing

var airborne := false
## True after leaving a ramp, wave or bridge; false for a plain hop on flat water.
var launched := false
var trick := ""
## Turns made so far, of how many.
var trick_t := 0.0
var turns := 1
## What comes after this one.
var next := ""
var tricks_in_air := 0
## This jump: [name, points] of what is done.
var moves: Array = []
var _last: Array = []
var _done_for := 0.0


## way -> [name, axis, points, time compared with a plain one]
func trick_book() -> Dictionary: return {}
func trick_time() -> float: return 0.62
## Seconds until the water.
func _air_left() -> float: return 9.0


func no_tricks() -> void:
	trick = ""
	next = ""
	turns = 1
	trick_t = 0.0
	tricks_in_air = 0
	moves = []


func do_trick(which: String) -> bool:
	if not airborne or not launched or not trick_book().has(which): return false
	if trick == "":
		_start(which)
		return true
	if which == trick:
		if turns >= 3 or next != "": return false
		turns += 1
		return true
	if next != "": return false
	next = which
	return true


func _start(which: String) -> void:
	trick = which
	next = ""
	turns = 1
	trick_t = 0.0


func _turn_on(dt: float) -> void:
	_done_for += dt
	if trick == "": return
	var long: float = trick_time() * trick_book()[trick][3] * (1.0 if trick_t < 1.0 else NEXT_TURN)
	trick_t += dt / long
	if trick_t >= turns: _finish_trick(1.0)


func _finish_trick(part: float) -> void:
	var q: Array = trick_book()[trick]
	var name_: String = TIMES[turns] + (q[0] if turns == 1 else str(q[0]).to_lower())
	var points := int(q[2] * WORTH[turns] * WORN[mini(_last.count(name_), 3)] * part / 10.0) * 10
	_last.append(name_)
	if _last.size() > 5: _last.pop_front()
	tricks_in_air += turns
	moves.append([name_, points])
	_done_for = 0.0
	trick = ""
	trick_t = 0.0
	turns = 1
	event.emit(name_, points)
	# What does not fit any more, does not start: a late second swipe is no reason to fall.
	if next != "" and part >= 1.0 and _air_left() > 0.75 * trick_time() * trick_book()[next][3]: _start(next)
	next = ""


## On the water again. needed: how much of a turn has to be there. True: you stay upright.
func _touch_down(needed: float) -> bool:
	var clean := trick == "" and _done_for < JUST
	if trick != "":
		if trick_t < turns - 1.0 + needed: return false
		next = ""
		_finish_trick(0.6)
	var sum := 0
	var names := {}
	for m in moves:
		sum += m[1]
		names[m[0]] = true
	if names.size() > 1: event.emit("Combo: " + " + ".join(names.keys()), int(sum * 0.5 * (names.size() - 1) / 10.0) * 10)
	if clean and not moves.is_empty(): event.emit("Strak geland", maxi(50, int(sum * 0.25 / 10.0) * 10))
	moves = []
	return true


## Is this something from the book, however many turns?
func is_trick(kind: String) -> bool:
	return trick_book().values().any(func(q): return kind.to_lower().ends_with(str(q[0]).to_lower())) and not kind.begins_with("Combo")
