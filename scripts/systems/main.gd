extends Node2D
## The scene that opens when the game starts. It connects the level, the hunter, the
## quest and the screen display. The quest itself is written in resources/quests/.

@export var quest: QuestData
@export var first_level: PackedScene
## Off for a story that begins before the hunter has his weapons.
@export var starts_armed: bool = false

var _level: Level
var _atmosphere: Atmosphere
## The living monsters of this quest step, by the name of their spawn place.
var _monsters: Dictionary[StringName, Enemy] = {}
## Spawn places whose monster was already killed in this quest step.
var _killed: Array[StringName] = []
## True in the short moment between the last kill and the hunter's words.
var _finishing_step: bool = false
var _waiting_to_retry: bool = false

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Player/Camera
@onready var _hud: Hud = $Hud
@onready var _display: QuestDisplay = $QuestDisplay
@onready var _dialogue: DialogueBox = $DialogueBox
@onready var _gear: GearScreen = $GearScreen
@onready var _weapon_choice: WeaponChoice = $WeaponChoice
@onready var _interaction: Interaction = $Interaction
@onready var _log: QuestLog = $QuestLog
@onready var _glossary: Glossary = $Glossary
@onready var _clock: DayClock = $DayClock


func _ready() -> void:
	_player.armed = starts_armed
	_camera.shake_with(_player.attacker)
	_clock.night_changed.connect(func(is_night: bool) -> void: _atmosphere.set_night(is_night))
	_hud.show_time(_clock.part())
	_clock.part_changed.connect(_hud.show_time)

	_hud.watch(_player)
	_player.died.connect(_on_player_died)
	_player.belongings.changed.connect(_on_belongings_changed)
	_glossary.player = _player
	_gear.watch(_player, _glossary)

	_interaction.player = _player
	_interaction.quest_log = _log
	_interaction.nearest_changed.connect(_display.show_prompt)
	_interaction.used.connect(_on_used)

	_log.step_started.connect(_on_step_started)
	_log.progressed.connect(func(_step: QuestStep) -> void: _display.show_objective(_log.objective_text()))
	_log.step_completed.connect(_on_step_completed)
	_log.completed.connect(_on_quest_completed)
	_enter_level(first_level, "PlayerSpawn")
	await _dialogue.play(quest.opening)
	_log.begin(quest)


func _process(_delta: float) -> void:
	if not _monsters.is_empty():
		_display.marker.goal = _nearest_monster()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and _waiting_to_retry:
		_retry()
	elif event.is_action_pressed("gear") and not _waiting_to_retry:
		get_viewport().set_input_as_handled()
		_gear.open(GearScreen.Page.GEAR)
	elif event.is_action_pressed("glossary") and not _waiting_to_retry:
		get_viewport().set_input_as_handled()
		_gear.open(GearScreen.Page.GLOSSARY)


## Puts the hunter in another map, at the marker with this name.
func _enter_level(scene: PackedScene, arrive_at: String) -> void:
	_monsters.clear()
	_interaction.forget()
	if _level:
		remove_child(_level)
		_level.queue_free()
	_level = scene.instantiate()
	_level.name = "Level"
	add_child(_level)
	move_child(_level, 0)
	_atmosphere = _level.get_node("Atmosphere")
	_atmosphere.set_night(_clock.is_night(), 0.0)

	_player.global_position = (_level.get_node(arrive_at) as Marker2D).global_position
	_camera.set_limits(_level.camera_area)
	_camera.jump_to_target()
	if _log.current_step():
		_set_goals(_log.current_step())
	_log.report(_level.id)


func _on_used(thing: Interactable) -> void:
	if thing is WeaponRack and _log.is_waiting_for(thing.id):
		var rack := thing as WeaponRack
		await _weapon_choice.choose(rack.melee, rack.ranged)
		_player.take_weapons(_weapon_choice.melee, _weapon_choice.ranged)
		_log.report(thing.id)
	elif _log.is_waiting_for(thing.id):
		await _dialogue.play(_log.current_step().dialogue)
		_log.report(thing.id)
	elif thing is Doorway and _log.step_index >= (thing as Doorway).opens_at_step:
		_enter_level(load((thing as Doorway).level), (thing as Doorway).arrive_at)
	else:
		_dialogue.play(thing.lines)


func _on_step_started(step: QuestStep) -> void:
	_killed.clear()
	_display.show_task(quest.title, _log.objective_text(), step.hint)
	_set_goals(step)
	_check_clothes()


func _on_step_completed(step: QuestStep) -> void:
	for item in step.gives:
		_player.belongings.add_item(item)
	if not step.gives.is_empty():
		_display.show_received(step.gives)


## Finds what this step is about in the current level. If it is somewhere else, the
## arrow points to the door.
func _set_goals(step: QuestStep) -> void:
	var goal: Node2D = null
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if thing.id == step.target:
			goal = thing
		elif goal == null and thing is Doorway:
			goal = thing
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.id == step.target and spawn.name not in _killed:
			_place_monster(spawn)
	if step.target == &"wear_gear":
		goal = null # That happens on the gear screen.
	_display.marker.goal = goal if _monsters.is_empty() else _nearest_monster()


func _place_monster(spawn: MonsterSpawn) -> void:
	var monster: Enemy = spawn.monster.instantiate()
	monster.position = spawn.global_position
	monster.target = _player
	_level.add_child(monster)
	_camera.shake_with(monster.attacker)
	_monsters[spawn.name] = monster
	monster.died.connect(_on_monster_died.bind(spawn.name, spawn.id, monster.data))


func _on_monster_died(place: StringName, id: StringName, kind: EnemyData) -> void:
	_monsters.erase(place)
	_killed.append(place)
	_glossary.add_beaten(kind)
	if not _log.is_waiting_for(id) or _finishing_step:
		return # More deer than the quest needs.
	var step := _log.current_step()
	if _log.done + 1 >= step.count:
		_finishing_step = true
		_monsters.clear() # The ones that are left are no longer part of the quest.
		_display.marker.goal = null
		# A moment to breathe before the hunter speaks.
		await get_tree().create_timer(1.2, false).timeout
		_finishing_step = false
		if _player.health.is_dead():
			_killed.erase(place) # He did not live to tell. It has to be done again.
			return
		await _dialogue.play(step.dialogue)
	_log.report(id)


func _nearest_monster() -> Enemy:
	var nearest: Enemy = null
	for monster: Enemy in _monsters.values():
		if nearest == null or (monster.global_position.distance_to(_player.global_position)
				< nearest.global_position.distance_to(_player.global_position)):
			nearest = monster
	return nearest


func _on_belongings_changed() -> void:
	_display.show_belongings(_player.belongings)
	_check_clothes()


## The step "wear_gear" is done when everything owned is worn.
func _check_clothes() -> void:
	if not _log.is_waiting_for(&"wear_gear"):
		return
	for item in _player.belongings.items:
		if not _player.belongings.is_worn(item):
			return
	_log.report(&"wear_gear")


func _on_quest_completed(done: QuestData) -> void:
	_display.marker.goal = null
	_gear.close()
	if await _display.show_ending(done):
		get_tree().paused = false
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	_waiting_to_retry = true
	_hud.show_result("YOU DIED", Color("e0584f"), "Press R to try again from the village")


## Dying costs no progress. The hunter wakes up in the village, and the living monsters
## are back at their places with full health.
func _retry() -> void:
	_waiting_to_retry = false
	_hud.hide_result()
	_player.revive((_level.get_node("PlayerSpawn") as Marker2D).global_position)
	_camera.jump_to_target()
	for monster: Enemy in _monsters.values():
		monster.queue_free()
	_monsters.clear()
	_set_goals(_log.current_step())
