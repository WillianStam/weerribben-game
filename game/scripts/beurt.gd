extends RefCounted
## Taking turns on one phone: everybody gets a minute behind the boat, or a minute of throwing the others off the banana, as
## one of the friends, and the phone goes round.
## Whoever has the least fetches the chips. Nothing of it counts for your own record.

const Look = preload("res://scripts/look.gd")
const Mate = preload("res://scripts/mate.gd")
const TIME := 60.0
const WORDS := ["", "Alleen", "Met zijn tweeën", "Met zijn drieën", "Met zijn vieren"]
const LAST := ["%s haalt de patat.", "%s doet morgen de afwas.", "%s mag de band oppompen.", "%s leegt de hoosemmer."]

var main: Node
var on := false
## Who is in it, by their number in mate.gd, and what they had. -1: not been yet.
var who: Array = []
var had: Array = []
var now := 0
var banana := false


func begin(new_main: Node, many: int, with_banana := false) -> void:
	main = new_main
	banana = with_banana
	var five := range(Mate.FRIENDS.size())
	five.shuffle()
	who = five.slice(0, many)
	_round()


func _round() -> void:
	on = true
	now = 0
	had = who.map(func(_q): return -1)
	_pass_on()


func stop() -> void: on = false


func name_(i: int) -> String: return Mate.FRIENDS[who[i]].name


## Everybody who has been, the best first: [who, points].
func order() -> Array:
	var out := range(who.size()).filter(func(i): return had[i] >= 0)
	out.sort_custom(func(a, b): return had[a] > had[b])
	return out


## What there is to beat, below the clock.
func line() -> String:
	var best := order()
	return "" if best.is_empty() else "%s: %d" % [name_(best[0]), had[best[0]]]


## Between two runs: the phone goes to the next one.
func _pass_on() -> void:
	main.hud.menu_open(true)
	var best := order()
	var rows := ["Geef de telefoon aan speler %d. %s" % [now + 1, "Een minuut lang de anderen van de banaan gooien." if banana else "Een minuut, zo veel mogelijk punten."]]
	if not best.is_empty(): rows.append("%s staat voor met %d." % [name_(best[0]), had[best[0]]])
	main.hud.menus.result({"title": "%s is aan de beurt" % name_(now), "rows": rows, "buttons": [["Klaar voor de start", true, go], ["Stoppen", false, main._main_menu]]})


func go() -> void:
	if banana:
		main.play_banana()
		Mate.dress(main.crew.who, who[now], true)
		return
	main.play(true)
	Mate.dress(main.crew.who, who[now])
	# The one beside you is somebody who does not play. In a village there is no room for two.
	if main.tow_where == "belt": main.beside.begin(range(Mate.FRIENDS.size()).filter(func(q): return q not in who)[0])


func came(points: int) -> void:
	had[now] = points
	now += 1
	if now < who.size():
		_pass_on()
		return
	var best := order()
	var last: int = best[-1]
	var draw: bool = had[best[0]] == had[best[1]]
	var rows := range(best.size()).map(func(i): return "%d.  %s   %d" % [i + 1, name_(best[i]), had[best[i]]])
	rows.append(LAST[randi() % LAST.size()] % name_(last))
	main.prizes.add("beurt")
	main.prizes.save()
	main.hud.menu_open(true)
	main.hud.menus.result({"title": "Gelijkspel!" if draw else "%s wint!" % name_(best[0]), "rows": rows, "buttons": [["Revanche", true, _round], ["Klaar", false, main._main_menu]]})
