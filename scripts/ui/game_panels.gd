class_name GamePanels
extends CanvasLayer

## Modal panels for Pause, Inventory, Crafting, Quest Journal, Settings, Death, and Victory.

var _overlay: ColorRect
var _panel: PanelContainer
var _title: Label
var _body: VBoxContainer
var _active_tab: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.03, 0.06, 0.09, 0.76)
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(680, 440)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.12, 0.16, 0.96)
	st.border_color = Color(0.90, 0.72, 0.36, 0.75)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", st)
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	_panel.add_child(root_v)

	var header := HBoxContainer.new()
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	header.add_child(_title)

	var close_b := _btn("CLOSE", func(): close_all())
	close_b.custom_minimum_size = Vector2(96, 36)
	header.add_child(close_b)
	root_v.add_child(header)

	var sep := HSeparator.new()
	root_v.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_body)

	GameState.player_died.connect(show_death)
	GameState.victory_triggered.connect(show_victory)


func _btn(txt: String, cb: Callable, bg: Color = Color(0.16, 0.24, 0.30)) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 38)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = Color(0.88, 0.72, 0.40, 0.55)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_color_override("font_color", Color(0.96, 0.96, 0.92))
	b.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		cb.call()
	)
	return b


func _clear_body() -> void:
	for c in _body.get_children():
		c.queue_free()


func _open(title_txt: String, tab_id: String) -> void:
	_active_tab = tab_id
	_title.text = title_txt
	_overlay.visible = true
	GameState.game_paused = true
	get_tree().paused = true
	_clear_body()


func close_all() -> void:
	if GameState.is_dead or GameState.is_victory:
		return
	_active_tab = ""
	_overlay.visible = false
	GameState.game_paused = false
	get_tree().paused = false


func show_pause() -> void:
	_open("PAUSED", "pause")
	_body.add_child(_btn("RESUME GAME", close_all, Color(0.20, 0.44, 0.28)))
	_body.add_child(_btn("INVENTORY", show_inventory))
	_body.add_child(_btn("CRAFTING", show_crafting))
	_body.add_child(_btn("MISSIONS & JOURNAL", show_quests))
	_body.add_child(_btn("SETTINGS", show_settings))
	_body.add_child(_btn("SAVE GAME", func():
		SaveManager.save_game()
		GameState.emit_signal("notification", "Game Saved!", Color(0.45, 0.95, 0.55))
		close_all()
	))
	_body.add_child(_btn("SAVE & EXIT TO MENU", func():
		SaveManager.save_game()
		get_tree().paused = false
		GameState.game_paused = false
		GameState.game_active = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	, Color(0.48, 0.20, 0.18)))


func show_inventory() -> void:
	_open("INVENTORY & BACKPACK", "inventory")
	var keys := GameState.inventory.keys()
	keys.sort()
	if keys.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Your backpack is empty."
		_body.add_child(empty_l)
		return
	for iid in keys:
		var qty: int = int(GameState.inventory[iid])
		if qty <= 0 or not GameData.ITEMS.has(iid):
			continue
		var info: Dictionary = GameData.ITEMS[iid]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var txt_v := VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		name_l.text = "%s  ×%d  [%s]" % [info["name"], qty, str(info.get("category", "")).to_upper()]
		name_l.add_theme_color_override("font_color", info.get("color", Color.WHITE))
		txt_v.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = info.get("desc", "")
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.76, 0.82, 0.86))
		txt_v.add_child(desc_l)
		row.add_child(txt_v)

		var cat: String = info.get("category", "")
		var cid: String = iid
		if cat == "weapon":
			var is_eq := GameState.equipped_weapon == cid
			row.add_child(_btn("EQUIPPED" if is_eq else "EQUIP", func():
				GameState.equip_weapon(cid)
				show_inventory()
			, Color(0.24, 0.46, 0.30) if is_eq else Color(0.18, 0.28, 0.34)))
		elif cat == "consumable":
			row.add_child(_btn("USE", func():
				GameState.use_item(cid)
				show_inventory()
			, Color(0.22, 0.44, 0.28)))
		if cat != "weapon" and cat != "quest":
			row.add_child(_btn("DROP", func():
				GameState.remove_item(cid, 1)
				show_inventory()
			, Color(0.42, 0.20, 0.18)))
		_body.add_child(row)


func show_crafting() -> void:
	_open("CRAFTING WORKBENCH", "crafting")
	for rec in GameData.RECIPES:
		var ok := GameState.can_craft(rec)
		var out_info: Dictionary = GameData.ITEMS.get(rec["result"], {})
		var req_parts: Array[String] = []
		for k in rec["req"].keys():
			var have := GameState.get_item_count(k)
			var need := int(rec["req"][k])
			var nm: String = GameData.ITEMS.get(k, {}).get("name", k)
			req_parts.append("%s %d/%d" % [nm, have, need])

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var txt_v := VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := Label.new()
		nl.text = "%s ×%d" % [out_info.get("name", rec["result"]), int(rec.get("qty", 1))]
		nl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.65) if ok else Color(0.62, 0.66, 0.70))
		txt_v.add_child(nl)
		var dl := Label.new()
		dl.text = "%s  |  Needs: %s" % [rec["desc"], ", ".join(req_parts)]
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88))
		txt_v.add_child(dl)
		row.add_child(txt_v)

		var r_copy: Dictionary = rec
		var cb := _btn("CRAFT", func():
			GameState.craft_recipe(r_copy)
			show_crafting()
		, Color(0.22, 0.48, 0.30) if ok else Color(0.22, 0.24, 0.26))
		cb.disabled = not ok
		row.add_child(cb)
		_body.add_child(row)


func show_quests() -> void:
	_open("QUEST JOURNAL", "quests")
	var hdr1 := Label.new()
	hdr1.text = "MAIN STORYLINE"
	hdr1.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_body.add_child(hdr1)

	for i in range(GameData.MISSIONS.size()):
		var m: Dictionary = GameData.MISSIONS[i]
		var done := GameState.completed_missions.has(m["id"])
		var active := i == GameState.current_mission_index
		var l := Label.new()
		var prefix := "[DONE] " if done else ("[ACTIVE] " if active else "[LOCKED] ")
		var prog := int(GameState.mission_progress.get(m["id"], 0))
		l.text = "%s%s — %s (%d/%d)" % [prefix, m["title"], m["desc"], prog, int(m["goal_target"])]
		l.add_theme_font_size_override("font_size", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color",
			Color(0.45, 0.92, 0.55) if done else (Color(1.0, 0.90, 0.45) if active else Color(0.62, 0.66, 0.70)))
		_body.add_child(l)

	var hdr2 := Label.new()
	hdr2.text = "\nOPTIONAL SIDE QUESTS"
	hdr2.add_theme_color_override("font_color", Color(0.55, 0.90, 0.98))
	_body.add_child(hdr2)

	for sq in GameData.SIDE_QUESTS:
		var done := GameState.completed_sides.has(sq["id"])
		var prog := int(GameState.side_progress.get(sq["id"], 0))
		var l := Label.new()
		l.text = "%s%s — %s (%d/%d)" % ["[DONE] " if done else "[OPEN] ", sq["title"], sq["desc"], prog, int(sq["goal_target"])]
		l.add_theme_font_size_override("font_size", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", Color(0.45, 0.92, 0.55) if done else Color(0.84, 0.92, 0.96))
		_body.add_child(l)


func show_settings() -> void:
	_open("SETTINGS", "settings")

	# Graphics Quality
	var qrow := HBoxContainer.new()
	var ql := Label.new()
	ql.text = "Graphics Quality"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(ql)
	var q_names := ["LOW", "MEDIUM", "HIGH"]
	for i in range(3):
		var qi := i
		var active := int(GameState.settings.get("graphics_quality", 1)) == qi
		qrow.add_child(_btn(q_names[i], func():
			GameState.settings["graphics_quality"] = qi
			SaveManager.save_settings()
			show_settings()
		, Color(0.24, 0.48, 0.34) if active else Color(0.16, 0.22, 0.28)))
	_body.add_child(qrow)

	# FPS Preference
	var frow := HBoxContainer.new()
	var fl := Label.new()
	fl.text = "Frame Rate Target"
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(fl)
	for f in [30, 60]:
		var fv: int = f
		var active: bool = int(GameState.settings.get("target_fps", 30)) == fv
		frow.add_child(_btn("%d FPS" % f, func():
			GameState.settings["target_fps"] = fv
			SaveManager.save_settings()
			show_settings()
		, Color(0.24, 0.48, 0.34) if active else Color(0.16, 0.22, 0.28)))
	_body.add_child(frow)

	# Sliders
	_add_slider("Look Sensitivity", "sensitivity", 0.4, 2.2)
	_add_slider("Music Volume", "music_volume", 0.0, 1.0)
	_add_slider("Sound FX Volume", "sfx_volume", 0.0, 1.0)


func _add_slider(label_txt: String, key: String, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = float(GameState.settings.get(key, 0.8))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v):
		GameState.settings[key] = v
		SaveManager.save_settings()
	)
	row.add_child(sl)
	_body.add_child(row)


func show_death() -> void:
	_open("YOU DIED", "death")
	var msg := Label.new()
	msg.text = "The island claimed another survivor.\nLevel %d  |  Kills: %d  |  Days Survived: %d" % [
		GameState.level, GameState.total_kills, GameState.day_count
	]
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(msg)
	_body.add_child(_btn("LOAD LAST CHECKPOINT", func():
		get_tree().paused = false
		if SaveManager.load_game():
			get_tree().reload_current_scene()
		else:
			GameState.reset_new_game()
			get_tree().reload_current_scene()
	, Color(0.22, 0.46, 0.30)))
	_body.add_child(_btn("NEW GAME", func():
		get_tree().paused = false
		GameState.reset_new_game()
		get_tree().reload_current_scene()
	))
	_body.add_child(_btn("RETURN TO MENU", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	, Color(0.45, 0.20, 0.18)))


func show_victory() -> void:
	_open("ESCAPED THE ISLAND!", "victory")
	var msg := Label.new()
	msg.text = "You uncovered the truth behind Experiment 09, defeated Subject 09,\nand activated the rescue beacon.\n\nLevel %d  |  Kills: %d  |  Missions Completed: %d/10  |  Days: %d" % [
		GameState.level, GameState.total_kills, GameState.completed_missions.size(), GameState.day_count
	]
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(msg)
	_body.add_child(_btn("PLAY AGAIN", func():
		get_tree().paused = false
		GameState.reset_new_game()
		get_tree().reload_current_scene()
	, Color(0.22, 0.46, 0.30)))
	_body.add_child(_btn("MAIN MENU", func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	))
