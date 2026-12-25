class_name PlayerController
extends CharacterBody3D

## Third-person survivor character with articulated rig, smooth camera orbit,
## multi-touch mobile controls + keyboard/mouse fallback, melee & ranged combat.

signal interact_prompt_changed(text: String)
signal ammo_changed(mag: int, reserve: int, reloading: bool)
signal hit_flash(intensity: float)

const WALK_SPEED := 5.8
const SPRINT_SPEED := 9.6
const CROUCH_SPEED := 3.2
const JUMP_VEL := 8.4
const GRAVITY := 21.0

var move_input: Vector2 = Vector2.ZERO
var sprint_held: bool = false
var crouch_held: bool = false

var cam_yaw: float = 0.0
var cam_pitch: float = -0.26
var cam_pivot: Node3D
var camera: Camera3D
var cam_shake: float = 0.0

var _body_pivot: Node3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _weapon_mesh: MeshInstance3D
var _weapon_mat: StandardMaterial3D

var _attack_timer: float = 0.0
var _reload_timer: float = 0.0
var _is_reloading: bool = false
var _anim_time: float = 0.0
var _footstep_timer: float = 0.0
var _zone_check_timer: float = 0.0
var _swing_timer: float = 0.0
var _current_interact_target: Node = null
var _projectile_parent: Node3D
var _save_timer: float = 0.0


func setup(proj_parent: Node3D) -> void:
	_projectile_parent = proj_parent
	add_to_group("player")
	global_position = GameState.player_position

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.65
	col.shape = cap
	col.position.y = 0.88
	add_child(col)

	_build_survivor_rig()
	_build_camera()

	GameState.weapon_changed.connect(_on_weapon_changed)
	_on_weapon_changed(GameState.equipped_weapon)


func _build_survivor_rig() -> void:
	_body_pivot = Node3D.new()
	add_child(_body_pivot)

	var jacket := StandardMaterial3D.new()
	jacket.albedo_color = Color(0.22, 0.36, 0.28) # Olive survival jacket
	jacket.roughness = 0.75

	var pants := StandardMaterial3D.new()
	pants.albedo_color = Color(0.20, 0.22, 0.26)

	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.84, 0.66, 0.52)

	var pack_mat := StandardMaterial3D.new()
	pack_mat.albedo_color = Color(0.42, 0.32, 0.20)

	# Torso
	var torso := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(0.56, 0.68, 0.30)
	torso.mesh = tbox
	torso.material_override = jacket
	torso.position.y = 1.04
	_body_pivot.add_child(torso)

	# Survival Backpack
	var pack := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.44, 0.52, 0.22)
	pack.mesh = pbox
	pack.material_override = pack_mat
	pack.position = Vector3(0, 1.08, 0.24)
	_body_pivot.add_child(pack)

	# Head + cap
	var head := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(0.36, 0.36, 0.36)
	head.mesh = hbox
	head.material_override = skin
	head.position.y = 1.58
	_body_pivot.add_child(head)

	var cap_m := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.40, 0.14, 0.42)
	cap_m.mesh = cb
	cap_m.material_override = pants
	cap_m.position = Vector3(0, 1.76, -0.02)
	_body_pivot.add_child(cap_m)

	# Limbs
	_left_arm = _make_limb(Vector3(0.18, 0.58, 0.18), Vector3(-0.39, 1.06, 0), jacket)
	_right_arm = _make_limb(Vector3(0.18, 0.58, 0.18), Vector3(0.39, 1.06, 0), jacket)
	_left_leg = _make_limb(Vector3(0.20, 0.66, 0.20), Vector3(-0.15, 0.34, 0), pants)
	_right_leg = _make_limb(Vector3(0.20, 0.66, 0.20), Vector3(0.15, 0.34, 0), pants)

	# Equipped weapon placeholder mesh
	_weapon_mesh = MeshInstance3D.new()
	_weapon_mat = StandardMaterial3D.new()
	_weapon_mat.albedo_color = Color(0.65, 0.68, 0.72)
	_weapon_mesh.material_override = _weapon_mat
	_weapon_mesh.position = Vector3(0.0, -0.18, -0.34)
	_right_arm.add_child(_weapon_mesh)


func _make_limb(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	_body_pivot.add_child(m)
	return m


func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.75, 0)
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.position = Vector3(0.65, 0.95, 5.2)
	camera.fov = 66.0
	camera.far = 280.0
	cam_pivot.add_child(camera)
	camera.current = true


func rotate_camera(dx: float, dy: float) -> void:
	var sens: float = float(GameState.settings.get("sensitivity", 1.0)) * 0.0052
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch - dy * sens, -0.92, 0.42)


func trigger_jump() -> void:
	if is_on_floor() and GameState.consume_stamina(8.0):
		velocity.y = JUMP_VEL
		AudioManager.play_sfx("footstep", 0.15, 0.6)


func trigger_attack() -> void:
	if not GameState.game_active or GameState.game_paused or GameState.is_dead:
		return
	if _attack_timer > 0.0 or _is_reloading:
		return

	var wid := GameState.equipped_weapon
	if not GameData.WEAPONS.has(wid):
		return
	var w: Dictionary = GameData.WEAPONS[wid]
	if w["type"] == "melee":
		if not GameState.consume_stamina(float(w.get("stamina_cost", 6.0))):
			GameState.emit_signal("notification", "Low stamina!", Color(0.95, 0.65, 0.25))
			return
		_attack_timer = float(w["cooldown"])
		_swing_timer = 0.24
		cam_shake = maxf(cam_shake, float(w.get("shake", 0.1)))
		AudioManager.play_sfx(w.get("sound", "melee_swing"), 0.08, 0.8)
		_do_melee_hit(w)
	else:
		var mag: int = int(GameState.weapon_mag.get(wid, 0))
		if mag <= 0:
			trigger_reload()
			return
		GameState.weapon_mag[wid] = mag - 1
		_attack_timer = float(w["cooldown"])
		cam_shake = maxf(cam_shake, float(w.get("shake", 0.1)))
		AudioManager.play_sfx(w.get("sound", "pistol_shot"), 0.06, 0.85)
		_do_ranged_shot(w)
		_emit_ammo()
		if GameState.weapon_mag[wid] <= 0 and GameState.get_item_count(w.get("ammo_item", "")) > 0:
			trigger_reload()


func trigger_reload() -> void:
	if _is_reloading:
		return
	var wid := GameState.equipped_weapon
	if not GameData.WEAPONS.has(wid):
		return
	var w: Dictionary = GameData.WEAPONS[wid]
	if w["type"] != "ranged":
		return
	var ammo_id: String = w.get("ammo_item", "")
	var mag_size: int = int(w.get("mag_size", 1))
	var cur_mag: int = int(GameState.weapon_mag.get(wid, 0))
	if cur_mag >= mag_size:
		return
	if GameState.get_item_count(ammo_id) <= 0:
		GameState.emit_signal("notification", "Out of ammo!", Color(0.95, 0.42, 0.32))
		return
	_is_reloading = true
	_reload_timer = float(w.get("reload_time", 1.1))
	AudioManager.play_sfx("reload", 0.04, 0.75)
	_emit_ammo()


func trigger_interact() -> void:
	if _current_interact_target == null or not is_instance_valid(_current_interact_target):
		return
	if _current_interact_target.has_method("collect"):
		_current_interact_target.collect()
	elif _current_interact_target.has_method("interact"):
		_current_interact_target.interact()


func _do_melee_hit(w: Dictionary) -> void:
	var rng: float = float(w["range"])
	var dmg: float = float(w["damage"]) * GameState.get_damage_bonus()
	var fwd := -_body_pivot.global_transform.basis.z
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e):
			continue
		var d: Vector3 = e.global_position - global_position
		d.y = 0
		if d.length() <= rng:
			if d.length() < 1.2 or fwd.dot(d.normalized()) > 0.15:
				e.take_damage(dmg, d.normalized())
				hit_any = true
	if hit_any:
		emit_signal("hit_flash", 0.35)


func _do_ranged_shot(w: Dictionary) -> void:
	if _projectile_parent == null:
		return
	var dmg: float = float(w["damage"]) * GameState.get_damage_bonus()
	var spd: float = float(w.get("projectile_speed", 70.0))
	var dir := -camera.global_transform.basis.z.normalized()
	var origin := camera.global_position + dir * 2.2
	# Keep shot starting near chest height if camera is close
	var chest := global_position + Vector3(0, 1.38, 0)
	var target := origin + dir * 45.0
	var shot_dir := (target - chest).normalized()

	var p := Projectile.new()
	_projectile_parent.add_child(p)
	p.setup(chest + shot_dir * 0.7, shot_dir, spd, dmg, true, GameState.equipped_weapon == "bow")


func _on_weapon_changed(wid: String) -> void:
	_is_reloading = false
	_reload_timer = 0.0
	if _weapon_mesh == null:
		return
	var bm := BoxMesh.new()
	match wid:
		"knife":
			bm.size = Vector3(0.06, 0.08, 0.44)
			_weapon_mat.albedo_color = Color(0.82, 0.85, 0.90)
		"axe":
			bm.size = Vector3(0.14, 0.24, 0.72)
			_weapon_mat.albedo_color = Color(0.62, 0.44, 0.26)
		"hammer":
			bm.size = Vector3(0.26, 0.26, 0.85)
			_weapon_mat.albedo_color = Color(0.42, 0.44, 0.48)
		"bow":
			bm.size = Vector3(0.08, 0.82, 0.16)
			_weapon_mat.albedo_color = Color(0.66, 0.42, 0.20)
		"pistol":
			bm.size = Vector3(0.10, 0.16, 0.38)
			_weapon_mat.albedo_color = Color(0.22, 0.24, 0.28)
		"rifle":
			bm.size = Vector3(0.11, 0.18, 0.82)
			_weapon_mat.albedo_color = Color(0.18, 0.22, 0.18)
		_:
			bm.size = Vector3(0.1, 0.1, 0.3)
	_weapon_mesh.mesh = bm
	_emit_ammo()


func _emit_ammo() -> void:
	var wid := GameState.equipped_weapon
	var w: Dictionary = GameData.WEAPONS.get(wid, {})
	if w.get("type", "melee") == "ranged":
		var ammo_id: String = w.get("ammo_item", "")
		emit_signal("ammo_changed", int(GameState.weapon_mag.get(wid, 0)), GameState.get_item_count(ammo_id), _is_reloading)
	else:
		emit_signal("ammo_changed", -1, -1, false)


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.game_paused or GameState.is_dead:
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)
	_swing_timer = maxf(0.0, _swing_timer - delta)

	if _is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()

	# Combine mobile touch input + keyboard fallback (for desktop testing)
	var inp := move_input
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb.length() > 0.05:
		inp = kb
	if Input.is_key_pressed(KEY_W): inp.y -= 1
	if Input.is_key_pressed(KEY_S): inp.y += 1
	if Input.is_key_pressed(KEY_A): inp.x -= 1
	if Input.is_key_pressed(KEY_D): inp.x += 1
	if inp.length() > 1.0:
		inp = inp.normalized()

	var is_moving := inp.length() > 0.08
	var sprinting := (sprint_held or Input.is_key_pressed(KEY_SHIFT)) and not crouch_held and GameState.stamina > 3.0 and is_moving
	var spd := CROUCH_SPEED if crouch_held else (SPRINT_SPEED if sprinting else WALK_SPEED)

	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var move_dir := (cam_basis * Vector3(inp.x, 0, inp.y))
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()
		velocity.x = lerpf(velocity.x, move_dir.x * spd, delta * 12.0)
		velocity.z = lerpf(velocity.z, move_dir.z * spd, delta * 12.0)
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		_body_pivot.rotation.y = lerp_angle(_body_pivot.rotation.y, target_yaw, delta * 10.0)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_key_pressed(KEY_SPACE):
		trigger_jump()

	move_and_slide()

	# Keep inside island boundaries
	var radial := Vector2(global_position.x, global_position.z)
	if radial.length() > 162.0:
		radial = radial.normalized() * 162.0
		global_position.x = radial.x
		global_position.z = radial.y

	# Prevent drowning below water line
	if global_position.y < TerrainUtils.WATER_LEVEL - 0.65:
		global_position.y = TerrainUtils.WATER_LEVEL - 0.65
		velocity.y = maxf(0.0, velocity.y)

	# Camera pivot transform + gentle shake
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
	cam_pivot.position.y = lerpf(cam_pivot.position.y, 1.25 if crouch_held else 1.75, delta * 10.0)
	if cam_shake > 0.005:
		camera.h_offset = randf_range(-cam_shake, cam_shake) * 0.45
		camera.v_offset = randf_range(-cam_shake, cam_shake) * 0.45
		cam_shake = lerpf(cam_shake, 0.0, delta * 14.0)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	# Survival ticks & zone / campfire checks
	GameState.tick_survival(delta, sprinting, is_moving)
	_zone_check_timer += delta
	if _zone_check_timer >= 0.3:
		_zone_check_timer = 0.0
		GameState.record_position_check(global_position)
		var zid := TerrainUtils.get_zone_at(global_position.x, global_position.z)
		if zid != GameState.current_zone or not GameState.discovered_zones.has(zid):
			GameState.record_zone_entered(zid)
		_check_campfire_warmth()
		_update_interact_target()

	# Autosave every 45 seconds
	_save_timer += delta
	if _save_timer >= 45.0:
		_save_timer = 0.0
		SaveManager.save_game()

	_animate(delta, is_moving, sprinting)


func _finish_reload() -> void:
	_is_reloading = false
	var wid := GameState.equipped_weapon
	var w: Dictionary = GameData.WEAPONS.get(wid, {})
	var ammo_id: String = w.get("ammo_item", "")
	var mag_size: int = int(w.get("mag_size", 1))
	var cur_mag: int = int(GameState.weapon_mag.get(wid, 0))
	var need := mag_size - cur_mag
	var avail := GameState.get_item_count(ammo_id)
	var take := mini(need, avail)
	if take > 0:
		GameState.remove_item(ammo_id, take)
		GameState.weapon_mag[wid] = cur_mag + take
	_emit_ammo()


func _check_campfire_warmth() -> void:
	var warm := false
	for cf in get_tree().get_nodes_in_group("campfire"):
		if is_instance_valid(cf) and cf.global_position.distance_to(global_position) < 6.5:
			warm = true
			break
	GameState.is_near_campfire = warm


func _update_interact_target() -> void:
	var best: Node = null
	var best_d := 4.4
	for p in get_tree().get_nodes_in_group("pickup"):
		if is_instance_valid(p):
			var d: float = p.global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = p
	for it in get_tree().get_nodes_in_group("interactable"):
		if is_instance_valid(it):
			var d: float = it.global_position.distance_to(global_position)
			if d < best_d + 0.8:
				best_d = d
				best = it
	_current_interact_target = best
	if best == null:
		emit_signal("interact_prompt_changed", "")
	elif best.has_method("get_label"):
		emit_signal("interact_prompt_changed", best.get_label())
	else:
		emit_signal("interact_prompt_changed", best.prompt_text)


func _animate(delta: float, moving: bool, sprinting: bool) -> void:
	if moving and is_on_floor():
		var freq := 12.5 if sprinting else (6.0 if crouch_held else 8.8)
		_anim_time += delta * freq
		var sw := sin(_anim_time) * (0.68 if sprinting else 0.48)
		_left_leg.rotation.x = sw
		_right_leg.rotation.x = -sw
		_left_arm.rotation.x = -sw * 0.75
		if _swing_timer <= 0.0:
			_right_arm.rotation.x = sw * 0.65
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28 if sprinting else 0.42
			AudioManager.play_sfx("footstep", 0.12, 0.35)
	else:
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 10.0)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 10.0)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, delta * 10.0)
		if _swing_timer <= 0.0:
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, delta * 10.0)

	if _swing_timer > 0.0:
		_right_arm.rotation.x = -1.45 * sin((_swing_timer / 0.24) * PI)
	_body_pivot.scale.y = lerpf(_body_pivot.scale.y, 0.74 if crouch_held else 1.0, delta * 10.0)
