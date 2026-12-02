extends Node
## Builds the redesigned How to Play popup on top of the existing Instructions nodes.

const DIR := "res://assets/ui images/"
const PLANK := DIR + "howto_title_plank.png"
const CARD_SIZE := Vector2(640, 470)
const PLANK_SIZE := Vector2(280, 68)
const BACK_SIZE := Vector2(200, 50)
const TILES := [
	{"icon": DIR + "icon_goal.png", "title": "GOAL",
		"body": "Push every crate onto an orange target."},
	{"icon": DIR + "icon_controls.png", "title": "CONTROLS",
		"body": "Arrows or WASD to move.\nZ undoes (free), R restarts.\nPush one crate. No pulling."},
	{"icon": DIR + "icon_hint.png", "title": "HINTS",
		"body": "Press Hint during a level for a move suggestion. Each hint costs 2 coins."},
	{"icon": DIR + "icon_coin.png", "title": "COINS",
		"body": "New games start with 10 coins. First-time level clears earn 5. Spend them on hints or in the Shop."},
]


var _overlay: Control
var _card: Control
var _plank: Control
var _back: Button


func setup(home: Control) -> void:
	_overlay = home.get_node("%InstructionsOverlay")
	_card = home.get_node("%InstructionsCard")
	_back = home.get_node("%CloseInstructionsButton")

	if _overlay is ColorRect:
		(_overlay as ColorRect).color = Color(0, 0, 0, 0.6)

	_back.reparent(_overlay)
	for child in _card.get_children():
		child.visible = false

	_style_card()
	_build_tiles()
	_build_plank()
	_style_back()

	home.get_viewport().size_changed.connect(_refit)
	_overlay.visibility_changed.connect(_refit)
	_refit()
	_refit.call_deferred()


func _style_card() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.17, 0.11, 0.95)
	sb.set_border_width_all(2)
	sb.border_color = Color("e88028")
	sb.set_corner_radius_all(14)

	if _card is ColorRect:
		(_card as ColorRect).color = Color(0, 0, 0, 0)

	var frame := Panel.new()
	frame.name = "HowToFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", sb)
	_card.add_child(frame)
	_card.move_child(frame, 0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_tiles() -> void:
	var margin := MarginContainer.new()
	margin.name = "HowToContent"
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 66)
	margin.add_theme_constant_override("margin_bottom", 48)
	_card.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(grid)

	for tile in TILES:
		grid.add_child(_make_tile(tile["icon"], tile["title"], tile["body"]))


func _make_tile(icon_path: String, heading: String, body: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.11, 0.07, 0.9)
	sb.set_border_width_all(1)
	sb.border_color = Color("2f6b50")
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)

	var icon := TextureRect.new()
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(icon)

	var title := Label.new()
	title.text = heading
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("e8832a"))
	head.add_child(title)

	var text := Label.new()
	text.text = body
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 200
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 15)
	text.add_theme_color_override("font_color", Color("f1e9d2"))
	box.add_child(text)
	return panel


func _build_plank() -> void:
	var plank := TextureRect.new()
	if ResourceLoader.exists(PLANK):
		plank.texture = load(PLANK)
	plank.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plank.stretch_mode = TextureRect.STRETCH_SCALE
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(plank)
	_plank = plank

	var label := Label.new()
	label.text = "HOW TO PLAY"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color("fff3dc"))
	label.add_theme_color_override("font_outline_color", Color("3a2210"))
	label.add_theme_constant_override("outline_size", 8)
	plank.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _style_back() -> void:
	_back.text = "BACK TO MENU"
	_back.add_theme_font_size_override("font_size", 20)
	_back.set_anchors_preset(Control.PRESET_TOP_LEFT)


func _refit() -> void:
	if _card == null:
		return
	var vs := _card.get_viewport_rect().size
	var size := Vector2(minf(CARD_SIZE.x, vs.x - 48.0), minf(CARD_SIZE.y, vs.y - 140.0))
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_left = -size.x / 2.0
	_card.offset_right = size.x / 2.0
	_card.offset_top = -size.y / 2.0
	_card.offset_bottom = size.y / 2.0

	var rect := _card.get_global_rect()
	_plank.size = PLANK_SIZE
	_plank.global_position = Vector2(rect.position.x + rect.size.x / 2.0 - PLANK_SIZE.x / 2.0, rect.position.y - PLANK_SIZE.y * 0.5)
	_back.size = BACK_SIZE
	_back.global_position = Vector2(rect.position.x + rect.size.x / 2.0 - BACK_SIZE.x / 2.0, rect.end.y - BACK_SIZE.y * 0.5)
