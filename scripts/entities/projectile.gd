class_name Projectile
extends Node3D

## Lightweight mobile projectile for bow arrows, player bullets, and guard rounds.

var direction: Vector3 = Vector3.FORWARD
var speed: float = 48.0
var damage: float = 20.0
var max_distance: float = 55.0
var from_player: bool = true
var traveled: float = 0.0
var _mesh: MeshInstance3D


func setup(origin: Vector3, dir: Vector3, spd: float, dmg: float, is_player: bool, is_arrow: bool = false) -> void:
	global_position = origin
	direction = dir.normalized()
	speed = spd
	damage = dmg
	from_player = is_player
	look_at(global_position + direction, Vector3.UP)

	_mesh = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if is_arrow:
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.05, 0.85)
		_mesh.mesh = box
		mat.albedo_color = Color(0.86, 0.68, 0.34)
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.06, 0.42)
		_mesh.mesh = box
		mat.albedo_color = Color(1.0, 0.90, 0.42) if is_player else Color(1.0, 0.32, 0.25)
	_mesh.material_override = mat
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	var step := speed * delta
	var from := global_position
	var to := from + direction * step

	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit["collider"]
		if from_player and col is Node and col.is_in_group("enemy"):
			if col.has_method("take_damage"):
				col.take_damage(damage, direction)
			queue_free()
			return
		elif not from_player and col is Node and col.is_in_group("player"):
			GameState.damage_player(damage)
			queue_free()
			return
		elif not (col is Node and (col.is_in_group("player") if from_player else col.is_in_group("enemy"))):
			queue_free()
			return

	global_position = to
	traveled += step
	if traveled >= max_distance:
		queue_free()
