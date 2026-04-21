class_name GymData
extends Resource

## Persistent gym state. Held by GameState and serialised into the save file.
## money is stored in cents (e.g. 8755 = $87.55).

@export var gym_name: String = "My Gym"
@export var money: int = 0
@export var inventory: Array[String] = []  # item_ids of owned equipment
@export var facilities: Dictionary = {}    # stub — nothing reads this yet
