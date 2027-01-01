class_name ItemData
extends Resource
## Something the hunter can own and wear. Edit items in the files under resources/items/.

enum Slot { HEAD, TORSO, LEGGINGS, BOOTS, RING, AMULET }

const SLOT_NAMES: Array[String] = ["Head", "Torso", "Leggings", "Boots", "Ring", "Amulet"]

@export var display_name: String = ""
@export_multiline var description: String = ""
## Where it is worn. Only one item fits in each place.
@export var slot: Slot = Slot.HEAD
@export var icon: Texture2D

@export_group("While it is worn")
@export var health_bonus: float = 0.0
@export var stamina_bonus: float = 0.0


## For example "+10 health".
func bonus_text() -> String:
	var parts: PackedStringArray = []
	if health_bonus > 0.0:
		parts.append("+%d health" % health_bonus)
	if stamina_bonus > 0.0:
		parts.append("+%d stamina" % stamina_bonus)
	return ", ".join(parts)
