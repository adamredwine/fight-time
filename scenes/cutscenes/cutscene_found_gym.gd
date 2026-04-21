extends CutsceneBase

func _build() -> void:
	# -----------------------------------------------------------------------
	# Nodes
	# -----------------------------------------------------------------------

	# Beat 1: black background for title card.
	var black_bg := _make_background(Color(0.02, 0.02, 0.02))
	black_bg.name = "BlackBg"
	add_child(black_bg)

	var time_text := _make_label(
			"Two weeks later...", Vector2(0, 330), 12, Color(0.85, 0.85, 0.85))
	time_text.name = "TimeText"
	time_text.size = Vector2(1280, 40)
	time_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(time_text)

	# Beat 2: street scene — use exterior image if available.
	var street_path := "res://assets/backgrounds/bg_your_gym_exterior.png"
	var street_bg: Node
	if ResourceLoader.exists(street_path):
		var rect        := TextureRect.new()
		rect.texture     = load(street_path) as Texture2D
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size        = Vector2(1280, 720)
		rect.position    = Vector2.ZERO
		rect.name        = "StreetBg"
		street_bg        = rect
	else:
		street_bg      = _make_background(Color(0.12, 0.11, 0.10))
		street_bg.name = "StreetBg"
	add_child(street_bg)

	var street_label := _make_label(
			"Somewhere on the south side", Vector2(0, 72), 9, Color(0.65, 0.65, 0.65))
	street_label.name = "StreetLabel"
	street_label.size = Vector2(1280, 32)
	street_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(street_label)

	var player_street := _make_sprite(
			"res://assets/fighters/player_neutral.svg", Vector2(-100, 350), Vector2(1, 1))
	player_street.name = "PlayerStreet"
	add_child(player_street)

	# Beat 3: abandoned building interior — use gym interior image if available.
	var gym_path := "res://assets/backgrounds/bg_your_gym_interior.png"
	var gym_bg: Node
	if ResourceLoader.exists(gym_path):
		var rect        := TextureRect.new()
		rect.texture     = load(gym_path) as Texture2D
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size        = Vector2(1280, 720)
		rect.position    = Vector2.ZERO
		rect.name        = "GymBg"
		gym_bg           = rect
	else:
		gym_bg      = _make_background(Color(0.08, 0.07, 0.06))
		gym_bg.name = "GymBg"
	add_child(gym_bg)

	var bag_path := "res://assets/backgrounds/bg_punching_bag.png"
	var bag: Node
	if ResourceLoader.exists(bag_path):
		var rect        := TextureRect.new()
		rect.texture     = load(bag_path) as Texture2D
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size        = Vector2(100, 200)
		rect.position    = Vector2(590, 280)
		rect.name        = "PunchingBag"
		bag              = rect
	else:
		bag      = _make_panel(Vector2(590, 280), Vector2(100, 200), Color(0.35, 0.20, 0.10))
		bag.name = "PunchingBag"
	add_child(bag)

	var gym_text := _make_label(
			"This'll do.", Vector2(0, 560), 12, Color(0.85, 0.85, 0.85))
	gym_text.name = "GymText"
	gym_text.size = Vector2(1280, 40)
	gym_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(gym_text)

	# Master fade overlay — sits on top of everything for clean transitions.
	var fade := _make_background(Color(0, 0, 0))
	fade.name = "FadeOverlay"
	add_child(fade)

	# -----------------------------------------------------------------------
	# Animation  (total: 9 seconds)
	# Beat 1: 0.0 – 3.0   title card
	# Beat 2: 3.0 – 6.5   street walk
	# Beat 3: 6.5 – 9.0   gym discovery
	# -----------------------------------------------------------------------
	var anim    := Animation.new()
	anim.length  = 9.0

	# --- Fade overlay controls all cross-fades ---
	var fo := _add_value_track(anim, "FadeOverlay:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(fo, 0.0, Color(1, 1, 1, 1))   # start black
	anim.track_insert_key(fo, 0.5, Color(1, 1, 1, 0))   # fade in → beat 1
	anim.track_insert_key(fo, 2.5, Color(1, 1, 1, 0))
	anim.track_insert_key(fo, 3.0, Color(1, 1, 1, 1))   # cut to black
	anim.track_insert_key(fo, 3.4, Color(1, 1, 1, 0))   # fade in → beat 2
	anim.track_insert_key(fo, 6.0, Color(1, 1, 1, 0))
	anim.track_insert_key(fo, 6.5, Color(1, 1, 1, 1))   # cut to black
	anim.track_insert_key(fo, 7.0, Color(1, 1, 1, 0))   # fade in → beat 3
	anim.track_insert_key(fo, 8.5, Color(1, 1, 1, 0))
	anim.track_insert_key(fo, 9.0, Color(1, 1, 1, 1))   # fade out at end

	# --- Beat 1 visibility ---
	var bb := _add_value_track(anim, "BlackBg:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(bb, 0.0, Color(1, 1, 1, 1))
	anim.track_insert_key(bb, 3.1, Color(1, 1, 1, 1))
	anim.track_insert_key(bb, 3.2, Color(1, 1, 1, 0))   # hide after transition

	var tt := _add_value_track(anim, "TimeText:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(tt, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(tt, 0.8, Color(1, 1, 1, 1))
	anim.track_insert_key(tt, 2.6, Color(1, 1, 1, 1))
	anim.track_insert_key(tt, 3.1, Color(1, 1, 1, 0))

	# --- Beat 2 visibility ---
	var sb := _add_value_track(anim, "StreetBg:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(sb, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(sb, 3.3, Color(1, 1, 1, 0))
	anim.track_insert_key(sb, 3.5, Color(1, 1, 1, 1))
	anim.track_insert_key(sb, 6.6, Color(1, 1, 1, 1))
	anim.track_insert_key(sb, 6.7, Color(1, 1, 1, 0))

	var sl := _add_value_track(anim, "StreetLabel:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(sl, 0.0,  Color(1, 1, 1, 0))
	anim.track_insert_key(sl, 3.8,  Color(1, 1, 1, 1))
	anim.track_insert_key(sl, 5.8,  Color(1, 1, 1, 1))
	anim.track_insert_key(sl, 6.2,  Color(1, 1, 1, 0))

	# Player walks right → off screen during beat 2
	var ps := _add_value_track(anim, "PlayerStreet:position", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(ps, 3.4, Vector2(-100, 350))
	anim.track_insert_key(ps, 6.2, Vector2(1400, 350))

	var pm := _add_value_track(anim, "PlayerStreet:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(pm, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(pm, 3.5, Color(1, 1, 1, 1))
	anim.track_insert_key(pm, 6.1, Color(1, 1, 1, 0))

	# --- Beat 3 visibility ---
	var gb := _add_value_track(anim, "GymBg:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(gb, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(gb, 6.9, Color(1, 1, 1, 0))
	anim.track_insert_key(gb, 7.1, Color(1, 1, 1, 1))

	# Punching bag drops in from above
	var bpos := _add_value_track(anim, "PunchingBag:position", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(bpos, 6.9, Vector2(590, 50))
	anim.track_insert_key(bpos, 7.4, Vector2(590, 280))

	var bm := _add_value_track(anim, "PunchingBag:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(bm, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(bm, 6.9, Color(1, 1, 1, 0))
	anim.track_insert_key(bm, 7.0, Color(1, 1, 1, 1))

	var gt := _add_value_track(anim, "GymText:modulate", Animation.INTERPOLATION_LINEAR)
	anim.track_insert_key(gt, 0.0, Color(1, 1, 1, 0))
	anim.track_insert_key(gt, 7.6, Color(1, 1, 1, 0))
	anim.track_insert_key(gt, 8.2, Color(1, 1, 1, 1))

	_register_animation(anim)
