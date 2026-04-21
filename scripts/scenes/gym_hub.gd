extends Node

## Gym hub — the player's persistent home base between fights.
## Displays gym name, money, and navigation to the calendar, map, and catalogue.
## All UI built in code.

const FONT_PATH   := "res://assets/fonts/PressStart2P-Regular.ttf"
const BG_COLOR    := Color(0.06, 0.05, 0.04)
const PANEL_COLOR := Color(0.0, 0.0, 0.0, 0.88)
const GOLD        := Color(1.0, 0.85, 0.0)

var _font: Font
var _calendar_panel: CanvasLayer
var _map_panel: CanvasLayer
var _catalogue_panel: CanvasLayer
var _catalogue_vbox: VBoxContainer
var _calendar_open: bool = false
var _map_open: bool = false
var _catalogue_open: bool = false


func _ready() -> void:
	_font = load(FONT_PATH)
	_build_ui()


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var bg_path := "res://assets/backgrounds/bg_your_gym_interior.png"
	var bg_tex  := load(bg_path) as Texture2D if ResourceLoader.exists(bg_path) else null
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.texture      = bg_tex
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.size         = Vector2(1280, 720)
		bg.position     = Vector2.ZERO
		canvas.add_child(bg)
	else:
		var bg := ColorRect.new()
		bg.color = BG_COLOR
		bg.size  = Vector2(1280, 720)
		canvas.add_child(bg)
		var placeholder := _make_label("[GYM INTERIOR]", Vector2(460, 320), 20,
				Color(0.25, 0.25, 0.25))
		canvas.add_child(placeholder)

	_build_top_bar(canvas)
	_build_nav_bar(canvas)
	_build_calendar_panel()
	_build_map_panel()
	_build_catalogue_panel()


func _build_top_bar(canvas: CanvasLayer) -> void:
	var bar := ColorRect.new()
	bar.color    = PANEL_COLOR
	bar.size     = Vector2(1280, 52)
	bar.position = Vector2.ZERO
	canvas.add_child(bar)

	var border := ColorRect.new()
	border.color    = Color.WHITE
	border.size     = Vector2(1280, 2)
	border.position = Vector2(0, 50)
	canvas.add_child(border)

	var gym_name := _make_label(GameState.gym_data.gym_name, Vector2(16, 14), 14, GOLD)
	canvas.add_child(gym_name)

	var money_header := _make_label("FUNDS:", Vector2(860, 14), 14, Color.WHITE)
	canvas.add_child(money_header)

	var money_str   := GameState.format_money(GameState.gym_data.money)
	var money_label := _make_label(money_str, Vector2(980, 14), 14, Color(0.4, 1.0, 0.4))
	canvas.add_child(money_label)


func _build_nav_bar(canvas: CanvasLayer) -> void:
	var bar := ColorRect.new()
	bar.color    = PANEL_COLOR
	bar.size     = Vector2(1280, 60)
	bar.position = Vector2(0, 660)
	canvas.add_child(bar)

	var border := ColorRect.new()
	border.color    = Color.WHITE
	border.size     = Vector2(1280, 2)
	border.position = Vector2(0, 660)
	canvas.add_child(border)

	_add_nav_button(canvas, "CALENDAR",  Vector2(80,  668), _on_calendar_pressed)
	_add_nav_button(canvas, "MAP",       Vector2(340, 668), _on_map_pressed)
	_add_nav_button(canvas, "CATALOGUE", Vector2(600, 668), _on_catalogue_pressed)


# ---------------------------------------------------------------------------
# Calendar panel
# ---------------------------------------------------------------------------

func _build_calendar_panel() -> void:
	_calendar_panel         = CanvasLayer.new()
	_calendar_panel.layer   = 5
	_calendar_panel.visible = false
	add_child(_calendar_panel)
	_add_panel_chrome(_calendar_panel, "FIGHT CALENDAR")
	var close_btn := _make_close_button()
	close_btn.pressed.connect(_on_calendar_close)
	_calendar_panel.add_child(close_btn)
	_build_fight_scroll(_calendar_panel, Vector2(310, 170), Vector2(650, 370), false)


func _on_calendar_pressed() -> void:
	_close_all_panels()
	_calendar_open = true
	_calendar_panel.visible = true

func _on_calendar_close() -> void:
	_calendar_open = false
	_calendar_panel.visible = false


# ---------------------------------------------------------------------------
# Map panel
# ---------------------------------------------------------------------------

func _build_map_panel() -> void:
	_map_panel         = CanvasLayer.new()
	_map_panel.layer   = 6
	_map_panel.visible = false
	add_child(_map_panel)
	_add_panel_chrome(_map_panel, "FIGHT MAP")

	var placeholder := ColorRect.new()
	placeholder.color    = Color(0.06, 0.08, 0.06)
	placeholder.size     = Vector2(640, 100)
	placeholder.position = Vector2(320, 170)
	_map_panel.add_child(placeholder)
	for r in _border_rects(placeholder.position, placeholder.size, 1.0):
		_map_panel.add_child(r)

	var stub_label := _make_label("[MAP VISUAL — COMING SOON]",
			Vector2(0, 212), 9, Color(0.35, 0.35, 0.35))
	stub_label.size = Vector2(1280, 28)
	stub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_panel.add_child(stub_label)

	var divider      := ColorRect.new()
	divider.color     = Color(1.0, 0.85, 0.0, 0.4)
	divider.size      = Vector2(640, 1)
	divider.position  = Vector2(320, 278)
	_map_panel.add_child(divider)

	var sub := _make_label("SELECT A FIGHT LOCATION", Vector2(0, 288), 9, Color(0.65, 0.65, 0.65))
	sub.size = Vector2(1280, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_panel.add_child(sub)

	var close_btn := _make_close_button()
	close_btn.pressed.connect(_on_map_close)
	_map_panel.add_child(close_btn)

	_build_fight_scroll(_map_panel, Vector2(310, 316), Vector2(650, 224), true)


func _on_map_pressed() -> void:
	_close_all_panels()
	_map_open = true
	_map_panel.visible = true

func _on_map_close() -> void:
	_map_open = false
	_map_panel.visible = false


# ---------------------------------------------------------------------------
# Catalogue panel
# ---------------------------------------------------------------------------

func _build_catalogue_panel() -> void:
	_catalogue_panel         = CanvasLayer.new()
	_catalogue_panel.layer   = 7
	_catalogue_panel.visible = false
	add_child(_catalogue_panel)
	_add_panel_chrome(_catalogue_panel, "CATALOGUE")

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(310, 170)
	scroll.size     = Vector2(650, 370)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_catalogue_panel.add_child(scroll)

	_catalogue_vbox = VBoxContainer.new()
	_catalogue_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalogue_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_catalogue_vbox)

	var close_btn := _make_close_button()
	close_btn.pressed.connect(_on_catalogue_close)
	_catalogue_panel.add_child(close_btn)


## Clears and rebuilds the item list. Called each time the catalogue opens
## so that owned items and affordability reflect the current game state.
func _rebuild_catalogue_scroll() -> void:
	for child in _catalogue_vbox.get_children():
		child.queue_free()

	var all_items := EquipmentCatalogue.get_all()
	var owned     := GameState.gym_data.inventory
	var money     := GameState.gym_data.money

	_catalogue_vbox.add_child(_make_section_header("NEW EQUIPMENT"))
	for item in all_items:
		if item.category == "new":
			_catalogue_vbox.add_child(
				_make_catalogue_row(item, owned.has(item.item_id), money >= item.price))

	_catalogue_vbox.add_child(_make_section_header("CLASSIFIED ADS"))
	for item in all_items:
		if item.category == "classified":
			_catalogue_vbox.add_child(
				_make_catalogue_row(item, owned.has(item.item_id), money >= item.price))


func _make_section_header(title: String) -> Control:
	var container := Control.new()
	container.custom_minimum_size = Vector2(640, 36)

	var bg := ColorRect.new()
	bg.color    = Color(0.10, 0.10, 0.14)
	bg.size     = Vector2(640, 36)
	bg.position = Vector2.ZERO
	container.add_child(bg)

	var lbl := _make_label(title, Vector2(10, 10), 9, GOLD)
	container.add_child(lbl)

	return container


func _make_catalogue_row(
		item: EquipmentData, is_owned: bool, can_afford: bool) -> Control:
	var row_h := 72.0
	var entry := Control.new()
	entry.custom_minimum_size = Vector2(640, row_h)

	var bg := ColorRect.new()
	bg.color    = Color(0.08, 0.08, 0.10)
	bg.size     = Vector2(640, row_h)
	bg.position = Vector2.ZERO
	entry.add_child(bg)

	var name_lbl := _make_label(item.item_name, Vector2(10, 10), 10, Color.WHITE)
	entry.add_child(name_lbl)

	var desc_lbl := _make_label(item.description, Vector2(10, 36), 7, Color(0.60, 0.60, 0.60))
	entry.add_child(desc_lbl)

	var price_color := Color(0.4, 1.0, 0.4) if (can_afford and not is_owned) else Color(0.55, 0.55, 0.55)
	var price_lbl   := _make_label(GameState.format_money(item.price), Vector2(400, 28), 9, price_color)
	entry.add_child(price_lbl)

	if is_owned:
		var owned_lbl := _make_label("OWNED", Vector2(530, 28), 9, Color(0.5, 0.5, 1.0))
		entry.add_child(owned_lbl)
	else:
		var btn := Button.new()
		btn.text                = "BUY"
		btn.position            = Vector2(528, row_h / 2.0 - 18)
		btn.custom_minimum_size = Vector2(100, 36)
		btn.add_theme_font_override("font", _font)
		btn.add_theme_font_size_override("font_size", 10)
		btn.disabled = not can_afford
		if not can_afford:
			btn.modulate = Color(0.5, 0.5, 0.5)
		btn.pressed.connect(_on_buy_pressed.bind(item))
		entry.add_child(btn)

	return entry


func _on_catalogue_pressed() -> void:
	_close_all_panels()
	_rebuild_catalogue_scroll()
	_catalogue_open = true
	_catalogue_panel.visible = true

func _on_catalogue_close() -> void:
	_catalogue_open = false
	_catalogue_panel.visible = false

func _on_buy_pressed(item: EquipmentData) -> void:
	if GameState.gym_data.inventory.has(item.item_id):
		return
	if GameState.gym_data.money < item.price:
		return
	GameState.gym_data.money -= item.price
	GameState.gym_data.inventory.append(item.item_id)
	GameState.save()
	_rebuild_catalogue_scroll()


# ---------------------------------------------------------------------------
# Fight scroll (shared by calendar and map panels)
# ---------------------------------------------------------------------------

func _build_fight_scroll(canvas: CanvasLayer, pos: Vector2,
		size: Vector2, compact: bool) -> void:
	var scroll := ScrollContainer.new()
	scroll.position = pos
	scroll.size     = size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canvas.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(vbox)

	var fights := GameState.get_available_fights()
	if fights.is_empty():
		var empty := Label.new()
		empty.text = "No fights available."
		empty.add_theme_font_override("font", _font)
		empty.add_theme_font_size_override("font_size", 12)
		empty.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		vbox.add_child(empty)
		return

	for record in fights:
		vbox.add_child(_make_fight_entry_control(record, compact))


func _make_fight_entry_control(record: FightRecord, compact: bool) -> Control:
	var row_h := 56.0 if compact else 68.0
	var entry := Control.new()
	entry.custom_minimum_size = Vector2(640, row_h)

	var bg      := ColorRect.new()
	bg.color     = Color(0.08, 0.08, 0.1)
	bg.size      = Vector2(640, row_h)
	bg.position  = Vector2.ZERO
	entry.add_child(bg)

	var name_lbl := _make_label(record.display_name, Vector2(10, 8), 11, Color.WHITE)
	entry.add_child(name_lbl)

	if not compact and record.money_reward > 0:
		var money_lbl := _make_label(
				GameState.format_money(record.money_reward),
				Vector2(10, 38), 10, Color(0.4, 1.0, 0.4))
		entry.add_child(money_lbl)

	if record.is_tournament:
		var tag := _make_label("TOURNAMENT", Vector2(360, row_h / 2.0 - 8), 8, Color(1.0, 0.7, 0.1))
		entry.add_child(tag)
	elif record.is_required:
		var tag := _make_label("REQUIRED", Vector2(380, row_h / 2.0 - 8), 9, Color(1.0, 0.4, 0.4))
		entry.add_child(tag)

	var btn                    := Button.new()
	btn.text                    = "FIGHT"
	btn.position                = Vector2(530, row_h / 2.0 - 18)
	btn.custom_minimum_size     = Vector2(100, 36)
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(_on_fight_selected.bind(record))
	entry.add_child(btn)

	return entry


# ---------------------------------------------------------------------------
# Shared panel helpers
# ---------------------------------------------------------------------------

func _close_all_panels() -> void:
	_calendar_open          = false
	_map_open               = false
	_catalogue_open         = false
	_calendar_panel.visible = false
	_map_panel.visible      = false
	_catalogue_panel.visible = false


func _add_panel_chrome(canvas: CanvasLayer, title: String) -> void:
	var overlay := ColorRect.new()
	overlay.color    = Color(0.0, 0.0, 0.0, 0.6)
	overlay.size     = Vector2(1280, 720)
	overlay.position = Vector2.ZERO
	canvas.add_child(overlay)

	var panel := ColorRect.new()
	panel.color    = Color(0.04, 0.04, 0.06, 0.97)
	panel.size     = Vector2(700, 500)
	panel.position = Vector2(290, 110)
	canvas.add_child(panel)

	for r in _border_rects(panel.position, panel.size):
		canvas.add_child(r)

	var header := _make_label(title, Vector2(390, 130), 16, GOLD)
	canvas.add_child(header)


func _make_close_button() -> Button:
	var btn := Button.new()
	btn.text                = "CLOSE"
	btn.position            = Vector2(860, 560)
	btn.custom_minimum_size = Vector2(120, 36)
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 12)
	return btn


# ---------------------------------------------------------------------------
# Button callbacks
# ---------------------------------------------------------------------------

func _on_fight_selected(record: FightRecord) -> void:
	SceneCoordinator.launch_fight(record)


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


func _add_nav_button(canvas: CanvasLayer, text: String, pos: Vector2,
		callback: Callable) -> void:
	var btn := Button.new()
	btn.text                = text
	btn.position            = pos
	btn.custom_minimum_size = Vector2(200, 40)
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(callback)
	canvas.add_child(btn)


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
		r.color      = Color.WHITE
		rects.append(r)
	return rects
