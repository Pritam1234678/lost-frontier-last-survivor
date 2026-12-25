extends Node3D

## Main playable island scene orchestrator.

var _day_night: Node3D
var _world: Node3D
var _projectiles: Node3D
var _player: PlayerController
var _hud: GameHUD
var _panels: GamePanels


func _ready() -> void:
	get_tree().paused = false
	GameState.game_active = true
	GameState.game_paused = false

	# Dynamic day/night sky & lighting
	var dn_script := load("res://scripts/world/day_night.gd")
	_day_night = Node3D.new()
	_day_night.set_script(dn_script)
	add_child(_day_night)

	# Projectile container
	_projectiles = Node3D.new()
	_projectiles.name = "Projectiles"
	add_child(_projectiles)

	# Snap player spawn to exact ground height
	var sx := GameState.player_position.x
	var sz := GameState.player_position.z
	var sy := TerrainUtils.get_height(sx, sz) + 1.2
	GameState.player_position = Vector3(sx, sy, sz)

	# Player character
	_player = PlayerController.new()
	_player.name = "Player"
	add_child(_player)
	_player.setup(_projectiles)

	# 3D island world (terrain, 5 zones, pickups, enemies, boss)
	var wb_script := load("res://scripts/world/world_builder.gd")
	_world = Node3D.new()
	_world.set_script(wb_script)
	add_child(_world)
	_world.build_world(_player, _projectiles)

	# Mobile Touch HUD
	_hud = GameHUD.new()
	add_child(_hud)
	_hud.setup(_player)

	# Modal UI Panels (Pause, Inventory, Crafting, Quests, Settings, Death, Victory)
	_panels = GamePanels.new()
	add_child(_panels)

	_hud.pause_pressed.connect(_panels.show_pause)
	_hud.inventory_pressed.connect(_panels.show_inventory)
	_hud.craft_pressed.connect(_panels.show_crafting)

	SaveManager.apply_settings()
	GameState.emit_signal("notification", "Survive the crash. Gather supplies nearby!", Color(1.0, 0.88, 0.38))
