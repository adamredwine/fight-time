class_name FighterData
extends Resource

@export var fighter_name: String = ""
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var current_health: float = 100.0
@export var current_stamina: float = 100.0

@export var queue_size: int = 1
@export var randomness_reduction: float = 0.0
@export var reflex_level: int = 0
@export var aggression: float = 0.5
@export var perception: float = 0.0
@export var base_move_weights: Array[float] = []
@export var available_moves: Array[MoveData] = []

# Optional folder to load all moves from at fight start
@export var moves_folder: String = ""

# If non-empty, only moves whose move_name appears in this list
# are made available in combat. Empty = all loaded moves available.
# This is the primary gating mechanism for tutorial and progression.
@export var unlocked_move_names: Array[String] = []

# Internal full pool — populated by load_moves_from_folder
var _all_moves: Array[MoveData] = []


func reset_for_fight() -> void:
	current_health = max_health
	current_stamina = max_stamina


func load_moves_from_folder() -> void:
	if moves_folder == "":
		return
	_all_moves.clear()
	var dir = DirAccess.open(moves_folder)
	if dir == null:
		push_error("Could not open moves folder: %s" % moves_folder)
		return
	dir.list_dir_begin()
	var filename = dir.get_next()
	while filename != "":
		if filename.ends_with(".tres"):
			var path = moves_folder.path_join(filename)
			var resource = load(path)
			if resource is MoveData:
				_all_moves.append(resource)
		filename = dir.get_next()
	dir.list_dir_end()
	_apply_unlock_filter()


func _apply_unlock_filter() -> void:
	if unlocked_move_names.is_empty():
		# No filter — all loaded moves available
		available_moves = _all_moves.duplicate()
	else:
		available_moves.clear()
		for move in _all_moves:
			if move.move_name in unlocked_move_names:
				available_moves.append(move)


func unlock_move(move_name: String) -> void:
	# Call this at runtime to unlock a move mid-game (tutorial, progression)
	if move_name not in unlocked_move_names:
		unlocked_move_names.append(move_name)
		_apply_unlock_filter()


func get_weight_for_move(index: int) -> float:
	if base_move_weights.size() != available_moves.size():
		return 1.0
	return maxf(0.0, base_move_weights[index])
