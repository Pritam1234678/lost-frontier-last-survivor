class_name Enemy
extends CharacterBody3D

## Enemy AI supporting 4 archetypes: walker, mutant, guard (ranged), boss (multi-pattern).
## States: IDLE, PATROL, CHASE, ATTACK, HURT, DEAD.

enum State { IDLE, PATROL, CHASE, ATTACK, HURT, DEAD }

@export var enemy_type: String = "walker"

var max_hp: float = 60.0
var hp: float = 60.0
var damage: float = 12.0
var speed: float = 3.5
var detect_range: float = 22.0
var attack_range: float = 2.3
var attack_cooldown: float = 1.3
var xp_reward: int = 35
var is_ranged: bool = false
var is_boss: bool = false

var state: State = State.PATROL
var spawn_pos: Vector3
var patrol_target: Vector3
var player: Node3D

var _state_timer: float = 0.0
var _attack_timer: float = 0.0
var _anim_time: float = 0.0
var _body_pivot: Node3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _body_mat: StandardMaterial3D
var _boss_pattern: int = 0
var _base_color: Color = Color.WHITE
var _death_timer: float = 0.0
var _projectile_parent: Node3D


func setup(e_type: String, pos: Vector3, player_ref: Node3D, proj_parent: Node3D) -> void:
	enemy_type = e_type
	spawn_pos = pos
	patrol_target = pos
	global_position = pos
	player = player_ref
	_projectile_parent = proj_parent
	add_to_group("enemy")

	var cfg: Dictionary = GameData.ENEMIES.get(e_type, GameData.ENEMIES["walker"])
	max_hp = float(cfg["max_hp"])
	hp = max_hp
	damage = float(cfg["damage"])
	speed = float(cfg["speed"])
	detect_range = float(cfg["detect_range"])
	attack_range = float(cfg["attack_range"])
	attack_cooldown = float(cfg["attack_cooldown"])
	xp_reward = int(cfg["xp"])
	is_ranged = bool(cfg.get("ranged", false))
	is_boss = bool(cfg.get("is_boss", false))
	_base_color = cfg["color"]
	var sc: float = float(cfg.get("scale", 1.0))

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45 * sc
	cap.height = 1.65 * sc
	col.shape = cap
	col.position.y = 0.9 * sc
	add_child(col)

	_build_rig(sc)
	_pick_patrol_target()


func _build_rig(sc: float) -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _base_color
	_body_mat.roughness = 0.72

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = _base_color.darkened(0.35)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(1.0, 0.25, 0.18) if not is_boss else Color(0.95, 0.22, 1.0)

	# Torso
	var torso := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(0.68, 0.78, 0.36) * sc
	torso.mesh = tbox
	torso.material_override = _body_mat
	torso.position.y = 1.08 * sc
	_body_pivot.add_child(torso)

	# Head
	var head := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.42, 0.42, 0.42) * sc
	head.mesh = hbox
	head.material_override = dark_mat if not is_ranged else _body_mat
	head.position.y = 1.68 * sc
	_body_pivot.add_child(head)

	# Glowing eyes
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var ebox := BoxMesh.new()
		ebox.size = Vector3(0.08, 0.06, 0.05) * sc
		eye.mesh = ebox
		eye.material_override = eye_mat
		eye.position = Vector3(0.10 * side * sc, 1.71 * sc, -0.21 * sc)
		_body_pivot.add_child(eye)

	# Boss shoulder spikes
	if is_boss:
		for side in [-1, 1]:
			var sp := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.42, 0.65, 0.42) * sc
			sp.mesh = pm
			sp.material_override = dark_mat
			sp.position = Vector3(0.55 * side * sc, 1.62 * sc, 0)
			_body_pivot.add_child(sp)

	# Arms
	_left_arm = _make_limb(Vector3(0.22, 0.68, 0.22) * sc, Vector3(-0.48 * sc, 1.12 * sc, 0), dark_mat)
	_right_arm = _make_limb(Vector3(0.22, 0.68, 0.22) * sc, Vector3(0.48 * sc, 1.12 * sc, 0), dark_mat)

	# Guard rifle prop
	if is_ranged:
		var gun := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(0.12, 0.14, 0.85) * sc
		gun.mesh = gb
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.14, 0.15, 0.16)
		gun.material_override = gmat
		gun.position = Vector3(0, -0.15 * sc, -0.45 * sc)
		_right_arm.add_child(gun)

	# Legs
	_left_leg = _make_limb(Vector3(0.24, 0.68, 0.24) * sc, Vector3(-0.18 * sc, 0.36 * sc, 0), dark_mat)
	_right_leg = _make_limb(Vector3(0.24, 0.68, 0.24) * sc, Vector3(0.18 * sc, 0.36 * sc, 0), dark_mat)

	# Overhead floating HP bar
	var bar_bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(0.95 * (1.5 if is_boss else 1.0), 0.11, 0.04)
	bar_bg.mesh = bgm
	var bgmat := StandardMaterial3D.new()
	bgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.albedo_color = Color(0.12, 0.08, 0.08)
	bar_bg.material_override = bgmat
	bar_bg.position = Vector3(0, 2.25 * sc, 0)
	add_child(bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.91 * (1.5 if is_boss else 1.0), 0.08, 0.05)
	_hp_bar_fill.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(0.92, 0.22, 0.20) if not is_boss else Color(0.92, 0.24, 0.86)
	_hp_bar_fill.material_override = fmat
	_hp_bar_fill.position = Vector3(0, 2.25 * sc, 0.01)
	add_child(_hp_bar_fill)


func _make_limb(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	_body_pivot.add_child(m)
	return m


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_death_timer += delta
		rotation.x = lerpf(rotation.x, PI * 0.48, delta * 5.0)
		position.y -= delta * 0.15
		if _death_timer > 3.2:
			queue_free()
		return

	if GameState.game_paused or GameState.is_dead:
		return

	if not is_on_floor():
		velocity.y -= 20.0 * delta

	_attack_timer = maxf(0.0, _attack_timer - delta)
	_state_timer -= delta

	var dist_to_player := 999.0
	var dir_to_player := Vector3.ZERO
	if player != null and is_instance_valid(player):
		var delta_p := player.global_position - global_position
		delta_p.y = 0
		dist_to_player = delta_p.length()
		if dist_to_player > 0.01:
			dir_to_player = delta_p / dist_to_player

	# Nighttime increases detection & aggression slightly
	var eff_detect := detect_range * (1.28 if GameState.is_night else 1.0)
	var eff_speed := speed * (1.14 if GameState.is_night else 1.0)

	# Keep overhead HP bar oriented toward camera
	var cam := get_viewport().get_camera_3d()
	if cam != null and _hp_bar_fill != null:
		var bar_parent := _hp_bar_fill.get_parent()
		_hp_bar_fill.look_at(cam.global_position, Vector3.UP)

	match state:
		State.IDLE:
			velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
			if dist_to_player < eff_detect:
				state = State.CHASE
				AudioManager.play_sfx("boss_roar" if is_boss else "enemy_growl", 0.1, 0.55)
			elif _state_timer <= 0.0:
				_pick_patrol_target()
				state = State.PATROL

		State.PATROL:
			if dist_to_player < eff_detect:
				state = State.CHASE
				AudioManager.play_sfx("boss_roar" if is_boss else "enemy_growl", 0.1, 0.55)
			else:
				var dp := patrol_target - global_position
				dp.y = 0
				if dp.length() < 1.5 or _state_timer <= 0.0:
					state = State.IDLE
					_state_timer = randf_range(1.2, 2.8)
				else:
					var d := dp.normalized()
					velocity.x = d.x * eff_speed * 0.45
					velocity.z = d.z * eff_speed * 0.45
					_face_dir(d, delta)

		State.CHASE:
			if dist_to_player > eff_detect * 1.65:
				state = State.PATROL
				_pick_patrol_target()
			elif dist_to_player <= attack_range:
				state = State.ATTACK
			else:
				velocity.x = dir_to_player.x * eff_speed
				velocity.z = dir_to_player.z * eff_speed
				_face_dir(dir_to_player, delta)

		State.ATTACK:
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
			if dir_to_player.length() > 0.01:
				_face_dir(dir_to_player, delta)
			if dist_to_player > attack_range * 1.25:
				state = State.CHASE
			elif _attack_timer <= 0.0:
				_perform_attack(dir_to_player)

		State.HURT:
			velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
			if _state_timer <= 0.0:
				_body_mat.albedo_color = _base_color
				state = State.CHASE

	move_and_slide()
	_animate(delta)


func _perform_attack(dir: Vector3) -> void:
	_attack_timer = attack_cooldown
	var dmg_mult := 1.18 if GameState.is_night else 1.0

	if is_boss:
		_boss_pattern = (_boss_pattern + 1) % 3
		if _boss_pattern == 0:
			# Heavy slam
			AudioManager.play_sfx("boss_roar", 0.05, 0.8)
			if player != null and player.global_position.distance_to(global_position) < attack_range + 2.0:
				GameState.damage_player(damage * 1.25 * dmg_mult)
		elif _boss_pattern == 1:
			# Shockwave lunge burst
			velocity += dir * 10.0
			if player != null and player.global_position.distance_to(global_position) < attack_range + 1.4:
				GameState.damage_player(damage * dmg_mult)
		else:
			# Acid/energy spit projectile
			_fire_projectile(dir, damage * 0.78 * dmg_mult, 26.0)
		return

	if is_ranged:
		AudioManager.play_sfx("pistol_shot", 0.08, 0.55)
		_fire_projectile(dir, damage * dmg_mult, 36.0)
	else:
		AudioManager.play_sfx("hit", 0.1, 0.45)
		if player != null and player.global_position.distance_to(global_position) <= attack_range + 0.85:
			GameState.damage_player(damage * dmg_mult)


func _fire_projectile(dir: Vector3, dmg: float, spd: float) -> void:
	if _projectile_parent == null:
		return
	var p := Projectile.new()
	_projectile_parent.add_child(p)
	var origin := global_position + Vector3(0, 1.45 if not is_boss else 2.2, 0) + dir * 0.9
	p.setup(origin, dir, spd, dmg, false, false)


func take_damage(amount: float, knock_dir: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD:
		return
	hp = maxf(0.0, hp - amount)
	AudioManager.play_sfx("hit", 0.1, 0.75)
	_body_mat.albedo_color = Color(1.0, 0.35, 0.35)
	if knock_dir.length() > 0.01 and not is_boss:
		velocity.x += knock_dir.x * 5.0
		velocity.z += knock_dir.z * 5.0

	if _hp_bar_fill != null:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		_hp_bar_fill.scale.x = maxf(0.001, ratio)

	if hp <= 0.0:
		state = State.DEAD
		_death_timer = 0.0
		collision_layer = 0
		collision_mask = 0
		GameState.record_enemy_kill(enemy_type, xp_reward)
		if _hp_bar_fill != null:
			_hp_bar_fill.visible = false
	else:
		state = State.HURT
		_state_timer = 0.16


func _pick_patrol_target() -> void:
	var ang := randf() * TAU
	var rad := randf_range(4.0, 12.0)
	patrol_target = spawn_pos + Vector3(cos(ang) * rad, 0, sin(ang) * rad)
	_state_timer = randf_range(3.0, 6.0)


func _face_dir(dir: Vector3, delta: float) -> void:
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, delta * 8.0)


func _animate(delta: float) -> void:
	var hspd := Vector2(velocity.x, velocity.z).length()
	if hspd > 0.3:
		_anim_time += delta * (hspd * 1.9)
		var sw := sin(_anim_time) * 0.55
		_left_leg.rotation.x = sw
		_right_leg.rotation.x = -sw
		if not is_ranged:
			_left_arm.rotation.x = -sw * 0.65 - 0.35
			_right_arm.rotation.x = sw * 0.65 - 0.35
	else:
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 8.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 8.0)
