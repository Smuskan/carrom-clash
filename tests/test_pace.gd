extends SceneTree

func _initialize() -> void:
	await process_frame
	var board = load("res://scripts/carrom_board.gd").new()
	root.add_child.call_deferred(board)
	await process_frame
	board.pieces.clear()
	board.current_player = 0
	board._begin_shot(Vector2(0.0, -board.MAX_SHOT_SPEED))
	var frames := 0
	while board.moving and frames < 600:
		board._physics_process(1.0 / 60.0)
		frames += 1
	var settle_seconds := float(frames) / 60.0
	assert(settle_seconds >= 3.0 and settle_seconds <= 5.0, "Full-power shot should settle in 3 to 5 seconds; got %.2f." % settle_seconds)
	assert(board._friction_for_speed(100.0) < board._friction_for_speed(500.0), "Low-speed drag must increase near rest.")
	var old_speed: float = board.MAX_SHOT_SPEED
	var old_frames := 0
	while old_speed >= board.REST_SPEED:
		old_speed *= 0.994
		old_frames += 1
	var old_seconds := float(old_frames) / 60.0
	print("previous tuning estimated settle: %.2fs; current measured settle: %.2fs" % [old_seconds, settle_seconds])
	quit(0)
