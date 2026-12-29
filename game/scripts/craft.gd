extends RefCounted
## Everything about your boats besides how they sail: where things are fixed, how high they are, and the parts you can
## bolt onto them in the shed.

## coat: the material that gets the paint, or for boats in a single material the colour that is painted over.
## duck: the bronze duck on the bow, guest: where an officer lands, room: how far the crate slides, place: where you
## work on it, flip: upside down on the trestles (height, how far along), high: needed under a bridge with everybody flat.
## mounts: slot -> [where, how big]. outboard: there is an engine at the back to work on.
const BOATS := {
	"boat": {"coat": "paint", "duck": Vector3(0, 0.72, -1.45), "guest": Vector3(0, 0.42, -1.15), "room": 0.40, "place": "werk_schuur", "flip": [1.52, -0.25], "high": 1.0, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.62, 2.03), 1.0], "boeg": [Vector3(0, 0.90, -2.10), 0.9], "achter": [Vector3(0, 0.56, 1.72), 1.0], "dak": [Vector3(0, 0.07, 0.30), 1.0], "binnen": [Vector3(0, 0.07, 0.42), 0.85]}},
	"fluister": {"coat": Color(0.86, 0.87, 0.84), "duck": Vector3(0, 0.45, -1.4), "guest": Vector3(0, 0.10, -0.9), "room": 0.30, "place": "werk_schuur", "high": 1.0, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.52, 2.44), 0.75], "boeg": [Vector3(0, 0.74, -2.15), 0.8], "achter": [Vector3(0, 0.56, 2.15), 0.9], "dak": [Vector3(0, 0.07, 0.35), 0.95], "binnen": [Vector3(0, 0.07, 0.30), 0.75]}},
	"punter": {"coat": Color(0.16, 0.38, 0.24), "duck": Vector3(0, 0.80, -2.55), "guest": Vector3(0, 0.44, -1.9), "room": 0.30, "place": "werk_schuur", "flip": [1.44, 0.0], "high": 1.2, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.56, 2.93), 0.92], "boeg": [Vector3(0, 0.80, -2.85), 0.8], "achter": [Vector3(0, 0.55, 2.55), 0.75], "dak": [Vector3(0, 0.05, -0.10), 0.95], "binnen": [Vector3(0, 0.04, 1.02), 0.62]}},
	"kanadees": {"coat": Color(0.10, 0.34, 0.27), "duck": Vector3(0, 0.52, -1.90), "guest": Vector3(0, 0.06, 0.55), "room": 0.10, "place": "werk_schuur", "high": 1.0,
		"mounts": {"boeg": [Vector3(0, 0.60, -2.30), 0.55], "achter": [Vector3(0, 0.40, 2.28), 0.50]}},
	"jol": {"coat": Color(0.13, 0.36, 0.44), "duck": Vector3(0, 0.76, -1.95), "guest": Vector3(0, 0.44, -0.15), "room": 0.20, "place": "werk_schuur", "high": 1.0,
		"mounts": {"boeg": [Vector3(0, 0.80, -2.25), 0.70], "achter": [Vector3(0, 0.62, 2.30), 0.70]}},
	"zwaan": {"coat": Color(0.95, 0.94, 0.90), "duck": Vector3(0, 0.55, -1.05), "guest": Vector3(0, 0.12, -0.75), "room": 0.30, "place": "werk_gras", "high": 2.3, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.56, 1.92), 0.72], "dak": [Vector3(0, 0.09, 0.45), 0.95], "binnen": [Vector3(0, 0.09, -0.80), 0.55]}},
	"visser": {"coat": Color(0.20, 0.40, 0.30), "duck": Vector3(0, 0.62, -2.05), "guest": Vector3(0, 0.10, -0.3), "room": 0.30, "place": "werk_schuur", "high": 1.75, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.60, 2.68), 0.95], "boeg": [Vector3(0, 0.78, -2.35), 0.85], "achter": [Vector3(0, 0.58, 2.30), 0.95], "dak": [Vector3(0, 0.07, 0.75), 1.0]}},
	"console": {"coat": Color(0.07, 0.17, 0.33), "duck": Vector3(0, 1.05, -2.05), "guest": Vector3(0, 0.78, -1.75), "room": 0.55, "place": "werk_zaak", "high": 2.3, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.86, 2.50), 1.22], "boeg": [Vector3(0, 1.10, -2.45), 1.0], "achter": [Vector3(0, 0.80, 2.15), 1.0], "dak": [Vector3(0, 0.17, 0.25), 1.12], "binnen": [Vector3(0, 0.17, -0.98), 0.9]}},
	"rubber": {"coat": Color(0.90, 0.40, 0.08), "duck": Vector3(0, 0.80, -1.85), "guest": Vector3(0, 0.38, -1.15), "room": 0.35, "place": "werk_zaak", "high": 1.0, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.62, 2.02), 1.05], "boeg": [Vector3(0, 0.80, -2.00), 0.9], "achter": [Vector3(0, 0.62, 1.88), 0.9], "dak": [Vector3(0, 0.06, 0.20), 1.0], "binnen": [Vector3(0, 0.05, -0.35), 0.85]}},
	"sloep": {"coat": Color(0.10, 0.20, 0.33), "duck": Vector3(0, 0.84, -1.75), "guest": Vector3(0, 0.12, -1.35), "room": 0.35, "place": "werk_schuur", "high": 1.45,
		"mounts": {"motor": [Vector3(0, 0.69, 2.55), 1.0], "boeg": [Vector3(0, 1.05, -2.40), 1.0], "achter": [Vector3(0, 0.69, 2.40), 1.05], "dak": [Vector3(0, 0.11, 0.75), 1.1], "binnen": [Vector3(0, 0.11, -0.12), 0.85]}},
	"ski": {"coat": Color(0.12, 0.62, 0.56), "duck": Vector3(0, 0.62, -1.10), "guest": Vector3(0, 0.80, 0.95), "room": 0.2, "place": "werk_winkel", "high": 1.15,
		"mounts": {"boeg": [Vector3(0, 0.52, -1.28), 0.6], "achter": [Vector3(0, 0.62, 1.20), 0.62]}},
	"moeras": {"coat": Color(0.34, 0.40, 0.20), "duck": Vector3(0, 0.60, -1.95), "guest": Vector3(0, 0.52, -1.75), "room": 0.30, "place": "werk_zaak", "high": 2.3,
		"mounts": {"boeg": [Vector3(0, 0.64, -2.20), 1.0], "binnen": [Vector3(0, 0.02, -1.15), 0.95]}},
	"ton": {"coat": Color(0.66, 0.50, 0.32), "duck": Vector3(0, 0.38, -1.75), "guest": Vector3(0, 0.38, -1.4), "room": 0.75, "place": "werk_gras", "high": 1.3, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.62, 2.17), 0.95], "boeg": [Vector3(0, 0.50, -2.05), 1.0], "achter": [Vector3(0, 0.36, 1.75), 1.0], "dak": [Vector3(0, 0.36, 0.45), 1.15], "binnen": [Vector3(0, 0.36, -0.25), 1.0]}},
	"koffer": {"coat": Color(0.74, 0.55, 0.33), "duck": Vector3(-0.45, 0.38, -1.80), "guest": Vector3(0, 0.38, -1.75), "room": 0.35, "place": "werk_gras", "high": 2.45, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.62, 2.17), 0.95], "boeg": [Vector3(0, 0.50, -2.05), 1.0], "achter": [Vector3(0, 0.36, 1.85), 0.9]}},
	"speed": {"coat": Color(0.78, 0.12, 0.16), "duck": Vector3(0, 0.90, -1.9), "guest": Vector3(0, 0.88, -1.4), "room": 0.40, "place": "werk_zaak", "high": 1.2, "outboard": true,
		"mounts": {"motor": [Vector3(0, 0.70, 2.92), 1.15], "boeg": [Vector3(0, 0.84, -2.45), 0.9], "achter": [Vector3(0, 0.66, 2.30), 1.0], "dak": [Vector3(0, 0.09, 0.80), 1.05]}},
}

## Which of the four first boats it is most like: for the sound of the engine and the trick in a chase.
const LIKE := {"kanadees": "punter", "jol": "punter", "fluister": "punter", "zwaan": "boat", "visser": "boat", "sloep": "punter", "rubber": "boat", "ton": "boat", "koffer": "boat", "ski": "console", "speed": "console"}

const SLOTS := {"motor": "Motor", "boeg": "Voorop", "achter": "Achterop", "dak": "Dak", "binnen": "Binnen", "verf": "Kleur", "naam": "Naam"}
## What goes where: name, what it does, stars you need, and what changes: speed, accel, turn, grip, wake as factors,
## reeds as what is left of your speed in there, soft: how much of a blow you feel, quiet: how far they hear you, high: how far it sticks out.
const PARTS := {
	"motor": {
		"": {"name": "Gewone motor", "say": "Start bijna altijd.", "need": 0},
		"stil": {"name": "Zonnestroom", "say": "Stil. De politie heeft je later in de gaten.", "need": 0, "outboard": true, "speed": 0.95, "accel": 0.92, "quiet": 0.7},
		"opgevoerd": {"name": "Opgevoerd", "say": "Chroom, vlammen en een vage factuur.", "need": 3, "outboard": true, "speed": 1.04, "accel": 1.18, "grip": 0.92},
		"dubbel": {"name": "Tweede motor", "say": "Twee is meer dan een. Hij stuurt wel stugger.", "need": 10, "outboard": true, "speed": 1.08, "accel": 1.12, "turn": 0.90},
		"straal": {"name": "Straalmotor", "say": "Van een vliegtuig dat niemand mist.", "need": 24, "speed": 1.15, "accel": 0.82, "turn": 0.86},
	},
	"boeg": {
		"": {"name": "Niets voorop", "say": "Gewoon een punt.", "need": 0},
		"banden": {"name": "Stootbanden", "say": "Een klap kost je nog maar de helft.", "need": 0, "soft": 0.5, "accel": 0.97},
		"lamp": {"name": "Zoeklicht", "say": "Zie in het donker waar je tegenaan vaart.", "need": 4},
		"maai": {"name": "Maaibalk", "say": "Riet houdt je nauwelijks nog tegen.", "need": 8, "reeds": 0.97, "accel": 0.96},
		"hoorns": {"name": "Koeienhoorns", "say": "Berta heeft ze niet gemist.", "need": 14, "speed": 1.01, "turn": 1.03},
		"draak": {"name": "Drakenkop", "say": "De schrik van de rondvaart.", "need": 20, "high": 1.4, "speed": 1.03},
	},
	"achter": {
		"": {"name": "Niets achterop", "say": "Lekker licht.", "need": 0},
		"vlag": {"name": "Grote vlag", "say": "Zo zien ze je van ver.", "need": 0},
		"ballast": {"name": "Waterzak", "say": "Zwaar achterop: een veel hogere hekgolf.", "need": 5, "wake": 1.55, "accel": 0.88},
		"toren": {"name": "Wakeboardtoren", "say": "Je maat springt hoger, jij kunt niet meer overal onderdoor.", "need": 12, "wake": 1.2, "high": 1.75},
		"vleugel": {"name": "Vleugel", "say": "Meer grip in de bocht.", "need": 17, "grip": 1.30, "speed": 1.02},
	},
	"dak": {
		"": {"name": "Geen dak", "say": "Zon op je hoofd.", "need": 0},
		"parasol": {"name": "Parasol", "say": "Schaduw. En een zeil, als het waait.", "need": 0, "high": 2.36, "speed": 0.98},
		"lichtjes": {"name": "Lichtjes", "say": "Voor als het gezellig laat wordt.", "need": 6, "high": 1.95},
		"rieten": {"name": "Rieten dak", "say": "Een eigen huisje. Met uitzicht.", "need": 16, "high": 2.40, "speed": 0.96, "turn": 0.95},
	},
	"binnen": {
		"": {"name": "Kratje bier", "say": "Schuift gezellig mee in de bocht.", "need": 0},
		"kabouter": {"name": "Kabouter", "say": "Met hortensia. Het moet wel leuk blijven.", "need": 0},
		"bbq": {"name": "Barbecue", "say": "Vier worsten voor onderweg.", "need": 2},
		"bar": {"name": "Bar met krukken", "say": "De enige kroeg waar je overal kunt aanleggen.", "need": 9, "high": 1.18, "accel": 0.97},
		"box": {"name": "Geluidstoren", "say": "Drie boxen. De eenden weten het ook.", "need": 13, "high": 1.32, "accel": 0.97},
		"bad": {"name": "Hottub", "say": "Vierhonderd liter warm water aan boord.", "need": 22, "speed": 0.96, "accel": 0.88, "grip": 1.12, "wake": 1.2},
	},
}
## The lowest bridge on every lap is higher than this, so whatever you build you can always finish.
const TOP := 2.4

static var _greys := {}
static var _painted := {}
static var _bare := {}   # a painted mesh -> the one it was made from
static var _scene: PackedScene


## The parts that fit in this place on this boat.
static func fits(kind: String, slot: String) -> Array:
	if not BOATS[kind].mounts.has(slot): return []
	return PARTS[slot].keys().filter(func(k): return BOATS[kind].get("outboard", false) or not PARTS[slot][k].get("outboard", false))


## Only what still fits: whoever changes boats keeps the rest for later.
static func clean(kind: String, on: Dictionary) -> Dictionary:
	var out := {}
	for slot in on:
		if on[slot] != "" and PARTS.has(slot) and fits(kind, slot).has(on[slot]): out[slot] = on[slot]
	return out


## How the boat sails with these parts on it.
static func tuned(kind: String, base: Dictionary, on: Dictionary) -> Dictionary:
	var t := base.duplicate()
	t.high = high(kind, on)
	for slot in clean(kind, on):
		var p: Dictionary = PARTS[slot][on[slot]]
		t.cruise *= p.get("speed", 1.0)
		t.flow *= p.get("speed", 1.0)
		for k in ["accel", "turn", "grip", "wake"]: t[k] *= p.get(k, 1.0)
		if p.has("reeds"): t.reeds = maxf(t.reeds, p.reeds)
		for k in ["soft", "quiet"]:
			if p.has(k): t[k] = p[k]
	return t


static func high(kind: String, on: Dictionary) -> float:
	var h: float = BOATS[kind].high
	for slot in clean(kind, on):
		var p: Dictionary = PARTS[slot][on[slot]]
		if p.has("high"): h = maxf(h, BOATS[kind].mounts[slot][0].y + p.high * BOATS[kind].mounts[slot][1])
	return minf(h, TOP)


## Three bars, speed, steering and drift, as far as these parts change them.
static func bars(base: Array, type: Dictionary, now: Dictionary) -> Array:
	return [clampf(base[0] + (now.cruise / type.cruise - 1.0) * 2.4, 0.05, 1.0), clampf(base[1] + (now.turn / type.turn - 1.0) * 1.6, 0.05, 1.0), clampf(base[2] - (now.grip / type.grip - 1.0) * 0.8, 0.05, 1.0)]


## Bolts the parts onto a model. motor: the engine of the model, for whatever turns along with it.
static func build(m: Node3D, kind: String, on: Dictionary) -> void:
	on = clean(kind, on)
	if on.is_empty(): return
	if not _scene: _scene = load("res://models/onderdelen.glb")
	var all := _scene.instantiate()
	for slot in on:
		var at: Array = BOATS[kind].mounts[slot]
		var motor := m.find_child("motor*", true, false) as Node3D
		if on[slot] == "dubbel":
			if not motor: continue
			var twin := motor.duplicate()
			for c in twin.get_children(): c.free()
			motor.add_child(twin)
			twin.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.94), Vector3(-0.44 * at[1], 0.0, 0.0))
			continue
		var part := all.find_child("deel_" + on[slot], true, false) as Node3D
		if not part: continue
		part.get_parent().remove_child(part)
		part.owner = null
		if slot == "motor" and motor and on[slot] != "straal":
			motor.add_child(part)
			part.transform = Transform3D(Basis.from_scale(Vector3.ONE * at[1]), Vector3.ZERO)
		else:
			m.add_child(part)
			var where: Vector3 = at[0]
			if on[slot] == "straal" and motor: where += Vector3(0.40 * at[1], 0.0, -0.18)
			part.transform = Transform3D(Basis.from_scale(Vector3.ONE * at[1]), where)
		part.name = "deel_" + slot
		if slot == "binnen":
			for c in m.find_children("krat*", "", true, false): c.visible = false
	all.free()


## Paints a boat. With a texture the brush strokes and chips stay, only the colour changes; in a boat of a single
## material the corners that have the old colour get the new one.
static func paint(m: Node3D, kind: String, c: Color) -> void:
	var old_coat = BOATS[kind].coat if BOATS.has(kind) else ""
	for g in m.find_children("*", "MeshInstance3D", true, false):
		if str(g.name).begins_with("deel_"): continue
		if old_coat is Color: _corners(g, old_coat, c)
		else: _strokes(g, old_coat, c)


static func _corners(g: MeshInstance3D, from: Color, to: Color) -> void:
	# A second coat goes over the boat as it came from the yard, not over the first one.
	if _bare.has(g.mesh): g.mesh = _bare[g.mesh]
	var key := [g.mesh.get_rid(), to]
	if not _painted.has(key):
		var was := Vector3(from.r, from.g, from.b)
		var fresh := ArrayMesh.new()
		for i in g.mesh.get_surface_count():
			var a: Array = g.mesh.surface_get_arrays(i)
			var mat := g.mesh.surface_get_material(i)
			if mat and mat.resource_name == "flat":
				var cols: PackedColorArray = a[Mesh.ARRAY_COLOR]
				# The corners of the coat carry a 1 in their UV. What is darker there than the coat lies in the shade: that stays.
				var on: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				for k in cols.size():
					if on[k].x < 0.5: continue
					var shade := minf(1.0, Vector3(cols[k].r, cols[k].g, cols[k].b).dot(was) / was.length_squared())
					cols[k] = Color(to.r * shade, to.g * shade, to.b * shade)
				a[Mesh.ARRAY_COLOR] = cols
			fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			fresh.surface_set_material(i, g.mesh.surface_get_material(i))
		# The old mesh is kept as well: its number must not go to another one.
		_painted[key] = [fresh, g.mesh]
		_bare[fresh] = g.mesh
		if _painted.size() > 24:
			var last: Array = _painted.keys()[0]
			_bare.erase(_painted[last][0])
			_painted.erase(last)
		g.mesh = fresh
	else: g.mesh = _painted[key][0]


static func _strokes(g: MeshInstance3D, part: String, c: Color) -> void:
	for i in g.mesh.get_surface_count():
		var old: Material = g.mesh.surface_get_material(i)
		if not old or old.resource_name != part: continue
		var fresh: StandardMaterial3D = old.duplicate()
		fresh.albedo_color = c
		if _greys.has(old):
			fresh.albedo_texture = _greys[old]
			g.set_surface_override_material(i, fresh)
			continue
		if fresh.albedo_texture:
			var img: Image = fresh.albedo_texture.get_image()
			if img and img.is_compressed(): img.decompress()
			if img and not img.is_compressed():
				img.convert(Image.FORMAT_RGB8)
				img.clear_mipmaps()
				var b := img.get_data()
				var light := PackedByteArray()
				light.resize(b.size() / 3)
				for k in light.size(): light[k] = mini(255, int((b[k * 3] * 0.3 + b[k * 3 + 1] * 0.5 + b[k * 3 + 2] * 0.2) * 2.9))
				var grey := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_L8, light)
				grey.generate_mipmaps()
				fresh.albedo_texture = ImageTexture.create_from_image(grey)
			else: fresh.albedo_texture = null
		_greys[old] = fresh.albedo_texture
		g.set_surface_override_material(i, fresh)


static var _slimmed := {}
static var _plain := {}
## Every colour of a boat was a separate thing to draw, twice with its shadow. All plain colours of a part go into one
## mesh with the colour in the corners; wood with a picture on it stays as it is, and so does the coat of paint.
## kind: whose coat must stay apart to be painted later; empty for boats that keep their colour.
static func slim(m: Node3D, kind := "") -> void:
	var coat: String = BOATS[kind].coat if BOATS.has(kind) and BOATS[kind].coat is String else ""
	for g in m.find_children("*", "MeshInstance3D", true, false):
		# What lies on board has no shadow of its own that anybody would miss.
		if g.get_aabb().get_longest_axis_size() < 0.7: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The flag gets its own waving colours, one for every surface.
		if g.mesh.get_surface_count() < 2 or str(g.name).begins_with("flag") or str(g.get_parent().name).begins_with("flag"): continue
		var key := [g.mesh.get_rid(), coat]
		if not _slimmed.has(key): _slimmed[key] = _one(g.mesh, coat)
		var made: Array = _slimmed[key]
		var over := {}
		for i in made[1].size():
			var had: Material = g.get_surface_override_material(made[1][i])
			if had: over[i] = had
		for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, null)
		g.mesh = made[0]
		for i in over: g.set_surface_override_material(i, over[i])


## [the new mesh, which old surfaces come first in it, the old mesh]
static func _one(old: Mesh, coat: String) -> Array:
	var keep := []
	var groups := {}
	for i in old.get_surface_count():
		var mat := old.surface_get_material(i) as StandardMaterial3D
		if not mat or mat.resource_name in [coat, "flat"] or mat.albedo_texture or mat.normal_texture or mat.emission_enabled or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			keep.append(i)
			continue
		var sort := [mat.metallic > 0.4, mat.roughness < 0.4, mat.cull_mode]
		if not groups.has(sort): groups[sort] = []
		groups[sort].append(i)
	var fresh := ArrayMesh.new()
	for i in keep:
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, old.surface_get_arrays(i))
		fresh.surface_set_material(fresh.get_surface_count() - 1, old.surface_get_material(i))
	for sort in groups:
		var at := PackedVector3Array()
		var up := PackedVector3Array()
		var ink := PackedColorArray()
		var order := PackedInt32Array()
		for i in groups[sort]:
			var a: Array = old.surface_get_arrays(i)
			var mat: StandardMaterial3D = old.surface_get_material(i)
			var c := mat.albedo_color
			var base := at.size()
			at.append_array(a[Mesh.ARRAY_VERTEX])
			up.append_array(a[Mesh.ARRAY_NORMAL])
			var own = a[Mesh.ARRAY_COLOR] if mat.vertex_color_use_as_albedo else null
			for k in a[Mesh.ARRAY_VERTEX].size(): ink.append(c * own[k] if own else c)
			if a[Mesh.ARRAY_INDEX]:
				for k in a[Mesh.ARRAY_INDEX]: order.append(base + k)
			else:
				for k in a[Mesh.ARRAY_VERTEX].size(): order.append(base + k)
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = at
		all[Mesh.ARRAY_NORMAL] = up
		all[Mesh.ARRAY_COLOR] = ink
		all[Mesh.ARRAY_INDEX] = order
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		if not _plain.has(sort):
			var p := StandardMaterial3D.new()
			p.vertex_color_use_as_albedo = true
			p.vertex_color_is_srgb = true
			p.metallic = 0.7 if sort[0] else 0.0
			p.roughness = 0.22 if sort[1] else 0.62
			if not sort[0] and not sort[1]: p.metallic_specular = 0.2      # as in tests/import_mat.gd
			p.cull_mode = sort[2]
			_plain[sort] = p
		fresh.surface_set_material(fresh.get_surface_count() - 1, _plain[sort])
	return [fresh, keep, old]
