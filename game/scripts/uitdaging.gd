extends RefCounted
## A race in a link: which course, which boat, how fast, the name on the stern and the way it sailed, once a second.
## Somebody else opens it and sails against your ghost. There is no server: everything is in the link itself, a few hundred characters.
## What comes in is from outside, so nothing in it is believed before it has been looked at.

const Map = preload("res://scripts/map.gd")
const Naam = preload("res://scripts/naam.gd")
const Ghost = preload("res://scripts/ghost.gd")
const MARK := 1
const FINE := 0.3          # metres per step of the way
## Only ever add at the end: old links point at these places.
const TRACKS := ["dag", "rond", "dorp", "wijde", "riet", "giet", "gracht", "meer", "sluis", "petgat", "eigen"]
const KINDS := ["boat", "fluister", "punter", "zwaan", "visser", "console", "sloep", "rubber", "ton", "koffer", "ski", "moeras", "speed", "kanadees", "jol"]
const LONGEST := 420.0
const RUN := 2             # the other kind: points behind the boat
const OWN := 3             # a race on a course that somebody laid out, course and all
const SPOTS := ["belt", "kalenberg", "giethoorn", "beulaker", "zwartsluis"]
const PLACES := ["belt", "kalenberg", "giethoorn"]
const BOARDS := ["plank", "kneeboard", "wakeboard", "band", "deur", "surf"]
const MOST := 2000000
const THINGS := {"plank": "het plankje", "kneeboard": "het kneeboard", "wakeboard": "het wakeboard", "band": "de trekkerband", "deur": "de voordeur", "surf": "de golf, zonder touw"}


## run: track, day, kind, time, name, frames (as the ghost keeps them: x, y, z, yaw, ten times a second).
static func pack(run: Dictionary) -> String:
	var name: PackedByteArray = Naam.clean(run.name).to_utf8_buffer()
	var own: bool = run.track == "eigen"
	var b := PackedByteArray([OWN if own else MARK, TRACKS.find(run.track), 0, 0, 0, 0, 0, 0, name.size()])
	if own:
		b[2] = SPOTS.find(run.place)
		b[3] = run.pts.size()
	else: b.encode_u16(2, run.day)
	b[4] = KINDS.find(run.kind)
	var ms := int(round(run.time * 1000.0))
	b[5] = ms & 255
	b[6] = ms >> 8 & 255
	b[7] = ms >> 16 & 255
	b.append_array(name)
	if own: _course(b, run.pts)
	var f: PackedFloat32Array = run.frames
	var at := func(sec: float) -> Vector2:
		var i := mini(int(round(sec / Ghost.STEP)), f.size() / 4 - 1) * 4
		return Vector2(f[i], f[i + 2])
	var here: Vector2 = at.call(0.0)
	var x := roundi(here.x / FINE)
	var z := roundi(here.y / FINE)
	var first := PackedByteArray([0, 0, 0, 0])
	first.encode_s16(0, x)
	first.encode_s16(2, z)
	b.append_array(first)
	for s in range(1, ceili(run.time) + 1):
		var p: Vector2 = at.call(minf(s, run.time))
		var dx := clampi(roundi(p.x / FINE) - x, -127, 127)
		var dz := clampi(roundi(p.y / FINE) - z, -127, 127)
		x += dx
		z += dz
		b.append(dx & 255)
		b.append(dz & 255)
	b.append(_sum(b))
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")


## The points of the course: the first one whole, the others as steps.
static func _course(b: PackedByteArray, pts: PackedVector2Array) -> void:
	var was := Vector2i((pts[0] / FINE).round())
	var first := PackedByteArray([0, 0, 0, 0])
	first.encode_s16(0, was.x)
	first.encode_s16(2, was.y)
	b.append_array(first)
	for p in pts.slice(1):
		var to := (Vector2i((p / FINE).round()) - was).clamp(Vector2i(-127, -127), Vector2i(127, 127))
		was += to
		b.append(to.x & 255)
		b.append(to.y & 255)


## A trick run has no ghost, only a number to beat. run: place, board, score, name.
static func pack_run(run: Dictionary) -> String:
	var name: PackedByteArray = Naam.clean(run.name).to_utf8_buffer()
	var b := PackedByteArray([RUN, PLACES.find(run.place), BOARDS.find(run.board), 0, 0, 0, 0, name.size()])
	b.encode_u32(3, clampi(run.score, 0, MOST))
	b.append_array(name)
	b.append(_sum(b))
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")


static func _run_of(b: PackedByteArray) -> Dictionary:
	if b.size() < 9 or b[1] >= PLACES.size() or b[2] >= BOARDS.size() or b[7] > 48 or b.size() != 9 + b[7] or b[b.size() - 1] != _sum(b.slice(0, -1)): return {}
	var score := b.decode_u32(3)
	if score < 10 or score > MOST: return {}
	var name := Naam.clean(b.slice(8, 8 + b[7]).get_string_from_utf8())
	return {"place": PLACES[b[1]], "board": BOARDS[b[2]], "score": score, "name": name if name != "" else "Naamloos"}


## Empty when it is not one of ours, or when somebody has been at it.
static func unpack(code: String) -> Dictionary:
	if code.length() < 12 or code.length() > 2000: return {}
	for c in code:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c in "-_"): return {}
	var text := code.replace("-", "+").replace("_", "/")
	while text.length() % 4: text += "="
	var b := Marshalls.base64_to_raw(text)
	if b.size() > 8 and b[0] == RUN: return _run_of(b)
	if b.size() < 24 or b[0] not in [MARK, OWN] or b[1] >= TRACKS.size() or (b[0] == OWN) != (TRACKS[b[1]] == "eigen") or b[4] >= KINDS.size() or b[8] > 48 or b[b.size() - 1] != _sum(b.slice(0, -1)): return {}
	var time := (b[5] | b[6] << 8 | b[7] << 16) / 1000.0
	var i := 9 + b[8]
	var pts := PackedVector2Array()
	if b[0] == OWN:
		if b[2] >= SPOTS.size() or b[3] < 12 or b[3] > 230 or b.size() < i + 4 + b[3] * 2: return {}
		pts.append(Vector2(b.decode_s16(i), b.decode_s16(i + 2)))
		i += 4
		for k in b[3] - 1: pts.append(pts[-1] + Vector2(b.decode_s8(i + k * 2), b.decode_s8(i + k * 2 + 1)))
		i += (b[3] - 1) * 2
		for k in pts.size():
			pts[k] = pts[k] * FINE
			# Points on top of each other make no way.
			if k > 0 and k < pts.size() - 1 and pts[k].distance_to(pts[k - 1]) < 6.0: return {}
	if time < 5.0 or time > LONGEST or b.size() != i + 4 + ceili(time) * 2 + 1: return {}
	var way := PackedVector2Array([Vector2(b.decode_s16(i), b.decode_s16(i + 2))])
	i += 4
	while i < b.size() - 1:
		way.append(way[-1] + Vector2(b.decode_s8(i), b.decode_s8(i + 1)))
		i += 2
	for k in way.size(): way[k] *= FINE
	var name := Naam.clean(b.slice(9, 9 + b[8]).get_string_from_utf8())
	return {"track": TRACKS[b[1]], "place": SPOTS[b[2]] if b[0] == OWN else "", "pts": pts, "day": b.decode_u16(2), "kind": KINDS[b[4]], "time": time, "name": name if name != "" else "Naamloos", "frames": _smooth(way, time)}


## From once a second back to ten times, flowing through the points, the bow the way it goes.
static func _smooth(way: PackedVector2Array, time: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := way.size()
	var yaw := 0.0
	# The last piece is shorter than a second.
	var last := time - (n - 2)
	for k in ceili(time / Ghost.STEP) + 1:
		var t := minf(k * Ghost.STEP, time)
		var i := mini(int(t), n - 2)
		var w := (t - i) / (last if i == n - 2 else 1.0)
		var p := way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, n - 1)], clampf(w, 0.0, 1.0))
		if k > 0:
			var d := p - Vector2(out[-4], out[-2])
			if d.length() > 0.15: yaw = atan2(-d.x, -d.y)
		out.append_array([p.x, 0.0, p.y, yaw])
	out[3] = out[7]
	return out


static func _sum(b: PackedByteArray) -> int:
	var s := 17
	for v in b: s = (s * 31 + v) & 0xffff
	return (s ^ s >> 8) & 255


## The code out of a whole link, or out of a message around it.
static func find(text: String) -> String:
	var i := text.find("#u=")
	var code := (text.substr(i + 3) if i >= 0 else text).strip_edges()
	return code.get_slice(" ", 0).get_slice("\n", 0).get_slice("&", 0)


static func tell_run(name: String, board: String, place: String, points: int) -> String:
	return "%s haalt %d punten op %s in %s. Versla dat!" % [name, points, THINGS[board], place]


static func tell(name: String, course: String, clock: String) -> String:
	return "%s vaart %s in %s. Versla dat!" % [name, "de dagrace" if course == "Vandaag" else course, clock]
