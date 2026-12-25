extends Node3D

## Polished Main Menu over a live rotating 3D island camera backdrop.

var _cam_pivot: Node3D
var _settings_overlay: ColorRect
var _credits_overlay: ColorRect


func _ready() -> void:
	get_tree().paused = false
	GameState.game_active = false
	GameState.game_paused = false
	SaveManager.apply_settings()
	_build_3d_backdrop()
	_build_ui()


func _build_3d_backdrop() -> void:
	var dn_script := load("res://scripts/world/day_night.gd")
	var dn := Node3D.new()
	dn.set_script(dn_script)
	add_child(dn)

	# Subtle scenic island silhouette
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	ground.mesh = pm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.14, 0.28, 0.16)
	ground.material_override = gmat
	add_child(ground)

	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(360, 360)
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.08, 0.30, 0.44, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.material_override = wmat
	water.position.y = -0.35
	add_child(water)

	# Decorative pines for live menu atmosphere
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28, 0.18, 0.12)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.11, 0.26, 0.15)
	for i in range(42):
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(12.0, 52.0)
		var tx := cos(ang) * rad
		var tz := sin(ang) * rad
		var h := rng.randf_range(4.0, 7.5)
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.35
		cm.height = h * 0.55
		trunk.mesh = cm
		trunk.material_override = bark
		trunk.position = Vector3(tx, h * 0.27, tz)
		add_child(trunk)

		var crown := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.1
		fm.bottom_radius = 2.4
		fm.height = h * 0.72
		crown.mesh = fm
		crown.material_override = leaf
		crown.position = Vector3(tx, h * 0.65, tz)
		add_child(crown)

	# Campfire glow centerpiece
	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.58, 0.20)
	fire_light.light_energy = 4.0
	fire_light.omni_range = 18.0
	fire_light.position = Vector3(0, 1.5, 0)
	add_child(fire_light)

	var flame := MeshInstance3D.new()
	var sp := PrismMesh.new()
	sp.size = Vector3(0.9, 1.5, 0.9)
	flame.mesh = sp
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.55, 0.12)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.5, 0.1)
	fmat.emission_energy_multiplier = 2.2
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fmat
	flame.position = Vector3(0, 0.75, 0)
	add_child(flame)

	_cam_pivot = Node3D.new()
	add_child(_cam_pivot)
	var cam := Camera3D.new()
	_cam_pivot.add_child(cam)
	cam.position = Vector3(0, 8.5, 22.0)
	cam.look_at(Vector3(0, 2.0, 0), Vector3.UP)
	cam.current = true


func _process(delta: float) -> void:
	if _cam_pivot != null:
		_cam_pivot.rotation.y += delta * 0.10


func _btn(txt: String, cb: Callable, bg: Color = Color(0.10, 0.16, 0.22, 0.86)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(260, 48)
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = Color(0.94, 0.74, 0.36, 0.78)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		cb.call()
	)
	return b


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.05, 0.08, 0.42)
	layer.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "LOST FRONTIER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "THE LAST SURVIVOR  •  OFFLINE 3D SURVIVAL ADVENTURE"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.84, 0.92, 0.96))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(spacer)

	var cont_b := _btn("CONTINUE", func():
		if SaveManager.load_game():
			get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	, Color(0.18, 0.42, 0.28, 0.92))
	cont_b.disabled = not SaveManager.has_save()
	vbox.add_child(cont_b)

	vbox.add_child(_btn("NEW GAME", func():
		GameState.reset_new_game()
		SaveManager.save_game()
		get_tree().change_scene_to_file("res://scenes/game_world.tscn")
	, Color(0.56, 0.34, 0.14, 0.92)))

	vbox.add_child(_btn("SETTINGS", func(): _settings_overlay.visible = true))
	vbox.add_child(_btn("CREDITS", func(): _credits_overlay.visible = true))
	vbox.add_child(_btn("EXIT", func(): get_tree().quit(), Color(0.32, 0.14, 0.14, 0.88)))

	_build_settings_overlay(layer)
	_build_credits_overlay(layer)


func _build_settings_overlay(layer: CanvasLayer) -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.03, 0.06, 0.09, 0.84)
	_settings_overlay.visible = false
	layer.add_child(_settings_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(cc)

	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(520, 340)
	cc.add_child(pc)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)

	var t := Label.new()
	t.text = "SETTINGS"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	v.add_child(t)

	var qrow := HBoxContainer.new()
	var ql := Label.new()
	ql.text = "Graphics"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(ql)
	for i in range(3):
		var qi := i
		qrow.add_child(_btn(["LOW", "MED", "HIGH"][i], func():
			GameState.settings["graphics_quality"] = qi
			SaveManager.save_settings()
		))
		qrow.get_child(-1).custom_minimum_size = Vector2(82, 36)
	v.add_child(qrow)

	for item in [["Sensitivity", "sensitivity", 0.4, 2.2], ["Music Volume", "music_volume", 0.0, 1.0], ["SFX Volume", "sfx_volume", 0.0, 1.0]]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = item[0]
		l.custom_minimum_size = Vector2(150, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = item[2]
		sl.max_value = item[3]
		sl.step = 0.05
		sl.value = float(GameState.settings.get(item[1], 0.8))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = item[1]
		sl.value_changed.connect(func(val):
			GameState.settings[key] = val
			SaveManager.save_settings()
		)
		row.add_child(sl)
		v.add_child(row)

	v.add_child(_btn("CLOSE", func(): _settings_overlay.visible = false))


func _build_credits_overlay(layer: CanvasLayer) -> void:
	_credits_overlay = ColorRect.new()
	_credits_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.color = Color(0.03, 0.06, 0.09, 0.86)
	_credits_overlay.visible = false
	layer.add_child(_credits_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.add_child(cc)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	cc.add_child(v)

	var t := Label.new()
	t.text = "LOST FRONTIER: THE LAST SURVIVOR\n\nVersion 1.0.0  •  Offline Android Edition\nBuilt with Godot 4.4 (GL Compatibility)\nAll textures, models, and audio are bundled locally.\nNo ads, no tracking, no internet required."
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
	v.add_child(t)

	v.add_child(_btn("BACK", func(): _credits_overlay.visible = false))
