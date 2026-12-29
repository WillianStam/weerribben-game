extends RefCounted
## The real map around Belt-Schutsloot (built by mapdata/build.py) as fast lookups.
## Both the visuals and the boat physics read these. Metres: x = east, y (world z) = south.

const HASH := 32.0
const RAMP := {"l": 6.0, "w": 3.0, "h": 1.8}
## A crooked willow along the edge of a ditch: up and down again, so it works both ways.
const CROOKED := {"l": 9.0, "w": 1.9, "h": 1.45}
## Room beside a ramp, or it does not get built.
const BESIDE := 6.0
const LOG_TOP := 0.7
const DECK_LOW := 0.9
## Fallen trees over the water. Free height at places from -1 (left bank) to 1 (right bank), for the arch and the broken one.
const TRUNK := [[[-1.0, 2.0], [-0.7, 2.42], [0.7, 2.42], [1.0, 2.0]], [[-1.0, 3.8], [-0.4, 3.4], [0.0, 2.75], [0.24, 2.1], [0.55, 1.0], [0.85, 0.0], [1.3, -0.6]]]
## Bridges that stop most boats: whole metres of their middle -> height of the deck.
static var low := {}
const HEAD := 1.80        # how far whoever steers sticks out above the boat, ducking
## Where the wind blows to, for everybody who sails.
const WIND := Vector2(0.86, 0.50)
const FIT_UNDER := 2.0   # a bridge with a lower deck stops the boat
const GATE_STEP := 60

## village.py packs with deflate, slim.py packs smaller with zstd: both can be read.
static func unpack(data: PackedByteArray, size: int) -> PackedByteArray:
	return data.decompress(size, FileAccess.COMPRESSION_ZSTD if data.slice(0, 4).hex_encode() == "28b52ffd" else FileAccess.COMPRESSION_DEFLATE)


## One mesh from village.bin and the like, h: name, x, z, how many corners, how many numbers in the list of triangles.
static func mesh(raw: PackedByteArray, at: int, h: Array) -> ArrayMesh:
	var n := int(h[3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
	arr[Mesh.ARRAY_NORMAL] = raw.slice(at + n * 12, at + n * 24).to_vector3_array()
	arr[Mesh.ARRAY_TEX_UV] = raw.slice(at + n * 24, at + n * 32).to_vector2_array()
	arr[Mesh.ARRAY_COLOR] = raw.slice(at + n * 32, at + n * 48).to_color_array()
	arr[Mesh.ARRAY_INDEX] = raw.slice(at + n * 48, at + n * 48 + int(h[4]) * 4).to_int32_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


const FILES := ["map.json", "tiles.bin", "cover.bin", "nav.bin", "village.json", "village.bin", "ground.jpg", "minimap.png"]
## The places you can sail. The first one is part of the game; the others are fetched when you go there.
const PLACES := {"belt": {"name": "Belt-Schutsloot", "folder": "map"}, "giethoorn": {"name": "Giethoorn", "folder": "giethoorn", "files": FILES, "size": 4090},
	"beulaker": {"name": "Beulakerwijde", "folder": "beulaker", "files": FILES, "size": 1392},
	"zwartsluis": {"name": "Zwartsluis", "folder": "zwartsluis", "files": FILES, "size": 6758},
	"kalenberg": {"name": "Kalenberg", "folder": "kalenberg", "files": FILES, "size": 3720}}
static var place := "belt"
## Files that came over the internet: place -> name -> bytes. They stay, so that sailing back goes at once.
static var cargo := {}
## What to do after arriving, and what to take along from the scene before.
static var errand: Array = []
static var luggage := {}

static var ready := false
static var origin: Vector2
static var size: Vector2
static var cell := 2.0
static var nx := 0
static var nz := 0
static var bytes: PackedByteArray
static var image: Image
static var land: Image          # standing reed, garden, meadow, mown reed land
static var land_bytes: PackedByteArray
static var houses: Array = []   # x, z, yaw, width, length
static var bridges: Array = []  # x, z, yaw of the road, length, width, height of the deck, kind
static var village: Dictionary = {}  # everything mapdata/village.py made: see that file
static var trees: Array = []     # x, z, height
static var ramps: Array = []    # p, d
static var crooked: Array = []
static var logs: Array = []     # x, z, yaw of travel, half length
static var real: Array = []     # what really stands there: kind, x, z, yaw, text; see mapdata/real.py
static var trunks: Array = []   # x, z, yaw of travel, half the water, kind
static var route := PackedVector2Array()
static var circuit := PackedVector2Array()  # lap for the boat that pulls the plank
static var gates: Array = []    # p, d, half, i
## The race of today, when that is on: its own gates and the way along them. See daily.gd.
static var course: Array = []
static var way := PackedVector2Array()
static var _near := {}
## Drawbridges that are open now.
static var raised := {}
## Drawbridges whose bell is ringing: everybody off.
static var ringing := {}


static func marks() -> Array:
	return gates if course.is_empty() else course


static func home() -> bool:
	return place == "belt"


## The slipway in the village at home, see helling.gd: where the water begins there, and which way it is.
const SLIP := {"belt": [Vector2(511.0, 713.0), Vector2(0.91, -0.42)]}
## Is this on the yard or the slab? Nothing grows there.
static func paved(p: Vector2) -> bool:
	if not SLIP.has(place): return false
	var to: Vector2 = p - SLIP[place][0]
	var s: float = to.dot(SLIP[place][1])
	var u := absf(to.cross(SLIP[place][1]))
	return s > -33.5 and s < -3.4 and u < 8.8 or s >= -3.4 and s < 7.0 and u < 4.8


static func file(name: String) -> PackedByteArray:
	if not home() and cargo.has(place) and cargo[place].has(name): return cargo[place][name]
	return FileAccess.get_file_as_bytes("res://%s/%s" % [PLACES[place].folder, name])


static func picture(name: String) -> Texture2D:
	if home(): return load("res://map/" + name)
	var img := Image.new()
	if name.ends_with(".png"): img.load_png_from_buffer(file(name))
	else: img.load_jpg_from_buffer(file(name))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Is the map of this place here, or does it still have to come?
static func aboard(to: String) -> bool:
	return to == "belt" or cargo.get(to, {}).size() >= PLACES[to].files.size() or OS.get_environment("PLAATSEN") == "" and FileAccess.file_exists("res://%s/map.json" % PLACES[to].folder)


## Forget everything about the old place. The scene has to be built again after this.
static func go(to: String) -> void:
	place = to
	ready = false
	houses = []
	bridges = []
	ramps = []
	logs = []
	trunks = []
	trees = []
	gates = []
	course = []
	way = PackedVector2Array()
	route = PackedVector2Array()
	circuit = PackedVector2Array()
	village = {}
	_near = {}
	raised = {}
	ringing = {}
	swell = 1.0


static func setup() -> void:
	if ready:
		return
	ready = true
	var j: Dictionary = JSON.parse_string(file("map.json").get_string_from_utf8())
	origin = Vector2(j.min[0], j.min[1])
	size = Vector2(j.size[0], j.size[1])
	cell = j.cell
	image = Image.new()
	image.load_png_from_buffer(file("tiles.bin"))
	image.convert(Image.FORMAT_RGBA8)
	nx = image.get_width()
	nz = image.get_height()
	bytes = image.get_data()
	land = Image.new()
	land.load_png_from_buffer(file("cover.bin"))
	land.convert(Image.FORMAT_RGBA8)
	land_bytes = land.get_data()
	houses = j.houses
	bridges = j.bridges
	logs = j.logs
	trunks = j.get("trunks", [])
	real = j.get("real", [])
	for r in j.ramps:
		var q := {"p": Vector2(r[0], r[1]), "d": Vector2(r[2], r[3]).normalized()}
		if beside(q.p, q.d) >= BESIDE: ramps.append(q)
	crooked = []
	for r in j.get("crooked", []): crooked.append({"p": Vector2(r[0], r[1]), "d": Vector2(r[2], r[3]).normalized(), "side": r[4], "crooked": true})
	for p in j.route:
		route.append(Vector2(p[0], p[1]))
	for r in j.park:
		ramps.append({"p": Vector2(r[0], r[1]), "d": Vector2(r[2], r[3]).normalized(), "park": true})
	for p in j.circuit:
		circuit.append(Vector2(p[0], p[1]))
	for r in j.get("cuts", []):
		ramps.append({"p": Vector2(r[0], r[1]), "d": Vector2(r[2], r[3]).normalized(), "cut": true})
	for h in houses:
		_put("house", Vector2(h[0], h[1]), h, 12.0 + h[4] * 0.5)
	low = {}
	for b in bridges:
		_put("bridge", Vector2(b[0], b[1]), b, 6.0 + b[3] * 0.5)
		if b[5] < FIT_UNDER:
			low[Vector2i(int(b[0]), int(b[1]))] = b[5]
			_put("block", Vector2(b[0], b[1]), [b[0], b[1], b[2], b[4], b[3], b[5] - 0.35], 6.0 + b[3] * 0.5)
	village = JSON.parse_string(file("village.json").get_string_from_utf8())
	for b in village.blocks:
		_put("block", Vector2(b[0], b[1]), b, 4.0 + b[4] * 0.5)
	for c in village.get("chalets", []): _put("block", Vector2(c[0], c[1]), [c[0], c[1], c[2], c[3], c[4], 2.6], 4.0 + c[4] * 0.5)
	for r in ramps + crooked:
		_put("ramp", r.p, r, 8.0)
	for l in logs:
		_put("log", Vector2(l[0], l[1]), l, 12.0)
	for l in trunks:
		_put("trunk", Vector2(l[0], l[1]), l, 12.0)
	var i := 10
	while i < route.size() - GATE_STEP / 2:
		var d := (route[(i + 2) % route.size()] - route[i - 2]).normalized()
		gates.append({"p": route[i], "d": d, "half": clampf(-water_distance(route[i]) - 0.6, 3.2, 6.0), "i": i})
		i += GATE_STEP


static func _put(kind: String, at: Vector2, what, reach: float) -> void:
	for x in range(floori((at.x - reach) / HASH), floori((at.x + reach) / HASH) + 1):
		for z in range(floori((at.y - reach) / HASH), floori((at.y + reach) / HASH) + 1):
			var key := Vector2i(x, z)
			if not _near.has(key):
				_near[key] = {"house": [], "bridge": [], "ramp": [], "log": [], "trunk": [], "block": []}
			_near[key][kind].append(what)


static func near(p: Vector2, kind: String) -> Array:
	var c = _near.get(Vector2i(floori(p.x / HASH), floori(p.y / HASH)))
	return c[kind] if c else []


## A ramp that comes and goes: in front of a blockade.
static func lay_ramp(r: Dictionary) -> void:
	_put("ramp", r.p, r, 8.0)


static func take_ramp(r: Dictionary) -> void:
	for key in _near: _near[key].ramp.erase(r)


## Bilinear lookup. Channels: 0 water distance, 1 road distance, 2 forest, 3 reeds.
static func _sample(p: Vector2, ch: int) -> float:
	var x := clampf((p.x - origin.x) / cell, 0.0, nx - 1.001)
	var z := clampf((p.y - origin.y) / cell, 0.0, nz - 1.001)
	var i := int(x)
	var j := int(z)
	var fx := x - i
	var fz := z - j
	var a := (j * nx + i) * 4 + ch
	var b := a + nx * 4
	return lerpf(lerpf(bytes[a], bytes[a + 4], fx), lerpf(bytes[b], bytes[b + 4], fx), fz)


## Below zero is water: minus the distance to the bank, up to 16 m.
static func water_distance(p: Vector2) -> float:
	return (_sample(p, 0) - 128.0) / 8.0


static func road_distance(p: Vector2) -> float:
	return (_sample(p, 1) - 128.0) / 8.0


static func forest(p: Vector2) -> float:
	return _sample(p, 2) / 255.0


## What grows on the land, 0..1. Channels: 0 standing reed, 1 garden, 2 meadow, 3 mown reed land.
static func cover(p: Vector2, ch: int) -> float:
	var i := clampi(int((p.x - origin.x) / cell + 0.5), 0, nx - 1)
	var j := clampi(int((p.y - origin.y) / cell + 0.5), 0, nz - 1)
	return land_bytes[(j * nx + i) * 4 + ch] / 255.0


static func reeds(p: Vector2) -> bool:
	return _sample(p, 3) > 150.0


## The skating rink in winter: p, d (its long side), half, y. Empty when there is none.
static var rink := {}
static func icy(p: Vector2, more := 0.0) -> bool:
	if rink.is_empty(): return false
	var r: Vector2 = p - rink.p
	var h: Vector2 = rink.half + Vector2(more, more)
	return pow(absf(r.dot(rink.d) / h.x), 3.0) + pow(absf(r.cross(rink.d) / h.y), 3.0) < 1.0


## Direction in which the bank gets closer.
static func to_bank(p: Vector2) -> Vector2:
	return Vector2(
		water_distance(p + Vector2(1.5, 0)) - water_distance(p - Vector2(1.5, 0)),
		water_distance(p + Vector2(0, 1.5)) - water_distance(p - Vector2(0, 1.5))).normalized()


static func ground(p: Vector2) -> float:
	var d := water_distance(p)
	if d < 0.0:
		return maxf(-1.5, d * 0.75)
	return 0.38 * smoothstep(0.0, 3.5, d) + 0.22 * smoothstep(1.5, -0.5, road_distance(p))


## Small waves in the ditches, larger ones on the open lake.
## Height of the waves: 1 normally, more in a storm.
static var swell := 1.0


## The lock at Zwartsluis, see sluis.gd: middle of the north gates, the way through, and the water before it that lies lower.
const LOCK_N := Vector2(-267.75, 186.0)
const LOCK_D := Vector2(0.1636, 0.9865)
const LOCK_LONG := 33.0
const LOCK_LOW := -0.65
static var lock_level := LOCK_LOW


## How far the still water stands above or below the rest. The same sums as in the shader LOOKUP of world.gd.
static func level(p: Vector2) -> float:
	var r := p - LOCK_N
	var a := r.dot(LOCK_D)
	if a < -92.0 or a > LOCK_LONG: return 0.0
	var off := absf(r.cross(LOCK_D))
	if a > 0.0: return lock_level if off < 6.0 else 0.0
	return LOCK_LOW * smoothstep(-92.0, -30.0, a) * (1.0 - smoothstep(45.0, 60.0, off))


static func wave(p: Vector2, t: float, d := 99.0) -> float:
	var amp := 0.45 + 1.15 * clampf(-(water_distance(p) if d > 90.0 else d) / 16.0, 0.0, 1.0)
	var h := swell * amp * (0.10 * sin(p.x * 0.35 + t * 1.3) + 0.08 * sin(p.y * 0.45 - t * 1.7 + p.x * 0.1))
	if place == "zwartsluis": h += level(p)
	return h + big(p, t, amp) if swell > 1.0 else h


## The real thing: rollers on the lakes in a storm. The same sums as in the shader LOOKUP of world.gd.
static func big(p: Vector2, t: float, amp: float) -> float:
	var open := smoothstep(1.26, 1.60, amp) * (swell - 1.0) / 0.9
	if open <= 0.0: return 0.0
	return open * (0.62 * sin(p.x * 0.22 + p.y * 0.10 + t * 1.6) + 0.34 * sin(p.y * 0.27 - p.x * 0.12 + t * 2.0) + 0.16 * sin(p.x * 0.41 - p.y * 0.30 + t * 2.7))


## 1 in the middle of a lake in a storm, 0 where it is quiet.
static func rough(p: Vector2) -> float:
	return smoothstep(11.0, 16.0, -water_distance(p)) * (swell - 1.0) / 0.9 if swell > 1.0 else 0.0


## Water to the side of a ramp, on its roomiest side, from the middle of it.
static func beside(p: Vector2, d: Vector2) -> float:
	var most := 0.0
	for side in [-1.0, 1.0]:
		var k := 0.0
		while k < 12.0 and water_distance(p + Vector2(-d.y, d.x) * side * (k + 0.5)) < -0.3: k += 0.5
		most = maxf(most, k)
	return most


static func ramp(p: Vector2) -> float:
	for r in near(p, "ramp"):
		var rel: Vector2 = p - r.p
		if r.has("crooked"):
			var far: float = absf(rel.dot(r.d)) / (CROOKED.l * 0.5)
			if far < 1.0 and absf(rel.cross(r.d)) < CROOKED.w * 0.5: return CROOKED.h * (1.0 - pow(far, 1.2))
			continue
		var along: float = rel.dot(r.d) + RAMP.l * 0.5
		if along >= 0.0 and along <= RAMP.l and absf(rel.cross(r.d)) < RAMP.w * 0.5:
			return RAMP.h * along / RAMP.l
	return -10.0


static func bridge_at(p: Vector2) -> Array:
	for b in near(p, "bridge"):
		var rel := p - Vector2(b[0], b[1])
		var d := Vector2(sin(b[2]), cos(b[2]))
		if absf(rel.dot(d)) < b[3] * 0.5 and absf(rel.cross(d)) < b[4] * 0.5 + 0.4:
			if not raised.is_empty() and raised.has(Vector2i(int(b[0]), int(b[1]))): return []
			return b
	return []


## Free height under a fallen tree, side: metres to the right of its middle.
static func headroom(l: Array, side: float) -> float:
	var u := side / float(l[3])
	var line: Array = TRUNK[int(l[4])]
	if u <= line[0][0]: return line[0][1]
	for k in range(1, line.size()):
		if u < line[k][0]: return lerpf(line[k - 1][1], line[k][1], (u - line[k - 1][0]) / (line[k][0] - line[k - 1][0]))
	return line[-1][1]


## The tree that was passed between two places: [tree, metres to the right of its middle], or empty.
static func passed(before: Vector2, now: Vector2) -> Array:
	for l in near(now, "trunk"):
		var at := Vector2(l[0], l[1])
		var d := Vector2(-sin(l[2]), -cos(l[2]))
		if ((before - at).dot(d) < 0.0) == ((now - at).dot(d) < 0.0): continue
		var side := d.cross(now - at)
		if absf(side) < l[3] + 1.5: return [l, side]
	return []


## 0..1: how much there is right above, just ahead of or behind this place: a tree or a bridge.
static func roof(p: Vector2, way: Vector2) -> float:
	var most := 0.0
	for l in near(p, "trunk"):
		var rel := Vector2(l[0], l[1]) - p
		if absf(rel.cross(way)) < l[3] + 2.0: most = maxf(most, 1.0 - smoothstep(3.0, 11.0, absf(rel.dot(way) - 1.0)))
	for b in near(p, "bridge"):
		if b[5] < FIT_UNDER or b[5] > 4.0 or not raised.is_empty() and raised.has(Vector2i(int(b[0]), int(b[1]))): continue
		var rel := Vector2(b[0], b[1]) - p
		if absf(rel.cross(way)) < b[3] * 0.5: most = maxf(most, 1.0 - smoothstep(b[4] * 0.5 + 2.0, b[4] * 0.5 + 10.0, absf(rel.dot(way) - 1.0)))
	return most


## For the camera itself: how high it may hang here without sticking into a bridge you sail under. Goes up gently beside it.
static func below(p: Vector2) -> float:
	var most := INF
	for b in near(p, "bridge"):
		if b[5] < FIT_UNDER or b[5] > 4.0 or not raised.is_empty() and raised.has(Vector2i(int(b[0]), int(b[1]))): continue
		var rel := p - Vector2(b[0], b[1])
		var u := Vector2(sin(b[2]), cos(b[2]))
		var off := Vector2(maxf(0.0, absf(rel.dot(u)) - b[3] * 0.5), maxf(0.0, absf(rel.cross(u)) - b[4] * 0.5 - 0.5)).length()
		most = minf(most, b[5] - 0.75 + 0.55 * off)
	return most


## The same for the low bridges that this boat just fits under: 1 is flat on your back.
static func lying(p: Vector2, way: Vector2, high: float, top := FIT_UNDER) -> float:
	var most := 0.0
	for b in near(p, "bridge"):
		if b[5] >= top or b[5] < high: continue
		var rel := Vector2(b[0], b[1]) - p
		if absf(rel.cross(way)) < b[3] * 0.5: most = maxf(most, 1.0 - smoothstep(b[4] * 0.5 + 2.5, b[4] * 0.5 + 8.0, absf(rel.dot(way) - 0.5)))
	return most


static func nearest_route(p: Vector2, guess := -1) -> int:
	var best := 0
	var len := INF
	var n := route.size()
	for k in (range(guess - 15, guess + 25) if guess >= 0 else range(n)):
		var i := posmod(k, n)
		var d := p.distance_squared_to(route[i])
		if d < len:
			len = d
			best = i
	return best if guess < 0 or len < 900.0 else nearest_route(p)
