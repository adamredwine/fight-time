extends Node

## Season end summary screen.
## Reads season stats from GameState and presents them before the next season begins.
## Attach to a Node root scene saved as res://scenes/season_end_screen.tscn.

func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var font: FontFile = load("res://assets/fonts/PressStart2P-Regular.ttf")
	var season_name: String = (GameState.current_season.season_name
			if GameState.current_season != null else "Season")

	var canvas := CanvasLayer.new()
	add_child(canvas)

	# Background
	var bg      := ColorRect.new()
	bg.color     = Color(0.03, 0.03, 0.06)
	bg.size      = Vector2(1280, 720)
	canvas.add_child(bg)

	# Gold divider line
	var line      := ColorRect.new()
	line.color     = Color(1.0, 0.82, 0.1)
	line.position  = Vector2(240, 200)
	line.size      = Vector2(800, 2)
	canvas.add_child(line)

	# Title
	var title := _make_label(season_name.to_upper() + " COMPLETE",
			Vector2(0, 130), 18, Color(1.0, 0.82, 0.1), font)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1280, 50)
	canvas.add_child(title)

	# W/L record
	var record_label := _make_label(
			"RECORD   %d W  /  %d L" % [GameState.season_wins, GameState.season_losses],
			Vector2(0, 260), 14, Color.WHITE, font)
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_label.size = Vector2(1280, 40)
	canvas.add_child(record_label)

	# Money earned this season
	var earned_label := _make_label(
			"EARNINGS   %s" % GameState.format_money(GameState.season_money_earned),
			Vector2(0, 320), 14, Color.WHITE, font)
	earned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	earned_label.size = Vector2(1280, 40)
	canvas.add_child(earned_label)

	# Total gym funds
	var funds_label := _make_label(
			"GYM FUNDS   %s" % GameState.format_money(GameState.gym_data.money),
			Vector2(0, 380), 12, Color(0.65, 0.65, 0.65), font)
	funds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	funds_label.size = Vector2(1280, 40)
	canvas.add_child(funds_label)

	# Divider
	var line2      := ColorRect.new()
	line2.color     = Color(1.0, 0.82, 0.1)
	line2.position  = Vector2(240, 460)
	line2.size      = Vector2(800, 2)
	canvas.add_child(line2)

	# Next season button
	var btn                    := Button.new()
	btn.text                    = "BEGIN NEXT SEASON"
	btn.position                = Vector2(440, 500)
	btn.custom_minimum_size     = Vector2(400, 54)
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 13)
	btn.pressed.connect(_on_next_season_pressed)
	canvas.add_child(btn)


func _make_label(text: String, pos: Vector2, font_size: int,
		color: Color, font: FontFile) -> Label:
	var label := Label.new()
	label.text     = text
	label.position = pos
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_next_season_pressed() -> void:
	SceneCoordinator.start_next_season()
