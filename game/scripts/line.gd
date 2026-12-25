## A rope as a flat ribbon, twice, so that it shows from every side.
const BITS := 12


## slack: how far it hangs through in the middle, in metres.
static func lay(mesh: ImmediateMesh, from: Vector3, hands: Vector3, slack: float) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := (hands - from).cross(Vector3.UP).normalized()
	for turn in 2:
		var wide := (side if turn == 0 else Vector3.UP) * 0.022
		for i in BITS + 1:
			var f := float(i) / BITS
			var p := from.lerp(hands, f) - Vector3(0, slack * 4.0 * f * (1.0 - f), 0)
			p.y = maxf(p.y, 0.12)
			if turn == 1 and i == 0:
				mesh.surface_add_vertex(p - wide)
			mesh.surface_add_vertex(p - wide)
			mesh.surface_add_vertex(p + wide)
		if turn == 0:
			mesh.surface_add_vertex(hands + wide)
	mesh.surface_end()
