extends Control
## Level select: stars per level, locked / unlocked levels and star checkpoint progress.
## Matches world select's exact width structure and features smooth professional animations.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Levels = preload("res://levels/levels.gd")
const GAME_SCENE := "res://scenes/game.tscn"
const WORLD_SELECT_SCENE := "res://scenes/world_select.tscn"

const COL_ORANGE := Color("e88028")
const COL_PANEL := Color(0.08, 0.17, 0.11, 0.95)
const COL_CREAM := Color("f3ead0")
const COL_MUTED := Color("a9c2b4")
const COL_GOLD := Color("f2c14e")
const COL_GREEN := Color("8fd08a")
const COL_LOCKED_BORDER := Color("3d5248")
const COL_LOCKED_TEXT := Color("6f8579")
const COL_DARK := Color("173226")

var _message: Label
var _scroll: ScrollContainer
var _grids: Array[GridContainer] = []
var _level_buttons: Dictionary = {}
var _world := 0


func _ready() -> void:
	theme = UiTheme.build()
	_world = clampi(GameState.selected_world, 0, GameState.world_count() - 1)
	_build_ui()
	get_viewport().size_changed.connect(_apply_columns)
	_apply_columns()

	# Scroll to the level the player is on.
	await get_tree().process_frame
	var current: int = GameState.walkthrough_level if GameState.walkthrough_mode else mini(GameState.current_level, Levels.DATA.size() - 1)
	if _level_buttons.has(current):
		_scroll.ensure_control_visible(_level_buttons[current])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(GameState.level_select_return)


# ---------------------------------------------------------------- helpers

func _box(bg: Color, radius: int, border: Color = Color.TRANSPARENT, border_w: int = 0, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_content_margin_all(margin)
	return sb


## Difficulty badge color graduated across all 10 worlds (green -> yellow ->
## orange -> red) rather than matching keywords in the label text, so an
## "Expert" world can never fall through to the Easy-green default again.
func _difficulty_colors(world: int) -> Dictionary:
	var stops := [
		{"bg": Color("1d4a30"), "fg": Color("8fd08a")},
		{"bg": Color("4a3a14"), "fg": Color("f2c14e")},
		{"bg": Color("4a2a14"), "fg": Color("ffa65a")},
		{"bg": Color("4a1818"), "fg": Color("ff6a5a")},
	]
	var t: float = clampf(float(world) / 9.0, 0.0, 1.0) * float(stops.size() - 1)
	var i: int = clampi(int(t), 0, stops.size() - 2)
	var f: float = t - float(i)
	var bg: Color = stops[i]["bg"].lerp(stops[i + 1]["bg"], f)
	var fg: Color = stops[i]["fg"].lerp(stops[i + 1]["fg"], f)
	return {"bg": bg, "fg": fg}


func _pill(text: String, bg: Color, border: Color, fg: Color, size: int = 12) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := _box(bg, 11, border, 1 if border.a > 0.0 else 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", fg)
	panel.add_child(label)
	return panel


func _outline_button(text: String, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"OutlineButton"
	button.custom_minimum_size = min_size
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	return button


func _ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)


# ---------------------------------------------------------------- building the screen

func _build_ui() -> void:
	# 1. Warehouse Background Image TextureRect
	var background_sprite := TextureRect.new()
	background_sprite.texture = load("res://assets/warehousebackground.jpg")
	background_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background_sprite)

	# 2. Dark Slate-Green Overlay ColorRect
	var green_overlay := ColorRect.new()
	green_overlay.color = Color(0.08, 0.16, 0.12, 0.65)
	green_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	green_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(green_overlay)

	# 3. Framed Outer Margins matching World Select exactly (120px sides)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var world_data: Dictionary = Levels.WORLDS[_world]

	# ----- header -----
	var header := PanelContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_stylebox_override("panel", _box(COL_PANEL, 12, COL_ORANGE, 2, 10))
	root.add_child(header)
	
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header.add_child(header_row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(34, 34)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(Color("0f241b"), 16, COL_ORANGE, 2))
	var badge_number := Label.new()
	badge_number.text = str(_world + 1)
	badge_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_number.add_theme_font_size_override("font_size", 18)
	badge_number.add_theme_color_override("font_color", COL_ORANGE)
	badge.add_child(badge_number)
	header_row.add_child(badge)

	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	header_row.add_child(title_box)
	var kicker := Label.new()
	kicker.text = "ADMIN WALKTHROUGH · WORLD %d" % (_world + 1) if GameState.walkthrough_mode else "WORLD %d" % (_world + 1)
	kicker.add_theme_font_size_override("font_size", 11)
	kicker.add_theme_color_override("font_color", COL_MUTED)
	title_box.add_child(kicker)
	var title := Label.new()
	title.text = String(world_data["name"])
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COL_ORANGE)
	title_box.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	var previous_button := _outline_button("‹", Vector2(34, 32))
	previous_button.disabled = _world <= 0
	previous_button.pressed.connect(_change_world.bind(-1))
	header_row.add_child(previous_button)

	var next_button := _outline_button("›", Vector2(34, 32))
	next_button.disabled = _world >= GameState.world_count() - 1
	next_button.pressed.connect(_change_world.bind(1))
	header_row.add_child(next_button)

	var worlds_button := _outline_button("All worlds", Vector2(90, 32))
	worlds_button.pressed.connect(_open_worlds)
	header_row.add_child(worlds_button)

	var back_button := _outline_button("Back", Vector2(74, 32))
	back_button.pressed.connect(_go_back)
	header_row.add_child(back_button)

	# ----- world info row -----
	var info_row := HBoxContainer.new()
	info_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_theme_constant_override("separation", 8)
	root.add_child(info_row)

	var difficulty := String(world_data["difficulty"])
	var diff_colors := _difficulty_colors(_world)
	info_row.add_child(_pill(difficulty, diff_colors["bg"], Color.TRANSPARENT, diff_colors["fg"], 12))
	info_row.add_child(_pill(String(world_data["challenge"]), Color.TRANSPARENT, COL_ORANGE, Color("f5a04e"), 12))

	var theme_label := Label.new()
	theme_label.text = String(world_data["theme"])
	theme_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	theme_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	theme_label.add_theme_font_size_override("font_size", 13)
	theme_label.add_theme_color_override("font_color", COL_MUTED)
	info_row.add_child(theme_label)

	# ----- star gate card -----
	var checkpoint := GameState.next_checkpoint()

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _box(COL_PANEL, 12, COL_ORANGE, 2, 12))
	root.add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 14)
	card.add_child(card_row)

	var gate_icon := GateIcon.new()
	gate_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card_row.add_child(gate_icon)

	var card_box := VBoxContainer.new()
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_box.add_theme_constant_override("separation", 4)
	card_row.add_child(card_box)

	var top_row := HBoxContainer.new()
	card_box.add_child(top_row)
	var gate_label := Label.new()
	gate_label.text = "ALL LEVELS CLEARED" if checkpoint["complete"] else "WORLD %d GATE · 3 STARS ON EVERY LEVEL" % (int(checkpoint["world"]) + 1)
	gate_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gate_label.add_theme_font_size_override("font_size", 12)
	gate_label.add_theme_color_override("font_color", COL_GOLD)
	top_row.add_child(gate_label)
	var count_label := Label.new()
	count_label.text = "%d / %d" % [checkpoint["have"], checkpoint["required"]]
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.add_theme_color_override("font_color", COL_GOLD)
	top_row.add_child(count_label)

	var need_label := Label.new()
	need_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	need_label.add_theme_font_size_override("font_size", 14)
	need_label.add_theme_color_override("font_color", COL_CREAM)
	var needed: int = checkpoint["needed"]
	if checkpoint["complete"]:
		need_label.text = "Gridlock complete! All %d levels cleared with %d stars." % [GameState.level_count(), GameState.total_stars()]
	elif needed > 0:
		var goal_text := "finish Gridlock" if checkpoint["is_final"] else "unlock World %d" % (int(checkpoint["world"]) + 2)
		need_label.text = "You need %d more star%s to %s. Replay levels with fewer than 3 stars to earn them." % [
			needed, "" if needed == 1 else "s", goal_text
		]
	else:
		need_label.text = "Every level has 3 stars. Clear Level %d to open the next world." % checkpoint["milestone_level"]
	card_box.add_child(need_label)

	var stars_bar := ProgressBar.new()
	stars_bar.theme_type_variation = &"GoldBar"
	stars_bar.custom_minimum_size = Vector2(0, 10)
	stars_bar.show_percentage = false
	stars_bar.max_value = maxi(int(checkpoint["required"]), 1)
	stars_bar.value = mini(int(checkpoint["have"]), int(checkpoint["required"]))
	card_box.add_child(stars_bar)

	# ----- message line + overall numbers -----
	var message_row := HBoxContainer.new()
	message_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(message_row)

	_message = Label.new()
	_message.text = "Choose any level to inspect its board and challenge. Use the floor controls to review multi-floor levels." if GameState.walkthrough_mode else "Pick a level to play. Locked levels show what is missing."
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.add_theme_font_size_override("font_size", 14)
	_message.add_theme_color_override("font_color", COL_MUTED)
	message_row.add_child(_message)

	var overall := Label.new()
	overall.text = "%d / %d cleared · %d / %d stars" % [
		GameState.cleared_count(), GameState.level_count(), GameState.total_stars(), GameState.max_stars()
	]
	overall.add_theme_font_size_override("font_size", 14)
	overall.add_theme_color_override("font_color", COL_MUTED)
	message_row.add_child(overall)

	# ----- level tiles container with center wrapper -----
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	var center_wrapper := VBoxContainer.new()
	center_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center_wrapper)

	var blocks := VBoxContainer.new()
	blocks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	blocks.custom_minimum_size = Vector2(720, 0)
	blocks.add_theme_constant_override("separation", 14)
	center_wrapper.add_child(blocks)

	var first := Levels.world_first(_world)
	var last := Levels.world_last(_world)
	if not GameState.walkthrough_mode and not GameState.is_world_unlocked(_world):
		var locked := Label.new()
		locked.text = "This world is locked. %s" % GameState.lock_reason(first)
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		locked.add_theme_color_override("font_color", Color("ff8a7a"))
		blocks.add_child(locked)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	blocks.add_child(grid)
	_grids.append(grid)

	for index in range(first, last + 1):
		grid.add_child(_make_level_tile(index))


func _change_world(step: int) -> void:
	GameState.selected_world = clampi(_world + step, 0, GameState.world_count() - 1)
	get_tree().reload_current_scene()


func _open_worlds() -> void:
	GameState.level_select_return = GameState.level_select_return if GameState.level_select_return != WORLD_SELECT_SCENE else "res://scenes/home.tscn"
	get_tree().change_scene_to_file(WORLD_SELECT_SCENE)


func _make_level_tile(index: int) -> Control:
	var walkthrough: bool = GameState.walkthrough_mode
	var unlocked: bool = walkthrough or GameState.is_level_unlocked(index)
	var is_gate: bool = GameState.is_milestone(index)
	var current_index: int = GameState.walkthrough_level if walkthrough else GameState.current_level
	var is_current: bool = unlocked and index == current_index
	var stars: int = GameState.get_best_stars(index) if unlocked else 0

	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(126, 120)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border := COL_ORANGE if unlocked else COL_LOCKED_BORDER
	if is_gate:
		border = COL_GOLD if unlocked else Color("6b5a2a")
	var fill := COL_ORANGE if is_current else (COL_PANEL if unlocked else Color("0f1f17"))
	tile.add_theme_stylebox_override("panel", _box(fill, 12, border, 2, 8))
	_level_buttons[index] = tile

	if unlocked:
		tile.tooltip_text = String(Levels.DATA[index]["name"])
	else:
		tile.tooltip_text = GameState.lock_reason(index)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	tile.add_child(box)

	var number := Label.new()
	number.text = str(index + 1)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 28)
	var number_color := COL_CREAM
	if is_current:
		number_color = COL_DARK
	elif not unlocked:
		number_color = COL_LOCKED_TEXT
	elif is_gate:
		number_color = COL_GOLD
	number.add_theme_color_override("font_color", number_color)
	box.add_child(number)

	var middle := HBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 2)
	box.add_child(middle)
	if unlocked:
		for i in 3:
			var star := StarIcon.new()
			star.filled = i < stars
			if is_current:
				star.fill_col = COL_DARK
				star.line_col = COL_DARK
			middle.add_child(star)
	else:
		middle.add_child(LockIcon.new())

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(status_row)
	if is_current:
		status_row.add_child(_pill("REVIEW" if walkthrough else "PLAY", COL_DARK, Color.TRANSPARENT, COL_CREAM, 11))
	else:
		var status := Label.new()
		status.add_theme_font_size_override("font_size", 12)
		if is_gate:
			status.text = "STAR GATE"
			status.add_theme_color_override("font_color", COL_GOLD if unlocked else Color("8a7a40"))
		elif walkthrough:
			status.text = "Review"
			status.add_theme_color_override("font_color", COL_MUTED)
		elif unlocked and stars > 0:
			status.text = "Cleared"
			status.add_theme_color_override("font_color", COL_GREEN)
		elif unlocked:
			status.text = "Ready"
			status.add_theme_color_override("font_color", COL_MUTED)
		else:
			status.text = "Locked"
			status.add_theme_color_override("font_color", COL_LOCKED_TEXT)
		status_row.add_child(status)

	if Levels.floor_count(index) > 1:
		var floors := Label.new()
		floors.text = "%d floors" % Levels.floor_count(index)
		floors.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		floors.add_theme_font_size_override("font_size", 11)
		floors.add_theme_color_override("font_color", COL_DARK if is_current else COL_MUTED)
		box.add_child(floors)

	_ignore_mouse(tile)
	tile.gui_input.connect(_on_tile_input.bind(tile, index))
	
	if unlocked:
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tile.pivot_offset = tile.custom_minimum_size / 2
		tile.mouse_entered.connect(func() -> void:
			var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(tile, "scale", Vector2(1.04, 1.04), 0.15)
			t.tween_property(tile, "modulate", Color(1.08, 1.08, 1.08), 0.15)
		)
		tile.mouse_exited.connect(func() -> void:
			var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(tile, "scale", Vector2(1.0, 1.0), 0.15)
			t.tween_property(tile, "modulate", Color.WHITE, 0.15)
		)
	return tile


func _on_tile_input(event: InputEvent, tile: Control, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not GameState.walkthrough_mode and GameState.lock_reason(index) != "":
			var reason := GameState.lock_reason(index)
			_message.text = "Level %d is locked. %s" % [index + 1, reason]
			return
		
		# Smooth professional click bounce effect matching world select
		tile.pivot_offset = tile.size / 2
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(tile, "scale", Vector2(0.94, 0.94), 0.08)
		tween.tween_property(tile, "scale", Vector2(1.0, 1.0), 0.12)
		tween.finished.connect(func() -> void: _on_level_pressed(index))


func _on_level_pressed(index: int) -> void:
	if GameState.walkthrough_mode:
		GameState.walkthrough_level = index
		SceneTransition.go_to_scene(GAME_SCENE)
		return

	var reason := GameState.lock_reason(index)
	if reason != "":
		_message.text = "Level %d is locked. %s" % [index + 1, reason]
		return

	GameState.set_current_level(index)
	SceneTransition.go_to_scene(GAME_SCENE)


func _apply_columns() -> void:
	var width := get_viewport_rect().size.x
	var columns := 5
	if width < 560.0:
		columns = 3
	for grid in _grids:
		grid.columns = columns


# ---------------------------------------------------------------- small drawn icons

class StarIcon extends Control:
	var filled := false
	var fill_col := Color("f2c14e")
	var line_col := Color("5f7468")

	func _init() -> void:
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var points := PackedVector2Array()
		var center := size / 2.0
		for i in 10:
			var angle := -PI / 2.0 + i * PI / 5.0
			var radius := 10.0 if i % 2 == 0 else 4.2
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		if filled:
			draw_colored_polygon(points, fill_col)
		else:
			points.append(points[0])
			draw_polyline(points, line_col, 1.6)


class LockIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(26, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var col := Color("8fa398")
		draw_arc(Vector2(13, 12), 6.5, PI, TAU, 16, col, 3.0)
		draw_line(Vector2(6.5, 12), Vector2(6.5, 15), col, 3.0)
		draw_line(Vector2(19.5, 12), Vector2(19.5, 15), col, 3.0)
		draw_rect(Rect2(3, 15, 20, 13), col)


class GateIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(46, 46)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size / 2.0
		var gold := Color("f2c14e")
		draw_circle(center, 21.0, Color("0f241b"))
		draw_arc(center, 21.0, 0.0, TAU, 40, gold, 2.0)
		var points := PackedVector2Array()
		for i in 10:
			var angle := -PI / 2.0 + i * PI / 5.0
			var radius := 12.0 if i % 2 == 0 else 5.0
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, gold)
