class_name Pickup
extends Area3D

## Collectible item pickup placed around the island with gentle floating animation.

@export var pickup_id: String = ""
@export var item_id: String = "wood"
@export var quantity: int = 1

var _base_y: float = 0.0
var _time: float = 0.0
var _mesh: MeshInstance3D


func setup(p_id: String, i_id: String, qty: int, world_pos: Vector3) -> void:
	pickup_id = p_id
	item_id = i_id
	quantity = qty
	global_position = world_pos
	_base_y = world_pos.y
	add_to_group("pickup")

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.85
	col.shape = sph
	add_child(col)

	var info: Dictionary = GameData.ITEMS.get(item_id, {})
	var color: Color = info.get("color", Color(0.95, 0.82, 0.35))
	var cat: String = info.get("category", "resource")

	_mesh = MeshInstance3D.new()
	if cat == "weapon":
		var b := BoxMesh.new()
		b.size = Vector3(0.28, 0.22, 0.95)
		_mesh.mesh = b
	elif cat == "consumable":
		var b := BoxMesh.new()
		b.size = Vector3(0.46, 0.34, 0.34)
		_mesh.mesh = b
	elif item_id == "rare_component" or item_id == "story_clue":
		var c := PrismMesh.new()
		c.size = Vector3(0.55, 0.65, 0.55)
		_mesh.mesh = c
	else:
		var c := CylinderMesh.new()
		c.top_radius = 0.28
		c.bottom_radius = 0.32
		c.height = 0.42
		_mesh.mesh = c

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.55 if cat in ["weapon", "quest"] or item_id == "rare_component" else 0.22
	mat.roughness = 0.45
	_mesh.material_override = mat
	_mesh.position.y = 0.55
	add_child(_mesh)


func get_label() -> String:
	var info: Dictionary = GameData.ITEMS.get(item_id, {})
	var nm: String = info.get("name", item_id)
	return "Pick up %s x%d" % [nm, quantity]


func collect() -> void:
	GameState.record_pickup(pickup_id, item_id, quantity)
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	if _mesh != null:
		_mesh.rotation.y += delta * 1.4
		_mesh.position.y = 0.55 + sin(_time * 2.8) * 0.14
