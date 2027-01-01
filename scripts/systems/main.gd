extends Node2D
## The scene that opens when the game starts. It connects the level to the player.

@onready var _level: Level = $Level
@onready var _player: Player = $Player


func _ready() -> void:
	var spawn: Marker2D = _level.get_node("PlayerSpawn")
	_player.global_position = spawn.global_position

	var camera: FollowCamera = _player.get_node("Camera")
	camera.set_limits(_level.camera_area)
	camera.jump_to_target()
