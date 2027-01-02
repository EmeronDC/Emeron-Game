extends "res://tests/story_test_base.gd"
## Automatic check of the second part of chapter 2. It plays the real game with simulated keys: experience and skills,
## the gate to the Fenwood, the mill, the quarry, Captain Osric, and a second open map that remembers what he did.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/hideouts_test.gd

const TO_MILL: Array[Vector2] = [Vector2(20, 46), Vector2(54, 46), Vector2(61, 44.4)]
const TO_QUARRY: Array[Vector2] = [Vector2(62, 38), Vector2(62, 44), Vector2(80, 50), Vector2(92, 48)]

var _fell: int = 0


func _run() -> void:
	await _new_game(7)
	_check(_level() == "Meadows" and _look() == "day", "part 2 starts in the camp in the morning")
	await _read_all()
	await _test_skills()
	await _test_gate()
	await _test_places()
	await _test_mill()
	await _test_memory()
	await _test_quarry()
	await _test_osric()
	await _test_end()


func _test_skills() -> void:
	var progress := _player.progress
	_check(_node("Camp/BramDay").visible and not _node("Camp/BrannochFire").visible and not _node("WagonBody").visible, "the camp is how he left it, with new people")
	_check(not progress.is_unlocked, "nobody has taught him yet")
	await _tap(KEY_T)
	await _wait(5)
	_check(not paused, "the skill screen can't be opened yet")
	_check(await _walk([_player.global_position / TILE + Vector2(0, 1)]), "he can walk")
	await _use("Camp/BrannochDay", Vector2(0, 16))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(progress.is_unlocked and progress.level() == 4 and progress.attribute_points() == 3 and progress.skill_points() == 3, "he is at level 4 with three points of each kind")
	_check(_node("IsoldeAlly").visible and _node("TamsinAlly").visible, "Isolde and Tamsin come along")
	_check(_log.current_step().target == &"spend_point", "now he has to choose")
	await _tap(KEY_T)
	await _wait(5)
	_check(paused, "T opens the skill screen")
	var health := _player.health.maximum
	_check(progress.raise(Progress.Attribute.VITALITY) and is_equal_approx(_player.health.maximum, health + 8.0), "a point in vitality gives 8 health")
	await _wait(5)
	_check(_log.current_step().target == &"spend_point", "the story waits until the screen is closed")
	var melee := progress.trees[0]
	_check(not progress.learn(melee, 1) and progress.learn(melee, 0) and progress.learn(melee, 1), "skills are learned from top to bottom")
	_check(progress.raise(Progress.Attribute.STRENGTH) and progress.raise(Progress.Attribute.DEXTERITY) and not progress.raise(Progress.Attribute.STRENGTH), "nobody can give out more points than he has")
	progress.take_back_everything()
	_check(progress.attribute_points() == 3 and progress.skill_points() == 3 and is_equal_approx(_player.health.maximum, health), "all points can be taken back")
	# What they do, in numbers.
	var light := _player.melee_weapon.light_attack
	var hurtbox := Hurtbox.new()
	_player.get_parent().add_child(hurtbox)
	hurtbox.global_position = _player.global_position
	progress.learn(melee, 0)
	_check(is_equal_approx(progress.adjusted(light, hurtbox).damage, light.damage * 1.15), "a sharp edge: light attacks do 15% more")
	progress.learn(melee, 1)
	progress.count_hit(light)
	progress.count_hit(light)
	_check(is_equal_approx(progress.adjusted(light, hurtbox).damage, light.damage * 2.3), "every third light hit does double damage")
	progress.take_back_everything()
	_check(is_equal_approx(progress.adjusted(light, hurtbox).damage, light.damage), "without skills an attack is what it always was")
	hurtbox.queue_free()
	progress.learn(progress.trees[3], 0)
	_check(is_equal_approx(progress.dodge_cost(), 0.7), "light feet: a dodge costs less")
	progress.learn(melee, 0)
	progress.raise(Progress.Attribute.VITALITY)
	progress.raise(Progress.Attribute.VITALITY)
	progress.raise(Progress.Attribute.STRENGTH)
	await _tap(KEY_T)
	await _wait(5)
	if paused and not _box.visible:
		await _tap(KEY_ESCAPE)
	await _until_talk()
	_check(_box.visible, "Brannoch comments on the choice")
	await _read_all()
	await _wait(5)
	_check(_log.current_step().target == &"fenwood", "the way to the toll gate is next")


func _test_gate() -> void:
	# The king's men live at the gate. This time they are somewhere else.
	for monster in _monsters():
		if monster.global_position.x > 2000.0:
			monster.free()
	await _reopen()
	_check(_player.progress.level() == 4 and _player.progress.has(&"sharp_edge") and _player.progress.attributes[0] == 2, "after continuing he still has his skills")
	for monster in _monsters():
		monster.target = null
	_player.global_position = Vector2(2300, 742)
	_check(await _walk([Vector2(149, 47)]), "he can walk up to the gate")
	await _wait(5)
	await _tap(KEY_F)
	await _wait(10)
	_check(_level() == "Fenwood", "the toll gate leads to the Fenwood")
	_check(_following() == 2, "his friends came with him")
	_check(_player.progress.experience >= 490, "the way was worth some experience")


func _test_places() -> void:
	_player.global_position = _spawn_point()
	_press(KEY_D, true)
	await _until_talk()
	_press(KEY_D, false)
	_check(_log.current_step().target == &"fen_edge", "they smell smoke")
	await _read_all()
	await _wait(5)
	var explorer: Explorer = current_scene.get_node("Explorer")
	var before := _player.progress.experience
	var known := explorer.found.size()
	for monster in _monsters():
		monster.target = null # Only looking around.
	for place: Array in [["ChapelBellGift", Vector2(0, 16), "Bell ring"], ["DenGift", Vector2(0, 18), "Wolf hood"], ["DrownedWellGift", Vector2(0, 16), "Reed trousers"]]:
		await _use(place[0], place[1])
		var gift: ItemData = _player.belongings.items[-1]
		_check((_node(place[0]) as Interactable).gives.is_empty() and gift.resource_path.get_file().contains(String(place[2]).get_slice(" ", 0).to_lower()), "he finds: %s" % gift.display_name)
	await _use("LookoutSign", Vector2(0, 16))
	_check(explorer.found.size() == known + 4, "four places are discovered (%d)" % (explorer.found.size() - known))
	_check(_player.progress.experience == before + 80, "each new place gives 20 experience")
	# All of them can be reached on foot.
	_player.global_position = _spawn_point()
	_check(await _walk([Vector2(24, 46), Vector2(26, 34), Vector2(22, 20)]), "a path leads to the den")
	_player.global_position = Vector2(26, 46) * TILE
	_check(await _walk([Vector2(26, 58), Vector2(28.6, 67), Vector2(28.6, 73), Vector2(22, 73)]), "a path leads to the chapel")
	_player.global_position = Vector2(80, 50) * TILE
	_check(await _walk([Vector2(79, 62), Vector2(79, 74)]), "a path leads to the drowned village")
	_player.global_position = Vector2(92, 48) * TILE
	_check(await _walk([Vector2(104, 60), Vector2(107.6, 66), Vector2(107.6, 71)]), "a path leads to the lookout")
	_player.global_position = Vector2(600, 620)
	_press(KEY_D, true)
	await _wait(120)
	_press(KEY_D, false)
	_check(_player.global_position.x < 740.0, "nobody walks through the river")


func _test_mill() -> void:
	_player.global_position = _spawn_point()
	_check(await _walk(TO_MILL), "the road leads over the bridge to the mill")
	await _walk([Vector2(62, 40)])
	await _until_talk()
	_check(_box.visible and not _node("Marek").visible, "Marek shouts from behind the door")
	await _read_all()
	await _wait(5)
	_check(_log.current_step().target == &"mill_attack", "four soldiers stand at the door")
	for number in 4:
		await _win(Vector2(62, 40), "soldier %d at the mill" % (number + 1))
	await _until_target(&"mill_second")
	_check(_log.current_step().target == &"mill_second", "more come along the road")
	for number in 3:
		await _win(Vector2(62, 40), "soldier %d from the road" % (number + 1))
	await _until_target(&"mill_free")
	_player.global_position = Vector2(970, 530)
	await _until_talk()
	_check(_log.current_step().target == &"mill_free", "the door opens")
	await _read_all()
	for i in 400:
		if _log.current_step().target == &"marek" and not paused:
			break
		await physics_frame
	_check(_node("Marek").visible and _node("MillMan1").visible, "Marek and his people come out")
	await _use("Marek", Vector2(0, 16))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_look() == "night" and _log.current_step().target == &"quarry_edge", "they wait until it is dark")
	_check(_node("PatrolSpear").visible and _node("AidDen").visible, "from now on, Marek's people watch the woods")


func _test_memory() -> void:
	# Back to the meadows, and here again.
	_player.global_position = Vector2(70, 742)
	await _walk([Vector2(3.6, 46.6)])
	await _tap(KEY_F)
	await _wait(10)
	_check(_level() == "Meadows" and _player.global_position.x > 2300.0, "the way back leads to the toll gate")
	_check(_node("Camp").visible and _node("Camp/BramDay").visible and _following() == 2, "the meadows are how he left them")
	await _reopen()
	_check(_level() == "Meadows" and _log.current_step().target == &"quarry_edge", "he can save and continue there")
	_player.global_position = Vector2(2384, 752)
	await _wait(6)
	await _tap(KEY_F)
	await _wait(10)
	_check(_level() == "Fenwood" and _node("Marek").visible and _node("PatrolSpear").visible, "and the Fenwood remembers that Marek is free")
	_check((_node("DenGift") as Interactable).gives.is_empty(), "every gift is found only once")


func _test_quarry() -> void:
	_player.global_position = TO_QUARRY[0] * TILE
	_check(await _walk(TO_QUARRY.slice(1)), "the road leads to the quarry")
	await _walk([Vector2(97, 45), Vector2(98, 42)])
	await _until_talk()
	_check(_log.current_step().target == &"quarry_edge", "they look down at the tents")
	await _read_all()
	await _wait(5)
	for number in 2:
		for i in 300:
			if _quest_soldier() and _distance(_quest_soldier()) < 330.0:
				break
			await physics_frame
		await _win(Vector2(98, 42), "guard %d in the yard" % (number + 1))
	await _use("Supplies1", Vector2(0, 14))
	await _reopen()
	_check(_log.done == 1 and _node("Burning1").visible and not _node("Burning2").visible, "after continuing, the first fire still burns")
	for number: int in [2, 3]:
		await _use("Supplies%d" % number, Vector2(0, 14))
	await _wait(5)
	_check(_log.current_step().target == &"quarry_guards", "all three burn, and the tents wake up")
	for number in 9: # If he falls together with the last one, that one has to be beaten again.
		if _log.current_step().target != &"quarry_guards":
			break
		await _win(Vector2(98, 42), "soldier %d from the tents" % (number + 1))
	await _until_target(&"osric")


func _test_osric() -> void:
	_check(_log.current_step().target == &"osric" and _player.health.value == _player.health.maximum, "Captain Osric steps forward")
	var osric := _monster_named("Captain Osric")
	_check(osric != null and osric.health.maximum == 340.0, "he is as strong as planned")
	await _win(Vector2(98, 42), "Captain Osric")
	await _until_target(&"cage")
	_check(_log.current_step().target == &"cage", "he falls")


func _test_end() -> void:
	await _use("Cage", Vector2(0, 16), false)
	await _until_talk()
	await _read_all()
	for i in 400:
		if _log.current_step().target == &"yrsa" and not paused:
			break
		await physics_frame
	_check(_node("Yrsa").visible and not _node("YrsaInside").visible and _node("CageOpen").visible, "Yrsa is free")
	await _use("Yrsa", Vector2(0, 16))
	await _until_talk()
	_check(_look() != "night", "the sun comes up")
	await _read_all()
	await _wait(10)
	await _until_talk()
	_check(SaveGame.read()["part"].contains("the_burning_meadows"), "part 2 of chapter 2 ends, and part 3 begins")
	print("      level %d at the end, %d experience, fell %d times" % [_player.progress.level(), _player.progress.experience, _fell])
	_check(_player.progress.level() >= 6, "he has learned a lot")


## Saves, closes the game and continues.
func _reopen() -> void:
	current_scene._save()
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


func _until_target(target: StringName) -> void:
	for i in 300:
		if _log.current_step().target == target and not _box.visible:
			break
		if _box.visible:
			await _read_all()
		await physics_frame


func _win(from: Vector2, title: String) -> void:
	for attempt in 4:
		_enemy = _quest_soldier()
		if _enemy == null:
			break # His friends were faster.
		await _approach()
		for round_number in 3: # A captain can take longer than the helper waits.
			await _fight_with_tactics()
			if not is_instance_valid(_enemy) or _enemy.health.is_dead() or _player.health.is_dead():
				break
			await _read_all()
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


func _following() -> int:
	return get_nodes_in_group(Ally.GROUP).filter(func(ally: Ally) -> bool: return ally.is_visible_in_tree() and not ally is RoamingAlly).size()


func _until_talk() -> void:
	for i in 500:
		if _box.visible:
			break
		await physics_frame


## Goes to something, uses it and reads what is said.
func _use(title: String, from: Vector2, speaks: bool = true) -> void:
	_player.global_position = _node(title).global_position + from
	await _wait(6)
	await _tap(KEY_F)
	await _wait(3)
	if speaks:
		_check(_box.visible, "%s says something" % title)
	await _read_all()


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
