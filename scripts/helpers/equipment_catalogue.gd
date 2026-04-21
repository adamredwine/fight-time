class_name EquipmentCatalogue
extends RefCounted

## Static catalogue of all purchasable equipment.
## Items are constructed in memory — no .tres files written to disk.
## Add new items or catalogue editions here as the game expands.
## Items with category "classified" appear under the Classified Ads section.

static func get_all() -> Array[EquipmentData]:
	var items: Array[EquipmentData] = []

	# --- New Equipment ---
	items.append(_item("hand_wraps",    "Hand Wraps",
			"Basic cotton wraps. Protects the knuckles.",            1500, "new"))
	items.append(_item("mouthguard",    "Mouthguard",
			"Boil-and-bite. Fits most.",                             1800, "new"))
	items.append(_item("jump_rope",     "Jump Rope",
			"Leather handle. Good for footwork and cardio.",         2500, "new"))
	items.append(_item("boxing_gloves", "Boxing Gloves",
			"12 oz. Standard sparring gloves.",                      6500, "new"))
	items.append(_item("speed_bag",     "Speed Bag",
			"Wall-mounted. Improves timing and rhythm.",             8500, "new"))
	items.append(_item("heavy_bag",     "Heavy Bag",
			"80 lb. canvas bag. Chain and ceiling mount included.", 12000, "new"))
	items.append(_item("bench_press",   "Bench Press Set",
			"Olympic bar with 300 lb. of plates. Assembly required.",25000, "new"))

	# --- Classified Ads ---
	items.append(_item("used_wraps",    "Worn Hand Wraps",
			"Used. Some staining. Still functional.",                  800, "classified"))
	items.append(_item("used_guard",    "Cracked Mouthguard",
			"Sanitized. Probably.",                                    500, "classified"))
	items.append(_item("used_rope",     "Scuffed Jump Rope",
			"Fraying at one end. Rotates fine.",                      1200, "classified"))
	items.append(_item("used_bag",      "Heavy Bag (used)",
			"Small tear near base. Owner relocating.",                4500, "classified"))

	return items


static func _item(
		id: String, name: String, desc: String,
		price: int, cat: String) -> EquipmentData:
	var e       := EquipmentData.new()
	e.item_id    = id
	e.item_name  = name
	e.description = desc
	e.price      = price
	e.category   = cat
	return e
