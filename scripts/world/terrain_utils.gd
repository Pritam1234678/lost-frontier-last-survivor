class_name TerrainUtils
extends RefCounted

## Deterministic island terrain height, road/path detection, river carving, and zone lookup.
## Shared identically by terrain mesh, collision, props, player spawn, AI, pickups, and minimap.

const ISLAND_HALF := 180.0
const WATER_LEVEL := 0.0

const ZONE_FLATS := [
	{"pos": Vector2(0, 92), "r": 26.0, "h": 3.4},       # Crash Landing Forest clearing
	{"pos": Vector2(-14, 66), "r": 12.0, "h": 3.2},     # Abandoned campsite
	{"pos": Vector2(-78, 18), "r": 28.0, "h": 4.2},     # Abandoned Village
	{"pos": Vector2(78, 16), "r": 28.0, "h": 5.0},      # Military Outpost
	{"pos": Vector2(-58, -76), "r": 22.0, "h": 4.5},    # Dark Forest hollow
	{"pos": Vector2(-24, -92), "r": 12.0, "h": 4.4},    # Hidden Cave approach
	{"pos": Vector2(36, -98), "r": 30.0, "h": 4.8},     # Secret Research Facility
]

const ROADS := [
	[Vector2(0, 98), Vector2(-14, 66)],
	[Vector2(-14, 66), Vector2(-46, 40)],
	[Vector2(-46, 40), Vector2(-78, 18)],
	[Vector2(-14, 66), Vector2(34, 42)],
	[Vector2(34, 42), Vector2(78, 16)],
	[Vector2(-78, 18), Vector2(-68, -28)],
	[Vector2(-68, -28), Vector2(-58, -76)],
	[Vector2(-58, -76), Vector2(-24, -92)],
	[Vector2(-24, -92), Vector2(36, -98)],
	[Vector2(78, 16), Vector2(58, -46)],
	[Vector2(58, -46), Vector2(36, -98)],
]


static func get_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var dist := p.length()

	# Base rolling island shape
	var edge := 1.0 - smoothstep(126.0, 174.0, dist)
	var n1 := sin(x * 0.032) * cos(z * 0.029) * 4.2
	var n2 := sin(x * 0.075 + 1.2) * sin(z * 0.068 - 0.7) * 1.9
	var n3 := cos((x + z) * 0.022) * 2.4
	var h := (3.6 + n1 + n2 + n3) * edge - (1.0 - edge) * 6.5

	# Northern mountain rim around facility & dark forest
	var m_dist := p.distance_to(Vector2(-8, -138))
	if m_dist < 42.0:
		h += (1.0 - smoothstep(8.0, 42.0, m_dist)) * 12.0

	# Central scenic ridge
	var ridge := p.distance_to(Vector2(0, -12))
	if ridge < 34.0:
		h += (1.0 - smoothstep(8.0, 34.0, ridge)) * 6.5

	# Winding shallow river cutting across south-west/south-east
	var river_z := 58.0 + sin(x * 0.045) * 12.0
	var r_dist := absf(z - river_z)
	if r_dist < 7.5 and absf(x) < 120.0:
		# Keep shallow crossing near campsite bridge
		var bridge_keep := smoothstep(4.0, 12.0, p.distance_to(Vector2(-10, 56)))
		var carve := (1.0 - smoothstep(1.5, 7.5, r_dist)) * 3.1 * bridge_keep
		h -= carve

	# Small calm lake west of center
	var lake_d := p.distance_to(Vector2(-24, 18))
	if lake_d < 18.0:
		h -= (1.0 - smoothstep(5.0, 18.0, lake_d)) * 4.6

	# Flatten key zone hubs so buildings/props sit naturally
	for zf in ZONE_FLATS:
		var zd := p.distance_to(zf["pos"])
		var r: float = zf["r"]
		if zd < r + 14.0:
			var t := 1.0 - smoothstep(r * 0.65, r + 14.0, zd)
			h = lerpf(h, zf["h"], t)

	# Slight outer boundary cliff / shore
	return max(-5.5, h)


static func get_road_factor(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 999.0
	for seg in ROADS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var d := _dist_to_seg(p, a, b)
		if d < best:
			best = d
	return 1.0 - smoothstep(2.4, 5.2, best)


static func get_zone_at(x: float, z: float) -> String:
	var p := Vector2(x, z)
	var best_zone := "forest"
	var best_dist := 9999.0
	for zid in GameData.ZONES.keys():
		var zinfo: Dictionary = GameData.ZONES[zid]
		var d := p.distance_to(zinfo["center"])
		if d < best_dist:
			best_dist = d
			best_zone = zid
	return best_zone


static func is_in_water(x: float, z: float) -> bool:
	return get_height(x, z) < WATER_LEVEL - 0.15


static func _dist_to_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
