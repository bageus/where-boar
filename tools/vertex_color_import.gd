@tool
extends EditorScenePostImport

## Import script for vertex-painted models (clan tents, cage rack, pens, furniture): the glTF import leaves vertex
## colours unused, so untextured materials came out white. Switches them on in the imported scene itself, so the
## model is coloured wherever it is used, without a runtime call.


func _post_import(scene: Node) -> Object:
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if material and not material.albedo_texture and mesh.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				material.vertex_color_use_as_albedo = true
	return scene
