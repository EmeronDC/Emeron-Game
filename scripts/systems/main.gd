extends Node2D
## The scene that opens when the game starts. It connects the village, the hunter, the
## quest and the screen display. The quest itself is written in resources/quests/.

@export var quest: QuestData

var _monster: Enemy
var _waiting_to_retry: bool = false

@onready var _level: Level = $Level
@onready var _atmosphere: Atmosphere = $Level/Atmosphere
@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Player/Camera
@onready var _hud: Hud = $Hud
@onready var _display: QuestDisplay = $QuestDisplay
@onready var _dialogue: DialogueBox = $DialogueBox
@onready var _interaction: Interaction = $Interaction
@onready var _log: QuestLog = $QuestLog
@onready var _clock: DayClock = $DayClock


func _ready() -> void:
	_player.global_position = _spawn_point()
	_camera.set_limits(_level.camera_area)
	_camera.jump_to_target()
	_camera.shake_with(_player.attacker)

	_atmosphere.set_night(_clock.is_night(), 0.0)
	_clock.night_changed.connect(_atmosphere.set_night)
	_hud.show_time(_clock.part())
	_clock.part_changed.connect(_hud.show_time)

	_hud.watch(_player)
	_player.died.connect(_on_player_died)
	_player.belongings.changed.connect(func() -> void: _display.show_belongings(_player.belongings))

	_interaction.player = _player
	_interaction.quest_log = _log
	_interaction.nearest_changed.connect(_display.show_prompt)
	_interaction.used.connect(_on_used)

	_log.step_started.connect(_on_step_started)
	_log.completed.connect(_on_quest_completed)
	await _dialogue.play(quest.opening)
	_log.begin(quest)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("restart"):
		return
	if _waiting_to_retry:
		_retry()
	elif _log.is_finished():
		get_tree().reload_current_scene()


func _on_used(thing: Interactable) -> void:
	if _log.is_waiting_for(thing.id):
		await _dialogue.play(_log.current_step().dialogue)
		_log.report(thing.id)
	elif _log.is_finished() and not thing.lines_after_quest.is_empty():
		_dialogue.play(thing.lines_after_quest)
	else:
		_dialogue.play(thing.lines)


func _on_step_started(step: QuestStep) -> void:
	_display.show_task(quest.title, step.objective)
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.id == step.target:
			_place_monster(spawn)
			_display.marker.goal = _monster
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if thing.id == step.target:
			_display.marker.goal = thing


func _place_monster(spawn: MonsterSpawn) -> void:
	_monster = spawn.monster.instantiate()
	_monster.position = spawn.global_position
	_monster.target = _player
	add_child(_monster)
	_camera.shake_with(_monster.attacker)
	_monster.died.connect(_log.report.bind(spawn.id))


func _on_quest_completed(done: QuestData) -> void:
	_player.belongings.add_coins(done.coins)
	if done.item:
		_player.belongings.add_item(done.item)
	_player.health.restore()
	_display.marker.goal = null
	_display.show_reward(done)
	_display.show_task(done.title, "Quest complete. Press R to play again.")


func _on_player_died() -> void:
	_waiting_to_retry = true
	_hud.show_result("YOU DIED", Color("e0584f"), "Press R to try again from the village")


## Dying costs no progress. The hunter wakes up in the village, and the monster is
## back at its place with full health.
func _retry() -> void:
	_waiting_to_retry = false
	_hud.hide_result()
	_player.revive(_spawn_point())
	_camera.jump_to_target()
	if is_instance_valid(_monster) and not _monster.health.is_dead():
		_monster.queue_free()
		_on_step_started(_log.current_step())


func _spawn_point() -> Vector2:
	return (_level.get_node("PlayerSpawn") as Marker2D).global_position
