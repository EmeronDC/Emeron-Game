extends "res://tests/price_test.gd"
## Automatic check of the second part of chapter 3. It plays the real game with simulated keys: the Kingsfields, the three
## stores, the evening with Corvin, the windmill, and the fight against General Vane.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/book_test.gd


func _run() -> void:
	await _new_game(10)
	await _test_camp_and_map()
	await _test_stores()
	await _test_evening()
	await _test_larkmoor()
	await _test_vane_rules()
	await _test_vane()
	await _test_book()


func _test_camp_and_map() -> void:
	_check(_level() == "Kingsfields" and _look() == "day", "part 2 starts in the Kingsfields by day")
	_check(_node("Day").visible and not _node("Evening").visible and not _node("Attack").visible and not _node("ShieldRing").visible and not _node("MillDown").visible, "nothing has happened yet")
	_check(_following() == 0, "nobody follows him yet")
	await _read_all()
	await _walk([Vector2(16.5, 47)])
	await _use("YrsaDay", Vector2(0, 14))
	_check(_following() == 1 and _log.current_step().target == &"stores", "Isolde comes with him")
	for title: String in ["Day/Corvin", "Day/Marek", "Maud", "Tally", "Lark/Tilda", "Lark/Joss", "Lark/Anselm"]:
		await _use(title, Vector2(0, 14))
	await _use("Scarecrow", Vector2(0, 14))
	await _use("ShrineBoots", Vector2(0, 14))
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("Scarecrow's hat" in names and "Boots from the shrine" in names, "the map hides a hat and a pair of boots")
	# From the camp to every place, over the bridge, and on to Larkmoor.
	_free_all()
	_player.global_position = Vector2(400, 738)
	_check(await _walk([Vector2(43, 46), Vector2(44, 34), Vector2(43, 24.5)]), "the way to the granary is free")
	_check(await _walk([Vector2(44, 34), Vector2(43, 46), Vector2(33, 47), Vector2(35, 58), Vector2(36, 67)]), "the way to the pitch is free")
	_player.global_position = Vector2(700, 738)
	_check(await _walk([Vector2(76, 46), Vector2(88, 45), Vector2(88, 60)]), "the way over the bridge to the wagons is free")
	_check(await _walk([Vector2(88, 45), Vector2(105, 42.5), Vector2(112, 43)]), "the way to Larkmoor is free")


func _test_stores() -> void:
	for title: String in ["GranaryDoor", "PitchFuse", "WagonTorch"]:
		_free_all()
		await _use(title, Vector2(0, 13))
		await _until_free()
		_check(not _node(title).visible, "%s is done" % title)
		if title == "GranaryDoor":
			await _reopen()
			_check(_log.done == 1 and _node("Hungry1").visible and not _node("GranaryDoor").visible, "after continuing, the granary stays open")
	_check(_node("PitchFire").visible and not _node("PitchStack").visible and _node("WagonFire").visible, "the pitch and the wagons burn")
	_check(_log.current_step().target == &"camp_evening", "all three are done")


func _test_evening() -> void:
	_free_all()
	await _use("BrannochDay", Vector2(0, 14))
	await _until_talk()
	_check(_look() == "night" and _node("Evening").visible and not _node("Day").visible and _following() == 0, "the evening comes")
	await _read_all()
	await _wait(5)
	await _use("CorvinFire", Vector2(0, 14))
	await _until_talk()
	_check(_look() != "night" and _node("Attack").visible and not _node("Lark").visible and not _node("Evening").visible, "in the morning Larkmoor burns")
	await _read_all()
	await _wait(5)
	_check(_following() == 2 and _node("CorvinAlly").visible, "Corvin and Isolde are with him")


func _test_larkmoor() -> void:
	_free_all()
	_player.global_position = Vector2(1500, 720)
	await _walk([Vector2(104, 43.2)])
	await _until_target(&"lark_soldiers")
	await _reopen()
	_check(_log.current_step().target == &"lark_soldiers" and _node("Attack").visible and _following() == 2, "after continuing, Larkmoor still burns")
	for number in 12:
		if _log.current_step().target != &"lark_soldiers":
			break
		await _win(Vector2(106, 43), "Larkmoor %d" % (number + 1))
	await _until_target(&"mill_door")
	_player.global_position = Vector2(1900, 700)
	_check(await _walk([Vector2(125, 44), Vector2(128.7, 41)]), "the way to the windmill is free")
	await _use("MillDoor", Vector2(0, 12))
	await _until_free()
	_check(_node("MillDown").visible and not _node("MillUp").visible and _node("Out1").visible and not _node("CorvinAlly").visible and not _node("Attack/MillFire").visible, "forty people are out, and the windmill falls")
	await _use("CorvinDown", Vector2(0, 14))
	await _until_free()
	_check(_player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Corvin's star"), "he keeps Corvin's star")
	_check(_node("VaneStands").visible and _log.current_step().target == &"into_ring", "General Vane has come")
	await _reopen()
	_check(_node("MillDown").visible and not _node("CorvinAlly").visible and _node("VaneStands").visible, "after continuing, nothing of it has changed back")
	_player.global_position = Vector2(1870, 840)
	await _walk([Vector2(116.9, 49.5)])
	await _until_target(&"vane")
	await _wait(5)
	_check(_node("ShieldRing").visible and _following() == 0 and not _node("VaneStands").visible and (current_scene.get_node("Hud/Boss") as Control).visible, "the shields close, and the fight begins")


## Her own rules: arrows in a line, and soldiers who step in.
func _test_vane_rules() -> void:
	var boss := _monster_named("General Vane") as General
	boss.target = null
	boss.foe = null
	boss.attacker.cancel()
	_player.global_position = boss.global_position + Vector2(0, 60)
	boss.foe = _player
	boss._call_fires(5)
	var places: Array = _bursts().map(func(burst: FireBurst) -> Vector2: return burst.global_position)
	_check(places.size() == 5 and places.all(func(place: Vector2) -> bool: return absf(place.y - places[0].y) < 1.0), "the arrows come in a line across his way")
	for burst in _bursts():
		burst.free()
	boss._tired_left = 0.0
	boss._pause_left = 0.0
	boss.state = Enemy.State.CHASE
	boss._since_call = boss.call_every - 1.0
	_check(not boss._wants_to_call(), "she doesn't call her arrows all the time")
	boss._since_call = boss.call_every
	boss._think(0.0)
	_check(boss.state == Enemy.State.ATTACK and boss.attacker.attack.fires == 3, "but every few seconds, also when he stands close to her")
	boss.attacker.cancel()
	boss.state = Enemy.State.CHASE
	boss._since_call = 0.0
	boss.foe = null
	boss.health.take_damage(400.0)
	await _wait(3)
	_check(boss.phase == 2 and boss._helpers.size() == 1 and _in_ring() == 2, "a soldier steps in when the second phase begins")
	await _until_talk()
	await _read_all()
	_player.health.take_damage(9999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	boss = _monster_named("General Vane")
	_check(boss.health.value == boss.health.maximum and boss.phase == 1 and _in_ring() == 1, "after dying, she is fresh again, and her helper is gone")
	_check(_node("ShieldRing").visible and _player.global_position.distance_to(Vector2(1870, 789)) < 40.0, "and the hunter is inside the ring")
	_press(KEY_A, true)
	await _wait(200)
	_press(KEY_A, false)
	_check(_player.global_position.x > 1700.0, "nobody walks through the shields")


func _test_vane() -> void:
	# How hard the fight is was measured apart. This hunter is tougher than any player.
	_player.health.maximum = 5000.0
	_player.health.restore()
	_enemy = _monster_named("General Vane")
	var boss := _enemy as General
	var phases: Array[int] = []
	boss.phase_reached.connect(func(number: int) -> void: phases.append(number))
	for i in 30:
		await _fight_with_tactics()
		if boss.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(boss.health.is_dead() and not _player.health.is_dead(), "General Vane is beaten (%d health left of 5000)" % _player.health.value)
	_check(phases == [2, 3], "she went through all her phases")
	_check(boss._helpers.size() == 3 and boss._helpers.all(func(helper: Variant) -> bool: return not is_instance_valid(helper) or helper.health.is_dead()), "nobody fights on without her")


func _test_book() -> void:
	await _until_talk()
	await _until_target(&"vane_book")
	await _until_free()
	_check(not _node("ShieldRing").visible and _node("VaneBook").visible and _node("YrsaEnd").visible, "the ring opens, and his friends come")
	await _reopen()
	_check(not _node("ShieldRing").visible and _node("VaneBook").visible and _monster_named("General Vane") == null, "after continuing, she stays beaten")
	await _use("VaneBook", Vector2(0, 14))
	await _until_free()
	_check(_node("CorvinStone").visible and not _node("CorvinDown").visible and not _node("Attack").visible, "they bury Corvin")
	_player.global_position = Vector2(1940, 760)
	_check(await _walk([Vector2(124.4, 45.6)]), "the way to the grave is free")
	await _use("CorvinGrave", Vector2(0, 14))
	await _until_part_begins()
	_check(_level() == "Coast" and _player.belongings.items.any(func(item: ItemData) -> bool: return item.display_name == "Vane's ring"), "the next part begins at once, and he keeps what he has")
	print("      fell %d times before the general" % _fell)


## The fights against the guards are like many others.
func _free_all() -> void:
	for monster in _monsters():
		monster.free()
	current_scene._locals.clear()


func _in_ring() -> int:
	return _monsters().filter(func(monster: Enemy) -> bool: return monster.global_position.distance_to(Vector2(1870, 745)) < 170.0).size()


func _bursts() -> Array:
	return current_scene.get_node("Level").get_children().filter(func(child: Node) -> bool: return child is FireBurst)
