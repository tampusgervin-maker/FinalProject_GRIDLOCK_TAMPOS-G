extends CanvasLayer
## Smooth screen fade with a restrained orange sweep between scenes.
##
## Usage:
##   SceneTransition.go_to_scene("res://scenes/game.tscn")
##   SceneTransition.quit_game()

const UiTheme = preload("res://scripts/ui_theme.gd")

const COVER_TIME := 0.38
const REVEAL_TIME := 0.48

var _overlay: Control
var _shade: ColorRect
var _sweep: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100


func _build_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	_shade = ColorRect.new()
	_shade.color = UiTheme.COL_DARK
	_shade.modulate.a = 0.0
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_shade)

	var viewport_size := get_viewport().get_visible_rect().size
	var sweep_width := minf(viewport_size.x * 0.72, 900.0)
	_sweep = ColorRect.new()
	_sweep.color = UiTheme.COL_ORANGE_LIGHT
	_sweep.size = Vector2(sweep_width, 3.0)
	_sweep.position = Vector2((viewport_size.x - sweep_width) * 0.5, viewport_size.y * 0.5 - 1.5)
	_sweep.pivot_offset = Vector2(sweep_width * 0.5, 1.5)
	_sweep.scale.x = 0.0
	_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_sweep)


## Fades to the brand's deep green while a fine orange line sweeps across.
func play_cover() -> void:
	_build_overlay()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_shade, "modulate:a", 1.0, COVER_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_sweep, "scale:x", 1.0, COVER_TIME * 0.8) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished


## Fades the new scene in and draws the orange sweep back to center.
func play_reveal() -> void:
	if _overlay == null or not is_instance_valid(_overlay):
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_shade, "modulate:a", 0.0, REVEAL_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sweep, "scale:x", 0.0, REVEAL_TIME * 0.76) \
		.set_delay(0.04).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tween.finished
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_sweep = null
	_shade = null


## Covers the screen, switches scene, then reveals the new scene underneath.
func go_to_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	await play_cover()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await play_reveal()
	_busy = false


## Covers the screen and only quits once that animation has fully played.
func quit_game() -> void:
	if _busy:
		return
	_busy = true
	await play_cover()
	get_tree().quit()
