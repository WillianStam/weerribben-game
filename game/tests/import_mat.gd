@tool
extends EditorScenePostImport
## Runs while a model is read in, never in the game. With the shine Godot gives everything, colours turned into a pale haze when
## you looked towards the sun. Paint and wood keep a little of it, fur and feathers next to nothing, metal and glass everything.
const SOFT := ["ijsvogel", "ooievaar", "ree", "roerdomp", "zeearend", "vuurvlinder", "hond", "gans", "koepont", "berta"]

func _post_import(scene: Node) -> Object:
	var soft := get_source_file().get_file().get_basename() in SOFT
	for g in scene.find_children("*", "MeshInstance3D", true, false):
		for s in g.mesh.get_surface_count():
			var p := g.mesh.surface_get_material(s) as BaseMaterial3D
			if p == null or p.metallic > 0.3 or p.roughness < 0.4: continue
			p.metallic_specular = 0.08 if soft else 0.2
			if soft: p.roughness = 0.95
	return scene
