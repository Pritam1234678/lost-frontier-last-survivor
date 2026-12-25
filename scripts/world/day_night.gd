extends Node3D

## Dynamic day/night cycle updating sun/moon angle, ambient lighting, sky tint, and fog.

@export var day_duration_seconds: float = 260.0

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var _flash_timer: float = 0.0


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = int(GameState.settings.get("graphics_quality", 1)) >= 1
	sun.shadow_opacity = 0.65
	add_child(sun)

	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0055
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)

	_apply_lighting()


func _process(delta: float) -> void:
	if not GameState.game_paused and not GameState.is_dead:
		GameState.time_of_day += delta / day_duration_seconds
		if GameState.time_of_day >= 1.0:
			GameState.time_of_day -= 1.0
			GameState.day_count += 1
	_apply_lighting()


func apply_graphics_quality() -> void:
	var q: int = int(GameState.settings.get("graphics_quality", 1))
	sun.shadow_enabled = q >= 1
	env.fog_enabled = true


func _apply_lighting() -> void:
	var t := GameState.time_of_day # 0.0 = midnight, 0.25 = sunrise, 0.5 = noon, 0.75 = sunset
	var angle := (t - 0.25) * TAU
	var sun_elev := sin(angle) # -1 nadir, +1 zenith

	GameState.is_night = sun_elev < -0.05

	sun.rotation_degrees = Vector3(-rad_to_deg(angle), -35.0, 0.0)

	var day_f := clampf((sun_elev + 0.15) / 0.55, 0.0, 1.0)
	var sunset_f := clampf(1.0 - absf(sun_elev) / 0.35, 0.0, 1.0) * (1.0 - absf(t - 0.5) * 0.0)

	# Sun color & energy
	var day_col := Color(1.0, 0.96, 0.88)
	var sunset_col := Color(1.0, 0.58, 0.30)
	var moon_col := Color(0.45, 0.56, 0.82)
	if sun_elev >= 0.0:
		sun.light_color = day_col.lerp(sunset_col, sunset_f * 0.85)
		sun.light_energy = lerpf(0.55, 1.45, day_f)
	else:
		sun.light_color = moon_col
		sun.light_energy = 0.28

	# Ambient light
	var amb_day := Color(0.48, 0.56, 0.64)
	var amb_night := Color(0.11, 0.15, 0.26)
	env.ambient_light_color = amb_night.lerp(amb_day, day_f)
	env.ambient_light_energy = lerpf(0.42, 0.72, day_f)

	# Sky palette
	var top_day := Color(0.24, 0.50, 0.82)
	var top_sunset := Color(0.32, 0.28, 0.52)
	var top_night := Color(0.03, 0.05, 0.12)
	var hor_day := Color(0.68, 0.82, 0.92)
	var hor_sunset := Color(0.95, 0.52, 0.30)
	var hor_night := Color(0.06, 0.10, 0.18)

	var sky_top := top_night.lerp(top_day, day_f).lerp(top_sunset, sunset_f * 0.55)
	var sky_hor := hor_night.lerp(hor_day, day_f).lerp(hor_sunset, sunset_f * 0.75)

	sky_mat.sky_top_color = sky_top
	sky_mat.sky_horizon_color = sky_hor
	sky_mat.ground_horizon_color = sky_hor.darkened(0.25)
	sky_mat.ground_bottom_color = Color(0.08, 0.12, 0.10).lerp(Color(0.02, 0.04, 0.05), 1.0 - day_f)

	# Zone-reactive atmospheric fog (Dark Forest feels moodier)
	var fog_col := sky_hor
	var fog_d := lerpf(0.0115, 0.0046, day_f)
	if GameState.current_zone == "dark_forest":
		fog_col = fog_col.lerp(Color(0.10, 0.18, 0.18), 0.55)
		fog_d = maxf(fog_d, 0.0125)
	elif GameState.current_zone == "facility":
		fog_col = fog_col.lerp(Color(0.16, 0.28, 0.32), 0.35)

	env.fog_light_color = fog_col
	env.fog_density = fog_d
