extends Control
## Gridlock game controller. Rules live in puzzle.gd, level data in levels.gd,
## world looks in world_visuals.gd and the introductions in intro_panel.gd.

const Levels = preload("res://levels/levels.gd")
const Puzzle = preload("res://scripts/puzzle.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
const WorldVisuals = preload("res://scripts/world_visuals.gd")
const IntroPanel = preload("res://scripts/intro_panel.gd")
const CRATE_SCENE: PackedScene = preload("res://scenes/crate.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

const HOME_SCENE := "res://scenes/home.tscn"
const GAME_SCENE := "res://scenes/game.tscn"
const LEVEL_SELECT_SCENE := "res://scenes/level_select.tscn"

const TILE_SIZE := 64
const MOVE_TIME := 0.09
const NONE := Vector2i(-1, -1)

const COL_GOAL_OK := Color("f3ead0")
const COL_GOAL_MISSED := Color("ff7a6b")
const COL_VALUE := Color("f3ead0")
const COL_CAPTION := Color("8fae9d")
const COL_GREEN := Color("8fd08a")
const SIDE_WIDTH := 264.0
const SettingsPopup = preload("res://scripts/settings_popup.gd")
const WORLD_SELECT_SCENE := "res://scenes/world_select.tscn"

const DARK_SHADER := "
shader_type canvas_item;
uniform vec2 light_pos = vec2(0.0);
uniform vec2 rect_size = vec2(512.0, 512.0);
uniform float radius = 192.0;
uniform float softness = 96.0;
uniform float darkness = 0.97;
void fragment() {
	vec2 px = UV * rect_size;
	float d = distance(px, light_pos);
	float a = smoothstep(radius, radius + softness, d) * darkness;
	COLOR = vec4(0.02, 0.0, 0.07, a);
}
"

## How wide the soft edge of the lamp is (fraction of its radius) and how visible
## crates are when they are outside the light.
const DARK_SOFTNESS := 0.35
const DARK_GHOST_ALPHA := 0.12

const COUNT_WORDS := {
	"crumble": "cracked tiles", "doors": "one-way doors", "colors": "colored crates",
	"lava": "lava tiles", "portal": "portal tiles", "invert": "inverted tiles"
}

## Show the on-screen arrows even when no touchscreen is detected.
@export var always_show_touch_controls := false

var level_index := 0
var floor_index := 0
var floor_total := 1
var world := 0
var puzzle = Puzzle.new()
var tile_ids := {}
var active := 0

var push_count := 0
var base_moves := 0
var base_time := 0.0
var elapsed := 0.0
var timer_running := false
var level_complete := false
var failed := false
var move_log := ""
var history: Array[Dictionary] = []

var crate_nodes: Array[Node2D] = []
var player_nodes: Array[Node2D] = []
var enemy_node: Node2D
var mech_layer: TileMapLayer
var dark_rect: ColorRect
var dark_material: ShaderMaterial
var selector: Line2D
var fx_node: CPUParticles2D
var dark_radius := 0.0
var _light_pos := Vector2.ZERO
var grid_size := Vector2i.ZERO

var _tweens := {}
var _applied_world := -1
var _transitioning := false
var _was_inverted := false
var _out_of_lives := false
var _pack_buttons: Array[Button] = []

var _hint_button: Button
var _levels_button: Button
var _switch_button: Button
var _grab_button: Button
var _grab_mode := false
var _restart_level_button: Button
var _walkthrough_prev_floor: Button
var _walkthrough_next_floor: Button
var _walkthrough_play_button: Button
var _walkthrough_info: Label
var _toast_label: Label
var _invert_label: Label
var _grab_label: Label
var _world_label: Label
var _floor_label: Label
var _goal_label: Label
var _best_label: Label
var _stars_label: Label
var _stars_bar: ProgressBar
var _need_label: Label
var _cleared_label: Label
var _cleared_bar: ProgressBar
var _fail_panel: PanelContainer
var _fail_label: Label
var _pause_overlay: Control
var _menu_button: Button
var _star_details_box: VBoxContainer
var _star_toggle_button: Button
var _intro: Control
var _header_panel: PanelContainer
var _header_style: StyleBoxFlat
var _title_label: Label
var _subtitle_label: Label
var _left_panel: PanelContainer
var _right_panel: PanelContainer
var _level_name_label: Label
var _goals_section: VBoxContainer
var _progress_box: VBoxContainer
var _coins_label: Label
var _moves_value: Label
var _time_value: Label
var _pushes_value: Label
var _crates_value: Label
var _limit_cell: VBoxContainer
var _limit_value: Label
var _secured_bar: ProgressBar
var _actions_box: VBoxContainer
var _settings_popup: Control
var _result_bar: PanelContainer
var _result_label: Label
var _result_next_button: Button
var _result_replay_button: Button
var _world_select_button: Button
var _pending_world_done := false

var _sound_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _sounds := {}
var _last_shown_second := -1

@onready var game_area: Control = %GameArea
@onready var board: Node2D = %Board
@onready var terrain: TileMapLayer = %Terrain
@onready var targets_layer: TileMapLayer = %Targets
@onready var crates_root: Node2D = %Crates
@onready var player: Node2D = %Player
@onready var touch_controls: Control = %TouchControls
@onready var completion_panel: Control = $CompletionPanel
@onready var complete_title: Label = $CompletionPanel/VBox/CompleteTitle
@onready var complete_subtitle: Label = $CompletionPanel/VBox/CompleteSubtitle
@onready var completion_world: Label = $CompletionPanel/VBox/CompletionWorld
@onready var completion_stars: HBoxContainer = $CompletionPanel/VBox/CompletionStars
@onready var next_level_button: Button = $CompletionPanel/VBox/NextLevelButton
@onready var replay_button: Button = $CompletionPanel/VBox/ReplayButton
@onready var shop_overlay: Control = $ShopOverlay
@onready var shop_panel: Control = $ShopOverlay/ShopPanel
@onready var shop_dim: Control = $ShopOverlay/ShopDim
@onready var shop_title: Label = $ShopOverlay/ShopPanel/VBox/ShopTitle
@onready var shop_info: Label = $ShopOverlay/ShopPanel/VBox/ShopInfo
@onready var buy_life_button: Button = $ShopOverlay/ShopPanel/VBox/BuyLifeButton
@onready var shop_hint: Label = $ShopOverlay/ShopPanel/VBox/ShopHint
@onready var close_shop_button: Button = $ShopOverlay/ShopPanel/VBox/CloseShopButton
@onready var pack_list: VBoxContainer = $ShopOverlay/ShopPanel/VBox/PackList
@onready var shop_message: Label = $ShopOverlay/ShopPanel/VBox/ShopMessage


func _ready() -> void:
	_setup_inputs()
	theme = UiTheme.build()
	shop_panel.offset_left = -260.0
	shop_panel.offset_top = -280.0
	shop_panel.offset_right = 260.0
	shop_panel.offset_bottom = 280.0
	completion_panel.offset_left = -280.0
	completion_panel.offset_top = -230.0
	completion_panel.offset_right = 280.0
	completion_panel.offset_bottom = 230.0
	completion_panel.pivot_offset = Vector2(280.0, 230.0)
	var completion_style := StyleBoxFlat.new()
	completion_style.bg_color = Color("0b1c12")
	completion_style.set_corner_radius_all(22)
	completion_style.set_border_width_all(4)
	completion_style.border_color = Color("ffb52e")
	completion_style.set_content_margin_all(22)
	completion_panel.add_theme_stylebox_override("panel", completion_style)
	shop_overlay.hide()
	completion_panel.hide()

	_create_board_layers()
	_build_pack_buttons()
	_create_extra_ui()
	_create_sounds(0)

	for button in find_children("*", "Button", true, false):
		(button as Button).focus_mode = Control.FOCUS_NONE

	%HomeButton.pressed.connect(go_home)
	%PrevButton.pressed.connect(func(): load_level(level_index - 1))
	%NextButton.pressed.connect(go_next)
	%UndoButton.pressed.connect(undo)
	%ResetButton.pressed.connect(request_restart)
	%ShopButton.pressed.connect(open_shop.bind(false))
	next_level_button.pressed.connect(next_level)
	replay_button.pressed.connect(restart_level)

	%UpButton.pressed.connect(try_move.bind(Vector2i.UP))
	%DownButton.pressed.connect(try_move.bind(Vector2i.DOWN))
	%LeftButton.pressed.connect(try_move.bind(Vector2i.LEFT))
	%RightButton.pressed.connect(try_move.bind(Vector2i.RIGHT))

	buy_life_button.hide()
	shop_hint.text = "Hints cost 2 coins each. Use the Hint button while playing."
	%LivesLabel.hide()
	buy_life_button.pressed.connect(_on_buy_life)
	close_shop_button.pressed.connect(_on_close_shop)

	GameState.changed.connect(update_interface)
	Payments.purchase_succeeded.connect(_on_purchase_succeeded)
	Payments.purchase_failed.connect(_on_purchase_failed)

	touch_controls.visible = always_show_touch_controls or DisplayServer.is_touchscreen_available()
	game_area.resized.connect(_fit_board)

	var initial_level := GameState.walkthrough_level if GameState.walkthrough_mode or GameState.admin_play_level else GameState.current_level
	load_level(initial_level, not GameState.walkthrough_mode)


func _process(delta: float) -> void:
	if timer_running and not level_complete and not failed and not shop_overlay.visible and not _intro.visible and not (_pause_overlay != null and _pause_overlay.visible):
		elapsed += delta
		if int(elapsed) != _last_shown_second:
			_last_shown_second = int(elapsed)
			_update_goal_labels()

	if dark_radius > 0.0 and not puzzle.players.is_empty():
		var target_pos := Vector2(puzzle.players[active]) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
		_light_pos = _light_pos.lerp(target_pos, minf(1.0, delta * 12.0))
		# The lamp flickers a little, so the edge of the light is never quite steady.
		var t := Time.get_ticks_msec() / 1000.0
		var flicker := 1.0 + 0.035 * sin(t * 9.0) + 0.02 * sin(t * 23.0 + 1.3)
		var radius_now := dark_radius * flicker
		dark_material.set_shader_parameter("light_pos", _light_pos)
		dark_material.set_shader_parameter("radius", radius_now)
		dark_material.set_shader_parameter("softness", radius_now * DARK_SOFTNESS)
		# Crates inside the light are clear, fade quickly past its edge and are only
		# a faint ghost far away. Targets and heroes always stay visible.
		for crate in crate_nodes:
			var center: Vector2 = crate.position + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
			var d := center.distance_to(_light_pos)
			var edge := radius_now + radius_now * DARK_SOFTNESS * 0.6
			var alpha := 1.0
			if d > edge:
				alpha = DARK_GHOST_ALPHA
			elif d > radius_now:
				alpha = lerpf(1.0, DARK_GHOST_ALPHA, (d - radius_now) / maxf(edge - radius_now, 1.0))
			crate.modulate.a = alpha


# ---------------------------------------------------------------- input

func _setup_inputs() -> void:
	_add_action("move_up", [KEY_UP, KEY_W])
	_add_action("move_down", [KEY_DOWN, KEY_S])
	_add_action("move_left", [KEY_LEFT, KEY_A])
	_add_action("move_right", [KEY_RIGHT, KEY_D])
	_add_action("undo", [KEY_Z])
	_add_action("reset_level", [KEY_R])
	_add_action("switch_character", [KEY_TAB, KEY_E])
	_add_action("toggle_grab", [KEY_G])
	_add_action("use_hint", [KEY_H])


func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action_name, event)


func _input(event: InputEvent) -> void:
	if _settings_popup != null and _settings_popup.visible:
		return
	if GameState.walkthrough_mode:
		if event.is_action_pressed("ui_cancel"):
			go_home()
			get_viewport().set_input_as_handled()
		return

	if _intro != null and _intro.visible:
		if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
			_intro.start()
			get_viewport().set_input_as_handled()
		return

	if shop_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			_on_close_shop()
			get_viewport().set_input_as_handled()
		return

	if _pause_overlay != null and _pause_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			_toggle_pause_menu()
			get_viewport().set_input_as_handled()
		return

	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed:
		var direction := _direction_for_key(key_event.keycode)
		# Keys with another job (Undo = Z, Restart = R, Switch = E/Tab) must never fall back to their
		# physical position: on AZERTY keyboards the "Z" key sits where QWERTY has "W" (= move up),
		# which used to turn Undo into a real move.
		var is_action_key: bool = key_event.keycode in [KEY_Z, KEY_R, KEY_E, KEY_G, KEY_H, KEY_TAB, KEY_ESCAPE, KEY_ENTER, KEY_SPACE]
		if direction == Vector2i.ZERO and not is_action_key:
			direction = _direction_for_key(key_event.physical_keycode)
		if direction != Vector2i.ZERO:
			if not level_complete:
				try_move(direction)
			get_viewport().set_input_as_handled()
			return

	var handled := true
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
	elif event.is_action_pressed("reset_level"):
		request_restart()
	elif event.is_action_pressed("undo", true) or (key_event != null and key_event.pressed and key_event.keycode == KEY_Z):
		undo()
	elif event.is_action_pressed("switch_character"):
		_switch_character()
	elif event.is_action_pressed("toggle_grab"):
		_toggle_grab()
	elif event.is_action_pressed("use_hint"):
		_use_hint()
	elif level_complete:
		if event.is_action_pressed("ui_accept"):
			next_level()
		else:
			handled = false
	elif event.is_action_pressed("move_up", true):
		try_move(Vector2i.UP)
	elif event.is_action_pressed("move_down", true):
		try_move(Vector2i.DOWN)
	elif event.is_action_pressed("move_left", true):
		try_move(Vector2i.LEFT)
	elif event.is_action_pressed("move_right", true):
		try_move(Vector2i.RIGHT)
	else:
		handled = false

	if handled:
		get_viewport().set_input_as_handled()


func _direction_for_key(key_code: int) -> Vector2i:
	match key_code:
		KEY_UP, KEY_W:
			return Vector2i.UP
		KEY_DOWN, KEY_S:
			return Vector2i.DOWN
		KEY_LEFT, KEY_A:
			return Vector2i.LEFT
		KEY_RIGHT, KEY_D:
			return Vector2i.RIGHT
		_:
			return Vector2i.ZERO


func _input_blocked() -> bool:
	return GameState.walkthrough_mode or level_complete or (_settings_popup != null and _settings_popup.visible) or failed or _transitioning or shop_overlay.visible or _intro.visible or (_pause_overlay != null and _pause_overlay.visible)


# ---------------------------------------------------------------- level and floor flow

func load_level(index: int, show_intro: bool = true) -> void:
	if _pause_overlay != null:
		_pause_overlay.hide()

	var highest_level := Levels.DATA.size() - 1
	if not GameState.walkthrough_mode and not GameState.admin_play_level:
		highest_level = mini(highest_level, GameState.unlocked)
	level_index = clampi(index, 0, highest_level)
	if GameState.walkthrough_mode:
		GameState.walkthrough_level = level_index
	elif not GameState.admin_play_level:
		GameState.set_current_level(level_index)
	GameState.selected_world = Levels.world_of(level_index)
	world = Levels.world_of(level_index)
	floor_total = Levels.floor_count(level_index)

	var start_floor := 0
	base_moves = 0
	base_time = 0.0
	var progress := GameState.get_floor_progress(level_index)
	if not GameState.walkthrough_mode and floor_total > 1 and not progress.is_empty():
		start_floor = clampi(int(progress["floor"]), 0, floor_total - 1)
		if start_floor > 0:
			base_moves = int(progress["moves"])
			base_time = float(progress["time"])

	_apply_world_theme()
	_load_floor(start_floor)

	# World introduction: only on the first level of a world, only the first time.
	var first_of_world := level_index == Levels.world_first(world)
	var show_world_intro := first_of_world and not GameState.world_intro_seen(world)
	var intro: Dictionary = Levels.DATA[level_index].get("intro", {})
	var show_challenge_popups: bool = Levels.WORLDS[world].get("show_challenge_popups", true)
	var show_new_grab_intro: bool = show_challenge_popups and intro.get("new_tags", []).has("grab") and not GameState.cleared.has(level_index)
	if show_intro and not GameState.walkthrough_mode and start_floor == 0 and (show_world_intro or show_new_grab_intro):
		if show_world_intro:
			GameState.mark_world_intro_seen(world)
		_intro.show_level(level_index, start_floor)
	else:
		_intro.hide()


## Restarts the whole level: back to floor 1 with fresh performance records.
func restart_level() -> void:
	if GameState.walkthrough_mode or shop_overlay.visible or _intro.visible:
		return
	GameState.clear_floor_progress(level_index)
	base_moves = 0
	base_time = 0.0
	_load_floor(0)
	if floor_total > 1:
		_show_toast("Level restarted from floor 1.")


## Restarts only the current floor (free). Floors you finished stay finished.
func request_restart() -> void:
	if GameState.walkthrough_mode or shop_overlay.visible or _intro.visible or _transitioning:
		return
	_load_floor(floor_index)


func _load_floor(floor_number: int) -> void:
	floor_index = floor_number
	var floor_data: Dictionary = Levels.DATA[level_index]["floors"][floor_index]
	var rows: Array = floor_data["map"]

	puzzle = Puzzle.new()
	puzzle.setup(rows, int(floor_data.get("limit", 0)))

	history.clear()
	_tweens.clear()
	move_log = ""
	push_count = 0
	elapsed = 0.0
	_last_shown_second = -1
	timer_running = false
	level_complete = false
	failed = false
	_transitioning = false
	_was_inverted = false
	active = 0
	_grab_mode = false
	if _grab_button != null:
		_grab_button.button_pressed = false
	if _grab_label != null:
		_grab_label.visible = false
	completion_panel.hide()
	_result_bar.hide()
	_fail_panel.hide()
	_invert_label.hide()

	grid_size = Vector2i(puzzle.width, puzzle.height)
	dark_radius = 0.0 if GameState.walkthrough_mode else float(floor_data.get("dark", 0.0)) * TILE_SIZE

	_build_terrain()
	_rebuild_crates()
	_rebuild_actors()
	_setup_darkness()
	_refresh_board(false)
	_fit_board()


func _finish_level() -> void:
	level_complete = true
	timer_running = false

	var total_moves: int = base_moves + int(puzzle.moves)
	var total_time := base_time + elapsed
	var stars := GameState.calculate_stars(level_index, total_moves, total_time)
	var was_perfect := GameState.is_world_perfect(world)
	var result := GameState.submit_result(level_index, total_moves, total_time, stars, not GameState.admin_play_level)
	GameState.clear_floor_progress(level_index)
	var world_end := level_index == Levels.world_last(world)

	_play_sound("win")

	await get_tree().create_timer(0.25).timeout
	if not level_complete:
		return

	# Any replay can earn the final missing star; don't require the last level again.
	if not was_perfect and GameState.is_world_perfect(world):
		_show_world_complete()
	else:
		_show_result_bar(stars, result, total_moves, total_time, world_end)


## Subtle, non-modal result strip under the board (no dimming, no dialog).
func _create_result_bar() -> void:
	_result_bar = PanelContainer.new()
	_result_bar.name = "ResultBar"
	_result_bar.theme_type_variation = &"SideCard"
	_result_bar.visible = false
	_result_bar.anchor_left = 0.5
	_result_bar.anchor_right = 0.5
	_result_bar.anchor_top = 1.0
	_result_bar.anchor_bottom = 1.0
	_result_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_result_bar.offset_left = -300.0
	_result_bar.offset_right = 300.0
	_result_bar.offset_top = -12.0
	_result_bar.offset_bottom = -12.0
	add_child(_result_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_result_bar.add_child(row)

	_result_label = Label.new()
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.custom_minimum_size = Vector2(300, 0)
	_result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_result_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_result_label.add_theme_font_size_override("font_size", 16)
	row.add_child(_result_label)

	_result_replay_button = Button.new()
	_result_replay_button.text = "Replay"
	_result_replay_button.focus_mode = Control.FOCUS_NONE
	_result_replay_button.theme_type_variation = &"OutlineButton"
	_result_replay_button.pressed.connect(restart_level)
	row.add_child(_result_replay_button)

	_result_next_button = Button.new()
	_result_next_button.text = "Next >"
	_result_next_button.focus_mode = Control.FOCUS_NONE
	_result_next_button.pressed.connect(next_level)
	row.add_child(_result_next_button)

	# The World Complete screen gets a World Select shortcut.
	_world_select_button = Button.new()
	_world_select_button.text = "World Select"
	_world_select_button.focus_mode = Control.FOCUS_NONE
	_world_select_button.theme_type_variation = &"OutlineButton"
	_world_select_button.pressed.connect(_open_world_select)
	$CompletionPanel/VBox.add_child(_world_select_button)


func _show_result_bar(stars: int, result: Dictionary, total_moves: int, total_time: float, world_end: bool) -> void:
	var is_last := level_index >= Levels.DATA.size() - 1
	var gate_blocked := world_end and not is_last and GameState.lock_reason(level_index + 1) != ""
	var locked := is_last or GameState.lock_reason(level_index + 1) != ""

	var text: String
	if gate_blocked:
		var needed := int(result["needed"])
		text = "Earn %d more star%s to unlock World %d. Replay a level and improve your best!" % [
			needed, "" if needed == 1 else "s", world + 2
		]
	else:
		text = "%s   %d moves, %s" % [_star_text(stars), total_moves, _format_time(total_time)]
		if int(result["stars_gained"]) > 0:
			text += "   (new best!)"
		elif stars < GameState.get_best_stars(level_index):
			text += "   (best: %s)" % _star_text(GameState.get_best_stars(level_index))
		if int(result["reward"]) > 0:
			text += "   +%d coins" % int(result["reward"])
		if stars < 3:
			var data: Dictionary = Levels.DATA[level_index]
			text += "\nFor 3 stars: %d moves in %s." % [int(data.get("moves", 0)), _format_time(float(data.get("time", 0)))]
	_result_label.text = text

	if is_last:
		_result_next_button.text = "Level Select"
	elif locked:
		_result_next_button.text = "Improve Stars"
	elif world_end:
		_result_next_button.text = "Next World >"
	else:
		_result_next_button.text = "Next >"

	if _toast_label != null:
		_toast_label.visible = false
	_result_bar.show()


## Shown once, when the last missing star of a world is earned.
func _show_world_complete() -> void:
	var world_data: Dictionary = Levels.WORLDS[world]
	var is_last_world := world >= Levels.WORLDS.size() - 1

	_pending_world_done = true
	complete_title.text = "GRIDLOCK COMPLETE!" if is_last_world else "WORLD %d COMPLETE!" % (world + 1)
	complete_subtitle.text = "Amazing work, Explorer!"
	completion_world.text = String(world_data["name"])
	next_level_button.text = "WORLD SELECT" if is_last_world else "CONTINUE"
	next_level_button.custom_minimum_size = Vector2(0, 48)
	next_level_button.add_theme_font_size_override("font_size", 18)
	replay_button.hide()
	_world_select_button.hide()
	_result_bar.hide()
	completion_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	completion_panel.scale = Vector2(0.68, 0.68)
	completion_panel.rotation_degrees = -3.0
	complete_title.scale = Vector2(0.6, 0.6)
	complete_title.modulate = Color(1.0, 1.0, 1.0, 0.0)
	completion_world.modulate = Color(1.0, 1.0, 1.0, 0.0)
	complete_subtitle.modulate = Color(1.0, 1.0, 1.0, 0.0)
	for child in completion_stars.get_children():
		child.queue_free()
	var star_colors := [Color("f2c14e"), Color("ffe28a"), Color("f5a04e")]
	for i in 3:
		var star := Label.new()
		star.text = "★"
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.custom_minimum_size = Vector2(58, 64)
		star.add_theme_font_size_override("font_size", 48)
		star.add_theme_color_override("font_color", star_colors[i])
		completion_stars.add_child(star)
		star.scale = Vector2(0.15, 0.15)
		star.modulate.a = 0.0
		star.rotation_degrees = -22.0 if i % 2 == 0 else 22.0
	completion_panel.show()
	var entrance := create_tween().set_parallel(true).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	entrance.tween_property(completion_panel, "modulate:a", 1.0, 0.42)
	entrance.tween_property(completion_panel, "scale", Vector2.ONE, 0.72)
	entrance.tween_property(completion_panel, "rotation_degrees", 0.0, 0.62)
	var title_reveal := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	title_reveal.tween_interval(0.08)
	title_reveal.tween_property(complete_title, "scale", Vector2.ONE, 0.42)
	title_reveal.parallel().tween_property(complete_title, "modulate:a", 1.0, 0.28)
	var world_reveal := create_tween()
	world_reveal.tween_interval(0.2)
	world_reveal.tween_property(completion_world, "modulate:a", 1.0, 0.3)
	world_reveal.parallel().tween_property(complete_subtitle, "modulate:a", 1.0, 0.3)
	for i in completion_stars.get_child_count():
		var star := completion_stars.get_child(i) as Control
		var star_reveal := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		star_reveal.tween_interval(0.18 + i * 0.14)
		star_reveal.tween_property(star, "modulate:a", 1.0, 0.12)
		star_reveal.tween_property(star, "scale", Vector2(1.2, 1.2), 0.2)
		star_reveal.tween_property(star, "scale", Vector2.ONE, 0.12)
		star_reveal.parallel().tween_property(star, "rotation_degrees", 0.0, 0.32)
	_play_completion_confetti()
	var button_pop := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	button_pop.tween_interval(0.72)
	button_pop.tween_property(next_level_button, "scale", Vector2(1.08, 1.08), 0.22)
	button_pop.tween_property(next_level_button, "scale", Vector2.ONE, 0.18)


func _play_completion_confetti() -> void:
	var panel_top_left := completion_panel.position
	var panel_size := completion_panel.size
	var colors := [
		Color("ffcf45"), Color("ff7a59"), Color("72df9b"),
		Color("69d7f0"), Color("f58bd4"), Color("fff0a8")
	]
	for i in 28:
		var confetti := ColorRect.new()
		confetti.color = colors[i % colors.size()]
		confetti.size = Vector2(randf_range(5.0, 10.0), randf_range(4.0, 8.0))
		confetti.position = panel_top_left + Vector2(panel_size.x * 0.5, 6.0)
		confetti.rotation = randf_range(-0.7, 0.7)
		confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(confetti)
		move_child(confetti, completion_panel.get_index())
		var spread_x := randf_range(-panel_size.x * 0.8, panel_size.x * 0.8)
		var spread_y := randf_range(-110.0, panel_size.y + 110.0)
		var fall := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		fall.tween_property(confetti, "position", panel_top_left + Vector2(panel_size.x * 0.5 + spread_x, spread_y), randf_range(0.65, 1.15))
		fall.tween_property(confetti, "rotation", confetti.rotation + randf_range(-4.0, 4.0), 0.9)
		fall.tween_property(confetti, "modulate:a", 0.0, 0.9).set_delay(0.25)
		fall.finished.connect(confetti.queue_free)


func _continue_after_world_complete() -> void:
	_pending_world_done = false
	var next_world := world + 1
	if next_world < GameState.world_count():
		GameState.selected_world = next_world
		if not GameState.admin_play_level:
			GameState.set_current_level(Levels.world_first(next_world))
	else:
		GameState.selected_world = world
	GameState.world_select_return = GAME_SCENE
	SceneTransition.go_to_scene(WORLD_SELECT_SCENE)


func _open_world_select() -> void:
	if not GameState.admin_play_level:
		GameState.set_current_level(level_index)
	GameState.selected_world = world
	GameState.world_select_return = GAME_SCENE
	get_tree().change_scene_to_file(WORLD_SELECT_SCENE)


func _on_floor_complete() -> void:
	if floor_index >= floor_total - 1:
		_finish_level()
		return

	# A middle floor: remember the progress, then walk into the next floor.
	timer_running = false
	_transitioning = true
	base_moves += puzzle.moves
	base_time += elapsed
	GameState.set_floor_progress(level_index, floor_index + 1, base_moves, base_time)
	_play_sound("win")
	_show_toast("Floor %d / %d complete!" % [floor_index + 1, floor_total])

	await get_tree().create_timer(0.7).timeout

	var previous_rows: Array = Levels.DATA[level_index]["floors"][floor_index]["map"]
	var previous_floor: Dictionary = Levels.DATA[level_index]["floors"][floor_index]
	_load_floor(floor_index + 1)
	var next_floor: Dictionary = Levels.DATA[level_index]["floors"][floor_index]
	var notes := _floor_notes(previous_rows, next_floor["map"], previous_floor, next_floor)
	if not notes.is_empty():
		_show_toast("Floor %d / %d  -  %s" % [floor_index + 1, floor_total, notes[0]])
	else:
		_show_toast("Floor %d / %d" % [floor_index + 1, floor_total])


## Lists what is new or harder on a floor compared with the previous one.
func _floor_notes(previous_rows: Array, rows: Array, previous_floor: Dictionary, next_floor: Dictionary) -> Array[String]:
	var notes: Array[String] = []
	var before := "\n".join(previous_rows)
	var now := "\n".join(rows)

	var checks := [["~", "crumble"], ["^v<>", "doors"], ["rgby", "colors"], ["L", "lava"], ["123", "portal"], ["I", "invert"], ["&", "two"], ["E", "chaser"]]
	for check in checks:
		var chars: String = check[0]
		var tag: String = check[1]
		var count_before := _count_chars(before, chars)
		var count_now := _count_chars(now, chars)
		var info: Dictionary = Levels.TAGS[tag]
		if count_before == 0 and count_now > 0:
			notes.append("New on this floor: %s. %s" % [info["title"], info["short"]])
		elif count_now > count_before and COUNT_WORDS.has(tag):
			notes.append("Harder: more %s than on the last floor (%d, up from %d)." % [COUNT_WORDS[tag], count_now, count_before])

	if next_floor.has("limit") and not previous_floor.has("limit"):
		notes.append("New on this floor: Limited Movements. %s" % Levels.TAGS["limit"]["short"])
	elif next_floor.has("limit") and previous_floor.has("limit"):
		var ratio_now := float(next_floor["limit"]) / maxf(1.0, float(next_floor["par"]))
		var ratio_before := float(previous_floor["limit"]) / maxf(1.0, float(previous_floor["par"]))
		if ratio_now < ratio_before - 0.03:
			notes.append("Harder: the move limit is tighter than on the last floor.")
	if next_floor.has("dark") and not previous_floor.has("dark"):
		notes.append("New on this floor: Limited Vision. %s" % Levels.TAGS["dark"]["short"])

	var crates_before := _count_chars(before, "$*rgby")
	var crates_now := _count_chars(now, "$*rgby")
	if crates_now > crates_before:
		notes.append("More crates than on the last floor (%d, up from %d)." % [crates_now, crates_before])
	return notes


func _count_chars(text: String, chars: String) -> int:
	var count := 0
	for i in text.length():
		if chars.contains(text[i]):
			count += 1
	return count


func next_level() -> void:
	if _pending_world_done:
		_continue_after_world_complete()
		return
	if level_index + 1 >= Levels.DATA.size():
		if GameState.is_game_complete():
			load_level(0)
		else:
			open_level_select()
		return

	if GameState.lock_reason(level_index + 1) != "":
		open_level_select()
		return

	load_level(level_index + 1)


func go_next() -> void:
	if _pause_overlay != null:
		_pause_overlay.hide()

	var target := level_index + 1
	if target >= Levels.DATA.size():
		return

	if GameState.walkthrough_mode:
		load_level(target, false)
		return

	var reason := GameState.lock_reason(target)
	if reason != "":
		_show_toast(reason)
		return

	load_level(target)


func open_level_select() -> void:
	if GameState.walkthrough_mode:
		GameState.walkthrough_level = level_index
	elif not GameState.admin_play_level:
		GameState.set_current_level(level_index)
	GameState.selected_world = world
	GameState.level_select_return = GAME_SCENE
	get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)


func go_home() -> void:
	if not GameState.walkthrough_mode and not GameState.admin_play_level:
		GameState.set_current_level(level_index)
	GameState.walkthrough_mode = false
	GameState.admin_play_level = false
	SceneTransition.go_to_scene(HOME_SCENE)


func _show_walkthrough_floor(step: int) -> void:
	var target := floor_index + step
	if target < 0 or target >= floor_total:
		return
	_load_floor(target)


func _play_walkthrough_level() -> void:
	GameState.walkthrough_level = level_index
	GameState.walkthrough_mode = false
	GameState.admin_play_level = true
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- moving

func try_move(direction: Vector2i) -> void:
	if _input_blocked():
		return

	if _toast_label:
		_toast_label.text = ""
		_toast_label.visible = false

	var who := active
	var real_direction := direction
	if puzzle.is_inverted(who):
		real_direction = -direction

	var snapshot: Dictionary = puzzle.snapshot()
	var is_pull := _grab_mode and _grab_available()
	var result: Dictionary = puzzle.try_pull(who, real_direction) if is_pull else puzzle.try_move(who, real_direction)

	if not bool(result["ok"]):
		if is_pull and String(result["reason"]) == "no_crate":
			_show_toast("No crate behind you to grab.")
		else:
			_explain_blocked(String(result["reason"]))
		return

	history.append({"snap": snapshot, "log": move_log, "pushes": push_count, "active": active})
	move_log += _move_char(who, real_direction, is_pull)
	timer_running = true
	if bool(result["pushed"]):
		push_count += 1

	if real_direction.x != 0 and who < player_nodes.size():
		(player_nodes[who].get_node("Sprite") as Sprite2D).flip_h = real_direction.x < 0

	_animate_move(who, result)
	update_interface()

	if bool(result["complete"]):
		_on_floor_complete()
		return

	if bool(result["dead"]):
		_fail("A crate was destroyed and there are not enough crates left for every target.")
		return
	if bool(result["caught"]):
		_fail("The chaser caught you!")
		return
	if puzzle.move_limit > 0 and puzzle.moves >= puzzle.move_limit:
		_fail("Out of moves!")
		return

	if bool(result["pushed"]) and not bool(result["destroyed"]) and not bool(result["crate_teleported"]):
		var crate_cell: Vector2i = puzzle.crates[_crate_index_after_push(result)]
		if _is_corner_deadlock(crate_cell):
			_show_toast("Deadlock warning: this crate is stuck in a corner!")


func _crate_index_after_push(result: Dictionary) -> int:
	return int(result["crate"])


## Pull moves use n/s/w/e (compass letters) so they never collide with the u/d/l/r
## used for push/move, letting _find_hint tell the two apart from one character.
func _move_char(who: int, d: Vector2i, pulled: bool = false) -> String:
	var c := "u"
	if pulled:
		c = "n"
		if d == Vector2i.DOWN:
			c = "s"
		elif d == Vector2i.LEFT:
			c = "w"
		elif d == Vector2i.RIGHT:
			c = "e"
	else:
		if d == Vector2i.DOWN:
			c = "d"
		elif d == Vector2i.LEFT:
			c = "l"
		elif d == Vector2i.RIGHT:
			c = "r"
	return c.to_upper() if who == 1 else c


func _explain_blocked(reason: String) -> void:
	match reason:
		"door":
			_show_toast("One-way door: you can only pass in the direction of the arrow.")
			_play_sound("blocked")
		"lava":
			_show_toast("You cannot walk on lava.")
			_play_sound("blocked")
		"stairs":
			_show_toast("The stairs are sealed until every crate is on its target.")
			_play_sound("blocked")
		"hero":
			_show_toast("The other hero is in the way.")


func _animate_move(who: int, result: Dictionary) -> void:
	var to_cell: Vector2i = result["to"]
	var hero := player_nodes[who]

	if bool(result["teleported"]):
		_place(hero, Vector2(to_cell * TILE_SIZE), false)
		_pop(hero)
		_play_sound("portal")
	else:
		_place(hero, Vector2(to_cell * TILE_SIZE), true)
		_play_sound("push" if bool(result["pushed"]) else "move")

	if bool(result["pushed"]):
		var index: int = result["crate"]
		var node := crate_nodes[index]
		if bool(result["destroyed"]):
			crate_nodes.remove_at(index)
			var tween := create_tween()
			tween.tween_property(node, "scale", Vector2(0.1, 0.1), 0.2)
			tween.parallel().tween_property(node, "modulate:a", 0.0, 0.2)
			tween.tween_callback(node.queue_free)
			_play_sound("lava")
			_show_toast("The crate was destroyed by the lava!")
		elif bool(result["crate_teleported"]):
			_place(node, Vector2(puzzle.crates[index] * TILE_SIZE), false)
			_pop(node)
			_play_sound("portal")
		else:
			_place(node, Vector2(puzzle.crates[index] * TILE_SIZE), true)

	if result["crumbled"] != NONE:
		_play_sound("crumble")

	if bool(result["enemy_moved"]):
		_place(enemy_node, Vector2(puzzle.enemy * TILE_SIZE), true)

	_refresh_after_move()

	var inverted_now: bool = puzzle.is_inverted(who)
	if inverted_now and not _was_inverted:
		_show_toast("WARNING: controls inverted! Up is down and left is right while you stand here.")
		_play_sound("invert")
	elif not inverted_now and _was_inverted:
		_show_toast("Controls back to normal.")
	_was_inverted = inverted_now
	_invert_label.visible = inverted_now


func _pop(node: Node2D) -> void:
	node.scale = Vector2(0.4, 0.4)
	node.position += Vector2(TILE_SIZE, TILE_SIZE) * 0.3
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector2.ONE, 0.18)
	tween.parallel().tween_property(node, "position", node.position - Vector2(TILE_SIZE, TILE_SIZE) * 0.3, 0.18)


func _switch_character() -> void:
	if _input_blocked() or puzzle.players.size() < 2:
		return
	active = 1 - active
	_show_toast("Hero %d selected." % (active + 1))
	_play_sound("switch")
	_refresh_actors_view()
	update_interface()


## True when the current level's intro tags include "grab" (Color Kingdom's twist).
func _grab_available() -> bool:
	var intro: Dictionary = Levels.DATA[level_index].get("intro", {})
	var tags: Array = intro.get("tags", [])
	return tags.has("grab")


func _toggle_grab() -> void:
	if _input_blocked():
		return
	if not _grab_available():
		_show_toast("Grab is not available in this world.")
		return
	_grab_mode = not _grab_mode
	_show_toast("Grab mode ON: your next move pulls a crate." if _grab_mode else "Grab mode off.")
	_play_sound("switch")
	if _grab_button != null:
		_grab_button.button_pressed = _grab_mode
	if _grab_label != null:
		_grab_label.visible = _grab_mode


func undo() -> void:
	if GameState.walkthrough_mode or history.is_empty() or shop_overlay.visible or _intro.visible or _transitioning:
		return

	var entry: Dictionary = history.pop_back()
	var previous_total_moves: int = int(puzzle.moves)
	puzzle.restore(entry["snap"])
	# The board rewinds, but the move counter is cumulative and each undo counts as a move.
	puzzle.moves = previous_total_moves + 1
	move_log = entry["log"]
	push_count = entry["pushes"]
	active = entry["active"]

	failed = false
	_fail_panel.hide()
	if level_complete:
		level_complete = false
		timer_running = true
		completion_panel.hide()
		_result_bar.hide()

	_rebuild_crates()
	_refresh_board(true)
	_was_inverted = puzzle.is_inverted(active)
	_invert_label.visible = _was_inverted


func _fail(reason: String) -> void:
	failed = true
	timer_running = false
	_fail_label.text = reason + "\nPress Undo (Z) to take back moves or Restart (R) to restart this floor."
	_fail_panel.show()
	_play_sound("fail")


func _is_corner_deadlock(cell: Vector2i) -> bool:
	if puzzle.targets.has(cell):
		return false
	var up := _blocked_for_crate(cell + Vector2i.UP)
	var down := _blocked_for_crate(cell + Vector2i.DOWN)
	var left := _blocked_for_crate(cell + Vector2i.LEFT)
	var right := _blocked_for_crate(cell + Vector2i.RIGHT)
	return (up or down) and (left or right)


func _blocked_for_crate(cell: Vector2i) -> bool:
	var t: String = puzzle.tile_at(cell)
	return t == "#" or puzzle.is_hole(cell)


# ---------------------------------------------------------------- hints

func _use_hint() -> void:
	if level_complete or shop_overlay.visible or _intro.visible or failed:
		return

	if not GameState.spend_coins(2):
		_show_toast("You need 2 coins for a hint.")
		return

	_show_toast(_find_hint())


## Uses the verified shortest solution of the floor. It only suggests the next move.
func _find_hint() -> String:
	var floor_data: Dictionary = Levels.DATA[level_index]["floors"][floor_index]
	var solution: String = floor_data.get("sol", "")
	if solution == "":
		return "Hint: plan a clear path behind each crate before pushing."

	var common := 0
	while common < move_log.length() and common < solution.length() and move_log[common] == solution[common]:
		common += 1

	if common < move_log.length():
		var extra := move_log.length() - common
		return "Hint: you left the best route. Undo %d move%s (Z) to get back on it." % [extra, "" if extra == 1 else "s"]
	if common >= solution.length():
		return "Hint: you are already at the end of the best route."

	var step := solution[common]
	var hero := 1 if step == step.to_upper() and step != step.to_lower() else 0
	var lower_step := step.to_lower()
	var is_pull := lower_step == "n" or lower_step == "s" or lower_step == "w" or lower_step == "e"
	var real := Vector2i.UP
	if is_pull:
		match lower_step:
			"s":
				real = Vector2i.DOWN
			"w":
				real = Vector2i.LEFT
			"e":
				real = Vector2i.RIGHT
	else:
		match lower_step:
			"d":
				real = Vector2i.DOWN
			"l":
				real = Vector2i.LEFT
			"r":
				real = Vector2i.RIGHT

	var text := ("Hint: grab and pull %s" % _direction_name(real)) if is_pull else ("Hint: move %s" % _direction_name(real))
	if puzzle.is_inverted(hero):
		text = "Hint: press %s (your controls are inverted there)" % _direction_name(-real)
	if puzzle.players.size() > 1:
		text += " with hero %d" % (hero + 1)
		if hero != active:
			text += " (press Tab to switch)"
	return text + "."


func _direction_name(direction: Vector2i) -> String:
	if direction == Vector2i.UP:
		return "up"
	if direction == Vector2i.DOWN:
		return "down"
	if direction == Vector2i.LEFT:
		return "left"
	return "right"


# ---------------------------------------------------------------- shop

func open_shop(out_of_lives: bool = false) -> void:
	_out_of_lives = out_of_lives
	shop_message.text = ""
	shop_overlay.show()
	shop_dim.show()
	shop_panel.show()
	_refresh_shop()


func _refresh_shop() -> void:
	shop_title.text = "Shop"
	shop_info.text = "Coins: %d" % GameState.coins
	buy_life_button.text = "Buy 1 life  (%d coins)" % GameState.LIFE_COST
	buy_life_button.disabled = not GameState.can_buy_life()

	shop_hint.text = "Hints cost 2 coins each. Clear levels to earn coins, or use the demo coin packs below."
	close_shop_button.text = "Close"


func _on_buy_life() -> void:
	if not GameState.buy_life_with_coins():
		return

	if _out_of_lives and GameState.lives > 0:
		_close_shop_and_restart()
	else:
		_refresh_shop()


func _close_shop_and_restart() -> void:
	_out_of_lives = false
	shop_overlay.hide()
	shop_panel.hide()
	shop_dim.hide()
	load_level(level_index, false)


func _on_close_shop() -> void:
	_out_of_lives = false
	shop_overlay.hide()
	shop_panel.hide()
	shop_dim.hide()


func _build_pack_buttons() -> void:
	for child in pack_list.get_children():
		pack_list.remove_child(child)
		child.queue_free()

	for product_id in Payments.PRODUCTS:
		var info: Dictionary = Payments.PRODUCTS[product_id]
		var button := Button.new()

		button.text = "%s  -  %s" % [info["label"], info["price"]]
		button.pressed.connect(_on_pack_pressed.bind(product_id))

		pack_list.add_child(button)
		_pack_buttons.append(button)


func _on_pack_pressed(product_id: String) -> void:
	shop_message.text = "Processing..."

	for button in _pack_buttons:
		button.disabled = true

	Payments.purchase(product_id)


func _on_purchase_succeeded(_product_id: String, amount: int) -> void:
	GameState.add_coins(amount)
	shop_message.text = "+%d coins added!" % amount

	for button in _pack_buttons:
		button.disabled = false

	_refresh_shop()


func _on_purchase_failed(_product_id: String, reason: String) -> void:
	shop_message.text = reason

	for button in _pack_buttons:
		button.disabled = false


# ---------------------------------------------------------------- building the board

func _create_board_layers() -> void:
	mech_layer = TileMapLayer.new()
	mech_layer.name = "Mechanics"
	board.add_child(mech_layer)
	board.move_child(mech_layer, terrain.get_index() + 1)

	dark_rect = ColorRect.new()
	dark_rect.name = "Darkness"
	dark_rect.color = Color.WHITE
	dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = DARK_SHADER
	dark_material = ShaderMaterial.new()
	dark_material.shader = shader
	dark_rect.material = dark_material
	dark_rect.visible = false
	board.add_child(dark_rect)
	board.move_child(dark_rect, mech_layer.get_index() + 1)

	selector = Line2D.new()
	selector.name = "HeroSelector"
	selector.width = 4.0
	selector.closed = true
	selector.visible = false
	for i in 28:
		var angle := TAU * float(i) / 28.0
		selector.add_point(Vector2(TILE_SIZE / 2.0, TILE_SIZE / 2.0) + Vector2(cos(angle), sin(angle)) * 29.0)
	board.add_child(selector)


func _apply_world_theme() -> void:
	if world == _applied_world:
		return
	_applied_world = world

	var accent: Color = Levels.WORLDS[world]["accent"]
	var built := WorldVisuals.build_tileset(world)
	terrain.tile_set = built["tileset"]
	targets_layer.tile_set = built["tileset"]
	mech_layer.tile_set = built["tileset"]
	tile_ids = built["ids"]

	var background := $Background as TextureRect
	var bg_texture := WorldVisuals.tile_texture(world, "bg")
	if bg_texture != null:
		background.texture = bg_texture
		background.stretch_mode = TextureRect.STRETCH_TILE

	_title_label.add_theme_color_override("font_color", accent)
	_header_style.border_color = accent
	selector.default_color = accent

	if fx_node != null:
		fx_node.queue_free()
	fx_node = WorldVisuals.make_fx(world, game_area.size)
	game_area.add_child(fx_node)

	_create_sounds(world)
	_play_world_music()


func _build_terrain() -> void:
	terrain.clear()
	mech_layer.clear()
	targets_layer.clear()

	# Floor only where the level really is: flood fill from everything that matters.
	var seeds: Array[Vector2i] = []
	seeds.append_array(puzzle.players)
	seeds.append_array(puzzle.crates)
	for target_cell in puzzle.targets:
		seeds.append(target_cell)
	for portal_cell in puzzle.partner:
		seeds.append(portal_cell)
	if puzzle.enemy != NONE:
		seeds.append(puzzle.enemy)
	if puzzle.has_exit:
		seeds.append(puzzle.exit_cell)

	var floor_cells := {}
	var queue: Array[Vector2i] = []
	for seed_cell in seeds:
		if not floor_cells.has(seed_cell):
			floor_cells[seed_cell] = true
			queue.append(seed_cell)
	var head := 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		for d in Puzzle.DIRS:
			var next: Vector2i = current + d
			if floor_cells.has(next) or puzzle.tile_at(next) == "#":
				continue
			floor_cells[next] = true
			queue.append(next)

	for cell in floor_cells:
		_set_tile(terrain, cell, "floor")
	for cell in puzzle.tiles:
		if puzzle.tiles[cell] == "#":
			_set_tile(terrain, cell, "wall")
	for cell in puzzle.targets:
		var color: int = puzzle.targets[cell]
		_set_tile(targets_layer, cell, "target" if color == 0 else "target_" + "rgby"[color - 1])


func _set_tile(layer: TileMapLayer, cell: Vector2i, tile_name: String) -> void:
	if tile_ids.has(tile_name):
		layer.set_cell(cell, int(tile_ids[tile_name]), Vector2i.ZERO)


## Redraws everything that can change while playing: doors, lava, portals, cracked tiles, stairs.
func _refresh_mechanics() -> void:
	mech_layer.clear()
	for cell in puzzle.tiles:
		var symbol: String = puzzle.tiles[cell]
		if puzzle.is_hole(cell):
			_set_tile(mech_layer, cell, "hole")
		elif symbol == "X":
			_set_tile(mech_layer, cell, "exit_open" if puzzle.stairs_open() else "exit_closed")
		elif WorldVisuals.TILE_FOR_SYMBOL.has(symbol):
			_set_tile(mech_layer, cell, WorldVisuals.TILE_FOR_SYMBOL[symbol])


func _rebuild_crates() -> void:
	for child in crates_root.get_children():
		crates_root.remove_child(child)
		child.queue_free()
	crate_nodes.clear()

	for i in puzzle.crates.size():
		var crate := CRATE_SCENE.instantiate() as Node2D
		crates_root.add_child(crate)
		crate.position = Vector2(puzzle.crates[i] * TILE_SIZE)
		var color: int = puzzle.crate_colors[i]
		if color == 0:
			crate.call("setup", WorldVisuals.tile_texture(world, "crate"), WorldVisuals.tile_texture(world, "crate_done"))
		else:
			var key := "rgby"[color - 1]
			crate.call("setup", WorldVisuals.tile_texture(world, "crate_" + key), WorldVisuals.tile_texture(world, "crate_%s_done" % key))
		crate_nodes.append(crate)


func _rebuild_actors() -> void:
	for node in player_nodes:
		if node != player:
			node.queue_free()
	player_nodes.clear()

	player_nodes.append(player)
	(player.get_node("Sprite") as Sprite2D).flip_h = false
	player.position = Vector2(puzzle.players[0] * TILE_SIZE)

	if puzzle.players.size() > 1:
		var second := PLAYER_SCENE.instantiate() as Node2D
		board.add_child(second)
		(second.get_node("Sprite") as Sprite2D).texture = WorldVisuals.tile_texture(world, "player2")
		second.position = Vector2(puzzle.players[1] * TILE_SIZE)
		player_nodes.append(second)

	if enemy_node != null:
		enemy_node.queue_free()
		enemy_node = null
	if puzzle.enemy != NONE:
		enemy_node = Node2D.new()
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = WorldVisuals.tile_texture(world, "enemy")
		sprite.centered = false
		enemy_node.add_child(sprite)
		board.add_child(enemy_node)
		enemy_node.position = Vector2(puzzle.enemy * TILE_SIZE)

	board.move_child(selector, board.get_child_count() - 1)
	_refresh_actors_view()


func _setup_darkness() -> void:
	dark_rect.visible = dark_radius > 0.0
	if dark_radius <= 0.0:
		for crate in crate_nodes:
			crate.modulate.a = 1.0
		return
	var size_px := Vector2(grid_size * TILE_SIZE)
	dark_rect.position = Vector2.ZERO
	dark_rect.size = size_px
	dark_material.set_shader_parameter("rect_size", size_px)
	dark_material.set_shader_parameter("radius", dark_radius)
	dark_material.set_shader_parameter("softness", dark_radius * DARK_SOFTNESS)
	_light_pos = Vector2(puzzle.players[active] * TILE_SIZE) + Vector2(TILE_SIZE, TILE_SIZE) / 2.0
	dark_material.set_shader_parameter("light_pos", _light_pos)


func _refresh_board(animate: bool) -> void:
	_refresh_mechanics()
	if crate_nodes.size() != puzzle.crates.size():
		_rebuild_crates()
	for i in puzzle.crates.size():
		_place(crate_nodes[i], Vector2(puzzle.crates[i] * TILE_SIZE), animate)
	for i in puzzle.players.size():
		_place(player_nodes[i], Vector2(puzzle.players[i] * TILE_SIZE), animate)
	if enemy_node != null:
		_place(enemy_node, Vector2(puzzle.enemy * TILE_SIZE), animate)
	_refresh_after_move()
	_refresh_actors_view()
	update_interface()


## Cheap refresh used after every move: crates glow green on their targets, stairs open.
func _refresh_after_move() -> void:
	_refresh_mechanics()
	for i in puzzle.crates.size():
		if i >= crate_nodes.size():
			break
		var cell: Vector2i = puzzle.crates[i]
		var on_target := false
		if puzzle.targets.has(cell):
			var wanted: int = puzzle.targets[cell]
			on_target = wanted == 0 or wanted == puzzle.crate_colors[i]
		crate_nodes[i].call("set_on_target", on_target)


func _refresh_actors_view() -> void:
	var two: bool = puzzle.players.size() > 1
	selector.visible = two
	if two:
		selector.position = Vector2(puzzle.players[active] * TILE_SIZE)
	for i in player_nodes.size():
		player_nodes[i].modulate = Color.WHITE if (not two or i == active) else Color(1, 1, 1, 0.72)


func _place(node: Node2D, target_pos: Vector2, animate: bool) -> void:
	if node == null:
		return
	if _tweens.has(node):
		var old: Tween = _tweens[node]
		if old and old.is_valid():
			old.kill()
		_tweens.erase(node)
	if not animate:
		node.position = target_pos
	else:
		var tween := create_tween()
		tween.tween_property(node, "position", target_pos, MOVE_TIME)
		_tweens[node] = tween
	if selector.visible and not player_nodes.is_empty() and node == player_nodes[mini(active, player_nodes.size() - 1)]:
		selector.position = target_pos


# ---------------------------------------------------------------- interface

func update_interface() -> void:
	if _moves_value == null:
		return
	var secured := puzzle.crates_on_target()
	var accent: Color = Levels.WORLDS[world]["accent"]
	var review := GameState.walkthrough_mode

	_subtitle_label.text = ("REVIEW · WORLD %d · LEVEL %d" if review else "WORLD %d · LEVEL %d") % [world + 1, level_index + 1]
	_world_label.text = String(Levels.WORLDS[world]["name"]).to_upper()
	_world_label.add_theme_color_override("font_color", accent)
	_level_name_label.text = String(Levels.DATA[level_index]["name"])
	_floor_label.visible = floor_total > 1 or review
	_floor_label.text = "Floor %d / %d" % [floor_index + 1, floor_total]

	_coins_label.text = "%d Coins" % GameState.coins
	_pushes_value.text = str(push_count)
	_crates_value.text = "%d / %d" % [secured, puzzle.targets.size()]
	_secured_bar.max_value = maxi(puzzle.targets.size(), 1)
	_secured_bar.value = secured
	_update_goal_labels()

	_switch_button.visible = puzzle.players.size() > 1
	_switch_button.text = "Switch (Tab): Hero %d" % (active + 1)
	_grab_button.visible = _grab_available()
	_grab_button.text = "Grab (G): ON" if _grab_mode else "Grab (G)"
	_restart_level_button.visible = floor_total > 1

	%PrevButton.disabled = level_index <= 0
	# Next stays clickable while locked so it can explain how many stars are missing.
	%NextButton.disabled = level_index >= Levels.DATA.size() - 1
	%ResetButton.text = "Restart floor (R)" if floor_total > 1 else "Restart (R)"

	if _hint_button:
		_hint_button.disabled = GameState.coins < 2 or level_complete or failed
		_hint_button.text = "Hint (2 coins)"

	_update_star_hud()
	_update_walkthrough_ui()

	if shop_overlay.visible:
		_refresh_shop()


func _update_walkthrough_ui() -> void:
	var is_walkthrough := GameState.walkthrough_mode

	_walkthrough_info.visible = is_walkthrough
	_goals_section.visible = not is_walkthrough
	_progress_box.visible = not is_walkthrough
	_right_panel.visible = not is_walkthrough

	%HomeButton.text = "Exit Review" if is_walkthrough else "Home"
	%PrevButton.text = "< Level" if is_walkthrough else "< Prev"
	%NextButton.text = "Level >" if is_walkthrough else "Next >"
	_walkthrough_prev_floor.visible = is_walkthrough and floor_total > 1
	_walkthrough_next_floor.visible = is_walkthrough and floor_total > 1
	_walkthrough_prev_floor.disabled = floor_index <= 0
	_walkthrough_next_floor.disabled = floor_index >= floor_total - 1
	_walkthrough_play_button.visible = is_walkthrough
	_levels_button.text = "Level Select" if is_walkthrough else "Levels"
	_hint_button.visible = not is_walkthrough
	_switch_button.visible = not is_walkthrough and puzzle.players.size() > 1
	_grab_button.visible = not is_walkthrough and _grab_available()
	_restart_level_button.visible = not is_walkthrough and floor_total > 1
	%UndoButton.visible = not is_walkthrough
	%ResetButton.visible = not is_walkthrough
	%ShopButton.visible = not is_walkthrough
	touch_controls.visible = not is_walkthrough and (always_show_touch_controls or DisplayServer.is_touchscreen_available())

	if not is_walkthrough:
		return

	var data: Dictionary = Levels.DATA[level_index]
	var intro: Dictionary = data["intro"]
	var details: Array[String] = []
	details.append(String(intro["description"]))

	var tags: Array = intro["tags"]
	if not tags.is_empty():
		var titles: Array[String] = []
		for tag in tags:
			titles.append(String(Levels.TAGS[tag]["title"]))
		details.append("Challenge: " + " + ".join(titles))
		for tag in tags:
			var mechanic: Dictionary = Levels.TAGS[tag]
			var explanation: String = mechanic["how"] if intro["new_tags"].has(tag) else mechanic["short"]
			details.append("- %s: %s" % [mechanic["title"], explanation])
	else:
		details.append("Challenge: Classic Sokoban")

	for change in intro["changes"]:
		details.append(String(change))
	details.append("Tip: " + String(intro["tip"]))

	var floor_data: Dictionary = data["floors"][floor_index]
	if floor_index > 0:
		var previous_floor: Dictionary = data["floors"][floor_index - 1]
		var previous_rows: Array = previous_floor["map"]
		var current_rows: Array = floor_data["map"]
		var floor_notes := _floor_notes(previous_rows, current_rows, previous_floor, floor_data)
		if not floor_notes.is_empty():
			details.append("This floor adds or increases:\n- " + "\n- ".join(floor_notes))
	if floor_data.has("limit"):
		details.append("Move limit: %d" % int(floor_data["limit"]))
	if floor_data.has("dark"):
		details.append("Limited vision: lamp radius %.1f tiles (shown without darkness in review)." % float(floor_data["dark"]))
	_walkthrough_info.text = "\n\n".join(details)


## Moves are shown against the level's star standard (red once over); time counts up.
func _update_goal_labels() -> void:
	if _moves_value == null:
		return
	var data: Dictionary = Levels.DATA[level_index]
	var move_goal: int = int(data.get("moves", data.get("par", 0)))
	var time_goal: float = float(data.get("time", 0))
	var total_moves: int = base_moves + int(puzzle.moves)
	var total_time := base_time + elapsed

	_moves_value.text = "%d / %d" % [total_moves, move_goal]
	_time_value.text = _format_time(total_time)
	_moves_value.add_theme_color_override("font_color", COL_GOAL_MISSED if total_moves > move_goal else COL_VALUE)
	_time_value.add_theme_color_override("font_color", COL_GOAL_MISSED if total_time > time_goal else COL_VALUE)

	var left: int = puzzle.moves_left()
	_limit_cell.visible = left >= 0 and not GameState.walkthrough_mode
	if left >= 0:
		_limit_value.text = str(left)
		_limit_value.add_theme_color_override("font_color", COL_GOAL_MISSED if left <= 5 else Color("ffd27a"))


func _update_star_hud() -> void:
	if _stars_label == null:
		return

	var data: Dictionary = Levels.DATA[level_index]
	var move_goal: int = int(data.get("moves", data.get("par", 0)))
	var time_goal: float = float(data.get("time", 0))
	var best := GameState.get_best_stars(level_index)

	_goal_label.text = "3 stars: %d moves in %s" % [move_goal, _format_time(time_goal)]
	_best_label.text = "Best: %s" % _star_text(best) if best > 0 else "Best: not cleared yet"

	var checkpoint := GameState.next_checkpoint()
	_stars_label.text = "%d / %d stars" % [checkpoint["have"], checkpoint["required"]]
	_stars_bar.max_value = maxi(int(checkpoint["required"]), 1)
	_stars_bar.value = mini(int(checkpoint["have"]), int(checkpoint["required"]))

	var needed: int = checkpoint["needed"]
	if checkpoint["complete"]:
		_need_label.text = "All %d levels cleared with %d stars!" % [Levels.DATA.size(), GameState.total_stars()]
	elif needed > 0:
		var goal_text := "finish Gridlock" if checkpoint["is_final"] else "unlock Level %d" % checkpoint["unlocks_level"]
		_need_label.text = "%d more star%s to %s" % [needed, "" if needed == 1 else "s", goal_text]
	else:
		_need_label.text = "Star goal met. Clear Level %d to move on." % checkpoint["milestone_level"]

	_cleared_label.text = "Cleared Levels  %d / %d" % [GameState.cleared_count(), GameState.level_count()]
	_cleared_bar.max_value = GameState.level_count()
	_cleared_bar.value = GameState.cleared_count()


func _star_text(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)


## The board is the biggest thing on screen: it grows to fill the free play area.
func _fit_board() -> void:
	if grid_size == Vector2i.ZERO:
		return

	var area: Vector2 = game_area.size
	var narrow := area.x < 900.0
	_layout_side_panels(narrow, area.x)

	var info_height := 0.0
	if _left_panel != null and _right_panel != null:
		info_height = _left_panel.get_combined_minimum_size().y
		if _right_panel.visible:
			info_height = maxf(info_height, _right_panel.get_combined_minimum_size().y)

	var side := 12.0 if narrow else (SIDE_WIDTH + 28.0)
	var top := (info_height + 24.0) if narrow else 8.0
	# Room for the message strip under the board, or the touch arrows.
	var bottom := 160.0 if touch_controls.visible else 56.0

	var map_px := Vector2(grid_size * TILE_SIZE)
	var avail := Vector2(
		maxf(area.x - side * 2.0, 64.0),
		maxf(area.y - top - bottom, 64.0)
	)

	var s := clampf(minf(avail.x / map_px.x, avail.y / map_px.y), 0.2, 2.6)

	board.scale = Vector2(s, s)
	board.position = Vector2(
		(area.x - map_px.x * s) / 2.0,
		top + (avail.y - map_px.y * s) / 2.0
	)

	if _toast_label != null:
		_toast_label.offset_top = -(bottom - 8.0) if touch_controls.visible else -50.0
		_toast_label.offset_bottom = _toast_label.offset_top + 40.0

	if fx_node != null:
		fx_node.emission_rect_extents = area / 2.0
		fx_node.position = area / 2.0


func _format_time(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]


# ---------------------------------------------------------------- extra UI

func _create_extra_ui() -> void:
	_build_hud()

	_toast_label = Label.new()
	_toast_label.name = "GameToast"
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_color_override("font_color", Color("#fff7df"))
	_toast_label.add_theme_font_size_override("font_size", 17)
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color(0.03, 0.08, 0.05, 0.85)
	toast_style.set_corner_radius_all(10)
	toast_style.content_margin_left = 16.0
	toast_style.content_margin_right = 16.0
	toast_style.content_margin_top = 6.0
	toast_style.content_margin_bottom = 6.0
	_toast_label.add_theme_stylebox_override("normal", toast_style)
	# A message strip centred under the board (re-placed in _fit_board).
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_top = 1.0
	_toast_label.anchor_bottom = 1.0
	_toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_label.offset_left = -330
	_toast_label.offset_right = 330
	_toast_label.offset_top = -50
	_toast_label.offset_bottom = -10
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.visible = false
	add_child(_toast_label)

	_invert_label = Label.new()
	_invert_label.name = "InvertWarning"
	_invert_label.text = "CONTROLS INVERTED"
	_invert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invert_label.add_theme_color_override("font_color", Color("e6a0ff"))
	_invert_label.add_theme_color_override("font_shadow_color", Color("2a0a3a"))
	_invert_label.add_theme_constant_override("shadow_offset_x", 2)
	_invert_label.add_theme_constant_override("shadow_offset_y", 2)
	_invert_label.add_theme_font_size_override("font_size", 22)
	_invert_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_invert_label.offset_left = -200
	_invert_label.offset_right = 200
	_invert_label.offset_top = 104
	_invert_label.offset_bottom = 134
	_invert_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invert_label.visible = false
	add_child(_invert_label)

	_grab_label = Label.new()
	_grab_label.name = "GrabModeBanner"
	_grab_label.text = "GRAB MODE: your next move pulls a crate"
	_grab_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grab_label.add_theme_color_override("font_color", Color("ff9ad1"))
	_grab_label.add_theme_color_override("font_shadow_color", Color("3a0a2a"))
	_grab_label.add_theme_constant_override("shadow_offset_x", 2)
	_grab_label.add_theme_constant_override("shadow_offset_y", 2)
	_grab_label.add_theme_font_size_override("font_size", 18)
	_grab_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_grab_label.offset_left = -220
	_grab_label.offset_right = 220
	_grab_label.offset_top = 104
	_grab_label.offset_bottom = 130
	_grab_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grab_label.visible = false
	add_child(_grab_label)

	_create_fail_panel()

	_intro = IntroPanel.new()
	add_child(_intro)
	_intro.start_pressed.connect(_on_intro_started)

	_sound_player = AudioStreamPlayer.new()
	_sound_player.name = "GameSoundPlayer"
	_sound_player.bus = "SFX"
	add_child(_sound_player)

	_create_result_bar()

	_settings_popup = SettingsPopup.new()
	add_child(_settings_popup)

	# Keep the shop above the intro, and both above the rest.
	move_child($CompletionPanel, get_child_count() - 1)
	move_child($ShopOverlay, get_child_count() - 1)
	move_child(_settings_popup, get_child_count() - 1)


func _create_fail_panel() -> void:
	_fail_panel = PanelContainer.new()
	_fail_panel.name = "FailPanel"
	_fail_panel.visible = false
	_fail_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_fail_panel.offset_left = -280
	_fail_panel.offset_right = 280
	_fail_panel.offset_top = -190
	_fail_panel.offset_bottom = -90
	_fail_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_fail_panel.add_child(box)

	_fail_label = Label.new()
	_fail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fail_label.add_theme_color_override("font_color", Color("ffb0a0"))
	_fail_label.custom_minimum_size = Vector2(520, 0)
	box.add_child(_fail_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)

	var undo_button := Button.new()
	undo_button.text = "Undo (Z)"
	undo_button.focus_mode = Control.FOCUS_NONE
	undo_button.pressed.connect(undo)
	buttons.add_child(undo_button)

	var restart_button := Button.new()
	restart_button.text = "Restart floor (R)"
	restart_button.focus_mode = Control.FOCUS_NONE
	restart_button.pressed.connect(request_restart)
	buttons.add_child(restart_button)

	add_child(_fail_panel)


func _on_intro_started() -> void:
	pass


func _show_toast(message: String) -> void:
	if not _toast_label:
		return
	_toast_label.text = message
	_toast_label.visible = message != ""


# ---------------------------------------------------------------- HUD (header, side cards, pause menu)

func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COL_CAPTION)
	return label


func _thin_line() -> HSeparator:
	var line := HSeparator.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## One figure of the GAMEPLAY grid: a small caption above a big value.
func _stat_cell(caption: String) -> VBoxContainer:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(_caption(caption))
	var value := Label.new()
	value.name = "Value"
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.add_theme_font_size_override("font_size", 24)
	value.add_theme_color_override("font_color", COL_VALUE)
	cell.add_child(value)
	return cell


func _action_button(text: String, tooltip: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"OutlineButton"
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	return button


func _build_hud() -> void:
	_build_header()
	_build_side_panels()
	_create_header_buttons()
	_create_pause_menu()
	_layout_side_panels(false, game_area.size.x)


## Header: GRIDLOCK + "WORLD n · LEVEL n" on the left, undo and menu icons on the right.
func _build_header() -> void:
	_header_panel = $Header as PanelContainer
	_header_style = StyleBoxFlat.new()
	_header_style.bg_color = Color(0.07, 0.16, 0.10, 0.97)
	_header_style.set_corner_radius_all(14)
	_header_style.set_border_width_all(2)
	_header_style.border_color = Color("a0c060")
	_header_style.content_margin_left = 22.0
	_header_style.content_margin_right = 14.0
	_header_style.content_margin_top = 8.0
	_header_style.content_margin_bottom = 8.0
	_header_panel.add_theme_stylebox_override("panel", _header_style)
	_header_panel.offset_bottom = 88.0
	game_area.offset_top = 98.0

	var hbox := $Header/HBox as HBoxContainer
	hbox.add_theme_constant_override("separation", 8)

	_title_label = hbox.get_node("Title") as Label
	var title_box := VBoxContainer.new()
	title_box.name = "TitleBox"
	title_box.add_theme_constant_override("separation", 0)
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(title_box)
	hbox.move_child(title_box, 0)
	_title_label.reparent(title_box, false)
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.clip_text = false
	_title_label.custom_minimum_size = Vector2(190, 0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_subtitle_label = Label.new()
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.add_theme_color_override("font_color", COL_CAPTION)
	title_box.add_child(_subtitle_label)

	# Undo becomes a plain icon button.
	%UndoButton.text = "↶"
	%UndoButton.tooltip_text = "Undo (Z)"
	%UndoButton.theme_type_variation = &"IconButton"
	%UndoButton.custom_minimum_size = Vector2(48, 48)
	%UndoButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Two soft cards beside the board: level info + progress on the left,
## shop, coins, live figures and actions on the right.
func _build_side_panels() -> void:
	# The scene's loose label columns are replaced by the cards below.
	($GameArea/LevelInformation as Control).visible = false
	($GameArea/Statistics as Control).visible = false

	# ---------------- left card
	_left_panel = PanelContainer.new()
	_left_panel.name = "LeftPanel"
	_left_panel.theme_type_variation = &"SideCard"
	game_area.add_child(_left_panel)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	_left_panel.add_child(left)

	_world_label = _caption("")
	_world_label.add_theme_font_size_override("font_size", 13)
	left.add_child(_world_label)

	_level_name_label = Label.new()
	_level_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_level_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_name_label.custom_minimum_size = Vector2(SIDE_WIDTH - 30.0, 0)
	_level_name_label.add_theme_font_size_override("font_size", 32)
	_level_name_label.add_theme_color_override("font_color", COL_VALUE)
	left.add_child(_level_name_label)

	_floor_label = _make_info_label(16)
	_floor_label.add_theme_color_override("font_color", Color("c8e6ff"))
	left.add_child(_floor_label)

	_walkthrough_info = _make_info_label(14)
	_walkthrough_info.custom_minimum_size = Vector2(SIDE_WIDTH - 30.0, 0)
	left.add_child(_walkthrough_info)

	# STARS & GOALS: collapsed by default.
	_goals_section = VBoxContainer.new()
	_goals_section.add_theme_constant_override("separation", 4)
	left.add_child(_goals_section)
	_goals_section.add_child(_thin_line())

	_star_toggle_button = Button.new()
	_star_toggle_button.name = "StarInfoToggle"
	_star_toggle_button.theme_type_variation = &"QuietButton"
	_star_toggle_button.focus_mode = Control.FOCUS_NONE
	_star_toggle_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_star_toggle_button.add_theme_font_size_override("font_size", 14)
	_star_toggle_button.pressed.connect(_toggle_star_details)
	_goals_section.add_child(_star_toggle_button)

	_star_details_box = VBoxContainer.new()
	_star_details_box.add_theme_constant_override("separation", 4)
	_star_details_box.visible = false
	_goals_section.add_child(_star_details_box)
	_goal_label = _make_info_label(15)
	_goal_label.custom_minimum_size = Vector2(SIDE_WIDTH - 30.0, 0)
	_star_details_box.add_child(_goal_label)
	_best_label = _make_info_label(15)
	_star_details_box.add_child(_best_label)
	_set_goals_text()

	# OVERALL PROGRESS: always visible.
	_progress_box = VBoxContainer.new()
	_progress_box.add_theme_constant_override("separation", 4)
	left.add_child(_progress_box)
	_progress_box.add_child(_thin_line())
	_progress_box.add_child(_caption("OVERALL PROGRESS"))

	_stars_label = _make_info_label(20)
	_stars_label.add_theme_color_override("font_color", COL_GREEN)
	_progress_box.add_child(_stars_label)

	_stars_bar = ProgressBar.new()
	_stars_bar.custom_minimum_size = Vector2(0, 12)
	_stars_bar.show_percentage = false
	_stars_bar.theme_type_variation = &"GoldBar"
	_progress_box.add_child(_stars_bar)

	_need_label = _make_info_label(14)
	_need_label.custom_minimum_size = Vector2(SIDE_WIDTH - 30.0, 0)
	_progress_box.add_child(_need_label)

	_cleared_label = _make_info_label(14)
	_progress_box.add_child(_cleared_label)

	_cleared_bar = ProgressBar.new()
	_cleared_bar.custom_minimum_size = Vector2(0, 8)
	_cleared_bar.show_percentage = false
	_progress_box.add_child(_cleared_bar)

	# ---------------- right card
	_right_panel = PanelContainer.new()
	_right_panel.name = "RightPanel"
	_right_panel.theme_type_variation = &"SideCard"
	game_area.add_child(_right_panel)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	_right_panel.add_child(right)

	%ShopButton.reparent(right, false)
	%ShopButton.text = "SHOP"
	%ShopButton.theme_type_variation = &"OutlineButton"
	%ShopButton.custom_minimum_size = Vector2(0, 44)
	%ShopButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%ShopButton.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 8)
	right.add_child(coin_row)
	var coin_icon := TextureRect.new()
	coin_icon.texture = load("res://assets/ui images/icon_coin.png") as Texture2D
	coin_icon.custom_minimum_size = Vector2(26, 26)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_child(coin_icon)
	_coins_label = Label.new()
	_coins_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins_label.add_theme_font_size_override("font_size", 22)
	_coins_label.add_theme_color_override("font_color", Color(0.91, 0.5, 0.16, 1))
	coin_row.add_child(_coins_label)

	right.add_child(_thin_line())
	right.add_child(_caption("GAMEPLAY"))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)

	var moves_cell := _stat_cell("MOVES")
	_moves_value = moves_cell.get_node("Value") as Label
	grid.add_child(moves_cell)
	var time_cell := _stat_cell("TIME")
	_time_value = time_cell.get_node("Value") as Label
	grid.add_child(time_cell)
	var pushes_cell := _stat_cell("PUSHES")
	_pushes_value = pushes_cell.get_node("Value") as Label
	grid.add_child(pushes_cell)
	var crates_cell := _stat_cell("CRATES")
	_crates_value = crates_cell.get_node("Value") as Label
	grid.add_child(crates_cell)

	# Only shown on floors with a move limit.
	_limit_cell = _stat_cell("MOVES LEFT")
	_limit_value = _limit_cell.get_node("Value") as Label
	_limit_cell.visible = false
	right.add_child(_limit_cell)

	_secured_bar = ProgressBar.new()
	_secured_bar.custom_minimum_size = Vector2(0, 8)
	_secured_bar.show_percentage = false
	right.add_child(_secured_bar)

	_actions_box = VBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 6)
	right.add_child(_actions_box)
	_actions_box.add_child(_thin_line())

	%ResetButton.reparent(_actions_box, false)
	%ResetButton.theme_type_variation = &"OutlineButton"
	%ResetButton.custom_minimum_size = Vector2(0, 38)
	%ResetButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%ResetButton.add_theme_font_size_override("font_size", 16)

	_hint_button = _action_button("Hint (2 coins)", "Spend 2 coins for a move suggestion.")
	_hint_button.pressed.connect(_use_hint)
	_actions_box.add_child(_hint_button)

	_switch_button = _action_button("Switch (Tab)", "Change the active hero (free).")
	_switch_button.visible = false
	_switch_button.pressed.connect(_switch_character)
	_actions_box.add_child(_switch_button)

	_grab_button = _action_button("Grab (G)", "Toggle Grab mode: your next move pulls the crate behind you instead of pushing one.")
	_grab_button.toggle_mode = true
	_grab_button.visible = false
	_grab_button.pressed.connect(_toggle_grab)
	_actions_box.add_child(_grab_button)

	_restart_level_button = _action_button("Restart level", "Start the whole level again from floor 1.")
	_restart_level_button.theme_type_variation = &"QuietButton"
	_restart_level_button.visible = false
	_restart_level_button.pressed.connect(restart_level)
	_actions_box.add_child(_restart_level_button)


## Places the two cards. In narrow windows they sit side by side above the board.
func _layout_side_panels(narrow: bool, area_width: float) -> void:
	if _left_panel == null or _right_panel == null:
		return
	var width := SIDE_WIDTH
	if narrow:
		width = maxf(150.0, (area_width - 40.0) / 2.0)

	_left_panel.anchor_left = 0.0
	_left_panel.anchor_right = 0.0
	_left_panel.anchor_top = 0.0
	_left_panel.anchor_bottom = 0.0
	_left_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_left_panel.offset_left = 12.0
	_left_panel.offset_right = 12.0 + width
	_left_panel.offset_top = 8.0
	_left_panel.offset_bottom = 8.0
	_left_panel.custom_minimum_size = Vector2(width, 0)

	_right_panel.anchor_left = 1.0
	_right_panel.anchor_right = 1.0
	_right_panel.anchor_top = 0.0
	_right_panel.anchor_bottom = 0.0
	_right_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_right_panel.offset_left = -(12.0 + width)
	_right_panel.offset_right = -12.0
	_right_panel.offset_top = 8.0
	_right_panel.offset_bottom = 8.0
	_right_panel.custom_minimum_size = Vector2(width, 0)


## Walkthrough (review) mode keeps the navigation buttons in the header;
## normal play moves them into the pause menu.
func _create_header_buttons() -> void:
	var header := $Header/HBox as HBoxContainer

	_levels_button = Button.new()
	_levels_button.name = "LevelsButton"
	_levels_button.text = "Levels"
	_levels_button.tooltip_text = "Level select, stars and unlock progress."
	_levels_button.focus_mode = Control.FOCUS_NONE
	_levels_button.pressed.connect(open_level_select)
	header.add_child(_levels_button)
	header.move_child(_levels_button, %HomeButton.get_index() + 1)

	_walkthrough_prev_floor = Button.new()
	_walkthrough_prev_floor.name = "WalkthroughPrevFloorButton"
	_walkthrough_prev_floor.text = "< Floor"
	_walkthrough_prev_floor.focus_mode = Control.FOCUS_NONE
	_walkthrough_prev_floor.pressed.connect(_show_walkthrough_floor.bind(-1))
	header.add_child(_walkthrough_prev_floor)

	_walkthrough_next_floor = Button.new()
	_walkthrough_next_floor.name = "WalkthroughNextFloorButton"
	_walkthrough_next_floor.text = "Floor >"
	_walkthrough_next_floor.focus_mode = Control.FOCUS_NONE
	_walkthrough_next_floor.pressed.connect(_show_walkthrough_floor.bind(1))
	header.add_child(_walkthrough_next_floor)

	_walkthrough_play_button = Button.new()
	_walkthrough_play_button.name = "WalkthroughPlayButton"
	_walkthrough_play_button.text = "Play This Level"
	_walkthrough_play_button.tooltip_text = "Leave read-only walkthrough and play this level."
	_walkthrough_play_button.focus_mode = Control.FOCUS_NONE
	_walkthrough_play_button.pressed.connect(_play_walkthrough_level)
	header.add_child(_walkthrough_play_button)

	# Undo and the menu icon always stay at the far right.
	header.move_child(%UndoButton, header.get_child_count() - 1)


## Moves Home/Levels/Prev/Next into one hamburger menu (click the ☰ or press Esc).
## Walkthrough/review mode keeps its own header buttons as they are.
func _create_pause_menu() -> void:
	if GameState.walkthrough_mode:
		return

	var header := $Header/HBox as HBoxContainer

	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.text = "☰"
	_menu_button.tooltip_text = "Menu (Esc)"
	_menu_button.theme_type_variation = &"IconButton"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(48, 48)
	_menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_button.pressed.connect(_toggle_pause_menu)
	header.add_child(_menu_button)

	_pause_overlay = Control.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.visible = false
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.name = "PauseDim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "PausePanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -150.0
	panel.offset_right = 150.0
	panel.offset_top = -170.0
	panel.offset_bottom = 170.0
	_pause_overlay.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.91, 0.5, 0.16, 1))
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)

	var resume_button := Button.new()
	resume_button.text = "Resume"
	resume_button.focus_mode = Control.FOCUS_NONE
	resume_button.pressed.connect(_toggle_pause_menu)
	box.add_child(resume_button)

	box.add_child(HSeparator.new())

	%HomeButton.reparent(box, false)
	_levels_button.reparent(box, false)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	box.add_child(nav_row)
	%PrevButton.reparent(nav_row, false)
	%NextButton.reparent(nav_row, false)
	%PrevButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NextButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.focus_mode = Control.FOCUS_NONE
	settings_button.pressed.connect(_open_settings)
	box.add_child(settings_button)


func _open_settings() -> void:
	if _settings_popup != null:
		_settings_popup.call("open")


func _toggle_pause_menu() -> void:
	if _pause_overlay == null:
		return
	_pause_overlay.visible = not _pause_overlay.visible


func _toggle_star_details() -> void:
	_star_details_box.visible = not _star_details_box.visible
	_set_goals_text()


func _set_goals_text() -> void:
	_star_toggle_button.text = "STARS & GOALS   [%s]" % ("-" if _star_details_box.visible else "+")


func _make_info_label(font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	return label


# ---------------------------------------------------------------- sound and music

func _create_sounds(world_number: int) -> void:
	var pitch: float = WorldVisuals.SFX_PITCH[clampi(world_number, 0, 9)]
	_sounds = {
		"move": _make_tone(520.0 * pitch, 0.045),
		"push": _make_tone(260.0 * pitch, 0.075),
		"win": _make_tone(760.0 * pitch, 0.18),
		"crumble": _make_tone(140.0, 0.16),
		"portal": _make_tone(880.0 * pitch, 0.14),
		"lava": _make_tone(110.0, 0.22),
		"blocked": _make_tone(180.0, 0.06),
		"invert": _make_tone(330.0, 0.16),
		"switch": _make_tone(640.0 * pitch, 0.07),
		"fail": _make_tone(120.0, 0.3)
	}


func _make_tone(frequency: float, duration: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var sample_count := int(sample_rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	for i in sample_count:
		var envelope := 1.0 - float(i) / sample_count
		var sample := int(sin(TAU * frequency * float(i) / sample_rate) * envelope * 7000.0)
		var unsigned_sample := sample & 0xffff

		bytes[i * 2] = unsigned_sample & 0xff
		bytes[i * 2 + 1] = (unsigned_sample >> 8) & 0xff

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = bytes

	return stream


func _play_sound(sound_name: String) -> void:
	if _sound_player and _sounds.has(sound_name):
		_sound_player.stream = _sounds[sound_name]
		_sound_player.play()


func _play_world_music() -> void:
	var music := load(WorldVisuals.music_path(world)) as AudioStream
	if music == null:
		push_warning("Background music could not be loaded.")
		return

	if music is AudioStreamWAV:
		var wav := music as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2.0)

	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "BackgroundMusic"
		_music_player.volume_db = -6.0
		_music_player.bus = "Music"
		add_child(_music_player)
		_music_player.finished.connect(_on_background_music_finished)

	_music_player.stream = music
	_music_player.play()


func _on_background_music_finished() -> void:
	if _music_player != null and _music_player.stream != null:
		_music_player.play()
