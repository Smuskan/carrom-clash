extends SceneTree

func _initialize() -> void:
	await process_frame
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var computer := main.find_child("ModeCard_Computer", true, false) as Button
	var friend := main.find_child("ModeCard_Friend", true, false) as Button
	assert(computer != null and friend != null, "Home must show both game mode cards.")
	assert(computer.custom_minimum_size.x >= 320 and friend.custom_minimum_size.x >= 320, "Mode cards need readable touch sized targets.")
	assert(computer.find_children("", "Label", true, false).size() >= 2, "Computer card must include title and description.")
	assert(friend.find_children("", "Label", true, false).size() >= 2, "Friend card must include title and description.")
	assert(computer.icon == null and friend.icon == null, "Card illustrations are custom children, not default button icons.")
	computer.pressed.emit()
	await process_frame
	assert(main.screen == "computer" and main.find_child("Difficulty_Easy", true, false) != null, "Computer card must open difficulty selection.")
	assert(main.find_child("Difficulty_Hard", true, false) != null, "All difficulty choices must remain available.")
	(main.find_child("Difficulty_Hard", true, false) as Button).pressed.emit()
	await process_frame
	assert(main.difficulty == "Hard" and main.find_child("Difficulty_Hard", true, false) != null, "Difficulty selection must update and stay visible.")
	main.screen = "home"
	main._build()
	await process_frame
	_find_button(main, "Settings").pressed.emit()
	await process_frame
	assert(main.screen == "settings" and main.find_child("SettingsTitle", true, false) != null, "Settings action must open its existing screen.")
	main.screen = "home"
	main._build()
	await process_frame
	_find_button(main, "About").pressed.emit()
	await process_frame
	assert(main.screen == "about" and main.find_child("AboutTitle", true, false) != null, "About action must open its existing screen.")
	main.screen = "home"
	main._build()
	await process_frame
	friend = main.find_child("ModeCard_Friend", true, false) as Button
	friend.pressed.emit()
	await process_frame
	assert(main.screen == "friend" and _has_button_text(main, "Start local 2-player match"), "Friend card must lead to the local match start.")
	assert(main.find_child("Settings", true, false) == null, "Secondary actions should stay on the home screen, not appear in setup.")
	print("home mode cards and setup navigation tests passed")
	quit(0)

func _has_button_text(node: Node, value: String) -> bool:
	for button in node.find_children("", "Button", true, false):
		if (button as Button).text == value:
			return true
	return false

func _find_button(node: Node, value: String) -> Button:
	for button in node.find_children("", "Button", true, false):
		if (button as Button).text.strip_edges() == value:
			return button as Button
	return null
