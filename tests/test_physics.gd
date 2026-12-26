extends SceneTree

func _initialize() -> void:
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	# Equal-mass coin collision transfers momentum and resolves overlap.
	var coin_a := {"position": Vector2(500.0, 400.0), "velocity": Vector2(240.0, 0.0), "kind": "white"}
	var coin_b := {"position": Vector2(525.0, 400.0), "velocity": Vector2.ZERO, "kind": "black"}
	board._collide_coins(coin_a, coin_b)
	assert(coin_b.velocity.x > 0.0, "Coin impact must transfer momentum.")
	assert(coin_a.position.distance_to(coin_b.position) >= 25.9, "Coin overlap must be resolved.")
	# Wall contact clamps position and reverses the normal velocity.
	var wall_piece := {"position": Vector2(200.0, 400.0), "velocity": Vector2(-120.0, 0.0), "kind": "white"}
	board._resolve_piece_walls(wall_piece)
	assert(wall_piece.position.x >= board.BOARD.position.x + 45.0 + board.COIN_RADIUS, "Piece must remain inside the rail.")
	assert(wall_piece.velocity.x > 0.0, "Wall impact must rebound inward.")
	# A fast striker shot must reach and hit a coin instead of tunnelling through it.
	board.pieces.clear()
	var target := {"position": Vector2(640.0, 400.0), "velocity": Vector2.ZERO, "kind": "black"}
	board.pieces.append(target)
	board.current_player = 0
	board.striker = Vector2(640.0, 620.0)
	board._begin_shot(Vector2(0.0, -850.0))
	for _i in range(18): board._physics_process(1.0 / 60.0)
	assert(target.velocity.y < -100.0, "Fast striker must collide with and move the target coin.")
	# Pocket detection removes a coin and records it once.
	board.pieces.clear()
	board._begin_shot(Vector2.ZERO)
	board._add_coin(board._pockets()[0], "white")
	board._check_pocket(board.pieces.back(), board.pieces.back().position)
	assert(board.pieces.is_empty(), "Pocketed coin must be removed.")
	assert(board.pocketed_this_shot == 1, "Pocket must be counted once.")
	# Slow pieces settle before turn resolution.
	board.pieces.clear()
	board._begin_shot(Vector2(5.0, 0.0))
	board._physics_process(1.0 / 60.0)
	assert(not board.moving, "Shot resolves after all pieces are below the rest threshold.")
	print("physics tests passed")
	quit(0)

