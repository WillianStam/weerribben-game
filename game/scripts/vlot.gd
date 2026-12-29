extends Node3D
## Your own raft. It starts as four drums and some old planks, and every job of the summer adds a piece that you can see.
## Your friends sit on it, and after a job you get to watch the new piece arrive.

const Hond = preload("res://scripts/hond.gd")
const Dress = preload("res://scripts/dress.gd")
const Map = preload("res://scripts/map.gd")
const Person = preload("res://scripts/person.gd")
const World = preload("res://scripts/world.gd")
const Mate = preload("res://scripts/mate.gd")
const Look = preload("res://scripts/look.gd")
const Book = preload("res://scripts/boek.gd")
const Zitten = preload("res://scripts/zitten.gd")
const DECK := 0.45
const PLAYER := Vector3(-1.02, 1.05, 0.30)
const FAR := 260.0
const NEAR := 95.0
## The paint of the raft: its own colours, the lamp on your bow, and in winter snow on whatever is not under the roof.
const COAT := "
shader_type spatial;
" + preload("res://scripts/vaarlicht.gd").BEAM + "
global uniform float snow;
varying vec3 at;
varying float up;
varying float shone;
varying vec3 way;
" + World.GRAIN + "
void vertex() {
	at = VERTEX;
	way = NORMAL;
	up = NORMAL.y;
	shone = beam_on((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float dull;
	vec3 c = grain_of(COLOR.rgb, at, way, dull);
	ROUGHNESS = mix(0.6, 1.0, dull);
	if (snow > 0.0) {
		float under = step(abs(at.x), 2.2) * step(-3.3, at.z) * step(at.z, 0.25) * step(at.y, 2.3);
		float patchy = texture(noise, at.xz * 0.13).r * 0.55 + texture(noise, at.xz * vec2(0.45, 1.3) + 0.3).r * 0.45;
		float fine = texture(noise, at.xz * vec2(1.7, 3.4)).r;
		// On the deck they have walked it thin; higher up it lies thick.
		float lies = smoothstep(0.55, 0.85, up) * (1.0 - under) * snow * mix(0.22 + 0.62 * smoothstep(0.34, 0.66, patchy * 0.75 + fine * 0.25), 1.0, smoothstep(0.55, 0.9, at.y));
		c = mix(c, vec3(0.60, 0.65, 0.74) * (0.80 + 0.40 * fine), lies);
		ROUGHNESS = mix(0.6, 0.95, lies);
	}
	ALBEDO = c;
	EMISSION = c * LAMP * shone * 0.9;
}
"
static var _coat: ShaderMaterial

## In the order of the jobs of the summer: the part of the model, and what they call it.
const PIECES := [
	["koffer", "Een koffer als tafel"], ["kratten", "Twee kratten om op te zitten"], ["vaten", "Zes vaten en een springplank"], ["naam", "Een vlag, met de koffer erop"],
	["banden", "Banden rondom"], ["theeblad", "Een haspel met het theeblad van oma"], ["bank", "De oude bank van Truus"], ["vuurkorf", "Een vuurkorf"],
	["vloer", "Een echte vloer"], ["bord", "Een plank met een zes erop"], ["licht", "Een zwaailicht"], ["motor", "Een motor achterop"],
	["hangmat", "Een hangmat"], ["was", "Een eigen waslijn"], ["dak", "Een rieten dak"], ["otter", "Een voordeur voor de otters"],
	["bel", "Een klok uit het water"], ["piano", "Een piano"], ["tol", "Een slagboom"], ["", ""],
	["lampjes", "Lampjes rondom"], ["beker", "De Gouden Fuik, op het dak"], ["stoel", "De stoel van oma"], ["tafel", "Een gedekte tafel"],
	["zwemtrap", "Een zwemtrap"], ["stenen", "Een emmer platte stenen"], ["vlieger", "De vlieger van Slof"], ["koffers", "Vijf natte koffers"],
	["deurmat", "Een deurmat"], ["postbus", "Een brievenbus"], ["oudeplank", "De plank van Geert"], ["voordeur", "Een voordeur, zonder huis"],
	["bijvlot", "Een tweede vlotje"], ["haringen", "Acht haringen aan de lijn"], ["piepers", "Drie zakken piepers"], ["tent", "De tent van Geert"],
	["podium", "Een podium, zonder band"], ["affiche", "Een affiche"], ["boxen", "Twee geluidsboxen uit een koelkast"], ["doek", "Een doek, met een ster"],
	["langetafel", "Een lange tafel"], ["taart", "Een taart van vijf lagen"], ["stokken", "Twee stokken en een scorebord"], ["bbq", "Een halve ton om op te bakken"],
	["bieten", "Drie bieten met een gezicht"], ["snoep", "Een emmer mandarijnen"], ["lampions", "Elf lampionnen"], ["maan", "Een maan van papier"],
	["pegels", "IJspegels aan het dak"], ["schaatsen", "Zes paar schaatsen aan de lijn"], ["schots", "Een schots met een sneeuwpop"], ["teller", "Een bord dat aftelt"],
	["eendhuis", "Een huisje voor de eend"], ["paastak", "Een tak met eieren"], ["tulpen", "Een bad vol tulpen"], ["bankje", "Een bankje waar nog plek is"],
	["springstok", "Een springstok, volgens voorschrift"], ["kalender", "De kalender van Truus"], ["ligstoel", "Een ligstoel met een parasol"], ["letterlijn", "Vijf letters aan een lijn"],
	["windwijzer", "Een windwijzer van een koekenpan"], ["buutpaal", "Een paal om buut te roepen"], ["zeilmat", "Een hangmat van een oud zeil"], ["motorbak", "Een motor met zes bloemen"],
	["hok", "Een hok van een halve boot"], ["flessenrek", "Een rek vol statiegeld"], ["riem", "Een riem, zonder hond"], ["portret", "Een portret van Frederik Willem"],
	["hooibank", "Een bank van hooi"], ["hek", "Een hek dat altijd dicht is"], ["melkbus", "Een melkbus met een kraantje"], ["schaap", "Een schaap dat niet mee wil"],
	["mandstoel", "Een reservemand, met kussen"], ["kijker", "Een verrekijker op een paal"], ["flat", "Een spreeuwenflat met acht deurtjes"], ["windzak", "Een windzak van ballondoek"],
	["zwemband", "De stoel van Bolle"], ["koelboxen", "Drie koelboxen. Onderin zit de soep"], ["ballonton", "Een ton vol waterballonnen"], ["palm", "Een palm die een beetje lekt"]]
## The storm takes the raft apart; until everybody brings back what they found, this is what is left.
const STORM := 19
## Pieces that would land out of sight: first the camera goes there. What it looks at, and from where.
const CLOSE := {24: [Vector3(3.7, 0.8, -0.2), Vector3(8.6, 2.0, -4.6)], 25: [Vector3(3.2, 0.8, -1.6), Vector3(6.6, 2.1, -5.4)], 26: [Vector3(-1.8, 4.4, 0.6), Vector3(-9.0, 2.0, 17.0)], 27: [Vector3(2.7, 0.9, -2.2), Vector3(5.6, 2.3, -7.0)], 28: [Vector3(2.9, 0.6, -0.15), Vector3(7.0, 2.3, 1.6)], 29: [Vector3(3.4, 1.3, 0.72), Vector3(7.4, 2.0, 3.0)], 30: [Vector3(-3.5, 1.6, -0.5), Vector3(-8.6, 2.2, -3.6)], 31: [Vector3(3.4, 1.5, -0.1), Vector3(8.6, 2.2, -1.7)], 32: [Vector3(-6.3, 0.6, 0.0), Vector3(-9.5, 3.6, 9.0)], 33: [Vector3(-6.3, 1.4, 1.2), Vector3(-7.4, 2.4, 7.2)], 34: [Vector3(-5.6, 0.8, 0.6), Vector3(-6.6, 2.4, 6.6)], 35: [Vector3(-6.2, 1.2, 0.0), Vector3(-9.0, 3.2, 8.6)],
	36: [Vector3(6.4, 1.0, 0.0), Vector3(3.6, 3.2, 9.6)], 37: [Vector3(7.6, 1.3, 1.4), Vector3(6.2, 2.0, 6.0)], 38: [Vector3(6.5, 1.4, -0.6), Vector3(5.2, 2.2, 6.4)], 39: [Vector3(6.4, 1.6, 0.0), Vector3(3.8, 2.8, 9.4)],
	40: [Vector3(6.9, 0.9, 3.0), Vector3(3.6, 3.2, 10.4)], 41: [Vector3(6.8, 1.5, 3.25), Vector3(5.6, 2.3, 7.0)], 42: [Vector3(9.2, 1.6, 3.2), Vector3(5.9, 2.4, 8.2)], 43: [Vector3(8.6, 1.0, 2.7), Vector3(7.9, 2.4, 6.2)],
	44: [Vector3(5.4, 0.7, 1.5), Vector3(4.2, 1.7, 5.0)], 45: [Vector3(5.5, 1.4, 3.25), Vector3(4.4, 2.2, 6.4)], 46: [Vector3(7.0, 2.4, 4.3), Vector3(5.2, 2.6, 11.0)], 47: [Vector3(4.9, 3.6, -1.55), Vector3(3.4, 3.0, 5.0)],
	48: [Vector3(0.0, 2.2, 0.2), Vector3(-1.6, 1.8, 6.4)], 49: [Vector3(6.5, 2.1, 1.6), Vector3(5.4, 2.0, 6.6)], 50: [Vector3(11.3, 0.9, 1.2), Vector3(9.4, 2.1, 7.4)], 51: [Vector3(6.6, 3.6, -1.5), Vector3(5.8, 3.0, 6.0)],
	52: [Vector3(-5.3, 0.7, 3.4), Vector3(-6.6, 2.0, 8.6)], 53: [Vector3(7.95, 1.9, 3.25), Vector3(6.9, 2.4, 6.6)], 54: [Vector3(-7.7, 0.8, 3.1), Vector3(-6.4, 2.2, 7.6)], 55: [Vector3(11.3, 0.9, 4.0), Vector3(8.6, 2.2, 9.0)],
	56: [Vector3(12.2, 1.9, 4.4), Vector3(9.8, 2.2, 11.4)], 57: [Vector3(10.6, 1.4, 4.4), Vector3(9.6, 2.0, 8.6)], 58: [Vector3(14.1, 1.2, 3.9), Vector3(12.2, 2.4, 9.4)], 59: [Vector3(11.5, 2.1, 4.4), Vector3(11.0, 2.2, 10.2)],
	60: [Vector3(16.7, 2.4, 3.6), Vector3(15.0, 2.6, 11.0)], 61: [Vector3(19.1, 1.5, 3.4), Vector3(17.6, 2.2, 8.4)], 62: [Vector3(17.7, 1.0, 3.5), Vector3(16.6, 2.4, 8.2)], 63: [Vector3(17.9, 0.9, 4.2), Vector3(17.0, 1.9, 8.6)],
	64: [Vector3(21.3, 1.1, 3.9), Vector3(20.0, 2.2, 8.8)], 65: [Vector3(20.6, 1.0, 4.0), Vector3(20.2, 1.9, 7.4)], 66: [Vector3(22.3, 0.9, 4.3), Vector3(21.4, 1.9, 7.8)], 67: [Vector3(22.4, 1.3, 3.6), Vector3(21.7, 1.8, 6.6)],
	68: [Vector3(24.8, 0.9, 3.7), Vector3(23.6, 2.0, 8.4)], 69: [Vector3(26.0, 1.15, 3.3), Vector3(25.2, 1.8, 7.2)], 70: [Vector3(23.75, 0.9, 4.4), Vector3(23.2, 1.6, 7.6)], 71: [Vector3(25.9, 0.95, 3.9), Vector3(24.9, 1.6, 7.4)],
	72: [Vector3(28.5, 0.9, 3.8), Vector3(27.3, 2.0, 8.2)], 73: [Vector3(29.6, 1.2, 4.3), Vector3(28.7, 1.9, 7.6)], 74: [Vector3(27.6, 1.9, 3.5), Vector3(26.8, 2.1, 7.8)], 75: [Vector3(30.0, 2.9, 3.4), Vector3(28.0, 2.3, 10.4)],
	76: [Vector3(32.1, 0.8, 4.0), Vector3(31.0, 1.9, 8.2)], 77: [Vector3(33.5, 1.0, 3.7), Vector3(32.7, 1.8, 7.4)], 78: [Vector3(33.4, 0.8, 4.5), Vector3(33.0, 1.9, 7.6)], 79: [Vector3(31.2, 1.7, 3.4), Vector3(31.4, 2.0, 9.4)]}
## The picture for the album at the end of every weekend.
const PHOTO := {3: "Weekend 1. Het vlot heeft een vlag.", 7: "Weekend 2. De snoek zat op de bank.", 11: "Weekend 3. De motor doet het niet.", 15: "Weekend 4. Er wonen ook otters.", 19: "Weekend 5. Wat er nog van over was.", 23: "Weekend 6. Zes borden, twaalf mensen.", 27: "Weekend 7. Iedereen ging naar huis. Hier.", 31: "Weekend 8. Bij Slof thuis. De deur is dicht.", 35: "Weekend 9. Met vakantie. Naar huis.", 39: "Weekend 10. Vlotfest. Uitverkocht.", 43: "Weekend 11. Oma is tachtig. De taart leeft nog.", 47: "Weekend 12. Elf lampionnen, en een maan.", 51: "Weekend 13. Nog 171 dagen.", 55: "Weekend 14. Eén jaar. Er is nog plek.", 59: "Weekend 15. Wouter is vrij.", 63: "Weekend 16. Zes cilinders, zes bloemen.", 67: "Weekend 17. Modder. Of Frederik Willem.", 71: "Weekend 18. Dertig koeien, elf schapen, één gans.", 75: "Weekend 19. Oma was even weg.", 79: "Weekend 20. Eén bommetje. Meer was niet nodig."}
## What you may change yourself while you sit there: [key, name, number of jobs it takes, whose weekend that is].
const FLAGS := [["", "De koffer", 4], ["piraat", "Piraat", 4], ["kikker", "Kikker", 8], ["bier", "Een pul", 12], ["oranje", "Oranje", 16]]
const BESIDE := [["", "Niks ernaast", 0], ["flamingo", "Een flamingo", 8], ["glijbaan", "Een glijbaan", 12], ["hottub", "Een hottub", 20]]
## Where that floats, seen from the middle of the raft, and who enjoys it: how, where, which way, which friend.
const SPOT := Vector2(-2.3, 4.85)
## The stage on the other side, and you on it with the guitar.
const STAGE := Vector2(6.5, 0.0)
const SINGER := Vector3(6.5, 1.20, -0.52)
## The second raft, with the tent.
const NEXT := Vector2(-6.35, 0.1)
const GUEST := {"flamingo": [0, "drijf", Vector3(-2.3, 0.36, 4.72), PI, 2], "hottub": [0, "bad", Vector3(-2.55, 0.86, 4.45), 2.6, 2]}
const LEFT := ["koffer", "kratten", "vaten", "bank"]
## Who sits where from which job on: how, where, which way, and which friend or whose clothes.
const FOLK := [
	[1, "zit", Vector3(-1.02, 1.05, 0.25), -0.6, 0], [4, "zit", Vector3(1.02, 1.05, 0.62), 0.5, 1], [6, "bank", Vector3(-0.64, 0.92, -1.08), PI, 0], [6, "bank", Vector3(0.64, 0.92, -1.08), PI, 1],
	[11, "sta", Vector3(-2.55, DECK, 0.10), 2.4, "wouter"], [12, "sta", Vector3(1.9, DECK, 1.55), 2.7, 2], [17, "piano", Vector3(-2.72, 0.95, -1.62), 0.0, "sjaak"], [76, "drijf", Vector3(32.05, 0.66, 3.98), PI - 0.2, 3],
	[20, "sta", Vector3(-0.9, DECK, 2.75), 2.9, "truus"], [20, "sta", Vector3(-3.0, DECK, 1.55), 2.0, "siem"], [22, "stoel", Vector3(1.38, 0.98, 2.02), PI * 0.5, "oma"], [23, "sta", Vector3(0.5, DECK, 2.85), 2.6, "geert"], [26, "sta", Vector3(2.45, DECK, -0.95), -1.2, 4], [35, "stoel", Vector3(-7.55, 0.94, 0.95), PI + 0.35, "rinus"],
	[63, "sta", Vector3(18.95, 0.33, 4.15), 0.35, "barones"], [72, "bank", Vector3(28.42, 0.76, 3.82), PI - 0.15, "oma"], [68, "bank", Vector3(25.10, 0.80, 3.84), PI + 0.1, 4],
	[56, "bank", Vector3(11.85, 0.80, 3.98), 0.0, "wouter"],
	[43, "zit", Vector3(6.1, 0.95, 4.05), 0.0, "gijs"], [43, "zit", Vector3(7.5, 0.95, 4.05), 0.0, "riet"]]
## The long table, in front of the stage.
const TABLE := Vector2(7.0, 3.25)

## What shines in the dark: with which piece, where, and the colour with the size of it.
static var GLOWS := _glows()
static func _glows() -> Array:
	var out := []
	for k in 3: out.append(["bieten", Vector3(4.95 + 0.5 * k, 0.66, 1.62), Color(1.0, 0.55, 0.12, 1.0)])
	for k in 11:
		var u := (k + 0.5) / 11.0
		out.append(["lampions", Vector3(4.30 + 5.35 * u, 2.80 - 1.6 * u * (1.0 - u) - 0.20, 4.72), Color([1.0, 1.0, 0.95, 0.35, 0.40][k % 5], [0.55, 0.25, 0.75, 0.75, 0.55][k % 5], [0.15, 0.12, 0.25, 0.45, 0.95][k % 5], 1.5)])
	out.append(["maan", Vector3(4.82, 3.72, -1.55), Color(1.0, 0.90, 0.62, 4.2)])
	return out


## Where your boat lies beside it.
const MOOR := Vector2(-2.5, -6.6)

static var MID := Vector2(850, 92)

var main: Node
## Number of jobs of the summer that are done, as {0..23: true}.
var done := {}
var shown: Array = []
var on := false
var t := 0.0
var _all := {}
var _whole: MeshInstance3D
var _shade: MeshInstance3D
var _folk: Array = []
var _fresh: Node3D
var _loose := false
var _wash: Array = []
var _light: OmniLight3D
var _flame: MeshInstance3D
var _steam: CPUParticles3D
## How loud the fire in the basket sounds from here.
var warm := 0.0
var flag := ""
var beside := ""
var _dressed := ""
var _cold := false
var _after := Callable()
var _turn := 0.0
var _piece := -1
var _gap := 0.0     # seconds between two pieces that land
var _landed := false
var _photo := ""
var _bare := false
## Sitting down with the others for a moment.
var sitting := false
var _ask: Button
var _near := 0.0
var _here := []
var _glad := 0.0
var _said: Array = []
var _hid: Array = []
## You, with the guitar, on the crate in front of the sofa. Only as long as the song lasts.
var _you: Person
var _wood: Node3D
var _gig := Callable()
## "En als het vlot": what else.
static var GIG := 2


func setup(new_main: Node) -> void:
	main = new_main
	MID = _home()
	visible = false
	_ask = Look.button("Even zitten", Look.TEAL, 26, sit)
	_ask.visible = false
	main.hud.play_ui.add_child(_ask)
	flag = Book.open().get_value("vlot", "vlag", "")
	beside = Book.open().get_value("vlot", "ernaast", "")


## At home it lies where the canal comes out into the lake. Elsewhere there is only a place for the picture.
static func _home() -> Vector2:
	if Map.place == "belt": return Vector2(850, 92)
	var best := 0
	for i in Map.route.size():
		if Map.water_distance(Map.route[i]) < Map.water_distance(Map.route[best]): best = i
	return Map.route[best]


func _load() -> void:
	if not _all.is_empty(): return
	var m: Node3D = load("res://models/bouwsel.glb").instantiate()
	for g in m.find_children("*", "MeshInstance3D", true, false): _all[String(g.name)] = g.mesh
	m.free()
	_gather()
	_whole = MeshInstance3D.new()
	_whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_whole)
	_shade = MeshInstance3D.new()
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_whole.add_child(_shade)
	_fresh = Node3D.new()
	add_child(_fresh)


func part(what: String) -> Mesh:
	_load()
	return _all[what]


static func have(n: Dictionary) -> Array:
	var out := ["begin"]
	var broken: bool = n.has(STORM) and not n.has(STORM + 1)
	for i in PIECES.size():
		var what: String = PIECES[i][0]
		if what != "" and n.has(i) and (not broken or what in LEFT): out.append(what)
	return out


## Puts the raft together out of what there is: one shape, one draw.
func build(list: Array) -> void:
	_load()
	_cold = main.world.SNOW.has(main.world.now) or main.world.now == "oudjaar"
	var dressed := flag + "/" + ("" if on else beside) + "/%s" % _cold
	if shown == list and _whole.mesh and _dressed == dressed: return
	shown = list.duplicate()
	_dressed = dressed
	var whole := list.duplicate()
	if flag != "" and "naam" in whole: whole[whole.find("naam")] = "naam_" + flag
	# Not while a new piece arrives: it would lie between you and the raft.
	if not on and beside != "" and "naam" in list: whole.append(beside)
	# Once it is spring the snowman and the icicles only come back with the snow.
	_put_together(whole.filter(func(q): return _all.has(q) and not (q in ["schots", "pegels"] and "eendhuis" in list and not _cold)))
	if not _coat:
		_coat = ShaderMaterial.new()
		_coat.shader = Shader.new()
		_coat.shader.code = COAT
		_coat.set_shader_parameter("noise", World.raw.get_shader_parameter("noise"))
	_whole.mesh.surface_set_material(0, _coat)


## All pieces lie in one long list of points, once and for all; a raft is only a choice of which triangles take part.
## So building it is quick, and it keeps the simpler versions every piece has of itself: far away the whole raft is a
## quarter of the work.
const ROUGH := [0.0, 0.025, 0.07]
## The shadow comes from a rough raft without the small things: nobody counts the tulips in it.
const SMALL := ["taart", "tulpen", "paastak", "pegels", "haringen", "lampjes", "bieten", "boxen", "tafel", "stenen", "beker", "sokken", "schaatsen", "bord", "deurmat", "kalender", "letterlijn", "motorbak", "zeilmat", "flessenrek", "riem"]
## From across the lake these are a dot each: they stay out of the roughest version of all, together with the small things.
const FAINT := ["koelboxen", "ballonton", "flat", "kijker", "schaap", "portret", "melkbus", "piepers", "koffers", "lampions", "teller", "eendhuis", "ligstoel", "otter", "flamingo", "windwijzer", "springstok", "postbus", "snoep", "stokken", "koffer", "kratten"]
const DOTS := 0.20
var _points := []
## By name: the triangles, from fine to rough.
var _tris := {}
func _gather() -> void:
	var at := PackedVector3Array()
	var up := PackedVector3Array()
	var paint := PackedColorArray()
	for what in _all:
		var a: Array = _all[what].surface_get_arrays(0)
		var from := at.size()
		at.append_array(a[Mesh.ARRAY_VERTEX])
		up.append_array(a[Mesh.ARRAY_NORMAL])
		paint.append_array(a[Mesh.ARRAY_COLOR])
		var full: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in full.size(): full[i] += from
		_tris[what] = [full]
		var q: Dictionary = RenderingServer.mesh_get_surface(_all[what].get_rid(), 0)
		var short: bool = q.get("vertex_count", 0) <= 65535
		for rough in ROUGH.slice(1):
			var best := PackedByteArray()
			for l in q.get("lods", []): if l.edge_length <= rough: best = l.index_data
			var less := PackedInt32Array()
			less.resize(best.size() / (2 if short else 4))
			for i in less.size(): less[i] = from + (best.decode_u16(i * 2) if short else best.decode_u32(i * 4))
			_tris[what].append(_tris[what][-1] if less.is_empty() else less)
	_points.resize(Mesh.ARRAY_MAX)
	_points[Mesh.ARRAY_VERTEX] = at
	_points[Mesh.ARRAY_NORMAL] = up
	_points[Mesh.ARRAY_COLOR] = paint


func _put_together(whole: Array) -> void:
	var by := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	# For across the lake, and for the shadow.
	var far := PackedInt32Array()
	for what in whole:
		for k in 3: by[k].append_array(_tris[what][k])
		if not what in SMALL and not what in FAINT: far.append_array(_tris[what][2])
	var lods := {}
	for k in [1, 2]: if by[k].size() < by[k - 1].size(): lods[ROUGH[k]] = by[k]
	if not far.is_empty() and far.size() < by[2].size(): lods[DOTS] = far
	_points[Mesh.ARRAY_INDEX] = by[0]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _points, [], lods)
	_whole.mesh = m
	# Only the places of the points, for the shadow.
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _points[Mesh.ARRAY_VERTEX]
	a[Mesh.ARRAY_INDEX] = far
	var d := ArrayMesh.new()
	d.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_shade.mesh = d


func people(n: Dictionary) -> void:
	for f in _folk: f.queue_free()
	_folk.clear()
	var broken: bool = n.has(STORM) and not n.has(STORM + 1)
	var folk := FOLK.duplicate()
	if not on and GUEST.has(beside) and n.has(3) and not broken: folk.append(GUEST[beside])
	for f in folk:
		if not n.has(f[0]) or broken and f[0] > 11: continue
		# Off duty he has the bench to himself.
		if f[4] is String and f[4] == "wouter" and (f[0] == 11) == n.has(56): continue
		# Nobody sits in two places: the newest seat it is.
		if f[0] > 0 and folk.any(func(g): return g[0] > f[0] and typeof(g[4]) == typeof(f[4]) and g[4] == f[4] and n.has(g[0])): continue
		if f[1] == "zit" and f[0] < 6 and n.has(6): continue      # they moved to the sofa
		var who := Person.new()
		_whole.add_child(who)
		if f[4] is int: Mate.dress(who, f[4], true)
		else:
			var c: Array = main.scene.CAST[f[4]]
			who.wear(c[1], c[2])
		who.visibility_range_end = NEAR + 20.0
		who.set_meta("f", f)
		who.position = Vector3(f[2].x, 0.0, f[2].z)
		_folk.append(who)


## As it is now, in its place on the lake.
func show_up(n: Dictionary) -> void:
	done = n.duplicate()
	# Before the first piece there are only four drums and some planks, and only the story knows about them.
	_bare = n.is_empty() and main.game == "story" and main.story.now >= main.story.FIRST
	if Map.place != "belt" or n.is_empty() and not _bare:
		visible = false
		return
	build(have(n))
	people(n)


## Is there something of your own to come home to?
## Modder, when he is not out with you: he keeps an eye on the water.
var _pal := {}
func _dog(clock: float) -> void:
	var here: bool = Hond.known() and not main.hond.visible and not main.scene.on and not main.hond.on_the_job()
	if here and _pal.is_empty():
		var seat := Node3D.new()
		_whole.add_child(seat)
		seat.position = Vector3(3.05, DECK, 0.55)
		seat.rotation.y = PI + 0.5
		_pal = Hond.make(seat)
		_pal.seat = seat
	if _pal.is_empty(): return
	_pal.seat.visible = here
	if not here: return
	# In the first weekend there is not much raft to sit on.
	if shown.has("hok"):
		_pal.seat.position = Vector3(21.37, 0.36, 4.0)
		_pal.seat.rotation.y = PI
	else: _pal.seat.position = Vector3(3.05, DECK, 0.55) if done.size() > 2 else Vector3(0.15, DECK, 1.0)
	Hond.dye(_pal, Dress.CLOTH[Dress.me.hond[1] if Dress.me.has("hond") else 0])
	_pal.head.rotation = Vector3(-0.05 + 0.05 * sin(clock * 6.5), 0.7 * sin(clock * 0.31) * absf(sin(clock * 0.31)), 0)
	_pal.tail.rotation.y = 0.5 * sin(clock * 9.0) * maxf(0.0, sin(clock * 0.7))


func home() -> bool: return Map.place == "belt" and not done.is_empty()


## Behind the menu: to and fro in front of the raft, which lies in the free half of the screen.
func look(cam: Camera3D, portrait: bool, turn: float) -> void:
	var a := -0.35 + 0.45 * sin(turn * 0.5)
	var far := 21.0 if portrait else 15.0
	cam.fov = 50.0
	# Both rafts in the picture.
	var x := MID.x - (1.8 if shown.has("bijvlot") else 0.0)
	if shown.has("bijvlot"): far *= 1.12
	if shown.has("podium"):
		x += 2.6
		far *= 1.30
	cam.position = Vector3(x + sin(a) * far, 5.4 if portrait else 3.6, MID.y + cos(a) * far)
	cam.look_at(Vector3(x, 1.2, MID.y))
	cam.h_offset = 0.0 if portrait else 4.6 if not shown.has("podium") else 6.2
	cam.v_offset = -1.9 if portrait else 1.5


func blocks(at: Vector2) -> Array:
	if not visible or at.distance_to(MID) > 60.0: return []
	var wide := 7.6 if shown.has("vaten") else 4.3
	var out := [[MID.x, MID.y, 0.0, wide, 6.3 if shown.has("vaten") else 3.3, 1.5, 960]]
	if shown.has("bijvlot"): out.append([MID.x + NEXT.x, MID.y + NEXT.y, 0.0, 3.6, 3.8, 1.5, 962])
	if shown.has("podium"): out.append([MID.x + STAGE.x, MID.y + STAGE.y, 0.0, 4.0, 3.9, 1.5, 963])
	if shown.has("langetafel"): out.append([MID.x + TABLE.x, MID.y + TABLE.y, 0.0, 6.0, 2.8, 1.5, 964])
	if shown.has("bankje"): out.append([MID.x + 11.35, MID.y + 4.05, 0.0, 2.5, 1.4, 1.5, 965])
	if shown.has("ligstoel"): out.append([MID.x + 14.25, MID.y + 3.85, 0.0, 2.4, 1.7, 1.5, 968])
	if shown.has("windwijzer"): out.append([MID.x + 17.75, MID.y + 3.9, 0.0, 3.4, 1.9, 1.5, 969])
	if shown.has("hok"): out.append([MID.x + 21.35, MID.y + 3.9, 0.0, 3.4, 1.9, 1.5, 970])
	if shown.has("zwemband"): out.append([MID.x + 32.45, MID.y + 3.9, 0.0, 3.4, 1.9, 1.5, 973])
	if shown.has("mandstoel"): out.append([MID.x + 28.75, MID.y + 3.9, 0.0, 3.4, 1.9, 1.5, 972])
	if shown.has("hooibank"): out.append([MID.x + 25.05, MID.y + 3.9, 0.0, 3.4, 1.9, 1.5, 971])
	if shown.has("eendhuis"): out.append([MID.x - 5.35, MID.y + 3.35, 0.0, 1.8, 1.6, 1.5, 966])
	if shown.has("tulpen"): out.append([MID.x - 7.75, MID.y + 3.15, 0.0, 2.0, 1.3, 1.5, 967])
	if beside != "" and shown.has("naam"): out.append([MID.x + SPOT.x, MID.y + SPOT.y, 0.0, 2.6, 2.8, 1.5, 961])
	return out


func _process(dt: float) -> void:
	if not main or not _whole or not on and done.is_empty() and not _bare: return
	var eye: Vector3 = main.cam.position
	warm = 0.0
	var far := MID.distance_to(Vector2(eye.x, eye.z))
	visible = on or Map.place == "belt" and far < FAR
	if not visible: return
	t += dt
	_glad = maxf(0.0, _glad - dt)
	var clock: float = main.boat.time
	if shown.has("eendhuis") and _cold != (main.world.SNOW.has(main.world.now) or main.world.now == "oudjaar"): build(shown.duplicate())
	_whole.position = Vector3(MID.x, Map.wave(MID, clock) * 0.4, MID.y)
	_whole.rotation = Vector3(0.008 * sin(clock * 0.8), 0, 0.009 * sin(clock * 0.95 + 1.0))
	if on: _show(dt)
	elif sitting: _rest(dt)
	else: _offer(dt, far)
	# The string of lights: one warm lamp over the table, and only when it is dark.
	var lit: bool = shown.has("lampjes") and far < NEAR and main.world.now in ["nacht", "kerstnacht", "oudjaar"]
	if lit and not _light: _lamp()
	var song: bool = _you != null and shown.has("podium")
	if song and not _light: _lamp()
	if _light:
		_light.visible = lit or song
		_light.position = Vector3(6.3, 2.7, 1.5) if song else Vector3(0.4, 2.5, 1.6)
	# The paper lanterns, the beets and the moon shine by themselves.
	if lit and shown.has("bieten"):
		if not main.lamp.glows.has("vlot"):
			var list := []
			for q in GLOWS: if shown.has(q[0]): list.append([Vector3(MID.x, 0, MID.y) + q[1], q[2]])
			main.lamp.glows["vlot"] = list
	else: main.lamp.glows.erase("vlot")
	# A fire in the basket from the evening on.
	var burns: bool = shown.has("vuurkorf") and far < NEAR and main.world.now in ["avond", "nacht", "kerstnacht", "oudjaar"]
	warm = 0.45 * clampf(1.0 - far / 34.0, 0.0, 1.0) if burns else 0.0
	if burns and not _flame:
		_flame = MeshInstance3D.new()
		_flame.mesh = CylinderMesh.new()
		_flame.mesh.top_radius = 0.0
		_flame.mesh.bottom_radius = 0.17
		_flame.mesh.height = 0.55
		_flame.mesh.radial_segments = 7
		_flame.mesh.rings = 1
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(1.0, 0.62, 0.16)
		_flame.material_override = hot
		_whole.add_child(_flame)
	if _flame:
		_flame.visible = burns
		if burns:
			var box: AABB = _all["vuurkorf"].get_aabb()
			var h := 1.0 + 0.22 * sin(clock * 11.0) + 0.14 * sin(clock * 17.3)
			_flame.scale = Vector3(1.0 + 0.10 * sin(clock * 13.0), h, 1.0)
			_flame.position = Vector3(box.get_center().x, box.end.y - 0.06 + 0.27 * h, box.get_center().z)
			_flame.rotation = Vector3(0.10 * sin(clock * 7.0), clock, 0.10 * sin(clock * 9.0))
	# Steam over the hot tub.
	var hot_: bool = beside == "hottub" and not on and shown.has("naam") and far < NEAR
	if hot_ and not _steam:
		_steam = main.splash.duplicate()
		_steam.amount = 9
		_steam.lifetime = 2.6
		_steam.explosiveness = 0.0
		_steam.one_shot = false
		_steam.local_coords = false
		_steam.emission_box_extents = Vector3(0.5, 0.05, 0.5)
		_steam.direction = Vector3(0.15, 1, 0)
		_steam.spread = 12.0
		_steam.gravity = Vector3(0.12, 0.10, 0)
		_steam.initial_velocity_min = 0.25
		_steam.initial_velocity_max = 0.5
		_steam.scale_amount_min = 0.7
		_steam.scale_amount_max = 1.5
		_steam.color = Color(1, 1, 1, 0.22)
		_whole.add_child(_steam)
		_steam.position = Vector3(SPOT.x, 1.25, 4.55)
	if _steam:
		_steam.emitting = hot_
		_steam.visible = hot_
	if far > NEAR: return
	for i in _folk.size(): _act(_folk[i], i, clock, dt, eye - _whole.position)
	_dog(clock)


func _lamp() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.72, 0.36)
	_light.light_energy = 2.6
	_light.omni_range = 9.0
	_light.shadow_enabled = false
	_whole.add_child(_light)


func _act(who: Person, i: int, clock: float, dt: float, eye: Vector3) -> void:
	var f: Array = who.get_meta("f")
	var at: Vector3 = f[2]
	var yaw: float = f[3]
	var b := Basis(Vector3.UP, yaw)
	var ph := clock + i * 1.7
	var look := clampf(angle_difference(yaw, atan2(-(eye.x - at.x), -(eye.z - at.z))), -1.1, 1.1) if eye.length() < 40.0 and i % 2 == 0 else 0.35 * sin(ph * 0.4)
	var cheer := _glad > 0.0
	var high := b * Vector3(0.32 + 0.08 * sin(ph * 9.0), 1.72 if f[1] == "sta" else 1.12, -0.12)
	var p := {"look": Vector3(0, look, 0)}
	match f[1]:
		"sta":
			var hop := absf(sin(ph * 5.0)) * 0.12 if cheer else 0.0
			p.hip = at + b * Vector3(0.03 * sin(ph * 1.3), 0.92 + hop, 0)
			# Whoever stands turns to the stage.
			if sitting and main.band.on and shown.has("podium"):
				yaw = atan2(-(SINGER.x - at.x), -(SINGER.z - at.z))
				b = Basis(Vector3.UP, yaw)
			p.turn = Vector3(0, yaw, 0)
			p.fl = at + b * Vector3(-0.14, 0.08 + hop * 0.6, 0)
			p.fr = at + b * Vector3(0.14, 0.08 + hop * 0.6, 0)
			p.hl = at + (b * Vector3(-0.32, 1.75 + 0.1 * sin(ph * 8.0), -0.12) if cheer else b * Vector3(-0.26, 0.98, -0.16))
			p.hr = at + (high if cheer else b * Vector3(0.12, 1.42, -0.24) if fmod(ph, 9.0) < 1.6 else b * Vector3(0.24, 1.08, -0.30))
		"drijf":
			# On your back in the ring, a drink in the air.
			p.hip = at + b * Vector3(0, 0.02, 0.10)
			p.turn = Vector3(0.75, yaw, 0.05 * sin(ph * 0.9))
			p.fl = at + b * Vector3(-0.17, 0.22 + 0.05 * sin(ph * 1.8), -1.0)
			p.fr = at + b * Vector3(0.19, 0.22 + 0.05 * cos(ph * 1.6), -1.0)
			p.knee = b * Vector3(0, 0.9, -0.3)
			p.hl = at + b * Vector3(-0.62, 0.30, 0.42)
			p.hr = at + (b * Vector3(0.42, 0.95 + 0.06 * sin(ph * 9.0), 0.20) if cheer or fmod(ph, 9.0) < 2.0 else b * Vector3(0.52, 0.42, 0.20))
		"bad":
			# Up to the chest in warm water, both arms on the edge.
			p.hip = at
			p.turn = Vector3(0.18, yaw, 0.03 * sin(ph * 0.7))
			p.fl = at + b * Vector3(-0.14, -0.30, -0.42)
			p.fr = at + b * Vector3(0.14, -0.30, -0.42)
			p.knee = b * Vector3(0, 0.4, -0.7)
			p.hl = at + b * Vector3(-0.60, 0.50, 0.10)
			p.hr = at + (b * Vector3(0.40, 1.15 + 0.06 * sin(ph * 9.0), -0.10) if cheer or fmod(ph, 8.0) < 1.8 else b * Vector3(0.60, 0.50, 0.10))
		"piano":
			p.hip = at + Vector3(0, 0.05, 0)
			p.turn = Vector3(-0.08 + 0.05 * sin(ph * 3.0), yaw, 0.04 * sin(ph * 1.5))
			p.fl = at + b * Vector3(-0.15, -0.42, -0.36)
			p.fr = at + b * Vector3(0.15, -0.42, -0.36)
			p.knee = b * Vector3(0, 0.7, -0.7)
			p.hl = at + b * Vector3(-0.22 + 0.14 * sin(ph * 2.3), 0.30 + 0.03 * sin(ph * 11.0), -0.46)
			p.hr = at + b * Vector3(0.22 + 0.14 * sin(ph * 3.1), 0.30 + 0.03 * cos(ph * 12.0), -0.46)
		_:
			var out := -0.52 if f[1] == "bank" else -0.36
			var drop := DECK + 0.08 - at.y + (0.26 if f[2] == SINGER else 0.0)
			p.hip = at + Vector3(0, 0.11, 0)
			p.turn = Vector3(0.10 if f[1] == "bank" else 0.05 * sin(ph * 1.6) if f[1] == "stoel" else -0.05, yaw, 0)
			p.fl = at + b * Vector3(-0.13, drop, out)
			p.fr = at + b * Vector3(0.13, drop, out)
			p.knee = b * Vector3(0, 0.7, -0.7)
			p.hl = at + b * Vector3(-0.20, 0.22, -0.34)
			p.hr = at + (high if cheer else b * Vector3(0.10, 0.72, -0.26) if fmod(ph, 8.0) < 1.6 else b * Vector3(0.22, 0.34, -0.36))
	if sitting and main.band.on and not f[1] in ["drijf", "bad", "piano"]:
		# The poses of the fire, from the hips up.
		var q: Dictionary = main.band.sits(-1 if who == _you else i, {})
		for k in ["bend", "look"]: p[k] = q[k]
		for k in ["hl", "hr"]:
			if q.has(k): p[k] = p.hip + b * (q[k] - Vector3(0, 0.36, 0))
	# In its own seat, not in the middle of the raft: whoever sat far from there was gone as soon as you came close.
	who.position = Vector3(f[2].x, 0.0, f[2].z)
	for k in ["hip", "fl", "fr", "hl", "hr"]: p[k] -= who.position
	who.pose(p, dt, 9.0)


# --- Sitting down ---------------------------------------------------------------

## The button beside the one for a jump: as long as you lie still here, and there is somebody to sit with.
func _offer(dt: float, _far: float) -> void:
	var near: bool = main.started and main.game == "vrij" and main.mode == "boat" and not _folk.is_empty() and not main.day.on and not main.bom.on and not main.vissen.on() and not main.pursuit.on and absf(main.boat.speed) < 7.5 and main.boat.pos.distance_to(MID) < 26.0
	_near = _near + dt if near else 0.0
	_ask.visible = _near > 0.6
	if _ask.visible:
		var view_: Vector2 = main.hud.play_ui.size
		_ask.size = Vector2(230, 78)
		# Above the other button, or beside it where there is less height.
		_ask.position = Vector2((view_.x - 230.0) * 0.5, view_.y - 418.0) if main.hud.tall else Vector2(view_.x * 0.5 - (401.0 if main.bom._ask.visible else 115.0), view_.y - 214.0)


## An hour goes by, or two: you hear what they have to say, and it gets later.
func sit() -> void:
	if sitting or on: return
	sitting = true
	_ask.visible = false
	_near = 0.0
	main.controls.clear()
	main.started = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.boat.speed = 0.0
	main.boat.place(MID + MOOR, Vector2(1.0, -0.12), 0.0)
	var late: String = {"dag": "avond", "avond": "nacht", "nacht": "dag", "mist": "dag", "storm": "avond"}.get(main.mood, main.mood)
	if main._mood_open(late):
		main.mood = late
		main.world.mood(late)
	t = 0.0
	_turn = 0.0
	_landed = false
	_loose = false
	_here = _talk().duplicate()
	_say()


## Something you have not heard yet; when you have heard it all, it starts again.
func _talk() -> Array:
	var may := range(Zitten.TALKS.size()).filter(func(i): return done.has(Zitten.TALKS[i][0]) and (Zitten.TALKS[i].size() < 3 or Zitten.TALKS[i][2] == beside))
	var heard: Array = Book.open().get_value("story", "gezeten", [])
	var fresh := may.filter(func(i): return not i in heard)
	if fresh.is_empty():
		heard = []
		fresh = may
	if fresh.is_empty(): return [["", "Je zit. Verder even niks."]]
	# What you just put there comes first.
	var own := fresh.filter(func(i): return Zitten.TALKS[i].size() > 2)
	var i: int = (own if own else fresh).pick_random()
	Book.open().set_value("story", "gezeten", heard + [i])
	return Zitten.TALKS[i][1]


func _say() -> void:
	if _here.is_empty():
		rise()
		return
	t = 0.0
	main.hud.menus.film(_here.pop_front(), -1, [], func(): if t > 0.4: _say(), rise)
	if done.has(3): main.hud.menus.beside_skip("Inrichten", furnish)
	# With the four of you there is a choir.
	if done.has(12): main.hud.menus.beside_skip("Gitaar", music, true)


## A song in between. The others clap and sing where they are.
func music() -> void:
	if not sitting or main.band.on: return
	_you = Person.new()
	_whole.add_child(_you)
	_you.like(main.crew.who)
	var seat := SINGER if shown.has("podium") else PLAYER
	var way := PI - 0.18 if shown.has("podium") else 2.75
	_you.set_meta("f", [12, "gitaar", seat, way, 0])
	_wood = load("res://models/gitaar.glb").instantiate()
	_whole.add_child(_wood)
	var b := Basis(Vector3.UP, way)
	_wood.transform = Transform3D(b * Basis.from_euler(Vector3(-0.22, 0.0, -0.20)), seat + b * Vector3(0.12, 0.33, -0.31))
	_folk.append(_you)
	main.band.begin(main.band.next_song() if not _gig.is_valid() else GIG, -1, _music_over)


func _music_over() -> void:
	_put_away()
	if _gig.is_valid():
		var then := _gig
		_gig = Callable()
		sitting = false
		main.hud.menus.close()
		main.hud.menu_open(false)
		main.menu_open = false
		main.started = true
		main.controls.clear()
		then.call(main.band.stars)
		return
	if not sitting: return
	if _here.is_empty(): _here = _talk().duplicate()
	_say()


## The performance: straight onto the stage, and afterwards back to the story with the number of stars.
func gig(then: Callable, which := 2) -> void:
	if sitting or on: return
	GIG = which
	_gig = then
	sitting = true
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.boat.speed = 0.0
	main.boat.place(MID + MOOR, Vector2(1.0, -0.12), 0.0)
	t = 0.0
	_turn = 0.0
	music()


## Midnight: everybody looks up, and afterwards back to the story with how many rockets went up in time.
func midnight(then: Callable, help := 0) -> void:
	if sitting or on: return
	_gig = then
	sitting = true
	_ask.visible = false
	main.controls.clear()
	main.started = false
	main.menu_open = true
	main.hud.menu_open(true)
	main.boat.speed = 0.0
	main.boat.place(MID + MOOR, Vector2(1.0, -0.12), 0.0)
	t = 0.0
	_turn = 0.0
	main.knal.begin(_midnight_over, help)


func _midnight_over(hits: int) -> void:
	var then := _gig
	_gig = Callable()
	sitting = false
	main.hud.menus.close()
	main.hud.menu_open(false)
	main.menu_open = false
	main.started = true
	main.controls.clear()
	then.call(hits)


func _put_away() -> void:
	if not _you: return
	main.band.stop()
	_folk.erase(_you)
	_you.queue_free()
	_wood.queue_free()
	_you = null
	_wood = null


func _rest(dt: float) -> void:
	_turn += dt * 0.6
	if main.hud.menus.page == "vlot" or main.band.on or main.knal.on: return
	if t > 3.6: _say()


## How many jobs of the summer are done: every weekend gives something new to choose from.
func _open_(list: Array) -> Array: return list.map(func(d): return [d[0], d[1], done.size() < d[2]])


## The panel to change the flag and what floats beside it. The talk waits.
func furnish() -> void:
	if not sitting: return
	var next := ""
	for d in FLAGS + BESIDE:
		if done.size() < d[2] and (next == "" or d[2] < int(next.get_slice("|", 0))): next = "%d|%s" % [d[2], d[1]]
	var more := "" if next == "" else "Na weekend %d komt erbij: %s." % [ceili(int(next.get_slice("|", 0)) / 4.0), next.get_slice("|", 1).to_lower()]
	main.hud.menus.raft(_open_(FLAGS), flag, _open_(BESIDE), beside, more, func(k): _change("vlag", k), func(k): _change("ernaast", k), _done_furnishing)


## What the n-th job of the summer gave you to choose from, or "".
static func news(n: int) -> String:
	var new: Array = (FLAGS + BESIDE).filter(func(d): return d[2] == n and d[0] != "").map(func(d): return ("vlag " if d in FLAGS else "") + d[1].to_lower())
	return "Voor op je vlot: %s. Ga er even zitten" % " en ".join(new) if new else ""


func _change(what: String, k: String) -> void:
	if what == "vlag": flag = k
	else: beside = k
	Book.open().set_value("vlot", what, k)
	Book.keep()
	show_up(done)
	_glad = 2.0
	main.sound.one("krat", 1.0, 0.7)
	if what == "ernaast" and k != "": main._drip(Vector3(MID.x + SPOT.x, 0.2, MID.y + SPOT.y), 1.2)


func _done_furnishing() -> void:
	if _here.is_empty(): rise()
	else: _say()


## And off again.
func rise() -> void:
	if not sitting: return
	_gig = Callable()
	_put_away()
	sitting = false
	_near = -5.0
	main.hud.menus.close()
	main.hud.menu_open(false)
	main.menu_open = false
	main.started = true
	main.controls.clear()
	main.hud.say({"avond": "Het is avond geworden", "nacht": "Het is al laat", "dag": "Een nieuwe dag"}.get(main.mood, "Daar gaan we weer"), "")
	main.order.ask()


# --- A new piece ---------------------------------------------------------------

## i: number of the job of the summer that was just done. lines: what they say about it. after: when the picture goes.
func reveal(i: int, n: Dictionary, lines: Array, after: Callable) -> void:
	_load()
	var was := n.duplicate()
	was.erase(i)
	done = n.duplicate()
	_after = after
	_said = lines
	_piece = i
	on = true
	visible = true
	t = 0.0
	_turn = 0.0
	_landed = false
	_loose = i == STORM
	_photo = PHOTO.get(i, "")
	for c in _fresh.get_children(): c.free()
	_wash.clear()
	var old := have(was)
	var now := have(n)
	build(now.filter(func(q): return old.has(q)))
	people(was if not _loose else n)
	var fresh := now.filter(func(q): return not old.has(q)) if not _loose else old.filter(func(q): return not now.has(q))
	_gap = minf(0.22, 1.6 / maxi(fresh.size(), 1))
	for what in fresh:
		var m := MeshInstance3D.new()
		m.mesh = _all[what]
		_fresh.add_child(m)
		_wash.append(m)
	# Your own boat lies beside it, out of the way of the camera.
	main.boat.place(MID + (Vector2(-8.2, -3.2) if i < 32 else MOOR), Vector2(1.0, 0.25), 0.0)
	main.world.arrive(MID)
	for q in [main.life.traffic, main.life.police, main.life.fisher]: q.visible = false
	main.sound.one("whoosh", 0.8, 0.5)
	var name_: String = PIECES[i][1]
	main.hud.menus.film(["", "Wat er nog van over is." if _loose else name_ + "." if name_ != "" else "Kijk nou."], -1, [], tap, leave)


## A tap goes on, but not before you have seen it land.
func tap() -> void:
	if not on or not _landed or t < 1.7: return
	if _said.is_empty(): leave()
	else:
		main.hud.menus.film(_said.pop_front(), -1, [], tap, leave)
		t = 1.8


func leave() -> void:
	if not on: return
	on = false
	for q in [main.life.traffic, main.life.police, main.life.fisher]: q.visible = true
	for c in _fresh.get_children(): c.queue_free()
	_wash.clear()
	show_up(done)
	main.hud.menus.close()
	var f := _after
	_after = Callable()
	if f.is_valid(): f.call()


func stop() -> void:
	if sitting: rise()
	if not on: return
	_after = Callable()
	leave()


func _show(dt: float) -> void:
	_turn += dt
	_fresh.transform = _whole.transform
	for k in _wash.size():
		var m: Node3D = _wash[k]
		if _loose:
			# Everything drifts away on its own, in all directions.
			var a := k * 2.4
			var far := minf(_turn, 7.0) * 0.9
			var tip := smoothstep(0.0, 1.5, _turn)
			m.position = Vector3(cos(a) * far, -0.25 * tip + 0.08 * sin(_turn * 1.7 + k), sin(a) * far * 0.7)
			m.rotation = Vector3(0.10 * tip * sin(k * 1.3 + _turn * 0.6), 0.10 * tip * sin(k), 0.12 * tip * cos(k * 2.1 + _turn * 0.5))
			continue
		# It comes from above, lands and settles.
		var s := clampf((_turn - 0.75 - k * _gap) / 0.42, 0.0, 1.0)
		var after := maxf(0.0, _turn - 1.17 - k * _gap)
		m.visible = s > 0.0
		m.position.y = 6.5 * (1.0 - s * s)
		m.scale.y = 1.0 - 0.16 * exp(-6.0 * after) * cos(17.0 * after) if after > 0.0 else 1.06
	if not _landed and _turn > (1.17 if not _loose else 0.6):
		_landed = true
		if not _loose:
			_glad = 3.0
			main.sound.one("krat", 0.8, 1.0)
			main.sound.one("thud", 0.9, 0.7)
			main._drip(Vector3(MID.x, 0.2, MID.y + 3.2), 1.5)
		else: main.sound.one("splash", 0.6, 0.8)
	if _photo != "" and _turn > 2.6:
		var two := 2.2 if shown.has("bijvlot") and not shown.has("podium") else 0.0
		if shown.has("zwemband"): main.hud.album.take(Vector3(MID.x + 31.2, 2.1, MID.y + 9.8), Vector3(MID.x + 32.4, 1.35, MID.y + 3.9), 46.0, _photo)
		elif shown.has("mandstoel"): main.hud.album.take(Vector3(MID.x + 27.0, 2.1, MID.y + 9.6), Vector3(MID.x + 28.7, 1.5, MID.y + 3.9), 46.0, _photo)
		elif shown.has("hooibank"): main.hud.album.take(Vector3(MID.x + 23.6, 2.0, MID.y + 8.8), Vector3(MID.x + 25.1, 0.95, MID.y + 3.9), 44.0, _photo)
		elif shown.has("hok"): main.hud.album.take(Vector3(MID.x + 19.4, 2.4, MID.y + 9.2), Vector3(MID.x + 20.9, 1.25, MID.y + 3.9), 44.0, _photo)
		elif shown.has("podium"): main.hud.album.take(Vector3(MID.x + 0.6, 3.2, MID.y + 12.6), Vector3(MID.x + 3.2, 1.6, MID.y), 44.0, _photo)
		else: main.hud.album.take(Vector3(MID.x - 5.6 - two, 3.0 + 0.3 * two, MID.y + 10.4 + two), Vector3(MID.x + 0.2 - two, 1.5, MID.y), 44.0, _photo)
		_photo = ""
	if t > 4.6 and _landed: tap()


func view(cam: Camera3D, portrait: bool) -> void:
	var big := shown.has("vaten")
	var mid := _whole.position + Vector3(0.6 if big else 0.0, 1.25 if big else 0.9, 0.0)
	var a := -0.52 + 0.05 * _turn
	var far := (18.0 if portrait else 11.2) * (1.0 if big else 0.72)
	# With the second raft beside it everything lies further to the left.
	var two := shown.has("bijvlot") or on and _piece == 32
	if two:
		mid.x -= 2.2
		far *= 1.22
	if sitting and main.band.on:
		a = -0.42 + 0.10 * sin(_turn * 0.3)
		far *= 0.62 if not two else 0.52
		mid = _whole.position + Vector3(-0.2, 1.0 if portrait else 0.75, 0.0)
	if sitting and main.knal.on:
		# Low over the water, with the sky above the raft in it.
		a = -0.10 + 0.10 * sin(_turn * 0.2)
		far = 27.0 if portrait else 19.0
		mid = _whole.position + Vector3(2.0, 6.4 if portrait else 4.6, 0.0)
	if on and _piece >= 36:
		mid.x += 1.8
		far *= 1.06
	if sitting and main.band.on and shown.has("podium"):
		# The stage, and beside it whoever is listening.
		a = -0.30 + 0.16 * sin(_turn * 0.25)
		far = 13.5 if portrait else 9.4
		mid = _whole.position + Vector3(5.3 if portrait else 4.4, 1.7, 0.0)
	if sitting and main.hud.menus.page == "vlot":
		a = -0.35 + 0.12 * sin(_turn * 0.5)
		if not portrait: far *= 1.4
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 56.0 if portrait else 44.0
	if sitting and main.knal.on: cam.fov = 66.0 if portrait else 56.0
	cam.position = mid + Vector3(sin(a) * far, -mid.y + 1.9 if sitting and main.knal.on else (2.7 if not portrait else 4.4) * (1.0 if big else 0.8), cos(a) * far)
	if _landed and not _loose and _turn < 1.5: cam.position.y += 0.05 * sin(_turn * 60.0) * (1.5 - _turn) * 3.0
	var see := mid
	if on and CLOSE.has(_piece):
		# Stay with it until it has landed, and then back to the whole raft.
		var back := smoothstep(3.4, 5.0, _turn)
		var from: Vector3 = _whole.position + CLOSE[_piece][1]
		see = (_whole.position + CLOSE[_piece][0]).lerp(mid, back)
		if portrait: from = see + (from - see) * 1.25
		cam.position = from.lerp(cam.position, back)
	cam.look_at(see)
	# The panel takes the lower half, or the right one.
	if sitting and main.hud.menus.page == "vlot":
		if portrait: cam.v_offset = -3.0
		else: cam.h_offset = 3.6
