extends Control
## Home / title screen. Main scene of the project.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Levels = preload("res://levels/levels.gd")
const GAME_SCENE := "res://scenes/game.tscn"
const CONFIRM_DIALOG_SCENE := preload("res://scenes/start_over_dialog_popup.tscn")
const SettingsPopup = preload("res://scripts/settings_popup.gd")

const SCREEN_MARGIN := 24.0
const ART_SIZE := 65.0
const ART_GAP := -15.0
const ART_DROP := 1.0
const TITLE_SPACING := 6
const PLAYER_GAP := -0.0

var current_dialog: CanvasLayer
var _opening_overlay: ColorRect


## Smooth hover/press feedback for a home-screen button: grows and brightens
## slightly on hover, settles back on exit, and dips on press. Pivot is kept
## centered so the scale reads as "lift", not a shift toward one corner.
func _add_hover_effect(button: Button) -> void:
	if button == null:
		return
	button.mouse_entered.connect(func(): _hover_tween(button, 1.05, Color(1.12, 1.12, 1.12), 0.12))
	button.mouse_exited.connect(func(): _hover_tween(button, 1.0, Color(1, 1, 1), 0.14))
	button.button_down.connect(func(): _hover_tween(button, 0.95, Color(0.92, 0.92, 0.92), 0.06))
	button.button_up.connect(func():
		var target_scale := 1.05 if button.get_global_rect().has_point(get_global_mouse_position()) else 1.0
		_hover_tween(button, target_scale, Color(1, 1, 1), 0.1)
	)
	button.resized.connect(func(): button.pivot_offset = button.size * 0.5)
	# size isn't final on the first frame, so center the pivot once layout settles
	call_deferred("_center_pivot", button)


func _center_pivot(button: Button) -> void:
	if is_instance_valid(button):
		button.pivot_offset = button.size * 0.5


func _hover_tween(button: Button, target_scale: float, target_modulate: Color, duration: float) -> void:
	if not is_instance_valid(button):
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).set_parallel(true)
	tween.tween_property(button, "scale", Vector2(target_scale, target_scale), duration)
	tween.tween_property(button, "modulate", target_modulate, duration)


func _ready() -> void:
	theme = UiTheme.build()
	for button in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE
		_add_hover_effect(button as Button)

	_style_title()
	_send_art_behind_title()

	var grid := get_node_or_null("MenuBox/ButtonRow") as GridContainer
	if grid:
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)

	%NewGameButton.text = "New game"
	%InstructionsButton.text = "How to play"
	%WalkthroughButton.text = "Admin walkthrough"
	%NewGameButton.theme_type_variation = &"OutlineButton"
	%LevelsButton.theme_type_variation = &"OutlineButton"
	%InstructionsButton.theme_type_variation = &"OutlineButton"
	%QuitButton.theme_type_variation = &"QuietButton"
	%WalkthroughButton.theme_type_variation = &"QuietButton"
	%ContinueButton.custom_minimum_size.y = 72.0

	var save_info: Label = %SaveInfo
	var coins_label := _build_stats_row(save_info)
	_build_settings_button()
	_build_version_label()

	get_viewport().size_changed.connect(_layout_controls)

	%NewGameButton.pressed.connect(_on_new_game)
	%ContinueButton.pressed.connect(_on_continue)
	%LevelsButton.pressed.connect(_on_levels)
	%WalkthroughButton.pressed.connect(_on_walkthrough)
	%InstructionsButton.pressed.connect(_toggle_instructions)
	%CloseInstructionsButton.pressed.connect(_toggle_instructions)
	%QuitButton.pressed.connect(func(): get_tree().quit())

	var has_save: bool = GameState.has_save()
	%ContinueButton.visible = has_save
	save_info.get_parent().visible = has_save

	var stars_bar := get_node_or_null("%StarsBar") as ProgressBar
	if stars_bar:
		stars_bar.visible = has_save
		stars_bar.theme_type_variation = &"GoldBar"

	if has_save:
		%ContinueButton.text = "Continue\nLevel %d" % (GameState.current_level + 1)
		save_info.text = "%d / %d stars" % [GameState.total_stars(), GameState.max_stars()]
		coins_label.text = "%d coins" % GameState.coins
		if stars_bar:
			stars_bar.max_value = GameState.max_stars()
			stars_bar.value = GameState.total_stars()
			stars_bar.show_percentage = false
	if OS.has_feature("web"):
		%QuitButton.hide()
	_layout_controls()
	_layout_controls.call_deferred()
	
	var howto_popup := preload("res://scripts/howto_popup.gd").new()
	add_child(howto_popup)
	howto_popup.setup(self)
	_prepare_opening_intro()
	call_deferred("_play_opening_intro")


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode not in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return
	if _opening_overlay != null or current_dialog != null:
		return
	var settings := get_node_or_null("SettingsPopup") as Control
	if settings != null and settings.visible:
		return

	if %InstructionsOverlay.visible:
		_toggle_instructions()
	elif GameState.has_save():
		_on_continue()
	else:
		_on_new_game()
	get_viewport().set_input_as_handled()


func _prepare_opening_intro() -> void:
	var title_container := find_child("TitleContainer", true, false) as Control
	var menu := get_node_or_null("MenuBox") as Control
	if title_container == null or menu == null:
		return

	title_container.modulate.a = 0.0
	title_container.scale = Vector2(0.94, 0.94)
	for letter in title_container.get_children():
		if letter is Control:
			letter.modulate.a = 0.0
			letter.scale = Vector2(0.78, 0.78)
	menu.modulate.a = 0.0

	_opening_overlay = ColorRect.new()
	_opening_overlay.color = Color(0.015, 0.025, 0.02, 1.0)
	_opening_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_opening_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_opening_overlay)


func _play_opening_intro() -> void:
	await get_tree().process_frame
	var title_container := find_child("TitleContainer", true, false) as Control
	var menu := get_node_or_null("MenuBox") as Control
	if title_container == null or menu == null or _opening_overlay == null:
		return

	title_container.pivot_offset = title_container.size * 0.5
	var letters := title_container.get_children()
	for letter in letters:
		if letter is Control:
			letter.pivot_offset = letter.size * 0.5
	var menu_target_position := menu.position
	menu.position.y += 26.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(_opening_overlay, "color:a", 0.0, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(title_container, "modulate:a", 1.0, 0.6) \
		.set_delay(0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(title_container, "scale", Vector2.ONE, 0.8) \
		.set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in letters.size():
		var letter := letters[i] as Control
		if letter == null:
			continue
		var delay := 0.1 + i * 0.055
		tween.tween_property(letter, "modulate:a", 1.0, 0.35) \
			.set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(letter, "scale", Vector2.ONE, 0.5) \
			.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(menu, "modulate:a", 1.0, 0.55) \
		.set_delay(0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(menu, "position", menu_target_position, 0.7) \
		.set_delay(0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished

	if is_instance_valid(_opening_overlay):
		_opening_overlay.queue_free()
	_opening_overlay = null
	_apply_title_effects()


func _style_title() -> void:
	var title := get_node_or_null("Title") as Label
	if title == null:
		return
	var spaced := FontVariation.new()
	spaced.base_font = title.get_theme_font("font")
	spaced.spacing_glyph = TITLE_SPACING
	title.add_theme_font_override("font", spaced)


func _send_art_behind_title() -> void:
	var title := get_node_or_null("Title")
	if title == null:
		return
	for art_name in ["CrateArt", "PlayerArt"]:
		var art := get_node_or_null(art_name)
		if art:
			move_child(art, title.get_index())


func _apply_title_effects() -> void:
	var title_container := find_child("TitleContainer", true, false) as Control
	if title_container == null:
		print("ERROR: TitleContainer still not found anywhere in children!")
		return
		
	print("TitleContainer found! Starting dynamic float animation.")
	var original_y = title_container.position.y
	
	# Increased travel distance (12 pixels up) and made the timing snappier (1.2 seconds)
	var tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(title_container, "position:y", original_y - 12.0, 1.2)
	tween.tween_property(title_container, "position:y", original_y + 4.0, 1.2)


func _build_stats_row(save_info: Label) -> Label:
	var menu := save_info.get_parent()
	var row := HBoxContainer.new()
	menu.add_child(row)
	menu.move_child(row, save_info.get_index())
	save_info.reparent(row)
	save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	save_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_info.add_theme_font_size_override("font_size", 14)
	var coins := Label.new()
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coins.add_theme_font_size_override("font_size", 14)
	row.add_child(coins)
	return coins


func _build_settings_button() -> void:
	var grid := get_node_or_null("MenuBox/ButtonRow")
	if grid == null:
		return
	var settings := Button.new()
	settings.text = "Settings"
	settings.focus_mode = Control.FOCUS_NONE
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.theme_type_variation = &"OutlineButton"
	grid.add_child(settings)

	# Volume sliders, mute and fullscreen live in one shared dialog.
	var popup := SettingsPopup.new()
	add_child(popup)
	settings.pressed.connect(popup.open)


func _build_version_label() -> void:
	var version := Label.new()
	version.text = "v1.0"
	version.add_theme_font_size_override("font_size", 12)
	version.add_theme_color_override("font_color", Color("7fa08e"))
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)


func _layout_art() -> void:
	var title := get_node_or_null("Title") as Label
	if title == null:
		return
	var font := title.get_theme_font("font")
	var font_size := title.get_theme_font_size("font_size")
	var text_width := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x - TITLE_SPACING
	var center := title.global_position + title.size / 2.0
	var crate := get_node_or_null("CrateArt") as Control
	var player := get_node_or_null("PlayerArt") as Control
	if crate:
		crate.size = Vector2(ART_SIZE, ART_SIZE)
		crate.global_position = Vector2(
			center.x - text_width / 2.0 - ART_GAP - ART_SIZE,
			center.y - ART_SIZE / 2.0 + ART_DROP
		)
	if player:
		player.size = Vector2(ART_SIZE, ART_SIZE)
		player.global_position = Vector2(
			center.x + text_width / 2.0 + PLAYER_GAP,
			center.y - ART_SIZE / 2.0 + ART_DROP
		)


func _layout_controls() -> void:
	var viewport_size := get_viewport_rect().size
	var available_width := maxf(0.0, viewport_size.x - SCREEN_MARGIN * 2.0)
	var dialog_size := Vector2(
		minf(680.0, available_width),
		minf(600.0, maxf(0.0, viewport_size.y - SCREEN_MARGIN * 2.0))
	)
	%InstructionsCard.offset_left = -dialog_size.x / 2.0
	%InstructionsCard.offset_top = -dialog_size.y / 2.0
	%InstructionsCard.offset_right = dialog_size.x / 2.0
	%InstructionsCard.offset_bottom = dialog_size.y / 2.0

	var title_container := get_node_or_null("TitleContainer") as Control
	if title_container:
		title_container.anchor_left = 0.5
		title_container.anchor_right = 0.5
		title_container.anchor_top = 0.23
		title_container.anchor_bottom = 0.23
		title_container.offset_left = -512.0
		title_container.offset_top = -80.0
		title_container.offset_right = 512.0
		title_container.offset_bottom = 80.0
		var title_scale := minf(0.86, available_width / 1024.0)
		title_scale = minf(title_scale, maxf(0.35, viewport_size.y / 800.0))
		title_container.scale = Vector2.ONE * title_scale
		title_container.pivot_offset = Vector2(512.0, 80.0)

	var menu := get_node_or_null("MenuBox") as Control
	var button_grid := get_node_or_null("MenuBox/ButtonRow") as GridContainer
	if menu and button_grid:
		var menu_width := minf(420.0, available_width)
		button_grid.columns = 1 if available_width < 480.0 else 2
		menu.custom_minimum_size.x = menu_width
		menu.anchor_left = 0.5
		menu.anchor_right = 0.5
		menu.anchor_top = 0.70
		menu.anchor_bottom = 0.70
		menu.grow_vertical = Control.GROW_DIRECTION_BOTH
		var menu_minimum := menu.get_combined_minimum_size()
		menu_minimum.x = maxf(menu_minimum.x, menu_width)
		menu_minimum.y = maxf(menu_minimum.y, 1.0)
		menu.offset_left = -menu_minimum.x / 2.0
		menu.offset_right = menu_minimum.x / 2.0
		menu.offset_top = -menu_minimum.y / 2.0
		menu.offset_bottom = menu_minimum.y / 2.0
		var fit_width := available_width / menu_minimum.x
		var fit_height := maxf(0.0, viewport_size.y - SCREEN_MARGIN * 2.0) * 0.48 / menu_minimum.y
		var menu_scale := minf(1.0, minf(fit_width, fit_height))
		menu.scale = Vector2.ONE * menu_scale
		menu.pivot_offset = menu_minimum / 2.0

	_layout_art()


func _toggle_instructions() -> void:
	%InstructionsOverlay.visible = not %InstructionsOverlay.visible


func _on_new_game() -> void:
	if GameState.has_save():
		if current_dialog:
			return
		
		var dialog := CONFIRM_DIALOG_SCENE.instantiate() as CanvasLayer
		get_tree().root.add_child(dialog)
		current_dialog = dialog
		
		dialog.confirmed.connect(_execute_new_game)
		dialog.cancelled.connect(func(): current_dialog = null)
		dialog.popup_centered_animation()
	else:
		_execute_new_game()


func _execute_new_game() -> void:
	current_dialog = null
	_clear_admin_mode()
	GameState.new_game()
	SceneTransition.go_to_scene(GAME_SCENE)


func _clear_dialog_reference() -> void:
	if is_instance_valid(current_dialog):
		current_dialog.queue_free()
	current_dialog = null


func _on_levels() -> void:
	_clear_admin_mode()
	GameState.world_select_return = "res://scenes/home.tscn"
	get_tree().change_scene_to_file("res://scenes/world_select.tscn")


func _on_continue() -> void:
	_clear_admin_mode()
	SceneTransition.go_to_scene(GAME_SCENE)


func _on_walkthrough() -> void:
	GameState.walkthrough_mode = true
	GameState.admin_play_level = false
	GameState.walkthrough_level = clampi(GameState.current_level, 0, GameState.level_count() - 1)
	GameState.selected_world = Levels.world_of(GameState.walkthrough_level)
	GameState.world_select_return = "res://scenes/home.tscn"
	GameState.level_select_return = "res://scenes/home.tscn"
	get_tree().change_scene_to_file("res://scenes/world_select.tscn")


func _clear_admin_mode() -> void:
	GameState.walkthrough_mode = false
	GameState.admin_play_level = false
