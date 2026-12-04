extends CenterContainer

## Hunt results (M007): boars killed, caught and escaped per type, and the tusks earned.

const BoarTypes = preload("res://game/features/boar/public/boar_types.gd")
const ItemIcons = preload("res://game/features/settlement/public/item_icons.gd")
const Sfx = preload("res://game/core/sfx/public/sfx.gd")


## One of the hunt's closing tunes plays while the results are counted (owner, 2026-11-05).
func show_results(hunt: Hunt, total_tusks: int, trophies := PackedStringArray()) -> void:
	Sfx.ui(self, "music_hunt_end", -6.0)
	%Title.text = "Leader defeated!" if hunt.leader_killed else ("Hunt failed" if hunt.downed else "Hunt over")
	for row in %Types.get_children():
		row.queue_free()
	for type_id in hunt.type_ids():
		var type := BoarTypes.find(type_id)
		var label: String = type.display_name if type else type_id
		var detail := Label.new()
		detail.text = "    caught %d, escaped %d" % [hunt.count(type_id, BoarOutcome.Kind.CAPTURED), hunt.count(type_id, BoarOutcome.Kind.ESCAPED)]
		detail.visible = false
		var head := Button.new()
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.flat = true
		head.text = "> %s: killed %d" % [label, hunt.count(type_id, BoarOutcome.Kind.DEAD)]
		head.pressed.connect(func() -> void:
			detail.visible = not detail.visible
			head.text = ("v" if detail.visible else ">") + head.text.substr(1))
		%Types.add_child(head)
		%Types.add_child(detail)
	var lines: PackedStringArray = []
	if hunt.type_ids().is_empty():
		lines.append("No boars this time.")
	var loot := hunt.invasion.loot
	if not loot.is_empty():
		lines.append("Terminator loot: %s metal tusks %d, %s metal plates %d, %s components %d" % [
			ItemIcons.bbcode("item_metal_tusk"), loot.get("item_metal_tusk", 0), ItemIcons.bbcode("item_metal_plate"),
			loot.get("item_metal_plate", 0), ItemIcons.bbcode("item_component"), loot.get("item_component", 0)])
	if not trophies.is_empty():
		lines.append("Trophy found: " + ", ".join(trophies))
	if hunt.downed:
		lines.append("Downed: lost 70% of the hunt's loot (%d) and tusks (%d); trophies kept" % [hunt.lost_loot, hunt.tusks_lost()])
	lines.append("")
	lines.append("%sTusks earned: %d   (tribe total: %d)" % [ItemIcons.bbcode("tusk"), hunt.tusks(), total_tusks])
	%Summary.text = "[center]%s[/center]" % "\n".join(lines)
	var finds := PackedStringArray()
	for material_id: String in hunt.gathered:
		finds.append("%s %d" % [ItemIcons.bbcode(material_id), hunt.gathered[material_id]])
	%Loot.text = "Gathered:\n" + "   ".join(finds) if not finds.is_empty() else ""
