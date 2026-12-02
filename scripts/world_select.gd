extends Control
## World select: single-column vertical list with progress, stars and lock status. Built in code.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Levels = preload("res://levels/levels.gd")
const WorldVisuals = preload("res://scripts/world_visuals.gd")
const LEVEL_SELECT_SCENE := "res://scenes/level_select.tscn"

const COL_ORANGE := Color("e88028")
const COL_PANEL := Color(0.08, 0.17, 0.11, 0.95)
const COL_CREAM := Color("f3ead0")
const COL_MUTED := Color("a9c2b4")
const COL_LOCKED_BORDER := Color("3d5248")
const COL_LOCKED_TEXT := Color("8fa398")

var _message: Label
var _grid: GridContainer
var _scroll: ScrollContainer


func _ready() -> void:
	theme = UiTheme.build()
	_build_ui()
	get_viewport().size_changed.connect(_apply_columns)
	_apply_columns()

	await get_tree().process_frame
	var current_world := clampi(GameState.selected_world, 0, GameState.world_count() - 1)
	if _grid.get_child_count() > current_world:
		_scroll.ensure_control_visible(_grid.get_child(current_world))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(GameState.world_select_return)


# ---------- helpers ----------

func _box(bg: Color, radius: int, border: Color = Color.TRANSPARENT, border_w: int = 0, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.set_content_margin_all(margin)
	return sb


## Difficulty badge color graduated across all 10 worlds (green -> yellow ->
## orange -> red) instead of matching keywords in the label text, so the
## color always tracks a world's actual position in the difficulty ladder
## (an "Expert" world, for instance, no longer falls through to Easy-green).
func _difficulty_colors(world: int) -> Dictionary:
	var stops := [
		{"bg": Color("1d4a30"), "fg": Color("8fd08a")},  # Easy - green
		{"bg": Color("4a3a14"), "fg": Color("f2c14e")},  # Medium - yellow
		{"bg": Color("4a2a14"), "fg": Color("ffa65a")},  # Hard - orange
		{"bg": Color("4a1818"), "fg": Color("ff6a5a")},  # Expert - red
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


func _dot(filled: bool) -> Control:
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(10, 10)
	var sb := _box(COL_ORANGE if filled else Color("0f241b"), 5, Color.TRANSPARENT if filled else Color("2f6b50"), 0 if filled else 1)
	dot.add_theme_stylebox_override("panel", sb)
	return dot


func _ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)


# ---------- screen ----------

func _build_ui() -> void:
	# 1. Warehouse Background Image TextureRect
	var background_sprite := TextureRect.new()
	background_sprite.texture = load("res://assets/warehousebackground.jpg")
	background_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background_sprite)

	# 2. Dark Slate-Green Overlay ColorRect (tint matching main menu)
	var green_overlay := ColorRect.new()
	green_overlay.color = Color(0.08, 0.16, 0.12, 0.65)
	green_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	green_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(green_overlay)

	# 3. Framed Outer Margins (leaves generous borders showing the warehouse background)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _box(COL_PANEL, 12, COL_ORANGE, 2, 10))
	root.add_child(header)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header.add_child(header_row)

	var title := Label.new()
	title.text = "ADMIN WALKTHROUGH — SELECT WORLD" if GameState.walkthrough_mode else "SELECT WORLD"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COL_ORANGE)
	header_row.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(spacer)

	header_row.add_child(_pill("%d / %d stars" % [GameState.total_stars(), GameState.max_stars()],
		Color("0f241b"), Color("2f6b50"), COL_CREAM, 13))
	header_row.add_child(_pill("%d / %d cleared" % [GameState.cleared_count(), GameState.level_count()],
		Color("0f241b"), Color("2f6b50"), COL_CREAM, 13))

	var back_button := Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(74, 32)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_go_back)
	header_row.add_child(back_button)

	_message = Label.new()
	_message.text = "Choose a world. Earn 3 stars on every level of a world to unlock the next one."
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", 14)
	_message.add_theme_color_override("font_color", COL_MUTED)
	root.add_child(_message)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	# Center container wrapper so single-column cards align neatly in the middle
	var center_wrapper := VBoxContainer.new()
	center_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center_wrapper)

	_grid = GridContainer.new()
	_grid.columns = 1
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.custom_minimum_size = Vector2(720, 0)
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 16)
	center_wrapper.add_child(_grid)

	for world in GameState.world_count():
		_grid.add_child(_make_card(world))


func _make_card(world: int) -> Control:
	var data: Dictionary = Levels.WORLDS[world]
	var accent: Color = data["accent"]
	var unlocked := GameState.walkthrough_mode or GameState.is_world_unlocked(world)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = String(data["theme"])
	card.add_theme_stylebox_override("panel",
		_box(COL_PANEL, 12, COL_ORANGE if unlocked else COL_LOCKED_BORDER, 2, 0))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)

	# ----- banner: number badge, lock, world tiles -----
	var banner := PanelContainer.new()
	var banner_style := _box(accent.darkened(0.5), 0, Color.TRANSPARENT, 0, 10)
	banner_style.corner_radius_top_left = 11
	banner_style.corner_radius_top_right = 11
	banner.add_theme_stylebox_override("panel", banner_style)
	if not unlocked:
		banner.modulate = Color(0.6, 0.6, 0.62)
	column.add_child(banner)

	var banner_row := HBoxContainer.new()
	banner_row.add_theme_constant_override("separation", 8)
	banner.add_child(banner_row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(34, 34)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _box(COL_PANEL, 16, COL_ORANGE if unlocked else COL_LOCKED_BORDER, 2))
	var number := Label.new()
	number.text = str(world + 1)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 18)
	number.add_theme_color_override("font_color", COL_ORANGE if unlocked else COL_LOCKED_TEXT)
	badge.add_child(number)
	banner_row.add_child(badge)

	if not unlocked:
		var lock := LockIcon.new()
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		banner_row.add_child(lock)

	var banner_spacer := Control.new()
	banner_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_row.add_child(banner_spacer)
	banner_row.add_child(_tile_strip(world))

	# ----- body -----
	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 14)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 10)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	column.add_child(body_margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body_margin.add_child(body)

	var name_row := HBoxContainer.new()
	body.add_child(name_row)
	var name_label := Label.new()
	name_label.text = String(data["name"])
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", COL_CREAM if unlocked else COL_LOCKED_TEXT)
	name_row.add_child(name_label)
	if unlocked:
		name_row.add_child(_pill("Review" if GameState.walkthrough_mode else "Play", COL_ORANGE, Color.TRANSPARENT, Color("173226"), 11))
	else:
		name_row.add_child(_pill("Locked", Color.TRANSPARENT, Color("6b746f"), COL_LOCKED_TEXT, 11))

	var range_label := Label.new()
	range_label.text = "Levels %d-%d" % [data["first"], data["last"]]
	range_label.add_theme_font_size_override("font_size", 12)
	range_label.add_theme_color_override("font_color", COL_MUTED if unlocked else Color("6f8579"))
	body.add_child(range_label)

	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	body.add_child(chips)

	var difficulty := String(data["difficulty"])
	var diff_colors := _difficulty_colors(world)
	var diff_bg: Color = diff_colors["bg"]
	var diff_fg: Color = diff_colors["fg"]
	if not unlocked:
		diff_bg = Color("2a3a2f")
		diff_fg = COL_LOCKED_TEXT
	chips.add_child(_pill(difficulty, diff_bg, Color.TRANSPARENT, diff_fg, 11))
	chips.add_child(_pill(String(data["challenge"]), Color.TRANSPARENT,
		COL_ORANGE if unlocked else Color("4f5f57"), Color("f5a04e") if unlocked else COL_LOCKED_TEXT, 11))

	if unlocked:
		var total := GameState.world_level_count(world)
		var cleared := GameState.world_cleared(world)
		var progress_row := HBoxContainer.new()
		progress_row.add_theme_constant_override("separation", 5)
		body.add_child(progress_row)
		for i in total:
			var dot := _dot(i < cleared)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			progress_row.add_child(dot)
		var progress_spacer := Control.new()
		progress_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress_row.add_child(progress_spacer)
		var stars := Label.new()
		stars.text = "%d / %d stars" % [GameState.world_stars(world), GameState.world_max_stars(world)]
		stars.add_theme_font_size_override("font_size", 13)
		stars.add_theme_color_override("font_color", Color("f2c14e"))
		progress_row.add_child(stars)

		var caption := Label.new()
		caption.text = "%d of %d levels cleared" % [cleared, total]
		caption.add_theme_font_size_override("font_size", 11)
		caption.add_theme_color_override("font_color", COL_MUTED)
		body.add_child(caption)
	else:
		var reason := Label.new()
		reason.text = GameState.lock_reason(Levels.world_first(world))
		if reason.text == "":
			reason.text = "Locked"
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reason.add_theme_font_size_override("font_size", 12)
		reason.add_theme_color_override("font_color", COL_LOCKED_TEXT)
		body.add_child(reason)

	_ignore_mouse(column)
	card.gui_input.connect(_on_card_input.bind(card, world))
	
	if unlocked:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		
		# Smooth Hover Expansion & Brightness Effect
		card.pivot_offset = Vector2(360, 0) # Centers scale scaling origin nicely
		card.mouse_entered.connect(func() -> void:
			var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(card, "scale", Vector2(1.025, 1.025), 0.15)
			t.tween_property(card, "modulate", Color(1.08, 1.08, 1.08), 0.15)
		)
		card.mouse_exited.connect(func() -> void:
			var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(card, "scale", Vector2(1.0, 1.0), 0.15)
			t.tween_property(card, "modulate", Color.WHITE, 0.15)
		)
	return card


func _tile_strip(world: int) -> Control:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for tile_name in ["floor", "wall", "crate", "target"]:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(30, 30)
		var base := TextureRect.new()
		base.texture = WorldVisuals.tile_texture(world, "floor")
		base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		base.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(base)
		if tile_name != "floor":
			var overlay := TextureRect.new()
			overlay.texture = WorldVisuals.tile_texture(world, tile_name)
			overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
			holder.add_child(overlay)
		strip.add_child(holder)
	var bg_strip := TextureRect.new()
	bg_strip.texture = WorldVisuals.tile_texture(world, "bg")
	bg_strip.custom_minimum_size = Vector2(30, 30)
	bg_strip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	strip.add_child(bg_strip)
	return strip


func _on_card_input(event: InputEvent, card: Control, world: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not GameState.walkthrough_mode and not GameState.is_world_unlocked(world):
			var first := Levels.world_first(world)
			_message.text = "World %d is locked. %s" % [world + 1, GameState.lock_reason(first)]
			return
		
		# Professional Click Scale Tween Effect
		card.pivot_offset = card.size / 2
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(card, "scale", Vector2(0.96, 0.96), 0.08)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.12)
		tween.finished.connect(func() -> void: _on_world_pressed(world))


func _on_world_pressed(world: int) -> void:
	GameState.selected_world = world
	GameState.level_select_return = "res://scenes/world_select.tscn"
	get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)


func _apply_columns() -> void:
	_grid.columns = 1


## Small padlock drawn in code, shown on locked world banners.
class LockIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(24, 28)

	func _draw() -> void:
		var col := Color("9fb0a6")
		draw_arc(Vector2(12, 11), 5.5, PI, TAU, 16, col, 2.5)
		draw_line(Vector2(6.5, 11), Vector2(6.5, 14), col, 2.5)
		draw_line(Vector2(17.5, 11), Vector2(17.5, 14), col, 2.5)
		draw_rect(Rect2(3.5, 14, 17, 12), col)
