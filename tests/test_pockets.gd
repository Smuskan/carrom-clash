extends SceneTree

func _initialize() -> void:
	await process_frame
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	var pocket_index := 0
	for pocket in board._pockets():
		# Slow centre entry: 40 px away to 25 px away.
		board.pieces.clear()
		board.scores = [0, 0]
		board.captured_coins = [[], []]
		board.current_player = 0
		board._begin_shot(Vector2.ZERO)
		var slow_piece := {"position": pocket + Vector2(25.0, 0.0), "velocity": Vector2.ZERO, "kind": "white"}
		board.pieces.append(slow_piece)
		assert(board._check_pocket(slow_piece, pocket + Vector2(40.0, 0.0)), "Slow coin must enter pocket %d." % pocket_index)
		assert(not board.pieces.has(slow_piece) and board.scores[0] == 1, "Slow pocket must remove and score exactly once.")
		assert(not board._check_pocket(slow_piece, slow_piece.position), "A removed coin must not score twice.")
		# A fast centre path crosses the pocket completely between physics samples.
		board.pieces.clear()
		board.scores = [0, 0]
		board.captured_coins = [[], []]
		board.current_player = 0
		board._begin_shot(Vector2.ZERO)
		var fast_piece := {"position": pocket + Vector2(80.0, 0.0), "velocity": Vector2(1800.0, 0.0), "kind": "white"}
		board.pieces.append(fast_piece)
		assert(board._check_pocket(fast_piece, pocket - Vector2(80.0, 0.0)), "Fast coin must not skip pocket %d." % pocket_index)
		assert(not board.pieces.has(fast_piece) and board.scores[0] == 1, "Fast pocket must remove and score once.")
		pocket_index += 1
	# A path whose coin centre stays outside the opening remains in play.
	board.pieces.clear()
	var miss := {"position": Vector2(200.0, 200.0), "velocity": Vector2.ZERO, "kind": "white"}
	board.pieces.append(miss)
	assert(not board._check_pocket(miss, Vector2(200.0, 200.0)), "Near-miss outside pocket radius must not auto-pocket.")
	print("all four slow/fast pocket tests passed")
	quit(0)
