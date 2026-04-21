extends Node

signal request_player_input(available_moves: Array, queue_size: int)
signal phase_resolved(results: Array)
signal fight_ended(winner: FighterData, method: String)
signal opponent_telegraphed(region: int, reliable: bool)

const MAX_PHASES: int = 20
const PASSIVE_STAMINA_RECOVERY: float = 0.06

var player: FighterData
var opponent: FighterData
var _opponent_queue: Array[MoveData] = []
var _phase_count: int = 0
var _player_damage_dealt: float = 0.0
var _opponent_damage_dealt: float = 0.0
var _fight_active: bool = false

func start_fight(p: FighterData, o: FighterData) -> void:
	player   = p
	opponent = o
	player.load_moves_from_folder()
	opponent.load_moves_from_folder()
	_phase_count           = 0
	_player_damage_dealt   = 0.0
	_opponent_damage_dealt = 0.0
	_fight_active          = true
	player.reset_for_fight()
	opponent.reset_for_fight()
	_begin_phase()


func submit_player_queue(moves: Array[MoveData]) -> void:
	_resolve_phase(moves)


func end_fight_narratively(winner: FighterData) -> void:
	# Called by story/tutorial systems to force a fight to end
	# regardless of health or phase count
	emit_signal("fight_ended", winner, "narrative")


func _begin_phase() -> void:
	if not _fight_active:
		return
	_phase_count += 1
	_apply_passive_recovery()
	_opponent_queue = _build_opponent_queue()
	_emit_telegraph()
	emit_signal("request_player_input", player.available_moves, player.queue_size)

func _emit_telegraph() -> void:
	# Determine the dominant region in the opponent's queue
	if _opponent_queue.is_empty():
		return

	# Count regions in the opponent's planned queue
	var region_counts: Dictionary = {}
	for move in _opponent_queue:
		var r = move.region
		region_counts[r] = region_counts.get(r, 0) + 1

	# Find the most common region
	var dominant_region: int = _opponent_queue[0].region
	var highest: int = 0
	for region in region_counts:
		if region_counts[region] > highest:
			highest = region_counts[region]
			dominant_region = region

	var perception = player.perception

	if perception <= 0.0:
		# No hint at all
		return
	elif perception < 0.5:
		# Hint shown but may be wrong region
		var reliable = randf() < perception * 2.0
		if not reliable:
			# Pick a random wrong region
			var regions = [MoveData.Region.HIGH, MoveData.Region.MID, MoveData.Region.LOW]
			regions.erase(dominant_region)
			dominant_region = regions[randi() % regions.size()]
		emit_signal("opponent_telegraphed", dominant_region, false)
	else:
		# Reliable hint
		emit_signal("opponent_telegraphed", dominant_region, true)


func _apply_passive_recovery() -> void:
	player.current_stamina = minf(player.max_stamina,
		player.current_stamina + player.max_stamina * PASSIVE_STAMINA_RECOVERY)
	opponent.current_stamina = minf(opponent.max_stamina,
		opponent.current_stamina + opponent.max_stamina * PASSIVE_STAMINA_RECOVERY)


func _build_opponent_queue() -> Array[MoveData]:
	var queue: Array[MoveData] = []
	for i in range(opponent.queue_size):
		queue.append(_weighted_move_pick())
	return queue


func _weighted_move_pick() -> MoveData:
	var moves = opponent.available_moves
	if moves.is_empty():
		return null

	# Build reactive weights from base weights adjusted by fight state
	var weights: Array[float] = []
	for i in range(moves.size()):
		var w = opponent.get_weight_for_move(i)
		w = _apply_reactivity(w, moves[i])
		weights.append(w)

	# Weighted random selection
	var total: float = 0.0
	for w in weights:
		total += w

	if total <= 0.0:
		return moves[randi() % moves.size()]

	var roll = randf() * total
	var cumulative: float = 0.0
	for i in range(moves.size()):
		cumulative += weights[i]
		if roll <= cumulative:
			return moves[i]

	return moves[moves.size() - 1]


func _apply_reactivity(base_weight: float, move: MoveData) -> float:
	# Adjust weights based on current fight state and aggression
	var health_ratio_opponent = opponent.current_health / opponent.max_health
	var health_ratio_player   = player.current_health / player.max_health
	var health_advantage = health_ratio_opponent - health_ratio_player
	# Positive = opponent is winning, negative = opponent is losing

	var aggression = opponent.aggression
	var adjusted = base_weight

	if move.action_type == MoveData.ActionType.ATTACK:
		# Losing fighters attack more (desperation), scaled by aggression
		if health_advantage < 0.0:
			adjusted *= 1.0 + (-health_advantage * aggression * 1.5)
		# Winning fighters attack more if aggressive, less if defensive
		else:
			adjusted *= 1.0 + (health_advantage * (aggression - 0.5))
	else:
		# Blocks increase when opponent is winning (playing it safe)
		if health_advantage > 0.0:
			adjusted *= 1.0 + (health_advantage * (1.0 - aggression))

	return maxf(0.1, adjusted)


func _resolve_phase(player_queue: Array[MoveData]) -> void:
	var results: Array = []
	var max_len = max(player_queue.size(), _opponent_queue.size())

	for i in range(max_len):
		var p_move: MoveData = player_queue[i] if i < player_queue.size() else null
		var o_move: MoveData = _opponent_queue[i] if i < _opponent_queue.size() else null

		if p_move == null:
			p_move = _get_reflex_action(player, o_move)
		if o_move == null:
			o_move = _get_reflex_action(opponent, p_move)

		var result: Dictionary = _resolve_pair_or_uncontested(p_move, o_move)

		_apply_stamina_costs(p_move, player, o_move, opponent)

		var p_dmg: float = result.get("player_damage", 0.0)
		var o_dmg: float = result.get("opponent_damage", 0.0)

		player.current_health   = maxf(0.0, player.current_health   - p_dmg)
		opponent.current_health = maxf(0.0, opponent.current_health - o_dmg)

		_player_damage_dealt   += o_dmg
		_opponent_damage_dealt += p_dmg

		result["player_stamina"]   = player.current_stamina
		result["opponent_stamina"] = opponent.current_stamina

		results.append(result)

		if player.current_health <= 0.0 or opponent.current_health <= 0.0:
			break

	emit_signal("phase_resolved", results)

	if player.current_health <= 0.0 or opponent.current_health <= 0.0:
		var winner = opponent if player.current_health <= 0.0 else player
		emit_signal("fight_ended", winner, "knockout")
	elif _phase_count >= MAX_PHASES:
		_resolve_by_points()
	else:
		get_tree().create_timer(1.0).timeout.connect(_begin_phase)


func _resolve_by_points() -> void:
	if _player_damage_dealt > _opponent_damage_dealt:
		emit_signal("fight_ended", player, "decision")
	elif _opponent_damage_dealt > _player_damage_dealt:
		emit_signal("fight_ended", opponent, "decision")
	else:
		emit_signal("fight_ended", null, "draw")


func _apply_stamina_costs(p_move: MoveData, p_fighter: FighterData,
						   o_move: MoveData, o_fighter: FighterData) -> void:
	if p_move != null:
		if p_move.action_type == MoveData.ActionType.BLOCK:
			p_fighter.current_stamina = minf(p_fighter.max_stamina,
				p_fighter.current_stamina + p_move.stamina_cost)
		else:
			p_fighter.current_stamina = maxf(0.0,
				p_fighter.current_stamina - p_move.stamina_cost)

	if o_move != null:
		if o_move.action_type == MoveData.ActionType.BLOCK:
			o_fighter.current_stamina = minf(o_fighter.max_stamina,
				o_fighter.current_stamina + o_move.stamina_cost)
		else:
			o_fighter.current_stamina = maxf(0.0,
				o_fighter.current_stamina - o_move.stamina_cost)


func _resolve_pair_or_uncontested(p_move: MoveData, o_move: MoveData) -> Dictionary:
	if p_move != null and o_move != null:
		return CombatResolver.resolve_pair(p_move, player, o_move, opponent)

	elif p_move == null and o_move != null:
		var r = CombatResolver.resolve_uncontested(o_move, opponent)
		return {"player_damage": r["defender_damage"], "opponent_damage": 0.0, "log": r["log"]}

	elif p_move != null and o_move == null:
		var r = CombatResolver.resolve_uncontested(p_move, player)
		return {"player_damage": 0.0, "opponent_damage": r["defender_damage"], "log": r["log"]}

	else:
		return {"player_damage": 0.0, "opponent_damage": 0.0, "log": ""}


func _get_reflex_action(fighter: FighterData, incoming_move: MoveData) -> MoveData:
	if fighter.reflex_level <= 0 or incoming_move == null:
		return null

	if incoming_move.action_type == MoveData.ActionType.ATTACK:
		for move in fighter.available_moves:
			if move.action_type == MoveData.ActionType.BLOCK and move.region == incoming_move.region:
				return move

	return null

## Debug use only. Immediately ends the current fight as if the given
## fighter won by decision. Safe to call at any point during a fight.
func force_end(winner: FighterData) -> void:
	if not _fight_active:
		return
	_fight_active = false
	emit_signal("fight_ended", winner, "decision")
