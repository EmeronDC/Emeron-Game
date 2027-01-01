class_name Discovery
extends Marker2D
## A place on the map that is worth finding. Its name appears when the hunter comes there for the first time.

const GROUP := &"discovery"

## The name for the saved game.
@export var id: StringName = &""
@export var title: String = ""
## How close he must come, in pixels.
@export var radius: float = 110.0


func _ready() -> void:
	add_to_group(GROUP)
