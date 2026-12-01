extends Marker3D

## A placement slot (issue #52): the planner saves where a hut or clan tent may stand, not the building itself, so
## each player's own hut or tent is put in a free slot on load. Hidden in play; the planner shows it.
## Consumers find slots with get_tree().get_nodes_in_group(GROUP_HUT / GROUP_CLAN_TENT); Marker3D gives position and rotation.
const GROUP_HUT := "hut_slots"
const GROUP_CLAN_TENT := "clan_tent_slots"
const COLORS := {GROUP_HUT: Color(0.3, 0.8, 1.0, 0.5), GROUP_CLAN_TENT: Color(1.0, 0.5, 0.9, 0.5)}
## Footprint radius in metres (ASSUMPTION: hut 3, clan tent 4.5).
const RADII := {GROUP_HUT: 3.0, GROUP_CLAN_TENT: 4.5}



func _init(kind := GROUP_HUT) -> void:
	add_to_group(kind)
	add_to_group("placement_slots")
	var disc := CylinderMesh.new()
	disc.top_radius = RADII[kind]
	disc.bottom_radius = RADII[kind]
	disc.height = 0.1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = COLORS[kind]
	disc.material = material
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = 0.1
	node.visible = false
	node.name = "Disc"
	add_child(node)


## Planning mode shows the footprint; play never does.
func show_footprint() -> void:
	$Disc.visible = true
