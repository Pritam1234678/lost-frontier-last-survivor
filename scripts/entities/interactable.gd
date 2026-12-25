class_name Interactable
extends Node3D

## World interactive objects: campfires, radio tower, intel terminals, hidden cave, escape beacon.

@export var interact_id: String = ""
@export var prompt_text: String = "Interact"
@export var is_campfire: bool = false
@export var message_on_use: String = ""

var _beacon_mesh: MeshInstance3D
var _light: OmniLight3D
var _time: float = 0.0
var _used: bool = false


func setup(i_id: String, label: String, world_pos: Vector3, campfire: bool = false, msg: String = "") -> void:
	interact_id = i_id
	prompt_text = label
	is_campfire = campfire
	message_on_use = msg
	global_position = world_pos
	add_to_group("interactable")
	if is_campfire:
		add_to_group("campfire")

	if is_campfire:
		_build_campfire()
	elif i_id == "escape_beacon":
		_build_escape_beacon()
	elif i_id in ["military_terminal", "lab_terminal", "radio_tower"]:
		_build_terminal()
	else:
		_build_marker()


func _build_campfire() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.45, 0.44, 0.42)
	for i in range(7):
		var ang := i * TAU / 7.0
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.22, 0.28)
		st.mesh = bm
		st.material_override = stone_mat
		st.position = Vector3(cos(ang) * 0.72, 0.11, sin(ang) * 0.72)
		st.rotation.y = ang
		add_child(st)

	var log_mat := StandardMaterial3D.new()
	log_mat.albedo_color = Color(0.36, 0.22, 0.12)
	for i in range(3):
		var lg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 1.05
		lg.mesh = cm
		lg.material_override = log_mat
		lg.position = Vector3(0, 0.14, 0)
		lg.rotation = Vector3(0, i * 1.05, PI * 0.48)
		add_child(lg)

	_beacon_mesh = MeshInstance3D.new()
	var cone := PrismMesh.new()
	cone.size = Vector3(0.55, 0.95, 0.55)
	_beacon_mesh.mesh = cone
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.55, 0.12)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.48, 0.08)
	fmat.emission_energy_multiplier = 2.2
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mesh.material_override = fmat
	_beacon_mesh.position = Vector3(0, 0.58, 0)
	add_child(_beacon_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.24)
	_light.light_energy = 2.8
	_light.omni_range = 12.0
	_light.position = Vector3(0, 1.2, 0)
	add_child(_light)


func _build_terminal() -> void:
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 1.65, 0.65)
	body.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.28, 0.30)
	body.material_override = mat
	body.position = Vector3(0, 0.82, 0)
	add_child(body)

	_beacon_mesh = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.85, 0.52, 0.08)
	_beacon_mesh.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.18, 0.92, 0.78)
	smat.emission_enabled = true
	smat.emission = Color(0.18, 0.92, 0.78)
	smat.emission_energy_multiplier = 1.8
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mesh.material_override = smat
	_beacon_mesh.position = Vector3(0, 1.22, 0.33)
	add_child(_beacon_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.22, 0.95, 0.82)
	_light.light_energy = 1.8
	_light.omni_range = 8.0
	_light.position = Vector3(0, 1.6, 0.5)
	add_child(_light)


func _build_escape_beacon() -> void:
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.2
	bm.bottom_radius = 1.5
	bm.height = 0.6
	base.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.36, 0.40)
	base.material_override = mat
	base.position = Vector3(0, 0.3, 0)
	add_child(base)

	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = 0.14
	mm.bottom_radius = 0.24
	mm.height = 4.6
	mast.mesh = mm
	mast.material_override = mat
	mast.position = Vector3(0, 2.6, 0)
	add_child(mast)

	_beacon_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.52
	_beacon_mesh.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.35, 1.0, 0.45)
	smat.emission_enabled = true
	smat.emission = Color(0.25, 1.0, 0.42)
	smat.emission_energy_multiplier = 2.6
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon_mesh.material_override = smat
	_beacon_mesh.position = Vector3(0, 5.1, 0)
	add_child(_beacon_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.35, 1.0, 0.50)
	_light.light_energy = 3.2
	_light.omni_range = 16.0
	_light.position = Vector3(0, 5.2, 0)
	add_child(_light)


func _build_marker() -> void:
	_beacon_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.55
	cm.height = 1.6
	_beacon_mesh.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.78, 0.28)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.72, 0.22)
	mat.emission_energy_multiplier = 1.4
	_beacon_mesh.material_override = mat
	_beacon_mesh.position = Vector3(0, 1.0, 0)
	add_child(_beacon_mesh)


func interact() -> void:
	if is_campfire:
		GameState.heal_player(18.0)
		GameState.stamina = GameState.max_stamina
		GameState.emit_signal("stats_changed")
		GameState.emit_signal("notification", "Warmed by campfire (+HP & Stamina)", Color(1.0, 0.68, 0.28))
		AudioManager.play_sfx("craft")
		return
	if not message_on_use.is_empty():
		GameState.emit_signal("notification", message_on_use, Color(0.75, 0.94, 1.0))
	AudioManager.play_sfx("pickup")
	GameState.record_interact(interact_id)
	_used = true


func _process(delta: float) -> void:
	_time += delta
	if is_campfire and _beacon_mesh != null:
		var s := 0.92 + sin(_time * 9.5) * 0.14
		_beacon_mesh.scale = Vector3(s, 0.9 + cos(_time * 12.0) * 0.18, s)
		if _light != null:
			_light.light_energy = 2.6 + sin(_time * 11.0) * 0.45
	elif interact_id == "escape_beacon" and _light != null:
		_light.light_energy = 2.4 + sin(_time * 4.0) * 1.4
