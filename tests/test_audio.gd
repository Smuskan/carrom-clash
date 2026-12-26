extends SceneTree

func _initialize() -> void:
	await process_frame
	var manager := root.get_node("AudioManager")
	var required := ["shot", "coin_hit", "rail", "pocket", "queen", "pull", "button", "turn", "foul", "win", "lose", "background"]
	for cue in required:
		assert(manager._sounds.has(cue), "Missing generated WAV cue: " + cue)
		assert(manager._sounds[cue] is AudioStreamWAV, "Cue must load as a WAV stream: " + cue)
	manager.play_shot(1.0)
	_assert_played(manager, "shot")
	_stop_voices(manager)
	manager.play_coin_hit(900.0)
	_assert_played(manager, "coin_hit")
	await create_timer(0.08).timeout
	_stop_voices(manager)
	manager._last_collision_ms = Time.get_ticks_msec() - 1000
	manager.play_rail_hit(600.0)
	_assert_played(manager, "rail")
	for cue in ["pocket", "queen", "button", "turn", "foul", "win", "lose"]:
		_stop_voices(manager)
		manager.play_sfx(cue)
		_assert_played(manager, cue)
	_stop_voices(manager)
	manager.play_pull()
	_assert_played(manager, "pull")
	assert(manager.played_cue_count >= 11, "Every one-shot cue should be queued for playback.")
	assert(manager.music_enabled and manager._sounds.has("background"), "Background loop should be available and enabled by default.")
	print("audio asset and trigger tests passed; queued cues: ", manager.played_cue_count)
	quit(0)

func _stop_voices(manager: Node) -> void:
	for player in manager._sfx_players:
		player.stop()

func _assert_played(manager: Node, cue: String) -> void:
	assert(manager.last_played_cue == cue, "Expected playback trigger for: " + cue)
