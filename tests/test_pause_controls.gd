extends SceneTree

func _initialize() -> void:
	await process_frame
	var board = load("res://scenes/game.tscn").instantiate()
	root.add_child(board)
	await process_frame
	assert(board.top_pause_button.icon != null and board.top_pause_button.tooltip_text == "Pause", "Pause icon and tooltip must load.")
	var restart_button := board.find_child("GameControl_refresh", true, false) as Button
	assert(restart_button != null and restart_button.icon != null and restart_button.tooltip_text == "Restart Game", "Restart icon, size and tooltip control must be present.")
	board._begin_shot(Vector2(120.0, 0.0))
	var frozen_position: Vector2 = board.striker
	var frozen_velocity: Vector2 = board.striker_velocity
	board._set_paused(true)
	assert(board.top_pause_button.tooltip_text == "Resume" and board.top_pause_button.icon != null, "Paused control must switch to play/resume icon.")
	board._physics_process(0.1)
	assert(board.striker == frozen_position and board.striker_velocity == frozen_velocity, "Pause must freeze exact physics state.")
	board._set_paused(false)
	board._physics_process(1.0 / 60.0)
	assert(board.striker != frozen_position, "Resume must continue physics from the frozen state.")
	restart_button.pressed.emit()
	var confirm_position: Vector2 = board.striker
	board._physics_process(0.1)
	assert(board.confirmation_active and board.confirmation_dialog.visible and board.striker == confirm_position, "Restart confirmation must freeze gameplay until answered.")
	board._cancel_pending_confirmation()
	board.scores = [8, 4]
	board.captured_coins = [["white"], ["black"]]
	board.queen_covered_by = 0
	board.queen_pending_owner = 1
	board.queen_on_board = false
	board.queen_pocketed_this_shot = true
	board.ai_aiming = true
	board._restart_match()
	assert(not board.moving and board.striker_velocity == Vector2.ZERO, "Restart must clear shot motion.")
	assert(board.pieces.size() == 19 and board.scores == [0, 0], "Restart must restore the full rack and scores.")
	assert(board.captured_coins == [[], []] and board.queen_covered_by == -1 and board.queen_pending_owner == -1 and board.queen_on_board, "Restart must clear captured-coin and queen states.")
	assert(not board.ai_aiming and not board.queen_pocketed_this_shot and board.current_player == 0, "Restart must clear transient and turn state.")
	print("pause, resume, confirmation and restart tests passed")
	quit(0)
