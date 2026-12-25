class_name MiniMapControl
extends Control

## Live stylized radar mini-map showing island, zones, roads, enemies, objective beacon, and player heading.

var player: Node3D
var _map_scale: float = 0.42 # pixels per world meter


func _ready() -> void:
	custom_minimum_size = Vector2(142, 142)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.49

	# Ocean circle background
	draw_circle(c, r, Color(0.06, 0.16, 0.24, 0.86))

	# Draw simplified island disc & zones
	if player == null or not is_instance_valid(player):
		return
	var ppos := Vector2(player.global_position.x, player.global_position.z)

	# Zone blobs
	for zid in GameData.ZONES.keys():
		var zinfo: Dictionary = GameData.ZONES[zid]
		var zc: Vector2 = zinfo["center"]
		var off := (zc - ppos) * _map_scale
		if off.length() < r + 24.0:
			var sc: float = float(zinfo["radius"]) * _map_scale
			var col: Color = zinfo["color"]
			col.a = 0.55
			draw_circle(c + off, minf(sc, r * 0.72), col)

	# Roads
	for seg in TerrainUtils.ROADS:
		var a: Vector2 = c + (seg[0] - ppos) * _map_scale
		var b: Vector2 = c + (seg[1] - ppos) * _map_scale
		if (a - c).length() < r * 1.4 or (b - c).length() < r * 1.4:
			draw_line(a, b, Color(0.76, 0.62, 0.42, 0.55), 2.0)

	# Active mission waypoint beacon
	var m := GameState.get_current_mission()
	if not m.is_empty() and m.has("waypoint"):
		var wp: Vector2 = m["waypoint"]
		var off := (wp - ppos) * _map_scale
		if off.length() > r - 8.0:
			off = off.normalized() * (r - 8.0)
		draw_circle(c + off, 5.5, Color(1.0, 0.86, 0.24, 0.95))
		draw_arc(c + off, 8.5, 0, TAU, 16, Color(1.0, 0.86, 0.24, 0.55), 1.5)

	# Enemies within radar range
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.state == e.State.DEAD:
			continue
		var ep := Vector2(e.global_position.x, e.global_position.z)
		var off := (ep - ppos) * _map_scale
		if off.length() < r - 5.0:
			var ecol := Color(0.95, 0.25, 0.90) if e.is_boss else Color(0.95, 0.26, 0.22)
			draw_circle(c + off, 4.2 if e.is_boss else 2.8, ecol)

	# Player heading arrow
	var yaw: float = float(player.cam_yaw)
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([
		c + fwd * 8.0,
		c - fwd * 5.0 + right * 5.0,
		c - fwd * 2.5,
		c - fwd * 5.0 - right * 5.0
	])
	draw_colored_polygon(pts, Color(0.95, 1.0, 0.96))

	# Outer radar border ring
	draw_arc(c, r, 0, TAU, 48, Color(0.86, 0.72, 0.42, 0.80), 2.5)
	# N marker
	draw_string(ThemeDB.fallback_font, c + Vector2(-4, -r + 12), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(1, 0.9, 0.6))
