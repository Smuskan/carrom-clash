extends SceneTree

func _initialize() -> void:
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	# Player who breaks is white: own coin earns a turn; opponent coin does not.
	board.pieces.clear()
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._physics_process(1.0 / 60.0)
	assert(board.scores[0] == 1 and board.current_player == 0, "White pocket must score and retain turn.")
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "black")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._physics_process(1.0 / 60.0)
	assert(board.scores[0] == 1 and board.current_player == 1, "Opponent pocket must not score and must pass turn.")
	# Own coin remains the turn-retention condition even when an opponent coin also falls.
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._add_coin(board._pockets()[1], "black")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._physics_process(1.0 / 60.0)
	assert(board.current_player == 0 and board.scores[0] == 2, "Own pocket must retain turn even if opponent coin also falls.")
	# Queen covered by own coin on the same shot.
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "queen")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._add_coin(board._pockets()[1], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._physics_process(1.0 / 60.0)
	assert(board.queen_covered_by == 0 and not board.queen_on_board, "Queen should be covered by same-shot own pocket.")
	# Foul returns one previously pocketed own coin and passes the turn.
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board.striker_foul_this_shot = true
	var before_count: int = board.pieces.size()
	var score_before_foul: int = board.scores[0]
	board._physics_process(1.0 / 60.0)
	assert(board.scores[0] == score_before_foul - 1, "Foul must return exactly one own coin to the board.")
	assert(board.pieces.size() == before_count + 1, "Returned own coin must be restored to the centre.")
	assert(board.current_player == 1, "Foul must pass the turn.")
	# Full-match winner requires all nine own coins and a covered queen.
	board.pieces.clear()
	board.current_player = 0
	board.captured_coins[0] = ["white", "white", "white", "white", "white", "white", "white", "white", "white"]
	board.scores[0] = 9
	board.queen_covered_by = 0
	board._begin_shot(Vector2.ZERO)
	board._finish_shot()
	assert(board.status == "You win!", "Nine own coins and covered queen must win the match.")
	assert(board.winner_panel.visible, "A completed match must display the winner screen.")
	print("rules tests passed")
	quit(0)

