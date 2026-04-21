extends Node2D

const WINDOW_W: float = 1280.0
const WINDOW_H: float = 720.0

const PLAYER_SPRITE_POS   = Vector2(720, 500)
const OPPONENT_SPRITE_POS = Vector2(950, 500)
const SPRITE_SCALE        = Vector2(1.0, 1.0)
const HIT_FLASH_DURATION: float = 0.15

# --- UI references ---
var player_name_label: Label
var player_health_bar: ProgressBar
var player_stamina_bar: ProgressBar
var opponent_name_label: Label
var opponent_health_bar: ProgressBar
var opponent_stamina_bar: ProgressBar
var combat_log: RichTextLabel
var move_menu: VBoxContainer
var phase_label: Label
var telegraph_label: Label
var restart_button: Button
signal restart_requested
var _canvas: CanvasLayer

# --- Sprite references ---
var player_sprite: Node
var opponent_sprite: Node

# --- Texture cache ---
var player_textures: Dictionary = {}
var opponent_textures: Dictionary = {}

# --- Fight state ---
var player_data: FighterData
var opponent_data: FighterData
var selected_moves: Array[MoveData] = []
var current_queue_size: int = 1
var waiting_for_input: bool = false
var _background_path: String = ""

# --- Last resolved queues (for pose determination) ---
var _last_player_queue: Array[MoveData] = []
var _last_opponent_queue: Array[MoveData] = []

# --- Hit flash timers ---
var player_flash_timer: float = 0.0
var opponent_flash_timer: float = 0.0

func init(p_data: FighterData, o_data: FighterData, bg_path: String = "") -> void:
	player_data      = p_data
	opponent_data    = o_data
	_background_path = bg_path

func _ready() -> void:
	_load_fighter_textures()
	_build_ui()
	_connect_signals()
	_load_fighters()

func _process(delta: float) -> void:
	_tick_hit_flash(delta)


# ---------------------------------------------------------------------------
# Asset Loading
# ---------------------------------------------------------------------------

func _load_fighter_textures() -> void:
	var poses = ["neutral", "attack", "block", "hit", "kick"]
	for pose in poses:
		var pp = "res://assets/fighters/player_%s.svg" % pose
		var op = "res://assets/fighters/opponent_%s.svg" % pose
		if ResourceLoader.exists(pp):
			player_textures[pose] = load(pp)
		if ResourceLoader.exists(op):
			opponent_textures[pose] = load(op)

# ---------------------------------------------------------------------------
# UI Construction
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	_canvas = CanvasLayer.new()
	add_child(_canvas)

	# --- Background ---
	var bg_tex: Texture2D = null
	if _background_path != "":
		bg_tex = load(_background_path) as Texture2D
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.texture      = bg_tex
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.size         = Vector2(WINDOW_W, WINDOW_H)
		bg.position     = Vector2.ZERO
		_canvas.add_child(bg)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.05, 0.05, 0.08)
		bg.size  = Vector2(WINDOW_W, WINDOW_H)
		_canvas.add_child(bg)

	# --- Player status (top left) ---
	var ps = _build_status_panel(_canvas, Vector2(10, 8), false)
	player_name_label  = ps[0]
	player_health_bar  = ps[1]
	player_stamina_bar = ps[2]

	# --- Opponent status (top right) ---
	var os = _build_status_panel(_canvas, Vector2(650, 8), true)
	opponent_name_label  = os[0]
	opponent_health_bar  = os[1]
	opponent_stamina_bar = os[2]

	# --- Phase label (top center) ---
	phase_label = Label.new()
	phase_label.position = Vector2(490, 12)
	phase_label.custom_minimum_size = Vector2(300, 0)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_label.text = "Starting fight..."
	_canvas.add_child(phase_label)

	# --- Telegraph hint (below phase label) ---
	telegraph_label = Label.new()
	telegraph_label.position = Vector2(490, 38)
	telegraph_label.custom_minimum_size = Vector2(300, 0)
	telegraph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	telegraph_label.text = ""
	_canvas.add_child(telegraph_label)

	# --- Fighter sprites ---
	player_sprite   = _build_fighter_sprite(_canvas, PLAYER_SPRITE_POS,
											player_textures, false)
	opponent_sprite = _build_fighter_sprite(_canvas, OPPONENT_SPRITE_POS,
											opponent_textures, true)

	# --- Move menu (left side, below status bars) ---
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(10, 220)
	scroll.custom_minimum_size = Vector2(300, 440)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_canvas.add_child(scroll)

	move_menu = VBoxContainer.new()
	move_menu.custom_minimum_size = Vector2(290, 0)
	scroll.add_child(move_menu)

	# --- Combat log (hidden — data is retained but not displayed) ---
	combat_log = RichTextLabel.new()
	combat_log.position = Vector2(10, 470)
	combat_log.custom_minimum_size = Vector2(600, 240)
	combat_log.scroll_active = true
	combat_log.bbcode_enabled = true
	combat_log.visible = false
	_canvas.add_child(combat_log)

	# --- Restart button (bottom right, hidden until fight ends) ---
	restart_button = Button.new()
	restart_button.text = "Restart Fight"
	restart_button.position = Vector2(1100, 670)
	restart_button.visible = false
	_canvas.add_child(restart_button)


## Hides or shows all fight UI. Use this instead of hide()/show() on the node,
## because CanvasLayer ignores parent Node2D visibility.
func set_fight_visible(visible_flag: bool) -> void:
	if _canvas != null:
		_canvas.visible = visible_flag


func _build_status_panel(canvas: CanvasLayer, pos: Vector2,
						  right_align: bool) -> Array:
	var container = VBoxContainer.new()
	container.position = pos
	container.custom_minimum_size = Vector2(480, 0)
	canvas.add_child(container)

	var name_label = Label.new()
	name_label.text = "Fighter"
	if right_align:
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	container.add_child(name_label)

	var health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(480, 22)
	health_bar.max_value = 100
	health_bar.value = 100
	health_bar.modulate = Color(1.0, 0.2, 0.2)
	container.add_child(health_bar)

	var stamina_bar = ProgressBar.new()
	stamina_bar.custom_minimum_size = Vector2(480, 14)
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.modulate = Color(1.0, 0.85, 0.0)
	container.add_child(stamina_bar)

	return [name_label, health_bar, stamina_bar]


func _build_fighter_sprite(canvas: CanvasLayer, pos: Vector2,
							textures: Dictionary, flip: bool) -> Node:
	if textures.has("neutral"):
		var sprite = Sprite2D.new()
		sprite.texture = textures["neutral"]
		sprite.position = pos
		sprite.scale = SPRITE_SCALE
		sprite.flip_h = flip
		canvas.add_child(sprite)
		return sprite
	else:
		var rect = ColorRect.new()
		rect.size = Vector2(80, 160)
		rect.position = pos - Vector2(40, 160)
		rect.color = Color(0.2, 0.5, 1.0) if not flip else Color(1.0, 0.3, 0.3)
		canvas.add_child(rect)
		return rect


# ---------------------------------------------------------------------------
# Signal Wiring
# ---------------------------------------------------------------------------

func _connect_signals() -> void:
	CombatManager.opponent_telegraphed.connect(_on_opponent_telegraphed)
	CombatManager.request_player_input.connect(_on_request_player_input)
	CombatManager.phase_resolved.connect(_on_phase_resolved)
	CombatManager.fight_ended.connect(_on_fight_ended)
	restart_button.pressed.connect(_on_restart_pressed)


func _on_restart_pressed() -> void:
	emit_signal("restart_requested")

# ---------------------------------------------------------------------------
# Fighter Loading
# ---------------------------------------------------------------------------

func _load_fighters() -> void:
	if player_data == null:
		player_data = load("res://data/fighters/fighter_player.tres")
	if opponent_data == null:
		opponent_data = load("res://data/fighters/fighter_opponent.tres")
	player_name_label.text   = player_data.fighter_name
	opponent_name_label.text = opponent_data.fighter_name


# ---------------------------------------------------------------------------
# Signal Handlers
# ---------------------------------------------------------------------------

func _on_request_player_input(available_moves: Array, queue_size: int) -> void:
	telegraph_label.text = ""
	selected_moves.clear()
	current_queue_size = queue_size
	waiting_for_input = true
	phase_label.text = "Select %d move(s):" % queue_size
	_set_pose(player_sprite, player_textures, "neutral")
	_set_pose(opponent_sprite, opponent_textures, "neutral")
	_populate_move_menu(available_moves)


func _on_opponent_telegraphed(region: int, reliable: bool) -> void:
	var region_name = MoveData.Region.keys()[region]
	if reliable:
		telegraph_label.text = "Opponent seems focused on %s." % region_name
		telegraph_label.modulate = Color(1.0, 1.0, 0.5)
	else:
		telegraph_label.text = "You sense something... %s?" % region_name
		telegraph_label.modulate = Color(0.7, 0.7, 0.7)


func _on_phase_resolved(results: Array) -> void:
	waiting_for_input = false
	_clear_move_menu()

	var player_took_damage   = false
	var opponent_took_damage = false

	for result in results:
		var log_line: String = result.get("log", "")
		var p_dmg: float     = result.get("player_damage", 0.0)
		var o_dmg: float     = result.get("opponent_damage", 0.0)
		if log_line != "":
			_log(log_line)
		if p_dmg > 0.0:
			_log("[color=red]You took %.1f damage.[/color]" % p_dmg)
			player_took_damage = true
		if o_dmg > 0.0:
			_log("[color=green]Opponent took %.1f damage.[/color]" % o_dmg)
			opponent_took_damage = true

	# Determine poses from last submitted queues
	var player_pose   = _pose_from_queue(_last_player_queue,   player_took_damage)
	var opponent_pose = _pose_from_queue(_last_opponent_queue, opponent_took_damage)
	_set_pose(player_sprite,   player_textures,   player_pose)
	_set_pose(opponent_sprite, opponent_textures, opponent_pose)

	if player_took_damage:
		player_flash_timer = HIT_FLASH_DURATION
	if opponent_took_damage:
		opponent_flash_timer = HIT_FLASH_DURATION

	_update_status_bars()
	phase_label.text = "Phase resolved — next phase:"


func _on_fight_ended(winner: FighterData, method: String) -> void:
	_clear_move_menu()
	_update_status_bars()

	if method == "draw":
		phase_label.text = "Draw!"
		_log("[b]The fight ends in a draw![/b]")
	elif method == "knockout":
		phase_label.text = "%s wins by knockout!" % winner.fighter_name
		_log("[b]%s wins by knockout![/b]" % winner.fighter_name)
		if winner == player_data:
			_set_pose(opponent_sprite, opponent_textures, "hit")
		else:
			_set_pose(player_sprite, player_textures, "hit")
	elif method == "decision":
		phase_label.text = "%s wins by decision!" % winner.fighter_name
		_log("[b]%s wins on points after %d phases.[/b]" % \
			[winner.fighter_name, CombatManager._phase_count])
	elif method == "narrative":
		phase_label.text = "%s wins!" % winner.fighter_name
		_log("[b]%s wins![/b]" % winner.fighter_name)

	restart_button.visible = true


# ---------------------------------------------------------------------------
# UI Helpers
# ---------------------------------------------------------------------------

func _populate_move_menu(available_moves: Array) -> void:
	_clear_move_menu()
	for move in available_moves:
		var btn        := Button.new()
		var can_afford: bool = (
			move.action_type == MoveData.ActionType.BLOCK or
			player_data.current_stamina >= move.stamina_cost
		)
		btn.text = "%s  [%s | %s]" % [
			move.move_name,
			MoveData.ActionType.keys()[move.action_type],
			MoveData.Region.keys()[move.region],
		]
		btn.custom_minimum_size = Vector2(280, 0)
		btn.disabled            = not can_afford
		if not can_afford:
			btn.modulate = Color(0.5, 0.5, 0.5)
		btn.pressed.connect(_on_move_selected.bind(move))
		move_menu.add_child(btn)


func _clear_move_menu() -> void:
	for child in move_menu.get_children():
		child.queue_free()


func _on_move_selected(move: MoveData) -> void:
	if not waiting_for_input:
		return
	selected_moves.append(move)
	_log("You selected: %s" % move.move_name)
	if selected_moves.size() >= current_queue_size:
		waiting_for_input = false
		_last_player_queue   = selected_moves.duplicate()
		_last_opponent_queue = CombatManager._opponent_queue.duplicate()
		_clear_move_menu()
		phase_label.text = "Resolving..."
		CombatManager.submit_player_queue(selected_moves)


func _update_status_bars() -> void:
	player_health_bar.max_value    = player_data.max_health
	player_health_bar.value        = player_data.current_health
	player_stamina_bar.max_value   = player_data.max_stamina
	player_stamina_bar.value       = player_data.current_stamina
	opponent_health_bar.max_value  = opponent_data.max_health
	opponent_health_bar.value      = opponent_data.current_health
	opponent_stamina_bar.max_value = opponent_data.max_stamina
	opponent_stamina_bar.value     = opponent_data.current_stamina


func _log(text: String) -> void:
	combat_log.append_text(text + "\n")


# ---------------------------------------------------------------------------
# Sprite / Pose Management
# ---------------------------------------------------------------------------

func _pose_from_queue(queue: Array[MoveData], took_damage: bool) -> String:
	if took_damage:
		return "hit"
	if queue.is_empty():
		return "neutral"
	# Use the first move in the queue as the representative pose
	var move = queue[0]
	if move.action_type == MoveData.ActionType.BLOCK:
		return "block"
	# Distinguish kick vs punch by region
	if move.action_type == MoveData.ActionType.ATTACK:
		if move.region == MoveData.Region.LOW:
			return "kick" if player_textures.has("kick") else "attack"
		return "attack"
	return "neutral"


func _set_pose(sprite_node: Node, textures: Dictionary, pose: String) -> void:
	if sprite_node is Sprite2D and textures.has(pose):
		sprite_node.texture = textures[pose]


func _tick_hit_flash(delta: float) -> void:
	if player_flash_timer > 0.0:
		player_flash_timer -= delta
		var t = clampf(player_flash_timer / HIT_FLASH_DURATION, 0.0, 1.0)
		if player_sprite is Sprite2D:
			player_sprite.modulate = Color(1.0, 1.0 - t * 0.8, 1.0 - t * 0.8)
		elif player_sprite is ColorRect:
			player_sprite.color = Color(1.0, 1.0 - t * 0.6, 1.0 - t * 0.6)
		if player_flash_timer <= 0.0:
			if player_sprite is Sprite2D:
				player_sprite.modulate = Color(1, 1, 1)
			elif player_sprite is ColorRect:
				player_sprite.color = Color(0.2, 0.5, 1.0)

	if opponent_flash_timer > 0.0:
		opponent_flash_timer -= delta
		var t = clampf(opponent_flash_timer / HIT_FLASH_DURATION, 0.0, 1.0)
		if opponent_sprite is Sprite2D:
			opponent_sprite.modulate = Color(1.0, 1.0 - t * 0.8, 1.0 - t * 0.8)
		elif opponent_sprite is ColorRect:
			opponent_sprite.color = Color(1.0, 1.0 - t * 0.6, 0.3 - t * 0.3)
		if opponent_flash_timer <= 0.0:
			if opponent_sprite is Sprite2D:
				opponent_sprite.modulate = Color(1, 1, 1)
			elif opponent_sprite is ColorRect:
				opponent_sprite.color = Color(1.0, 0.3, 0.3)
