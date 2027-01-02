extends Node2D
## The scene that opens when the game starts. It connects the level, the hunter, the
## quest and the screen display. The quests themselves are written in resources/quests/.

## How much of his health an enemy in a hopeless fight loses before he has had enough.
const HOPELESS_LOSS := 0.4

## What he learns from finding a new place.
const DISCOVERY_EXPERIENCE := 20
## How long the way from one part of the land to another takes.
const TRAVEL_HOURS := 3.0
## Enemies who are farther away than this don't stop him from leaving.
const HUNTED_RANGE := 400.0

## The parts of the story that can be chosen on the start menu.
@export var parts: Array[QuestData] = []
## What is seen behind the start menu.
@export var menu_level: PackedScene

var _level: Level
var _atmosphere: Atmosphere
## The living monsters of this quest step, by the name of their spawn place.
var _monsters: Dictionary[StringName, Enemy] = {}
## Spawn places whose monster was already killed in this quest step.
var _killed: Array[StringName] = []
## True in the short moment between the last kill and the hunter's words.
var _finishing_step: bool = false
## The enemy in a fight that the hunter can't win, or null.
var _hopeless_enemy: Enemy
## Monsters that already stand in the level but do nothing yet, by the name of their spawn place.
var _onlookers: Dictionary[StringName, Enemy] = {}
## Steps whose words in the middle of the fight were already said.
var _said_halfway: Array[QuestStep] = []
## The same for the phases of a general: the last one that had its words.
var _said_phases: Dictionary[QuestStep, int] = {}
var _waiting_to_retry: bool = false
## Where the hunter wakes up after dying.
var _retry_place: Vector2
## Things in this level that the quest already changed, in order, for the saved game.
var _changed_things: Array[NodePath] = []
## Enemies who live here without a quest, by the name of their spawn place, and who of them is beaten.
var _locals: Dictionary[StringName, Enemy] = {}
var _beaten_locals: Array[StringName] = []
## He gave out a point, and the skill screen is still open.
var _spent_point: bool = false
## The other maps of this part: what is changed there, and who is beaten. By the file of the map.
var _other_maps: Dictionary[String, Dictionary] = {}
## The quest is in the middle of a talk or a change, which can't be saved halfway.
var _in_scene: bool = false
## The shapes of The Avenger that he has tried in this step.
var _tried_shapes: Array[WeaponData] = []

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Player/Camera
@onready var _hud: Hud = $Hud
@onready var _display: QuestDisplay = $QuestDisplay
@onready var _dialogue: DialogueBox = $DialogueBox
@onready var _menu: StartMenu = $StartMenu
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _travel_menu: TravelMenu = $TravelMenu
@onready var _gear: GearScreen = $GearScreen
@onready var _weapon_choice: WeaponChoice = $WeaponChoice
@onready var _interaction: Interaction = $Interaction
@onready var _log: QuestLog = $QuestLog
@onready var _glossary: Glossary = $Glossary
@onready var _clock: DayClock = $DayClock
@onready var _explorer: Explorer = $Explorer


func _ready() -> void:
	GameSettings.restore()
	_pause_menu.left.connect(_on_left)
	_camera.shake_with(_player.attacker)
	_clock.night_changed.connect(func(is_night: bool) -> void: _atmosphere.set_night(is_night))
	_hud.show_time(_clock.part())
	_clock.part_changed.connect(_hud.show_time)

	_player.died.connect(_on_player_died)
	_player.belongings.changed.connect(_on_belongings_changed)
	_glossary.player = _player
	_gear.watch(_player, _glossary)

	_interaction.player = _player
	_interaction.quest_log = _log
	_interaction.nearest_changed.connect(_display.show_prompt)
	_interaction.used.connect(_on_used)

	_log.step_started.connect(_on_step_started)
	_log.progressed.connect(_on_progressed)
	_log.step_completed.connect(_on_step_completed)
	_log.completed.connect(_on_quest_completed)
	_player.health.changed.connect(_on_hopeless_health_changed)
	_player.spectral.filled.connect(func() -> void: _log.report(&"power_full"))
	_player.spectral.released.connect(_on_power_released)
	_player.shape_taken.connect(_on_shape_taken)
	_player.spectral.held_back.connect(func() -> void: _happen(&"power_held"))
	_explorer.player = _player
	_explorer.discovered.connect(_display.show_discovery)
	_explorer.discovered.connect(func(_title: String, _found: int, _of: int) -> void: _player.progress.gain(DISCOVERY_EXPERIENCE))
	_player.progress.level_reached.connect(_display.show_level)
	_player.progress.point_spent.connect(func() -> void: _spent_point = true)
	# These come last, when the step is fully set up.
	_log.step_started.connect(_save.unbind(1))
	_log.progressed.connect(_save.unbind(1))
	_start()


## Shows the start menu, and begins the chosen part or goes on with the saved game.
func _start() -> void:
	_enter_level(menu_level, "PlayerSpawn")
	_player.hide()
	_hud.hide()
	get_tree().paused = true
	var saved := SaveGame.read()
	var quest: QuestData = await _menu.choose(parts, _saved_part(saved))
	get_tree().paused = false
	if quest == null:
		_continue(saved)
		return
	_player.armed = quest.armed
	_hud.watch(_player)
	for item in quest.wears:
		_player.belongings.add_item(item)
		_player.belongings.wear(item)
	_player.show()
	_hud.show()
	_explorer.is_active = true
	_begin_part(quest)


func _begin_part(quest: QuestData) -> void:
	_log.clear()
	_killed.clear()
	_player.health.lowest = 0.0
	_player.health.restore()
	if quest.has_power and not _player.spectral.is_unlocked:
		_player.spectral.unlock()
	if quest.has_skills:
		_player.progress.unlock(quest.experience)
	if quest.has_avenger and not _player.has_avenger:
		_player.take_avenger()
	_player.stamina.restore()
	_display.hide_task()
	_clock.hour = quest.hour
	_forget_maps()
	_enter_level(quest.level, quest.arrive_at, quest)
	_write_save(quest)
	if quest.starts_lying:
		_player.collapse()
	await _display.show_part(quest)
	await _dialogue.play(quest.opening)
	if quest.starts_lying:
		_player.revive(_player.global_position)
	_log.begin(quest)


## The part that the saved game goes on with. Null when there is nothing to go on with.
func _saved_part(saved: Dictionary) -> QuestData:
	for part in parts:
		if part.resource_path == saved.get("part"):
			# After the end of a part, a newer version of the game may have the next one.
			return part.next_part if saved.get("finished", false) else part
	return null


func _continue(saved: Dictionary) -> void:
	var quest := _saved_part(saved)
	_hud.watch(_player)
	SaveGame.restore_hunter(_player, saved.get("hunter", {}))
	SaveGame.restore_glossary(_glossary, saved.get("glossary", {}))
	_explorer.found.assign(saved.get("discovered", []))
	_explorer.is_active = true
	_player.show()
	_hud.show()
	var step := int(saved.get("step", -1))
	var level_path := String(saved.get("level", ""))
	# If the story was changed since then, the part begins again.
	if (saved.get("finished", false) or step < 0 or step >= quest.steps.size()
			or quest.steps[step].target != StringName(saved.get("target", ""))
			or not level_path.begins_with("res://scenes/world/") or not ResourceLoader.exists(level_path)):
		_begin_part(quest)
		return
	_player.health.restore()
	_player.stamina.restore()
	_display.hide_task()
	_clock.hour = float(saved.get("hour", quest.hour))
	_forget_maps()
	for path: String in saved.get("other_maps", {}):
		_other_maps[path] = saved["other_maps"][path]
	_enter_level(load(level_path), "PlayerSpawn", quest)
	_restore_level(saved, quest, step)
	await _display.show_part(quest)
	_log.resume(quest, step, int(saved.get("done", 0)))


func _forget_maps() -> void:
	_other_maps.clear()
	if _level:
		remove_child(_level)
		_level.queue_free()
		_level = null


## Something that was changed before is changed again, after the map was loaded.
func _change_again(path: String, step: QuestStep) -> void:
	var thing := _level.get_node_or_null(path) as Interactable
	if thing == null or NodePath(path) in _changed_things:
		return
	thing.change_surroundings()
	_changed_things.append(NodePath(path))
	if step and thing.id == step.target and step.count > 1:
		thing.id = &"" # It was already counted.


## Puts everything in the level back to how it was.
func _restore_level(saved: Dictionary, quest: QuestData, step: int) -> void:
	_killed.assign(saved.get("killed", []))
	for path: String in saved.get("changed", []):
		_change_again(path, quest.steps[step])
	# Whoever was beaten before does not stand there again.
	var beaten: Array[StringName] = []
	for i in step:
		beaten.append(quest.steps[i].target)
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.name in _onlookers and (spawn.id in beaten or spawn.name in _killed):
			_onlookers[spawn.name].queue_free()
			_onlookers.erase(spawn.name)
	_beaten_locals.assign(saved.get("beaten_locals", []))
	_place_locals()
	_atmosphere.redo_shadows()
	_player.global_position = _to_vector(saved.get("place"), _player.global_position)
	_retry_place = _to_vector(saved.get("retry_place"), _retry_place)
	_call_allies()
	_camera.jump_to_target()


func _to_vector(numbers: Variant, otherwise: Vector2) -> Vector2:
	return Vector2(numbers[0], numbers[1]) if numbers is Array and numbers.size() == 2 else otherwise


## Saves where the hunter is in the story. A fight in progress is not saved: what counts is who was
## already beaten, and the others are back at their places.
func _save() -> void:
	if _log.current_step():
		_write_save(_log.quest)


func _write_save(quest: QuestData, finished: bool = false) -> void:
	var step := _log.current_step()
	SaveGame.write({
		"part": quest.resource_path,
		"finished": finished,
		"step": _log.step_index if step else -1,
		"target": step.target if step else &"",
		"done": _log.done,
		"hour": _clock.hour,
		"level": _level.scene_file_path,
		"place": [_player.global_position.x, _player.global_position.y],
		"retry_place": [_retry_place.x, _retry_place.y],
		"killed": _killed.map(func(place: StringName) -> String: return place),
		"changed": _changed_things.map(func(path: NodePath) -> String: return path),
		"beaten_locals": _beaten_locals.map(func(place: StringName) -> String: return place),
		"other_maps": _other_maps,
		"discovered": _explorer.found.map(func(place: StringName) -> String: return place),
		"hunter": SaveGame.hunter_state(_player),
		"glossary": SaveGame.glossary_state(_glossary),
	})


## Before leaving. In a fight or a scene, the last save stays as it is.
func _save_before_leaving() -> void:
	if (not _in_scene and not _finishing_step and _monsters.is_empty() and _hopeless_enemy == null
			and not _is_fighting_locals()
			and _player.state != Player.State.DEAD):
		_save()


func _on_left(to_start_menu: bool) -> void:
	_save_before_leaving()
	if to_start_menu:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		get_tree().quit()


## The window is closed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_save_before_leaving()


func _process(_delta: float) -> void:
	# After the skill screen is closed.
	if _spent_point and not get_tree().paused:
		_spent_point = false
		_happen(&"spend_point")
	_check_places()
	if not _monsters.is_empty():
		_display.marker.goal = _nearest_monster()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and _waiting_to_retry:
		_retry()
	elif event.is_action_pressed("pause") and _log.quest:
		get_viewport().set_input_as_handled()
		_pause_menu.open()
	elif event.is_action_pressed("gear") and not _waiting_to_retry:
		get_viewport().set_input_as_handled()
		_gear.open(GearScreen.Page.GEAR)
	elif event.is_action_pressed("glossary") and not _waiting_to_retry:
		get_viewport().set_input_as_handled()
		_gear.open(GearScreen.Page.GLOSSARY)
	elif event.is_action_pressed("skills") and not _waiting_to_retry and _player.progress.is_unlocked:
		get_viewport().set_input_as_handled()
		_gear.open(GearScreen.Page.SKILLS)


## Puts the hunter in another map, at the marker with this name.
func _enter_level(scene: PackedScene, arrive_at: String, quest: QuestData = _log.quest) -> void:
	if _level and quest:
		_other_maps[_level.scene_file_path] = {
			"changed": _changed_things.map(func(path: NodePath) -> String: return path),
			"beaten": _beaten_locals.map(func(place: StringName) -> String: return place),
		}
	_monsters.clear()
	_onlookers.clear()
	_changed_things.clear()
	_locals.clear()
	_beaten_locals.clear()
	_interaction.forget()
	if _level:
		remove_child(_level)
		_level.queue_free()
	_level = scene.instantiate()
	_level.name = "Level"
	add_child(_level)
	move_child(_level, 0)
	_recall_level(quest)
	_atmosphere = _level.get_node("Atmosphere")
	_atmosphere.set_night(_clock.is_night(), 0.0)

	_player.global_position = (_level.get_node(arrive_at) as Marker2D).global_position
	_retry_place = _player.global_position if _level.is_open_map else (_level.get_node("PlayerSpawn") as Marker2D).global_position
	_call_allies()
	_camera.set_limits(_level.camera_area)
	_camera.jump_to_target()
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.waits_in_sight and spawn.is_visible_in_tree():
			var monster := _make_monster(spawn)
			monster.health.lowest = monster.health.maximum
			_onlookers[spawn.name] = monster
	_place_locals()
	for aid: AidPlace in get_tree().get_nodes_in_group(AidPlace.GROUP):
		aid.hunter = _player
	for archer: Sharpshooter in get_tree().get_nodes_in_group(Sharpshooter.GROUP):
		archer.target = _player
	if _log.current_step():
		_set_goals(_log.current_step())
		if not _log.is_waiting_for(_level.id):
			_save()
	_log.report(_level.id)


## What earlier parts of the story changed here, and what he did here before he left.
func _recall_level(quest: QuestData) -> void:
	if quest == null:
		return
	for path in quest.already_happened:
		if path.get_slice("/", 0) == _level.id:
			_change_again(path.trim_prefix(_level.id + "/"), null)
	var known: Dictionary = _other_maps.get(_level.scene_file_path, {})
	for path: String in known.get("changed", []):
		_change_again(path, _log.current_step())
	_beaten_locals.assign(known.get("beaten", []))
	_other_maps.erase(_level.scene_file_path)
	# He finds everything only once, also in a later part.
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if thing.gives.any(func(item: ItemData) -> bool: return item in _player.belongings.items):
			thing.gives = []


func _on_used(thing: Interactable) -> void:
	if thing.tells_about:
		_glossary.add_seen(thing.tells_about)
	if thing is WeaponRack and _log.is_waiting_for(thing.id):
		var rack := thing as WeaponRack
		await _weapon_choice.choose(rack.melee, rack.ranged)
		_player.take_weapons(_weapon_choice.melee, _weapon_choice.ranged)
		_log.report(thing.id)
	elif _log.is_waiting_for(thing.id):
		await _finish_with(thing)
	elif thing is Doorway and (thing as Doorway).is_open(_log.quest, _log.step_index):
		_enter_level(load((thing as Doorway).level), (thing as Doorway).arrive_at)
	elif thing is TravelPost:
		_travel()
	elif not thing.gives.is_empty():
		_find_gift(thing)
	else:
		_dialogue.play(thing.lines)


## Something lies here for whoever looks.
func _find_gift(thing: Interactable) -> void:
	var gifts := thing.gives.duplicate()
	_in_scene = true
	await _dialogue.play(thing.lines)
	_in_scene = false
	thing.change_surroundings()
	_changed_things.append(_level.get_path_to(thing))
	for item in gifts:
		_player.belongings.add_item(item)
	_display.show_received(gifts)
	_save()


## The quest got to this place or event. If the surroundings change, that is a scene of its own.
func _happen(id: StringName) -> void:
	if not _log.is_waiting_for(id):
		return
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if thing.happens_by_itself and thing.id == id:
			await _finish_with(thing)
			return
	_in_scene = true
	await _dialogue.play(_log.current_step().dialogue)
	_in_scene = false
	_log.report(id)


## The quest needs this thing now: talk, change the surroundings, let time pass.
func _finish_with(thing: Interactable) -> void:
	var step := _log.current_step()
	_in_scene = true
	await _dialogue.play(thing.lines if step.dialogue.is_empty() else step.dialogue)
	if step.lets_time_pass():
		await _display.fade_out()
		_clock.hour = step.hour_after(_clock.hour)
		_atmosphere.set_night(_clock.is_night(), 0.0)
		_hud.show_time(_clock.part())
	if step.unlocks_power or step.unlocks_avenger:
		await _display.flash_in()
	if step.unlocks_power:
		_player.spectral.unlock()
	if step.unlocks_avenger:
		_player.take_avenger()
	thing.change_surroundings()
	_changed_things.append(_level.get_path_to(thing))
	if not thing.shows.is_empty() or not thing.hides.is_empty():
		_atmosphere.redo_shadows()
		_dismiss_locals()
	_call_allies(true)
	if step.lets_time_pass():
		await _display.fade_in()
	await _walk_in(thing)
	if step.unlocks_skills:
		_player.progress.unlock(_log.quest.experience)
	if step.unlocks_power or step.unlocks_avenger:
		await _display.flash_out()
	if not step.dialogue_after.is_empty():
		await _dialogue.play(step.dialogue_after)
	var id := thing.id
	if step.count > 1:
		thing.id = &"" # Each of them counts only once.
	_in_scene = false
	_log.report(id)


## People who appear in a scene walk to their places. Everybody else holds still.
func _walk_in(thing: Interactable) -> void:
	var last: Tween
	for path in thing.shows:
		var person := thing.get_node(path) as Arrival
		if person:
			var walk := person.walk_in()
			if last == null or person.seconds() > last.get_meta(&"seconds"):
				last = walk
				last.set_meta(&"seconds", person.seconds())
	if last:
		get_tree().paused = true
		await last.finished
		get_tree().paused = false


func _on_progressed(step: QuestStep) -> void:
	_display.show_objective(_log.objective_text())
	_set_goals(step)


func _on_step_started(step: QuestStep) -> void:
	_display.show_task(_log.quest.title, _log.objective_text(), step.hint)
	_set_goals(step)
	_check_clothes()
	# If he has nothing left to give out, he has done it already.
	_spent_point = (step.target == &"spend_point"
			and _player.progress.attribute_points() + _player.progress.skill_points() == 0)
	if step.target == &"power_full" and _player.spectral.is_full():
		_log.report(step.target)
		return
	_player.spectral.stays_in = step.target == &"power_held"
	if _player.spectral.stays_in:
		_player.spectral.fill()
	if step.is_hopeless:
		_hopeless_enemy = _nearest_monster()
		_player.health.lowest = 1.0
		_hopeless_enemy.health.lowest = _hopeless_enemy.health.maximum * (1.0 - HOPELESS_LOSS)
		_hopeless_enemy.health.changed.connect(_on_hopeless_health_changed)


func _on_power_released(weapon: WeaponData) -> void:
	# The wave or the arrow is seen first.
	await get_tree().create_timer(1.1, false).timeout
	_log.report(&"power_ranged" if weapon.spectral_attack.is_ranged() else &"power_melee")


## The step "all_shapes" counts each shape once.
func _on_shape_taken(shape: WeaponData) -> void:
	if _log.is_waiting_for(&"all_shapes") and shape not in _tried_shapes:
		_tried_shapes.append(shape)
		if _tried_shapes.size() == _log.current_step().count:
			_tried_shapes.clear()
			_happen(&"all_shapes")
		else:
			_log.report(&"all_shapes")


## From a signpost to another part of the land. It takes a few hours.
func _travel() -> void:
	if _is_hunted():
		_dialogue.play(["Not now. Somebody is hunting you."])
		return
	var goal: String = await _travel_menu.choose(_level.scene_file_path)
	if goal == "":
		return
	await _display.fade_out()
	_clock.hour = fmod(_clock.hour + TRAVEL_HOURS, 24.0)
	_player.health.restore()
	_enter_level(load(goal), "PlayerSpawn")
	_hud.show_time(_clock.part())
	await _display.fade_in()


func _is_hunted() -> bool:
	return _is_fighting_locals() or _monsters.values().any(func(monster: Enemy) -> bool:
		return (monster.state != Enemy.State.WAIT
				and monster.global_position.distance_to(_player.global_position) < HUNTED_RANGE))


## A place is reached when the hunter comes close enough.
func _check_places() -> void:
	if get_tree().paused or _in_scene or _player.state == Player.State.DEAD or _log.current_step() == null:
		return
	for place: QuestPlace in get_tree().get_nodes_in_group(QuestPlace.GROUP):
		if (_log.is_waiting_for(place.id)
				and place.global_position.distance_to(_player.global_position) <= place.radius):
			if place.retry_here:
				_retry_place = place.global_position
			_happen(place.id)
			return


## Ends a fight that the hunter can't win.
func _on_hopeless_health_changed(_value: float, _maximum: float) -> void:
	if _hopeless_enemy == null or (_player.health.value > _player.health.lowest
			and _hopeless_enemy.health.value > _hopeless_enemy.health.lowest):
		return
	var winner := _hopeless_enemy
	_hopeless_enemy = null
	var step := _log.current_step()
	# After this hit is over, so that it still lands like any other.
	await get_tree().physics_frame
	_monsters.clear()
	winner.stand_down()
	winner.face(_player.global_position)
	_display.knock_out()
	_player.collapse()
	_display.marker.goal = null
	await get_tree().create_timer(1.6, false).timeout
	await _dialogue.play(step.dialogue)
	_log.report(step.target)


func _on_step_completed(step: QuestStep) -> void:
	_killed.clear()
	_player.progress.gain(step.experience)
	if step.heals:
		_player.health.restore()
		_player.stamina.restore()
	for item in step.gives:
		_player.belongings.add_item(item)
	if not step.gives.is_empty():
		_display.show_received(step.gives)


## Finds what this step is about in the current level. If it is somewhere else, the
## arrow points to the door.
func _set_goals(step: QuestStep) -> void:
	var goal: Node2D = null
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if thing.happens_by_itself:
			continue
		if thing.id == step.target:
			if goal == null or goal is Doorway or _distance_to(thing) < _distance_to(goal):
				goal = thing
		elif goal == null and thing is Doorway and (thing as Doorway).is_open(_log.quest, _log.step_index):
			goal = thing
	for place: QuestPlace in get_tree().get_nodes_in_group(QuestPlace.GROUP):
		if place.id == step.target:
			goal = place
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.id == step.target and spawn.name not in _killed and spawn.name not in _monsters:
			_place_monster(spawn)
	if goal == null and _monsters.is_empty() and step.target != TravelPost.NO_GOAL:
		goal = get_tree().get_first_node_in_group(TravelPost.POSTS) # What he needs is somewhere else.
	if step.target in [&"wear_gear", &"spend_point"]:
		goal = null # That happens on the gear screen.
	_display.marker.goal = goal if _monsters.is_empty() else _nearest_monster()


func _place_monster(spawn: MonsterSpawn) -> void:
	var monster: Enemy = _onlookers.get(spawn.name)
	if monster:
		_onlookers.erase(spawn.name)
		monster.health.lowest = 0.0
	else:
		monster = _make_monster(spawn)
	monster.target = _player
	_monsters[spawn.name] = monster
	monster.died.connect(_on_monster_died.bind(spawn.name, spawn.id, monster.data))
	if monster is General:
		_hud.show_boss(monster)
		(monster as General).phase_reached.connect(_on_phase_reached.bind(monster, _log.current_step()))
	elif not _log.current_step().halfway_dialogue.is_empty():
		monster.health.changed.connect(_on_halfway.bind(monster, _log.current_step()))


## Something is said in the middle of the fight, once.
func _on_halfway(value: float, maximum: float, monster: Enemy, step: QuestStep) -> void:
	if value > maximum / 2.0 or value <= 0.0 or step in _said_halfway:
		return
	_said_halfway.append(step)
	# After this hit is over, so that it still lands like any other.
	await get_tree().create_timer(0.25, false).timeout
	if is_instance_valid(monster) and not monster.health.is_dead() and not _player.health.is_dead():
		_dialogue.play(step.halfway_dialogue)


## A general says something when he becomes more dangerous, each time once.
func _on_phase_reached(number: int, boss: General, step: QuestStep) -> void:
	var words := step.halfway_dialogue if number == 2 else step.last_phase_dialogue
	if _said_phases.get(step, 1) >= number:
		return
	_said_phases[step] = number
	await get_tree().create_timer(0.3, false).timeout
	if is_instance_valid(boss) and not boss.health.is_dead() and not _player.health.is_dead():
		_dialogue.play(words)


## The friends in this level come to the hunter, or only those who just joined.
func _call_allies(only_new: bool = false) -> void:
	for ally: Ally in get_tree().get_nodes_in_group(Ally.GROUP):
		if ally.is_visible_in_tree() and _level.is_ancestor_of(ally) and not (only_new and ally.leader):
			ally.leader = _player
			ally.rejoin()


## Enemies who live in this level. The ones who were beaten stay away.
func _place_locals() -> void:
	for monster: Variant in _locals.values():
		if is_instance_valid(monster):
			monster.queue_free()
	_locals.clear()
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if (spawn.lives_here and spawn.name not in _beaten_locals and _level.is_ancestor_of(spawn)
				and spawn.is_visible_in_tree()):
			var monster := _make_monster(spawn)
			monster.target = _player
			_locals[spawn.name] = monster
			monster.died.connect(_on_local_died.bind(spawn.name, monster.data))


## Enemies whose place has just disappeared, for example because the night is over, are gone, too.
func _dismiss_locals() -> void:
	for spawn: MonsterSpawn in get_tree().get_nodes_in_group(MonsterSpawn.GROUP):
		if spawn.name in _locals and not spawn.is_visible_in_tree():
			_locals[spawn.name].queue_free()
			_locals.erase(spawn.name)


func _on_local_died(place: StringName, kind: EnemyData) -> void:
	_locals.erase(place)
	_beaten_locals.append(place)
	_glossary.add_beaten(kind)
	_player.progress.gain(kind.experience)
	_save_before_leaving()


func _is_fighting_locals() -> bool:
	return _locals.values().any(func(monster: Enemy) -> bool: return monster.state != Enemy.State.WAIT)


func _make_monster(spawn: MonsterSpawn) -> Enemy:
	var monster: Enemy = spawn.monster.instantiate()
	monster.position = spawn.global_position
	monster.hunts = spawn.hunts
	_level.add_child(monster)
	_camera.shake_with(monster.attacker)
	return monster


func _on_monster_died(place: StringName, id: StringName, kind: EnemyData) -> void:
	_monsters.erase(place)
	_killed.append(place)
	_glossary.add_beaten(kind)
	_player.progress.gain(kind.experience)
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
		for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
			if thing.happens_by_itself and thing.id == id:
				await _finish_with(thing) # This victory changes the surroundings.
				return
		await _dialogue.play(step.dialogue)
	_log.report(id)


func _nearest_monster() -> Enemy:
	var nearest: Enemy = null
	for monster: Enemy in _monsters.values():
		if nearest == null or _distance_to(monster) < _distance_to(nearest):
			nearest = monster
	return nearest


func _distance_to(thing: Node2D) -> float:
	return thing.global_position.distance_to(_player.global_position)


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
	if done.next_part:
		if done.ending_title:
			_write_save(done, true) # Whoever leaves now goes on with the next part.
			await _display.show_ending(done)
		_begin_part(done.next_part)
		return
	_write_save(done, true)
	if await _display.show_ending(done):
		get_tree().paused = false
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	_waiting_to_retry = true
	_hud.show_result("YOU DIED", Color("e0584f"), "Press R to try again")


## Dying costs no progress. The hunter wakes up where he came into the map, and the living monsters
## are back at their places with full health.
func _retry() -> void:
	_waiting_to_retry = false
	_hud.hide_result()
	_player.revive(_retry_place)
	_call_allies()
	_camera.jump_to_target()
	for monster: Enemy in _monsters.values():
		monster.queue_free()
	_monsters.clear()
	_place_locals()
	_set_goals(_log.current_step())
