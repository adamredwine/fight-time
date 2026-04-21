class_name MoveData
extends Resource

enum ActionType { ATTACK, BLOCK }
enum Region { HIGH, MID, LOW }

@export var move_name: String = ""
@export var action_type: ActionType = ActionType.ATTACK
@export var region: Region = Region.HIGH
@export var stamina_cost: float = 10.0
@export var base_damage: float = 20.0

# For BLOCK moves: how effectively this block absorbs damage on a correct guard.
# 1.0 = full trained block, lower values mean more damage bleeds through.
# For ATTACK moves: unused, leave at 1.0.
@export var block_efficiency: float = 1.0

@export var description: String = ""
