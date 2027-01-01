extends "res://tests/story_test_base.gd"
## Automatic check of the first part of chapter 2. It plays the real game with simulated keys: the open map, the
## places to discover, the ambush, the hidden camp, the wagon, and friends who come to help.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/meadows_test.gd

const ROAD: Array[Vector2] = [Vector2(20, 46), Vector2(42, 46), Vector2(52, 40.6), Vector2(62, 39.8), Vector2(72, 43.4), Vector2(79.5, 44)]
const TO_AMBUSH: Array[Vector2] = [Vector2(84, 44.4), Vector2(100, 42.6), Vector2(107, 43.4)]
const TO_CAMP: Array[Vector2] = [Vector2(104.4, 42.6), Vector2(112, 32.4), Vector2(120, 24.4), Vector2(124, 19)]
const TO_WAGON: Array[Vector2] = [Vector2(82, 48), Vector2(80, 58), Vector2(84, 74), Vector2(97, 75.6)]

var _fell: int = 0


func _run() -> void:
	await _new_game(6)
	_check(_level() == "Meadows" and _look() == "day" and _player.spectral.is_unlocked, "chapter 2 starts by day, and he has the power")
	await _read_all()
	await _test_road()
	await _test_places()
	await _test_ambush()
	await _test_camp()
	await _test_help()
	await _test_wagon()
	await _test_end()


func _test_road() -> void:
	_player.global_position = Vector2(480, 800)
	_press(KEY_D, true)
	await _wait(60)
	_press(KEY_D, false)
	_check(_player.global_position.x < 540.0, "nobody walks through the river")
	_player.global_position = _spawn_point()
	_check(await _walk(ROAD), "the road leads over the bridge to the crossroads")
	await _use("Sign", Vector2(0, 14))
	_check(_log.step_index == 1, "he has read the sign")


func _test_places() -> void:
	_check(not _node("Camp").visible and _node("OldAshes").visible, "the hidden camp is still empty")
	_check(not _node("Ring1").visible and not _node("Brannoch").visible, "nobody can be seen on the road")
	var explorer: Explorer = current_scene.get_node("Explorer")
	_check(explorer.found.is_empty(), "he knows no place yet")
	_check(await _walk([Vector2(81, 40), Vector2(81, 30), Vector2(80, 17.5)]), "a path leads to the Singing Stones")
	var shown: Label = current_scene.get_node("QuestDisplay/Received")
	_check(explorer.found == [&"singing_stones"] and shown.visible and shown.text.contains("1 of 5"), "the place is discovered")
	await _use("StoneGift", Vector2(0, 16))
	_check(_owns("Singing stone") == 1 and _node("StoneGift").visible, "he finds a splinter there")
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()
	_check(_owns("Singing stone") == 1, "but only one")
	# Enemies who live in the map attack without a quest, and nobody comes to help yet.
	var aid: AidPlace = _node("AidInn")
	aid.chance = 1.0
	_player.global_position = Vector2(740, 560)
	await _wait(5)
	_check(_monsters().size() == 9, "nine enemies live in the meadows (%d)" % _monsters().size())
	_player.global_position = Vector2(740, 540)
	await _win(Vector2.ZERO, "a soldier at the inn")
	_check(not _node("HelperSpear").visible, "nobody comes to help before he has friends")
	_check(_monsters().size() == 8 and _log.step_index == 1, "the quest does not count him")


func _test_ambush() -> void:
	_player.global_position = ROAD[-1] * TILE
	await _walk(TO_AMBUSH)
	_press(KEY_D, true)
	for i in 120:
		if _box.visible:
			break
		await physics_frame
	_press(KEY_D, false)
	_check(_box.visible, "somebody calls like a bird")
	await _read_all()
	var start := _node("Ring4").global_position
	await _wait(60)
	_check(_node("Ring4").visible and _node("Ring4").global_position.x < start.x, "they come out of the grass")
	await _until_talk()
	await _read_all()
	_check(_log.current_step().target == &"power_held" and _player.spectral.is_full(), "five people surround him, and his power is full")
	_press(KEY_A, true)
	await _wait(90)
	_press(KEY_A, false)
	_check(_player.global_position.distance_to(Vector2(1764, 696)) < 66.0, "he can't walk out of the ring")
	_player.global_position = Vector2(1764, 704)
	await _wait(5)
	await _tap(KEY_E)
	await _wait(5)
	_check(_box.visible and _player.spectral.is_full() and _player.state == Player.State.FREE, "a voice stops him before the power is released")
	await _read_all()
	for i in 240:
		if _log.current_step().target == &"brannoch":
			break
		await physics_frame
	_check(_node("Brannoch").visible and not paused, "their leader steps into the ring")
	await _use("Brannoch", Vector2(-20, 6))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_log.current_step().target == &"hideout" and not _node("Ring").visible and not _node("Ring2").visible, "they let him go and disappear")
	_check(_node("IsoldeAlly").visible and _node("Camp").visible and not _node("OldAshes").visible, "Isolde stays with him, and the camp is there")


func _test_camp() -> void:
	var patrol: RoamingAlly = _node("PatrolSpear")
	var before := patrol.global_position
	_player.global_position = TO_CAMP[0] * TILE
	await _walk(TO_CAMP)
	_check(_box.visible, "he finds the hidden camp")
	_check(patrol.global_position.distance_to(before) > 100.0, "a patrol of friends walks along the road")
	await _read_all()
	await _wait(5)
	_check(not _node("IsoldeAlly").visible and _node("Camp/Isolde").visible, "Isolde is at home")
	for title: String in ["Camp/Isolde", "Camp/Tamsin", "Camp/Corvin"]:
		await _use(title, Vector2(-2, 15))
	_check(_log.current_step().target == &"brannoch_table", "he has met everybody")
	await _use("Camp/Brannoch", Vector2(22, 6))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_following() == 3 and _time_word() != "", "in the evening three friends come with him")
	_check(_log.current_step().target == &"kings_road", "and they leave for the king's road")


func _test_help() -> void:
	# One soldier is left at the inn. This time somebody comes.
	_player.global_position = Vector2(740, 560)
	_player.health.maximum = 100000.0
	_player.health.restore()
	var spear: RoamingAlly = _node("HelperSpear")
	for i in 400:
		if spear.visible:
			break
		await physics_frame
	_check(spear.visible and _node("HelperBow").visible, "friends come to help at the inn")
	for i in 1500:
		if _locals_at(Vector2(740, 460)) == 0:
			break
		await physics_frame
	_check(_locals_at(Vector2(740, 460)) == 0, "together they win, even if he only watches")
	for i in 1500:
		if not spear.visible:
			break
		await physics_frame
	_check(not spear.visible, "then they leave again")
	# A chance of zero means never.
	var gate: AidPlace = _node("AidGate")
	gate.chance = 0.0
	_player.global_position = Vector2(2230, 730)
	await _wait(120)
	_check(not spear.visible and _player.health.value > 0.0, "at the toll gate nobody comes this time")
	# Leaving and coming back.
	_player.global_position = ROAD[0] * TILE
	await _wait(400)
	current_scene._save()
	var saved := SaveGame.read()
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(3)
	_find_parts()
	await _click_row("Continue")
	for i in 400:
		if _log.current_step():
			break
		await physics_frame
	await _wait(5)
	_check(_log.current_step().target == &"kings_road" and _following() == 3, "after continuing, his friends are still there")
	_check(_locals_at(Vector2(740, 460)) == 0 and (saved["beaten_locals"] as Array).size() >= 2, "who was beaten stays away")
	_check((current_scene.get_node("Explorer") as Explorer).found.size() >= 3, "he remembers the places")
	_check((_node("StoneGift") as Interactable).gives.is_empty() and _owns("Singing stone") == 1, "and the splinter is not there twice")


func _test_wagon() -> void:
	_player.global_position = Vector2(1316, 720)
	await _walk(TO_WAGON)
	_check(_box.visible, "the way leads south, and they see the wagon")
	await _read_all()
	await _wait(5)
	for number in 4:
		await _win(Vector2(98, 75.6), "guard %d" % (number + 1))
	_check(_log.current_step().target == &"riders" and _player.health.value == _player.health.maximum, "three more come from the east")
	for number in 3:
		await _win(Vector2(110, 75.6), "rider %d" % (number + 1))
	_check(_log.current_step().target == &"wagon", "the road is free")
	_player.health.restore()
	await _use("Wagon", Vector2(0, 16))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_node("Hale").visible and _node("WagonFire").visible, "three prisoners are free, and the wagon burns")


func _test_end() -> void:
	_player.global_position = Vector2(1990, 330)
	await _wait(10)
	await _use("Camp/BrannochFire", Vector2(-16, 10))
	await _until_talk()
	_check(_node("Camp/HaleNight").visible and _following() == 0 and _look() == "night", "at night they all sit at the fire")
	await _read_all()
	await _wait(10)
	_check(_owns("Northstar coat") == 1, "he gets a blue coat")
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible, "part 1 of chapter 2 ends")
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


func _win(from: Vector2, title: String) -> void:
	for attempt in 4:
		_enemy = _quest_soldier()
		if _enemy == null:
			break # His friends were faster.
		await _approach()
		await _fight_with_tactics()
		if not _player.health.is_dead():
			break
		_fell += 1
		print("      lost against %s (%d health left)" % [title, _enemy.health.value])
		await _wait(20)
		await _tap(KEY_R)
		await _wait(5)
		if from != Vector2.ZERO:
			_player.global_position = from * TILE
	_check(not _player.health.is_dead(), "%s is beaten (%d health left)" % [title, _player.health.value])
	await _wait(90)
	await _read_all()


func _quest_soldier() -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		if monster.target and (best == null or _distance(monster) < _distance(best)):
			best = monster
	return best


func _locals_at(place: Vector2) -> int:
	return _monsters().filter(func(monster: Enemy) -> bool: return monster.global_position.distance_to(place) < 200.0).size()


func _following() -> int:
	return get_nodes_in_group(Ally.GROUP).filter(func(ally: Ally) -> bool: return ally.is_visible_in_tree() and not ally is RoamingAlly).size()


func _owns(title: String) -> int:
	return _player.belongings.items.filter(func(item: ItemData) -> bool: return item.display_name == title).size()


func _until_talk() -> void:
	for i in 500:
		if _box.visible:
			break
		await physics_frame


## Goes to something, uses it and reads what is said.
func _use(title: String, from: Vector2) -> void:
	_player.global_position = _node(title).global_position + from
	await _wait(6)
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "%s says something" % title)
	await _read_all()


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
