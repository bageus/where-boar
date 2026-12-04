extends Node3D

## Follows its parent's position and turn every frame but drops the parent's scale (bone squash and stretch).


func _process(_delta: float) -> void:
	var parent := get_parent_node_3d()
	if parent == null or not parent.is_inside_tree():  # the bone or body it rode was freed
		queue_free()
		return
	global_transform = Transform3D(parent.global_basis.orthonormalized(), parent.global_position)
