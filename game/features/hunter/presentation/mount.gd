extends StaticBody3D

## A saddled boar waiting for its rider on the hunt map (D021).


var boar_type: BoarType


func _ready() -> void:
	$Model.show_type(boar_type)
	$Model.put_saddle()
	$Label.text = "%s — ride [E]" % boar_type.display_name


## Without collision while ridden; it stays visible (head and back in view, casting a shadow) and the rider carries it.
func set_ridden(ridden: bool) -> void:
	$Label.visible = not ridden
	$Collision.disabled = ridden
