extends "res://tests/general_test.gd"
## Automatic check of the first part of chapter 3. It plays the real game with simulated keys: the camp at the Singing
## Stones, Greyford in flames, the locked doors, the fight at the bridge, Rowan, and the statue of the king.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/price_test.gd


func _run() -> void:
	await _new_game(9)
	await _test_star_camp()
	await _test_village()
	await _test_bridge()
	await _test_rowan()
	await _test_morning()


func _test_star_camp() -> void:
	_check(_level() == "Meadows" and _look() == "day", "chapter 3 starts in the meadows by day")
	_check(_node("Star").visible and not _node("Burning").visible and _node("HaleGrave").visible and not _node("BrannochEnd").visible, "the fires are out, and the camp stands at the Singing Stones")
	_check(_following() == 0 and _monster_named("General Morcant") == null, "nobody follows him yet, and Morcant is gone")
	await _read_all()
	await _walk([Vector2(80.5, 29), Vector2(78.4, 24.6)])
	_check(_distance_to_node("Star/Brannoch") < 40.0, "the way to Brannoch is free")
	await _use("Star/Brannoch", Vector2(0, 14))
	for title: String in ["Ysmay", "Odo", "Pell"]:
		await _use("Star/" + title, Vector2(0, 14))
	_check(_log.current_step().target == &"yrsa_star", "he has listened to all three")
	await _use("Star/Yrsa", Vector2(0, 14))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_node("Star/Bram").visible and _following() == 2, "Bram has come, and Isolde and Tamsin are with him")
	_player.global_position = Vector2(930, 990)
	await _wait(5)
	await _tap(KEY_F)
	await _read_all()
	_check(_player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Stargazer's trousers"), "the burned grass has uncovered something")
	await _reopen()
	_check(_node("Star/Bram").visible and _following() == 2 and not _node("Burning").visible, "after continuing, everything is still like this")
	_player.global_position = Vector2(230, 738)
	await _walk([Vector2(10, 46.1)]) # Somebody speaks before he is there.
	_check(_box.visible, "the road to the west is free")
	await _until_target(&"greyford_burns")
	_check(_look() == "night" and _level() == "Meadows", "it's night when he comes to Greyford")
	_player.global_position = Vector2(60, 742)
	await _wait(6)
	await _tap(KEY_F)
	await _wait(10)
	_check(_level() == "Greyford Burns" and _log.current_step().target == &"east_end", "the road leads into the burning village")


func _test_village() -> void:
	_check(_node("Night").visible and not _node("Dawn").visible and not _node("OtherSide").visible and not _node("RowanDown").visible, "Greyford burns")
	await _walk([Vector2(89, 24.5)])
	_check(_box.visible, "the east road is free")
	await _until_target(&"street")
	for number in 3:
		await _win(Vector2(78, 24.5), "torch %d" % (number + 1))
	await _until_target(&"trapped")
	for title: String in ["Door1", "Door2", "Door3"]:
		for monster in _monsters():
			if monster.global_position.distance_to(_node("Night/" + title).global_position) < 260.0:
				monster.free() # These fights are like many others.
		await _use("Night/" + title, Vector2(0, 13))
		await _until_free()
		if title == "Door1":
			await _reopen()
			_check(_log.done == 1 and _node("Night/Saved1").visible and not _node("Night/Door1").visible, "after continuing, the open door stays open")
	_check(_node("Night/Saved2").visible and _node("Night/Oswin").visible, "everybody from the three houses is outside")
	_check(_log.current_step().target == &"bridge", "now to the bridge")
	_player.global_position = Vector2(860, 392)
	await _walk([Vector2(37, 24.5)])
	_check(_box.visible or _log.current_step().target == &"bridge_first", "the road to the bridge is free")


func _test_bridge() -> void:
	await _until_target(&"bridge_first")
	_check(_following() == 3 and _node("RowanAlly").visible and not _node("IsoldeAlly").visible, "Rowan, Wenna and Garrick fight beside him")
	await _win_step(&"bridge_first")
	await _until_target(&"bridge_second")
	_check(not _node("OtherSide/Vane").is_visible_in_tree(), "nobody has seen the general yet")
	await _win_step(&"bridge_second")
	await _until_target(&"brode")
	await _wait(5)
	_check(_monster_named("Captain Brode") != null, "Captain Brode comes")
	await _win_step(&"brode")
	await _until_target(&"far_bank")
	_check(_node("OtherSide/Vane").is_visible_in_tree(), "General Vane stands on the other side")
	await _reopen()
	_check(_node("OtherSide/Vane").is_visible_in_tree() and _node("RowanAlly").visible and _monster_named("Captain Brode") == null, "after continuing, she still stands there")


func _test_rowan() -> void:
	_player.global_position = Vector2(600, 392)
	await _walk([Vector2(30.5, 24.5)])
	await _until_target(&"rowan_down")
	var level: Node = current_scene.get_node("Level")
	_check(_node("RowanDown").visible and not _node("RowanAlly").visible, "Rowan has fallen")
	_check((level.get_node("BridgeBroken") as Node2D).visible and not (level.get_node("Bridge") as Node2D).visible, "the bridge is broken")
	_player.global_position = Vector2(470, 392)
	_press(KEY_A, true)
	await _wait(120)
	_press(KEY_A, false)
	_check(_player.global_position.x > 440.0, "nobody can cross it any more")
	current_scene._beaten_locals.clear()
	current_scene._place_locals() # Somebody could have left these soldiers alone.
	for monster in _monsters():
		monster.target = null
	_check(not _monsters().is_empty(), "some soldiers are still in the village")
	await _use("RowanDown", Vector2(0, 14))
	await _until_talk()
	_check(_look() != "night" and _node("Dawn").visible and not _node("Night").visible, "the morning comes")
	await _read_all()
	await _wait(5)
	_check(_player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Rowan's rope"), "he keeps Rowan's rope")
	_check(_following() == 0 and _monsters().is_empty(), "nobody fights any more")


func _test_morning() -> void:
	_check(await _walk([Vector2(35.5, 27)]), "the way to the grave is free")
	await _use("Dawn/WennaDawn", Vector2(0, 14))
	await _reopen()
	_check(_node("Dawn").visible and not _node("Night").visible and not (current_scene.get_node("Level/Bridge") as Node2D).visible, "after continuing, it's still the morning after")
	_player.global_position = Vector2(700, 392)
	_check(await _walk([Vector2(50, 24), Vector2(58, 28.4)]), "the way to the square is free")
	await _use("Dawn/Brannoch", Vector2(0, 14))
	_check(_log.current_step().target == &"king_statue", "everybody looks at the statue")
	_player.global_position = _node("KingStatue").global_position + Vector2(0, 14)
	await _wait(6)
	for i in 100: # The next part begins right after the last words, so he looks while they still talk.
		if _node("StatueDown").visible:
			break
		await _tap(KEY_F)
		await _wait(6)
	_check(_node("StatueDown").visible and not _node("Statue").visible, "the king falls on his face")
	await _read_all()
	await _wait(10)
	await _until_part_begins()
	_check(_level() == "Kingsfields" and _player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Rowan's rope"), "the next part begins at once, and he keeps what he has")
	print("      fell %d times" % _fell)


## Fights until this step of the quest is done. After dying, soldiers from the village can be back, too.
func _win_step(target: StringName) -> void:
	for number in 12:
		if _log.current_step().target != target:
			break
		await _win(Vector2(33, 24.5), "%s %d" % [target, number + 1])


func _distance_to_node(title: String) -> float:
	return _node(title).global_position.distance_to(_player.global_position)


## Waits until nobody talks and nobody walks into the scene any more.
func _until_free() -> void:
	for i in 400:
		if _box.visible:
			await _read_all()
		elif not paused:
			break
		await physics_frame
	await _wait(5)
