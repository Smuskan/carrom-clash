extends SceneTree

func _initialize() -> void:
	await process_frame
	var manager = root.get_node("AudioManager")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.screen = "settings"
	main._build()
	await process_frame
	assert(main.find_child("SettingsTitle", true, false) != null, "Settings card title must be present and unclipped in the scene tree.")
	assert(main.mute_icon_button and main.music_icon_button and main.effects_icon_button, "All three icon toggles must exist.")
	assert(main.mute_icon_button.icon and main.music_icon_button.icon and main.effects_icon_button.icon, "Material SVG icons must load.")
	var previous_mute: bool = manager.muted
	main.mute_icon_button.pressed.emit()
	assert(manager.muted != previous_mute, "Mute icon must toggle all audio.")
	main.mute_icon_button.pressed.emit()
	assert(manager.muted == previous_mute, "Second mute press must restore audio.")
	main.music_slider_control.value = 0.4
	assert(is_equal_approx(manager.music_volume, 0.4), "Music slider must update music gain.")
	main.effects_slider_control.value = 0.6
	assert(is_equal_approx(manager.effects_volume, 0.6), "Effects slider must update effects gain.")
	var test_path := "res://tests/.audio_settings_test.cfg"
	var save_result: Error = manager.save_settings_to(test_path)
	assert(save_result == OK, "Audio settings serialization should save to a writable test path.")
	manager.music_volume = 0.0
	manager.effects_volume = 0.0
	manager.load_settings_from(test_path)
	assert(is_equal_approx(manager.music_volume, 0.4), "Saved music volume must reload.")
	assert(is_equal_approx(manager.effects_volume, 0.6), "Saved effects volume must reload.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	main.screen = "about"
	main._build()
	await process_frame
	assert(main.find_child("AboutTitle", true, false) != null, "About card should have a game title.")
	var about_text := []
	for node in main.find_children("", "Label", true, false):
		about_text.append((node as Label).text)
	assert(about_text.any(func(value: String) -> bool: return value.contains("aim and timing")), "About intro should be present.")
	assert(about_text.any(func(value: String) -> bool: return value.contains("custom 2D physics")), "About gameplay description should be present.")
	assert(not about_text.any(func(value: String) -> bool: return value.contains("Designed & Developed by Muskan S.")), "The removed developer credit must not appear in About.")
	assert(not about_text.any(func(value: String) -> bool: return value.contains("Version 1.0") or value.contains("Copyright")), "Version and copyright text must not appear in About.")
	print("settings card, mute, sliders and persistence tests passed")
	quit(0)
