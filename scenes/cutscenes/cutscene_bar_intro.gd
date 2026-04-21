## cutscene_bar_intro.gd
##
## Example cutscene: bar fight introduction.
## Attach this script to a Node-root scene saved as:
##     res://scenes/cutscenes/cutscene_bar_intro.tscn
##
## Timeline (6.0 s total):
##   0.0 – 1.5  : fighter sprites slide in from opposite edges
##   1.6 – 2.4  : title panel and text fade in
##   2.4 – 5.0  : hold
##   5.0 – 6.0  : full-screen fade-to-black overlay
##
## IMPORTANT: Replace the texture paths below with your actual SVG asset paths.
## Sprite positions assume the sprite origin is at the sprite's centre.

extends CutsceneBase

# ── adjust these paths to match your actual asset locations ─────────────────
const PLAYER_TEXTURE   := "res://assets/fighters/player_neutral.svg"
const OPPONENT_TEXTURE := "res://assets/fighters/opponent_neutral.svg"
# ────────────────────────────────────────────────────────────────────────────

const FLOOR_Y       := 500          # vertical position of fighter feet area
const SPRITE_SCALE  := 2.0          # render size multiplier
const ANIM_DURATION := 6.0


func _build() -> void:
	# ── Background ──────────────────────────────────────────────────────────
	var bg := _make_background(Color(0.06, 0.03, 0.03))   # near-black, warm tint
	bg.name = "BG"
	add_child(bg)

	# ── Fighter sprites ─────────────────────────────────────────────────────
	# Player enters from the left; starts off-screen.
	var player := _make_sprite(PLAYER_TEXTURE,
			Vector2(-160, FLOOR_Y),
			Vector2(SPRITE_SCALE, SPRITE_SCALE))
	player.name = "PlayerSprite"
	add_child(player)

	# Opponent enters from the right; flipped horizontally to face left.
	var opponent := _make_sprite(OPPONENT_TEXTURE,
			Vector2(SCREEN_WIDTH + 160, FLOOR_Y),
			Vector2(-SPRITE_SCALE, SPRITE_SCALE))
	opponent.name = "OpponentSprite"
	add_child(opponent)

	# ── Title card ──────────────────────────────────────────────────────────
	var panel_w  := 640
	var panel_h  := 90
	var panel_x  := (SCREEN_WIDTH  - panel_w) / 2.0
	var panel_y  := (SCREEN_HEIGHT - panel_h) / 2.0 - 40.0

	var panel := _make_panel(
			Vector2(panel_x, panel_y),
			Vector2(panel_w, panel_h),
			Color(0, 0, 0, 0.88))
	panel.name = "TitlePanel"
	panel.modulate.a = 0.0
	add_child(panel)

	var title := _make_label("BAR FIGHT", Vector2(panel_x + 60, panel_y + 22), 28,
			Color(1.0, 0.85, 0.0))    # arcade gold
	title.name = "TitleLabel"
	title.modulate.a = 0.0
	add_child(title)

	# ── Fade-to-black overlay (starts invisible) ─────────────────────────────
	var fade := _make_background(Color.BLACK)
	fade.name = "FadeOverlay"
	fade.modulate.a = 0.0
	add_child(fade)

	# ── Animation ───────────────────────────────────────────────────────────
	var anim := Animation.new()
	anim.length = ANIM_DURATION

	# Player slides in: off-screen left → resting position
	var pt := _add_value_track(anim, "PlayerSprite:position")
	anim.track_insert_key(pt, 0.0, Vector2(-160, FLOOR_Y))
	anim.track_insert_key(pt, 1.5, Vector2(280, FLOOR_Y))

	# Opponent slides in: off-screen right → resting position
	var ot := _add_value_track(anim, "OpponentSprite:position")
	anim.track_insert_key(ot, 0.0, Vector2(SCREEN_WIDTH + 160, FLOOR_Y))
	anim.track_insert_key(ot, 1.5, Vector2(SCREEN_WIDTH - 280, FLOOR_Y))

	# Title panel fades in
	var pmt := _add_value_track(anim, "TitlePanel:modulate")
	anim.track_insert_key(pmt, 1.6, Color(1, 1, 1, 0.0))
	anim.track_insert_key(pmt, 2.4, Color(1, 1, 1, 1.0))

	# Title text fades in (same timing)
	var tmt := _add_value_track(anim, "TitleLabel:modulate")
	anim.track_insert_key(tmt, 1.6, Color(1, 1, 1, 0.0))
	anim.track_insert_key(tmt, 2.4, Color(1, 1, 1, 1.0))

	# Fade overlay goes opaque at the end
	var ft := _add_value_track(anim, "FadeOverlay:modulate")
	anim.track_insert_key(ft, 5.0, Color(1, 1, 1, 0.0))
	anim.track_insert_key(ft, 6.0, Color(1, 1, 1, 1.0))

	_register_animation(anim)
