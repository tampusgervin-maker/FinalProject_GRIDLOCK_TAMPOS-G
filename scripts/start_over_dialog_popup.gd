extends CanvasLayer
## Custom styled confirmation popup matching the Gridlock UI theme.

signal confirmed
signal cancelled

@onready var overlay: ColorRect = $Overlay
@onready var dialog_window: PanelContainer = $Overlay/DialogWindow
@onready var title_label: Label = $Overlay/DialogWindow/VBoxContainer/Title
@onready var message_label: Label = $Overlay/DialogWindow/VBoxContainer/Message
@onready var confirm_btn: Button = $Overlay/DialogWindow/VBoxContainer/ButtonBlock/ConfirmBtn
@onready var cancel_btn: Button = $Overlay/DialogWindow/VBoxContainer/ButtonBlock/CancelBtn


func _ready() -> void:
	_apply_styles()
	# DO NOT call hide_with_animation() here, 
	# because popup_centered_animation() handles resetting and showing it!
	
	confirm_btn.pressed.connect(_on_confirm_pressed)
	cancel_btn.pressed.connect(_on_cancel_pressed)
	cancelled.connect(hide_with_animation)


func _apply_styles() -> void:
	# 1. Dialog Window Panel Style
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("12261e") # Deep puzzle board green
	panel_style.border_color = Color("d9822b") # Orange UI accent line
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.corner_radius_top_left = 12
	panel_style.corner_radius_top_right = 12
	panel_style.corner_radius_bottom_left = 12
	panel_style.corner_radius_bottom_right = 12
	panel_style.content_margin_left = 32
	panel_style.content_margin_right = 32
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 28
	dialog_window.add_theme_stylebox_override("panel", panel_style)
	dialog_window.custom_minimum_size = Vector2(420, 220)

	# 2. Confirm Button Styles (Normal & Hover)
	var confirm_normal := StyleBoxFlat.new()
	confirm_normal.bg_color = Color("d9822b")
	confirm_normal.corner_radius_top_left = 6
	confirm_normal.corner_radius_top_right = 6
	confirm_normal.corner_radius_bottom_left = 6
	confirm_normal.corner_radius_bottom_right = 6
	confirm_normal.content_margin_left = 18
	confirm_normal.content_margin_right = 18
	confirm_normal.content_margin_top = 10
	confirm_normal.content_margin_bottom = 10
	
	var confirm_hover := confirm_normal.duplicate() as StyleBoxFlat
	confirm_hover.bg_color = Color("e69538") # Slightly brighter orange on hover
	
	confirm_btn.add_theme_stylebox_override("normal", confirm_normal)
	confirm_btn.add_theme_stylebox_override("hover", confirm_hover)
	confirm_btn.add_theme_color_override("font_color", Color("ffffff"))
	confirm_btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	confirm_btn.add_theme_font_size_override("font_size", 14)
	
	# 3. Cancel Button Styles (Normal & Hover)
	var cancel_normal := StyleBoxFlat.new()
	cancel_normal.bg_color = Color("1b382d")
	cancel_normal.border_color = Color("d9822b")
	cancel_normal.border_width_left = 1
	cancel_normal.border_width_right = 1
	cancel_normal.border_width_top = 1
	cancel_normal.border_width_bottom = 1
	cancel_normal.corner_radius_top_left = 6
	cancel_normal.corner_radius_top_right = 6
	cancel_normal.corner_radius_bottom_left = 6
	cancel_normal.corner_radius_bottom_right = 6
	cancel_normal.content_margin_left = 18
	cancel_normal.content_margin_right = 18
	cancel_normal.content_margin_top = 10
	cancel_normal.content_margin_bottom = 10
	
	var cancel_hover := cancel_normal.duplicate() as StyleBoxFlat
	cancel_hover.bg_color = Color("254d3e") # Lighter green fill when hovered
	
	cancel_btn.add_theme_stylebox_override("normal", cancel_normal)
	cancel_btn.add_theme_stylebox_override("hover", cancel_hover)
	cancel_btn.add_theme_color_override("font_color", Color("d9822b"))
	cancel_btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	cancel_btn.add_theme_font_size_override("font_size", 14)

	# 4. Spacing: Push buttons further down from the text block
	var vbox := title_label.get_parent() as VBoxContainer
	if vbox:
		vbox.add_theme_constant_override("separation", 24) # Increases gap between text and buttons

	var button_block := confirm_btn.get_parent() as HBoxContainer
	if button_block:
		button_block.add_theme_constant_override("separation", 20) # Space between the two buttons
		button_block.alignment = BoxContainer.ALIGNMENT_CENTER

	# 5. Text Content and Font Sizes
	title_label.text = "Start Over?"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", Color("ffffff"))
	
	message_label.text = "Are you sure you wish to start a new game?\nThis will reset all your current progress."
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 14)
	message_label.add_theme_color_override("font_color", Color("a3c1ad"))
	
	confirm_btn.text = "Yes, Start Over"
	cancel_btn.text = "Cancel"


func popup_centered_animation() -> void:
	self.visible = true
	overlay.color.a = 0.0
	dialog_window.scale = Vector2(0.8, 0.8)
	dialog_window.modulate.a = 0.0

	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUART)
	tween.tween_property(overlay, "color:a", 0.6, 0.2)
	tween.tween_property(dialog_window, "scale", Vector2.ONE, 0.25)
	tween.tween_property(dialog_window, "modulate:a", 1.0, 0.2)


func hide_with_animation() -> void:
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUART)
	tween.tween_property(overlay, "color:a", 0.0, 0.2)
	tween.tween_property(dialog_window, "scale", Vector2(0.9, 0.9), 0.25)
	tween.tween_property(dialog_window, "modulate:a", 0.0, 0.15)
	
	# Wait for the animation to fully finish before disabling visibility or freeing
	await tween.finished
	self.visible = false
	self.queue_free() # Safely delete self after animation finishes


func _on_confirm_pressed() -> void:
	confirm_btn.disabled = true
	cancel_btn.disabled = true
	confirmed.emit()
	hide_with_animation() # This will now animate out, then delete itself


func _on_cancel_pressed() -> void:
	cancelled.emit()
	hide_with_animation()
