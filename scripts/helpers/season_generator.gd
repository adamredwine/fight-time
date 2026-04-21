class_name SeasonGenerator
extends RefCounted

const BOXING_MOVES_FOLDER := "res://data/moves/boxing"

const REGULAR_NAMES: Array[String] = [
	"Danny Kowalski", "Marcus Bell", "Terrence Wade", "Sal Ferraro", "Jimmy Tran",
	"Ray Okafor", "Hector Ruiz", "Bo Nguyen", "Cody Flint", "Andre Pittman",
	"Leon Marsh", "Tommy Gaines", "Derek Kwan", "Manny Sousa", "Curtis Blake",
	"Ike Drummond", "Vince Caputo", "Roy Chisholm", "Pete Zabala", "Artie Novak",
]

const TOURNAMENT_NAMES: Array[String] = [
	"Victor \"The Bull\" Baez", "Iron Mike Solano", "The Brickyard Kid",
	"Dominic \"Hammer\" Cruz", "Rafael Stone",
]

const REGULAR_BACKGROUNDS: Array[String] = [
	"res://assets/backgrounds/bg_season_gym_01.png",
	"res://assets/backgrounds/bg_season_gym_02.png",
	"res://assets/backgrounds/bg_season_gym_03.png",
	"res://assets/backgrounds/bg_season_gym_04.png",
	"res://assets/backgrounds/bg_season_gym_05.png",
	"res://assets/backgrounds/bg_season_gym_06.png",
]

const TOURNAMENT_BACKGROUNDS: Array[String] = [
	"res://assets/backgrounds/bg_season_tournament_01.png",
	"res://assets/backgrounds/bg_season_tournament_02.png",
	"res://assets/backgrounds/bg_season_tournament_03.png",
]


static func generate_season(season_number: int) -> SeasonData:
	var season         := SeasonData.new()
	season.season_name  = "Season %d" % season_number

	var bg_pool: Array[String] = REGULAR_BACKGROUNDS.duplicate()
	bg_pool.shuffle()
	var active_bg_count: int = randi_range(2, 3)
	var active_bgs: Array[String] = []
	for i in range(active_bg_count):
		active_bgs.append(bg_pool[i])

	var t_bg_pool: Array[String] = TOURNAMENT_BACKGROUNDS.duplicate()
	t_bg_pool.shuffle()
	var tournament_bg: String = t_bg_pool[0]

	var name_pool: Array[String] = REGULAR_NAMES.duplicate()
	name_pool.shuffle()
	var fight_count: int = randi_range(5, 10)

	for i in range(fight_count):
		var fighter_name: String = name_pool[i % name_pool.size()]
		var background: String   = active_bgs[i % active_bgs.size()]
		season.fight_pool.append(
			_make_regular_fight(fighter_name, season_number, i, background))

	var t_pool: Array[String] = TOURNAMENT_NAMES.duplicate()
	t_pool.shuffle()
	var tournament := _make_tournament_fight(t_pool[0], season_number, tournament_bg)
	season.fight_pool.append(tournament)
	season.end_on_required_fight_ids = [tournament.fight_id]

	return season


static func _make_regular_fight(
		fighter_name: String, season_number: int, index: int,
		background: String) -> FightRecord:
	var opp                    := FighterData.new()
	opp.fighter_name            = fighter_name
	opp.max_health              = randf_range(80.0, 110.0)
	opp.max_stamina             = randf_range(70.0, 100.0)
	opp.queue_size              = 1
	opp.randomness_reduction    = randf_range(0.0, 0.3)
	opp.reflex_level            = 0
	opp.aggression              = randf_range(0.3, 0.7)
	opp.perception              = 0.0
	opp.moves_folder            = BOXING_MOVES_FOLDER

	var bd             := BattleData.new()
	bd.opponent         = opp
	bd.background_image = background

	var record         := FightRecord.new()
	record.display_name = "vs. %s" % fighter_name
	record.fight_id     = "s%d_fight_%d" % [season_number, index]
	record.battle_data  = bd
	record.money_reward = randi_range(7500, 20000)   # $75.00 – $200.00 in cents
	return record


static func _make_tournament_fight(
		fighter_name: String, season_number: int,
		background: String) -> FightRecord:
	var opp                    := FighterData.new()
	opp.fighter_name            = fighter_name
	opp.max_health              = randf_range(110.0, 130.0)
	opp.max_stamina             = randf_range(100.0, 120.0)
	opp.queue_size              = 1
	opp.randomness_reduction    = randf_range(0.2, 0.4)
	opp.reflex_level            = 0
	opp.aggression              = randf_range(0.5, 0.8)
	opp.perception              = 0.0
	opp.moves_folder            = BOXING_MOVES_FOLDER

	var bd             := BattleData.new()
	bd.opponent         = opp
	bd.background_image = background

	var record              := FightRecord.new()
	record.display_name      = "TOURNAMENT — vs. %s" % fighter_name
	record.fight_id          = "s%d_tournament" % season_number
	record.battle_data       = bd
	record.money_reward      = 50000   # $500.00 in cents
	record.is_required       = true
	record.is_tournament     = true
	record.flags_on_completion = ["s%d_complete" % season_number]
	return record
