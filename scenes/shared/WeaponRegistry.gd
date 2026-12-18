class_name WeaponRegistry
extends RefCounted

const WEAPONS: Dictionary[StringName, String] = {
	&"talwar": "Copper_Sword.fbx",
	&"dandpatta": "Copper_Greatsword.fbx",
	&"knife": "Copper_Dagger.fbx",
	&"bow": "Copper_Bow.fbx",
	&"arrow": "Arrow.fbx",
	&"axe": "Copper_Axe.fbx",
	&"waraxe": "Copper_Waraxe.fbx",
	&"hammer": "Copper_Hammer.fbx",
	&"mace": "Copper_Mace.fbx",
}

static func scene_path(weapon_id: StringName) -> String:
	if not WEAPONS.has(weapon_id):
		return ""
	return "res://assets/weapons/" + WEAPONS[weapon_id]