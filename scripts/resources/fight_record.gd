class_name FightRecord
extends Resource

## A single entry in a season's fight pool.
## SeasonData holds an array of these. GymHub displays them in the calendar.
##
## fight_id is the unique identifier used for completion tracking — it replaces
## the old battle_data_path string. Set explicitly for hand-authored records;
## SeasonGenerator assigns IDs for procedural ones.
##
## battle_data holds the full battle definition inline, so fight records can be
## constructed at runtime without writing files to disk.

@export var display_name: String = ""
@export var description: String = ""
@export var fight_id: String = ""
@export var battle_data: BattleData
@export var money_reward: int = 0
@export var is_required: bool = false

## BattleSequence applies spar thresholds (50% health / 25% stamina) and
## SceneCoordinator skips money and season-record tracking.
@export var is_spar: bool = false

## Marks the season-ending tournament fight. No mechanical effect yet.
@export var is_tournament: bool = false

@export var flags_on_completion: Array[String] = []
@export var required_flags: Array[String] = []
