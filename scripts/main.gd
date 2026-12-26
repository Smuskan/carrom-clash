extends Control

const CREAM := Color("f3d9a4")
const GOLD := Color("f2b441")
const WOOD := Color("8b4a2b")
const DARK := Color("12343b")
var screen := "home"
var difficulty := "Medium"
var music_volume := 0.35
var effects_volume := 0.8
var mute_icon_button: Button
var music_icon_button: Button
var effects_icon_button: Button
var music_percent_label: Label
var effects_percent_label: Label
var music_slider_control: HSlider
var effects_slider_control: HSlider

func _ready() -> void:
	get_window().min_size = Vector2i(900, 600)
	get_window().title = "Carrom"
	_load_settings()
	_build()

func _load_settings() -> void:
	AudioManager.load_settings()
	music_volume = AudioManager.music_volume
	effects_volume = AudioManager.effects_volume

func _save_settings() -> void:
	AudioManager.set_audio_settings(AudioManager.music_enabled, AudioManager.effects_enabled, music_volume, effects_volume, AudioManager.muted)

func _build() -> void:
	for child in get_children(): child.queue_free()
	modulate = Color(1, 1, 1, 0)
	var enter_tween := create_tween()
	enter_tween.tween_property(self, "modulate", Color.WHITE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var background := ColorRect.new()
	background.color = DARK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 14)
	layout.add_theme_constant_override("margin_left", 32)
	layout.add_theme_constant_override("margin_right", 32)
	add_child(layout)
	var title := Label.new()
	title.text = "CARROM" if screen == "home" else _screen_title()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", CREAM)
	layout.add_child(title)
	var caption := Label.new()
	caption.text = "A classic of aim, patience and wood."
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", GOLD)
	layout.add_child(caption)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(gap)
	match screen:
		"home":
			_add_label(layout, "Choose how you want to play")
			var modes := GridContainer.new()
			modes.columns = 2
			modes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			modes.add_theme_constant_override("h_separation", 16)
			modes.add_theme_constant_override("v_separation", 16)
			layout.add_child(modes)
			_add_mode_card(modes, "smart_toy", "Play with Computer", "Take on a clever opponent. Choose your challenge.", func(): screen = "computer"; _build())
			_add_mode_card(modes, "groups", "Play with a Friend", "Share the board in a local two-player match.", func(): screen = "friend"; _build())
			var home_actions := HBoxContainer.new()
			home_actions.alignment = BoxContainer.ALIGNMENT_CENTER
			home_actions.add_theme_constant_override("separation", 12)
			layout.add_child(home_actions)
			_add_small_action(home_actions, "settings", "Settings", func(): screen = "settings"; _build())
			_add_small_action(home_actions, "info", "About", func(): screen = "about"; _build())
		"computer":
			_add_label(layout, "Choose your opponent's difficulty")
			for level in ["Easy", "Medium", "Hard"]:
				_add_difficulty_button(layout, level)
			_add_button(layout, "Start computer match", func(): get_tree().root.set_meta("game_mode", "computer"); get_tree().root.set_meta("ai_difficulty", difficulty); screen = "game"; _build())
			_add_button(layout, "Back", func(): screen = "home"; _build())
		"friend":
			_add_label(layout, "One board. Two players. Take turns at the same screen.")
			_add_button(layout, "Start local 2-player match", func(): get_tree().root.set_meta("game_mode", "local"); screen = "game"; _build())
			_add_label(layout, "Online rooms are not connected yet.")
			_add_button(layout, "Back", func(): screen = "home"; _build())
		"settings":
			_build_settings_card(layout)
			_add_icon_text_button(layout, "arrow_back", "Back", func(): screen = "home"; _build())
		"about":
			_build_about_card(layout)
			_add_icon_text_button(layout, "arrow_back", "Back", func(): screen = "home"; _build())
		"game":
			get_tree().change_scene_to_file("res://scenes/game.tscn")
	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(bottom)
	if screen != "home":
		_add_label(layout, "")

func _make_slider(value: float, callback: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(150, 32)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.value_changed.connect(callback)
	return slider

func _build_settings_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(570.0, get_viewport_rect().size.x - 24.0), 350.0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1c464d")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(20)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	card.add_child(content)
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 10)
	content.add_child(heading)
	var gear := TextureRect.new()
	gear.texture = _icon_texture("settings")
	gear.custom_minimum_size = Vector2(34, 34)
	gear.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	gear.modulate = GOLD
	heading.add_child(gear)
	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", CREAM)
	heading.add_child(title)
	mute_icon_button = _icon_toggle("volume_up", "Mute all audio", _toggle_mute)
	content.add_child(_settings_row(mute_icon_button, "Mute all"))
	music_icon_button = _icon_toggle("music_note", "Toggle music", _toggle_music)
	music_percent_label = Label.new()
	music_percent_label.custom_minimum_size.x = 52
	music_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var music_row := _settings_slider_row(music_icon_button, music_percent_label, music_volume, _on_music_volume_changed)
	music_slider_control = music_row.get_child(1) as HSlider
	content.add_child(music_row)
	effects_icon_button = _icon_toggle("graphic_eq", "Toggle sound effects", _toggle_effects)
	effects_percent_label = Label.new()
	effects_percent_label.custom_minimum_size.x = 52
	effects_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var effects_row := _settings_slider_row(effects_icon_button, effects_percent_label, effects_volume, _on_effects_volume_changed)
	effects_slider_control = effects_row.get_child(1) as HSlider
	content.add_child(effects_row)
	_refresh_settings_icons()

func _build_about_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(540.0, get_viewport_rect().size.x - 32.0), 300.0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("38271f")
	style.border_color = Color("a77c43")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 9
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	card.add_child(content)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	content.add_child(heading)
	var info_icon := TextureRect.new()
	info_icon.texture = _icon_texture("info")
	info_icon.custom_minimum_size = Vector2(30, 30)
	info_icon.modulate = GOLD
	heading.add_child(info_icon)
	var title := Label.new()
	title.name = "AboutTitle"
	title.text = "Carrom"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", CREAM)
	heading.add_child(title)
	_add_about_text(content, "A tabletop classic, made for a quiet moment of aim and timing.", 17, CREAM)
	_add_about_text(content, "Set your angle and power, then watch the coins move under custom 2D physics. Play offline against a computer across three difficulty levels.", 14, Color("d8c4a5"))

func _add_about_text(parent: VBoxContainer, value: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

func _screen_title() -> String:
	match screen:
		"computer": return "Play with Computer"
		"friend": return "Play with a Friend"
		"settings": return "Settings"
		"about": return "About Carrom"
		_: return "CARROM"

func _add_mode_card(parent: GridContainer, icon_name: String, heading: String, description: String, action: Callable) -> void:
	var button := Button.new()
	button.name = "ModeCard_Computer" if icon_name == "smart_toy" else "ModeCard_Friend"
	button.custom_minimum_size = Vector2(340, 126)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = heading
	button.focus_mode = Control.FOCUS_ALL
	_apply_card_style(button)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var icon := TextureRect.new()
	icon.texture = _icon_texture(icon_name)
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = GOLD
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 7)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(copy)
	var name_label := Label.new()
	name_label.text = heading
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", CREAM)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(name_label)
	var detail := Label.new()
	detail.text = description
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", Color("d2c3a8"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(detail)
	button.mouse_entered.connect(func(): _animate_hover(button, 1.025))
	button.mouse_exited.connect(func(): _animate_hover(button, 1.0))
	button.pressed.connect(func(): _animate_press(button); AudioManager.play_sfx("button"); action.call())
	parent.add_child(button)

func _apply_card_style(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("1b4249")
	normal.border_color = Color("806044")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 16
	normal.content_margin_bottom = 16
	normal.shadow_color = Color(0, 0, 0, 0.22)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 3)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("24535a")
	hover.border_color = GOLD
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", hover)

func _add_small_action(parent: HBoxContainer, icon_name: String, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.icon = _icon_texture(icon_name)
	button.custom_minimum_size = Vector2(150, 48)
	button.tooltip_text = text
	_style_action_button(button)
	button.pressed.connect(func(): _animate_press(button); AudioManager.play_sfx("button"); action.call())
	parent.add_child(button)

func _animate_hover(control: Control, scale_value: float) -> void:
	var tween := create_tween()
	tween.tween_property(control, "scale", Vector2.ONE * scale_value, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _settings_row(icon_button: Button, label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 14)
	row.add_child(icon_button)
	var label := Label.new()
	label.text = label_text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", CREAM)
	row.add_child(label)
	return row

func _settings_slider_row(icon_button: Button, percent_label: Label, value: float, callback: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 12)
	row.add_child(icon_button)
	var slider := _make_slider(value, callback)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	percent_label.text = "%d%%" % roundi(value * 100.0)
	percent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	percent_label.add_theme_color_override("font_color", CREAM)
	row.add_child(percent_label)
	return row

func _icon_toggle(icon: String, tip: String, callback: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(52, 52)
	button.tooltip_text = tip
	button.flat = true
	button.expand_icon = true
	button.icon = _icon_texture(icon)
	button.pressed.connect(func(): _animate_press(button); AudioManager.play_sfx("button"); callback.call())
	return button

func _icon_text_button(parent: VBoxContainer, icon_name: String, text: String, action: Callable) -> void:
	_add_icon_text_button(parent, icon_name, text, action)

func _add_icon_text_button(parent: VBoxContainer, icon_name: String, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = "  " + text
	button.icon = _icon_texture(icon_name)
	button.custom_minimum_size = Vector2(320, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = text
	_style_action_button(button)
	button.pressed.connect(func(): _animate_press(button); AudioManager.play_sfx("button"); action.call())
	parent.add_child(button)

func _add_difficulty_button(parent: VBoxContainer, level: String) -> void:
	var button := Button.new()
	button.name = "Difficulty_" + level
	button.icon = _icon_texture("star")
	button.text = level + ("  (selected)" if difficulty == level else "")
	button.custom_minimum_size = Vector2(320, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = level + " difficulty"
	_style_action_button(button)
	button.pressed.connect(func(): _animate_press(button); AudioManager.play_sfx("button"); difficulty = level; _build())
	parent.add_child(button)

func _icon_texture(name: String) -> Texture2D:
	var path := ProjectSettings.globalize_path("res://assets/icons/" + name + ".svg")
	var svg := FileAccess.get_file_as_string(path)
	if svg.is_empty():
		return null
	var image := Image.new()
	if image.load_svg_from_string(svg, 2.0) != OK:
		return null
	return ImageTexture.create_from_image(image)

func _animate_press(button: Control) -> void:
	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2(0.94, 0.94), 0.06)
	tween.tween_property(button, "scale", Vector2.ONE, 0.09)

func _toggle_mute() -> void:
	AudioManager.muted = not AudioManager.muted
	_save_settings()
	_refresh_settings_icons()

func _toggle_music() -> void:
	AudioManager.music_enabled = not AudioManager.music_enabled
	_save_settings()
	_refresh_settings_icons()

func _toggle_effects() -> void:
	AudioManager.effects_enabled = not AudioManager.effects_enabled
	_save_settings()
	_refresh_settings_icons()

func _refresh_settings_icons() -> void:
	if not is_instance_valid(mute_icon_button):
		return
	mute_icon_button.icon = _icon_texture("volume_off" if AudioManager.muted else "volume_up")
	music_icon_button.icon = _icon_texture("music_off" if not AudioManager.music_enabled else "music_note")
	effects_icon_button.icon = _icon_texture("graphic_eq_off" if not AudioManager.effects_enabled else "graphic_eq")
	mute_icon_button.modulate = Color("888f91") if AudioManager.muted else GOLD
	music_icon_button.modulate = Color("888f91") if not AudioManager.music_enabled else GOLD
	effects_icon_button.modulate = Color("888f91") if not AudioManager.effects_enabled else GOLD
	music_percent_label.text = "%d%%" % roundi(music_volume * 100.0)
	effects_percent_label.text = "%d%%" % roundi(effects_volume * 100.0)

func _on_music_volume_changed(value: float) -> void:
	music_volume = value
	_save_settings()
	if is_instance_valid(music_percent_label): music_percent_label.text = "%d%%" % roundi(value * 100.0)

func _on_effects_volume_changed(value: float) -> void:
	effects_volume = value
	_save_settings()
	if is_instance_valid(effects_percent_label): effects_percent_label.text = "%d%%" % roundi(value * 100.0)

func _add_label(parent: VBoxContainer, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", CREAM)
	parent.add_child(label)

func _add_button(parent: VBoxContainer, value: String, action: Callable) -> void:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(320, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_action_button(button)
	button.pressed.connect(func(): AudioManager.play_sfx("button"); action.call())
	parent.add_child(button)

func _style_action_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", DARK)
	button.add_theme_color_override("font_hover_color", DARK)
	var style := StyleBoxFlat.new()
	style.bg_color = GOLD
	style.border_color = Color("ffe19b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("ffd16a")
	hover.shadow_color = Color(0, 0, 0, 0.2)
	hover.shadow_size = 5
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.mouse_entered.connect(func(): _animate_hover(button, 1.025))
	button.mouse_exited.connect(func(): _animate_hover(button, 1.0))
