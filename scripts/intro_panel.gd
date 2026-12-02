extends Control
## Level and floor introduction. Built entirely in code.
## show_level() is used before a level starts, show_floor() before a new floor.

const Levels = preload("res://levels/levels.gd")
const WorldVisuals = preload("res://scripts/world_visuals.gd")

signal start_pressed

var _dim: ColorRect
var _card: PanelContainer
var _box: VBoxContainer
var _start_button: Button


func _init() -> void:
    name = "IntroPanel"
    visible = false
    mouse_filter = Control.MOUSE_FILTER_STOP
    set_anchors_preset(Control.PRESET_FULL_RECT)

    _dim = ColorRect.new()
    _dim.color = Color(0, 0, 0, 0.72)
    _dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(_dim)

    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    _card = PanelContainer.new()
    _card.custom_minimum_size = Vector2(620, 0)
    center.add_child(_card)

    var margin := MarginContainer.new()
    for side in ["left", "right", "top", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 14)
    _card.add_child(margin)

    _box = VBoxContainer.new()
    _box.add_theme_constant_override("separation", 8)
    margin.add_child(_box)


func is_open() -> bool:
    return visible


func close() -> void:
    visible = false


func start() -> void:
    visible = false
    start_pressed.emit()


# ---------------------------------------------------------------- content

func show_level(level_index: int, resume_floor: int) -> void:
    var data: Dictionary = Levels.DATA[level_index]
    var intro: Dictionary = data["intro"]
    var world: int = int(data["world"])
    var world_data: Dictionary = Levels.WORLDS[world]
    var accent: Color = world_data["accent"]
    var floor_total := Levels.floor_count(level_index)

    _clear()
    _add_label("LEVEL %d: %s" % [level_index + 1, String(data["name"]).to_upper()], 30, accent)
    _add_label("World %d: %s" % [world + 1, world_data["name"]], 20, Color("f3ead0"))

    if bool(intro["world_intro"]):
        _add_label(String(world_data["welcome"]), 17, Color("d9d2b8"), true)

    _add_label(String(intro["description"]), 18, Color("f3ead0"), true)

    # New challenge / returning challenge
    var tags: Array = intro["tags"]
    var new_tags: Array = intro["new_tags"]
    if not tags.is_empty():
        _add_separator()
        var titles: Array[String] = []
        for tag in tags:
            titles.append(String(Levels.TAGS[tag]["title"]))
        var heading := "New Challenge: " if not new_tags.is_empty() else "Challenge: "
        _add_label(heading + " + ".join(titles), 20, accent)

        var preview := HBoxContainer.new()
        preview.alignment = BoxContainer.ALIGNMENT_CENTER
        preview.add_theme_constant_override("separation", 10)
        for tag in tags:
            for texture_name in _icon_names(tag):
                preview.add_child(_make_icon(world, texture_name))
        _box.add_child(preview)

        for tag in tags:
            var info: Dictionary = Levels.TAGS[tag]
            if new_tags.has(tag):
                _add_label("How it works: " + String(info["how"]), 16, Color("f3ead0"), true)
            else:
                _add_label("Reminder: " + String(info["short"]), 16, Color("cfc8ae"), true)

        for change in intro["changes"]:
            _add_label(String(change), 16, Color("ffb866"), true)

    if floor_total > 1:
        var floors_text := "This level has %d floors. Solve each floor to reveal the stairs, then walk onto them. Stars are awarded after the last floor." % floor_total
        if resume_floor > 0:
            floors_text += " You will continue from floor %d." % (resume_floor + 1)
        _add_label(floors_text, 16, Color("c8e6ff"), true)
    if _has_limit(level_index):
        _add_label("Warning: running out of moves means you have to restart the floor.", 16, Color("ff8a7a"), true)

    _add_label("Tip: " + String(intro["tip"]), 16, Color("b8e6a0"), true)
    _add_button("Start Level")
    _open(accent)


## Short introduction for a new floor. `notes` lists what is new on this floor.
func show_floor(level_index: int, floor_index: int, notes: Array[String]) -> void:
    var data: Dictionary = Levels.DATA[level_index]
    var world: int = int(data["world"])
    var accent: Color = Levels.WORLDS[world]["accent"]
    var floor_total := Levels.floor_count(level_index)

    _clear()
    _add_label("LEVEL %d: %s" % [level_index + 1, String(data["name"]).to_upper()], 24, accent)
    _add_label("Floor %d / %d" % [floor_index + 1, floor_total], 30, Color("f3ead0"))
    for note in notes:
        _add_label(note, 17, Color("f3ead0"), true)
    _add_button("Enter Floor")
    _open(accent)


func _has_limit(level_index: int) -> bool:
    for floor_data in Levels.DATA[level_index]["floors"]:
        if floor_data.has("limit"):
            return true
    return false


# ---------------------------------------------------------------- building blocks

func _clear() -> void:
    for child in _box.get_children():
        _box.remove_child(child)
        child.queue_free()
    _start_button = null


func _open(accent: Color) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.06, 0.1, 0.09, 0.97)
    style.set_corner_radius_all(14)
    style.border_color = accent
    style.set_border_width_all(3)
    _card.add_theme_stylebox_override("panel", style)
    visible = true


func _add_label(text: String, size: int, color: Color, wrap: bool = false) -> void:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if wrap:
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.custom_minimum_size = Vector2(580, 0)
    _box.add_child(label)


func _add_separator() -> void:
    _box.add_child(HSeparator.new())


func _add_button(text: String) -> void:
    _start_button = Button.new()
    _start_button.text = text
    _start_button.custom_minimum_size = Vector2(0, 46)
    _start_button.focus_mode = Control.FOCUS_NONE
    _start_button.pressed.connect(start)
    _box.add_child(_start_button)


func _icon_names(tag: String) -> Array[String]:
    match tag:
        "classic":
            return ["crate", "target"]
        "crumble":
            return ["crumble", "hole"]
        "doors":
            return ["door_up", "door_right", "door_down", "door_left"]
        "colors":
            return ["crate_r", "target_r", "crate_b", "target_b"]
        "limit":
            return ["exit_open"]
        "lava":
            return ["lava", "crate"]
        "dark":
            return ["player"]
        "two":
            return ["player", "player2"]
        "portal":
            return ["portal_1", "portal_2"]
        "invert":
            return ["invert"]
        "chaser":
            return ["enemy", "player"]
    return []


## A 52x52 icon: floor tile of the world with the mechanic tile drawn on top.
func _make_icon(world: int, texture_name: String) -> Control:
    var holder := Control.new()
    holder.custom_minimum_size = Vector2(52, 52)
    var floor_rect := TextureRect.new()
    floor_rect.texture = WorldVisuals.tile_texture(world, "floor")
    floor_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    floor_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    holder.add_child(floor_rect)
    var tile_rect := TextureRect.new()
    tile_rect.texture = WorldVisuals.tile_texture(world, texture_name)
    tile_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tile_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    holder.add_child(tile_rect)
    return holder
