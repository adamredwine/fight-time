extends Node

## Autoload: GameState
##
## Single source of truth for all persistent game data. Nothing else reads
## or writes save files. SceneCoordinator and scene scripts read/write this;
## they never touch the filesystem directly.

# ---------------------------------------------------------------------------
# Persistent state
# ---------------------------------------------------------------------------

var player_data: FighterData
var gym_data: GymData
var current_season_path: String = ""
var current_season: SeasonData
var current_season_number: int = 0
var completed_fight_ids: Array[String] = []
var season_wins: int = 0
var season_losses: int = 0
var season_money_earned: int = 0
var narrative_flags: Dictionary = {}
var tutorial_step: int = 0

# ---------------------------------------------------------------------------
# Transient state (not saved)
# ---------------------------------------------------------------------------

var current_fight_record: FightRecord
var last_fight_won: bool = false

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

const SAVE_PATH        := "user://savegame.json"
const PLAYER_DATA_PATH := "res://data/fighters/fighter_player.tres"

const SLOPPY_MOVES = [
	"Sloppy Punch", "Sloppy High Block", "Sloppy Mid Block", "Sloppy Low Block", "Sloppy Low Kick"
]
const BASIC_MOVES = [
	"Jab", "Hook", "Body Blow", "Leg Kick", "Guard High", "Guard Mid", "Guard Low"
]

# ---------------------------------------------------------------------------
# Money formatting
# ---------------------------------------------------------------------------

## Formats a cents integer as a dollar string. e.g. 8755 -> "$87.55".
## Use this everywhere money is displayed so the format is consistent.
static func format_money(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]

# ---------------------------------------------------------------------------
# Initialisation
# ---------------------------------------------------------------------------

func initialize_new_game() -> void:
	player_data              = load(PLAYER_DATA_PATH)
	player_data.moves_folder = "res://data/moves/boxing"
	player_data.unlocked_move_names.clear()
	for move_name in SLOPPY_MOVES:
		player_data.unlocked_move_names.append(move_name)
	gym_data              = GymData.new()
	gym_data.gym_name     = "My Gym"
	gym_data.money        = randi_range(5000, 9999)   # $50.00 – $99.99 in cents
	gym_data.inventory    = []
	completed_fight_ids   = []
	season_wins           = 0
	season_losses         = 0
	season_money_earned   = 0
	current_season_number = 0
	narrative_flags       = {}
	tutorial_step         = 0
	current_season_path   = ""
	current_season        = null
	current_fight_record  = null
	last_fight_won        = false


func unlock_basic_moves() -> void:
	player_data.unlocked_move_names.clear()
	for move_name in BASIC_MOVES:
		player_data.unlocked_move_names.append(move_name)

# ---------------------------------------------------------------------------
# Flag helpers
# ---------------------------------------------------------------------------

func set_flag(flag: String) -> void:
	narrative_flags[flag] = true

func has_flag(flag: String) -> bool:
	return narrative_flags.get(flag, false)

# ---------------------------------------------------------------------------
# Fight tracking
# ---------------------------------------------------------------------------

func mark_fight_completed(record: FightRecord) -> void:
	if record.fight_id != "" and not completed_fight_ids.has(record.fight_id):
		completed_fight_ids.append(record.fight_id)
	for flag in record.flags_on_completion:
		set_flag(flag)

## amount is in cents.
func add_money(amount: int) -> void:
	gym_data.money      += amount
	season_money_earned += amount

# ---------------------------------------------------------------------------
# Season management
# ---------------------------------------------------------------------------

func load_season(path: String) -> void:
	current_season_path = path
	current_season      = load(path) as SeasonData

func get_available_fights() -> Array[FightRecord]:
	if current_season == null:
		return []
	var available: Array[FightRecord] = []
	for record in current_season.fight_pool:
		if completed_fight_ids.has(record.fight_id):
			continue
		var eligible := true
		for flag in record.required_flags:
			if not has_flag(flag):
				eligible = false
				break
		if eligible:
			available.append(record)
	return available

func check_season_end() -> bool:
	if current_season == null:
		return false
	if current_season.end_on_fight_count > 0:
		if completed_fight_ids.size() >= current_season.end_on_fight_count:
			return true
	for fid in current_season.end_on_required_fight_ids:
		if completed_fight_ids.has(fid):
			return true
	for flag in current_season.end_on_flags:
		if has_flag(flag):
			return true
	return false

# ---------------------------------------------------------------------------
# Generated season serialisation
# ---------------------------------------------------------------------------

func serialize_generated_season() -> Dictionary:
	if current_season == null:
		return {}
	var pool_data: Array = []
	for record: FightRecord in current_season.fight_pool:
		var entry: Dictionary = {
			"display_name":        record.display_name,
			"description":         record.description,
			"fight_id":            record.fight_id,
			"money_reward":        record.money_reward,
			"is_required":         record.is_required,
			"is_tournament":       record.is_tournament,
			"flags_on_completion": Array(record.flags_on_completion),
			"required_flags":      Array(record.required_flags),
			"background_image":    record.battle_data.background_image if record.battle_data != null else "",
		}
		if record.battle_data != null and record.battle_data.opponent != null:
			var opp: FighterData = record.battle_data.opponent
			entry["opponent"] = {
				"fighter_name":         opp.fighter_name,
				"max_health":           opp.max_health,
				"max_stamina":          opp.max_stamina,
				"queue_size":           opp.queue_size,
				"randomness_reduction": opp.randomness_reduction,
				"reflex_level":         opp.reflex_level,
				"aggression":           opp.aggression,
				"perception":           opp.perception,
				"moves_folder":         opp.moves_folder,
			}
		pool_data.append(entry)
	return {
		"season_name":               current_season.season_name,
		"end_on_required_fight_ids": Array(current_season.end_on_required_fight_ids),
		"fight_pool":                pool_data,
	}


func load_generated_season(data: Dictionary) -> void:
	var season      := SeasonData.new()
	season.season_name = data.get("season_name", "Season")
	season.end_on_required_fight_ids.assign(data.get("end_on_required_fight_ids", []))

	for entry: Dictionary in data.get("fight_pool", []):
		var record             := FightRecord.new()
		record.display_name     = entry.get("display_name", "")
		record.description      = entry.get("description", "")
		record.fight_id         = entry.get("fight_id", "")
		record.money_reward     = entry.get("money_reward", 0)
		record.is_required      = entry.get("is_required", false)
		record.is_tournament    = entry.get("is_tournament", false)
		record.flags_on_completion.assign(entry.get("flags_on_completion", []))
		record.required_flags.assign(entry.get("required_flags", []))

		var opp_dict: Dictionary = entry.get("opponent", {})
		if not opp_dict.is_empty():
			var opp                    := FighterData.new()
			opp.fighter_name            = opp_dict.get("fighter_name", "Fighter")
			opp.max_health              = opp_dict.get("max_health", 100.0)
			opp.max_stamina             = opp_dict.get("max_stamina", 100.0)
			opp.queue_size              = opp_dict.get("queue_size", 1)
			opp.randomness_reduction    = opp_dict.get("randomness_reduction", 0.0)
			opp.reflex_level            = opp_dict.get("reflex_level", 0)
			opp.aggression              = opp_dict.get("aggression", 0.5)
			opp.perception              = opp_dict.get("perception", 0.0)
			opp.moves_folder            = opp_dict.get("moves_folder", "")
			var bd                     := BattleData.new()
			bd.opponent                 = opp
			bd.background_image         = entry.get("background_image", "")
			record.battle_data          = bd

		season.fight_pool.append(record)

	current_season      = season
	current_season_path = "generated"

# ---------------------------------------------------------------------------
# Save / Load
# ---------------------------------------------------------------------------

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save() -> void:
	var data: Dictionary = {
		"gym_name":               gym_data.gym_name,
		"money":                  gym_data.money,
		"inventory":              Array(gym_data.inventory),
		"facilities":             gym_data.facilities,
		"completed_fight_ids":    completed_fight_ids,
		"season_wins":            season_wins,
		"season_losses":          season_losses,
		"season_money_earned":    season_money_earned,
		"current_season_number":  current_season_number,
		"narrative_flags":        narrative_flags,
		"current_season_path":    current_season_path,
		"tutorial_step":          tutorial_step,
		"player_unlocked_moves":  Array(player_data.unlocked_move_names),
	}
	if current_season_path == "generated" and current_season != null:
		data["generated_season"] = serialize_generated_season()

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GameState.save: could not open save file for writing")
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("GameState.load_save: could not open save file for reading")
		return false
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("GameState.load_save: save file JSON is corrupt")
		return false
	var data: Dictionary = json.get_data()

	player_data              = load(PLAYER_DATA_PATH)
	player_data.moves_folder = "res://data/moves/boxing"
	var saved_moves: Array   = data.get("player_unlocked_moves", SLOPPY_MOVES)
	player_data.unlocked_move_names.clear()
	for move_name in saved_moves:
		player_data.unlocked_move_names.append(str(move_name))

	gym_data              = GymData.new()
	gym_data.gym_name     = data.get("gym_name", "My Gym")
	gym_data.money        = data.get("money", 0)
	gym_data.facilities   = data.get("facilities", {})
	var saved_inv: Array  = data.get("inventory", [])
	gym_data.inventory.clear()
	for id in saved_inv:
		gym_data.inventory.append(str(id))

	completed_fight_ids   = data.get("completed_fight_ids", [])
	season_wins           = data.get("season_wins", 0)
	season_losses         = data.get("season_losses", 0)
	season_money_earned   = data.get("season_money_earned", 0)
	current_season_number = data.get("current_season_number", 0)
	narrative_flags       = data.get("narrative_flags", {})
	tutorial_step         = data.get("tutorial_step", 0)

	var season_path: String = data.get("current_season_path", "")
	if season_path == "generated":
		var gen: Dictionary = data.get("generated_season", {})
		if not gen.is_empty():
			load_generated_season(gen)
	elif season_path != "":
		load_season(season_path)

	return true
