extends Node

## Debug autoload. Set DEBUG = false before shipping.
## Press F1 at any time during play to toggle the debug panel.
## This is the one permitted exception to the SceneCoordinator-only rule
## for change_scene_to_file — debug jumps are intentional and clearly marked.

const DEBUG := true

var _canvas: CanvasLayer
var _panel_visible: bool = false
var _font: Font


func _ready() -> void:
	if not DEBUG:
		return
	_font = load("res://assets/fonts/PressStart2P-Regular.ttf")
	_build_panel()


func _unhandled_input(event: InputEvent) -> void:
	if not DEBUG:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			_toggle_panel()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# Panel visibility
# ---------------------------------------------------------------------------

func _toggle_panel() -> void:
	_panel_visible  = not _panel_visible
	_canvas.visible = _panel_visible


# ---------------------------------------------------------------------------
# Panel construction
# ---------------------------------------------------------------------------

func _build_panel() -> void:
	_canvas         = CanvasLayer.new()
	_canvas.layer   = 100
	_canvas.visible = false
	add_child(_canvas)

	var overlay       := ColorRect.new()
	overlay.color      = Color(0, 0, 0, 0.65)
	overlay.size       = Vector2(1280, 720)
	_canvas.add_child(overlay)

	var panel          := ColorRect.new()
	panel.color         = Color(0.04, 0.04, 0.08, 0.97)
	panel.size          = Vector2(860, 580)
	panel.position      = Vector2(210, 70)
	_canvas.add_child(panel)

	for r in _border_rects(panel.position, panel.size):
		_canvas.add_child(r)

	var title := _make_label("[ DEBUG PANEL ]", Vector2(0, 84), 13, Color(1.0, 0.3, 0.3))
	title.size = Vector2(1280, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_canvas.add_child(title)

	var hint := _make_label("F1 to close", Vector2(0, 112), 8, Color(0.45, 0.45, 0.45))
	hint.size = Vector2(1280, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_canvas.add_child(hint)

	var divider         := ColorRect.new()
	divider.color        = Color(1, 1, 1, 0.15)
	divider.size         = Vector2(1, 500)
	divider.position     = Vector2(640, 140)
	_canvas.add_child(divider)

	_build_left_column()
	_build_right_column()


func _build_left_column() -> void:
	_make_section_header("TUTORIAL STEPS", Vector2(230, 143))

	var steps: Array = [
		["Step 0  — Bar Intro",       0],
		["Step 2  — Post Bar Fight",  2],
		["Step 3  — Gym Tour",        3],
		["Step 4  — Spar Loop",       4],
		["Step 7  — Post Gym Owner",  7],
		["Step 8  — Found Gym",       8],
		["Step 10 — Name Gym Only",  10],
	]
	var y := 168.0
	for entry in steps:
		var btn := _make_button(entry[0], Vector2(230, y), 260)
		btn.pressed.connect(_jump_to_tutorial_step.bind(entry[1]))
		_canvas.add_child(btn)
		y += 44.0


func _build_right_column() -> void:
	# --- Game state jumps ---
	_make_section_header("GAME STATE", Vector2(660, 143))

	var hub_btn := _make_button("Hub — Season 1", Vector2(660, 168), 260)
	hub_btn.pressed.connect(_jump_to_hub)
	_canvas.add_child(hub_btn)

	var end_btn := _make_button("Season End Screen", Vector2(660, 212), 260)
	end_btn.pressed.connect(_jump_to_season_end)
	_canvas.add_child(end_btn)

	# --- Test fights ---
	_make_section_header("TEST FIGHTS", Vector2(660, 278))

	var fights: Array = [
		["Easy   (80 hp / 0.3 aggr)",   80.0,  80.0,  0.3],
		["Medium (100 hp / 0.5 aggr)",  100.0, 100.0, 0.5],
		["Hard   (130 hp / 0.75 aggr)", 130.0, 120.0, 0.75],
	]
	var y := 303.0
	for entry in fights:
		var btn := _make_button(entry[0], Vector2(660, y), 260)
		btn.pressed.connect(_launch_test_fight.bind(entry[1], entry[2], entry[3]))
		_canvas.add_child(btn)
		y += 44.0

	# --- Fight controls (active during a fight) ---
	_make_section_header("FIGHT CONTROLS", Vector2(660, 443))

	var win_btn := _make_button("Force WIN", Vector2(660, 463), 125)
	win_btn.pressed.connect(_force_win)
	_canvas.add_child(win_btn)

	var lose_btn := _make_button("Force LOSE", Vector2(795, 463), 125)
	lose_btn.pressed.connect(_force_lose)
	_canvas.add_child(lose_btn)


# ---------------------------------------------------------------------------
# Debug actions
# ---------------------------------------------------------------------------

func _jump_to_tutorial_step(step: int) -> void:
	GameState.initialize_new_game()
	GameState.tutorial_step = step
	GameState.save()
	_toggle_panel()
	get_tree().change_scene_to_file("res://scenes/screens/tutorial_sequence.tscn")


func _jump_to_hub() -> void:
	GameState.initialize_new_game()
	GameState.set_flag("tutorial_complete")
	GameState.unlock_basic_moves()
	GameState.gym_data.gym_name     = "Debug Gym"
	GameState.gym_data.money        = 50000   # $500.00 in cents
	GameState.current_season_number = 1
	GameState.current_season        = SeasonGenerator.generate_season(1)
	GameState.current_season_path   = "generated"
	GameState.save()
	_toggle_panel()
	SceneCoordinator.open_hub()


func _jump_to_season_end() -> void:
	GameState.initialize_new_game()
	GameState.set_flag("tutorial_complete")
	GameState.unlock_basic_moves()
	GameState.gym_data.gym_name   = "Debug Gym"
	GameState.gym_data.money      = 80000   # $800.00 in cents
	GameState.season_wins         = 4
	GameState.season_losses       = 2
	GameState.season_money_earned = 45000   # $450.00 in cents
	GameState.current_season_number = 1
	GameState.current_season        = SeasonGenerator.generate_season(1)
	GameState.current_season_path   = "generated"
	GameState.save()
	_toggle_panel()
	get_tree().change_scene_to_file("res://scenes/screens/season_end_screen.tscn")


func _launch_test_fight(max_health: float, max_stamina: float, aggression: float) -> void:
	if not GameState.has_flag("tutorial_complete"):
		GameState.initialize_new_game()
		GameState.set_flag("tutorial_complete")
		GameState.unlock_basic_moves()
		GameState.gym_data.gym_name     = "Debug Gym"
		GameState.gym_data.money        = 50000   # $500.00 in cents
		GameState.current_season_number = 1
		GameState.current_season        = SeasonGenerator.generate_season(1)
		GameState.current_season_path   = "generated"

	var opp                 := FighterData.new()
	opp.fighter_name         = "Test Opponent"
	opp.max_health           = max_health
	opp.max_stamina          = max_stamina
	opp.queue_size           = 1
	opp.randomness_reduction = 0.0
	opp.reflex_level         = 0
	opp.aggression           = aggression
	opp.perception           = 0.0
	opp.moves_folder         = "res://data/moves/boxing"

	var bd      := BattleData.new()
	bd.opponent  = opp

	var record          := FightRecord.new()
	record.display_name  = "Test Fight"
	record.fight_id      = "debug_test_fight"
	record.battle_data   = bd
	record.money_reward  = 0

	SceneCoordinator.post_fight_scene = SceneCoordinator.GYM_HUB_SCENE
	_toggle_panel()
	SceneCoordinator.launch_fight(record)


func _force_win() -> void:
	_toggle_panel()
	CombatManager.force_end(CombatManager.player)


func _force_lose() -> void:
	_toggle_panel()
	CombatManager.force_end(CombatManager.opponent)


# ---------------------------------------------------------------------------
# UI helpers
# ---------------------------------------------------------------------------

func _make_section_header(text: String, pos: Vector2) -> void:
	var lbl := _make_label(text, pos, 9, Color(1.0, 0.85, 0.0))
	_canvas.add_child(lbl)


func _make_label(text: String, pos: Vector2, font_size: int,
		color: Color) -> Label:
	var lbl := Label.new()
	lbl.text     = text
	lbl.position = pos
	lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_button(text: String, pos: Vector2, width: float) -> Button:
	var btn := Button.new()
	btn.text                = text
	btn.position            = pos
	btn.custom_minimum_size = Vector2(width, 36)
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 8)
	return btn


func _border_rects(pos: Vector2, size: Vector2, thickness: float = 2.0) -> Array:
	var rects: Array = []
	var specs := [
		[pos,                                  Vector2(size.x, thickness)],
		[pos + Vector2(0, size.y - thickness), Vector2(size.x, thickness)],
		[pos,                                  Vector2(thickness, size.y)],
		[pos + Vector2(size.x - thickness, 0), Vector2(thickness, size.y)],
	]
	for s in specs:
		var r       := ColorRect.new()
		r.position   = s[0]
		r.size       = s[1]
		r.color      = Color(1.0, 0.3, 0.3, 0.8)
		rects.append(r)
	return rects
