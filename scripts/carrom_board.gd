extends Node2D

signal shot_finished

const BOARD := Rect2(300, 120, 680, 560)
const POCKET_RADIUS := 30.0
const COIN_RADIUS := 13.0
const STRIKER_RADIUS := 18.0
const MAX_SHOT_SPEED := 1800.0
const FRICTION_PER_60_HZ_TICK := 0.989
const LOW_SPEED_THRESHOLD := 220.0
const LOW_SPEED_FRICTION_PER_60_HZ_TICK := 0.90
const WALL_RESTITUTION := 0.86
const COIN_RESTITUTION := 0.90
const STRIKER_COIN_RESTITUTION := 0.90
const SUBSTEP_DISTANCE := COIN_RADIUS * 0.65
const REST_SPEED := 7.0

var pieces: Array[Dictionary] = []
var striker := Vector2(640, 620)
var striker_velocity := Vector2.ZERO
var striker_active := true
var aiming := false
var aim_point := Vector2.ZERO
var shot_power := 0.0
var moving := false
var current_player := 0
var player_coin_colours: Array[String] = ["white", "black"]
var scores := [0, 0]
var captured_coins: Array = [[], []]
var own_pocketed_this_shot := 0
var opponent_pocketed_this_shot := 0
var queen_pending_owner := -1
var queen_covered_by := -1
var queen_on_board := true
var ai_difficulty := "Medium"
var ai_aiming := false
var ai_aim_direction := Vector2.ZERO
var game_mode := "computer"
var paused := false
var pause_panel: PanelContainer
var winner_panel: PanelContainer
var confirmation_dialog: ConfirmationDialog
var pending_confirmation: Callable
var confirmation_active := false
var top_pause_button: Button
var toast_timer: Timer
var toast_text := ""
var status := "Drag the striker along the baseline, then pull back and release to shoot."
var shot_owner := -1
var pocketed_this_shot := 0
var queen_pocketed_this_shot := false
var striker_foul_this_shot := false
var shot_resolution_pending := false

func _ready() -> void:
	if get_tree().root.has_meta("ai_difficulty"):
		ai_difficulty = str(get_tree().root.get_meta("ai_difficulty"))
	if get_tree().root.has_meta("game_mode"):
		game_mode = str(get_tree().root.get_meta("game_mode"))
	_reset_rack()
	_build_hud()
	toast_timer = Timer.new()
	toast_timer.one_shot = true
	toast_timer.wait_time = 1.5
	toast_timer.timeout.connect(_clear_toast)
	add_child(toast_timer)
	set_process(true)
	set_physics_process(true)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not confirmation_active:
		_set_paused(not paused)

func _reset_rack() -> void:
	pieces.clear()
	var center := Vector2(640, 400)
	_add_coin(center, "queen")
	var count := 0
	for ring in [1, 2]:
		var n := 6 if ring == 1 else 12
		for i in range(n):
			var angle := TAU * float(i) / n + (0.0 if ring == 1 else 0.12)
			var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * (ring * COIN_RADIUS * 1.95)
			_add_coin(p, "white" if count % 2 == 0 else "black")
			count += 1
	queue_redraw()

func _add_coin(p: Vector2, kind: String) -> void:
	pieces.append({"position": p, "velocity": Vector2.ZERO, "kind": kind})

func _process(_delta: float) -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	if paused or confirmation_active:
		return
	# Substep fast motion so pieces cannot skip across a coin or rail in one tick.
	var max_speed := striker_velocity.length() if striker_active else 0.0
	for piece in pieces:
		max_speed = maxf(max_speed, piece.velocity.length())
	var steps := clampi(int(ceil(max_speed * delta / SUBSTEP_DISTANCE)), 1, 32)
	var step_delta := delta / float(steps)
	for _step in range(steps):
		_simulate_physics_step(step_delta)
	var any_moving := striker_active and striker_velocity.length() >= REST_SPEED
	for piece in pieces:
		if piece.velocity.length() >= REST_SPEED:
			any_moving = true
	if moving and not any_moving:
		_finish_shot()
	queue_redraw()

func _friction_for_speed(speed: float) -> float:
	return LOW_SPEED_FRICTION_PER_60_HZ_TICK if speed < LOW_SPEED_THRESHOLD else FRICTION_PER_60_HZ_TICK

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var controls := HBoxContainer.new()
	controls.position = Vector2(1000, 24)
	controls.add_theme_constant_override("separation", 8)
	layer.add_child(controls)
	top_pause_button = _make_game_icon_button("pause", "Pause", func(): _set_paused(not paused))
	controls.add_child(top_pause_button)
	controls.add_child(_make_game_icon_button("refresh", "Restart Game", _ask_restart))
	controls.add_child(_make_game_icon_button("home", "Main menu", _ask_menu))
	var menu_confirmation := ConfirmationDialog.new()
	menu_confirmation.dialog_text = "Are you sure you want to leave this match?"
	menu_confirmation.title = "Leave match"
	menu_confirmation.confirmed.connect(_run_pending_confirmation)
	menu_confirmation.canceled.connect(_cancel_pending_confirmation)
	layer.add_child(menu_confirmation)
	confirmation_dialog = menu_confirmation
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.position = Vector2(-150, -110)
	pause_panel.custom_minimum_size = Vector2(300, 220)
	pause_panel.visible = false
	layer.add_child(pause_panel)
	_style_game_modal(pause_panel)
	var panel_content := VBoxContainer.new()
	panel_content.add_theme_constant_override("separation", 10)
	pause_panel.add_child(panel_content)
	var heading := Label.new()
	heading.text = "PAUSED"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_content.add_child(heading)
	var resume := Button.new()
	resume.text = "Resume"
	_style_modal_button(resume)
	resume.pressed.connect(func(): _set_paused(false))
	resume.pressed.connect(func(): AudioManager.play_sfx("button"))
	panel_content.add_child(resume)
	var restart := Button.new()
	restart.text = "Restart match"
	_style_modal_button(restart)
	restart.pressed.connect(_ask_restart)
	restart.pressed.connect(func(): AudioManager.play_sfx("button"))
	panel_content.add_child(restart)
	var back := Button.new()
	back.text = "Main menu"
	_style_modal_button(back)
	back.pressed.connect(_ask_menu)
	back.pressed.connect(func(): AudioManager.play_sfx("button"))
	panel_content.add_child(back)
	winner_panel = PanelContainer.new()
	winner_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	winner_panel.position = Vector2(-180, -120)
	winner_panel.custom_minimum_size = Vector2(360, 240)
	winner_panel.visible = false
	layer.add_child(winner_panel)
	_style_game_modal(winner_panel)
	var result_content := VBoxContainer.new()
	result_content.add_theme_constant_override("separation", 12)
	winner_panel.add_child(result_content)
	var winner_title := Label.new()
	winner_title.name = "WinnerTitle"
	winner_title.text = "MATCH COMPLETE"
	winner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_content.add_child(winner_title)
	var play_again := Button.new()
	play_again.text = "Play Again"
	_style_modal_button(play_again)
	play_again.pressed.connect(_restart_match)
	play_again.pressed.connect(func(): AudioManager.play_sfx("button"))
	result_content.add_child(play_again)
	var result_menu := Button.new()
	result_menu.text = "Main Menu"
	_style_modal_button(result_menu)
	result_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	result_menu.pressed.connect(func(): AudioManager.play_sfx("button"))
	result_content.add_child(result_menu)

func _make_game_icon_button(icon_name: String, tooltip: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = "GameControl_" + icon_name
	button.custom_minimum_size = Vector2(48, 48)
	button.tooltip_text = tooltip
	button.icon = _load_icon_svg(icon_name)
	button.expand_icon = true
	button.flat = true
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("183d43")
	normal.border_color = Color("a77c43")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(13)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("2a5358")
	hover.border_color = Color("f2b441")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.mouse_entered.connect(func(): _animate_control(button, 1.06))
	button.mouse_exited.connect(func(): _animate_control(button, 1.0))
	button.pressed.connect(func(): AudioManager.play_sfx("button"); action.call())
	return button

func _style_game_modal(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("173b41")
	style.border_color = Color("c99b50")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	style.shadow_color = Color(0, 0, 0, 0.38)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", style)

func _style_modal_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(210, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("12343b"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f2b441")
	style.set_corner_radius_all(11)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("ffd16a")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", hover)

func _load_icon_svg(icon_name: String) -> Texture2D:
	var icon_path := ProjectSettings.globalize_path("res://assets/icons/" + icon_name + ".svg")
	var svg_data := FileAccess.get_file_as_string(icon_path)
	if svg_data.is_empty(): return null
	var image := Image.new()
	if image.load_svg_from_string(svg_data, 2.0) != OK: return null
	return ImageTexture.create_from_image(image)

func _animate_control(control: Control, scale_value: float) -> void:
	var tween := create_tween()
	tween.tween_property(control, "scale", Vector2.ONE * scale_value, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_paused(value: bool) -> void:
	paused = value
	if is_instance_valid(pause_panel):
		pause_panel.visible = paused
		if paused:
			pause_panel.modulate.a = 0.0
			pause_panel.scale = Vector2(0.97, 0.97)
			var panel_tween := create_tween()
			panel_tween.set_parallel(true)
			panel_tween.tween_property(pause_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			panel_tween.tween_property(pause_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(top_pause_button):
		top_pause_button.icon = _load_icon_svg("play" if paused else "pause")
		top_pause_button.tooltip_text = "Resume" if paused else "Pause"

func _ask_restart() -> void:
	confirmation_active = true
	pending_confirmation = _restart_match
	confirmation_dialog.dialog_text = "Are you sure you want to restart this match?"
	confirmation_dialog.title = "Restart match"
	confirmation_dialog.popup_centered()

func _ask_menu() -> void:
	confirmation_active = true
	pending_confirmation = func(): get_tree().change_scene_to_file("res://scenes/main.tscn")
	confirmation_dialog.dialog_text = "Are you sure you want to leave this match?"
	confirmation_dialog.title = "Leave match"
	confirmation_dialog.popup_centered()

func _run_pending_confirmation() -> void:
	confirmation_active = false
	if pending_confirmation.is_valid():
		pending_confirmation.call()
	pending_confirmation = Callable()

func _cancel_pending_confirmation() -> void:
	confirmation_active = false
	pending_confirmation = Callable()

func _flash_toast(message: String) -> void:
	toast_text = message
	toast_timer.start()
	queue_redraw()

func _clear_toast() -> void:
	toast_text = ""
	queue_redraw()

func _restart_match() -> void:
	paused = false
	confirmation_active = false
	pending_confirmation = Callable()
	current_player = 0
	shot_power = 0.0
	aiming = false
	scores = [0, 0]
	captured_coins = [[], []]
	queen_pending_owner = -1
	queen_covered_by = -1
	queen_on_board = true
	shot_resolution_pending = false
	moving = false
	striker_foul_this_shot = false
	shot_owner = -1
	pocketed_this_shot = 0
	own_pocketed_this_shot = 0
	opponent_pocketed_this_shot = 0
	queen_pocketed_this_shot = false
	ai_aiming = false
	striker_active = true
	striker_velocity = Vector2.ZERO
	toast_text = ""
	if is_instance_valid(toast_timer): toast_timer.stop()
	_reset_rack()
	_reset_striker_for_turn()
	status = "Break: white plays first. Drag striker, aim, then release."
	if is_instance_valid(pause_panel): pause_panel.visible = false
	if is_instance_valid(winner_panel): winner_panel.visible = false

func _simulate_physics_step(delta: float) -> void:
	for piece in pieces.duplicate():
		piece.velocity *= pow(_friction_for_speed(piece.velocity.length()), delta * 60.0)
		if piece.velocity.length() < REST_SPEED:
			piece.velocity = Vector2.ZERO
		var previous_position: Vector2 = piece.position
		piece.position += piece.velocity * delta
		if _check_pocket(piece, previous_position):
			continue
		_resolve_piece_walls(piece)
	if striker_active:
		striker_velocity *= pow(_friction_for_speed(striker_velocity.length()), delta * 60.0)
		if striker_velocity.length() < REST_SPEED:
			striker_velocity = Vector2.ZERO
		striker += striker_velocity * delta
		_resolve_striker_walls()
		for pocket in _pockets():
			if striker.distance_to(pocket) < POCKET_RADIUS:
				striker_foul_this_shot = true
				striker_active = false
				striker_velocity = Vector2.ZERO
				break
		if striker_active:
			for piece in pieces:
				_collide(striker, STRIKER_RADIUS, striker_velocity, piece, true)
	for i in range(pieces.size()):
		for j in range(i + 1, pieces.size()):
			_collide_coins(pieces[i], pieces[j])

func _collide(pos: Vector2, radius: float, velocity: Vector2, piece: Dictionary, is_striker: bool) -> void:
	var delta: Vector2 = piece.position - pos
	var distance: float = delta.length()
	if distance <= 0.001 or distance >= radius + COIN_RADIUS: return
	var normal: Vector2 = delta / distance
	var overlap: float = radius + COIN_RADIUS - distance
	piece.position += normal * overlap * 0.5
	if is_striker: striker -= normal * overlap * 0.5
	var relative: Vector2 = velocity - piece.velocity
	var toward: float = relative.dot(normal)
	if toward > 0:
		AudioManager.play_coin_hit(toward)
		var impulse: Vector2 = normal * toward * STRIKER_COIN_RESTITUTION
		piece.velocity += impulse
		if is_striker: striker_velocity -= impulse

func _collide_coins(a: Dictionary, b: Dictionary) -> void:
	var delta: Vector2 = b.position - a.position
	var distance := delta.length()
	var diameter := COIN_RADIUS * 2.0
	if distance <= 0.001 or distance >= diameter:
		return
	var normal := delta / distance
	var overlap := diameter - distance
	a.position -= normal * overlap * 0.5
	b.position += normal * overlap * 0.5
	var relative: Vector2 = a.velocity - b.velocity
	var approach := relative.dot(normal)
	if approach > 0.0:
		AudioManager.play_coin_hit(approach)
		var impulse := normal * approach * COIN_RESTITUTION
		a.velocity -= impulse
		b.velocity += impulse

func _resolve_piece_walls(piece: Dictionary) -> void:
	var min_x := BOARD.position.x + 45 + COIN_RADIUS
	var max_x := BOARD.end.x - 45 - COIN_RADIUS
	var min_y := BOARD.position.y + 45 + COIN_RADIUS
	var max_y := BOARD.end.y - 45 - COIN_RADIUS
	if piece.position.x < min_x:
		AudioManager.play_rail_hit(absf(piece.velocity.x))
		piece.position.x = min_x
		piece.velocity.x = absf(piece.velocity.x) * WALL_RESTITUTION
	if piece.position.x > max_x:
		AudioManager.play_rail_hit(absf(piece.velocity.x))
		piece.position.x = max_x
		piece.velocity.x = -absf(piece.velocity.x) * WALL_RESTITUTION
	if piece.position.y < min_y:
		AudioManager.play_rail_hit(absf(piece.velocity.y))
		piece.position.y = min_y
		piece.velocity.y = absf(piece.velocity.y) * WALL_RESTITUTION
	if piece.position.y > max_y:
		AudioManager.play_rail_hit(absf(piece.velocity.y))
		piece.position.y = max_y
		piece.velocity.y = -absf(piece.velocity.y) * WALL_RESTITUTION

func _resolve_striker_walls() -> void:
	# The baseline constrains only placement. During a shot the striker travels
	# freely inside the playable board and rebounds from all four rails.
	var min_x := BOARD.position.x + 45 + STRIKER_RADIUS
	var max_x := BOARD.end.x - 45 - STRIKER_RADIUS
	var min_y := BOARD.position.y + 45 + STRIKER_RADIUS
	var max_y := BOARD.end.y - 45 - STRIKER_RADIUS
	if striker.x < min_x:
		AudioManager.play_rail_hit(absf(striker_velocity.x))
		striker.x = min_x
		striker_velocity.x = absf(striker_velocity.x) * WALL_RESTITUTION
	elif striker.x > max_x:
		AudioManager.play_rail_hit(absf(striker_velocity.x))
		striker.x = max_x
		striker_velocity.x = -absf(striker_velocity.x) * WALL_RESTITUTION
	if striker.y < min_y:
		AudioManager.play_rail_hit(absf(striker_velocity.y))
		striker.y = min_y
		striker_velocity.y = absf(striker_velocity.y) * WALL_RESTITUTION
	elif striker.y > max_y:
		AudioManager.play_rail_hit(absf(striker_velocity.y))
		striker.y = max_y
		striker_velocity.y = -absf(striker_velocity.y) * WALL_RESTITUTION
	if not moving:
		striker.x = clampf(striker.x, 410.0, 870.0)
		striker.y = _baseline_y(current_player)

func _baseline_y(player: int) -> float:
	return 620.0 if player == 0 else 180.0

func _is_striker_position_legal(candidate: Vector2) -> bool:
	if absf(candidate.y - _baseline_y(current_player)) > 0.1:
		return false
	for piece in pieces:
		if candidate.distance_to(piece.position) < STRIKER_RADIUS + COIN_RADIUS + 2.0:
			return false
	return true

func _reset_striker_for_turn() -> void:
	striker_velocity = Vector2.ZERO
	striker = Vector2(640.0, _baseline_y(current_player))
	striker_active = true

func _check_pocket(piece: Dictionary, previous_position: Vector2) -> bool:
	if not pieces.has(piece):
		return false
	for pocket in _pockets():
		if _distance_to_segment(pocket, previous_position, piece.position) <= POCKET_RADIUS:
			if piece.kind == "white" or piece.kind == "black":
				AudioManager.play_sfx("pocket", 0.5, randf_range(0.96, 1.04))
				var own_kind := _player_coin_kind(shot_owner)
				if piece.kind == own_kind:
					pocketed_this_shot += 1
					own_pocketed_this_shot += 1
					captured_coins[shot_owner].append(piece.kind)
					scores[shot_owner] = captured_coins[shot_owner].size()
				else:
					opponent_pocketed_this_shot += 1
			elif piece.kind == "queen":
				AudioManager.play_sfx("queen", 0.85)
				queen_pocketed_this_shot = true
				queen_on_board = false
			pieces.erase(piece)
			status = "Coin pocketed!" if piece.kind != "queen" else "Queen pocketed."
			if piece.kind != "queen": _flash_toast("Coin pocketed")
			return true
	return false

func _distance_to_segment(point: Vector2, from: Vector2, to: Vector2) -> float:
	var segment := to - from
	if segment.length_squared() < 0.0001:
		return point.distance_to(from)
	var t := clampf((point - from).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(from + segment * t)

func _begin_shot(velocity: Vector2) -> void:
	shot_owner = current_player
	pocketed_this_shot = 0
	own_pocketed_this_shot = 0
	opponent_pocketed_this_shot = 0
	queen_pocketed_this_shot = false
	striker_foul_this_shot = false
	shot_resolution_pending = true
	striker_velocity = velocity.limit_length(MAX_SHOT_SPEED)
	AudioManager.play_shot(striker_velocity.length() / MAX_SHOT_SPEED)
	moving = true
	striker_active = true
	status = "Pieces moving..."

func _finish_shot() -> void:
	if not shot_resolution_pending:
		moving = false
		return
	moving = false
	shot_resolution_pending = false
	striker_velocity = Vector2.ZERO
	var previous_player := current_player
	if queen_pocketed_this_shot:
		if own_pocketed_this_shot > 0 and not striker_foul_this_shot:
			queen_covered_by = shot_owner
			queen_pending_owner = -1
			status = "Queen covered."
		elif not striker_foul_this_shot:
			queen_pending_owner = shot_owner
			status = "Queen is up: cover it on your next shot."
	if striker_foul_this_shot:
		AudioManager.play_sfx("foul", 0.75)
		_flash_toast("Foul")
		_return_one_coin(shot_owner)
		if queen_pocketed_this_shot or queen_pending_owner == shot_owner:
			_return_queen()
		status = "Striker foul: one of your coins is returned and turn passes."
	elif queen_pending_owner == shot_owner and not queen_pocketed_this_shot:
		if own_pocketed_this_shot > 0:
			queen_covered_by = shot_owner
			queen_pending_owner = -1
			status = "Queen covered."
		else:
			_return_queen()
			status = "Queen not covered; returned to the centre."
	if striker_foul_this_shot:
		current_player = 1 - shot_owner
	elif own_pocketed_this_shot > 0:
		current_player = shot_owner
	else:
		current_player = 1 - shot_owner
	_reset_striker_for_turn()
	if current_player != previous_player and not striker_foul_this_shot:
		AudioManager.play_sfx("turn", 0.6)
	if _has_won(shot_owner):
		status = "You win!" if shot_owner == 0 else "Computer wins!"
		AudioManager.play_sfx("win" if shot_owner == 0 else "lose", 0.9)
		_show_winner(shot_owner)
	elif _has_won(1 - shot_owner):
		status = "You win!" if shot_owner == 1 else "Computer wins!"
		AudioManager.play_sfx("win" if shot_owner == 1 else "lose", 0.9)
		_show_winner(1 - shot_owner)
	elif current_player == 1 and game_mode == "computer":
		status = "Computer turn."
		_computer_shot()
	elif current_player == 1:
		status = "Player 2 turn."
	else:
		status = "Your turn. Pull back from the striker and release to shoot."
		_flash_toast("Your turn")

func _show_winner(player: int) -> void:
	striker_active = false
	moving = false
	if not is_instance_valid(winner_panel):
		return
	var title := winner_panel.find_child("WinnerTitle", true, false) as Label
	if title:
		title.text = "YOU WIN" if player == 0 else "COMPUTER WINS"
	winner_panel.visible = true
	winner_panel.modulate.a = 0.0
	winner_panel.scale = Vector2(0.96, 0.96)
	var result_tween := create_tween()
	result_tween.set_parallel(true)
	result_tween.tween_property(winner_panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	result_tween.tween_property(winner_panel, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _return_one_coin(player: int) -> void:
	if captured_coins[player].is_empty():
		return
	var kind: String = captured_coins[player].pop_back()
	scores[player] = captured_coins[player].size()
	_add_coin(Vector2(640.0 + randf_range(-10.0, 10.0), 400.0 + randf_range(-10.0, 10.0)), kind)

func _return_queen() -> void:
	if queen_on_board:
		return
	_add_coin(Vector2(640.0, 400.0), "queen")
	queen_on_board = true
	queen_pending_owner = -1
	queen_covered_by = -1

func _has_won(player: int) -> bool:
	return scores[player] >= 9 and queen_covered_by == player

func _pockets() -> Array[Vector2]:
	# Align pocket centres with the inner coin-centre rail limits so the rails
	# cannot leave only a tiny unreachable sliver of each pocket exposed.
	var left := BOARD.position.x + 45.0 + COIN_RADIUS
	var right := BOARD.end.x - 45.0 - COIN_RADIUS
	var top := BOARD.position.y + 45.0 + COIN_RADIUS
	var bottom := BOARD.end.y - 45.0 - COIN_RADIUS
	return [Vector2(left, top), Vector2(right, top), Vector2(left, bottom), Vector2(right, bottom)]

func _computer_shot() -> void:
	if current_player != 1 or moving: return
	var candidates: Array[Dictionary] = []
	for coin in pieces:
		if coin.kind != _player_coin_kind(current_player):
			continue
		for pocket in _pockets():
			var pocket_line: Vector2 = pocket - coin.position
			if pocket_line.length() < 0.001:
				continue
			var impact: Vector2 = coin.position - pocket_line.normalized() * (COIN_RADIUS * 2.0)
			var shot: Vector2 = impact - striker
			if shot.length() < 1.0:
				continue
			var clear := _path_clear(striker, impact, coin)
			var score := -shot.length() * 0.4 - pocket_line.length() * 0.2
			if clear:
				score += 220.0
			candidates.append({"direction": shot.normalized(), "distance": shot.length(), "score": score, "clear": clear})
	if candidates.is_empty():
		return
	var choice := _choose_ai_shot(candidates, ai_difficulty)
	ai_aim_direction = choice.direction
	ai_aiming = true
	queue_redraw()
	await get_tree().create_timer(0.45).timeout
	while paused or confirmation_active:
		await get_tree().process_frame
	if current_player != 1 or moving:
		ai_aiming = false
		return
	ai_aiming = false
	_begin_shot(choice.direction * choice.power)

func _choose_ai_shot(candidates: Array[Dictionary], difficulty: String) -> Dictionary:
	var selected: Dictionary = candidates[randi_range(0, candidates.size() - 1)]
	var power := 470.0
	match difficulty:
		"Easy":
			# Easy uses a random legal target and deliberately variable aim/power.
			var jitter := randf_range(-0.28, 0.28)
			selected = selected.duplicate()
			selected.direction = selected.direction.rotated(jitter)
			power = randf_range(300.0, 540.0)
		"Medium":
			candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
			selected = candidates[0]
			power = clampf(300.0 + float(selected.distance) * 0.65, 360.0, 690.0)
		"Hard":
			candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
			selected = candidates[0]
			power = clampf(390.0 + float(selected.distance) * 0.72, 480.0, 850.0)
	return {"direction": selected.direction, "power": power, "candidate": selected}

func _path_clear(from: Vector2, to: Vector2, target: Dictionary) -> bool:
	var segment := to - from
	var segment_length := segment.length()
	if segment_length < 0.001:
		return false
	for piece in pieces:
		if piece == target:
			continue
		var along := clampf((piece.position - from).dot(segment) / segment.length_squared(), 0.0, 1.0)
		var closest := from + segment * along
		if closest.distance_to(piece.position) < COIN_RADIUS * 2.2:
			return false
	return true

func _unhandled_input(event: InputEvent) -> void:
	if paused or confirmation_active or moving or (current_player != 0 and game_mode != "local"): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if striker.distance_to(get_global_mouse_position()) < 42: aiming = true
			elif absf(get_global_mouse_position().y - _baseline_y(current_player)) < 42 and absf(get_global_mouse_position().x - striker.x) < 90:
				var candidate := Vector2(clampf(get_global_mouse_position().x, 410, 870), _baseline_y(current_player))
				if _is_striker_position_legal(candidate): striker = candidate
		else:
			if aiming:
				var pull := striker - get_global_mouse_position()
				if pull.length() > 20:
					_begin_shot(pull.normalized() * minf(pull.length() * 5.0, MAX_SHOT_SPEED))
					shot_finished.emit()
				else:
					status = "Pull farther back to shoot."
			aiming = false
	elif event is InputEventMouseMotion and not moving and current_player == 0:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not aiming and absf(event.position.y - _baseline_y(current_player)) < 42:
			var candidate := Vector2(clampf(event.position.x, 410, 870), _baseline_y(current_player))
			if _is_striker_position_legal(candidate): striker = candidate
		if aiming:
			aim_point = event.position
			AudioManager.play_pull()

func _draw() -> void:
	_draw_board()
	_draw_rack_pieces()
	if ai_aiming:
		var computer_tip := _aim_line_end(striker, ai_aim_direction, 300.0)
		draw_line(striker, computer_tip, Color("fff27a"), 5.0, true)
	if striker_active:
		draw_circle(striker + Vector2(3, 5), STRIKER_RADIUS + 2, Color(0, 0, 0, 0.26))
		draw_circle(striker, STRIKER_RADIUS, Color("d4b26c"))
		draw_arc(striker, STRIKER_RADIUS, 0, TAU, 48, Color("fff0c3"), 3)
		if aiming:
			var pull := striker - get_global_mouse_position()
			var aim_direction := pull.normalized()
			var tip := _aim_line_end(striker, aim_direction, 300.0)
			draw_line(striker, tip, Color("fff27a"), 5.0, true)
			draw_colored_polygon(PackedVector2Array([tip, tip - aim_direction.rotated(0.48) * 16.0, tip - aim_direction.rotated(-0.48) * 16.0]), Color("fff27a"))
			var power_ratio := clampf(pull.length() / 360.0, 0.0, 1.0)
			draw_rect(Rect2(480, 690, 320, 12), Color("302019"))
			draw_rect(Rect2(480, 690, 320.0 * power_ratio, 12), Color("e2bc7e"))
			draw_rect(Rect2(480, 690, 320, 12), Color("f2e4c9"), false, 1.0)

func _draw_board() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color("12343b"))
	draw_rect(BOARD.grow(25), Color("63331f"))
	draw_rect(BOARD, Color("8b4a2b"))
	draw_rect(BOARD.grow(-38), Color("f3d9a4"))
	draw_rect(BOARD.grow(-44), Color("f8e8c6"), false, 2)
	for pocket in _pockets():
		draw_circle(pocket + Vector2(2, 4), POCKET_RADIUS + 4, Color(0, 0, 0, 0.25))
		draw_circle(pocket, POCKET_RADIUS, Color("261914"))
	var center := Vector2(640, 400)
	draw_arc(center, 106, 0, TAU, 100, Color("a54e36"), 2)
	draw_arc(center, 20, 0, TAU, 48, Color("a54e36"), 2)
	for y in [180.0, 620.0]:
		draw_line(Vector2(410, y), Vector2(870, y), Color("884631"), 3)
		draw_arc(Vector2(410, y), 24, 0, TAU, 48, Color("884631"), 2)
		draw_arc(Vector2(870, y), 24, 0, TAU, 48, Color("884631"), 2)
	_draw_player_panel(1, _player_card_rect(1))
	_draw_player_panel(0, _player_card_rect(0))

func _player_card_rect(player: int) -> Rect2:
	const CARD_SIZE := Vector2(300.0, 70.0)
	const CENTER_X := 640.0
	if player == 1:
		return Rect2(Vector2(CENTER_X - CARD_SIZE.x * 0.5, 22.0), CARD_SIZE)
	return Rect2(Vector2(CENTER_X - CARD_SIZE.x * 0.5, 708.0), CARD_SIZE)

func _draw_player_panel(player: int, panel: Rect2) -> void:
	var active := current_player == player
	var shadow := panel.grow(3.0)
	shadow.position += Vector2(0.0, 3.0)
	draw_rect(shadow, Color(0.0, 0.0, 0.0, 0.20))
	draw_rect(panel, Color("543a2b") if active else Color("38271f"))
	draw_rect(panel, Color("e0bd79") if active else Color("806044"), false, 2.0 if active else 1.0)
	var icon_center := panel.position + Vector2(38.0, 35.0)
	if active:
		draw_circle(icon_center, 24.0, Color("f2b441", 0.18))
	draw_circle(icon_center, 21.0, Color("d0d4d2") if active else Color("778184"))
	draw_circle(icon_center, 17.0, Color("70412b"))
	draw_circle(icon_center, 14.0, Color("a9663d"))
	if player == 1 and game_mode == "computer":
		# Original monitor glyph inside the wood medallion.
		draw_rect(Rect2(icon_center.x - 12, icon_center.y - 9, 24, 17), Color("f1e3c2"), false, 2.0)
		draw_line(icon_center + Vector2(0, 8), icon_center + Vector2(0, 14), Color("f1e3c2"), 2.0)
		draw_line(icon_center + Vector2(-7, 14), icon_center + Vector2(7, 14), Color("f1e3c2"), 2.0)
	else:
		# Original person glyph drawn from primitives; no external icon asset.
		draw_circle(icon_center + Vector2(0, -8), 6.0, Color("f1e3c2"))
		draw_arc(icon_center + Vector2(0, 11), 12.0, PI, TAU, 24, Color("f1e3c2"), 3.0)
	var name := _player_label(player)
	var suffix := " (%s)" % ai_difficulty if player == 1 and game_mode == "computer" else ""
	var label_color := Color("fff0c6") if active else Color("d3bea0")
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(70, 30), name + suffix, HORIZONTAL_ALIGNMENT_LEFT, 215, 15, label_color)
	_draw_coin_indicator(panel.position + Vector2(79, 51), _player_coin_kind(player))
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(92, 56), "Score %d" % scores[player], HORIZONTAL_ALIGNMENT_LEFT, 150, 13, label_color)

func _player_coin_kind(player: int) -> String:
	return player_coin_colours[clampi(player, 0, player_coin_colours.size() - 1)]

func _draw_coin_indicator(center: Vector2, coin_kind: String) -> void:
	var is_white := coin_kind == "white"
	var face := Color("f4ead4") if is_white else Color("29282a")
	var edge := Color("b7a98e") if is_white else Color("756b5d")
	var inner_edge := Color("d4c7ad") if is_white else Color("504b45")
	draw_circle(center + Vector2(1.0, 2.0), 8.2, Color(0.0, 0.0, 0.0, 0.40))
	draw_circle(center, 8.0, edge)
	draw_circle(center, 6.8, face)
	draw_arc(center, 5.6, 0.0, TAU, 36, inner_edge, 0.8)
	var glint := Color(1.0, 1.0, 1.0, 0.34) if is_white else Color("8a8173")
	draw_arc(center + Vector2(-0.2, -0.2), 4.2, deg_to_rad(205.0), deg_to_rad(310.0), 20, glint, 0.8)

func _player_label(player: int) -> String:
	if game_mode == "local":
		return "Player 1" if player == 0 else "Player 2"
	return "You" if player == 0 else "Computer"

func _score_line() -> String:
	return "%s  %d        %s  %d" % [_player_label(0), scores[0], _player_label(1), scores[1]]

func _aim_line_end(origin: Vector2, direction: Vector2, max_length: float) -> Vector2:
	if direction.length_squared() < 0.0001:
		return origin
	var ray := direction.normalized()
	var inner := BOARD.grow(-44.0)
	var distance := max_length
	if ray.x > 0.0: distance = minf(distance, (inner.end.x - origin.x) / ray.x)
	elif ray.x < 0.0: distance = minf(distance, (inner.position.x - origin.x) / ray.x)
	if ray.y > 0.0: distance = minf(distance, (inner.end.y - origin.y) / ray.y)
	elif ray.y < 0.0: distance = minf(distance, (inner.position.y - origin.y) / ray.y)
	return origin + ray * maxf(distance, 0.0)

func _draw_rack_pieces() -> void:
	for piece in pieces:
		var color := Color("a6382b") if piece.kind == "queen" else (Color("282322") if piece.kind == "black" else Color("f7ecd5"))
		draw_circle(piece.position + Vector2(2, 3), COIN_RADIUS + 2, Color(0, 0, 0, 0.25))
		draw_circle(piece.position, COIN_RADIUS, color)
		draw_arc(piece.position, COIN_RADIUS, 0, TAU, 40, Color("b58a53"), 2)
