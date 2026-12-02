extends RefCounted
## Rules engine for ONE floor of a Gridlock level.
## These rules are an exact mirror of the solver that verified every level, so every
## shipped level is solvable with them. It holds only game state: no nodes, no drawing.
##
## Tiles: # wall, ~ cracked tile, ^ v < > one-way doors, L lava, 1 2 3 portals,
##        I inverted-control tile, X stairs (closed until the floor is solved).

const NONE := Vector2i(-1, -1)
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const CRATE_COLORS := {"r": 1, "g": 2, "b": 3, "y": 4}
const TARGET_COLORS := {"R": 1, "G": 2, "B": 3, "Y": 4}

var width := 0
var height := 0
var tiles := {}          # Vector2i -> String (static tile; unknown cells count as walls)
var holes := {}          # Vector2i -> true (cracked tiles that collapsed)
var targets := {}        # Vector2i -> int color (0 = any crate)
var partner := {}        # Vector2i -> Vector2i (portal twin)
var crates: Array[Vector2i] = []
var crate_colors: Array[int] = []
var players: Array[Vector2i] = []
var enemy := NONE
var enemy_counter := 0
var exit_cell := NONE
var has_exit := false
var move_limit := 0      # 0 = no limit
var moves := 0
var spawn_players: Array[Vector2i] = []


## Builds the floor from map rows. `limit` is the move limit (0 = none).
func setup(rows: Array, limit: int = 0) -> void:
	tiles.clear()
	holes.clear()
	targets.clear()
	partner.clear()
	crates.clear()
	crate_colors.clear()
	players.clear()
	enemy = NONE
	enemy_counter = 0
	exit_cell = NONE
	has_exit = false
	move_limit = limit
	moves = 0

	height = rows.size()
	width = 0
	for row_text in rows:
		width = maxi(width, String(row_text).length())

	var portals := {}
	var player_one := NONE
	var player_two := NONE
	for y in height:
		var line: String = rows[y]
		for x in line.length():
			var cell := Vector2i(x, y)
			var ch := line[x]
			match ch:
				"#":
					tiles[cell] = "#"
				" ":
					tiles[cell] = " "
				".":
					tiles[cell] = " "
					targets[cell] = 0
				"$":
					tiles[cell] = " "
					crates.append(cell)
					crate_colors.append(0)
				"*":
					tiles[cell] = " "
					targets[cell] = 0
					crates.append(cell)
					crate_colors.append(0)
				"@":
					tiles[cell] = " "
					player_one = cell
				"+":
					tiles[cell] = " "
					targets[cell] = 0
					player_one = cell
				"&":
					tiles[cell] = " "
					player_two = cell
				"E":
					tiles[cell] = " "
					enemy = cell
				"r", "g", "b", "y":
					tiles[cell] = " "
					crates.append(cell)
					crate_colors.append(CRATE_COLORS[ch])
				"R", "G", "B", "Y":
					tiles[cell] = " "
					targets[cell] = TARGET_COLORS[ch]
				"1", "2", "3":
					tiles[cell] = ch
					if not portals.has(ch):
						portals[ch] = []
					portals[ch].append(cell)
				"X":
					tiles[cell] = "X"
					exit_cell = cell
					has_exit = true
				"~", "^", "v", "<", ">", "L", "I":
					tiles[cell] = ch
				_:
					tiles[cell] = " "

	for key in portals:
		var pair: Array = portals[key]
		if pair.size() == 2:
			partner[pair[0]] = pair[1]
			partner[pair[1]] = pair[0]

	players.append(player_one)
	if player_two != NONE:
		players.append(player_two)
	spawn_players = players.duplicate()


# ---------------------------------------------------------------- queries

func tile_at(cell: Vector2i) -> String:
	return tiles.get(cell, "#")


func is_hole(cell: Vector2i) -> bool:
	return holes.has(cell)


func crate_index_at(cell: Vector2i) -> int:
	return crates.find(cell)


func is_door(tile: String) -> bool:
	return tile == "^" or tile == "v" or tile == "<" or tile == ">"


func door_direction(tile: String) -> Vector2i:
	match tile:
		"^":
			return Vector2i.UP
		"v":
			return Vector2i.DOWN
		"<":
			return Vector2i.LEFT
	return Vector2i.RIGHT


func is_portal(tile: String) -> bool:
	return tile == "1" or tile == "2" or tile == "3"


func is_solved() -> bool:
	for cell in targets:
		var index := crates.find(cell)
		if index < 0:
			return false
		var wanted: int = targets[cell]
		if wanted != 0 and crate_colors[index] != wanted:
			return false
	return true


func stairs_open() -> bool:
	return has_exit and is_solved()


func is_complete() -> bool:
	if has_exit:
		for p in players:
			if p == exit_cell and is_solved():
				return true
		return false
	return is_solved()


func is_inverted(who: int) -> bool:
	return who >= 0 and who < players.size() and tile_at(players[who]) == "I"


func crates_on_target() -> int:
	var count := 0
	for cell in targets:
		var index := crates.find(cell)
		if index >= 0 and (int(targets[cell]) == 0 or crate_colors[index] == int(targets[cell])):
			count += 1
	return count


func moves_left() -> int:
	if move_limit <= 0:
		return -1
	return maxi(move_limit - moves, 0)


# ---------------------------------------------------------------- state

func snapshot() -> Dictionary:
	return {
		"holes": holes.duplicate(),
		"crates": crates.duplicate(),
		"colors": crate_colors.duplicate(),
		"players": players.duplicate(),
		"enemy": enemy,
		"counter": enemy_counter,
		"moves": moves
	}


func restore(snap: Dictionary) -> void:
	holes = snap["holes"].duplicate()
	crates.assign(snap["crates"])
	crate_colors.assign(snap["colors"])
	players.assign(snap["players"])
	enemy = snap["enemy"]
	enemy_counter = snap["counter"]
	moves = snap["moves"]


# ---------------------------------------------------------------- moving

## Tries to move hero `who` one step in the real direction `d` (any inversion is
## applied by the caller). Nothing changes when the move is not allowed.
## Result keys: ok, reason, pushed, crate, destroyed, crate_teleported, teleported,
##   from, to, crumbled, complete, caught, enemy_moved, dead
func try_move(who: int, d: Vector2i) -> Dictionary:
	var result := {
		"ok": false, "reason": "", "pushed": false, "crate": -1, "destroyed": false,
		"crate_teleported": false, "teleported": false, "from": NONE, "to": NONE,
		"crumbled": NONE, "complete": false, "caught": false, "enemy_moved": false, "dead": false
	}
	if who < 0 or who >= players.size():
		return result

	var p: Vector2i = players[who]
	var other := NONE
	if players.size() > 1:
		other = players[1 - who]

	var dest := p + d
	var tile_p := tile_at(p)
	var tile_d := tile_at(dest)

	if is_door(tile_p) and door_direction(tile_p) != d:
		result["reason"] = "door"
		return result
	if tile_d == "#" or is_hole(dest):
		return result
	if tile_d == "L":
		result["reason"] = "lava"
		return result
	if tile_d == "X" and not is_solved():
		result["reason"] = "stairs"
		return result
	if is_door(tile_d) and door_direction(tile_d) != d:
		result["reason"] = "door"
		return result
	if dest == other:
		result["reason"] = "hero"
		return result

	var caught := dest == enemy
	var crate_index := crate_index_at(dest)
	var pushed := false
	var destroyed := false
	var crate_teleported := false
	var crate_goal := NONE

	if crate_index >= 0:
		var behind := dest + d
		var tile_c := tile_at(behind)
		if tile_c == "#" or tile_c == "X" or is_hole(behind):
			return result
		if crate_index_at(behind) >= 0 or behind == other or behind == enemy or behind == p:
			return result
		if is_door(tile_c) and door_direction(tile_c) != d:
			result["reason"] = "door"
			return result
		if tile_c == "L":
			destroyed = true
		elif is_portal(tile_c):
			var twin: Vector2i = partner.get(behind, NONE)
			if twin == NONE:
				return result
			if crate_index_at(twin) >= 0 or twin == other or twin == enemy or twin == p:
				return result
			crate_goal = twin
			crate_teleported = true
		else:
			crate_goal = behind
		pushed = true

	var new_p := dest
	var teleported := false
	if not pushed and is_portal(tile_d):
		var twin2: Vector2i = partner.get(dest, NONE)
		if twin2 == NONE:
			return result
		if crate_index_at(twin2) >= 0 or twin2 == other or twin2 == enemy:
			return result
		new_p = twin2
		teleported = true

	# ---- the move is legal: apply it
	if pushed:
		result["crate"] = crate_index
		if destroyed:
			crates.remove_at(crate_index)
			crate_colors.remove_at(crate_index)
		else:
			crates[crate_index] = crate_goal
	if tile_p == "~":
		holes[p] = true
		result["crumbled"] = p
	players[who] = new_p
	moves += 1

	result["ok"] = true
	result["pushed"] = pushed
	result["destroyed"] = destroyed
	result["crate_teleported"] = crate_teleported
	result["teleported"] = teleported
	result["from"] = p
	result["to"] = new_p

	if is_complete():
		result["complete"] = true
		return result

	if crates.size() < targets.size():
		result["dead"] = true
		return result

	if enemy != NONE:
		if caught:
			result["caught"] = true
			return result
		enemy_counter += 1
		if enemy_counter % 2 == 0:
			var before := enemy
			if _enemy_step():
				result["caught"] = true
			result["enemy_moved"] = enemy != before
	return result


## Grab mode: pulls the crate directly behind hero `who` as they step in direction
## `d` (so the crate follows into the cell the hero just left). Returns the same
## result shape as try_move (with "pushed" set true) so existing animation code
## can be reused unchanged. Fails with reason "no_crate" if nothing is behind you.
func try_pull(who: int, d: Vector2i) -> Dictionary:
	var result := {
		"ok": false, "reason": "", "pushed": false, "crate": -1, "destroyed": false,
		"crate_teleported": false, "teleported": false, "from": NONE, "to": NONE,
		"crumbled": NONE, "complete": false, "caught": false, "enemy_moved": false, "dead": false
	}
	if who < 0 or who >= players.size():
		return result

	var p: Vector2i = players[who]
	var other := NONE
	if players.size() > 1:
		other = players[1 - who]

	var dest := p + d
	var behind := p - d
	var tile_p := tile_at(p)
	var tile_d := tile_at(dest)

	if is_door(tile_p) and door_direction(tile_p) != d:
		result["reason"] = "door"
		return result
	if tile_d == "#" or is_hole(dest) or tile_d == "L" or is_portal(tile_d):
		return result
	if tile_d == "X" and not is_solved():
		result["reason"] = "stairs"
		return result
	if is_door(tile_d) and door_direction(tile_d) != d:
		result["reason"] = "door"
		return result
	if dest == other or dest == enemy or crate_index_at(dest) >= 0:
		return result

	var crate_index := crate_index_at(behind)
	if crate_index < 0:
		result["reason"] = "no_crate"
		return result

	result["crate"] = crate_index
	crates[crate_index] = p
	if tile_p == "~":
		holes[p] = true
		result["crumbled"] = p
	players[who] = dest
	moves += 1

	result["ok"] = true
	result["pushed"] = true
	result["from"] = p
	result["to"] = dest

	if is_complete():
		result["complete"] = true
		return result
	if crates.size() < targets.size():
		result["dead"] = true
		return result
	if enemy != NONE:
		var caught := dest == enemy
		if caught:
			result["caught"] = true
			return result
		enemy_counter += 1
		if enemy_counter % 2 == 0:
			var before := enemy
			if _enemy_step():
				result["caught"] = true
			result["enemy_moved"] = enemy != before
	return result


## The chaser walks one step toward the nearest hero. Returns true if it caught one.
func _enemy_step() -> bool:
	var dist := {}
	var queue: Array[Vector2i] = []
	for p in players:
		dist[p] = 0
		queue.append(p)

	var solved_now := is_solved()
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var next: Vector2i = cur + d
			if dist.has(next):
				continue
			var t := tile_at(next)
			if t == "#" or t == "L" or is_hole(next) or crates.has(next):
				continue
			if t == "X" and not solved_now:
				continue
			dist[next] = int(dist[cur]) + 1
			queue.append(next)

	if not dist.has(enemy):
		return false
	var current: int = dist[enemy]
	if current <= 0:
		return current == 0
	for d in DIRS:
		var step: Vector2i = enemy + d
		if dist.has(step) and int(dist[step]) < current:
			enemy = step
			return players.has(step)
	return false
