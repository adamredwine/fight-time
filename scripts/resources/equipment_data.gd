class_name EquipmentData
extends Resource

## Defines one purchasable item in the equipment catalogue.
## price is in cents (e.g. 1500 = $15.00).
## stat_effects is a stub — nothing reads it yet. It will be used by the
## management phase to apply buffs to player stats or move properties.
## category: "new" for new-stock items, "classified" for the used-goods section.

@export var item_id: String = ""
@export var item_name: String = ""
@export var description: String = ""
@export var price: int = 0
@export var category: String = "new"
@export var stat_effects: Dictionary = {}
