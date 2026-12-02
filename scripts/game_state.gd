extends Node
## Autoload "GameState": lives, coins, progress and saving.
## Registered in project.godot under [autoload].

signal changed

const Levels = preload("res://levels/levels.gd")

const SAVE_PATH := "user://sokoban_save.cfg"
const SAVE_VERSION := 2     # v2 = time-aware star ratings

const START_LIVES := 3
const MAX_LIVES := 5
const START_COINS := 10     # gift when a new game starts (level 1)
const LIFE_COST := 5        # coins per life
const LEVEL_REWARD := 5     # coins for clearing a level the first time

# --- Star system -----------------------------------------------------------
const BLOCK_SIZE := 10          # a star check happens after every 10th level
const STARS_PER_LEVEL := 3      # maximum stars per level

var lives := START_LIVES
var coins := START_COINS
var unlocked := 0           # highest level index the player may open
var current_level := 0      # where "Continue" resumes
var cleared: Array = []     # level indexes already cleared (reward given once)
var best_scores: Dictionary = {} # level index string -> {"moves": int, "time": float, "stars": int}

## Where the Back button of the level-select screen returns to.
var level_select_return := "res://scenes/home.tscn"

## Level select and world select remember which world was open.
var selected_world := 0

## Where the Back button of the world-select screen returns to.
var world_select_return := "res://scenes/home.tscn"

## Temporary walkthrough navigation modes. These are never written to the save file.
var walkthrough_mode := false
var admin_play_level := false
var walkthrough_level := 0

## Progress inside multi-floor levels: "level index" -> {"floor": next floor, "moves": int, "time": float}
var floor_progress: Dictionary = {}

## Worlds whose introduction pop-up was already shown (world index ints).
var seen_world_intros: Array = []


func _ready() -> void:
	load_game()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	lives = START_LIVES
	coins = START_COINS
	unlocked = 0
	current_level = 0
	selected_world = 0
	cleared = []
	best_scores = {}
	floor_progress = {}
	seen_world_intros = []
	save_game()
	changed.emit()


func get_floor_progress(index: int) -> Dictionary:
	return floor_progress.get(str(index), {})


func set_floor_progress(index: int, next_floor: int, moves: int, seconds: float) -> void:
	floor_progress[str(index)] = {"floor": next_floor, "moves": moves, "time": seconds}
	save_game()


func clear_floor_progress(index: int) -> void:
	if floor_progress.erase(str(index)):
		save_game()


# ---------------------------------------------------------------- worlds

func world_count() -> int:
	return Levels.WORLDS.size()


func world_level_count(world: int) -> int:
	return Levels.world_last(world) - Levels.world_first(world) + 1


func world_stars(world: int) -> int:
	var total := 0
	for index in range(Levels.world_first(world), Levels.world_last(world) + 1):
		total += get_best_stars(index)
	return total


func world_max_stars(world: int) -> int:
	return world_level_count(world) * STARS_PER_LEVEL


func world_cleared(world: int) -> int:
	var count := 0
	for index in range(Levels.world_first(world), Levels.world_last(world) + 1):
		if cleared.has(index):
			count += 1
	return count


func is_world_unlocked(world: int) -> bool:
	return is_level_unlocked(Levels.world_first(world))


func set_current_level(index: int) -> void:
	current_level = index
	save_game()


func lose_life() -> void:
	lives = maxi(lives - 1, 0)
	save_game()
	changed.emit()


func can_buy_life() -> bool:
	return lives < MAX_LIVES and coins >= LIFE_COST


func buy_life_with_coins() -> bool:
	if not can_buy_life():
		return false
	coins -= LIFE_COST
	lives += 1
	save_game()
	changed.emit()
	return true


func add_coins(amount: int) -> void:
	coins += amount
	save_game()
	changed.emit()


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- stars

func level_count() -> int:
	return Levels.DATA.size()


## 3 stars = both standards met, 2 = one met, 1 = neither met.
func calculate_stars(index: int, moves: int, seconds: float) -> int:
	var data: Dictionary = Levels.DATA[index]
	var move_goal: int = int(data.get("moves", data.get("par", 20)))
	var time_goal: float = float(data.get("time", 120))
	var met := 0
	if moves <= move_goal:
		met += 1
	if seconds <= time_goal:
		met += 1
	return 1 + met


func get_best_stars(index: int) -> int:
	var score: Dictionary = best_scores.get(str(index), {})
	return int(score.get("stars", 0))


func get_best_moves(index: int) -> int:
	var score: Dictionary = best_scores.get(str(index), {})
	return int(score.get("moves", 0))


func get_best_time(index: int) -> float:
	var score: Dictionary = best_scores.get(str(index), {})
	return float(score.get("time", 0.0))


## Only the best rating of each level counts, so replays never add duplicates.
func total_stars() -> int:
	var total := 0
	for index in level_count():
		total += get_best_stars(index)
	return total


func max_stars() -> int:
	return level_count() * STARS_PER_LEVEL


func is_cleared(index: int) -> bool:
	return cleared.has(index)


func cleared_count() -> int:
	var count := 0
	for index in level_count():
		if cleared.has(index):
			count += 1
	return count


## The last level of every world is the checkpoint: the next world opens only
## when EVERY level of the current world has 3 stars.
func is_milestone(index: int) -> bool:
	return index == Levels.world_last(Levels.world_of(index))


## Stars needed in the world of level `index` (3 per level).
func milestone_requirement(index: int) -> int:
	return world_max_stars(Levels.world_of(index))


func is_world_perfect(world: int) -> bool:
	return world_stars(world) >= world_max_stars(world)


func world_intro_seen(world: int) -> bool:
	return seen_world_intros.has(world)


func mark_world_intro_seen(world: int) -> void:
	if not seen_world_intros.has(world):
		seen_world_intros.append(world)
		save_game()


## Highest level index the player may play right now (derived from clears and stars).
func compute_unlocked() -> int:
	var reach := 0
	while reach + 1 < level_count():
		if not cleared.has(reach):
			break
		if is_milestone(reach) and not is_world_perfect(Levels.world_of(reach)):
			break
		reach += 1
	return reach


func is_level_unlocked(index: int) -> bool:
	return index <= unlocked


func is_game_complete() -> bool:
	var last := level_count() - 1
	return cleared.has(last) and is_world_perfect(Levels.world_of(last))


## Info for the star checkpoint of the world the player is in (counts that world only).
## Returns {milestone_level, required, have, needed, unlocks_level, is_final, complete}
func next_checkpoint() -> Dictionary:
	var last := level_count() - 1
	var w := Levels.world_of(mini(unlocked, last))
	var milestone := Levels.world_last(w)
	var required := world_max_stars(w)
	var have := world_stars(w)
	return {
		"milestone_level": milestone + 1,
		"required": required,
		"have": have,
		"needed": maxi(required - have, 0),
		"unlocks_level": milestone + 2,
		"is_final": milestone >= last,
		"world": w,
		"complete": is_game_complete()
	}


## Short message shown when the player tries to open a locked level ("" if unlocked).
func lock_reason(index: int) -> String:
	if index <= unlocked:
		return ""
	if not cleared.has(unlocked):
		return "Finish Level %d first." % (unlocked + 1)
	if is_milestone(unlocked):
		var w := Levels.world_of(unlocked)
		if not is_world_perfect(w):
			var needed := world_max_stars(w) - world_stars(w)
			return "Earn 3 stars on every level of World %d to unlock World %d (%d more star%s). Replay your 1- and 2-star levels." % [
				w + 1, w + 2, needed, "" if needed == 1 else "s"
			]
	return "Finish Level %d first." % (unlocked + 1)


## Records a finished level. Returns a dictionary describing what happened:
## reward, stars (this run), best_stars, stars_gained, total_stars,
## newly_unlocked (level number or 0), blocked (bool), needed, required, complete
func submit_result(index: int, moves: int, seconds: float, stars: int, update_current_level: bool = true) -> Dictionary:
	var unlocked_before := unlocked
	var earned_stars := clampi(stars, 0, STARS_PER_LEVEL)
	var key := str(index)
	var record: Dictionary = best_scores.get(key, {})
	var old_stars := clampi(int(record.get("stars", 0)), 0, STARS_PER_LEVEL)

	record["stars"] = maxi(old_stars, earned_stars)
	record["moves"] = mini(int(record.get("moves", 999999)), moves)
	record["time"] = minf(float(record.get("time", 999999.0)), seconds)
	best_scores[key] = record

	var reward := 0
	if not cleared.has(index):
		cleared.append(index)
		reward = LEVEL_REWARD
		coins += reward

	floor_progress.erase(str(index))
	unlocked = compute_unlocked()
	if update_current_level:
		current_level = mini(index + 1, unlocked)
		selected_world = Levels.world_of(clampi(current_level, 0, level_count() - 1))

	var blocked := false
	var needed := 0
	var required := 0
	if is_milestone(index):
		required = milestone_requirement(index)
		needed = maxi(required - world_stars(Levels.world_of(index)), 0)
		blocked = needed > 0

	save_game()
	changed.emit()

	return {
		"reward": reward,
		"stars": earned_stars,
		"best_stars": int(record["stars"]),
		"stars_gained": maxi(int(record["stars"]) - old_stars, 0),
		"total_stars": total_stars(),
		"world_stars": world_stars(Levels.world_of(index)),
		"newly_unlocked": (unlocked + 1) if unlocked > unlocked_before else 0,
		"blocked": blocked,
		"needed": needed,
		"required": required,
		"complete": is_game_complete()
	}


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "lives", lives)
	cfg.set_value("save", "coins", coins)
	cfg.set_value("save", "unlocked", unlocked)
	cfg.set_value("save", "current_level", current_level)
	cfg.set_value("save", "cleared", cleared)
	cfg.set_value("save", "best_scores", best_scores)
	cfg.set_value("save", "floor_progress", floor_progress)
	cfg.set_value("save", "seen_world_intros", seen_world_intros)
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	lives = cfg.get_value("save", "lives", START_LIVES)
	coins = cfg.get_value("save", "coins", START_COINS)
	unlocked = cfg.get_value("save", "unlocked", 0)
	current_level = cfg.get_value("save", "current_level", 0)
	cleared = cfg.get_value("save", "cleared", [])
	best_scores = cfg.get_value("save", "best_scores", {})
	floor_progress = cfg.get_value("save", "floor_progress", {})
	seen_world_intros = cfg.get_value("save", "seen_world_intros", [])
	# Saves from before this field existed: worlds already entered count as seen.
	if not cfg.has_section_key("save", "seen_world_intros"):
		for lv in cleared:
			var w: int = Levels.world_of(int(lv))
			if not seen_world_intros.has(w):
				seen_world_intros.append(w)

	# Older saves rated stars by moves only. The rules now include time,
	# so those ratings are dropped and re-earned (coins and clears are kept).
	if int(cfg.get_value("save", "version", 1)) < SAVE_VERSION:
		best_scores = {}

	unlocked = compute_unlocked()
	selected_world = Levels.world_of(clampi(current_level, 0, level_count() - 1))
