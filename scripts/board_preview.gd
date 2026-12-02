@tool
extends Node2D

const Levels = preload("res://levels/levels.gd")

const TILE_SIZE := 64
const SRC_FLOOR := 0
const SRC_WALL := 1
const SRC_TARGET := 2

const TEX_FLOOR: Texture2D = preload("res://assets/floor.png")
const TEX_WALL: Texture2D = preload("res://assets/wall.png")
const TEX_TARGET: Texture2D = preload("res://assets/target.png")
const TEX_CRATE: Texture2D = preload("res://assets/crate.png")
const TEX_CRATE_DONE: Texture2D = preload("res://assets/crate_done.png")

var _preview_map_key := ""


func _ready() -> void:
	if not Engine.is_editor_hint():
		return

	_refresh_preview()
	set_process(true)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return

	_refresh_preview()
	_fit_preview()


func _refresh_preview() -> void:
	if Levels.DATA.is_empty():
		return

	var rows: Array = Levels.DATA[0]["map"]
	var map_key := str(rows)
	if map_key == _preview_map_key:
		return

	var terrain := get_node_or_null("Terrain") as TileMapLayer
	var targets_layer := get_node_or_null("Targets") as TileMapLayer
	var crates_root := get_node_or_null("Crates") as Node2D
	if terrain == null or targets_layer == null or crates_root == null:
		return
	_preview_map_key = map_key

	var tileset := _build_tileset()
	terrain.tile_set = tileset
	targets_layer.tile_set = tileset
	terrain.clear()
	targets_layer.clear()

	for child in crates_root.get_children():
		if child.name == "EditorPreviewCrate":
			crates_root.remove_child(child)
			child.free()

	var walls: Array[Vector2i] = []
	var targets: Array[Vector2i] = []
	var crates: Array[Vector2i] = []
	var player_position := Vector2i.ZERO
	var width := 0

	for row in rows:
		width = maxi(width, String(row).length())

	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			var cell := Vector2i(x, y)
			match line[x]:
				"#":
					walls.append(cell)
				".":
					targets.append(cell)
				"$":
					crates.append(cell)
				"@":
					player_position = cell
				"*":
					targets.append(cell)
					crates.append(cell)
				"+":
					targets.append(cell)
					player_position = cell

	var floors := _find_floors(player_position, walls, Vector2i(width, rows.size()))
	for cell in floors:
		terrain.set_cell(cell, SRC_FLOOR, Vector2i.ZERO)
	for cell in walls:
		terrain.set_cell(cell, SRC_WALL, Vector2i.ZERO)
	for cell in targets:
		targets_layer.set_cell(cell, SRC_TARGET, Vector2i.ZERO)

	for cell in crates:
		var sprite := Sprite2D.new()
		sprite.name = "EditorPreviewCrate"
		sprite.texture = TEX_CRATE_DONE if cell in targets else TEX_CRATE
		sprite.centered = false
		sprite.position = Vector2(cell * TILE_SIZE)
		crates_root.add_child(sprite)

	var player := get_node_or_null("Player") as Node2D
	if player:
		player.position = Vector2(player_position * TILE_SIZE)


func _find_floors(start: Vector2i, walls: Array[Vector2i], bounds: Vector2i) -> Array[Vector2i]:
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var floors: Array[Vector2i] = []

	while not queue.is_empty():
		var current: Vector2i = queue.pop_back()
		floors.append(current)

		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = current + direction
			if seen.has(next) or next in walls:
				continue
			if next.x < 0 or next.y < 0 or next.x >= bounds.x or next.y >= bounds.y:
				continue
			seen[next] = true
			queue.append(next)

	return floors


func _build_tileset() -> TileSet:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for texture in [TEX_FLOOR, TEX_WALL, TEX_TARGET]:
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
		source.create_tile(Vector2i.ZERO)
		tileset.add_source(source)

	return tileset


func _fit_preview() -> void:
	if Levels.DATA.is_empty():
		return

	var game_area := get_parent() as Control
	if game_area == null:
		return

	var area := game_area.size
	if area.x <= 0.0 or area.y <= 0.0:
		area = Vector2(
			float(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)),
			float(ProjectSettings.get_setting("display/window/size/viewport_height", 720)) - 76.0
		)

	var rows: Array = Levels.DATA[0]["map"]
	var width := 0
	for row in rows:
		width = maxi(width, String(row).length())

	var map_px := Vector2(width * TILE_SIZE, rows.size() * TILE_SIZE)
	if map_px.x <= 0.0 or map_px.y <= 0.0:
		return

	var margin := 32.0
	var scale_factor := minf(
		(area.x - margin * 2.0) / map_px.x,
		(area.y - margin * 2.0) / map_px.y
	)
	scale_factor = clampf(scale_factor, 0.2, 1.5)
	scale = Vector2.ONE * scale_factor
	position = (area - map_px * scale_factor) / 2.0
