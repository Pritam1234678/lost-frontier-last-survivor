extends Node3D

## Builds the entire 3D island, terrain mesh + collider, water, all 5 zones,
## props, pickups, interactables, enemies, boss, and active quest waypoint beacon.

var _mat_grass: StandardMaterial3D
var _mat_rock: StandardMaterial3D
var _mat_bark: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_concrete: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_lab: StandardMaterial3D
var _mat_leaves: StandardMaterial3D
var _mat_dark_leaves: StandardMaterial3D
var _mat_roof: StandardMaterial3D

var _player: Node3D
var _projectile_parent: Node3D
var _waypoint_beacon: Node3D


func build_world(player_ref: Node3D, proj_parent: Node3D) -> void:
	_player = player_ref
	_projectile_parent = proj_parent
	_init_materials()
	_build_terrain()
	_build_water()
	_build_zone_crash_forest()
	_build_zone_village()
	_build_zone_military()
	_build_zone_dark_forest()
	_build_zone_facility()
	_scatter_forest_and_rocks()
	_spawn_pickups()
	_spawn_enemies()
	_restore_placed_campfires()
	_build_waypoint_beacon()

	GameState.campfire_requested.connect(_on_campfire_requested)
	GameState.quest_updated.connect(_on_quest_updated)
	_update_waypoint_beacon()


func _load_tex(fname: String) -> Texture2D:
	var p := "res://assets/textures/%s" % fname
	if ResourceLoader.exists(p):
		return load(p)
	return null


func _make_mat(tex_name: String, col: Color, uv_scale: float = 1.0, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	var tex := _load_tex(tex_name)
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	return m


func _init_materials() -> void:
	_mat_grass = _make_mat("grass.png", Color(0.85, 0.92, 0.82), 20.0, 0.95)
	_mat_grass.vertex_color_use_as_albedo = true
	_mat_rock = _make_mat("rock.png", Color(0.88, 0.88, 0.90), 2.0, 0.92)
	_mat_bark = _make_mat("bark.png", Color(0.92, 0.85, 0.78), 1.5, 0.92)
	_mat_metal = _make_mat("metal.png", Color(0.86, 0.88, 0.86), 2.0, 0.55)
	_mat_concrete = _make_mat("concrete.png", Color(0.92, 0.92, 0.90), 3.0, 0.88)
	_mat_plaster = _make_mat("plaster.png", Color(0.94, 0.90, 0.82), 2.0, 0.90)
	_mat_lab = _make_mat("lab_tile.png", Color(0.92, 0.96, 1.0), 4.0, 0.45)

	_mat_leaves = StandardMaterial3D.new()
	_mat_leaves.albedo_color = Color(0.18, 0.42, 0.18)
	_mat_leaves.roughness = 0.88

	_mat_dark_leaves = StandardMaterial3D.new()
	_mat_dark_leaves.albedo_color = Color(0.09, 0.20, 0.19)
	_mat_dark_leaves.roughness = 0.92

	_mat_roof = StandardMaterial3D.new()
	_mat_roof.albedo_color = Color(0.36, 0.20, 0.15)
	_mat_roof.roughness = 0.86


func _build_terrain() -> void:
	const GRID := 76
	const SIZE := 360.0
	var half := SIZE * 0.5
	var step := SIZE / float(GRID)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var pts: Array = []
	for z in range(GRID + 1):
		var row: Array = []
		for x in range(GRID + 1):
			var wx := -half + x * step
			var wz := -half + z * step
			var wy := TerrainUtils.get_height(wx, wz)
			row.append(Vector3(wx, wy, wz))
		pts.append(row)

	for z in range(GRID):
		for x in range(GRID):
			var p00: Vector3 = pts[z][x]
			var p10: Vector3 = pts[z][x + 1]
			var p01: Vector3 = pts[z + 1][x]
			var p11: Vector3 = pts[z + 1][x + 1]

			_add_tri(st, p00, p10, p11, SIZE)
			_add_tri(st, p00, p11, p01, SIZE)

	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat_grass
	add_child(mi)

	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	add_child(sb)


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, size: float) -> void:
	for p in [a, b, c]:
		st.set_color(_terrain_color(p))
		st.set_uv(Vector2(p.x / size + 0.5, p.z / size + 0.5))
		st.add_vertex(p)


func _terrain_color(p: Vector3) -> Color:
	var h := p.y
	if h < TerrainUtils.WATER_LEVEL + 0.55:
		return Color(0.86, 0.78, 0.56) # Sandy shore / riverbed
	var road := TerrainUtils.get_road_factor(p.x, p.z)
	var base := Color(0.56, 0.78, 0.44) # Forest grass
	var zid := TerrainUtils.get_zone_at(p.x, p.z)
	if zid == "dark_forest":
		base = Color(0.28, 0.38, 0.34)
	elif zid == "military":
		base = Color(0.54, 0.56, 0.46)
	elif zid == "facility":
		base = Color(0.52, 0.58, 0.60)
	elif zid == "village":
		base = Color(0.62, 0.68, 0.44)

	if h > 8.5:
		base = base.lerp(Color(0.55, 0.56, 0.58), clampf((h - 8.5) / 6.0, 0.0, 1.0))
	if road > 0.05:
		base = base.lerp(Color(0.68, 0.52, 0.34), road * 0.85)
	return base


func _build_water() -> void:
	var wmi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(440, 440)
	wmi.mesh = pm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.12, 0.42, 0.58, 0.84)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.14
	wmat.metallic = 0.18
	wmi.material_override = wmat
	wmi.position.y = TerrainUtils.WATER_LEVEL
	add_child(wmi)


func _ground_pos(x: float, z: float, y_off: float = 0.0) -> Vector3:
	return Vector3(x, TerrainUtils.get_height(x, z) + y_off, z)


func _make_box(pos: Vector3, sz: Vector3, mat: Material, rot_y: float = 0.0, with_col: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.position = pos
		sb.rotation.y = rot_y
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		sb.add_child(cs)
		add_child(sb)
	return mi


func _build_zone_crash_forest() -> void:
	# Crashed helicopter fuselage near (0, 90)
	var hp := _ground_pos(0, 90, 0.0)
	var heli := Node3D.new()
	heli.position = hp
	heli.rotation = Vector3(0.08, 0.65, -0.18)
	add_child(heli)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.8, 2.2, 6.2)
	body.mesh = bm
	body.material_override = _mat_metal
	body.position.y = 1.1
	heli.add_child(body)

	var tail := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.8, 0.85, 5.4)
	tail.mesh = tm
	tail.material_override = _mat_metal
	tail.position = Vector3(0, 1.4, -5.2)
	heli.add_child(tail)

	var rotor := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(8.5, 0.14, 0.35)
	rotor.mesh = rm
	rotor.material_override = _mat_rock
	rotor.position = Vector3(0, 2.4, 0.4)
	rotor.rotation.y = 0.55
	heli.add_child(rotor)

	# Helicopter smoke column (lightweight rising embers/smoke spheres)
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.18, 0.18, 0.18, 0.55)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(4):
		var sm := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.75 + i * 0.45
		sm.mesh = sp
		sm.material_override = smoke_mat
		sm.position = Vector3(0, 2.8 + i * 2.1, 0)
		heli.add_child(sm)

	# Collision block for helicopter
	var hsb := StaticBody3D.new()
	hsb.position = hp + Vector3(0, 1.1, 0)
	var hcs := CollisionShape3D.new()
	var hbs := BoxShape3D.new()
	hbs.size = Vector3(3.2, 2.3, 6.2)
	hcs.shape = hbs
	hsb.add_child(hcs)
	add_child(hsb)

	# Abandoned campsite + starter campfire at (-14, 66)
	var cp := _ground_pos(-14, 66, 0.0)
	var cf := Interactable.new()
	add_child(cf)
	cf.setup("campsite_fire", "Rest by Campfire", cp, true)
	# Small tent
	var tent := MeshInstance3D.new()
	var tpm := PrismMesh.new()
	tpm.size = Vector3(3.4, 2.1, 3.8)
	tent.mesh = tpm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.68, 0.46, 0.24)
	tent.material_override = tmat
	tent.position = _ground_pos(-18, 63, 1.05)
	tent.rotation.y = 0.6
	add_child(tent)

	# Wooden river crossing bridge near (-10, 56)
	_make_box(_ground_pos(-10, 56, 0.35), Vector3(4.8, 0.35, 11.0), _mat_bark, 0.15, true)


func _build_zone_village() -> void:
	# 4 ruined plaster houses
	var houses := [
		Vector3(-78, 0, 10),
		Vector3(-90, 0, 22),
		Vector3(-68, 0, 28),
		Vector3(-82, 0, 32),
	]
	for i in range(houses.size()):
		var hp := _ground_pos(houses[i].x, houses[i].z, 0.0)
		var rot := i * 0.45 - 0.5
		_make_box(hp + Vector3(0, 2.1, 0), Vector3(7.4, 4.2, 6.2), _mat_plaster, rot, true)
		# Roof
		var roof := MeshInstance3D.new()
		var rpm := PrismMesh.new()
		rpm.size = Vector3(8.2, 2.3, 6.8)
		roof.mesh = rpm
		roof.material_override = _mat_roof
		roof.position = hp + Vector3(0, 5.2, 0)
		roof.rotation.y = rot
		add_child(roof)

	# Abandoned truck wreck
	_make_box(_ground_pos(-72, 16, 0.9), Vector3(2.4, 1.8, 4.8), _mat_metal, 0.9, true)

	# Radio Tower interactable (Mission 4)
	var rp := _ground_pos(-66, 2, 0.0)
	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 1.15
	tm.height = 14.0
	tower.mesh = tm
	tower.material_override = _mat_metal
	tower.position = rp + Vector3(0, 7.0, 0)
	add_child(tower)

	var rt := Interactable.new()
	add_child(rt)
	rt.setup("radio_tower", "Inspect Radio Signal", rp + Vector3(0, 0, 2.2), false,
		"Signal decoded: coordinates point to Military Outpost east!")

	# Village campfire
	var vcf := Interactable.new()
	add_child(vcf)
	vcf.setup("village_fire", "Rest by Campfire", _ground_pos(-76, 22, 0.0), true)


func _build_zone_military() -> void:
	# Concrete perimeter wall segments
	_make_box(_ground_pos(78, -6, 1.4), Vector3(36, 2.8, 1.2), _mat_concrete, 0.0, true)
	_make_box(_ground_pos(96, 16, 1.4), Vector3(1.2, 2.8, 44), _mat_concrete, 0.0, true)
	_make_box(_ground_pos(60, 26, 1.4), Vector3(1.2, 2.8, 22), _mat_concrete, 0.0, true)

	# Guard towers
	for tp in [Vector2(62, -4), Vector2(94, 34)]:
		var p := _ground_pos(tp.x, tp.y, 0.0)
		_make_box(p + Vector3(0, 3.8, 0), Vector3(2.8, 7.6, 2.8), _mat_concrete, 0.0, true)
		_make_box(p + Vector3(0, 8.2, 0), Vector3(4.2, 1.4, 4.2), _mat_metal, 0.0, false)

	# Shipping containers
	var cont_mat := StandardMaterial3D.new()
	cont_mat.albedo_color = Color(0.24, 0.34, 0.24)
	_make_box(_ground_pos(74, 24, 1.35), Vector3(2.8, 2.7, 7.4), cont_mat, 0.2, true)
	_make_box(_ground_pos(86, 10, 1.35), Vector3(2.8, 2.7, 7.4), _mat_metal, -0.35, true)

	# Intel Terminal (Mission 5)
	var intel := Interactable.new()
	add_child(intel)
	intel.setup("military_terminal", "Access Military Intel Terminal", _ground_pos(78, 16, 0.0), false,
		"Intel unlocked: Subject 09 escaped in the Secret Research Facility north!")


func _build_zone_dark_forest() -> void:
	# Glowing research crystals / mushrooms for atmosphere
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color(0.22, 0.92, 0.85)
	for i in range(14):
		var ang := i * 0.85
		var rad := 8.0 + (i % 4) * 6.5
		var gp := _ground_pos(-58 + cos(ang) * rad, -76 + sin(ang) * rad, 0.35)
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		m.mesh = sm
		m.material_override = gmat
		m.position = gp
		add_child(m)

	# Rocky cave arch leading toward facility (Mission 7)
	var cp := _ground_pos(-24, -92, 0.0)
	_make_box(cp + Vector3(-2.6, 2.4, 0), Vector3(2.2, 4.8, 5.2), _mat_rock, 0.2, true)
	_make_box(cp + Vector3(2.6, 2.4, 0), Vector3(2.2, 4.8, 5.2), _mat_rock, 0.2, true)
	_make_box(cp + Vector3(0, 5.2, 0), Vector3(7.8, 1.8, 5.2), _mat_rock, 0.2, false)

	var cave := Interactable.new()
	add_child(cave)
	cave.setup("cave_entrance", "Inspect Hidden Cave Passage", cp + Vector3(0, 0, 1.8), false,
		"Passage found! Follow the canyon east to reach the Secret Research Facility.")


func _build_zone_facility() -> void:
	var base := _ground_pos(36, -98, 0.0)
	# Lab tiled courtyard floor
	_make_box(base + Vector3(0, 0.08, 0), Vector3(44, 0.25, 38), _mat_lab, 0.0, false)

	# Bunker walls around research lab
	_make_box(base + Vector3(0, 3.2, -19), Vector3(44, 6.4, 2.0), _mat_concrete, 0.0, true)
	_make_box(base + Vector3(-22, 3.2, 0), Vector3(2.0, 6.4, 38), _mat_concrete, 0.0, true)
	_make_box(base + Vector3(22, 3.2, 0), Vector3(2.0, 6.4, 38), _mat_concrete, 0.0, true)

	# Glowing cryo containment pods
	var pod_mat := StandardMaterial3D.new()
	pod_mat.albedo_color = Color(0.18, 0.78, 0.92, 0.65)
	pod_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pod_mat.emission_enabled = true
	pod_mat.emission = Color(0.12, 0.68, 0.85)
	pod_mat.emission_energy_multiplier = 1.2
	for px in [-12.0, 0.0, 12.0]:
		var pod := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.1
		cm.bottom_radius = 1.1
		cm.height = 4.2
		pod.mesh = cm
		pod.material_override = pod_mat
		pod.position = base + Vector3(px, 2.2, -14.0)
		add_child(pod)

	# Lab Terminal (Mission 8)
	var lt := Interactable.new()
	add_child(lt)
	lt.setup("lab_terminal", "Read Experiment 09 Lab Log", _ground_pos(28, -94, 0.0), false,
		"Warning: Subject 09 is loose in the courtyard. Eliminate it to activate extraction!")

	# Emergency Escape Beacon (Mission 10)
	var eb := Interactable.new()
	add_child(eb)
	eb.setup("escape_beacon", "Activate Rescue Escape Beacon", _ground_pos(56, -116, 0.0), false,
		"Rescue signal transmitted! Extraction chopper inbound!")


func _scatter_forest_and_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	var tree_count := 165
	var placed := 0
	var attempts := 0
	while placed < tree_count and attempts < 900:
		attempts += 1
		var x := rng.randf_range(-148.0, 148.0)
		var z := rng.randf_range(-148.0, 148.0)
		if Vector2(x, z).length() > 148.0:
			continue
		if TerrainUtils.is_in_water(x, z):
			continue
		if TerrainUtils.get_road_factor(x, z) > 0.25:
			continue
		# Keep zone centers open for gameplay
		var skip := false
		for zf in TerrainUtils.ZONE_FLATS:
			if Vector2(x, z).distance_to(zf["pos"]) < float(zf["r"]) * 0.72:
				skip = true
				break
		if skip:
			continue
		var zid := TerrainUtils.get_zone_at(x, z)
		if zid == "facility":
			continue
		_spawn_tree(_ground_pos(x, z, 0.0), rng.randf_range(0.85, 1.45), zid == "dark_forest")
		placed += 1

	# Stylized rocks
	for i in range(42):
		var rx := rng.randf_range(-140.0, 140.0)
		var rz := rng.randf_range(-140.0, 140.0)
		if TerrainUtils.is_in_water(rx, rz) or TerrainUtils.get_road_factor(rx, rz) > 0.35:
			continue
		var rock := MeshInstance3D.new()
		var rm := SphereMesh.new()
		rm.radial_segments = 6
		rm.rings = 4
		var sc: float = rng.randf_range(0.9, 2.6)
		rock.mesh = rm
		rock.material_override = _mat_rock
		rock.scale = Vector3(sc * 1.2, sc * 0.75, sc)
		rock.position = _ground_pos(rx, rz, sc * 0.35)
		add_child(rock)


func _spawn_tree(pos: Vector3, sc: float, dark: bool) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * sc
	add_child(t)

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.36
	tm.height = 4.2
	trunk.mesh = tm
	trunk.material_override = _mat_bark
	trunk.position.y = 2.1
	t.add_child(trunk)

	var fmat := _mat_dark_leaves if dark else _mat_leaves
	for tier in range(2):
		var foliage := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.08
		fm.bottom_radius = 2.35 - tier * 0.55
		fm.height = 3.2 - tier * 0.3
		foliage.mesh = fm
		foliage.material_override = fmat
		foliage.position.y = 4.4 + tier * 1.85
		t.add_child(foliage)


func _spawn_pickups() -> void:
	var items := [
		# Crash landing forest (starter supplies for Mission 1)
		["p_f1", "food", 1, Vector2(5, 96)],
		["p_f2", "herb", 2, Vector2(-6, 94)],
		["p_f3", "wood", 3, Vector2(8, 86)],
		["p_f4", "stone", 3, Vector2(-9, 86)],
		["p_f5", "cloth", 2, Vector2(-4, 78)],
		["p_f6", "berries", 3, Vector2(-18, 72)],
		["p_f7", "scrap", 2, Vector2(6, 74)],
		# Village (loot & Hunting Bow)
		["p_v1", "bow", 1, Vector2(-74, 12)],
		["p_v2", "arrow", 12, Vector2(-76, 14)],
		["p_v3", "cloth", 4, Vector2(-86, 20)],
		["p_v4", "food", 2, Vector2(-69, 25)],
		["p_v5", "herb", 3, Vector2(-80, 29)],
		["p_v6", "scrap", 3, Vector2(-71, 18)],
		["p_v7", "axe", 1, Vector2(-88, 26)],
		["p_v8", "story_clue", 1, Vector2(-67, 4)],
		# Military outpost (weapons & ammo)
		["p_m1", "pistol", 1, Vector2(72, 22)],
		["p_m2", "pistol_ammo", 24, Vector2(74, 20)],
		["p_m3", "rifle", 1, Vector2(85, 8)],
		["p_m4", "rifle_ammo", 36, Vector2(87, 10)],
		["p_m5", "medkit", 1, Vector2(76, 12)],
		["p_m6", "scrap", 5, Vector2(82, 26)],
		["p_m7", "story_clue", 1, Vector2(80, 14)],
		# Dark Forest (Research Cores for Mission 6)
		["p_d1", "rare_component", 1, Vector2(-58, -74)],
		["p_d2", "rare_component", 1, Vector2(-48, -82)],
		["p_d3", "rare_component", 1, Vector2(-68, -68)],
		["p_d4", "herb", 4, Vector2(-54, -64)],
		["p_d5", "medkit", 1, Vector2(-36, -86)],
		# Research Facility
		["p_l1", "rifle_ammo", 30, Vector2(26, -88)],
		["p_l2", "medkit", 2, Vector2(30, -90)],
		["p_l3", "rare_component", 2, Vector2(46, -94)],
		["p_l4", "story_clue", 1, Vector2(32, -96)],
	]
	for entry in items:
		var pid: String = entry[0]
		if GameState.collected_pickup_ids.has(pid):
			continue
		var p := Pickup.new()
		add_child(p)
		p.setup(pid, entry[1], entry[2], _ground_pos(entry[3].x, entry[3].y, 0.0))


func _spawn_enemies() -> void:
	var spawns := [
		# Crash forest (weak walkers)
		["walker", Vector2(14, 78)],
		["walker", Vector2(-22, 54)],
		# Village
		["walker", Vector2(-64, 18)],
		["walker", Vector2(-84, 12)],
		["mutant", Vector2(-78, 34)],
		# Military outpost
		["guard", Vector2(68, 12)],
		["guard", Vector2(84, 20)],
		["guard", Vector2(78, 2)],
		# Dark forest
		["mutant", Vector2(-52, -62)],
		["mutant", Vector2(-64, -78)],
		["walker", Vector2(-44, -84)],
	]
	for s in spawns:
		var e := Enemy.new()
		add_child(e)
		e.setup(s[0], _ground_pos(s[1].x, s[1].y, 0.2), _player, _projectile_parent)

	# Boss: Subject 09 (if not yet defeated)
	if not GameState.is_boss_defeated:
		var boss := Enemy.new()
		add_child(boss)
		boss.setup("boss", _ground_pos(40, -104, 0.4), _player, _projectile_parent)


func _restore_placed_campfires() -> void:
	for p in GameState.placed_campfires:
		if p is Array and p.size() == 3:
			var cf := Interactable.new()
			add_child(cf)
			cf.setup("player_fire", "Rest by Campfire", Vector3(float(p[0]), float(p[1]), float(p[2])), true)


func _on_campfire_requested(pos: Vector3) -> void:
	var gp := _ground_pos(pos.x, pos.z, 0.0)
	var cf := Interactable.new()
	add_child(cf)
	cf.setup("player_fire", "Rest by Campfire", gp, true)
	GameState.placed_campfires.append([gp.x, gp.y, gp.z])


func _build_waypoint_beacon() -> void:
	_waypoint_beacon = Node3D.new()
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 0.65
	cm.height = 46.0
	beam.mesh = cm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.85, 0.28, 0.22)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = bmat
	beam.position.y = 23.0
	_waypoint_beacon.add_child(beam)
	add_child(_waypoint_beacon)


func _on_quest_updated(_id: String) -> void:
	_update_waypoint_beacon()


func _update_waypoint_beacon() -> void:
	if _waypoint_beacon == null:
		return
	var m := GameState.get_current_mission()
	if m.is_empty() or not m.has("waypoint"):
		_waypoint_beacon.visible = false
		return
	var wp: Vector2 = m["waypoint"]
	_waypoint_beacon.visible = true
	_waypoint_beacon.position = _ground_pos(wp.x, wp.y, 0.0)
