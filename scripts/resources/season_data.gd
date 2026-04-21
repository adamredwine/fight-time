class_name SeasonData
extends Resource

## Defines one full season: a pool of available fights and the conditions
## under which the season ends. End conditions are evaluated after every
## fight completes. The season closes when ANY condition is satisfied.

@export var season_name: String = ""
@export var fight_pool: Array[FightRecord] = []

## Season ends if any fight whose fight_id appears in this list has been completed.
@export var end_on_required_fight_ids: Array[String] = []

## Season ends when this many fights have been completed (0 = disabled).
@export var end_on_fight_count: int = 0

## Season ends if any flag in this list has been set in GameState.
@export var end_on_flags: Array[String] = []
