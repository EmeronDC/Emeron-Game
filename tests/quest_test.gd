extends "res://tests/fight_test_base.gd"
## Automatic check of the first quest. It plays the real game from start to finish with
## simulated keys: talk, find the tracks, lose once, kill the wolf, collect the reward.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/quest_test.gd

const TILE := 16.0
## Places to walk past, in tiles: from the survivor to the tracks, and on to the den.
const TO_SURVIVOR: Array[Vector2] = [Vector2(12, 23), Vector2(29, 22.5), Vector2(31.5, 21.8)]
const TO_TRACKS: Array[Vector2] = [Vector2(33, 23), Vector2(50, 24), Vector2(57.5, 24)]
const TO_DEN: Array[Vector2] = [Vector2(64, 20), Vector2(68, 15), Vector2(73, 13)]

var _log: QuestLog
var _box: DialogueBox


func _run() -> void:
	await _new_game()
	await _test_opening()
	await _test_survivor()
	await _test_tracks()
	await _test_dying_keeps_progress()
	await _test_hunt()
	await _test_reward()
	await _test_play_again()
	await _test_every_target_exists()
	await _test_day_and_night()


func _new_game() -> void:
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	_find_parts()
	await _wait(3)


func _find_parts() -> void:
	_player = current_scene.get_node("Player")
	_log = current_scene.get_node("QuestLog")
	_box = current_scene.get_node("DialogueBox")


func _test_opening() -> void:
	_check(_box.visible and paused, "the game opens with the story and holds still")
	var before := _player.global_position
	_press(KEY_D, true)
	await _wait(20)
	_press(KEY_D, false)
	_check(_player.global_position == before, "the hunter can't walk during a talk")
	await _read_all()
	_check(not paused and _log.step_index == 0, "the quest begins after the opening")
	_check(_objective().contains("survivor"), "the task is on the screen: %s" % _objective())
	_check(_player.state == Player.State.FREE and _player.attacker.phase == WeaponAttack.Phase.NONE,
			"closing a talk does not swing the sword")


func _test_survivor() -> void:
	# The wolf and its tracks are not there for the hunter before he knows about them.
	_player.global_position = Vector2(57.5, 24) * TILE
	await _wait(5)
	await _tap(KEY_F)
	await _wait(5)
	_check(not _box.visible and _log.step_index == 0 and _monster() == null, "the tracks can't be used too early")
	_player.global_position = (current_scene.get_node("Level/PlayerSpawn") as Node2D).global_position
	await _wait(3)
	await _tap(KEY_F)
	await _wait(5)
	_check(_box.visible and _log.step_index == 0, "looking at the ruined home does not change the quest")
	await _read_all()

	var arrived := await _walk(TO_SURVIVOR)
	var prompt: Label = current_scene.get_node("QuestDisplay/Prompt")
	_check(arrived and prompt.visible and prompt.text == "F: Talk", "walking to the survivor shows the talk key")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "F starts the talk")
	await _read_all()
	_check(_log.step_index == 1, "the survivor gives the task")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "she can be asked again")
	await _read_all()
	_check(_log.step_index == 1, "asking again does not skip a step")


func _test_tracks() -> void:
	_check(await _walk(TO_TRACKS), "the road to the forest is open")
	_check(_monster() == null, "no wolf before the tracks are found")
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()
	_check(_log.step_index == 2 and _monster() != null, "the tracks lead to the wolf")


func _test_dying_keeps_progress() -> void:
	_check(await _walk(TO_DEN), "the trail to the den is open")
	_enemy = _monster()
	for i in 3000:
		await physics_frame
		if _player.health.is_dead():
			break
	await _wait(30)
	var result: Control = current_scene.get_node("Hud/Result")
	_check(_player.state == Player.State.DEAD and result.visible, "standing still loses against the wolf")
	_enemy.health.take_damage(10.0)
	await _tap(KEY_R)
	await _wait(5)
	_check(_player.state == Player.State.FREE and _player.health.value == _player.health.maximum and not result.visible,
			"R wakes the hunter up with full health")
	_check(_player.global_position.distance_to(_spawn_point()) < 2.0 and _log.step_index == 2,
			"he is back in the village and keeps his progress")
	var wolves := current_scene.find_children("*", "Enemy", false, false)
	_check(wolves.size() == 1 and (wolves[0] as Enemy).health.value == (wolves[0] as Enemy).health.maximum,
			"one wolf waits with full health")


func _test_hunt() -> void:
	_check(await _walk(TO_SURVIVOR + TO_TRACKS + TO_DEN), "the whole way can be walked again")
	_enemy = _monster()
	var frames := await _fight_carefully()
	_check(_enemy.health.is_dead() and not _player.health.is_dead(),
			"dodging and striking back kills the wolf (%.1f seconds, %d health left)" % [frames / 60.0, _player.health.value])
	await _wait(5)
	_check(_log.step_index == 3, "the next task is to return")


func _test_reward() -> void:
	var health_before := _player.health.maximum
	var back: Array[Vector2] = [Vector2(73, 13), Vector2(68, 15), Vector2(64, 20), Vector2(57.5, 24), Vector2(33, 23), Vector2(31.5, 21.8)]
	_check(await _walk(back), "the way back is open")
	_check(_player.belongings.coins == 0, "no reward before reporting back")
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()
	var quest := _log.quest
	_check(_log.current_step() == null and _player.belongings.coins == quest.coins, "the reward is %d coins" % quest.coins)
	_check(_player.belongings.items == [quest.item] and _player.health.maximum == health_before + quest.item.health_bonus
			and _player.health.value == _player.health.maximum, "and an amulet that raises health to %d" % _player.health.maximum)
	_check((current_scene.get_node("QuestDisplay/Reward") as Control).visible, "the screen shows the reward")
	await _tap(KEY_F)
	await _wait(3)
	_check((_box.get_node("Panel/Text") as Label).text.begins_with("The road is safe"), "the survivor thanks the hunter afterwards")
	await _read_all()
	_check(_player.belongings.coins == quest.coins, "the reward is given only once")


func _test_play_again() -> void:
	await _tap(KEY_R)
	await _wait(5)
	_find_parts()
	_check(_box.visible and _player.belongings.coins == 0, "R starts the story again")
	await _read_all()


## A typing mistake in the quest file would make the quest impossible to finish.
func _test_every_target_exists() -> void:
	var ids: Array[StringName] = []
	for thing: Interactable in get_nodes_in_group(Interactable.GROUP):
		ids.append(thing.id)
	for spawn: MonsterSpawn in get_nodes_in_group(MonsterSpawn.GROUP):
		ids.append(spawn.id)
	for step in _log.quest.steps:
		_check(step.target in ids, "the village has the quest's \"%s\"" % step.target)


func _read_all() -> void:
	for i in 30:
		if not _box.visible:
			break
		await _wait(12)
		await _tap(KEY_F)
	await _wait(3)


## Walks with the real keys. Returns false if something blocks the way.
func _walk(places: Array[Vector2]) -> bool:
	for place in places:
		var goal := place * TILE
		var held: Array[Key] = []
		for i in 1500:
			var way := goal - _player.global_position
			var wanted: Array[Key] = []
			if absf(way.x) > 3.0:
				wanted.append(KEY_D if way.x > 0.0 else KEY_A)
			if absf(way.y) > 3.0:
				wanted.append(KEY_S if way.y > 0.0 else KEY_W)
			for key in held:
				if key not in wanted:
					_press(key, false)
			for key in wanted:
				if key not in held:
					_press(key, true)
			held = wanted
			if wanted.is_empty():
				break
			await physics_frame
		for key in held:
			_press(key, false)
		if not held.is_empty():
			print("      stuck at tile %s on the way to %s" % [_player.global_position / TILE, place])
			return false
	await _wait(3)
	return true


func _monster() -> Enemy:
	for node in current_scene.find_children("*", "Enemy", false, false):
		if not node.is_queued_for_deletion():
			return node
	return null


## The clock alone decides the look. A talk stops the clock, and a quest step can't change the time.
func _test_day_and_night() -> void:
	var clock: DayClock = current_scene.get_node("DayClock")
	_check(_look() == "day" and _time_word() == "Afternoon", "a new game starts in the afternoon with the day look")
	var start := clock.hour
	await _wait(600)
	_check(absf((clock.hour - start) * 60.0 - 10.0) < 0.2, "ten real seconds are ten minutes in the game")
	clock.hour = clock.sunset - 0.01
	await _wait(120)
	_check(_look() == "night" and _time_word() == "Night", "night falls at sunset")
	_log.report(_log.current_step().target)
	await _wait(5)
	_check(_look() == "night", "the next quest step leaves the night as it is")
	_box.play(["Test: talking"])
	var before := clock.hour
	await _wait(60)
	_check(clock.hour == before, "the clock stands still during a talk")
	await _read_all()
	clock.hour = clock.sunrise - 0.01
	await _wait(120)
	_check(_look() == "day" and _time_word() == "Morning", "the day look returns at sunrise")
	clock.hour = 11.99
	await _wait(120)
	_check(_look() == "day" and _time_word() == "Afternoon", "morning and afternoon share the day look")


func _time_word() -> String:
	return (current_scene.get_node("Hud/Time") as Label).text


func _look() -> String:
	return (current_scene.get_node("Level/Atmosphere") as Atmosphere).look.resource_path.get_file().get_basename()


func _objective() -> String:
	return (current_scene.get_node("QuestDisplay/Task/Objective") as Label).text


func _spawn_point() -> Vector2:
	return (current_scene.get_node("Level/PlayerSpawn") as Node2D).global_position
