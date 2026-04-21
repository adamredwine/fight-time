class_name BattleData
extends Resource

@export var opponent: FighterData

# Cutscene paths (optional). Played before dialogue if both are set.
@export var pre_fight_cutscene: String = ""
@export var win_cutscene:       String = ""
@export var loss_cutscene:      String = ""

# Dialogue paths (optional).
@export var pre_fight_dialogue: String = ""
@export var win_dialogue:       String = ""
@export var loss_dialogue:      String = ""

# Background image shown during the fight. Empty = solid dark fallback.
@export var background_image: String = ""

@export var next_scene: String = ""
