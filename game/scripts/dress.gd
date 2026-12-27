extends RefCounted
## What you look like: a few things to choose, each with its own colours. Turns that into parts and colours for person.gd.

const SLOTS := {"haar": "Haar", "gezicht": "Gezicht", "hoed": "Hoofd", "vest": "Zwemvest", "kleren": "Kleren", "hond": "Hond"}
const WHAT := {
	"haar": {"mat": "Matje", "kort": "Kort", "lang": "Lang", "krul": "Krullen", "staart": "Paardenstaart", "kaal": "Kaal"},
	"gezicht": {"baard": "Baard en zonnebril", "baard2": "Baard", "snor": "Snor en zonnebril", "snor2": "Snor", "bril": "Zonnebril", "glad": "Glad"},
	"hoed": {"pet": "Petje", "stro": "Strohoed", "schipper": "Schipperspet", "muts": "Muts", "bloot": "Niets op je hoofd"},
	"vest": {"geen": "Zonder", "vest": "Zwemvest", "blok": "Ouderwets blokvest"},
	"kleren": {"tuin": "Tuinbroek", "short": "Zwembroek", "streep": "Gestreepte zwembroek", "bloem": "Bloemetjes", "slip": "Strak broekje", "hawaii": "Hawaiihemd"},
	"hond": {"mee": "Modder gaat mee", "thuis": "Modder blijft thuis"},
}
const HAIR := [Color(0.45, 0.25, 0.12), Color(0.10, 0.08, 0.07), Color(0.80, 0.62, 0.30), Color(0.66, 0.28, 0.10), Color(0.72, 0.72, 0.70), Color(0.92, 0.34, 0.62), Color(0.22, 0.52, 0.72)]
const SKIN := [Color(0.76, 0.53, 0.40), Color(0.90, 0.70, 0.58), Color(0.62, 0.40, 0.27), Color(0.55, 0.355, 0.245), Color(0.49, 0.32, 0.23), Color(0.84, 0.50, 0.40)]
const HATS := [Color(0.90, 0.40, 0.07), Color(0.72, 0.12, 0.10), Color(0.14, 0.30, 0.58), Color(0.16, 0.42, 0.24), Color(0.92, 0.76, 0.24), Color(0.12, 0.12, 0.14), Color(0.88, 0.36, 0.58)]
const VESTS := [Color(0.90, 0.32, 0.08), Color(0.94, 0.78, 0.10), Color(0.80, 0.12, 0.14), Color(0.12, 0.36, 0.66), Color(0.10, 0.52, 0.46), Color(0.92, 0.36, 0.60), Color(0.13, 0.14, 0.16)]
const CLOTHES := [Color(0.17, 0.27, 0.43), Color(0.10, 0.38, 0.46), Color(0.76, 0.16, 0.14), Color(0.94, 0.72, 0.16), Color(0.24, 0.46, 0.24), Color(0.90, 0.38, 0.58), Color(0.14, 0.14, 0.16)]
## The cloth round the neck of the dog.
const CLOTH := [Color(0.72, 0.10, 0.09), Color(0.12, 0.30, 0.58), Color(0.94, 0.62, 0.10), Color(0.16, 0.42, 0.24), Color(0.90, 0.38, 0.58), Color(0.12, 0.12, 0.14)]
const COLOURS := {"haar": HAIR, "gezicht": SKIN, "hoed": HATS, "vest": VESTS, "kleren": CLOTHES, "hond": CLOTH}

## What you have on: slot -> [which, number of the colour].
static var me := {}


static func start() -> Dictionary:
	return {"haar": ["mat", 0], "gezicht": ["baard", 0], "hoed": ["pet", 0], "vest": ["geen", 0], "kleren": ["tuin", 0], "hond": ["mee", 0]}


static func set_all(d: Dictionary) -> void:
	me = start()
	for k in me:
		if d.has(k) and d[k] is Array and d[k].size() == 2 and WHAT[k].has(d[k][0]): me[k] = [d[k][0], clampi(int(d[k][1]), 0, COLOURS[k].size() - 1)]


## Changed nothing: then you are the one from the drawings.
static func plain() -> bool:
	if me.is_empty(): return true
	var first := start()
	return first.keys().all(func(k): return k == "hond" or me.get(k) == first[k])


## [parts, colours, plaid, print]. wet: for behind the boat, so no overalls and never without a vest.
static func parts(wet: bool) -> Array:
	if me.is_empty(): me = start()
	var hair: String = me.haar[0]
	var hat: String = me.hoed[0]
	var vest: String = me.vest[0]
	var wear: String = me.kleren[0]
	if wet:
		if vest == "geen": vest = "vest"
		if wear == "tuin": wear = "short"
	var out: Array = []
	var bare := hat == "bloot"
	match hair:
		"mat": out.append_array(["mullet", "crop"] if bare else ["mullet"])
		"kort": out.append("crop" if bare else "hair")
		"lang": out.append("long")
		"krul": out.append("krul" if bare else "krulrand")
		"staart": out.append("staart")
	if not bare: out.append({"pet": "cap", "stro": "straw", "schipper": "schipper", "muts": "muts"}[hat])
	match str(me.gezicht[0]):
		"baard": out.append_array(["shades", "beard"])
		"baard2": out.append_array(["eyes", "beard"])
		"snor": out.append_array(["shades", "snor"])
		"snor2": out.append_array(["eyes", "snor"])
		"bril": out.append("shades")
		"glad": out.append("eyes")
	out.append("fists")
	match wear:
		"tuin": out.append_array(["belt", "sleeves", "trousers", "boots", "bib"])
		"slip": out.append_array(["bare", "slip", "calves", "feet"])
		"hawaii": out.append_array(["sleeves", "shorts", "calves", "sneakers"])
		_: out.append_array(["bare", "shorts", "calves", "feet"])
	if vest != "geen": out.append({"vest": "vest", "blok": "blok"}[vest])
	var c: Color = CLOTHES[me.kleren[1]]
	var skin: Color = SKIN[me.gezicht[1]]
	var ink := {0: skin, 4: HAIR[me.haar[1]], 5: HATS[me.hoed[1]], 8: VESTS[me.vest[1]]}
	# With a vest or without: a bare chest has the colour of your skin.
	if wear == "tuin": ink[2] = c
	elif wear == "hawaii":
		ink[1] = c
		ink[2] = Color(0.82, 0.76, 0.62)
		ink[3] = Color(0.92, 0.90, 0.86)
	else:
		ink[2] = c
		ink[1] = skin if not wet else Color(0.13, 0.14, 0.16)
	if hat == "schipper": ink[5] = Color(0.88, 0.68, 0.20)
	return [out, ink, wear == "tuin", {"streep": 1, "bloem": 2, "hawaii": 3}.get(wear, 0)]
