extends Node

## Autoload: SceneCoordinator
##
## The only place in the codebase that calls get_tree().change_scene_to_file().
## All top-level scene transitions go through here. Holds no game state of
## its own — it reads and writes GameState, then loads the appropriate scene.

const MAIN_MENU_SCENE       := "res://scenes/screens/main_menu.tscn"
const GYM_HUB_SCENE         := "res://scenes/screens/gym_hub.tscn"
const BATTLE_SEQUENCE_SCENE := "res://scenes/screens/battle_sequence.tscn"
const TUTORIAL_SCENE        := "res://scenes/screens/tutorial_sequence.tscn"
const SEASON_END_SCENE      := "res://scenes/screens/season_end_screen.tscn"

## Scene to load after a fight completes. Normally GYM_HUB_SCENE.
## TutorialSequence sets this to TUTORIAL_SCENE before calling launch_fight()
## so that control returns to the tutorial after the battle.
## Automatically reset to GYM_HUB_SCENE after each use.
var post_fight_scene: String = GYM_HUB_SCENE


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func start_new_game() -> void:
	GameState.initialize_new_game()
	get_tree().change_scene_to_file(TUTORIAL_SCENE)

func start_new_game_no_tutorial() -> void:
	GameState.initialize_new_game()
	GameState.tutorial_step = 10
	GameState.save()
	get_tree().change_scene_to_file(TUTORIAL_SCENE)
	
func continue_game() -> void:
	if GameState.load_save():
		if GameState.tutorial_step > 0 and not GameState.has_flag("tutorial_complete"):
			get_tree().change_scene_to_file(TUTORIAL_SCENE)
		else:
			open_hub()
	else:
		push_error("SceneCoordinator.continue_game: no valid save file found")

func open_main_menu() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func open_hub() -> void:
	get_tree().change_scene_to_file(GYM_HUB_SCENE)

func launch_fight(fight_record: FightRecord) -> void:
	GameState.current_fight_record = fight_record
	get_tree().change_scene_to_file(BATTLE_SEQUENCE_SCENE)

## Called by BattleSequence._finish(). Updates GameState then transitions
## to post_fight_scene (default: GYM_HUB_SCENE).
func on_fight_complete(won: bool) -> void:
	GameState.last_fight_won = won
	var record := GameState.current_fight_record

	# Spars are not tracked — no money, no season record, no completion flags.
	# Tutorial fights (before tutorial_complete is set) don't count toward the
	# season W/L record, but completion flags are still set so narrative gates work.
	if record != null and not record.is_spar:
		GameState.mark_fight_completed(record)
		if won:
			GameState.add_money(record.money_reward)
			if GameState.has_flag("tutorial_complete"):
				GameState.season_wins += 1
		else:
			if GameState.has_flag("tutorial_complete"):
				GameState.season_losses += 1

	GameState.current_fight_record = null
	GameState.save()

	var destination := post_fight_scene
	post_fight_scene = GYM_HUB_SCENE   # reset for next fight

	if destination == GYM_HUB_SCENE and GameState.check_season_end():
		_on_season_end()
		return

	get_tree().change_scene_to_file(destination)

## Advances to the next season: resets season counters, generates a new
## fight pool, saves, and opens the hub.
func start_next_season() -> void:
	GameState.current_season_number += 1
	GameState.completed_fight_ids    = []
	GameState.season_wins            = 0
	GameState.season_losses          = 0
	GameState.season_money_earned    = 0
	GameState.current_season         = SeasonGenerator.generate_season(
			GameState.current_season_number)
	GameState.current_season_path    = "generated"
	GameState.save()
	open_hub()


# ---------------------------------------------------------------------------
# Internal
# ---------------------------------------------------------------------------

func _on_season_end() -> void:
	get_tree().change_scene_to_file(SEASON_END_SCENE)
