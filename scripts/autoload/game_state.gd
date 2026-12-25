extends Node

## Runtime player state, survival stats, inventory, weapons, XP/level, quests, and settings.

signal stats_changed
signal inventory_changed
signal weapon_changed(weapon_id: String)
signal quest_updated(mission_id: String)
signal notification(text: String, color: Color)
signal player_died
signal victory_triggered
signal level_up(new_level: int)
signal campfire_requested(pos: Vector3)

# Survival stats
var health: float = 100.0
var max_health: float = 100.0
var hunger: float = 100.0
var max_hunger: float = 100.0
var stamina: float = 100.0
var max_stamina: float = 100.0

# Progression
var level: int = 1
var xp: int = 0
var xp_to_next: int = 120

# Inventory: item_id -> quantity
var inventory: Dictionary = {}
# Owned weapons in equip order
var owned_weapons: Array[String] = []
var equipped_weapon: String = "knife"
# Current magazine ammo per ranged weapon
var weapon_mag: Dictionary = {}

# World state
var player_position: Vector3 = Vector3(0, 4, 102)
var time_of_day: float = 0.30 # 0.0 midnight, 0.25 sunrise, 0.5 noon, 0.75 sunset
var day_count: int = 1
var discovered_zones: Array[String] = []
var current_zone: String = "forest"
var collected_pickup_ids: Array[String] = []
var triggered_interactables: Array[String] = []
var placed_campfires: Array = [] # Array of [x,y,z]
var is_near_campfire: bool = false
var is_boss_defeated: bool = false

# Missions
var current_mission_index: int = 0
var completed_missions: Array[String] = []
var mission_progress: Dictionary = {} # mission_id -> int
var side_progress: Dictionary = {}    # side_id -> int
var completed_sides: Array[String] = []
var total_kills: int = 0
var total_crafted: int = 0
var total_pickups: int = 0

# Runtime flags
var game_active: bool = false
var game_paused: bool = false
var is_dead: bool = false
var is_victory: bool = false
var is_night: bool = false

# Settings (saved independently)
var settings := {
	"graphics_quality": 1, # 0=Low, 1=Medium, 2=High
	"sensitivity": 1.0,
	"music_volume": 0.65,
	"sfx_volume": 0.85,
	"target_fps": 30
}

var _save_on_load: bool = false
var pending_load_data: Dictionary = {}


func reset_new_game() -> void:
	level = 1
	xp = 0
	xp_to_next = 120
	max_health = 100.0
	max_hunger = 100.0
	max_stamina = 100.0
	health = 100.0
	hunger = 100.0
	stamina = 100.0
	inventory = {
		"knife": 1,
		"food": 2,
		"bandage": 1,
		"wood": 2,
		"cloth": 1
	}
	owned_weapons = ["knife"]
	equipped_weapon = "knife"
	weapon_mag = {
		"bow": 0,
		"pistol": 12,
		"rifle": 24
	}
	player_position = Vector3(0.0, 5.0, 102.0)
	time_of_day = 0.30
	day_count = 1
	discovered_zones = ["forest"]
	current_zone = "forest"
	collected_pickup_ids = []
	triggered_interactables = []
	placed_campfires = []
	is_near_campfire = false
	is_boss_defeated = false
	current_mission_index = 0
	completed_missions = []
	mission_progress = {}
	side_progress = {}
	completed_sides = []
	total_kills = 0
	total_crafted = 0
	total_pickups = 0
	is_dead = false
	is_victory = false
	game_paused = false
	_save_on_load = false
	pending_load_data = {}
	emit_signal("stats_changed")
	emit_signal("inventory_changed")
	emit_signal("weapon_changed", equipped_weapon)


func tick_survival(delta: float, is_sprinting: bool, is_moving: bool) -> void:
	if not game_active or game_paused or is_dead or is_victory:
		return

	# Gradual hunger decay (slower at campfire)
	var hunger_rate := 0.38 if not is_sprinting else 0.72
	if is_near_campfire:
		hunger_rate *= 0.4
	hunger = max(0.0, hunger - hunger_rate * delta)

	# Campfire warmth heals gently
	if is_near_campfire and health < max_health:
		health = min(max_health, health + 4.5 * delta)

	# Starvation damage if hunger is completely depleted
	if hunger <= 0.1:
		damage_player(1.6 * delta, true)

	# Stamina management
	var stam_regen_mult := 1.0
	if hunger < 25.0:
		stam_regen_mult = 0.45
	if is_near_campfire:
		stam_regen_mult *= 1.5

	if is_sprinting and is_moving:
		stamina = max(0.0, stamina - 18.0 * delta)
	else:
		var regen := 16.0 if not is_moving else 10.0
		stamina = min(max_stamina, stamina + regen * stam_regen_mult * delta)

	emit_signal("stats_changed")


func damage_player(amount: float, silent: bool = false) -> void:
	if is_dead or is_victory:
		return
	health = max(0.0, health - amount)
	if not silent and amount >= 1.0:
		AudioManager.play_sfx("player_hurt")
	emit_signal("stats_changed")
	if health <= 0.0:
		is_dead = true
		game_active = false
		emit_signal("player_died")


func heal_player(amount: float) -> void:
	health = min(max_health, health + amount)
	emit_signal("stats_changed")


func add_hunger(amount: float) -> void:
	hunger = min(max_hunger, hunger + amount)
	emit_signal("stats_changed")


func consume_stamina(amount: float) -> bool:
	if stamina < amount * 0.5:
		return false
	stamina = max(0.0, stamina - amount)
	emit_signal("stats_changed")
	return true


func add_item(item_id: String, qty: int = 1, notify: bool = true) -> void:
	if not GameData.ITEMS.has(item_id):
		return
	var info: Dictionary = GameData.ITEMS[item_id]
	var cur: int = int(inventory.get(item_id, 0))
	var max_s: int = int(info.get("max_stack", 50))
	inventory[item_id] = min(max_s, cur + qty)

	if info.get("category", "") == "weapon":
		if not owned_weapons.has(item_id):
			owned_weapons.append(item_id)
			if GameData.WEAPONS.has(item_id) and GameData.WEAPONS[item_id].get("type", "") == "ranged":
				if not weapon_mag.has(item_id):
					weapon_mag[item_id] = int(GameData.WEAPONS[item_id].get("mag_size", 1))
			# Auto-equip stronger ranged/melee on first pick
			if item_id in ["rifle", "pistol", "bow", "axe", "hammer"]:
				equip_weapon(item_id)

	if notify:
		emit_signal("notification", "+%d %s" % [qty, info["name"]], info.get("color", Color.WHITE))
	emit_signal("inventory_changed")

	# Check collect_item mission progress
	_check_mission_item(item_id)


func remove_item(item_id: String, qty: int = 1) -> bool:
	var cur: int = int(inventory.get(item_id, 0))
	if cur < qty:
		return false
	cur -= qty
	if cur <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = cur
	emit_signal("inventory_changed")
	return true


func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func use_item(item_id: String) -> bool:
	if not GameData.ITEMS.has(item_id):
		return false
	if get_item_count(item_id) <= 0:
		return false
	var info: Dictionary = GameData.ITEMS[item_id]
	var cat: String = info.get("category", "")
	if cat == "weapon":
		equip_weapon(item_id)
		return true
	if cat != "consumable":
		return false

	if info.get("place_campfire", false):
		emit_signal("campfire_requested", player_position)
		remove_item(item_id, 1)
		AudioManager.play_sfx("craft")
		emit_signal("notification", "Campfire placed!", Color(1.0, 0.65, 0.25))
		return true

	var healed := false
	if info.has("health"):
		if health < max_health:
			heal_player(float(info["health"]))
			healed = true
	if info.has("hunger"):
		if hunger < max_hunger:
			add_hunger(float(info["hunger"]))
			healed = true
	if not healed:
		emit_signal("notification", "Already at full capacity", Color(0.85, 0.85, 0.7))
		return false
	remove_item(item_id, 1)
	AudioManager.play_sfx("pickup")
	emit_signal("notification", "Used %s" % info["name"], Color(0.45, 0.95, 0.55))
	return true


func equip_weapon(weapon_id: String) -> void:
	if not owned_weapons.has(weapon_id):
		return
	equipped_weapon = weapon_id
	emit_signal("weapon_changed", weapon_id)
	AudioManager.play_sfx("ui_click")


func cycle_weapon() -> void:
	if owned_weapons.size() <= 1:
		return
	var idx := owned_weapons.find(equipped_weapon)
	idx = (idx + 1) % owned_weapons.size()
	equip_weapon(owned_weapons[idx])


func can_craft(recipe: Dictionary) -> bool:
	var req: Dictionary = recipe["req"]
	for k in req.keys():
		if get_item_count(k) < int(req[k]):
			return false
	return true


func craft_recipe(recipe: Dictionary) -> bool:
	if not can_craft(recipe):
		emit_signal("notification", "Not enough materials", Color(0.95, 0.45, 0.35))
		return false
	var req: Dictionary = recipe["req"]
	for k in req.keys():
		remove_item(k, int(req[k]))
	add_item(recipe["result"], int(recipe.get("qty", 1)), true)
	AudioManager.play_sfx("craft")
	total_crafted += 1
	add_xp(25)
	_advance_side("sq_crafter", 1)
	return true


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(xp_to_next * 1.32)
		max_health += 12.0
		max_stamina += 8.0
		health = max_health
		stamina = max_stamina
		emit_signal("level_up", level)
		emit_signal("notification", "LEVEL UP! Level %d" % level, Color(1.0, 0.88, 0.28))
		AudioManager.play_sfx("quest_complete")
	emit_signal("stats_changed")


func get_damage_bonus() -> float:
	return 1.0 + (level - 1) * 0.10


func get_current_mission() -> Dictionary:
	if current_mission_index >= GameData.MISSIONS.size():
		return {}
	return GameData.MISSIONS[current_mission_index]


func record_pickup(pickup_id: String, item_id: String, qty: int) -> void:
	if not pickup_id.is_empty() and not collected_pickup_ids.has(pickup_id):
		collected_pickup_ids.append(pickup_id)
	total_pickups += 1
	add_item(item_id, qty, true)
	AudioManager.play_sfx("pickup")
	add_xp(12)
	var m := get_current_mission()
	if not m.is_empty() and m["goal_type"] == "pickup_any":
		_advance_main_mission(m, 1)


func record_zone_entered(zone_id: String) -> void:
	current_zone = zone_id
	if not discovered_zones.has(zone_id):
		discovered_zones.append(zone_id)
		var zname: String = GameData.ZONES.get(zone_id, {}).get("name", zone_id)
		emit_signal("notification", "Discovered: %s" % zname, Color(0.95, 0.84, 0.42))
		add_xp(40)
		_advance_side("sq_explorer", 0, discovered_zones.size())
	var m := get_current_mission()
	if not m.is_empty() and m["goal_type"] == "zone" and m.get("goal_zone", "") == zone_id:
		_advance_main_mission(m, 1)


func record_position_check(pos: Vector3) -> void:
	player_position = pos
	var m := get_current_mission()
	if not m.is_empty() and m["goal_type"] == "reach":
		var gp: Vector2 = m["goal_pos"]
		var d := Vector2(pos.x, pos.z).distance_to(gp)
		if d <= float(m.get("goal_radius", 9.0)):
			_advance_main_mission(m, 1)


func record_interact(interact_id: String) -> void:
	if not triggered_interactables.has(interact_id):
		triggered_interactables.append(interact_id)
	var m := get_current_mission()
	if not m.is_empty() and m["goal_type"] == "interact" and m.get("goal_id", "") == interact_id:
		_advance_main_mission(m, 1)
	if interact_id == "escape_beacon":
		if is_boss_defeated or current_mission_index >= GameData.MISSIONS.size():
			is_victory = true
			game_active = false
			emit_signal("victory_triggered")
			AudioManager.play_sfx("quest_complete")
		else:
			emit_signal("notification", "Defeat Subject 09 first to unlock extraction!", Color(0.98, 0.55, 0.35))


func record_enemy_kill(enemy_type: String, xp_reward: int) -> void:
	total_kills += 1
	add_xp(xp_reward)
	_advance_side("sq_hunter", 1)
	if enemy_type == "boss":
		is_boss_defeated = true
		emit_signal("notification", "SUBJECT 09 DEFEATED!", Color(1.0, 0.85, 0.25))
		var m := get_current_mission()
		if not m.is_empty() and m["goal_type"] == "kill_boss":
			_advance_main_mission(m, 1)
		else:
			# Complete m9 if player beat boss ahead of mission order
			if not completed_missions.has("m9_boss"):
				mission_progress["m9_boss"] = 1


func _check_mission_item(item_id: String) -> void:
	var m := get_current_mission()
	if not m.is_empty() and m["goal_type"] == "collect_item" and m.get("goal_item", "") == item_id:
		var count := get_item_count(item_id)
		mission_progress[m["id"]] = count
		emit_signal("quest_updated", m["id"])
		if count >= int(m["goal_target"]):
			_complete_main_mission(m)


func _advance_main_mission(m: Dictionary, delta_val: int) -> void:
	var mid: String = m["id"]
	if completed_missions.has(mid):
		return
	var cur: int = int(mission_progress.get(mid, 0)) + delta_val
	mission_progress[mid] = cur
	emit_signal("quest_updated", mid)
	if cur >= int(m["goal_target"]):
		_complete_main_mission(m)


func _complete_main_mission(m: Dictionary) -> void:
	var mid: String = m["id"]
	if completed_missions.has(mid):
		return
	completed_missions.append(mid)
	AudioManager.play_sfx("quest_complete")
	add_xp(int(m.get("reward_xp", 100)))
	var rewards: Dictionary = m.get("reward_items", {})
	for r_id in rewards.keys():
		add_item(r_id, int(rewards[r_id]), false)
	emit_signal("notification", "COMPLETE: %s" % m["title"], Color(1.0, 0.86, 0.30))
	current_mission_index += 1
	emit_signal("quest_updated", mid)
	SaveManager.save_game()

	# Check if next mission is already pre-satisfied (e.g. visited zone, collected cores, killed boss)
	call_deferred("_check_presatisfied_mission")


func _check_presatisfied_mission() -> void:
	var m := get_current_mission()
	if m.is_empty():
		return
	match m["goal_type"]:
		"zone":
			if discovered_zones.has(m.get("goal_zone", "")):
				_advance_main_mission(m, 1)
		"collect_item":
			_check_mission_item(m.get("goal_item", ""))
		"interact":
			if triggered_interactables.has(m.get("goal_id", "")):
				_advance_main_mission(m, 1)
		"kill_boss":
			if is_boss_defeated:
				_advance_main_mission(m, 1)


func _advance_side(side_id: String, delta_val: int, absolute_val: int = -1) -> void:
	if completed_sides.has(side_id):
		return
	var sq: Dictionary = {}
	for s in GameData.SIDE_QUESTS:
		if s["id"] == side_id:
			sq = s
			break
	if sq.is_empty():
		return
	var val: int = absolute_val if absolute_val >= 0 else int(side_progress.get(side_id, 0)) + delta_val
	side_progress[side_id] = val
	emit_signal("quest_updated", side_id)
	if val >= int(sq["goal_target"]):
		completed_sides.append(side_id)
		AudioManager.play_sfx("quest_complete")
		add_xp(int(sq.get("reward_xp", 100)))
		var rewards: Dictionary = sq.get("reward_items", {})
		for k in rewards.keys():
			add_item(k, int(rewards[k]), false)
		emit_signal("notification", "COMPLETE: %s" % sq["title"], Color(0.55, 0.92, 0.98))


func to_save_dict() -> Dictionary:
	return {
		"version": 1,
		"health": health,
		"max_health": max_health,
		"hunger": hunger,
		"max_hunger": max_hunger,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"level": level,
		"xp": xp,
		"xp_to_next": xp_to_next,
		"inventory": inventory,
		"owned_weapons": owned_weapons,
		"equipped_weapon": equipped_weapon,
		"weapon_mag": weapon_mag,
		"player_position": [player_position.x, player_position.y, player_position.z],
		"time_of_day": time_of_day,
		"day_count": day_count,
		"discovered_zones": discovered_zones,
		"current_zone": current_zone,
		"collected_pickup_ids": collected_pickup_ids,
		"triggered_interactables": triggered_interactables,
		"placed_campfires": placed_campfires,
		"is_boss_defeated": is_boss_defeated,
		"current_mission_index": current_mission_index,
		"completed_missions": completed_missions,
		"mission_progress": mission_progress,
		"side_progress": side_progress,
		"completed_sides": completed_sides,
		"total_kills": total_kills,
		"total_crafted": total_crafted,
		"total_pickups": total_pickups
	}


func from_save_dict(d: Dictionary) -> void:
	health = float(d.get("health", 100.0))
	max_health = float(d.get("max_health", 100.0))
	hunger = float(d.get("hunger", 100.0))
	max_hunger = float(d.get("max_hunger", 100.0))
	stamina = float(d.get("stamina", 100.0))
	max_stamina = float(d.get("max_stamina", 100.0))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	xp_to_next = int(d.get("xp_to_next", 120))
	inventory = d.get("inventory", {"knife": 1}).duplicate()
	owned_weapons.clear()
	for w in d.get("owned_weapons", ["knife"]):
		owned_weapons.append(str(w))
	if owned_weapons.is_empty():
		owned_weapons.append("knife")
	equipped_weapon = str(d.get("equipped_weapon", owned_weapons[0]))
	weapon_mag = d.get("weapon_mag", {"bow": 0, "pistol": 12, "rifle": 24}).duplicate()
	var pp = d.get("player_position", [0.0, 5.0, 102.0])
	if pp is Array and pp.size() == 3:
		player_position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
	time_of_day = float(d.get("time_of_day", 0.30))
	day_count = int(d.get("day_count", 1))
	discovered_zones.clear()
	for z in d.get("discovered_zones", ["forest"]):
		discovered_zones.append(str(z))
	current_zone = str(d.get("current_zone", "forest"))
	collected_pickup_ids.clear()
	for p in d.get("collected_pickup_ids", []):
		collected_pickup_ids.append(str(p))
	triggered_interactables.clear()
	for t in d.get("triggered_interactables", []):
		triggered_interactables.append(str(t))
	placed_campfires = d.get("placed_campfires", []).duplicate()
	is_boss_defeated = bool(d.get("is_boss_defeated", false))
	current_mission_index = int(d.get("current_mission_index", 0))
	completed_missions.clear()
	for m in d.get("completed_missions", []):
		completed_missions.append(str(m))
	mission_progress = d.get("mission_progress", {}).duplicate()
	side_progress = d.get("side_progress", {}).duplicate()
	completed_sides.clear()
	for s in d.get("completed_sides", []):
		completed_sides.append(str(s))
	total_kills = int(d.get("total_kills", 0))
	total_crafted = int(d.get("total_crafted", 0))
	total_pickups = int(d.get("total_pickups", 0))
	is_dead = false
	is_victory = false
	game_paused = false
	emit_signal("stats_changed")
	emit_signal("inventory_changed")
	emit_signal("weapon_changed", equipped_weapon)
