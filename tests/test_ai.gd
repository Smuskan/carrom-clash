extends SceneTree

func _initialize() -> void:
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	var candidates: Array[Dictionary] = [
		{"direction": Vector2.RIGHT, "distance": 300.0, "score": 20.0, "clear": false},
		{"direction": Vector2.UP, "distance": 500.0, "score": 90.0, "clear": true}
	]
	var easy: Dictionary = board._choose_ai_shot(candidates, "Easy")
	var medium: Dictionary = board._choose_ai_shot(candidates, "Medium")
	var hard: Dictionary = board._choose_ai_shot(candidates, "Hard")
	assert(easy.power >= 300.0 and easy.power <= 540.0, "Easy power must remain bounded and intentionally modest.")
	assert(medium.candidate.score == 90.0, "Medium must select the best scored candidate.")
	assert(hard.candidate.score == 90.0, "Hard must select the best scored candidate.")
	assert(hard.power > medium.power, "Hard must use stronger, longer-range shot planning.")
	assert(easy.direction != medium.direction or easy.power != medium.power, "Easy must differ from deterministic Medium play.")
	assert(board._player_label(0) == "You" and board._player_label(1) == "Computer", "Computer match labels must identify both players.")
	board.game_mode = "local"
	assert(board._player_label(0) == "Player 1" and board._player_label(1) == "Player 2", "Local match labels must identify both players.")
	assert(board._score_line().begins_with("Player 1") and board._score_line().contains("Player 2"), "Local scoreboard must name both players.")
	var bottom_aim: Vector2 = board._aim_line_end(Vector2(640, 620), Vector2(0, -1), 300.0)
	var top_aim: Vector2 = board._aim_line_end(Vector2(640, 180), Vector2(0, 1), 300.0)
	var inner: Rect2 = board.BOARD.grow(-44.0)
	assert(inner.has_point(bottom_aim) and inner.has_point(top_aim), "Aim line must remain inside the playable board from both baselines.")
	var opponent_card: Rect2 = board._player_card_rect(1)
	var player_card: Rect2 = board._player_card_rect(0)
	assert(is_equal_approx(opponent_card.get_center().x, board.BOARD.get_center().x), "Opponent card must align with the board centre.")
	assert(is_equal_approx(player_card.get_center().x, board.BOARD.get_center().x), "Player card must align with the board centre.")
	assert(opponent_card.position.y < board.BOARD.position.y and player_card.position.y > board.BOARD.end.y, "Cards must sit above and below the board.")
	assert(opponent_card.size == player_card.size, "Player cards must share matching dimensions.")
	assert(not opponent_card.intersects(board.BOARD) and not player_card.intersects(board.BOARD), "Player cards must not overlap the board.")
	print("AI tests passed")
	quit(0)
