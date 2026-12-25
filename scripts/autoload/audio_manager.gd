extends Node

## Offline Audio Manager with independent music & SFX volumes and looping ambience.

var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _sfx_idx: int = 0

const SFX_LIST := [
	"ui_click", "footstep", "melee_swing", "hit", "bow_shoot",
	"pistol_shot", "rifle_shot", "reload", "pickup", "craft",
	"quest_complete", "enemy_growl", "boss_roar", "player_hurt"
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_ambient_player = AudioStreamPlayer.new()
	add_child(_ambient_player)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)

	for sname in SFX_LIST:
		var path := "res://assets/audio/%s.wav" % sname
		if ResourceLoader.exists(path):
			_streams[sname] = load(path)

	var music_path := "res://assets/audio/music_survival.wav"
	if ResourceLoader.exists(music_path):
		var ms = load(music_path)
		if ms is AudioStreamWAV:
			ms.loop_mode = AudioStreamWAV.LOOP_FORWARD
			ms.loop_end = int(ms.get_length() * ms.mix_rate)
		_music_player.stream = ms

	var amb_path := "res://assets/audio/ambient_forest.wav"
	if ResourceLoader.exists(amb_path):
		var ams = load(amb_path)
		if ams is AudioStreamWAV:
			ams.loop_mode = AudioStreamWAV.LOOP_FORWARD
			ams.loop_end = int(ams.get_length() * ams.mix_rate)
		_ambient_player.stream = ams

	update_volumes()
	if _music_player.stream != null:
		_music_player.play()
	if _ambient_player.stream != null:
		_ambient_player.play()


func update_volumes() -> void:
	var mvol: float = float(GameState.settings.get("music_volume", 0.65))
	var svol: float = float(GameState.settings.get("sfx_volume", 0.85))
	if _music_player != null:
		_music_player.volume_db = linear_to_db(max(0.0001, mvol * 0.45)) if mvol > 0.01 else -80.0
	if _ambient_player != null:
		_ambient_player.volume_db = linear_to_db(max(0.0001, svol * 0.35)) if svol > 0.01 else -80.0


func play_sfx(sfx_name: String, pitch_jitter: float = 0.06, vol_mult: float = 1.0) -> void:
	if not _streams.has(sfx_name):
		return
	var svol: float = float(GameState.settings.get("sfx_volume", 0.85))
	if svol <= 0.01:
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = _streams[sfx_name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = linear_to_db(max(0.0001, svol * vol_mult * 0.72))
	p.play()
