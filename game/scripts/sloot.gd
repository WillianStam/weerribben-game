extends "res://scripts/naast.gd"
## SLOOT: you and one friend behind the same boat. In turns somebody shows a trick and the other has to do it too. Does it
## not work, then you get a letter. Whoever has the whole word is the ditch. No trick comes by twice.

const Book = preload("res://scripts/boek.gd")
const WORD := "SLOOT"
## Who you play, the easiest first, and how often something works out for them.
const LADDER := [4, 1, 3, 0, 2, 5]
const SKILL := {4: 0.46, 1: 0.56, 3: 0.62, 0: 0.72, 2: 0.82, 5: 0.60}
const TIME := 15.0
const ABOUT := "Jij tegen %s. Om de beurt doet iemand een truc voor. Lukt het nadoen niet, dan krijg je een letter. Wie SLOOT is, verliest."
const RULES := "Om de beurt doet iemand een truc voor. Nadoen lukt niet? Een letter erbij. Elke truc mag maar één keer."
const WON := {"Slof": "Ik lag toch al lekker in het water.", "Lange": "Knap hoor! Ik kwam er gewoon niet op.", "Bolle": "Het touw was te dun voor mij.", "Sproet": "Nog een keer! Nog een keer!", "Krullie": "De boot voer scheef.", "Wouter": "Dat ga ik nameten."}
const LOST := {"Slof": "Heb ik gewonnen? Ik lette niet op.", "Lange": "Sorry. Echt sorry.", "Bolle": "Eén rondje is ook een truc.", "Sproet": "SLOOT! SLOOT! SLOOT!", "Krullie": "Ik geef ook les, hoor.", "Wouter": "Ik zal er geen bekeuring voor schrijven."}

## Letters: yours and theirs.
var mine := 0
var theirs := 0
var rounds := 0
## Who shows something this time.
var lead := "vriend"
## What has to be done, as it is called with the doubles and all.
var want := ""
var used := {}
var _kinds: Array = []
var _flew := false
var _look := 0.0
var _hurt := 0.0
var _sunk := 0.0
var _told := ""


static func beaten() -> Array: return Book.open().get_value("race", "sloot", [])


## The next one on the ladder you have not beaten yet; after that, whoever feels like it.
static func rival() -> int:
	for i in LADDER: if not i in beaten(): return i
	return LADDER[Time.get_ticks_msec() / 1000 % LADDER.size()]


func begin(friend := -1) -> void:
	super(friend if friend >= 0 else rival())
	mine = 0
	theirs = 0
	rounds = 0
	lead = "vriend"
	want = ""
	used = {}
	_kinds = []
	_flew = false
	_look = 0.0
	_hurt = 0.0
	_sunk = 0.0
	_told = "Jij en %s" % name_()
	_rest = 4.0


func _under() -> float: return maxf(super(), _sunk)


func trick() -> String: return want


func _worth(kind: String) -> float:
	var q: Array = Rider.BOARDS[main.plank].tricks.values().filter(func(v): return kind.to_lower().ends_with(str(v[0]).to_lower()))
	return float(q[0][2]) if q else 0.0


static func _turns(kind: String) -> int: return 3 if kind.begins_with("Driedubbele") else 2 if kind.begins_with("Dubbele") else 1


func _turn(dt: float) -> void:
	var b = main.boat
	_sunk = move_toward(_sunk, 0.0, dt / 1.6) if not _air else 0.0
	_hurt = maxf(0.0, _hurt - dt)
	# A moment after you come down: what was called out in the last frame counts too.
	if b.airborne: _flew = true
	elif _flew:
		_flew = false
		_look = 0.06
	var fell: bool = b.immune > 1.2 and _hurt <= 0.0
	if fell:
		_hurt = 1.7
		_kinds = []
		_look = 0.0
	var done_: Array = []
	if _look > 0.0:
		_look -= dt
		if _look <= 0.0:
			done_ = _kinds
			_kinds = []
	match state:
		"wacht":
			_rest -= dt
			if _rest > 0.0 or _air or b.airborne or b.immune > 0.0 or b.tow_speed < 9.0: return
			if lead == "vriend": _show_one()
			else:
				state = "doe"
				left = TIME
				_told = "Doe iets voor!"
				main.sound.one("beep", 1.3, 0.5)
		"doe":
			left -= dt
			if fell and _late(): _letter(true)
			elif fell: _next("Dat telt niet", "Zelf vallen kost geen letter")
			elif done_: _shown(done_)
			elif left <= 0.0 and not b.airborne:
				if _late(): _letter(true)
				else: _next("Te laat", "%s mag weer" % name_())
		"jij":
			left -= dt
			if done_.any(func(k): return k.to_lower().ends_with(want.to_lower())):
				_good = 2.0
				main.prizes.add("nadoen")
				main.life.shout.call_out("Jaaaa!", Vector3(_pos.x, y + 2.2, _pos.y))
				_next("Nagedaan!", DID[_rng.randi() % DID.size()])
			elif fell or left <= 0.0 and not b.airborne: _letter(true)
		"hun":
			_rest -= dt
			if _rest <= 0.0 and not _air: _try(want, _rng.randf() > _chance(want))


## After so many turns every splash costs a letter, also your own when you show something. Otherwise it could go on till dark.
const LATE := 14
func _late() -> bool: return rounds >= LATE


## How likely it is that they can do this. Everybody gets tired: the longer it takes, the less.
func _chance(kind: String) -> float:
	return clampf((0.90 if who == 5 and main.game != "story" else SKILL[who]) - 0.07 * main.story.mild() + 0.16 - 0.03 * rounds - 0.24 * (_turns(kind) - 1) - 0.10 * clampf((_worth(kind) - 250.0) / 200.0, 0.0, 1.5), 0.08, 0.95)


## Their turn to show something: simple in the beginning, and when it gets close, twice round.
func _show_one() -> void:
	var book: Dictionary = Rider.BOARDS[main.plank].tricks
	var plain: Array = book.keys().slice(0, 4 if rounds < 4 else 8)
	var all: Array = plain.map(func(k): return book[k][0])
	if rounds > 5 or mine + theirs > 5: all += ["left", "right"].map(func(k): return "Dubbele " + str(book[k][0]).to_lower())
	var free := all.filter(func(k): return not used.has(k))
	if free.is_empty():
		used = {}
		free = all
	want = free[_rng.randi() % free.size()]
	state = "toon"
	_told = "Kijk, %s!" % name_()
	_try(want, _rng.randf() > _chance(want) + 0.12)


## They jump, and it goes well or it does not.
func _try(kind: String, fails: bool) -> void:
	var book: Dictionary = Rider.BOARDS[main.plank].tricks
	for k in book: if kind.to_lower().ends_with(str(book[k][0]).to_lower()): key = k
	_times = _turns(kind)
	_fails = fails
	_show = true
	if state == "hun": _told = "%s doet het na..." % name_()
	_hop(7.6 + 1.7 * (_times - 1))
	main.sound.one("whoosh", 1.15, 0.6)


## They are down again.
func _your_turn() -> void:
	if _fails:
		_sunk = 1.0
		main._drip(Vector3(_pos.x, 0.1, _pos.y), 1.0)
		main.sound.one("splash", 1.1, 0.7)
		main.life.shout.call_out(["Blub!", "Ai!", "Koud!", "Hé!"][_rng.randi() % 4], Vector3(_pos.x, 2.0, _pos.y))
	if state == "toon":
		if _fails and _late():
			_letter(false)
			return
		if _fails:
			_next("Mis!", "%s gaat zelf onderuit" % name_())
			return
		used[want] = true
		state = "jij"
		left = TIME + 4.0 * (_times - 1)
		_told = "Nu jij! Spring en veeg"
		_kinds = []
		main.hud._message = 0.0
		main.sound.one("beep", 1.3, 0.5)
	elif _fails: _letter(false)
	else:
		_good = 2.0
		_next("%s kan het ook" % name_(), "Verzin iets moeilijkers")


## You showed something: the best of what was in that jump, as long as it is new.
func _shown(kinds: Array) -> void:
	var fresh := kinds.filter(func(k): return not used.has(k))
	if fresh.is_empty():
		_told = "Die is al geweest!"
		return
	fresh.sort_custom(func(a, c): return _worth(a) * _turns(a) > _worth(c) * _turns(c))
	want = fresh[0]
	used[want] = true
	state = "hun"
	_rest = 0.9
	_told = want + "!"
	left = 0.0


func _letter(you: bool) -> void:
	if you: mine += 1
	else: theirs += 1
	var n := mine if you else theirs
	main.sound.one("point" if not you else "thud", 0.8, 0.8)
	if n >= WORD.length():
		_over(not you)
		return
	_next(("Jij hebt " if you else name_() + " heeft ") + WORD.left(n), MISS[_rng.randi() % MISS.size()] if you else "Goed voorgedaan!")


func _next(title: String, line: String) -> void:
	main.hud.say(title, line)
	main.hud._message = 2.2
	if rounds + 1 == LATE:
		used = {}
		get_tree().create_timer(1.6, false).timeout.connect(func(): if on and state != "klaar": main.hud.say("Beslissing!", "Nu kost elke plons een letter"))
	state = "wacht"
	_rest = 1.9
	rounds += 1
	want = ""
	left = 0.0
	lead = "jij" if lead == "vriend" else "vriend"
	_told = "Jij doet voor" if lead == "jij" else "%s doet voor" % name_()


func _over(won: bool) -> void:
	state = "klaar"
	var n := name_()
	var all := beaten()
	var fresh := won and not who in all and who in LADDER
	if won:
		main.prizes.add("sloot")
		if fresh:
			all = all + [who]
			Book.open().set_value("race", "sloot", all)
			Book.keep()
			if who != 5: main.prizes.add("sloot_alle")
			else: main.prizes.add("sloot_wouter")
		main.prizes.save()
	if main.game == "story":
		main.story.spelled(won, WORD.length() - mine)
		return
	var rows := ["Jij: %s   %s: %s" % [WORD.left(mine) if mine else "geen letter", n, WORD.left(theirs) if theirs else "geen letter"], "%s: \"%s\"" % [n, (WON if won else LOST)[n]]]
	if fresh and all.size() < LADDER.size(): rows.append("De volgende is %s." % "Wouter. Die was ooit kampioen" if rival() == 5 else Mate.FRIENDS[rival()].name)
	elif fresh: rows.append("Nu heb je ze alle zes gehad. Zelfs de politie.")
	main.over_sloot({"title": "%s is de sloot!" % n if won else "Jij bent de sloot!", "stars": 3 - mini(2, mine / 2) if won else 0, "rows": rows,
		"buttons": [["Volgende" if fresh and all.size() < LADDER.size() else "Nog een keer" if won else "Revanche", true, main.play.bind(true)], ["Menu", false, main._main_menu]]})


## You did something. Whether it counts, the water decides.
func saw(kind: String) -> void:
	if on and state in ["jij", "doe"]: _kinds.append(kind)


func update(dt: float) -> void:
	super(dt)
	if not on: return
	_card.visible = main.started and state not in ["", "klaar"]
	if not _card.visible: return
	var all: Vector2 = main.hud.play_ui.size
	_card.size = Vector2(380, 132)
	_card.position = Vector2((all.x - 380.0) * 0.5, 304.0 if main.hud.tall else 20.0)
	_card.queue_redraw()


## Above, the letters of you both; below, what has to happen now.
func _paint() -> void:
	var c := _card
	var f := Look.big()
	c.draw_style_box(Look.plate(Look.PAPER, 18, 0, 5, Look.WOOD), Rect2(Vector2.ZERO, c.size))
	for i in 2:
		var x := 18.0 + 184.0 * i
		c.draw_string(Look.body(), Vector2(x, 26), tr("Jij" if i == 0 else name_()), HORIZONTAL_ALIGNMENT_LEFT, 80, 17, Look.INK)
		for k in WORD.length():
			var has := k < (mine if i == 0 else theirs)
			var r := Rect2(x + k * 32.0, 32, 28, 30)
			c.draw_rect(r, Look.ORANGE if has else Color(Look.INK, 0.10))
			c.draw_string(f, r.position + Vector2(0, 24), tr(WORD[k]), HORIZONTAL_ALIGNMENT_CENTER, 28, 22, Look.CREAM if has else Color(Look.INK, 0.28))
	var act: bool = state == "jij"
	if act: main.hud.menus._arrow(c, key, Vector2(38, 96), 17.0, Look.ORANGE, 8.0)
	var x_ := 70.0 if act else 18.0
	var text := want if act else _told
	var size := 25
	while f.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 362.0 - x_: size -= 1
	if act: c.draw_string(Look.body(), Vector2(x_, 84), tr(_told if _times < 2 else "Nu jij! Veeg twee keer"), HORIZONTAL_ALIGNMENT_LEFT, 300, 16, Look.INK)
	c.draw_string(f, Vector2(x_, 108 if act else 98), tr(text), HORIZONTAL_ALIGNMENT_LEFT, 362 - x_, size, Look.WOOD)
	if state in ["jij", "doe"]:
		c.draw_rect(Rect2(18, 117, 344, 6), Color(Look.INK, 0.15))
		c.draw_rect(Rect2(18, 117, 344 * clampf(left / TIME, 0.0, 1.0), 6), Look.TEAL if left > 4.0 else Look.ORANGE)
