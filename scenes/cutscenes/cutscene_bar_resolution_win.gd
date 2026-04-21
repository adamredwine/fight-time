extends CutsceneBase

func _build() -> void:
	# --- Nodes ---
	var bg := _make_background(Color(0.05, 0.07, 0.14))   # dark night blue
	bg.name = "Background"
	add_child(bg)

	var loc := _make_label(
			"Outside McCarthy's Bar", Vector2(0, 72), 9, Color(0.75, 0.75, 0.75))
	loc.name = "LocationText"
	loc.size = Vector2(1280, 32)
	loc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(loc)

	var player_spr := _make_sprite(
			"res://assets/fighters/player_neutral.svg", Vector2(920, 340), Vector2(1, 1))
	player_spr.name = "PlayerSprite"
	add_child(player_spr)

	# Black overlay — used for fade-in at start and fade-out at end.
	var fade := _make_background(Color(0, 0, 0))
	fade.name = "FadeOverlay"
	add_child(fade)

	# --- Animation ---
	var anim        := Animation.new()
	anim.length      = 5.0

	# Fade in from black (0 → 0.5 s)
	var fi := _add_value_track(anim, "FadeOverlay:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(fi, 0.0, Color(1, 1, 1, 1))
	anim.track_insert_key(fi, 0.5, Color(1, 1, 1, 0))
	anim.track_insert_key(fi, 4.2, Color(1, 1, 1, 0))
	anim.track_insert_key(fi, 5.0, Color(1, 1, 1, 1))   # fade to black at end

	# Location text fades in then out
	var li := _add_value_track(anim, "LocationText:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(li, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(li, 0.8, Color(1, 1, 1, 1))
	anim.track_insert_key(li, 3.8, Color(1, 1, 1, 1))
	anim.track_insert_key(li, 4.4, Color(1, 1, 1, 0))

	# Player walks left — confident, even stride
	var pi := _add_value_track(anim, "PlayerSprite:position", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(pi, 0.5, Vector2(920, 340))
	anim.track_insert_key(pi, 4.5, Vector2(-220, 340))

	_register_animation(anim)
