extends RefCounted
## Shared dark green / cream / orange theme used by home and game scenes.

const COL_DARK := Color("1f3d2b")
const COL_CREAM := Color("f3ead0")
const COL_ORANGE := Color("e88028")
const COL_ORANGE_LIGHT := Color("f5a04e")
const COL_MUTED := Color("a9c2b4")
const COL_GOLD := Color("f2c14e")


static func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT, border_width: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	sb.set_border_width_all(border_width)
	sb.border_color = border
	return sb


## Small filled circle used as the slider handle.
static func _dot_icon(color: Color, radius: int) -> ImageTexture:
	var size := radius * 2 + 2
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(size / 2.0, size / 2.0)
	for y in size:
		for x in size:
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if dist <= radius - 1.0:
				img.set_pixel(x, y, color)
			elif dist <= radius:
				img.set_pixel(x, y, Color(color, color.a * (radius - dist)))
	return ImageTexture.create_from_image(img)


static func build() -> Theme:
	var t := Theme.new()

	t.set_color("font_color", "Label", COL_CREAM)
	t.set_font_size("font_size", "Label", 20)

	t.set_stylebox("panel", "PanelContainer", _box(Color(0.08, 0.17, 0.11, 0.95), 14, COL_ORANGE, 2))

	t.set_stylebox("normal", "Button", _box(COL_ORANGE, 10))
	t.set_stylebox("hover", "Button", _box(COL_ORANGE_LIGHT, 10))
	t.set_stylebox("pressed", "Button", _box(COL_CREAM, 10))
	t.set_stylebox("disabled", "Button", _box(Color(0.35, 0.42, 0.37), 10))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color"]:
		t.set_color(color_name, "Button", COL_DARK)
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.66, 0.62))
	t.set_font_size("font_size", "Button", 18)

	t.set_stylebox("background", "ProgressBar", _box(Color(0.05, 0.11, 0.07), 8))
	t.set_stylebox("fill", "ProgressBar", _box(COL_ORANGE, 8))

	t.set_type_variation("GoldBar", "ProgressBar")
	t.set_stylebox("background", "GoldBar", _box(Color(0.05, 0.11, 0.07), 8))
	t.set_stylebox("fill", "GoldBar", _box(COL_GOLD, 8))

	t.set_type_variation("OutlineButton", "Button")
	t.set_stylebox("normal", "OutlineButton", _box(Color(0.06, 0.14, 0.10, 0.9), 10, COL_ORANGE, 2))
	t.set_stylebox("hover", "OutlineButton", _box(Color(0.12, 0.22, 0.16), 10, COL_ORANGE_LIGHT, 2))
	t.set_stylebox("pressed", "OutlineButton", _box(COL_ORANGE, 10, COL_ORANGE, 2))
	t.set_color("font_color", "OutlineButton", COL_ORANGE)
	t.set_color("font_hover_color", "OutlineButton", COL_ORANGE_LIGHT)
	t.set_color("font_pressed_color", "OutlineButton", COL_DARK)

	t.set_type_variation("QuietButton", "Button")
	t.set_stylebox("normal", "QuietButton", _box(Color.TRANSPARENT, 6))
	t.set_stylebox("hover", "QuietButton", _box(Color(1, 1, 1, 0.08), 6))
	t.set_stylebox("pressed", "QuietButton", _box(Color(1, 1, 1, 0.15), 6))
	t.set_color("font_color", "QuietButton", COL_MUTED)
	t.set_color("font_hover_color", "QuietButton", COL_CREAM)
	t.set_color("font_pressed_color", "QuietButton", COL_CREAM)
	t.set_font_size("font_size", "QuietButton", 15)

	t.set_type_variation("PillButton", "Button")
	t.set_stylebox("normal", "PillButton", _box(Color(0.06, 0.14, 0.10, 0.9), 16, Color("2f6b50"), 1))
	t.set_stylebox("hover", "PillButton", _box(Color(0.12, 0.22, 0.16), 16, Color("2f6b50"), 1))
	t.set_stylebox("pressed", "PillButton", _box(Color(0.12, 0.22, 0.16), 16, Color("2f6b50"), 1))
	t.set_color("font_color", "PillButton", COL_CREAM)
	t.set_color("font_hover_color", "PillButton", COL_CREAM)
	t.set_color("font_pressed_color", "PillButton", COL_CREAM)
	t.set_font_size("font_size", "PillButton", 13)

	# Header icon buttons (undo, menu): flat, only an icon.
	t.set_type_variation("IconButton", "Button")
	t.set_stylebox("normal", "IconButton", _box(Color.TRANSPARENT, 10))
	t.set_stylebox("hover", "IconButton", _box(Color(1, 1, 1, 0.10), 10))
	t.set_stylebox("pressed", "IconButton", _box(Color(1, 1, 1, 0.18), 10))
	t.set_stylebox("disabled", "IconButton", _box(Color.TRANSPARENT, 10))
	t.set_color("font_color", "IconButton", COL_MUTED)
	t.set_color("font_hover_color", "IconButton", COL_CREAM)
	t.set_color("font_pressed_color", "IconButton", COL_CREAM)
	t.set_color("font_disabled_color", "IconButton", Color(0.35, 0.42, 0.37))
	t.set_font_size("font_size", "IconButton", 26)

	# Side panels of the game screen: soft translucent cards.
	t.set_type_variation("SideCard", "PanelContainer")
	var card := _box(Color(0.03, 0.08, 0.05, 0.72), 14, Color(1, 1, 1, 0.06), 1)
	card.set_content_margin_all(14)
	t.set_stylebox("panel", "SideCard", card)

	# Sliders (volume).
	var track := _box(Color(0.05, 0.11, 0.07), 5, Color("2f6b50"), 1)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	var filled := _box(COL_ORANGE, 5)
	filled.content_margin_top = 5
	filled.content_margin_bottom = 5
	t.set_stylebox("grabber_area", "HSlider", filled)
	var filled_hi := _box(COL_ORANGE_LIGHT, 5)
	filled_hi.content_margin_top = 5
	filled_hi.content_margin_bottom = 5
	t.set_stylebox("grabber_area_highlight", "HSlider", filled_hi)
	t.set_icon("grabber", "HSlider", _dot_icon(COL_CREAM, 11))
	t.set_icon("grabber_highlight", "HSlider", _dot_icon(Color.WHITE, 12))
	t.set_icon("grabber_disabled", "HSlider", _dot_icon(Color(0.5, 0.55, 0.52), 11))
	return t
