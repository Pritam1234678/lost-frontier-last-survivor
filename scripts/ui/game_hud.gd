class_name GameHUD
extends CanvasLayer

## Full multi-touch landscape mobile HUD with virtual joystick, camera drag zone,
## action buttons, survival bars, mini-map, mission indicator, and quick slots.

signal pause_pressed
signal inventory_pressed
signal craft_pressed

var player: PlayerController

var _hp_bar: ProgressBar
var _hunger_bar: ProgressBar
var _stamina_bar: ProgressBar
var _level_label: Label
var _zone_label: Label
var _clock_label: Label
var _mission_title: Label
var _mission_desc: Label
var _weapon_label: Label
var _ammo_label: Label
var _interact_btn: Button
var _notify_box: VBoxContainer
var _damage_flash: ColorRect
var _minimap: MiniMapControl
var _quick_buttons: Array[Button] = []

# Multi-touch tracking
var _joy_touch_id: int = -1
var _cam_touch_id: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_base: Panel
var _joy_knob: Panel
var _joy_radius: float = 64.0
var _sprint_btn: Button
var _crouch_btn: Button
var _flash_alpha: float = 0.0
var _prev_hp: float = 100.0


func setup(player_ref: PlayerController) -> void:
	player = player_ref
	_prev_hp = GameState.health
	_build_hud()

	GameState.stats_changed.connect(_update_stats)
	GameState.inventory_changed.connect(_update_quick_slots)
	GameState.weapon_changed.connect(_update_weapon)
	GameState.quest_updated.connect(func(_id): _update_mission())
	GameState.notification.connect(_show_notification)

	player.interact_prompt_changed.connect(_on_interact_prompt)
	player.ammo_changed.connect(_on_ammo_changed)
	player.hit_flash.connect(func(v): _flash_alpha = maxf(_flash_alpha, v * 0.25))

	_update_stats()
	_update_quick_slots()
	_update_weapon(GameState.equipped_weapon)
	_update_mission()


func _make_btn_style(bg: Color, border: Color, radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	return s


func _make_action_btn(txt: String, pos: Vector2, sz: Vector2, bg: Color = Color(0.08, 0.12, 0.16, 0.62)) -> Button:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _make_btn_style(bg, Color(0.92, 0.80, 0.50, 0.55), int(minf(sz.x, sz.y) * 0.35)))
	b.add_theme_stylebox_override("pressed", _make_btn_style(Color(0.95, 0.68, 0.26, 0.72), Color(1, 0.92, 0.65, 0.95), int(minf(sz.x, sz.y) * 0.35)))
	b.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.1), Color(0.96, 0.86, 0.58, 0.75), int(minf(sz.x, sz.y) * 0.35)))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.96, 0.96, 0.92))
	return b


func _build_hud() -> void:
	# Damage vignette flash
	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.color = Color(0.85, 0.12, 0.10, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_flash)

	# Crosshair dot
	var cross := ColorRect.new()
	cross.size = Vector2(6, 6)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -3
	cross.offset_top = -3
	cross.offset_right = 3
	cross.offset_bottom = 3
	cross.color = Color(1.0, 0.95, 0.82, 0.78)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cross)

	# --- TOP LEFT: Survival Stats ---
	var tl := PanelContainer.new()
	tl.position = Vector2(14, 12)
	tl.add_theme_stylebox_override("panel", _make_btn_style(Color(0.05, 0.09, 0.12, 0.72), Color(0.84, 0.70, 0.42, 0.45), 10))
	add_child(tl)

	var tlv := VBoxContainer.new()
	tlv.custom_minimum_size = Vector2(215, 0)
	tlv.add_theme_constant_override("separation", 4)
	tl.add_child(tlv)

	var top_row := HBoxContainer.new()
	_level_label = Label.new()
	_level_label.text = "LV 1"
	_level_label.add_theme_font_size_override("font_size", 13)
	_level_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	top_row.add_child(_level_label)

	_clock_label = Label.new()
	_clock_label.text = "  Day 1 • 07:12"
	_clock_label.add_theme_font_size_override("font_size", 12)
	_clock_label.add_theme_color_override("font_color", Color(0.85, 0.90, 0.94))
	top_row.add_child(_clock_label)
	tlv.add_child(top_row)

	_hp_bar = _make_bar("HP", Color(0.88, 0.24, 0.22), tlv)
	_hunger_bar = _make_bar("FOOD", Color(0.92, 0.58, 0.20), tlv)
	_stamina_bar = _make_bar("STAM", Color(0.28, 0.80, 0.48), tlv)

	_zone_label = Label.new()
	_zone_label.text = "Crash Landing Forest"
	_zone_label.add_theme_font_size_override("font_size", 11)
	_zone_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.78))
	tlv.add_child(_zone_label)

	# --- TOP RIGHT: Pause, Mini-map, Mission Card ---
	var tr_root := VBoxContainer.new()
	tr_root.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_root.offset_left = -220
	tr_root.offset_right = -12
	tr_root.offset_top = 12
	tr_root.add_theme_constant_override("separation", 6)
	tr_root.alignment = BoxContainer.ALIGNMENT_END
	add_child(tr_root)

	var map_row := HBoxContainer.new()
	map_row.alignment = BoxContainer.ALIGNMENT_END
	map_row.add_theme_constant_override("separation", 8)
	tr_root.add_child(map_row)

	var util_col := VBoxContainer.new()
	util_col.add_theme_constant_override("separation", 5)
	map_row.add_child(util_col)

	var pause_b := _make_action_btn("II", Vector2.ZERO, Vector2(46, 38))
	pause_b.custom_minimum_size = Vector2(46, 38)
	pause_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		emit_signal("pause_pressed")
	)
	util_col.add_child(pause_b)

	var bag_b := _make_action_btn("BAG", Vector2.ZERO, Vector2(46, 34))
	bag_b.custom_minimum_size = Vector2(46, 34)
	bag_b.add_theme_font_size_override("font_size", 11)
	bag_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		emit_signal("inventory_pressed")
	)
	util_col.add_child(bag_b)

	var craft_b := _make_action_btn("CRAFT", Vector2.ZERO, Vector2(54, 34))
	craft_b.custom_minimum_size = Vector2(54, 34)
	craft_b.add_theme_font_size_override("font_size", 10)
	craft_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		emit_signal("craft_pressed")
	)
	util_col.add_child(craft_b)

	_minimap = MiniMapControl.new()
	_minimap.player = player
	map_row.add_child(_minimap)

	var mpanel := PanelContainer.new()
	mpanel.add_theme_stylebox_override("panel", _make_btn_style(Color(0.05, 0.09, 0.12, 0.72), Color(0.95, 0.80, 0.36, 0.50), 8))
	tr_root.add_child(mpanel)
	var mv := VBoxContainer.new()
	mpanel.add_child(mv)
	_mission_title = Label.new()
	_mission_title.add_theme_font_size_override("font_size", 12)
	_mission_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	_mission_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_mission_title)
	_mission_desc = Label.new()
	_mission_desc.add_theme_font_size_override("font_size", 11)
	_mission_desc.add_theme_color_override("font_color", Color(0.88, 0.92, 0.94))
	_mission_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_mission_desc)

	# --- NOTIFICATIONS (Top Center) ---
	_notify_box = VBoxContainer.new()
	_notify_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_notify_box.offset_left = -200
	_notify_box.offset_right = 200
	_notify_box.offset_top = 18
	_notify_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_notify_box)

	# --- BOTTOM LEFT: Virtual Movement Joystick ---
	_joy_base = Panel.new()
	_joy_base.size = Vector2(138, 138)
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 44
	_joy_base.offset_top = -182
	_joy_base.offset_right = 182
	_joy_base.offset_bottom = -44
	_joy_base.add_theme_stylebox_override("panel", _make_btn_style(Color(0.08, 0.12, 0.16, 0.38), Color(0.92, 0.84, 0.62, 0.55), 69))
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(56, 56)
	_joy_knob.position = Vector2(41, 41)
	_joy_knob.add_theme_stylebox_override("panel", _make_btn_style(Color(0.92, 0.78, 0.44, 0.68), Color(1, 0.96, 0.85, 0.85), 28))
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# --- BOTTOM CENTER: Quick Slots + Weapon/Ammo ---
	var bot_center := VBoxContainer.new()
	bot_center.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_center.offset_left = -165
	bot_center.offset_right = 165
	bot_center.offset_top = -104
	bot_center.offset_bottom = -12
	bot_center.alignment = BoxContainer.ALIGNMENT_END
	add_child(bot_center)

	var wrow := HBoxContainer.new()
	wrow.alignment = BoxContainer.ALIGNMENT_CENTER
	wrow.add_theme_constant_override("separation", 12)
	_weapon_label = Label.new()
	_weapon_label.add_theme_font_size_override("font_size", 13)
	_weapon_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	wrow.add_child(_weapon_label)
	_ammo_label = Label.new()
	_ammo_label.add_theme_font_size_override("font_size", 13)
	_ammo_label.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	wrow.add_child(_ammo_label)
	bot_center.add_child(wrow)

	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 8)
	bot_center.add_child(qrow)

	var q_items := ["food", "bandage", "medkit", "campfire_kit"]
	for qid in q_items:
		var qb := _make_action_btn("", Vector2.ZERO, Vector2(74, 42))
		qb.custom_minimum_size = Vector2(74, 42)
		qb.add_theme_font_size_override("font_size", 10)
		var cap_id: String = qid
		qb.pressed.connect(func(): GameState.use_item(cap_id))
		qrow.add_child(qb)
		_quick_buttons.append(qb)

	# --- INTERACT PROMPT BUTTON (Lower Center Above Quick Slots) ---
	_interact_btn = _make_action_btn("USE", Vector2.ZERO, Vector2(210, 44), Color(0.18, 0.42, 0.28, 0.85))
	_interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_btn.offset_left = -105
	_interact_btn.offset_right = 105
	_interact_btn.offset_top = -158
	_interact_btn.offset_bottom = -114
	_interact_btn.visible = false
	_interact_btn.pressed.connect(func(): player.trigger_interact())
	add_child(_interact_btn)

	# --- BOTTOM RIGHT: Touch Action Buttons ---
	var rroot := Control.new()
	rroot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	rroot.offset_left = -290
	rroot.offset_top = -250
	rroot.offset_right = -10
	rroot.offset_bottom = -10
	rroot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rroot)

	var atk := _make_action_btn("ATK", Vector2(168, 128), Vector2(88, 88), Color(0.68, 0.18, 0.16, 0.72))
	atk.add_theme_font_size_override("font_size", 18)
	atk.pressed.connect(func(): player.trigger_attack())
	rroot.add_child(atk)

	var jmp := _make_action_btn("JUMP", Vector2(184, 52), Vector2(68, 56))
	jmp.pressed.connect(func(): player.trigger_jump())
	rroot.add_child(jmp)

	var rel := _make_action_btn("RLD", Vector2(92, 64), Vector2(60, 48))
	rel.pressed.connect(func(): player.trigger_reload())
	rroot.add_child(rel)

	var swp := _make_action_btn("WPN", Vector2(18, 80), Vector2(60, 48))
	swp.pressed.connect(func(): GameState.cycle_weapon())
	rroot.add_child(swp)

	_sprint_btn = _make_action_btn("RUN", Vector2(88, 152), Vector2(64, 52))
	_sprint_btn.toggle_mode = true
	_sprint_btn.toggled.connect(func(on): player.sprint_held = on)
	rroot.add_child(_sprint_btn)

	_crouch_btn = _make_action_btn("DUCK", Vector2(14, 152), Vector2(64, 52))
	_crouch_btn.toggle_mode = true
	_crouch_btn.toggled.connect(func(on): player.crouch_held = on)
	rroot.add_child(_crouch_btn)


func _make_bar(lbl: String, col: Color, parent: Control) -> ProgressBar:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = lbl
	l.custom_minimum_size = Vector2(40, 0)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color(0.90, 0.92, 0.94))
	row.add_child(l)

	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 100
	pb.value = 100
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(130, 11)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.16, 0.18, 0.85)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	row.add_child(pb)
	parent.add_child(row)
	return pb


func _input(event: InputEvent) -> void:
	if not GameState.game_active or GameState.game_paused or player == null:
		return

	var vp_w := get_viewport().get_visible_rect().size.x

	# Multi-touch joystick (left 40%) & camera drag (right 60%)
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < vp_w * 0.42 and _joy_touch_id == -1:
				_joy_touch_id = event.index
				_joy_center = _joy_base.global_position + _joy_base.size * 0.5
				_update_joystick(event.position)
			elif event.position.x >= vp_w * 0.42 and _cam_touch_id == -1:
				_cam_touch_id = event.index
		else:
			if event.index == _joy_touch_id:
				_joy_touch_id = -1
				player.move_input = Vector2.ZERO
				_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5
			elif event.index == _cam_touch_id:
				_cam_touch_id = -1

	elif event is InputEventScreenDrag:
		if event.index == _joy_touch_id:
			_update_joystick(event.position)
		elif event.index == _cam_touch_id:
			player.rotate_camera(event.relative.x, event.relative.y)

	# Keyboard action hotkeys (desktop testing convenience)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E: player.trigger_interact()
			KEY_R: player.trigger_reload()
			KEY_Q: GameState.cycle_weapon()
			KEY_F: player.trigger_attack()
			KEY_C:
				player.crouch_held = not player.crouch_held
				_crouch_btn.button_pressed = player.crouch_held
			KEY_ESCAPE: emit_signal("pause_pressed")


func _update_joystick(pos: Vector2) -> void:
	var delta := pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	player.move_input = delta / _joy_radius
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5 + delta


func _process(delta: float) -> void:
	if _flash_alpha > 0.005:
		_flash_alpha = lerpf(_flash_alpha, 0.0, delta * 5.0)
		_damage_flash.color.a = _flash_alpha
	else:
		_damage_flash.color.a = 0.0

	if _clock_label != null:
		var hours := int(GameState.time_of_day * 24.0) % 24
		var mins := int((GameState.time_of_day * 24.0 - hours) * 60.0)
		var tag := "NIGHT" if GameState.is_night else "DAY"
		_clock_label.text = "  D%d %02d:%02d (%s)" % [GameState.day_count, hours, mins, tag]


func _update_stats() -> void:
	if _hp_bar == null:
		return
	if GameState.health < _prev_hp - 1.0:
		_flash_alpha = 0.42
	_prev_hp = GameState.health
	_hp_bar.max_value = GameState.max_health
	_hp_bar.value = GameState.health
	_hunger_bar.max_value = GameState.max_hunger
	_hunger_bar.value = GameState.hunger
	_stamina_bar.max_value = GameState.max_stamina
	_stamina_bar.value = GameState.stamina
	_level_label.text = "LV %d  (%d/%d)" % [GameState.level, GameState.xp, GameState.xp_to_next]
	_zone_label.text = GameData.ZONES.get(GameState.current_zone, {}).get("name", "Island")


func _update_quick_slots() -> void:
	var q_items := ["food", "bandage", "medkit", "campfire_kit"]
	var short := ["FOOD", "BAND", "MED", "FIRE"]
	for i in range(q_items.size()):
		if i < _quick_buttons.size():
			var cnt := GameState.get_item_count(q_items[i])
			_quick_buttons[i].text = "%s\n×%d" % [short[i], cnt]
			_quick_buttons[i].modulate.a = 1.0 if cnt > 0 else 0.45


func _update_weapon(wid: String) -> void:
	var w: Dictionary = GameData.WEAPONS.get(wid, {})
	_weapon_label.text = w.get("name", wid)


func _on_ammo_changed(mag: int, reserve: int, reloading: bool) -> void:
	if mag < 0:
		_ammo_label.text = "MELEE"
	elif reloading:
		_ammo_label.text = "RELOADING..."
	else:
		_ammo_label.text = "%d / %d" % [mag, reserve]


func _on_interact_prompt(text: String) -> void:
	if text.is_empty():
		_interact_btn.visible = false
	else:
		_interact_btn.text = text
		_interact_btn.visible = true


func _update_mission() -> void:
	var m := GameState.get_current_mission()
	if m.is_empty():
		_mission_title.text = "All Missions Complete!"
		_mission_desc.text = "Activate the Escape Beacon to finish."
		return
	var mid: String = m["id"]
	var prog: int = int(GameState.mission_progress.get(mid, 0))
	var tgt: int = int(m.get("goal_target", 1))
	_mission_title.text = m["title"]
	_mission_desc.text = "%s (%d/%d)" % [m["desc"], mini(prog, tgt), tgt]


func _show_notification(text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_y", 1)
	_notify_box.add_child(l)
	if _notify_box.get_child_count() > 4:
		_notify_box.get_child(0).queue_free()
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
