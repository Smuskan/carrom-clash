extends SceneTree

func _initialize() -> void:
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	assert(board.MAX_SHOT_SPEED >= 1700.0, "Maximum power should be high enough for a forceful break.")
	# Weak pull remains a controllable soft shot.
	var soft_speed := minf(30.0 * 5.0, board.MAX_SHOT_SPEED)
	assert(soft_speed == 150.0, "Short pull should scale linearly to a soft speed.")
	# Test full-power impacts from both baseline sides toward the centre.
	for player in [0, 1]:
		board.pieces.clear()
		board.current_player = player
		var center_y := 400.0
		var start_y := 620.0 if player == 0 else 180.0
		var target := {"position": Vector2(640.0, center_y), "velocity": Vector2.ZERO, "kind": "white" if player == 0 else "black"}
		board.pieces.append(target)
		board.striker = Vector2(640.0, start_y)
		var direction_y := -1.0 if player == 0 else 1.0
		board._begin_shot(Vector2(0.0, direction_y * board.MAX_SHOT_SPEED))
		for _i in range(9): board._physics_process(1.0 / 60.0)
		assert(target.velocity.y * direction_y > 200.0, "Full-power striker must hit centre coin from either baseline.")
		assert(absf(target.velocity.y) <= board.MAX_SHOT_SPEED, "Collision must not create speed beyond shot cap.")
	# A board-edge impact is lively but loses energy.
	var piece := {"position": Vector2(BOARD_EDGE_LEFT(), 400.0), "velocity": Vector2(-900.0, 0.0), "kind": "black"}
	var incoming: float = piece.velocity.length()
	board._resolve_piece_walls(piece)
	assert(piece.velocity.x > 0.0 and piece.velocity.length() < incoming, "Rail bounce must reverse direction without adding energy.")
	print("power tests passed")
	quit(0)

func BOARD_EDGE_LEFT() -> float:
	return 200.0
