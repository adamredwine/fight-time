extends Node

## Main menu scene. All UI built in code.
## Attach to a Node-root scene saved as res://scenes/main_menu.tscn.

const FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"
const BG_COLOR  := Color(0.05, 0.05, 0.08)
const PANEL_COLOR := Color(0.0, 0.0, 0.0, 0.85)

var _font: Font


func _ready() -> void:
	_font = load(FONT_PATH)
	_build_ui()


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	# Background
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.size  = Vector2(1280, 720)
	canvas.add_child(bg)

	# Title panel
	var title_panel := ColorRect.new()
	title_panel.color    = PANEL_COLOR
	title_panel.size     = Vector2(900, 110)
	title_panel.position = Vector2(190, 100)
	canvas.add_child(title_panel)

	var title_border := _make_border(title_panel.position, title_panel.size)
	canvas.add_child(title_border)

	var title_label := _make_label("MARTIAL ARTS ROGUELIKE", Vector2(210, 130), 24,
			Color(1.0, 0.85, 0.0))
	canvas.add_child(title_label)

	var subtitle := _make_label("BUILD YOUR GYM. FIGHT YOUR WAY UP.", Vector2(280, 175), 10,
			Color(0.75, 0.75, 0.75))
	canvas.add_child(subtitle)

	# Button panel — expanded to fit five buttons
	var btn_panel := ColorRect.new()
	btn_panel.color    = PANEL_COLOR
	btn_panel.size     = Vector2(400, 320)
	btn_panel.position = Vector2(440, 260)
	canvas.add_child(btn_panel)

	var btn_border := _make_border(btn_panel.position, btn_panel.size)
	canvas.add_child(btn_border)

	var btn_y       := 285.0
	var btn_spacing := 52.0

	_add_menu_button(canvas, "NEW GAME",  Vector2(490, btn_y),                      _on_new_game)
	_add_menu_button(canvas, "TUTORIAL",  Vector2(490, btn_y + btn_spacing),        _on_tutorial)
	_add_menu_button(canvas, "CONTINUE",  Vector2(490, btn_y + btn_spacing * 2),
			_on_continue, not GameState.has_save())
	_add_menu_button(canvas, "SETTINGS",  Vector2(490, btn_y + btn_spacing * 3),    _on_stub, true)
	_add_menu_button(canvas, "QUIT",      Vector2(490, btn_y + btn_spacing * 4),    _on_quit)

# ---------------------------------------------------------------------------
# Button callbacks
# ---------------------------------------------------------------------------

func _on_new_game() -> void:
	SceneCoordinator.start_new_game_no_tutorial()

func _on_tutorial() -> void:
	SceneCoordinator.start_new_game()

func _on_continue() -> void:
	SceneCoordinator.continue_game()

func _on_stub() -> void:
	pass   # Not yet implemented

func _on_quit() -> void:
	get_tree().quit()


# ---------------------------------------------------------------------------
# UI helpers
# ---------------------------------------------------------------------------

func _make_label(text: String, pos: Vector2, size: int = 14,
		color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text     = text
	label.position = pos
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _add_menu_button(canvas: CanvasLayer, text: String, pos: Vector2,
		callback: Callable, disabled: bool = false) -> void:
	var btn := Button.new()
	btn.text                 = text
	btn.position             = pos
	btn.custom_minimum_size  = Vector2(300, 44)
	btn.disabled             = disabled
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 14)
	if disabled:
		btn.modulate = Color(0.45, 0.45, 0.45)
	else:
		btn.pressed.connect(callback)
	canvas.add_child(btn)


func _make_border(pos: Vector2, size: Vector2, thickness: float = 2.0) -> Node2D:
	# Draws a simple rectangular border using four ColorRects.
	var container := Node2D.new()
	var rects := [
		[pos,                                      Vector2(size.x, thickness)],
		[pos + Vector2(0, size.y - thickness),     Vector2(size.x, thickness)],
		[pos,                                      Vector2(thickness, size.y)],
		[pos + Vector2(size.x - thickness, 0),     Vector2(thickness, size.y)],
	]
	for r in rects:
		var rect := ColorRect.new()
		rect.position = r[0]
		rect.size     = r[1]
		rect.color    = Color.WHITE
		container.add_child(rect)
	return container
