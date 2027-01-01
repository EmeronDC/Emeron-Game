extends "res://tests/story_test_base.gd"
## Automatic check of the first part of chapter 1. It plays the real game with simulated keys:
## the bridge, the people of Greyford, the fight in the square, the prisoners and the way out.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/greyford_test.gd

const TO_BRIDGE: Array[Vector2] = [Vector2(10.8, 24.5)]
const OVER_BRIDGE: Array[Vector2] = [Vector2(21, 24.5), Vector2(33, 24.5)]
const TO_OSWIN: Array[Vector2] = [Vector2(37.5, 24.5), Vector2(37.5, 23)]
const TO_JORY: Array[Vector2] = [Vector2(37.5, 24.5), Vector2(39.5, 27.2)]
const TO_HANNE: Array[Vector2] = [Vector2(39.5, 25), Vector2(46.4, 25), Vector2(46.4, 23.8)]
const TO_SQUARE: Array[Vector2] = [Vector2(46.4, 25), Vector2(49.5, 25)]
const SQUARE := Vector2(50, 25)
const TO_PRISONERS: Array[Vector2] = [Vector2(51, 26), Vector2(56.9, 26), Vector2(56.9, 24.3)]
const TO_EAST: Array[Vector2] = [Vector2(59.4, 26), Vector2(70, 24.8), Vector2(85, 24.8)]


func _run() -> void:
	await _new_game(3)
	_check(_level() == "Greyford" and _look() == "day" and _player.belongings.worn.size() == 6, "chapter 1 starts on the road")
	_check(_player.armed, "he has his weapons")
	await _read_all()
	await _test_bridge()
	await _test_villagers()
	await _test_execution()
	await _test_prisoners()
	await _test_way_out()


func _test_bridge() -> void:
	_check(_monsters().size() == 4, "four soldiers can be seen")
	await _walk(TO_BRIDGE)
	_check(_box.visible, "the guard stops him on the road")
	await _read_all()
	await _win(TO_BRIDGE[0], "the guard")
	_check(_log.step_index == 2, "the bridge is free")
	# The river can't be crossed beside the bridge.
	_player.global_position = Vector2(20, 30) * TILE
	_press(KEY_D, true)
	await _wait(200)
	_press(KEY_D, false)
	_check(_player.global_position.x < 27 * TILE, "the river stops him")
	_player.global_position = Vector2(20, 24.5) * TILE
	_check(await _walk(OVER_BRIDGE), "the bridge can be crossed")


func _test_villagers() -> void:
	var asked := 0
	for way: Array[Vector2] in [TO_OSWIN, TO_JORY, TO_HANNE]:
		_check(await _walk(way), "villager %d can be reached" % (asked + 1))
		await _tap(KEY_F)
		await _wait(3)
		_check(_box.visible, "the villager talks")
		await _read_all()
		asked += 1
		if asked < 3:
			_check(_log.done == asked, "it counts: %s" % _objective())
	_check(_log.step_index == 3, "then the drum beats")


func _test_execution() -> void:
	_check(_node("Rowan").visible and not _node("RowanFree").visible and not _node("RowanRoad").visible, "the prisoners kneel")
	await _walk(TO_SQUARE)
	_check(_box.visible, "the soldiers speak when he comes to the square")
	await _read_all()
	await _win(SQUARE, "the first soldier")
	_check(_log.done == 1, "one is left: %s" % _objective())
	await _win(SQUARE, "the second soldier")
	_check(_log.step_index == 5 and _player.health.value == _player.health.maximum, "Hanne's drink gives back his health")
	await _win(SQUARE, "the assassin")
	_check(_log.step_index == 6 and _monsters().is_empty(), "the execution is stopped")


func _test_prisoners() -> void:
	_player.global_position = SQUARE * TILE
	var way: Array[Vector2] = TO_PRISONERS
	for number in 3:
		_check(await _walk(way), "prisoner %d can be reached" % (number + 1))
		await _tap(KEY_F)
		await _wait(3)
		await _read_all()
		way = _next_prisoner(number)
	_check(_log.step_index == 7 and not _node("Rowan").visible and _node("RowanFree").visible, "all three are free")
	_check(await _walk([Vector2(61.9, 26), Vector2(59.4, 26), Vector2(59.4, 24.8)]), "Rowan can be reached")
	var clock: DayClock = current_scene.get_node("DayClock")
	var hour := clock.hour
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "Rowan tells about the outpost")
	await _read_all()
	await _wait(200)
	_check(_log.step_index == 8 and absf(clock.hour - hour - 2.0) < 0.1, "they take two hours to get ready")
	_check(_node("RowanRoad").visible and not _node("RowanFree").visible, "they wait on the east road")


func _next_prisoner(number: int) -> Array[Vector2]:
	var x := 59.4 if number == 0 else 61.9
	return [Vector2(x - 2.5, 26), Vector2(x, 26), Vector2(x, 24.3)]


func _test_way_out() -> void:
	await _walk(TO_EAST)
	_check(_box.visible, "the four of them meet")
	await _read_all()
	await _wait(5)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused, "this part ends")
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


## Fights the nearest soldier, and tries again when he loses.
func _win(from: Vector2, title: String) -> void:
	for attempt in 3:
		_enemy = _quest_soldier()
		if attempt > 0 or from == SQUARE:
			_player.global_position = from * TILE
		await _approach()
		await _fight_with_tactics()
		if not _player.health.is_dead():
			break
		print("      lost against %s" % title)
		await _wait(20)
		await _tap(KEY_R)
		await _wait(5)
	_check(not _player.health.is_dead(), "%s is beaten (%d health left)" % [title, _player.health.value])
	await _wait(90)
	await _read_all()


## The nearest soldier this step is about. The others can't be hurt yet.
func _quest_soldier() -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		if monster.health.lowest == 0.0 and (best == null or _distance(monster) < _distance(best)):
			best = monster
	return best


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
