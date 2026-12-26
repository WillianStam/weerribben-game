extends RefCounted
## Where your time went in a race: into what you sailed, how long you were on the grass and in the reeds, how much flow you had.
## Afterwards you hear the one thing that would help you most.

## Reason of a crash -> seconds it costs, what it was (one, many), what to do about it.
const COST := {
	"Boomstam!": [2.6, "een boomstam", "%d boomstammen", "Spring erover: beide duimen tegelijk"],
	"Bonk!": [2.4, "een botsing", "%d botsingen", "Kijk ver vooruit en stuur vroeg een beetje"],
	"Boem!": [2.6, "een klap op de kant", "%d klappen op de kant", "Rem even voor een scherpe bocht"],
	"Boem, een boom!": [2.8, "een boom", "%d bomen", "Rem even voor een scherpe bocht"],
	"Plons!": [2.4, "een mislukte truc", "%d mislukte trucs", "Veeg meteen na de schans, niet later"],
	"Hoofd stoten!": [3.0, "een brug", "%d bruggen", "Niet springen vlak voor een brug"]}

var hits := {}
var grass := 0.0
var reeds := 0.0
var flow := 0.0
var time := 0.0


func begin() -> void:
	hits = {}
	grass = 0.0
	reeds = 0.0
	flow = 0.0
	time = 0.0


func hit(reason: String) -> void: hits[reason] = hits.get(reason, 0) + 1


func step(dt: float, boat) -> void:
	time += dt
	flow += boat.flow * dt
	if boat.on_land and not boat.airborne: grass += dt
	elif boat.in_reeds and not boat.airborne: reeds += dt


## What it cost and what to do, or empty when it was simply good.
func tip() -> String:
	var worst := 0.0
	var line := ""
	for r in hits:
		if not COST.has(r): continue
		var c: Array = COST[r]
		if hits[r] * c[0] <= worst: continue
		worst = hits[r] * c[0]
		line = "Kostte tijd: %s. %s" % [c[1] if hits[r] == 1 else c[2] % hits[r], c[3]]
	if grass * 0.7 > maxf(worst, 1.0):
		worst = grass * 0.7
		line = "Kostte tijd: %d s op het gras. Stuur eerder in, dan hoef je minder ver" % ceili(grass)
	if reeds * 0.5 > maxf(worst, 1.0):
		worst = reeds * 0.5
		line = "Kostte tijd: %d s door het riet. Blijf in het open water" % ceili(reeds)
	if worst < 2.0 and time > 5.0 and flow / time < 0.55: line = "Netjes gevaren! Nog sneller: korte duwtjes in plaats van lange bochten, dan bouw je flow op"
	return line


## How much is missing for the next star.
static func next(time_: float, stars: int, goal: float) -> String:
	return "Nog %s s tot %s sterren" % [("%.1f" % maxf(0.1, time_ - goal)).replace(".", ","), ["", "twee", "drie"][stars]] if stars in [1, 2] else ""
