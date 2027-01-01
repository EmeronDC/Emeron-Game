extends AnimatedSprite2D
## Shows the same moment of the same animation as its parent. Used for eyes that glow in the dark.

@onready var _leader: AnimatedSprite2D = get_parent()


func _process(_delta: float) -> void:
	animation = _leader.animation
	frame = _leader.frame
	flip_v = _leader.flip_v
	offset = _leader.offset
