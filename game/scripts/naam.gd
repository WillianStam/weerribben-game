extends RefCounted
## The name on the stern of your boat. You look at it all day, and the engine hangs between the two words.

const Look = preload("res://scripts/look.gd")
## Two short words each: one on either side of the engine. Eight letters at most.
const NAMES := ["Geen Haast", "Zeven Zomers", "Dikke Dirk", "Natte Nel", "Blauwe Bak", "Lekke Lies", "Volle Bak", "Droge Keel", "Halve Zool",
	"Tante Truus", "Schele Snoek", "Zatte Zwaan", "Blijf Drijven", "Laatste Rondje", "Halve Haan", "Ouwe Taaie", "Plan Bier", "Niet Zinken", "Rietje Raak", "Woeste Wieke"]
## Where the flat of the stern is: how far back, how high, from where to where to the side, and how tall a letter may be.
const SPOTS := {
	"boat": [2.0, 0.42, 0.14, 0.76, 0.24], "fluister": [2.45, 0.42, 0.13, 0.64, 0.24], "punter": [2.9, 0.42, 0.12, 0.47, 0.20],
	"kanadees": [-0.075, 0.25, 0.01, 0.20, 0.11],      # on the canvas pack: a canoe has no stern
	"jol": [2.5, 0.40, 0.16, 0.72, 0.22],
	"zwaan": [1.9, 0.36, 0.11, 0.66, 0.22], "visser": [2.7, 0.38, 0.14, 0.75, 0.26], "console": [2.5, 0.48, 0.17, 0.97, 0.32],
	"sloep": [3.0, 0.50, 0.05, 0.92, 0.34], "rubber": [2.0, 0.44, 0.13, 0.55, 0.18], "ton": [2.15, 0.35, 0.33, 0.98, 0.13], "koffer": [2.15, 0.35, 0.33, 0.98, 0.13],
	"ski": [1.5, 0.26, 0.10, 0.42, 0.13], "moeras": [2.36, 0.27, 0.05, 0.94, 0.26],
	"speed": [2.95, 0.38, 0.17, 1.0, 0.26],
}
## Where the stern itself is light, whatever colour the boat has.
const PALE := ["ski", "rubber", "kanadees"]
## What people on the bank and in other boats make of it.
const CALLS := ["Daar heb je die %s weer!", "Hé, %s! Rustig!", "%s? Typisch.", "Kijk, de %s!"]


## What somebody typed, as a painter can put it on a boat.
static func clean(text: String) -> String:
	var out := ""
	for ch in text.strip_edges():
		if ch.to_upper() != ch.to_lower() or ch in "0123456789 '&!?.-": out += ch
	while "  " in out: out = out.replace("  ", " ")
	return " ".join(halves(out, false)).strip_edges() if out.strip_edges() != "" else ""


## Left and right of the engine, in capitals. More words are shared out evenly; a single word gets its home port beside it.
static func halves(name: String, port := true) -> Array:
	var words := name.to_upper().split(" ", false) if port else name.split(" ", false)
	if words.size() < 2: return [words[0].left(10) if words else "", "BELT" if port else ""]
	var best := []
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		if best.is_empty() or maxi(a.length(), b.length()) < maxi(best[0].length(), best[1].length()): best = [a, b]
	return [best[0].left(10).strip_edges(), best[1].left(10).strip_edges()]


static func put(m: Node3D, kind: String, name: String, c := Color.BLACK) -> void:
	for n in m.find_children("naam*", "Label3D", true, false):
		n.get_parent().remove_child(n)
		n.queue_free()
	if name == "" or not SPOTS.has(kind): return
	var at: Array = SPOTS[kind]
	var words := halves(name)
	var font := Look.big()
	# Both words equally tall, and the longest one fits.
	var wide := 0.0
	for w in words: wide = maxf(wide, font.get_string_size(TranslationServer.translate(w), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	var pixel: float = minf((at[3] - at[2]) / wide, at[4] / 48.0)
	for i in 2:
		var l := Label3D.new()
		l.name = "naam%d" % i
		l.text = words[i]
		l.font = font
		l.font_size = 64
		l.outline_size = 0
		l.pixel_size = pixel
		l.modulate = Color(0.10, 0.12, 0.13) if kind in PALE or c.get_luminance() > 0.62 else Color(0.98, 0.93, 0.80)
		l.shaded = true
		l.double_sided = false
		l.position = Vector3((at[2] + at[3]) * (0.5 if i else -0.5), at[1], at[0] + 0.012)
		m.add_child(l)
