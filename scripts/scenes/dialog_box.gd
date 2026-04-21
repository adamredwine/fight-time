extends CanvasLayer

const FONT_PATH = "res://assets/fonts/PressStart2P-Regular.ttf"
const PANEL_HEIGHT = 200.0
const PANEL_WIDTH  = 1280.0
const BORDER_COLOR  = Color(1.0, 1.0, 1.0, 1.0)
const BG_COLOR      = Color(0.0, 0.0, 0.0, 0.85)
const SPEAKER_COLOR = Color(1.0, 0.9, 0.0, 1.0)
const TEXT_COLOR    = Color(1.0, 1.0, 1.0, 1.0)
const CHOICE_NORMAL_COLOR    = Color(0.15, 0.15, 0.15, 1.0)
const CHOICE_HIGHLIGHT_COLOR = Color(0.35, 0.20, 0.0,  1.0)
const CHOICE_BORDER_COLOR    = Color(1.0,  0.9,  0.0,  1.0)

var _panel:          ColorRect
var _border:         ColorRect
var _speaker_label:  Label
var _body_label:     Label
var _choice_container: VBoxContainer
var _advance_arrow:  Label
var _blink_timer:    float = 0.0
var _font:           FontFile


func _ready() -> void:
	_load_font()
	_build_ui()
	_connect_signals()
	hide()


func _process(delta: float) -> void:
	_blink_timer += delta
	if _blink_timer >= 0.5:
		_blink_timer = 0.0
		_advance_arrow.visible = not _advance_arrow.visible


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func show_at(y_position: float = 520.0) -> void:
	_panel.position.y  = y_position
	_border.position.y = y_position - 2.0
	show()


func hide_box() -> void:
	hide()


# ---------------------------------------------------------------------------
# UI Construction
# ---------------------------------------------------------------------------

func _load_font() -> void:
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	else:
		push_error("DialogueBox: font not found at %s" % FONT_PATH)


func _build_ui() -> void:
	# --- Border (slightly larger than panel, drawn behind it) ---
	_border = ColorRect.new()
	_border.color = BORDER_COLOR
	_border.size  = Vector2(PANEL_WIDTH + 4.0, PANEL_HEIGHT + 4.0)
	_border.position = Vector2(-2.0, 518.0)
	add_child(_border)

	# --- Main panel ---
	_panel = ColorRect.new()
	_panel.color    = BG_COLOR
	_panel.size     = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	_panel.position = Vector2(0.0, 520.0)
	add_child(_panel)

	# --- Speaker name ---
	_speaker_label = Label.new()
	_speaker_label.position = Vector2(20.0, 530.0)
	_speaker_label.add_theme_color_override("font_color", SPEAKER_COLOR)
	_speaker_label.add_theme_font_override("font", _font)
	_speaker_label.add_theme_font_size_override("font_size", 12)
	add_child(_speaker_label)

	# --- Body text ---
	_body_label = Label.new()
	_body_label.position          = Vector2(20.0, 558.0)
	_body_label.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0.0)
	_body_label.autowrap_mode     = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_color_override("font_color", TEXT_COLOR)
	_body_label.add_theme_font_override("font", _font)
	_body_label.add_theme_font_size_override("font_size", 10)
	add_child(_body_label)

	# --- Choice container ---
	_choice_container = VBoxContainer.new()
	_choice_container.position = Vector2(20.0, 558.0)
	_choice_container.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0.0)
	add_child(_choice_container)

	# --- Advance arrow ---
	_advance_arrow = Label.new()
	_advance_arrow.text     = "▶"
	_advance_arrow.position = Vector2(PANEL_WIDTH - 40.0, 690.0)
	_advance_arrow.add_theme_color_override("font_color", SPEAKER_COLOR)
	_advance_arrow.add_theme_font_override("font", _font)
	_advance_arrow.add_theme_font_size_override("font_size", 12)
	add_child(_advance_arrow)


func _build_choice_button(text: String, index: int) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(PANEL_WIDTH - 40.0, 0.0)
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", TEXT_COLOR)
	btn.add_theme_color_override("font_hover_color", SPEAKER_COLOR)

	var normal_sb  = StyleBoxFlat.new()
	normal_sb.bg_color     = CHOICE_NORMAL_COLOR
	normal_sb.border_width_left   = 2
	normal_sb.border_width_right  = 2
	normal_sb.border_width_top    = 2
	normal_sb.border_width_bottom = 2
	normal_sb.border_color = CHOICE_BORDER_COLOR

	var hover_sb = StyleBoxFlat.new()
	hover_sb.bg_color      = CHOICE_HIGHLIGHT_COLOR
	hover_sb.border_width_left   = 2
	hover_sb.border_width_right  = 2
	hover_sb.border_width_top    = 2
	hover_sb.border_width_bottom = 2
	hover_sb.border_color  = CHOICE_BORDER_COLOR

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover",  hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.pressed.connect(_on_choice_pressed.bind(index))
	return btn


# ---------------------------------------------------------------------------
# Signal Wiring
# ---------------------------------------------------------------------------

func _connect_signals() -> void:
	DialogueManager.node_advanced.connect(_on_node_advanced)
	DialogueManager.choices_presented.connect(_on_choices_presented)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)


# ---------------------------------------------------------------------------
# Signal Handlers
# ---------------------------------------------------------------------------

func _on_node_advanced(speaker: String, text: String) -> void:
	_clear_choices()
	_speaker_label.text = speaker
	_body_label.text    = text
	_body_label.visible = true
	_advance_arrow.visible = true
	_blink_timer = 0.0


func _on_choices_presented(choices: Array) -> void:
	_body_label.visible    = false
	_advance_arrow.visible = false
	_clear_choices()
	for i in range(choices.size()):
		var btn = _build_choice_button(choices[i].get("text", ""), i)
		_choice_container.add_child(btn)


func _on_dialogue_ended(_dialogue_id: String) -> void:
	hide_box()


func _on_choice_pressed(index: int) -> void:
	DialogueManager.advance(index)


func _clear_choices() -> void:
	for child in _choice_container.get_children():
		child.queue_free()


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not DialogueManager.is_active():
		return
	if _choice_container.get_child_count() > 0:
		return
	if event.is_action_pressed("ui_accept"):
		DialogueManager.advance()
