extends SceneTree
## Chooses places for the rubber ducks: on water you can reach from the lap, spread over the map, some near the lap and most not.
## Run: godot --headless --path game -s tests/find_spots.gd
const Map = preload("res://scripts/map.gd")
const Nav = preload("res://scripts/nav.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	Map.go(args[0] if args.size() > 0 else "belt")
	Map.setup()
	# Over the same network of water that the police uses.
	var nav := Nav.new()
	var seen := {}
	var list: Array[int] = [nav.afloat(Map.route[2])]
	seen[list[0]] = true
	var i := 0
	while i < list.size():
		var c := list[i]
		i += 1
		for k in 8:
			if nav._bytes[c * 4] >> k & 1:
				var n: int = c + nav.WAYS[k].y * nav.nx + nav.WAYS[k].x
				if not seen.has(n):
					seen[n] = true
					list.append(n)
	print("bereikbaar: ", list.size())
	var inside := Rect2(Map.origin, Map.size).grow(-70.0)
	var far: Array = []
	var close: Array = []
	for c in list:
		var p := nav.place(c).round()
		var w := Map.water_distance(p)
		if not inside.has_point(p) or w > -2.0 or w < -14.0 or not Map.bridge_at(p).is_empty(): continue
		if Map.near(p, "log").any(func(l): return Vector2(l[0], l[1]).distance_to(p) < 8.0): continue
		var gap := Map.route[Map.nearest_route(p)].distance_to(p)
		if gap > 45.0: far.append(p)
		elif gap > 4.0 and gap < 25.0: close.append(p)
	var out: Array = []
	for part in [[far, 13], [close, 20]]:
		while out.size() < part[1] and not part[0].is_empty():
			var best := Vector2.ZERO
			var score := -1.0
			for p in part[0]:
				var d := 1e9
				for o in out: d = minf(d, p.distance_to(o))
				if out.is_empty(): d = -p.length()  + 5000.0
				if d > score:
					score = d
					best = p
			out.append(best)
	print(far.size(), " ", close.size())
	print(", ".join(out.map(func(p): return "Vector2(%d, %d)" % [p.x, p.y])))
	quit()
