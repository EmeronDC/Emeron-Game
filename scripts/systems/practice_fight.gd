extends Node2D
## One fight against a soldier on the test map, without the story. Good for trying out
## combat numbers: open scenes/main/practice_fight.tscn and press F6.

var _fight_over: bool = false

@onready var _level: Level = $Level
@onready var _player: Player = $Player
@onready var _enemy: Enemy = $Enemy
@onready var _hud: Hud = $Hud
@onready var _camera: FollowCamera = $Player/Camera


func _ready() -> void:
	_player.global_position = (_level.get_node("PlayerSpawn") as Marker2D).global_position
	_enemy.global_position = (_level.get_node("EnemySpawn") as Marker2D).global_position
	_enemy.target = _player

	_camera.set_limits(_level.camera_area)
	_camera.jump_to_target()

	_hud.watch(_player)
	_camera.shake_with(_player.attacker)
	_camera.shake_with(_enemy.attacker)
	_player.died.connect(_end_fight.bind("YOU DIED", Color("e0584f")))
	_enemy.died.connect(_end_fight.bind("VICTORY", Color("f2d06b")))


func _unhandled_input(event: InputEvent) -> void:
	if _fight_over and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _end_fight(text: String, color: Color) -> void:
	if _fight_over:
		return
	_fight_over = true
	_hud.show_result(text, color)
