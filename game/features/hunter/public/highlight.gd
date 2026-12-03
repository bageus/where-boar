extends RefCounted

## Pulsing outline on things the hunter can pick up (owner, 2026-10-28): an inverted-hull overlay
## on the item's meshes, switched on only for items near the hunter.

static var _material: ShaderMaterial
static var _green: ShaderMaterial


## green: the light-green outline of the player's own hut.
static func set_on(item: Node, on: bool, green := false) -> void:
	if _material == null:
		var shader := Shader.new()
		shader.code = """shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
void vertex() { VERTEX += NORMAL * 0.05 / length(MODEL_MATRIX[0].xyz); }  // constant width in the world, also on scaled-down finds
void fragment() { ALBEDO = vec3(1.0, 0.85, 0.3); ALPHA = 0.55 + 0.35 * sin(TIME * 5.0); }"""
		_material = ShaderMaterial.new()
		_material.shader = shader
		_green = ShaderMaterial.new()
		_green.shader = Shader.new()
		_green.shader.code = shader.code.replace("vec3(1.0, 0.85, 0.3)", "vec3(0.55, 1.0, 0.35)")
	if item.get_meta("highlit", false) == on and item.get_meta("highlit_green", false) == green:
		return  # called every frame for every pile and thrown item: skip the tree walk when nothing changes
	item.set_meta("highlit", on)
	item.set_meta("highlit_green", green)
	for mesh: Node in item.find_children("*", "MeshInstance3D", true, false):  # owned=false: code-made nodes have no owner
		if _inside_marked(mesh, item):
			continue
		mesh.material_overlay = (_green if green else _material) if on else null


## True for meshes of a figure that sits inside the item (meta "no_highlight", e.g. the tavern guests).
static func _inside_marked(mesh: Node, item: Node) -> bool:
	var node := mesh.get_parent()
	while node != null and node != item:
		if node.get_meta("no_highlight", false):
			return true
		node = node.get_parent()
	return false
