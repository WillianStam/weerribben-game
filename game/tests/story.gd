extends SceneTree
## Plays every job with the automatic skipper: each must be possible, and the stars must be spread sensibly.
## Run: godot --headless --path game -s tests/story.gd  (JOBS=0,3,5 plays only those)
const Map = preload("res://scripts/map.gd")
const Boat = preload("res://scripts/boat.gd")
const Pilot = preload("res://tests/pilot.gd")
const DT := 1.0 / 60.0
var bad := 0
var main: Node
var end := []


func _init() -> void:
	_run.call_deferred()


## DUIM=1: the same skipper with real thumbs, a quarter of a second late and only a soft or a sharp turn.
var _hand: Array = []
var _turned := 0.0
func _slow_hand(steer: float) -> float:
	# People see the boat turning and let go in time.
	steer += angle_difference(_turned, main.boat.vel_yaw) / DT * 0.45
	_turned = main.boat.vel_yaw
	_hand.append(signf(steer) * (1.0 if absf(steer) > 0.62 else 0.45 if absf(steer) > 0.16 else 0.0))
	return _hand.pop_front() if _hand.size() > 15 else 0.0


func check(ok: bool, text: String) -> void:
	if not ok: bad += 1
	print("OK    " if ok else "FOUT  ", text)


func job(i: int) -> Dictionary:
	# KEER=3: as it is after three lost tries.
	if OS.has_environment("KEER"): main.story.tries[i] = int(OS.get_environment("KEER"))
	main.play_job(i, false)
	main.set_physics_process(false)
	if main.story.job.type == "kalender": return _calendar()
	if main.story.job.type in ["zeil", "buut"]: return _out_there()
	main.countdown = 0.0
	main.story.go()
	var j: Dictionary = main.story.job
	for f in main.story._folk:
		if Map.water_distance(f.p) < 0.5:
			bad += 1
			print("FOUT klant staat in het water: ", j.name, " ", f.p.round())
	var boat = main.boat
	end = []
	var p := Pilot.new()
	p.at = main.route_at
	var falls := [0]
	var fall := func(w):
		falls[0] += 1
		if OS.has_environment("LOG"): print("      klap: %s op plek %d, %s, over land %s" % [w, main.route_at, boat.pos.round(), boat.on_land])
	boat.crashed.connect(fall)
	# The whole job runs within one frame here, so what the game puts off until the next one has to be said at once.
	var told := func(kind, _points): main.beside.saw(kind)
	if j.type == "sloot": boat.event.connect(told)
	var steps := 0
	var place := 0
	for k in 60 * (600 if j.type in ["steek", "sloot"] else 200):
		if main.mode == "board":
			boat.steer = signf(sin(k * DT * 1.6))
			if j.type == "sloot": _letters(k)
			elif j.type in ["yard", "golf", "bel"]: _behind(j)
			elif j.type == "glij": _over_it()
			elif k % 150 == 100: boat.jump()
			if boat.airborne and j.type not in ["yard", "golf", "bel", "sloot"] and k % 20 == 0 and boat.trick == "" and boat._air_left() > 0.6: main._trick(["left", "right", "up"][k / 20 % 3])
		else:
			p.drive(boat, DT, "weave" if main.pursuit.wouter.state == "on" else "hop" if j.type == "score" and k % 600 < 420 and not _near_ramp(boat) else "clean")
			var g: Dictionary = main.pursuit._gate
			if not g.is_empty() and not g.has("passed") and boat.pos.distance_to(g.p) < 45.0: _aim(g.open + g.d * 3.0)
			if j.type == "sneak":
				boat.brake = boat.speed > 12.0
			if j.type == "score" and k % 600 < 420 or j.type == "plak":
				var r = main.story.target()
				if r != null and boat.pos.distance_to(r) < 26.0 and boat.pos.distance_to(r) > 3.0: _aim(r)
			if main.duty.it and boat.pos.distance_to(main.duty.it.pos) < 16.0: _aim(main.duty.it.pos)
			for s in main.duty._soap:
				if boat.pos.distance_to(s.pos) < 7.0: boat.jump()
			if j.type == "sail":
				var s = main.story.target()
				if s != null:
					var off: Vector2 = (s - boat.pos).normalized().orthogonal() * 4.4
					_aim(s + off)
					if boat.pos.distance_to(s) < 7.0: boat.steer = 0.0
					# From a standstill nobody turns by braking.
					if boat.speed < 6.0: boat.brake = false
			if j.type in ["trip", "taart"] and j.spots.any(func(s): return s is Array):
				var s = main.story.target()
				if s != null and main.story.count < j.spots.size() and j.spots[main.story.count] is Array and boat.pos.distance_to(s) < 75.0:
					_aim(s)
					var d: Vector2 = s - boat.pos
					boat.brake = absf(angle_difference(boat.vel_yaw, atan2(-d.x, -d.y))) > 0.75
			# On the open lake the lane is wide: steer for the drop itself, like anybody would.
			if j.type == "cargo" and Map.place == "beulaker":
				var s = main.story.target()
				if s != null and boat.pos.distance_to(s) < 45.0 and boat.pos.distance_to(s) > 3.0: _aim(s)
			if j.type in ["friends", "tow", "wish"]: _with_friends(k)
			if j.type == "taart": boat.brake = boat.speed > 13.0
			if j.type == "stoet": boat.brake = boat.speed > (8.0 if main.story._lights.gust() else 14.5)
			if j.type == "zing" and main.story.count < main.story._spots.size():
				var door: float = boat.pos.distance_to(main.story._spots[main.story.count])
				boat.brake = boat.brake or door < 26.0 and boat.speed > (5.5 if door > 8.0 else -1.0)
			if j.type == "move":
				var left: float = boat.pos.distance_to(main.sjouw.end())
				boat.brake = boat.brake or boat.speed > (9.0 if left < 45.0 else 13.0)
			if j.type == "banana":
				# Wild for a while, then fetch them.
				var s = main.story.target()
				boat.steer = signf(sin(k * DT * 1.3)) * 0.8
				boat.brake = false
				if s != null and main.banaan.aboard() < 2:
					_aim(s)
					boat.brake = boat.speed > (9.0 if boat.pos.distance_to(s) < 25.0 else 16.0)
			if j.type == "fight":
				# To the nearest one, and beside them once you are there.
				var least := INF
				for f in main.nat.foes:
					var far: float = f.r.pos.distance_to(boat.pos)
					if f.out <= 0.0 and far < least:
						least = far
						var way := Boat.dir(boat.vel_yaw)
						_aim(f.r.pos + (way * 9.0 - way.orthogonal() * signf((f.r.pos - boat.pos).dot(way.orthogonal()) + 0.01) * 9.0 if far < 16.0 else Vector2.ZERO))
				if Map.water_distance(boat.pos + Boat.dir(boat.vel_yaw) * 22.0) > -8.0: _aim(Map.circuit[Map.circuit.size() / 2])
				boat.brake = boat.speed > 14.0
			if j.type in ["plons", "vis", "dier", "brug", "keil", "slinger", "tent", "helling", "optreden", "steek", "bak", "koor", "knal", "fierljep"]: _quietly(j, k)
			if j.type in ["hond", "flesjes"]:
				# Off the throttle near him, and wait until he is back.
				var out: bool = main.hond.state in ["sprong", "zwem", "terug"]
				var close: bool = main.hond.state == "kant" and boat.pos.distance_to(main.hond.pos) < 55.0
				if close and boat.pos.distance_to(main.hond.pos) < 26.0: _aim(main.hond.pos + (Map.route[main.route_at] - main.hond.pos).normalized() * 5.0)
				boat.brake = boat.speed > (11.0 if out else 13.0 if close else 99.0) or boat.brake
			if j.type == "ijs":
				main.world.ijs.step(DT, boat)
			if j.type == "draai": _pirouette()
			if j.type in main.Story.SKY:
				# Straight over the lake, and with a grandmother on a string at half speed.
				var s = main.story.target()
				if s != null:
					_aim(s)
					var d: Vector2 = s - boat.pos
					var late: bool = absf(angle_difference(boat.vel_yaw, atan2(-d.x, -d.y))) > 0.75
					boat.brake = late or boat.speed > (15.0 if j.type == "touw" and (main.sky.held or d.length() < 30.0) else 6.0 if j.type == "mand" and d.length() < 14.0 else 99.0)
					if boat.speed < 5.0: boat.brake = false
			if j.type == "kuik":
				main.gear = 0 if main.chicks.state == "volgt" or boat.pos.distance_to(main.chicks.spot) < 26.0 else 2
				boat.crawl = main.gear == 0
			if j.type == "zoek":
				# Looks where it is warm: over the water to the nearest one.
				var best := -1
				for q in main.story._spots.size():
					if main.story._props[q].visible and (best < 0 or main.story._spots[q].distance_to(boat.pos) < main.story._spots[best].distance_to(boat.pos)): best = q
				if best >= 0:
					if not main.course.on or main.course.goal.distance_to(main.story._spots[best]) > 9.0: main.course.begin(main.story._spots[best])
					main.course.step(DT, boat.pos)
					if boat.pos.distance_to(main.story._spots[best]) < 14.0: _aim(main.story._spots[best])
					elif main.course.line.size() > 1: _aim(main.course.line[mini(3, main.course.line.size() - 1)])
					boat.brake = boat.speed > 11.0
			if j.type == "surf":
				# Past them, not through them.
				var s = main.story.target()
				if s != null:
					var side: Vector2 = (s - boat.pos).normalized().orthogonal() * 4.6
					if boat.pos.distance_to(s) > 5.0: _aim(s + side)
					var d: Vector2 = s - boat.pos
					boat.brake = boat.speed > 14.0 and absf(angle_difference(boat.vel_yaw, atan2(-d.x, -d.y))) > 0.75
			if j.type == "schip": _behind_ship()
			if j.type == "tjalk":
				var b: Dictionary = main.life.surfers.barge
				var way := Boat.dir(b.yaw)
				var gap: Vector2 = boat.pos - b.pos
				var side: float = signf(gap.dot(way.orthogonal()) + 0.01)
				_aim(b.pos + way.orthogonal() * side * 7.5 + way * clampf(gap.dot(way) + 9.0, -14.0, 12.0))
				boat.brake = gap.length() < 22.0 and boat.speed > 5.0
			if j.type == "poles" and main.story.count < j.need: _seek(main.life.poles)
		if end.is_empty() and k % 15 == 0 and not j.has("dog"): main._process(DT * 15)
		elif end.is_empty() and k % 2 == 0 and j.has("dog"): main._process(DT * 2)
		main.life.step(DT, true)
		if OS.has_environment("DUIM"): boat.steer = _slow_hand(boat.steer)
		boat.step(DT)
		if main.mode == "board": main.gardens.step(boat)
		main.pursuit.step(DT)
		main.duty.step(DT)
		for q in [main.banaan, main.sjouw, main.nat]: if q.on: q.step(DT, boat)
		if main.bom.on: main.bom.step(DT)
		if main.keil.on: main.keil.step(DT)
		if main.slinger.on: main.slinger.step(DT)
		if main.fierljep.on: main.fierljep.step(DT)
		if main.helling.on: main.helling.step(DT)
		if main.band.on: main.band.step(DT)
		if main.knal.on: main.knal.step(DT)
		if j.type == "draai": main.world.baan.update(boat, boat.time, DT)
		if main.bak.on: main.bak.step(DT)
		if main.koor.on: main.koor.step(DT)
		if main.steek.on: main.steek.step(DT)
		if main.day.tent.on: main.day.tent.step(DT)
		if main.vissen.on(): main.vissen.step(DT, main)
		if j.type == "dier": main.life.nature.step(DT, boat, main.life.birds.groups)
		main.story.step(DT)
		if main.course.on: main.course.step(DT, boat.pos)
		main.route_at = Map.nearest_route(boat.pos, main.route_at)
		if main.combo > 0 and not boat.airborne:
			main.combo_left -= DT
			if main.combo_left <= 0.0: main._bank()
		steps = k
		if j.type == "race": place = main.story._place
		if OS.has_environment("LOG") and k % 240 == 0 and not main.story.rivals.is_empty():
			print("      %.0f s  ik %.0f m (%.1f m/s, plek %s)  %s" % [k * DT, main.story._mine, boat.speed, main.route_at, main.story.rivals.map(func(r): return "%s %.0f m, %.1f m/s" % [r.name_, main.story._mine - r.at + j.at * 4.0, r.speed])])
		if not end.is_empty(): break
	boat.crashed.disconnect(fall)
	if j.type == "sloot": boat.event.disconnect(told)
	return {"job": j.name, "good": end[0] if end else false, "stars": end[1] if end else 0, "value": end[2] if end else 0.0, "why": end[3] if end else "nooit klaar", "sec": steps * DT, "falls": falls[0], "count": main.story.count}


## No blind hop just before a ramp: that flies over it.
func _near_ramp(boat) -> bool:
	var r = main.story.target()
	return r != null and not boat.airborne and boat.pos.distance_to(r) < 18.0 and boat.pos.distance_to(r) > 4.5


## On the board through a village: to the next thing, or over the wave again and again with a jump on top of it.
func _behind(j: Dictionary) -> void:
	var b = main.boat
	var at = main.story.target()
	if j.has("yard"):
		b.steer = 0.0
		if at == null: return
		var gap: Vector2 = at - b.tow_pos
		var ahead: float = gap.dot(Boat.dir(b.tow_yaw))
		if ahead < 24.0: b.steer = clampf((asin(clampf(gap.dot(Vector2(cos(b.tow_yaw), -sin(b.tow_yaw))) / 15.0, -0.95, 0.95)) - b.angle) * 5.0, -1.0, 1.0)
	elif j.type == "golf":
		# Somebody who follows the light patch, a little late.
		b.steer = clampf(b.pocket() / b.reach / b.board.wide - (absf(sin(b.angle)) * b.reach - b.pocket()) * 0.4, 0.06, 1.0)
	elif j.type == "bel":
		b.steer = 0.0
		if int(main.story.time * 60.0) % 150 == 0: b.do_trick("up")
	elif not b.airborne and absf(absf(sin(b.angle)) * 15.0 - b.crest()) < 0.4: b.jump()


## Swing out to the dot, once it is near.
func _over_it() -> void:
	var b = main.boat
	b.steer = 0.0
	if b.deck > 0.0: return
	for r in main.glij.rails:
		var to: Vector2 = b.pos - r[0]
		if to.length() < 50.0 and to.dot(r[1]) < 0.0:
			b.steer = clampf(clampf(b.angle + 2.0 * to.cross(r[1]) / 15.0, -0.6, 0.6) / b.board.wide, -1.0, 1.0)
			return


func _aim(at: Vector2) -> void:
	var to: Vector2 = at - main.boat.pos
	main.boat.steer = clampf(-angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)


## Fetch friends, pull one along, do what they ask.
var _lost := 0
func _with_friends(k: int) -> void:
	var boat = main.boat
	var g = main.life.guests
	var m = main.life.mate
	var at = main.story.target()
	if main.story.job.type == "wish":
		match g._wish:
			0: if k % 40 == 0: boat.jump()
			1, 5: boat.steer = 1.0
			3: boat.brake = true
			4:
				for r in [15.0, 30.0, 50.0]:
					for i in 16:
						var q: Vector2 = boat.pos + Vector2.from_angle(i * TAU / 16.0) * r
						if Map.reeds(q):
							_aim(q)
							return
		return
	if at == null: return
	var d: float = boat.pos.distance_to(at)
	# Past the quay with the nose in the reeds: anybody would take another run at it.
	_lost = _lost + 1 if g.state == "wait" and d < 60.0 else 0
	if _lost > 60 * 25:
		_lost = 0
		var back := posmod(Map.nearest_route(at) - 12, Map.route.size())
		boat.place(Map.route[back], Map.route[back + 2] - Map.route[back], 8.0)
	var mate_there: bool = at == m.pos
	if main.course.on and at == g.to and d > 40.0:
		_aim(main.course.ahead(boat.pos))
		var to: Vector2 = main.course.ahead(boat.pos) - boat.pos
		boat.brake = absf(angle_difference(boat.vel_yaw, atan2(-to.x, -to.y))) > 0.75
		return
	if d < 60.0 and (not mate_there or d < 30.0 or main.story.place() != Vector2(9000, 9000)) or at == g.to and not Map.route.has(at) and main.story.job.to in ["vlot", "ons"]: _aim(at + (Map.to_bank(at) * -2.6 if g.state == "wait" and not mate_there else Vector2.ZERO))
	if mate_there: boat.brake = d < 32.0 and boat.speed > 9.0
	else: boat.brake = d < 26.0 and boat.speed > 7.0 or d < (8.5 if g.state == "wait" else 22.0 if main.story.job.to in ["vlot", "ons"] else 14.0)


## Up the bank at the rink, and round and round.
func _pirouette() -> void:
	var b = main.world.baan
	var boat = main.boat
	boat.brake = false
	if Map.icy(boat.pos) and boat.on_land: boat.steer = 1.0
	elif boat.pos.distance_to(b.mid) < 48.0: _aim(b.mid)


## The evenings on the raft: lie still beside it and jump, fish, or follow a trail without a sound.
func _quietly(j: Dictionary, k: int) -> void:
	var boat = main.boat
	var bom = main.bom
	if bom.on:
		match bom.state:
			"sta", "nat": bom.press()
			"ren": if (bom.t > bom.NOW if not bom.bridge.is_empty() else bom._z > bom.EDGE - 0.35): bom.press()
			"lucht":
				# One turn and then stretched out just before the water.
				if not bom.held: bom.press()
			"klaar": bom.leave()
		return
	var keil = main.keil
	if keil.on:
		match keil.state:
			"gooi": if keil.mine and keil.t > 0.5: keil.throw(0.85)
			"vlucht": if keil.mine and keil.left < 0.05 and not keil._tapped: keil.press()
			"zonk": if keil.mine and keil.t > 1.0: keil.press()
			"klaar": if keil.t > 0.5: keil.leave()
		return
	var rope = main.slinger
	if rope.on:
		match rope.state:
			"sta", "nat": rope.press()
			"zwaai": if rope.angle > 0.6 and rope.speed > 0.3 and rope.t > 0.4: rope.release()
			"klaar": rope.leave()
		return
	var pole = main.fierljep
	if pole.on:
		match pole.state:
			"sta", "ren": if k % 9 == 0: pole.tap(k / 9 % 2)
			"stok":
				if k % 11 == 0: pole.tap(k / 11 % 2)
				if pole.angle > 0.55: pole.let_go()
			"nat": if pole.t > 1.8: pole.tap(0)
			"klaar": if pole.t > 0.5: pole.leave()
		return
	var tent = main.day.tent
	if tent.on:
		# A hand that is a tenth of a second off now and then.
		if tent.state == "klap" and tent.gap <= 0.0 and tent.t > tent.due() + (0.11 if tent.peg % 3 == 1 else 0.02):
			tent.press()
			tent.release()
		elif tent.state == "wind": tent.hands = 2
		elif tent.state in ["af", "nacht"]: tent.next() if tent.state == "nacht" else tent.press()
		return
	var slip = main.helling
	if slip.on:
		match slip.state:
			"rij": _back_up(slip)
			"los": if slip.t > 0.4: slip.press(0)
			"uit": if slip.t > 1.5: slip.press(0)
			"klaar": slip.leave()
		return
	if main.knal.on:
		# A hand that is a tenth of a second off now and then.
		var i: int = main.knal._near()
		if main.knal.state == "tel" and i >= 0 and main.knal.clock > main.knal.due(i) + (0.16 if i % 3 == 1 else 0.03): main.knal.press()
		return
	var s = main.steek
	if s.on:
		match s.state:
			"praat": if s.t > 1.0: s.press(1)
			"aan": if s.t > 0.35 and k % 5 == 0: s.drag(Vector2(-s.aim.x, s.aim.y) * 150.0 * 0.12)
			"wankel":
				var was: float = s.tilt + 0.25 * s._lean
				s._side = 0 if absf(was) < 0.04 else -1 if was > 0.0 else 1
			"klaar": if s.t > 0.5: s.leave()
		return
	var c = main.koor
	if c.on:
		if c.state == "klaar": c.done()
		elif c.state == "na" and k % 20 == 0: c.press(c.row[c.at] if c.row.size() < 9 else (c.row[c.at] + 1) % 4)
		return
	var b = main.bak
	if b.on:
		if b.state == "klaar": b.done()
		elif k % 6 == 0:
			for q in b.flames.keys(): if b.flames[q] > 0.5: b.touch(b._on_screen(b.place(q)))
			if b.duck_slot >= 0 and b._duck_t > 0.8: b.touch(b._on_screen(b._duck.position))
			for q in b.food.duplicate():
				if q.fly < 0.0 and q.turn >= 1.0 and q.done[q.down] >= 1.03 and b.duck_slot != q.slot and not b.flames.has(q.slot): b.touch(b._on_screen(b.place(q.slot)))
		return
	var band = main.band
	if band.on:
		# Four notes out of five.
		if band.state == "speel":
			for i in band.notes.size():
				var n: Dictionary = band.notes[i]
				if n.t > band.clock: break
				if n.yours and not n.done and i % 5 != 4:
					for q in 2: if n.side in [q, 2] and not n.got[q]: band.press(q)
		else: band.done()
		return
	var at = main.story.target()
	if j.type in ["helling", "optreden", "steek", "bak", "koor", "fierljep"] and at == null: boat.brake = true
	if j.type in ["keil", "slinger"] and at == null: boat.brake = true
	if j.type == "keil" and at == null: boat.brake = true
	if at != null and (j.type not in ["dier", "brug"] or boat.pos.distance_to(at) < (60.0 if j.type == "dier" else 26.0)):
		_aim(at)
		var d: Vector2 = at - boat.pos
		var most := 12.0 if j.type == "dier" and main.story.count >= j.spots.size() else 14.0
		if j.type != "dier" and d.length() < 26.0: most = 4.0
		boat.brake = boat.speed > most or absf(angle_difference(boat.vel_yaw, atan2(-d.x, -d.y))) > 0.75
	if j.type == "dier" and OS.has_environment("LOG") and k % 240 == 0: print("      ", main.story.count, " ", boat.pos.round(), " ", boat.speed, " ", at, " ", main.story._animal)
	if j.type == "vis" and at == null:
		boat.brake = boat.speed > 3.0
		if boat.speed < 5.0 and not main.vissen.on():
			boat.crawl = true
			main.vissen.tap(boat)
		elif main.vissen.state == "beet" and main.vissen._t > 0.4: main.vissen.tap(boat)
		elif main.vissen.state == "zie" and main.vissen._t > 1.5: main.vissen.tap(boat)


## Sailing: zigzag to the buoys. Hide and seek: along the course to whoever is nearest.
func _out_there() -> Dictionary:
	end = []
	main.countdown = 0.0
	main.story.go()
	var sec := 0.0
	var tack := 1.0
	var slack := 0.0
	var b = main.boat
	var into := atan2(Map.WIND.x, Map.WIND.y)
	if main.verstop.on: check(main.verstop.hidden.size() == 4, "vier verstopt, op %s m" % [main.verstop.hidden.map(func(h): return int(h.spot.distance_to(b.pos)))])
	while end.is_empty() and sec < 400.0:
		sec += DT
		if main.wedstrijd.on:
			var to: Vector2 = main.wedstrijd.goal() - b.pos
			var want := atan2(-to.x, -to.y)
			if to.length() > 42.0 and absf(angle_difference(into, want)) < 0.86:
				var w: Vector2 = Map.WIND.normalized()
				if -to.dot(w.orthogonal()) * signf(Boat.dir(into + 0.92 * tack).dot(w.orthogonal())) > 9.0 + 0.16 * to.length(): tack = -tack
				want = into + 0.92 * tack
			b.steer = lerpf(b.steer, clampf(-angle_difference(b.yaw, want) * 2.2, -1.0, 1.0), 0.2)
		elif main.verstop.on:
			var h: Dictionary = main.verstop.nearest()
			if not h.is_empty():
				if not main.course.on or main.course.goal.distance_to(h.spot) > 9.0: main.course.begin(h.spot)
				main.course.step(DT, b.pos)
				if b.pos.distance_to(h.spot) < 12.0: _aim(h.spot)
				elif main.course.line.size() > 1: _aim(main.course.line[mini(3, main.course.line.size() - 1)])
			b.brake = b.speed > 10.0
			slack = slack + DT if b.speed < 1.0 else 0.0
			if slack > 6.0:
				slack = 0.0
				b.place(b.pos, -Boat.dir(b.yaw), 3.0)
		main._physics_process(DT)
		if int(sec / DT) % 4 == 0: main._process(DT * 4.0)
	return {"job": main.story.job.name, "good": end[0] if end else false, "stars": end[1] if end else 0, "value": end[2] if end else 0.0, "why": end[3] if end else "nooit klaar", "sec": sec}


## With the canoe along the animals: slowly when one comes into sight.
var _slack := 0.0
func _calendar() -> Dictionary:
	end = []
	main.countdown = 0.05
	var sec := 0.0
	while end.is_empty() and sec < 600.0:
		sec += DT
		if main.started and main.countdown <= 0.0: _pictures()
		main._physics_process(DT)
		if int(sec / DT) % 4 == 0: main._process(DT * 4.0)
		if main.hud.menus.page == "kalender":
			var on: Array = main.hud.menus.find_children("*", "Button", true, false).filter(func(b): return "Verder" in b.text)
			check(on.size() == 1, "onder de kalender staat Verder")
			on[0].pressed.emit()
	return {"job": main.story.job.name, "good": end[0] if end else false, "stars": end[1] if end else 0, "value": end[2] if end else 0.0, "why": end[3] if end else "nooit klaar", "sec": sec}


func _pictures() -> void:
	var c = main.kalender
	var boat = main.boat
	if main.course.on and main.course.line.size() > 1:
		var to: Vector2 = main.course.line[mini(3, main.course.line.size() - 1)] - boat.pos
		boat.steer = clampf(-angle_difference(boat.vel_yaw, atan2(-to.x, -to.y)) * 2.4, -1.0, 1.0)
	main.gear = 2 if c.shot.is_empty() else (0 if c.shot.d < c.shot.far * 0.7 else 1) if c.shot.wanted else 1
	_slack = _slack + DT if boat.speed < 1.2 else 0.0
	if c.may() and c.shot.wanted:
		var best := 0
		for w in c.wishes: if w.kind == c.shot.kind: best = w.best
		if best == 0 and (c.worth() >= 74 or c.worth() > 40 and _slack > 3.0): c.snap()
	if _slack > 7.0:
		_slack = 0.0
		boat.place(boat.pos, -Boat.dir(boat.yaw), 3.0)
	if c.had() == c.wishes.size() and c._ready_.visible: c._ready_.pressed.emit()


## Whatever is asked, most of the time.
var _plan := ""
var _state := ""
var _can := true
func _letters(k: int) -> void:
	var n = main.beside
	var b = main.boat
	if n.state != _state:
		_state = n.state
		_can = randf() < 0.75
		var book: Array = b.tricks.keys().filter(func(q): return not n.used.has(b.tricks[q][0]))
		_plan = n.key if _state == "jij" else book[-1] if book else "left"
	if n.state not in ["jij", "doe"] or not _can: return
	var twice: bool = n.state == "jij" and n._times > 1
	if not b.airborne and b.immune <= 0.0 and k % 50 == 0:
		b.jump()
		b.vy = 9.8 if twice else 7.8
		b.launched = true
	elif b.airborne and b.trick == "" and b.moves.is_empty() and b._air_left() > 0.7: main._trick(_plan)
	elif twice and b.trick != "" and b.turns < 2: main._trick(_plan)


## Behind the ship and in over the rollers of its stern; then round, back to where you can take another run at it.
var _run_up := false
func _behind_ship() -> void:
	var s = main.life.schip
	var b = main.boat
	var f: Vector2 = s._axes()[0]
	var side: Vector2 = s._axes()[1]
	var back: float = (s.pos - b.pos).dot(f) - s.HALF
	if back > 48.0: _run_up = false
	elif back < 7.0: _run_up = true
	var to: Vector2 = s.pos - f * (s.HALF + 62.0) - side * 13.0 if _run_up else s.pos - f * (s.HALF + 4.0) - side
	_aim(to)
	b.brake = absf(angle_difference(b.vel_yaw, atan2(-(to - b.pos).x, -(to - b.pos).y))) > 0.75


func _seek(poles: Array) -> void:
	for q in poles:
		var at: Vector2 = q.p
		var to: Vector2 = at - main.boat.pos
		if to.length() < 40.0 and to.length() > 1.0 and absf(angle_difference(main.boat.vel_yaw, atan2(-to.x, -to.y))) < 0.7 and q.shake <= 0.0:
			_aim(at)
			return


func _run() -> void:
	# All jobs of one run lie in the same village.
	var first := OS.get_environment("JOBS")
	if first != "": Map.go(preload("res://scripts/story.gd").JOBS[int(first.split(",")[0])].get("place", "belt"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.story.finished.disconnect(main._job_done)
	main.story.finished.connect(func(good, stars, value, why): end = [good, stars, value, why])
	var pick := OS.get_environment("JOBS")
	for i in main.story.JOBS.size():
		if main.story.JOBS[i].get("place", "belt") != Map.place: continue
		if pick != "" and not str(i) in pick.split(","): continue
		var r := job(i)
		check(r.good, "%d %s" % [i + 1, r])
	print("KLAAR verhaal, fouten: ", bad)
	quit()


## The same thumbs as in tests/helling.gd.
var _pull := 0.0
func _back_up(h) -> void:
	var c: Dictionary = h.car
	var a: Vector2 = h.axle(c, h.bar)
	var off: float = wrapf(c.g - c.h, -PI, PI)
	if _pull > 0.0:
		_pull -= DT
		h.hands = [true, true]
		return
	if h._stuck != "" or absf(off) > 0.95 or a.y > -5.0 and (absf(a.x) > 1.1 or absf(c.g) > 0.45):
		_pull = 2.2
		return
	var want := clampf(-a.x * 0.22, -0.9, 0.9)
	var bend := clampf(h.bar * 0.55 * wrapf(want - c.g, -PI, PI) / h.BACK, -0.62, 0.62)
	var dg: float = h.BACK * sin(off) / h.bar
	var dh := dg - 1.5 * (bend - off)
	var d := clampf(atan(dh * h.BASE / h.BACK), -h.LOCK, h.LOCK)
	h.hands = [d < c.d - 0.06 and d < 0.0 or d < -0.5, d > c.d + 0.06 and d > 0.0 or d > 0.5]
