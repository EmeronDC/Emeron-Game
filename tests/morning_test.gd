extends "res://tests/story_test_base.gd"
## Automatic check of the third part of the prologue. It plays the real game with simulated
## keys: search the village, the chief's last words, two soldiers, the burial and the way out.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/morning_test.gd

const TO_EDDA: Array[Vector2] = [Vector2(20.5, 25.4), Vector2(18, 25.4), Vector2(18, 29), Vector2(18.4, 32)]
const TO_HOME: Array[Vector2] = [Vector2(18, 29), Vector2(18, 23.5), Vector2(11.5, 23.5), Vector2(11.5, 22)]
const TO_BORIN: Array[Vector2] = [Vector2(13, 23.5), Vector2(20, 23.5), Vector2(31, 23.5), Vector2(33.6, 24.8)]
const TO_CHIEF: Array[Vector2] = [Vector2(31.5, 23.8), Vector2(31.5, 15.2)]
const TO_ROAD: Array[Vector2] = [Vector2(31.5, 23), Vector2(44, 23)]
const TO_GRAVES: Array[Vector2] = [Vector2(33, 24.5), Vector2(31, 28), Vector2(29, 32), Vector2(29, 35.9), Vector2(27.3, 35.9)]
const TO_FOREST: Array[Vector2] = [Vector2(30, 35.9), Vector2(30, 32), Vector2(32, 28), Vector2(33, 23), Vector2(53.5, 24)]


func _run() -> void:
	await _new_game(2)
	_check(_level() == "Village Morning" and _look() == "day" and _time_word() == "Morning", "it is morning")
	_check(_player.state == Player.State.DEAD, "he lies on the ground")
	await _read_all()
	_check(_player.state == Player.State.FREE and _player.belongings.worn.size() == 5, "he gets up")
	await _test_search()
	await _test_chief()
	await _test_looters()
	await _test_burial()
	await _test_way_out()


func _test_search() -> void:
	_check(not _node("NewGrave1").visible and not _node("Mira").visible, "the new graves are not there yet")
	var found := 0
	for way: Array[Vector2] in [TO_EDDA, TO_HOME, TO_BORIN]:
		_check(await _walk(way), "place %d can be reached" % (found + 1))
		await _tap(KEY_F)
		await _wait(3)
		_check(_box.visible, "he looks closer")
		await _read_all()
		found += 1
		if found < 3:
			_check(_log.done == found, "it counts: %s" % _objective())
			await _tap(KEY_F)
			await _wait(3)
			await _read_all()
			_check(_log.done == found, "looking again does not count twice")
	_check(_log.step_index == 1, "after three places he hears someone")


func _test_chief() -> void:
	_check(await _walk(TO_CHIEF), "the chief can be reached")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "the chief talks for the last time")
	await _read_all()
	var ring: ItemData = _player.belongings.items[-1]
	_check(_log.step_index == 2 and ring.slot == ItemData.Slot.RING, "he gives his ring")
	_player.belongings.wear(ring)
	_check(_player.health.maximum == 150.0 and _player.stamina.maximum == 120.0, "the ring helps when it is worn")


func _test_looters() -> void:
	_check(_monsters().size() == 2, "two soldiers came back")
	_check(await _walk(TO_ROAD), "the road is open")
	for number in 2:
		_enemy = _next_soldier()
		await _approach()
		await _fight_carefully()
		if _player.health.is_dead():
			print("      lost once against soldier %d" % (number + 1))
			await _wait(20)
			await _tap(KEY_R)
			await _wait(5)
			_player.global_position = TO_ROAD[1] * TILE
			_enemy = _next_soldier()
			await _approach()
			await _fight_carefully()
		await _wait(10)
	await _wait(90)
	await _read_all()
	_check(_log.step_index == 3, "both soldiers are beaten (%d health left)" % _player.health.value)


func _test_burial() -> void:
	_player.global_position = TO_ROAD[1] * TILE
	_check(await _walk(TO_GRAVES), "the graveyard can be reached")
	var clock: DayClock = current_scene.get_node("DayClock")
	var hour := clock.hour
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()
	await _wait(200)
	_check(_log.step_index == 4 and not paused and absf(clock.hour - hour - 4.0) < 0.1, "the burial takes four hours")
	_check(_node("NewGrave1").visible and not _node("Chief").visible and not _node("Borin").visible
			and _node("Mira").visible, "there are new graves, and the dead are buried")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "he makes his vow")
	await _read_all()
	_check(_log.step_index == 5, "then it is time to leave")


func _test_way_out() -> void:
	await _walk(TO_FOREST)
	_press(KEY_D, true)
	await _wait(60)
	_press(KEY_D, false)
	_check(_box.visible, "Mira and Tobin wait at the forest road")
	await _read_all()
	await _wait(5)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused, "the prologue ends")
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
