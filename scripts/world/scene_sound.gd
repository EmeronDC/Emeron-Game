class_name SceneSound
extends AudioStreamPlayer
## Music or a sound that belongs to something in the level. It is there as long as that can be seen, also during
## a talk, and it comes and goes slowly.

const SILENT := -60.0

## How loud it is, in decibels.
@export var loudness: float = -10.0
## Seconds until it is quite there, or quite gone.
@export var fade: float = 2.5
## Not louder than this far away from the hunter, in pixels. 0 means everywhere.
@export var heard_within: float = 0.0

var _strength: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	finished.connect(play)
	volume_db = SILENT


func _process(delta: float) -> void:
	var place := get_parent() as Node2D
	var wanted := 1.0 if place.is_visible_in_tree() else 0.0
	var hunter := get_tree().get_first_node_in_group(&"hunter") as Node2D
	if heard_within > 0.0 and hunter:
		wanted *= clampf(1.5 - hunter.global_position.distance_to(place.global_position) / heard_within, 0.0, 1.0)
	_strength = move_toward(_strength, wanted, delta / fade)
	if _strength > 0.0 and not playing:
		play()
	elif _strength == 0.0 and playing:
		stop()
	volume_db = loudness + linear_to_db(maxf(_strength, 0.001))
