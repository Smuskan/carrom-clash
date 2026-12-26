extends Node

const SOUND_DIR := "res://sounds/"
const SETTINGS_PATH := "user://carrom_settings.cfg"
const MAX_SFX_VOICES := 8
const COLLISION_RATE_LIMIT_MS := 22

var music_enabled := true
var effects_enabled := true
var muted := false
var music_volume := 0.35
var effects_volume := 0.8
var _sounds: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _last_collision_ms := 0
var _last_pull_ms := 0
var _rng := RandomNumberGenerator.new()
var last_played_cue := ""
var played_cue_count := 0

func _ready() -> void:
	_rng.randomize()
	_ensure_buses()
	_load_sounds()
	_create_players()
	load_settings()
	play_music()

func _ensure_buses() -> void:
	var effects_bus := AudioServer.get_bus_index("SFX")
	if effects_bus < 0:
		AudioServer.add_bus()
		effects_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(effects_bus, "SFX")
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus < 0:
		AudioServer.add_bus()
		music_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_bus, "Music")

func _load_sounds() -> void:
	for name in ["shot", "coin_hit", "rail", "pocket", "queen", "pull", "button", "turn", "foul", "win", "lose", "background"]:
		var stream := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(SOUND_DIR + name + ".wav"))
		if stream:
			_sounds[name] = stream
	if _sounds.has("background"):
		var ambience: AudioStreamWAV = _sounds["background"]
		ambience.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ambience.loop_begin = 0
		ambience.loop_end = int(ambience.mix_rate * 3.0)

func _create_players() -> void:
	for _i in range(MAX_SFX_VOICES):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

func play_sfx(name: String, volume_scale: float = 1.0, pitch: float = 1.0) -> void:
	if muted or not effects_enabled or not _sounds.has(name):
		return
	var chosen: AudioStreamPlayer
	for player in _sfx_players:
		if not player.playing:
			chosen = player
			break
	if not chosen:
		return
	chosen.stream = _sounds[name]
	last_played_cue = name
	played_cue_count += 1
	chosen.volume_db = linear_to_db(maxf(clampf(effects_volume * volume_scale, 0.0, 1.0), 0.0001))
	chosen.pitch_scale = clampf(pitch, 0.65, 1.6)
	chosen.play()

func play_shot(power_ratio: float) -> void:
	var ratio := clampf(power_ratio, 0.0, 1.0)
	play_sfx("shot", 0.28 + ratio * 0.72, 0.94 + ratio * 0.14)

func play_coin_hit(speed: float) -> void:
	if not effects_enabled:
		return
	var now := Time.get_ticks_msec()
	if now - _last_collision_ms < COLLISION_RATE_LIMIT_MS:
		return
	_last_collision_ms = now
	var ratio := clampf(speed / 1500.0, 0.12, 1.0)
	play_sfx("coin_hit", 0.16 + ratio * 0.58, _rng.randf_range(0.91, 1.10))

func play_rail_hit(speed: float) -> void:
	if not effects_enabled:
		return
	var now := Time.get_ticks_msec()
	if now - _last_collision_ms < COLLISION_RATE_LIMIT_MS:
		return
	_last_collision_ms = now
	play_sfx("rail", clampf(speed / 1800.0, 0.12, 0.6), _rng.randf_range(0.92, 1.07))

func play_pull() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_pull_ms < 180:
		return
	_last_pull_ms = now
	play_sfx("pull", 0.14, _rng.randf_range(0.95, 1.05))

func play_music() -> void:
	if not _music_player or muted or not music_enabled or not _sounds.has("background"):
		return
	if not _music_player.playing:
		_music_player.stream = _sounds["background"]
		_music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001))
		_music_player.play()

func stop_music() -> void:
	if _music_player:
		_music_player.stop()

func set_audio_settings(p_music_enabled: bool, p_effects_enabled: bool, p_music_volume: float, p_effects_volume: float, p_muted: bool) -> void:
	music_enabled = p_music_enabled
	effects_enabled = p_effects_enabled
	muted = p_muted
	music_volume = clampf(p_music_volume, 0.0, 1.0)
	effects_volume = clampf(p_effects_volume, 0.0, 1.0)
	if _music_player:
		_music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001))
		if music_enabled and not muted: play_music()
		else: stop_music()
	save_settings()

func save_settings() -> Error:
	return save_settings_to(SETTINGS_PATH)

func save_settings_to(path: String) -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "effects_enabled", effects_enabled)
	config.set_value("audio", "muted", muted)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	return config.save(path)

func load_settings() -> void:
	load_settings_from(SETTINGS_PATH)

func load_settings_from(path: String) -> void:
	var config := ConfigFile.new()
	if config.load(path) == OK:
		music_enabled = bool(config.get_value("audio", "music_enabled", true))
		effects_enabled = bool(config.get_value("audio", "effects_enabled", true))
		muted = bool(config.get_value("audio", "muted", false))
		music_volume = float(config.get_value("audio", "music_volume", 0.35))
		effects_volume = float(config.get_value("audio", "effects_volume", 0.8))
	if _music_player:
		_music_player.volume_db = linear_to_db(maxf(music_volume, 0.0001))
	if muted or not music_enabled:
		stop_music()
	else:
		play_music()
