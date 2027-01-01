class_name ItemData
extends Resource
## Something the hunter can own. Edit items in the files under resources/items/.

@export var display_name: String = ""
@export_multiline var description: String = ""
## Extra maximum health for the owner.
@export var health_bonus: float = 0.0
