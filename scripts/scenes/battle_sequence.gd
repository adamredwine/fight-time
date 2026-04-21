extends Node

## Orchestrates a full battle experience: optional pre-fight cutscene →
## optional pre-fight dialogue → fight → optional post-fight cutscene →
## optional post-fight dialogue → done.
##
## Reads its BattleData and player data from GameState (set by
## SceneCoordinator.launch_fight before this scene loads).
## Signals completion back to SceneCoordinator.on_fight_complete().

var _battle_data: BattleData
var _dialogue_box: CanvasLayer
var _fight_scene: Node
var _player_data: FighterData
var _fight_won: bool = false
var _finishing: bool = false   # guard against double-calls to _finish()


func _ready() -> void:
	if GameState.current_fight_record == null:
		push_error("BattleSequence: GameState.current_fight_record is null. " +
				   "Use SceneCoordinator.launch_fight() to start a battle.")
		return

	_battle_data = GameState.current_fight_record.battle_data
	if _battle_data == null:
		push_error("BattleSequence: current_fight_record.battle_data is null.")
		return

	_player_data = GameState.player_data
	_dialogue_box = preload("res://scenes/ui/dialogue_box.tscn").instantiate()
	add_child(_dialogue_box)
	DialogueManager.event_fired.connect(_on_dialogue_event)
	CombatManager.fight_ended.connect(_on_fight_ended)
	_begin()


func _begin() -> void:
	if _battle_data.pre_fight_cutscene != "":
		CutsceneManager.cutscene_finished.connect(_on_pre_fight_cutscene_finished, CONNECT_ONE_SHOT)
		CutsceneManager.play(_battle_data.pre_fight_cutscene)
	elif _battle_data.pre_fight_dialogue != "":
		_dialogue_box.show_at()
		DialogueManager.start_dialogue(_battle_data.pre_fight_dialogue)
	else:
		_start_fight()


func _on_pre_fight_cutscene_finished() -> void:
	if _battle_data.pre_fight_dialogue != "":
		_dialogue_box.show_at()
		DialogueManager.start_dialogue(_battle_data.pre_fight_dialogue)
	else:
		_start_fight()


func _start_fight() -> void:
	# Hide any visible pre-fight dialogue. CanvasLayer uses .visible, not hide().
	_dialogue_box.visible = false
	_fight_scene = preload("res://scenes/fight_scene.tscn").instantiate()
	_fight_scene.init(_player_data, _battle_data.opponent, _battle_data.background_image)
	add_child(_fight_scene)
	_fight_scene.restart_requested.connect(_on_restart_requested)
	await get_tree().process_frame
	CombatManager.start_fight(_player_data, _battle_data.opponent)
	var record := GameState.current_fight_record
	if record != null and record.is_spar:
		if not CombatManager.phase_resolved.is_connected(_on_spar_phase_resolved):
			CombatManager.phase_resolved.connect(_on_spar_phase_resolved)


func _on_restart_requested() -> void:
	_fight_scene.queue_free()
	_fight_scene = null
	_start_fight()


func _on_spar_phase_resolved(_results: Array) -> void:
	var p := CombatManager.player
	var o := CombatManager.opponent
	var end_spar := (
		p.current_health  / p.max_health  <= 0.5 or
		p.current_stamina / p.max_stamina <= 0.25 or
		o.current_health  / o.max_health  <= 0.5 or
		o.current_stamina / o.max_stamina <= 0.25
	)
	if end_spar:
		CombatManager.phase_resolved.disconnect(_on_spar_phase_resolved)
		CombatManager.end_fight_narratively(CombatManager.player)


func _start_post_fight_dialogue() -> void:
	var path := _battle_data.win_dialogue if _fight_won else _battle_data.loss_dialogue
	if path != "":
		# Explicitly restore visibility before show_at() in case it only repositions.
		_dialogue_box.visible = true
		_dialogue_box.show_at()
		DialogueManager.dialogue_ended.connect(_on_post_fight_dialogue_ended, CONNECT_ONE_SHOT)
		DialogueManager.start_dialogue(path)
	else:
		_finish()


func _on_post_fight_cutscene_finished() -> void:
	_start_post_fight_dialogue()


func _on_post_fight_dialogue_ended(_id: String) -> void:
	_finish()

 
func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	var record := GameState.current_fight_record
	if record != null and record.is_spar:
		await get_tree().create_timer(1.5).timeout
	SceneCoordinator.on_fight_complete(_fight_won)


func _on_dialogue_event(event_name: String) -> void:
	match event_name:
		"start_fight":
			_start_fight()
		"finish":
			_finish()


func _on_fight_ended(winner: FighterData, _method: String) -> void:
	_fight_won = (winner == _player_data)
	_start_post_fight_sequence()


func _start_post_fight_sequence() -> void:
	if _fight_scene != null:
		_fight_scene.set_fight_visible(false)
	var cutscene_path := _battle_data.win_cutscene if _fight_won else _battle_data.loss_cutscene
	if cutscene_path != "":
		CutsceneManager.cutscene_finished.connect(_on_post_fight_cutscene_finished, CONNECT_ONE_SHOT)
		CutsceneManager.play(cutscene_path)
	else:
		_start_post_fight_dialogue()
