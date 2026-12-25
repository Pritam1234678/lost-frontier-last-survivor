extends Node

## Static database for Lost Frontier: The Last Survivor.
## Items, weapons, crafting recipes, enemy archetypes, zones, and missions.

const ITEMS := {
	# Resources
	"wood": {
		"name": "Wood",
		"category": "resource",
		"desc": "Sturdy timber gathered from fallen branches and forest trees.",
		"max_stack": 50,
		"color": Color(0.62, 0.42, 0.24)
	},
	"stone": {
		"name": "Stone",
		"category": "resource",
		"desc": "Hard island rock useful for crafting tools, weapons, and campfires.",
		"max_stack": 50,
		"color": Color(0.58, 0.60, 0.64)
	},
	"scrap": {
		"name": "Scrap Metal",
		"category": "resource",
		"desc": "Salvaged metal plates and bolts from wrecks and military crates.",
		"max_stack": 50,
		"color": Color(0.52, 0.56, 0.58)
	},
	"cloth": {
		"name": "Cloth",
		"category": "resource",
		"desc": "Clean fabric strips essential for bandages and crafting.",
		"max_stack": 40,
		"color": Color(0.84, 0.80, 0.72)
	},
	"herb": {
		"name": "Medicinal Herb",
		"category": "resource",
		"desc": "Wild green herb with restorative properties.",
		"max_stack": 30,
		"color": Color(0.32, 0.82, 0.42)
	},
	"rare_component": {
		"name": "Research Core",
		"category": "resource",
		"desc": "Rare bio-electronic component from Dark Forest & lab sites.",
		"max_stack": 20,
		"color": Color(0.28, 0.85, 0.96)
	},
	"story_clue": {
		"name": "Classified File",
		"category": "quest",
		"desc": "Encrypted military report detailing Project Experiment 09.",
		"max_stack": 10,
		"color": Color(0.95, 0.78, 0.28)
	},
	# Consumables
	"food": {
		"name": "Ration Pack",
		"category": "consumable",
		"desc": "Preserved survival rations. Restores 35 Hunger.",
		"max_stack": 20,
		"hunger": 35.0,
		"health": 5.0,
		"color": Color(0.88, 0.58, 0.24)
	},
	"berries": {
		"name": "Wild Berries",
		"category": "consumable",
		"desc": "Edible forest berries. Restores 20 Hunger and 5 HP.",
		"max_stack": 30,
		"hunger": 20.0,
		"health": 5.0,
		"color": Color(0.82, 0.24, 0.36)
	},
	"bandage": {
		"name": "Bandage",
		"category": "consumable",
		"desc": "Cloth wrap infused with herbs. Restores 30 HP.",
		"max_stack": 20,
		"health": 30.0,
		"color": Color(0.92, 0.92, 0.90)
	},
	"medkit": {
		"name": "Health Kit",
		"category": "consumable",
		"desc": "Full field medical kit. Restores 75 HP.",
		"max_stack": 10,
		"health": 75.0,
		"color": Color(0.95, 0.28, 0.28)
	},
	"campfire_kit": {
		"name": "Campfire Kit",
		"category": "consumable",
		"desc": "Place a warm campfire at your feet to rest and restore HP & stamina.",
		"max_stack": 5,
		"place_campfire": true,
		"color": Color(0.98, 0.54, 0.16)
	},
	# Ammo
	"arrow": {
		"name": "Arrows",
		"category": "ammo",
		"desc": "Fletched wooden arrows for the Hunting Bow.",
		"max_stack": 60,
		"color": Color(0.76, 0.60, 0.36)
	},
	"pistol_ammo": {
		"name": "9mm Rounds",
		"category": "ammo",
		"desc": "Standard ammunition for the Tactical Pistol.",
		"max_stack": 90,
		"color": Color(0.86, 0.72, 0.26)
	},
	"rifle_ammo": {
		"name": "5.56 Rounds",
		"category": "ammo",
		"desc": "High-velocity rounds for the Assault Rifle.",
		"max_stack": 120,
		"color": Color(0.92, 0.62, 0.22)
	},
	# Weapons (tracked as inventory ownership too)
	"knife": {
		"name": "Survival Knife",
		"category": "weapon",
		"desc": "Fast, reliable close-quarters blade.",
		"max_stack": 1,
		"color": Color(0.75, 0.80, 0.84)
	},
	"axe": {
		"name": "Crafted Axe",
		"category": "weapon",
		"desc": "Balanced melee axe dealing solid damage.",
		"max_stack": 1,
		"color": Color(0.66, 0.52, 0.34)
	},
	"hammer": {
		"name": "Heavy Sledge",
		"category": "weapon",
		"desc": "Devastating heavy melee weapon with knockback.",
		"max_stack": 1,
		"color": Color(0.46, 0.48, 0.52)
	},
	"bow": {
		"name": "Hunting Bow",
		"category": "weapon",
		"desc": "Silent ranged weapon firing crafted arrows.",
		"max_stack": 1,
		"color": Color(0.68, 0.46, 0.22)
	},
	"pistol": {
		"name": "Tactical Pistol",
		"category": "weapon",
		"desc": "Semi-auto 9mm sidearm salvaged from the outpost.",
		"max_stack": 1,
		"color": Color(0.32, 0.36, 0.40)
	},
	"rifle": {
		"name": "Assault Rifle",
		"category": "weapon",
		"desc": "High-power military rifle ideal against tough mutants and guards.",
		"max_stack": 1,
		"color": Color(0.24, 0.28, 0.24)
	}
}

const WEAPONS := {
	"knife": {
		"name": "Survival Knife",
		"type": "melee",
		"damage": 18.0,
		"cooldown": 0.42,
		"range": 2.9,
		"stamina_cost": 6.0,
		"mag_size": 0,
		"reload_time": 0.0,
		"ammo_item": "",
		"shake": 0.08,
		"sound": "melee_swing"
	},
	"axe": {
		"name": "Crafted Axe",
		"type": "melee",
		"damage": 32.0,
		"cooldown": 0.68,
		"range": 3.3,
		"stamina_cost": 12.0,
		"mag_size": 0,
		"reload_time": 0.0,
		"ammo_item": "",
		"shake": 0.16,
		"sound": "melee_swing"
	},
	"hammer": {
		"name": "Heavy Sledge",
		"type": "melee",
		"damage": 52.0,
		"cooldown": 0.95,
		"range": 3.6,
		"stamina_cost": 18.0,
		"mag_size": 0,
		"reload_time": 0.0,
		"ammo_item": "",
		"shake": 0.28,
		"sound": "melee_swing"
	},
	"bow": {
		"name": "Hunting Bow",
		"type": "ranged",
		"damage": 38.0,
		"cooldown": 0.72,
		"range": 42.0,
		"stamina_cost": 8.0,
		"mag_size": 1,
		"reload_time": 0.55,
		"ammo_item": "arrow",
		"projectile_speed": 42.0,
		"shake": 0.06,
		"sound": "bow_shoot"
	},
	"pistol": {
		"name": "Tactical Pistol",
		"type": "ranged",
		"damage": 34.0,
		"cooldown": 0.34,
		"range": 52.0,
		"stamina_cost": 2.0,
		"mag_size": 12,
		"reload_time": 1.15,
		"ammo_item": "pistol_ammo",
		"projectile_speed": 75.0,
		"shake": 0.14,
		"sound": "pistol_shot"
	},
	"rifle": {
		"name": "Assault Rifle",
		"type": "ranged",
		"damage": 44.0,
		"cooldown": 0.18,
		"range": 68.0,
		"stamina_cost": 3.0,
		"mag_size": 24,
		"reload_time": 1.55,
		"ammo_item": "rifle_ammo",
		"projectile_speed": 90.0,
		"shake": 0.18,
		"sound": "rifle_shot"
	}
}

const RECIPES := [
	{
		"id": "bandage",
		"result": "bandage",
		"qty": 1,
		"time": 0.4,
		"req": {"cloth": 2, "herb": 1},
		"desc": "Restores 30 HP."
	},
	{
		"id": "medkit",
		"result": "medkit",
		"qty": 1,
		"time": 0.6,
		"req": {"cloth": 3, "herb": 3, "scrap": 1},
		"desc": "Restores 75 HP."
	},
	{
		"id": "arrow",
		"result": "arrow",
		"qty": 5,
		"time": 0.35,
		"req": {"wood": 2, "stone": 1},
		"desc": "Crafts 5 Hunting Bow arrows."
	},
	{
		"id": "campfire_kit",
		"result": "campfire_kit",
		"qty": 1,
		"time": 0.5,
		"req": {"wood": 4, "stone": 3},
		"desc": "Deployable campfire that heals and warms you."
	},
	{
		"id": "axe",
		"result": "axe",
		"qty": 1,
		"time": 0.7,
		"req": {"wood": 3, "stone": 2, "scrap": 1},
		"desc": "Craft strong melee Axe weapon."
	},
	{
		"id": "bow",
		"result": "bow",
		"qty": 1,
		"time": 0.8,
		"req": {"wood": 4, "cloth": 2},
		"desc": "Craft silent ranged Hunting Bow."
	},
	{
		"id": "hammer",
		"result": "hammer",
		"qty": 1,
		"time": 1.0,
		"req": {"wood": 3, "scrap": 5, "stone": 3},
		"desc": "Craft heavy melee Sledgehammer."
	},
	{
		"id": "pistol_ammo",
		"result": "pistol_ammo",
		"qty": 12,
		"time": 0.5,
		"req": {"scrap": 2, "rare_component": 1},
		"desc": "Fabricate 12 rounds of 9mm ammo."
	},
	{
		"id": "rifle_ammo",
		"result": "rifle_ammo",
		"qty": 18,
		"time": 0.6,
		"req": {"scrap": 3, "rare_component": 1},
		"desc": "Fabricate 18 rounds of 5.56 ammo."
	}
]

const ZONES := {
	"forest": {
		"name": "Crash Landing Forest",
		"center": Vector2(0, 92),
		"radius": 58.0,
		"color": Color(0.24, 0.52, 0.28)
	},
	"village": {
		"name": "Abandoned Village",
		"center": Vector2(-78, 18),
		"radius": 48.0,
		"color": Color(0.58, 0.48, 0.34)
	},
	"military": {
		"name": "Military Outpost",
		"center": Vector2(78, 16),
		"radius": 48.0,
		"color": Color(0.42, 0.48, 0.40)
	},
	"dark_forest": {
		"name": "Dark Forest",
		"center": Vector2(-58, -76),
		"radius": 48.0,
		"color": Color(0.16, 0.28, 0.26)
	},
	"facility": {
		"name": "Secret Research Facility",
		"center": Vector2(36, -98),
		"radius": 46.0,
		"color": Color(0.32, 0.48, 0.56)
	}
}

const ENEMIES := {
	"walker": {
		"name": "Infected Walker",
		"max_hp": 60.0,
		"damage": 11.0,
		"speed": 3.4,
		"detect_range": 22.0,
		"attack_range": 2.3,
		"attack_cooldown": 1.35,
		"xp": 35,
		"ranged": false,
		"color": Color(0.38, 0.50, 0.34),
		"scale": 1.0
	},
	"mutant": {
		"name": "Fast Mutant",
		"max_hp": 90.0,
		"damage": 16.0,
		"speed": 6.2,
		"detect_range": 28.0,
		"attack_range": 2.4,
		"attack_cooldown": 0.95,
		"xp": 60,
		"ranged": false,
		"color": Color(0.56, 0.24, 0.26),
		"scale": 0.96
	},
	"guard": {
		"name": "Armored Guard",
		"max_hp": 135.0,
		"damage": 14.0,
		"speed": 4.2,
		"detect_range": 34.0,
		"attack_range": 22.0,
		"attack_cooldown": 1.45,
		"xp": 85,
		"ranged": true,
		"color": Color(0.26, 0.32, 0.36),
		"scale": 1.08
	},
	"boss": {
		"name": "Subject 09 (Boss)",
		"max_hp": 680.0,
		"damage": 26.0,
		"speed": 5.0,
		"detect_range": 38.0,
		"attack_range": 3.8,
		"attack_cooldown": 1.6,
		"xp": 500,
		"ranged": false,
		"is_boss": true,
		"color": Color(0.22, 0.14, 0.28),
		"scale": 2.15
	}
}

## 10 Main Story Missions + 3 Optional Side Quests
const MISSIONS := [
	{
		"id": "m1_survive",
		"title": "Mission 1: Survive the Crash",
		"desc": "Gather basic supplies around the helicopter wreckage (3 pickups).",
		"type": "main",
		"goal_type": "pickup_any",
		"goal_target": 3,
		"waypoint": Vector2(0, 88),
		"reward_xp": 80,
		"reward_items": {"bandage": 1, "food": 1}
	},
	{
		"id": "m2_shelter",
		"title": "Mission 2: Find Shelter",
		"desc": "Discover the abandoned campsite near the forest river.",
		"type": "main",
		"goal_type": "reach",
		"goal_pos": Vector2(-14, 66),
		"goal_radius": 9.0,
		"goal_target": 1,
		"waypoint": Vector2(-14, 66),
		"reward_xp": 100,
		"reward_items": {"wood": 4, "stone": 3}
	},
	{
		"id": "m3_village",
		"title": "Mission 3: The Empty Village",
		"desc": "Investigate the Abandoned Village to the west.",
		"type": "main",
		"goal_type": "zone",
		"goal_zone": "village",
		"goal_target": 1,
		"waypoint": Vector2(-78, 18),
		"reward_xp": 120,
		"reward_items": {"cloth": 3, "arrow": 8}
	},
	{
		"id": "m4_signal",
		"title": "Mission 4: Strange Signal",
		"desc": "Locate and inspect the village radio tower.",
		"type": "main",
		"goal_type": "interact",
		"goal_id": "radio_tower",
		"goal_target": 1,
		"waypoint": Vector2(-66, 2),
		"reward_xp": 150,
		"reward_items": {"pistol_ammo": 12, "medkit": 1}
	},
	{
		"id": "m5_military",
		"title": "Mission 5: Military Secrets",
		"desc": "Enter the Military Outpost and access the Intel Terminal.",
		"type": "main",
		"goal_type": "interact",
		"goal_id": "military_terminal",
		"goal_target": 1,
		"waypoint": Vector2(78, 16),
		"reward_xp": 180,
		"reward_items": {"rifle_ammo": 18, "medkit": 1}
	},
	{
		"id": "m6_dark_forest",
		"title": "Mission 6: The Dark Forest",
		"desc": "Enter the Dark Forest and collect 2 Research Cores.",
		"type": "main",
		"goal_type": "collect_item",
		"goal_item": "rare_component",
		"goal_target": 2,
		"waypoint": Vector2(-58, -76),
		"reward_xp": 200,
		"reward_items": {"bandage": 2, "rifle_ammo": 15}
	},
	{
		"id": "m7_cave",
		"title": "Mission 7: The Hidden Cave",
		"desc": "Discover the secret cave passage leading north to the facility.",
		"type": "main",
		"goal_type": "interact",
		"goal_id": "cave_entrance",
		"goal_target": 1,
		"waypoint": Vector2(-24, -92),
		"reward_xp": 220,
		"reward_items": {"medkit": 2, "food": 2}
	},
	{
		"id": "m8_experiment",
		"title": "Mission 8: Experiment 09",
		"desc": "Infiltrate the Secret Research Facility and read the lab log.",
		"type": "main",
		"goal_type": "interact",
		"goal_id": "lab_terminal",
		"goal_target": 1,
		"waypoint": Vector2(28, -94),
		"reward_xp": 250,
		"reward_items": {"rifle_ammo": 24, "medkit": 1}
	},
	{
		"id": "m9_boss",
		"title": "Mission 9: The Final Specimen",
		"desc": "Defeat Subject 09 inside the Research Facility courtyard!",
		"type": "main",
		"goal_type": "kill_boss",
		"goal_target": 1,
		"waypoint": Vector2(40, -104),
		"reward_xp": 450,
		"reward_items": {"medkit": 2}
	},
	{
		"id": "m10_escape",
		"title": "Mission 10: Escape the Island",
		"desc": "Activate the Emergency Rescue Beacon to signal extraction.",
		"type": "main",
		"goal_type": "interact",
		"goal_id": "escape_beacon",
		"goal_target": 1,
		"waypoint": Vector2(56, -116),
		"reward_xp": 500,
		"reward_items": {}
	}
]

const SIDE_QUESTS := [
	{
		"id": "sq_hunter",
		"title": "Side Quest: Island Cleaner",
		"desc": "Defeat 5 hostile creatures anywhere on the island.",
		"type": "side",
		"goal_type": "kill_any",
		"goal_target": 5,
		"reward_xp": 140,
		"reward_items": {"pistol_ammo": 18, "food": 2}
	},
	{
		"id": "sq_crafter",
		"title": "Side Quest: Field Engineer",
		"desc": "Craft 2 survival items from the crafting menu.",
		"type": "side",
		"goal_type": "craft_any",
		"goal_target": 2,
		"reward_xp": 110,
		"reward_items": {"scrap": 4, "herb": 3}
	},
	{
		"id": "sq_explorer",
		"title": "Side Quest: Cartographer",
		"desc": "Discover all 5 major zones on the island.",
		"type": "side",
		"goal_type": "discover_zones",
		"goal_target": 5,
		"reward_xp": 200,
		"reward_items": {"medkit": 2, "rare_component": 2}
	}
]
