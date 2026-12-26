extends SceneTree

func _initialize() -> void:
	await process_frame
	var board = load("res://scenes/game.tscn").instantiate()
	root.add_child(board)
	await process_frame
	assert(board._player_coin_kind(0) == "white", "Player 1 should default to the white coin assignment.")
	assert(board._player_coin_kind(1) == "black", "Player 2 should default to the black coin assignment.")
	var swapped_colours: Array[String] = ["black", "white"]
	board.player_coin_colours = swapped_colours
	assert(board._player_coin_kind(0) == "black" and board._player_coin_kind(1) == "white", "Player indicators must follow changed coin assignments.")
	board.pieces.clear()
	var pocket: Vector2 = board._pockets()[0]
	var coin := {"position": pocket, "velocity": Vector2.ZERO, "kind": "black"}
	board.pieces.append(coin)
	board.shot_owner = 0
	assert(board._check_pocket(coin, pocket), "A coin centred in a pocket should register for the current shooter.")
	assert(board.scores[0] == 1 and board.captured_coins[0] == ["black"], "Rule ownership should use the same assigned colour shown in the card.")
	print("dynamic player coin indicator and scoring tests passed")
	quit(0)
