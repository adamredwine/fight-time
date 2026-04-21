class_name CutsceneBase
extends Node

signal finished

const SCREEN_WIDTH  := 1280
const SCREEN_HEIGHT := 720

var _animation_player: AnimationPlayer
var _built := false


func _ready() -> void:
	_animation_player = AnimationPlayer.new()
	add_child(_animation_player)
	_animation_player.animation_finished.connect(_on_animation_finished)


# Override in each cutscene script to build nodes and register the animation.
func _build() -> void:
	pass


func play() -> void:
	if not _built:
		_build()
		_built = true
	_animation_player.play("main")


func skip() -> void:
	if _animation_player.has_animation("main"):
		var length := _animation_player.get_animation("main").length
		_animation_player.seek(length, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		skip()


func _on_animation_finished(_anim_name: String) -> void:
	finished.emit()


# ---------------------------------------------------------------------------
# Node factory helpers — use these in _build() to construct child nodes.
# ---------------------------------------------------------------------------

# Full-screen background rectangle. Add as the first child so it renders behind everything.
func _make_background(color: Color = Color.BLACK) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.size = Vector2(SCREEN_WIDTH, SCREEN_HEIGHT)
	rect.position = Vector2.ZERO
	return rect


# Sprite2D loaded from a texture path. position is the sprite's centre point.
func _make_sprite(texture_path: String, pos: Vector2, scale_vec: Vector2 = Vector2.ONE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(texture_path)
	sprite.position = pos
	sprite.scale = scale_vec
	return sprite


# Label using the project's retro font.
func _make_label(
		text:      String,
		pos:       Vector2,
		font_size: int   = 16,
		color:     Color = Color.WHITE
) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_override("font",
			load("res://assets/fonts/PressStart2P-Regular.ttf"))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


# Solid-colour panel (use for dialogue-style text boxes inside cutscenes).
func _make_panel(pos: Vector2, size: Vector2, color: Color = Color(0, 0, 0, 0.85)) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = pos
	rect.size = size
	rect.color = color
	return rect


# ---------------------------------------------------------------------------
# Animation helpers — use these in _build() after creating nodes.
#
# All track paths are relative to the AnimationPlayer's root node, which
# defaults to the AnimationPlayer's parent — i.e. the CutsceneBase instance.
# So a direct child named "PlayerSprite" is addressed as "PlayerSprite:property".
# ---------------------------------------------------------------------------

# Add a VALUE track and return its index. Pass keys with track_insert_key().
func _add_value_track(anim: Animation, track_path: String,
		interp: Animation.InterpolationType = Animation.INTERPOLATION_LINEAR) -> int:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, track_path)
	anim.track_set_interpolation_type(idx, interp)
	return idx


# Register the finished animation under the name "main" so play() and skip() can find it.
func _register_animation(anim: Animation) -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation("main", anim)
	_animation_player.add_animation_library("", lib)
