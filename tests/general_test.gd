extends "res://tests/story_test_base.gd"
## Automatic check of the third part of chapter 2. It plays the real game with simulated keys: the burning meadows,
## the people who are left, Hale, and the fight against General Morcant with its three phases.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/general_test.gd

var _fell: int = 0


func _run() -> void:
	await _new_game(8)
	_check(_level() == "Meadows" and _look() == "night", "part 3 starts at the toll gate in the evening")
	await _read_all()
	await _test_meadows()
	await _test_camp()
	await _test_rules()
	await _test_morcant()
	await _test_end()


func _test_meadows() -> void:
	_check(_node("Burning").visible and not _node("Camp/Tent1").visible and not _node("Camp/BramDay").visible, "the meadows burn, and the camp is gone")
	_check(_following() == 2 and _player.progress.level() >= 6, "Isolde and Tamsin are with him")
	_check(_locals_at(Vector2(2310, 730)) == 0, "the toll gate is empty")
	await _walk([Vector2(140, 46)])
	await _until_talk()
	_check(_log.current_step().target == &"burn_edge", "they see the fire")
	await _read_all()
	await _wait(5)
	for number in 3:
		await _win(Vector2(132, 45), "torch %d" % (number + 1))
	await _until_target(&"survivors")
	for title: String in ["FreedRoad", "FinnFarm", "InnPerson"]:
		for monster in _monsters():
			if monster.global_position.distance_to(_node("Burning/" + title).global_position) < 260.0:
				monster.free() # These fights are like many others.
		await _use("Burning/" + title, Vector2(0, 16))
		if title == "FreedRoad":
			await _reopen()
			_check(_log.done == 1 and _node("Burning").visible and not _node("Camp/Tent1").visible, "after continuing, the meadows still burn, and the first one is counted")
	await _until_target(&"camp_burned")
	_check(_log.current_step().target == &"camp_burned", "all three are found")


func _test_camp() -> void:
	_player.global_position = Vector2(1900, 380)
	await _walk([Vector2(122.5, 20.5)])
	await _until_talk()
	await _read_all()
	await _wait(5)
	for number in 3:
		await _win(Vector2(124, 19.5), "raider %d" % (number + 1))
	await _until_target(&"corvin_burn")
	await _use("Burning/CorvinBurn", Vector2(0, 16))
	await _until_talk()
	await _read_all()
	await _wait(5)
	await _use("Burning/HaleFallen", Vector2(0, 14))
	await _until_talk()
	await _read_all()
	await _wait(5)
	_check(_player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Hale's horn"), "he takes Hale's horn with him")
	_check(_log.current_step().target == &"stones_south", "now to the Singing Stones")
	_player.global_position = Vector2(1296, 680)
	_check(await _walk([Vector2(81, 41.5)]), "the path is free")
	await _walk([Vector2(81, 39)])
	await _until_talk()
	_check(_monster_named("General Morcant") != null, "General Morcant stands there")
	await _read_all()
	await _wait(5)
	await _walk([Vector2(81, 29)])
	await _until_talk()
	await _read_all()
	await _until_talk()
	_check(_node("FireRing").visible and _following() == 0 and _node("IsoldeHold").visible, "the ring of fire closes, and his friends are outside")
	await _read_all()
	await _wait(5)
	_check(_log.current_step().target == &"morcant" and (current_scene.get_node("Hud/Boss") as Control).visible, "the fight begins, with his bar at the bottom")


## The rules that make a general different from a captain.
func _test_rules() -> void:
	var boss := _monster_named("General Morcant") as General
	boss.target = null
	boss.foe = null
	boss.attacker.cancel()
	_player.global_position = boss.global_position + Vector2(0, 30)
	var box: Hurtbox = _player.get_node("Hurtbox")
	var slam: AttackData = boss.third_row[-1]
	var slash: AttackData = boss.data.attacks[0]
	_player.guard.raise()
	var with_parry := box.guard.judge()
	box.invincible = false
	var with_slam := box.receive(slam, Vector2.DOWN)
	_check(with_parry == Hurtbox.Result.PARRIED and with_slam == Hurtbox.Result.HIT, "an orange attack goes through a parry")
	_player.guard.raise()
	boss._start_attack(slash)
	boss._on_defended(Hurtbox.Result.PARRIED, _player.guard)
	_check(boss.attacker.phase != WeaponAttack.Phase.NONE and not boss.is_helpless(), "a parry in the middle of a row does not stop him")
	boss._next_in_row = boss.row.size()
	boss._on_defended(Hurtbox.Result.PARRIED, _player.guard)
	_check(boss.attacker.phase == WeaponAttack.Phase.NONE and boss.is_helpless(), "a parry of the last strike opens him")
	# Every general fights like his weapon: the battleaxe is slow and heavy, the daggers are fast and light.
	var vane: EnemyData = load("res://resources/enemies/vane.tres")
	var crake: EnemyData = load("res://resources/enemies/crake.tres")
	var order: Array[AttackData] = [slash, vane.attacks[0], crake.attacks[0]]
	for number: String in ["windup", "damage", "flinch_time", "knockback", "guard_weight"]:
		_check(order[0].get(number) > order[1].get(number) and order[1].get(number) > order[2].get(number), "%s: axe, sword, daggers" % number)
	boss.foe = _player
	boss._call_fires(boss.data.attacks[2].fires)
	var circles := current_scene.get_node("Level").get_children().filter(func(child: Node) -> bool: return child is FireBurst)
	_check(circles.size() == 1 and circles[0].attack.reach > 60.0 and circles[0].global_position.distance_to(_player.global_position) < 2.0, "one huge circle of fire, with the hunter in its middle")
	circles[0].free()
	boss.foe = null
	# He dies here on purpose: everything begins again in the ring.
	_player.guard.lower()
	boss.health.take_damage(400.0)
	await _wait(3)
	_check(boss.phase == 2 and boss.row.size() == 3 and boss.is_gathering(), "below two thirds, the second phase begins")
	await _until_talk()
	await _read_all()
	_player.health.take_damage(9999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	boss = _monster_named("General Morcant")
	_check(boss.health.value == boss.health.maximum and boss.phase == 1 and boss.data.attacks.size() == 3, "after dying, he is fresh again")
	_check(_player.global_position.distance_to(Vector2(1296, 460)) < 40.0 and _node("FireRing").visible, "and the hunter is inside the ring")
	_press(KEY_A, true)
	await _wait(200)
	_press(KEY_A, false)
	_check(_player.global_position.x > 1126.0, "nobody walks through the ring of fire")


func _test_morcant() -> void:
	# The helper plays well but not well enough, so this hunter is tougher. How hard the fight is was measured apart.
	_player.health.maximum = 1200.0
	_player.health.restore()
	_enemy = _monster_named("General Morcant")
	var boss := _enemy as General
	var phases: Array[int] = []
	boss.phase_reached.connect(func(number: int) -> void: phases.append(number))
	var fires := [0]
	current_scene.get_node("Level").child_entered_tree.connect(func(child: Node) -> void: fires[0] += 1 if child is FireBurst else 0)
	for i in 30:
		await _fight_with_tactics()
		if boss.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(boss.health.is_dead() and not _player.health.is_dead(), "General Morcant is beaten (%d health left of 1200)" % _player.health.value)
	_check(phases == [2, 3], "he went through all his phases")
	_check(fires[0] > 12, "fire broke out of the ground (%d times)" % fires[0])


func _test_end() -> void:
	await _until_talk()
	await _read_all()
	for i in 600:
		if _log.current_step().target == &"brannoch_end" and not paused:
			break
		if _box.visible:
			await _read_all()
		await physics_frame
	_check(not _node("FireRing").visible and _node("MarekEnd").visible and not (current_scene.get_node("Hud/Boss") as Control).visible, "the ring goes out, and everybody comes")
	await _reopen()
	_check(not _node("FireRing").visible and _node("BrannochEnd").visible and _monster_named("General Morcant") == null, "after continuing, he stays beaten")
	await _use("BrannochEnd", Vector2(0, 16))
	await _until_talk()
	_check(_look() != "night" and _node("HaleGrave").visible, "in the morning they bury Hale")
	await _read_all()
	await _wait(10)
	await _until_part_begins()
	_check(current_scene.get_node("Level").scene_file_path.ends_with("meadows.tscn") and _node("Star").visible and _player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Hale's horn"), "chapter 3 begins at once, and he keeps what he has")
	print("      fell %d times before the general" % _fell)


func _locals_at(place: Vector2) -> int:
	return _monsters().filter(func(monster: Enemy) -> bool: return monster.global_position.distance_to(place) < 200.0).size()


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
