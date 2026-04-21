extends Node

# Resolution matrix for simultaneous attack scenarios.
# [attacker_region][defender_region] -> [damage_dealt_mult, damage_received_mult]
#
# damage_dealt_mult:     fraction of attacker's base_damage that lands on defender
# damage_received_mult:  fraction of defender's base_damage that lands on attacker
#
# These values are intentionally tunable placeholders. The structure matters more
# than the specific numbers at this stage. Balance passes happen later.
#
# General principle baked in: attacking LOW gets you physically lower/out of the way,
# so HIGH vs LOW favors the LOW attacker defensively, but attacking LOW also
# means slightly less power delivered. Neither should be a dominant strategy.

var attack_matrix: Dictionary = {
	MoveData.Region.HIGH: {
		MoveData.Region.HIGH: [1.00, 1.00],  # straight trade
		MoveData.Region.MID:  [1.00, 0.95],  # near-neutral
		MoveData.Region.LOW:  [0.75, 1.15],  # HIGH attacker commits forward, gets exposed
	},
	MoveData.Region.MID: {
		MoveData.Region.HIGH: [0.95, 1.00],
		MoveData.Region.MID:  [1.00, 1.00],  # straight trade
		MoveData.Region.LOW:  [0.90, 0.85],  # LOW has slight evasion edge
	},
	MoveData.Region.LOW: {
		MoveData.Region.HIGH: [0.85, 0.75],  # LOW delivers less power, but evades HIGH well
		MoveData.Region.MID:  [0.90, 0.90],  # near-neutral, slight LOW disadvantage in power
		MoveData.Region.LOW:  [1.00, 1.00],  # straight trade
	},
}

# How much of an attack lands through a correct block (same region)
const BLOCK_SUCCESS_MULT: float = 0.10

# How much of an attack lands through a wrong-region block
const BLOCK_FAIL_MULT: float = 0.75

# Random variance range - e.g. 0.2 means ±20% swing on damage
const BASE_VARIANCE: float = 0.20


func resolve_pair(p_move: MoveData, player: FighterData,
				  o_move: MoveData, opponent: FighterData) -> Dictionary:
	var player_damage: float = 0.0
	var opponent_damage: float = 0.0
	var log_text: String = ""

	var p_type = p_move.action_type
	var o_type = o_move.action_type
	var p_region = p_move.region
	var o_region = o_move.region

	var p_stamina_ratio = clampf(player.current_stamina / player.max_stamina, 0.0, 1.0)
	var o_stamina_ratio = clampf(opponent.current_stamina / opponent.max_stamina, 0.0, 1.0)

	if p_type == MoveData.ActionType.ATTACK and o_type == MoveData.ActionType.BLOCK:
		if p_region == o_region:
			# Correct block — efficiency determines how much bleeds through
			var bleed = 1.0 - (BLOCK_SUCCESS_MULT * o_move.block_efficiency)
			opponent_damage = p_move.base_damage * (1.0 - bleed) * p_stamina_ratio
			if o_move.block_efficiency < 0.8:
				log_text = "%s's %s is sloppily blocked — some damage gets through!" % [player.fighter_name, p_move.move_name]
			else:
				log_text = "%s's %s is blocked!" % [player.fighter_name, p_move.move_name]
		else:
			opponent_damage = p_move.base_damage * BLOCK_FAIL_MULT * p_stamina_ratio
			log_text = "%s's %s slips past the wrong guard!" % [player.fighter_name, p_move.move_name]

	elif p_type == MoveData.ActionType.BLOCK and o_type == MoveData.ActionType.ATTACK:
		if o_region == p_region:
			var bleed = 1.0 - (BLOCK_SUCCESS_MULT * p_move.block_efficiency)
			player_damage = o_move.base_damage * (1.0 - bleed) * o_stamina_ratio
			if p_move.block_efficiency < 0.8:
				log_text = "%s sloppily blocks %s's %s — some damage gets through!" % [player.fighter_name, opponent.fighter_name, o_move.move_name]
			else:
				log_text = "%s blocks %s's %s!" % [player.fighter_name, opponent.fighter_name, o_move.move_name]
		else:
			player_damage = o_move.base_damage * BLOCK_FAIL_MULT * o_stamina_ratio
			log_text = "%s's guard is in the wrong place!" % player.fighter_name

	elif p_type == MoveData.ActionType.ATTACK and o_type == MoveData.ActionType.ATTACK:
		var entry: Array = attack_matrix[p_region][o_region]
		opponent_damage = p_move.base_damage * entry[0] * p_stamina_ratio
		player_damage   = o_move.base_damage * entry[1] * o_stamina_ratio
		log_text = "Both fighters exchange blows!"

	else:
		log_text = "Both fighters hold their guard."

	opponent_damage = _apply_variance(opponent_damage, player.randomness_reduction)
	player_damage   = _apply_variance(player_damage,   opponent.randomness_reduction)

	return {
		"player_damage":   player_damage,
		"opponent_damage": opponent_damage,
		"log":             log_text,
	}


func resolve_uncontested(attacker_move: MoveData, attacker: FighterData) -> Dictionary:
	var stamina_ratio = clampf(attacker.current_stamina / attacker.max_stamina, 0.0, 1.0)
	var damage = attacker_move.base_damage * stamina_ratio
	damage = _apply_variance(damage, attacker.randomness_reduction)
	return {
		"attacker_damage": 0.0,
		"defender_damage": damage,
		"log": "%s lands %s uncontested!" % [attacker.fighter_name, attacker_move.move_name],
	}


func _apply_variance(base_value: float, reduction: float) -> float:
	if base_value == 0.0:
		return 0.0
	var variance_range = BASE_VARIANCE * (1.0 - clampf(reduction, 0.0, 1.0))
	return base_value * (1.0 + randf_range(-variance_range, variance_range))
