extends Control
## Settings dialog: master / music / effects volume, mute and fullscreen.
## Built entirely in code. Add it as a child of any Control scene and call open().
## Volumes are stored by the AudioSettings autoload and saved between sessions.

const UiTheme = preload("res://scripts/ui_theme.gd")

signal closed

const COL_ORANGE := Color("e88028")
const COL_MUTED := Color("a9c2b4")
const COL_CREAM := Color("f3ead0")

var _sliders := {}
var _value_labels := {}
var _mute_check: CheckButton
var _fullscreen_check: CheckButton
var _preview_player: AudioStreamPlayer
var _preview_stream: AudioStreamWAV
var _syncing := false


func _init() -> void:
	name = "SettingsPopup"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	center.add_child(card)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	card.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", COL_ORANGE)
	box.add_child(title)

	box.add_child(HSeparator.new())
	box.add_child(_caption("SOUND"))

	_add_slider_row(box, "master", "Master volume")
	_add_slider_row(box, "music", "Music")
	_add_slider_row(box, "sfx", "Sound effects")

	_mute_check = CheckButton.new()
	_mute_check.text = "Mute everything"
	_mute_check.focus_mode = Control.FOCUS_NONE
	_mute_check.toggled.connect(_on_mute_toggled)
	box.add_child(_mute_check)

	box.add_child(HSeparator.new())
	box.add_child(_caption("DISPLAY"))

	_fullscreen_check = CheckButton.new()
	_fullscreen_check.text = "Fullscreen"
	_fullscreen_check.focus_mode = Control.FOCUS_NONE
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	box.add_child(_fullscreen_check)

	var done := Button.new()
	done.text = "Done"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size = Vector2(0, 44)
	done.pressed.connect(close)
	box.add_child(done)

	_preview_player = AudioStreamPlayer.new()
	_preview_player.bus = "SFX"
	add_child(_preview_player)
	_preview_stream = _make_blip(660.0, 0.09)


func open() -> void:
	_syncing = true
	(_sliders["master"] as HSlider).value = AudioSettings.master_volume * 100.0
	(_sliders["music"] as HSlider).value = AudioSettings.music_volume * 100.0
	(_sliders["sfx"] as HSlider).value = AudioSettings.sfx_volume * 100.0
	_mute_check.button_pressed = AudioSettings.muted
	_fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_syncing = false
	for key in _sliders:
		_update_value_label(key, (_sliders[key] as HSlider).value)
	visible = true
	move_to_front()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- building blocks

func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", COL_MUTED)
	return label


func _add_slider_row(parent: VBoxContainer, key: String, caption: String) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var top := HBoxContainer.new()
	row.add_child(top)

	var name_label := Label.new()
	name_label.text = caption
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)

	var value_label := Label.new()
	value_label.text = "100%"
	value_label.add_theme_font_size_override("font_size", 17)
	value_label.add_theme_color_override("font_color", COL_ORANGE)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size = Vector2(56, 0)
	top.add_child(value_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = 100.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(0, 26)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_on_slider_changed.bind(key))
	slider.drag_ended.connect(_on_slider_released.bind(key))
	row.add_child(slider)

	_sliders[key] = slider
	_value_labels[key] = value_label


func _update_value_label(key: String, value: float) -> void:
	(_value_labels[key] as Label).text = "%d%%" % int(round(value))


# ---------------------------------------------------------------- callbacks

func _on_slider_changed(value: float, key: String) -> void:
	_update_value_label(key, value)
	if _syncing:
		return
	match key:
		"master":
			AudioSettings.set_master_volume(value / 100.0)
		"music":
			AudioSettings.set_music_volume(value / 100.0)
		"sfx":
			AudioSettings.set_sfx_volume(value / 100.0)
	# Moving a volume slider while muted would be confusing: unmute.
	if AudioSettings.muted and value > 0.0:
		AudioSettings.set_muted(false)
		_mute_check.set_pressed_no_signal(false)


func _on_slider_released(_changed: bool, key: String) -> void:
	# A short blip so the effects level can be judged by ear.
	if key == "sfx" or key == "master":
		_preview_player.stream = _preview_stream
		_preview_player.play()


func _on_mute_toggled(on: bool) -> void:
	if _syncing:
		return
	AudioSettings.set_muted(on)


func _on_fullscreen_toggled(on: bool) -> void:
	if _syncing:
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _make_blip(frequency: float, duration: float) -> AudioStreamWAV:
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
