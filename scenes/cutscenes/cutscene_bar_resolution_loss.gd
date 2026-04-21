extends CutsceneBase

func _build() -> void:
	var bg := _make_background(Color(0.05, 0.07, 0.14))
	bg.name = "Background"
	add_child(bg)

	var loc := _make_label(
			"Outside McCarthy's Bar", Vector2(0, 72), 9, Color(0.75, 0.75, 0.75))
	loc.name = "LocationText"
	loc.size = Vector2(1280, 32)
	loc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(loc)

	# Hit pose — communicates the loss without words.
	var player_spr := _make_sprite(
			"res://assets/fighters/player_hit.svg", Vector2(920, 340), Vector2(1, 1))
	player_spr.name = "PlayerSprite"
	add_child(player_spr)

	var fade := _make_background(Color(0, 0, 0))
	fade.name = "FadeOverlay"
	add_child(fade)

	var anim    := Animation.new()
	anim.length  = 5.0

	var fi := _add_value_track(anim, "FadeOverlay:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(fi, 0.0, Color(1, 1, 1, 1))
	anim.track_insert_key(fi, 0.6, Color(1, 1, 1, 0))
	anim.track_insert_key(fi, 4.2, Color(1, 1, 1, 0))
	anim.track_insert_key(fi, 5.0, Color(1, 1, 1, 1))

	var li := _add_value_track(anim, "LocationText:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(li, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(li, 0.9, Color(1, 1, 1, 1))
	anim.track_insert_key(li, 3.8, Color(1, 1, 1, 1))
	anim.track_insert_key(li, 4.4, Color(1, 1, 1, 0))

	# Staggered walk: slight vertical bob on every step to sell the daze.
	var pi := _add_value_track(anim, "PlayerSprite:position", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(pi, 0.6,  Vector2(920, 340))
	anim.track_insert_key(pi, 1.3,  Vector2(740, 352))
	anim.track_insert_key(pi, 2.0,  Vector2(560, 334))
	anim.track_insert_key(pi, 2.7,  Vector2(380, 350))
	anim.track_insert_key(pi, 3.4,  Vector2(200, 338))
	anim.track_insert_key(pi, 4.4,  Vector2(-220, 346))

	_register_animation(anim)
