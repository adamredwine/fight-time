extends Node

## Tutorial sequence — a linear scripted experience that runs before the
## main management loop opens. Persists its progress in GameState.tutorial_step
## so it can resume correctly after a scene change (e.g. returning from a fight).
##
## STEP GUIDE
##   0  — play bar fight intro cutscene → set step=2, launch bar fight
##   1  — (never entered: fight is in progress)
##   2  — returned from bar fight: play win/loss cutscene + dialogue
##   3  — gym tour dialogue
##   4  — spar loop: player may spar as many times as they like
##   5  — returned from spar → go back to step 4
##   6  — (never entered: gym owner fight is in progress)
##   7  — returned from gym owner fight: win → step 8 / loss → retry or step 8
##   8  — rejection cutscene + found-gym cutscene + gym naming screen
##   9  — generate Season 1, set tutorial_complete, open hub

# ---------------------------------------------------------------------------
# Path constants
# ---------------------------------------------------------------------------

const BAR_FIGHT_CUTSCENE := "res://scenes/cutscenes/cutscene_bar_intro.tscn"
const BAR_FIGHT_DATA     := "res://data/battles/battle_tutorial_bar.tres"

const BAR_WIN_CUTSCENE   := "res://scenes/cutscenes/cutscene_bar_resolution_win.tscn"
const BAR_LOSS_CUTSCENE  := "res://scenes/cutscenes/cutscene_bar_resolution_loss.tscn"
const BAR_WIN_DIALOGUE   := "res://data/dialogue/tutorial_bar_win.json"
const BAR_LOSS_DIALOGUE  := "res://data/dialogue/tutorial_bar_loss.json"

const GYM_TOUR_DIALOGUE          := "res://data/dialogue/tutorial_gym_tour.json"
const GYM_OWNER_PRE_FIGHT_DIALOGUE  := "res://data/dialogue/tutorial_ready_to_fight.json"
const GYM_OWNER_WIN_DIALOGUE     := "res://data/dialogue/tutorial_gym_owner_post_fight_win.json"
const GYM_OWNER_LOSS_DIALOGUE    := "res://data/dialogue/tutorial_gym_owner_post_fight_loss.json"

const FOUND_GYM_CUTSCENE := "res://scenes/cutscenes/cutscene_found_gym.tscn"

const BOXING_MOVES := "res://data/moves/boxing"

# ---------------------------------------------------------------------------
# Node refs — cleaned up between steps
# ---------------------------------------------------------------------------

var _dialogue_box: CanvasLayer = null
var _overlay_canvas: CanvasLayer = null   # generic UI canvas for this step


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

func _ready() -> void:
	_begin_current_step()


func _begin_current_step() -> void:
	match GameState.tutorial_step:
		0:  _step_0_intro_cutscene()
		2:  _step_2_post_bar_fight()
		3:  _step_3_gym_tour()
		4:  _step_4_spar_loop()
		5:  _step_5_after_spar()
		7:  _step_7_post_gym_owner_fight()
		8:  _step_8_found_gym()
		9:  _step_9_complete()
		10: _step_10_name_gym_only()
		_:
			push_warning("TutorialSequence: unexpected tutorial_step %d, skipping to complete."
					% GameState.tutorial_step)
			_step_9_complete()


# ---------------------------------------------------------------------------
# Step 0 — Bar fight intro cutscene
# ---------------------------------------------------------------------------

func _step_0_intro_cutscene() -> void:
	CutsceneManager.cutscene_finished.connect(_on_intro_cutscene_done, CONNECT_ONE_SHOT)
	CutsceneManager.play(BAR_FIGHT_CUTSCENE)


func _on_intro_cutscene_done() -> void:
	GameState.tutorial_step = 2   # step 2 is where we resume after the fight
	GameState.save()
	SceneCoordinator.post_fight_scene = SceneCoordinator.TUTORIAL_SCENE
	SceneCoordinator.launch_fight(_make_bar_fight_record())


# ---------------------------------------------------------------------------
# Step 2 — Post-bar-fight resolution
# ---------------------------------------------------------------------------

func _step_2_post_bar_fight() -> void:
	# Record the outcome as a persistent narrative flag (easter egg hook).
	if GameState.last_fight_won:
		GameState.set_flag("bar_fight_won_first")
	else:
		GameState.set_flag("bar_fight_lost_first")
	GameState.save()

	var cutscene := BAR_WIN_CUTSCENE if GameState.last_fight_won else BAR_LOSS_CUTSCENE
	CutsceneManager.cutscene_finished.connect(_on_bar_resolution_cutscene_done, CONNECT_ONE_SHOT)
	CutsceneManager.play(cutscene)


func _on_bar_resolution_cutscene_done() -> void:
	var dialogue := BAR_WIN_DIALOGUE if GameState.last_fight_won else BAR_LOSS_DIALOGUE
	_start_dialogue(dialogue, _on_bar_dialogue_done)


func _on_bar_dialogue_done(_id: String) -> void:
	_cleanup_dialogue()
	GameState.tutorial_step = 3
	GameState.save()
	_begin_current_step()


# ---------------------------------------------------------------------------
# Step 3 — Gym tour
# ---------------------------------------------------------------------------

func _step_3_gym_tour() -> void:
	_start_dialogue(GYM_TOUR_DIALOGUE, _on_gym_tour_done)


func _on_gym_tour_done(_id: String) -> void:
	_cleanup_dialogue()
	GameState.unlock_basic_moves()
	GameState.tutorial_step = 4
	GameState.save()
	_begin_current_step()


# ---------------------------------------------------------------------------
# Step 4 — Spar loop
# ---------------------------------------------------------------------------

func _step_4_spar_loop() -> void:
	_overlay_canvas = _make_canvas()
	var font: FontFile = load("res://assets/fonts/PressStart2P-Regular.ttf")

	var header := _make_label(
			"THE GYM IS YOURS", Vector2(0, 180), 16, Color(1.0, 0.82, 0.1), font)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.size = Vector2(1280, 50)
	_overlay_canvas.add_child(header)

	var sub := _make_label(
			"Spar as many times as you like.\nWhen you're ready, step up.",
			Vector2(0, 260), 11, Color(0.8, 0.8, 0.8), font)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(1280, 60)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_canvas.add_child(sub)

	var spar_btn := _make_button("SPAR AGAIN", Vector2(390, 400), font)
	spar_btn.pressed.connect(_on_spar_again)
	_overlay_canvas.add_child(spar_btn)

	var ready_btn := _make_button("I'M READY", Vector2(690, 400), font)
	ready_btn.pressed.connect(_on_ready_to_fight)
	_overlay_canvas.add_child(ready_btn)


func _on_spar_again() -> void:
	_cleanup_overlay()
	GameState.tutorial_step = 5   # step 5 returns to 4 after the fight
	GameState.save()
	SceneCoordinator.post_fight_scene = SceneCoordinator.TUTORIAL_SCENE
	SceneCoordinator.launch_fight(_make_spar_record())


func _on_ready_to_fight() -> void:
	_cleanup_overlay()
	GameState.tutorial_step = 7   # step 7 handles post-gym-owner-fight
	GameState.save()
	SceneCoordinator.post_fight_scene = SceneCoordinator.TUTORIAL_SCENE
	SceneCoordinator.launch_fight(_make_gym_owner_record())


# ---------------------------------------------------------------------------
# Step 5 — Returned from spar
# ---------------------------------------------------------------------------

func _step_5_after_spar() -> void:
	GameState.tutorial_step = 4
	# No save needed — tutorial_step 4 is a UI state, not a checkpoint.
	_begin_current_step()


# ---------------------------------------------------------------------------
# Step 7 — Returned from gym owner fight
# ---------------------------------------------------------------------------

func _step_7_post_gym_owner_fight() -> void:
	if GameState.last_fight_won:
		GameState.tutorial_step = 8
		GameState.save()
		_begin_current_step()
	else:
		_show_retry_screen()


func _show_retry_screen() -> void:
	_overlay_canvas = _make_canvas()
	var font: FontFile = load("res://assets/fonts/PressStart2P-Regular.ttf")

	var msg := _make_label(
			"You lost to Coach Reyes.\nDo you want to try again?",
			Vector2(0, 270), 12, Color(0.85, 0.85, 0.85), font)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.size = Vector2(1280, 60)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_canvas.add_child(msg)

	var retry := _make_button("TRY AGAIN", Vector2(340, 420), font)
	retry.pressed.connect(_on_retry_gym_owner)
	_overlay_canvas.add_child(retry)

	var move_on := _make_button("MOVE ON", Vector2(640, 420), font)
	move_on.pressed.connect(_on_move_on_after_loss)
	_overlay_canvas.add_child(move_on)


func _on_retry_gym_owner() -> void:
	_cleanup_overlay()
	GameState.tutorial_step = 7
	GameState.save()
	SceneCoordinator.post_fight_scene = SceneCoordinator.TUTORIAL_SCENE
	SceneCoordinator.launch_fight(_make_gym_owner_record())


func _on_move_on_after_loss() -> void:
	_cleanup_overlay()
	GameState.tutorial_step = 8
	GameState.save()
	_begin_current_step()


# ---------------------------------------------------------------------------
# Step 8 — Found gym + naming screen
# ---------------------------------------------------------------------------

func _step_8_found_gym() -> void:
	CutsceneManager.cutscene_finished.connect(_on_found_gym_cutscene_done, CONNECT_ONE_SHOT)
	CutsceneManager.play(FOUND_GYM_CUTSCENE)


func _on_found_gym_cutscene_done() -> void:
	_show_gym_naming_screen()


func _show_gym_naming_screen() -> void:
	_overlay_canvas = _make_canvas()
	var font: FontFile = load("res://assets/fonts/PressStart2P-Regular.ttf")

	var prompt := _make_label(
			"WHAT DO YOU CALL THIS PLACE?",
			Vector2(0, 230), 13, Color(1.0, 0.82, 0.1), font)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(1280, 44)
	_overlay_canvas.add_child(prompt)

	var line_edit := LineEdit.new()
	line_edit.placeholder_text   = "Enter gym name..."
	line_edit.max_length          = 30
	line_edit.position            = Vector2(390, 320)
	line_edit.custom_minimum_size = Vector2(500, 46)
	line_edit.add_theme_font_override("font", font)
	line_edit.add_theme_font_size_override("font_size", 12)
	_overlay_canvas.add_child(line_edit)

	var confirm := _make_button("OPEN FOR BUSINESS", Vector2(490, 410), font)
	confirm.custom_minimum_size = Vector2(300, 54)
	confirm.pressed.connect(_on_gym_name_confirmed.bind(line_edit))
	_overlay_canvas.add_child(confirm)


func _on_gym_name_confirmed(line_edit: LineEdit) -> void:
	var gym_name := line_edit.text.strip_edges()
	if gym_name == "":
		gym_name = "My Gym"
	GameState.gym_data.gym_name = gym_name
	_cleanup_overlay()
	GameState.tutorial_step = 9
	GameState.save()
	_begin_current_step()


# ---------------------------------------------------------------------------
# Step 9 — Tutorial complete
# ---------------------------------------------------------------------------

func _step_9_complete() -> void:
	GameState.set_flag("tutorial_complete")
	GameState.tutorial_step = 0   # reset so a new game starts cleanly

	# Generate Season 1 and wire it into GameState.
	GameState.current_season_number = 1
	GameState.current_season        = SeasonGenerator.generate_season(1)
	GameState.current_season_path   = "generated"

	GameState.save()
	SceneCoordinator.open_hub()

# ---------------------------------------------------------------------------
# Step 10 — Gym naming only (tutorial skipped via main menu)
# ---------------------------------------------------------------------------

func _step_10_name_gym_only() -> void:
	# The gym tour that normally triggers the move unlock was skipped,
	# so unlock basic moves here before dropping into the naming screen.
	GameState.unlock_basic_moves()
	_show_gym_naming_screen()
	
# ---------------------------------------------------------------------------
# Fight record factories
# ---------------------------------------------------------------------------

func _make_bar_fight_record() -> FightRecord:
	var record                  := FightRecord.new()
	record.display_name          = "Bar Fight"
	record.fight_id              = "bar_fight"
	record.battle_data           = load(BAR_FIGHT_DATA) as BattleData
	record.money_reward          = 0
	record.is_required           = true
	record.flags_on_completion   = ["bar_fight_complete"]
	return record


func _make_spar_record() -> FightRecord:
	var opp                    := FighterData.new()
	opp.fighter_name            = "Marco"
	opp.max_health              = 80.0
	opp.max_stamina             = 80.0
	opp.queue_size              = 1
	opp.randomness_reduction    = 0.0
	opp.reflex_level            = 0
	opp.aggression              = 0.35
	opp.perception              = 0.0
	opp.moves_folder            = BOXING_MOVES

	var bd                 := BattleData.new()
	bd.opponent             = opp
	bd.background_image     = "res://assets/backgrounds/bg_tutorial_gym_interior.png"

	var record             := FightRecord.new()
	record.display_name     = "Sparring Session"
	record.fight_id         = "tutorial_spar"
	record.battle_data      = bd
	record.money_reward     = 0
	record.is_spar          = true
	return record


func _make_gym_owner_record() -> FightRecord:
	var opp                    := FighterData.new()
	opp.fighter_name            = "Coach Reyes"
	opp.max_health              = 130.0
	opp.max_stamina             = 110.0
	opp.queue_size              = 1
	opp.randomness_reduction    = 0.35
	opp.reflex_level            = 0
	opp.aggression              = 0.55
	opp.perception              = 0.0
	opp.moves_folder            = BOXING_MOVES

	var bd                 := BattleData.new()
	bd.opponent             = opp
	bd.pre_fight_dialogue   = GYM_OWNER_PRE_FIGHT_DIALOGUE
	bd.win_dialogue         = GYM_OWNER_WIN_DIALOGUE
	bd.loss_dialogue        = GYM_OWNER_LOSS_DIALOGUE
	bd.background_image     = "res://assets/backgrounds/bg_tutorial_gym_interior.png"

	var record                := FightRecord.new()
	record.display_name        = "Spar with Coach Reyes"
	record.fight_id            = "tutorial_gym_owner"
	record.battle_data         = bd
	record.money_reward        = 0
	record.flags_on_completion = ["gym_owner_fight_complete"]
	return record


# ---------------------------------------------------------------------------
# Dialogue helpers
# ---------------------------------------------------------------------------

func _start_dialogue(path: String, on_done: Callable) -> void:
	_dialogue_box = preload("res://scenes/ui/dialogue_box.tscn").instantiate()
	add_child(_dialogue_box)
	_dialogue_box.show_at()
	DialogueManager.dialogue_ended.connect(on_done, CONNECT_ONE_SHOT)
	DialogueManager.start_dialogue(path)


func _cleanup_dialogue() -> void:
	if _dialogue_box != null:
		_dialogue_box.queue_free()
		_dialogue_box = null


# ---------------------------------------------------------------------------
# UI builder helpers  (mirrors the style of the old _show_stub_message)
# ---------------------------------------------------------------------------

func _make_canvas() -> CanvasLayer:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var bg      := ColorRect.new()
	bg.color     = Color(0.05, 0.05, 0.08)
	bg.size      = Vector2(1280, 720)
	canvas.add_child(bg)
	return canvas


func _cleanup_overlay() -> void:
	if _overlay_canvas != null:
		_overlay_canvas.queue_free()
		_overlay_canvas = null


func _make_label(text: String, pos: Vector2, font_size: int,
		color: Color, font: FontFile) -> Label:
	var label := Label.new()
	label.text     = text
	label.position = pos
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, pos: Vector2, font: FontFile) -> Button:
	var btn                    := Button.new()
	btn.text                    = text
	btn.position                = pos
	btn.custom_minimum_size     = Vector2(200, 48)
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 12)
	return btn
