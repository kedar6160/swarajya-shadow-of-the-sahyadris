class_name NPCDatabase
extends RefCounted

const RANK_STATS: Dictionary = {
	"R0": {"hp": 100.0, "cap": 0},
	"R1": {"hp": 125.0, "cap": 5},
	"R2": {"hp": 160.0, "cap": 25},
	"R3": {"hp": 200.0, "cap": 50},
	"R4": {"hp": 250.0, "cap": 150},
	"R5": {"hp": 320.0, "cap": 500},
}

const CLASS_HP_MULT: Dictionary = {
	"INF": 1.0,
	"RNG": 0.85,
	"CAV": 1.3,
	"GRD": 1.15,
	"SPY": 0.9,
	"VIL": 0.6,
}

const TITLES: Dictionary = {
	"F": {"R0": "Mavala", "R1": "Naik", "R2": "Havildar", "R3": "Subedar", "R4": "Sardar", "R5": "Senapati"},
	"E": {"R0": "Chaukidar", "R1": "Daffadar", "R2": "Jamadar", "R3": "Killedar", "R4": "Subahdar", "R5": "Sipahsalar"},
	"N": {"R0": "Rayat", "R1": "Kulkarni", "R2": "Desai", "R3": "Patil", "R4": "Deshmukh", "R5": "Mahajan"},
}


static func get_npc_data(npc_id: String) -> Dictionary:
	var clean_id: String = npc_id.strip_edges().to_upper()
	var parts: PackedStringArray = clean_id.split("_", false)
	var allegiance: String = "N"
	var gender: String = "M"
	if parts.size() >= 1 and parts[0].length() >= 2:
		var a: String = parts[0].substr(0, 1)
		var g: String = parts[0].substr(1, 1)
		if a in ["F", "E", "N"]:
			allegiance = a
			gender = g
		elif g in ["F", "E", "N"]:
			allegiance = g
			gender = a
	var npc_class: String = parts[1] if parts.size() >= 2 and CLASS_HP_MULT.has(parts[1]) else "VIL"
	var rank: String = parts[2] if parts.size() >= 3 and RANK_STATS.has(parts[2]) else "R0"
	var variant: String = parts[3] if parts.size() >= 4 else "01"
	var stat: Dictionary = RANK_STATS[rank] as Dictionary
	var base_hp: float = float(stat["hp"])
	var mult: float = float(CLASS_HP_MULT[npc_class])
	var max_hp: float = roundf(base_hp * mult)
	var allegiance_titles: Dictionary = TITLES[allegiance] as Dictionary
	var title: String = String(allegiance_titles.get(rank, "Rayat"))
	return {
		"id": npc_id,
		"allegiance": allegiance,
		"gender": gender,
		"class": npc_class,
		"rank": rank,
		"variant": variant,
		"title": title,
		"max_hp": max_hp,
		"troop_cap": int(stat["cap"]),
	}
