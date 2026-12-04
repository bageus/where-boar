extends RefCounted

## Buffs and debuffs shown under the loot (#139) as {"text", "until" (unix time, 0 = no end), "bad"}.
## Only the clan stew, the shaman's blessing and the enchanted weapons exist so far; nothing weakens the hunter yet.

const Shaman = preload("res://game/features/settlement/public/shaman.gd")


static func of(progress: RefCounted, now: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if progress.clan and progress.clan.stew_active(now):
		var bonus: Dictionary = progress.clan.stew_bonus()
		for key: String in ["stamina", "damage", "speed"]:
			list.append({"text": "%s +%d%%" % [key.capitalize(), roundi(bonus[key] * 100.0)], "until": progress.clan.stew_until, "bad": false})
	if progress.blessed_until > now:
		list.append({"text": "Health +%d%%" % roundi(Shaman.HEALTH_SHARE * 100.0), "until": progress.blessed_until, "bad": false})
	if progress.enchanted_until > now:
		list.append({"text": "Enchanted weapons", "until": progress.enchanted_until, "bad": false})
	return list
