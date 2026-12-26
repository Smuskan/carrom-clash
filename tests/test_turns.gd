extends SceneTree

func _initialize() -> void:
	var board_script := load("res://scripts/carrom_board.gd")
	var board = board_script.new()
	root.add_child.call_deferred(board)
	await process_frame
	# Miss: pass only once after settlement, and a duplicate settle is inert.
	board._begin_shot(Vector2.ZERO)
	board._physics_process(1.0 / 60.0)
	assert(board.current_player == 1, "A miss must pass the turn.")
	board._physics_process(1.0 / 60.0)
	assert(board.current_player == 1, "One shot must resolve exactly once.")
	# Pocket: retain turn after a legal coin pocket.
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board._physics_process(1.0 / 60.0)
	assert(board.current_player == 0, "A legal pocket must retain the player's turn.")
	assert(board.scores[0] == 1, "A pocket must update the score.")
	# Foul overrides a pocket and passes the turn.
	board.current_player = 0
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	board.striker_foul_this_shot = true
	board._physics_process(1.0 / 60.0)
	assert(board.current_player == 1, "A striker foul must pass the turn.")
	assert(board.scores[0] == 1, "Foul must reverse only the coin pocketed by that shot.")
	# A released diagonal pull must move the striker vertically; placement alone is baseline-locked.
	board.current_player = 0
	board.pieces.clear()
	board.striker = Vector2(640.0, 620.0)
	board._begin_shot(Vector2(0.0, -700.0))
	board._physics_process(0.05)
	assert(board.striker.y < 620.0, "Striker must travel toward the board after release.")
	assert(board.striker_velocity.y < 0.0, "Striker vertical velocity must be preserved in flight.")
	assert(not board._is_striker_position_legal(Vector2(640.0, 400.0)), "Striker must remain on its baseline while placing.")
	board.pieces.clear()
	board._add_coin(Vector2(600.0, 620.0), "white")
	assert(not board._is_striker_position_legal(Vector2(600.0, 620.0)), "Striker cannot be placed on top of a coin.")
	assert(board._is_striker_position_legal(Vector2(700.0, 620.0)), "Clear baseline placement must be legal.")
	# The turn reset always returns to the center of that player's baseline and clears velocity.
	board.current_player = 1
	board._reset_striker_for_turn()
	assert(board.striker == Vector2(640.0, 180.0), "Top player striker must reset to baseline center.")
	assert(board.striker_velocity == Vector2.ZERO, "Turn reset must clear striker velocity.")
	print("turn lifecycle tests passed")
	quit(0)

