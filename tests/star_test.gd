extends "res://tests/book_test.gd"
## Automatic check of the third part of chapter 3. It plays the real game with simulated keys: the Grey Coast, the search for
## Tamsin, the last letter, the tongue of the bell, and the fight against General Crake.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/star_test.gd

const ARENA := Vector2(1864, 322)


func _run() -> void:
	await _new_game(11)
	await _test_coast()
	await _test_search()
	await _test_chapel()
	await _test_salt_pans_at_night()
	await _test_crake_rules()
	await _test_crake()
	await _test_morning()


func _test_coast() -> void:
	_check(_level() == "Coast" and _look() == "day", "part 3 starts on the Grey Coast by day")
	_check(not _node("TamsinGrave").visible and not _node("GuldaNight").visible and not _node("CrakeStands").visible and not _node("FogRing").visible and not _node("TowerLit").visible and not _node("Morning").visible, "nothing has happened yet")
	await _read_all()
	await _use("Day/Brannoch", Vector2(0, 14))
	await _until_target(&"tamsin_tent")
	await _use("TentOfTamsin", Vector2(0, 12))
	await _until_free()
	_check(_following() == 2 and _node("WennaAlly").visible and not _node("Day/Wenna").visible, "Isolde and Wenna come with him")
	for title: String in ["Marek", "Finn", "Piet", "Carving", "DrownedStones", "LevinName", "Bottle"]:
		await _use(title, Vector2(0, 14))
	await _use("WhaleBoots", Vector2(0, 14))
	await _use("NetHood", Vector2(0, 14))
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("Sea boots" in names and "Oilskin hood" in names, "the map hides boots and a hood")
	_free_all()
	for way: Array in [
			["the chapel", [Vector2(40, 47), Vector2(42, 33), Vector2(39, 23), Vector2(40, 21.5)]],
			["the house of the doves", [Vector2(40, 47), Vector2(66, 45), Vector2(70, 31), Vector2(75, 21)]],
			["the salt pans", [Vector2(40, 47), Vector2(60, 46), Vector2(58.5, 58), Vector2(60, 65.5)]],
			["the village and the lighthouse", [Vector2(40, 47), Vector2(66, 44.5), Vector2(80, 46), Vector2(92, 47.5), Vector2(108, 47.5), Vector2(108, 42), Vector2(113, 31), Vector2(116, 24)]],
			["the wreck", [Vector2(40, 47), Vector2(66, 44.5), Vector2(80, 46), Vector2(92, 47.5), Vector2(92.5, 62), Vector2(90, 65), Vector2(90, 71)]]]:
		_player.global_position = Vector2(400, 752)
		var places: Array[Vector2] = []
		places.assign(way[1])
		_check(await _walk(places), "the way to %s is free" % way[0])
	_player.global_position = Vector2(400, 800)
	_check(await _walk([Vector2(30, 62), Vector2(34, 71)]), "the way to the whale is free")
	_player.global_position = Vector2(1800, 720)
	_press(KEY_D, true)
	await _wait(200)
	_press(KEY_D, false)
	_check(_player.global_position.x < 1980.0, "nobody walks into the sea")


func _test_search() -> void:
	for title: String in ["Nils", "Merle", "Anke"]:
		_free_all()
		await _use(title, Vector2(0, 14))
		await _until_free()
	_check(_log.current_step().target == &"dove_keeper", "three people have told him about Tamsin")
	await _use("Gulda", Vector2(0, 14))
	await _until_target(&"dove_fight")
	await _reopen()
	_check(_log.current_step().target == &"dove_fight" and _following() == 2, "after continuing, the grey men are still there")
	for number in 9:
		if _log.current_step().target != &"dove_fight":
			break
		await _win(Vector2(75, 22), "Doves %d" % (number + 1))
	await _until_target(&"levin_grave")
	_check(_node("TamsinGrave").visible, "Tamsin is at the chapel")


func _test_chapel() -> void:
	await _use("TamsinGrave", Vector2(0, 14))
	await _until_free()
	_check(_look() == "night" and _node("TamsinAlly").visible and not _node("TamsinGrave").visible and _following() == 3, "in the evening, Tamsin comes with them")
	_check(_node("GuldaNight").visible and not _node("Gulda").visible, "Gulda waits for the last letter")
	await _reopen()
	_check(_following() == 3 and not _node("TamsinGrave").visible, "after continuing, she is still with them")
	await _use("GuldaNight", Vector2(0, 14))
	await _until_target(&"salt_night")


func _test_salt_pans_at_night() -> void:
	_player.global_position = Vector2(950, 940)
	for number in 12:
		if _log.current_step().target != &"salt_night":
			break
		await _win(Vector2(60, 66.5), "Salt pans %d" % (number + 1))
	await _until_target(&"bell_tongue")
	await _use("BellTongue", Vector2(0, 12))
	await _until_free()
	_check(not _node("Tongue").visible and _node("CrakeStands").visible and _log.current_step().target == &"light_edge", "they have the tongue of the bell")
	_player.global_position = Vector2(1740, 560)
	await _walk([Vector2(113, 31)])
	await _until_target(&"into_fog")
	await _walk([Vector2(116, 23.5)])
	await _until_target(&"crake")
	await _wait(5)
	_check(_node("FogRing").visible and _following() == 0 and not _node("CrakeStands").visible and (current_scene.get_node("Hud/Boss") as Control).visible, "the fog closes, and the fight begins")


## His own rules: he steps into the fog, comes back with shapes of mist, and the bell ends that.
func _test_crake_rules() -> void:
	var boss := _monster_named("General Crake") as Listener
	_player.health.maximum = 5000.0
	_player.health.restore()
	await _until_hidden(boss)
	_check(boss.is_hidden() and boss._hurtbox.invincible and boss.collision_layer == 0, "he steps into the fog, where nothing reaches him")
	await _until_back(boss)
	_check(boss.state == Enemy.State.ATTACK and not boss._hurtbox.invincible and _shades().is_empty(), "he comes back alone and strikes")
	_check(boss.global_position.distance_to(_player.global_position) < 75.0, "close to the hunter")
	boss.health.take_damage(400.0)
	await _wait(3)
	_check(boss.phase == 2, "the second phase begins")
	await _until_talk()
	await _read_all()
	await _until_hidden(boss)
	_player.global_position = ARENA
	await _until_back(boss)
	var mist := _shades()
	_check(mist.size() == 2, "two shapes of mist come back with him")
	var moments := {boss.attacker.attack.windup: true}
	for shade: Shade in mist:
		moments[shade.attacker.attack.windup] = true
	_check(moments.size() == 3, "each of them strikes at another moment")
	_check(mist.all(func(shade: Shade) -> bool: return not shade.get_node("Sprite").is_in_group(ShadowLayer.MOVING)) and boss._sprite.is_in_group(ShadowLayer.MOVING), "mist has no shadow, he has one")
	(mist[0] as Shade)._hurtbox.receive(_player.weapon.light_attack if "light_attack" in _player.weapon else boss.ambush, Vector2.RIGHT)
	_check((mist[0] as Shade).state == Enemy.State.DEAD, "one blow is enough for a shape of mist")
	await _wait(150)
	_check(_shades().is_empty(), "after their strike, they are gone")
	boss.health.take_damage(400.0)
	await _wait(3)
	var tower := _node("TowerDark") as Lighthouse
	_check(boss.phase == 3 and tower.is_lit, "in the last phase, the light is on and the bell rings")
	await _until_talk()
	await _read_all()
	await _until_hidden(boss)
	await _until_back(boss)
	_check(_shades().is_empty(), "no mist comes with him any more")
	_player.health.take_damage(99999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	boss = _monster_named("General Crake")
	_check(boss.health.value == boss.health.maximum and boss.phase == 1 and not tower.is_lit, "after dying, he is fresh again, and the light is out")
	_check(_node("FogRing").visible and _player.global_position.distance_to(ARENA + Vector2(0, 40)) < 40.0, "and the hunter is inside the fog")
	_press(KEY_A, true)
	await _wait(200)
	_press(KEY_A, false)
	_check(_player.global_position.x > ARENA.x - 170.0, "nobody walks out of the fog")


func _test_crake() -> void:
	# How hard the fight is was measured apart. This hunter is tougher than any player.
	_player.health.maximum = 5000.0
	_player.health.restore()
	_enemy = _monster_named("General Crake")
	var boss := _enemy as Listener
	var phases: Array[int] = []
	boss.phase_reached.connect(func(number: int) -> void: phases.append(number))
	for i in 30:
		await _fight_with_tactics()
		if boss.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(boss.health.is_dead() and not _player.health.is_dead(), "General Crake is beaten (%d health left of 5000)" % _player.health.value)
	_check(phases == [2, 3], "he went through all his phases")


func _test_morning() -> void:
	await _until_talk()
	await _until_target(&"tamsin_end")
	await _until_free()
	_check(not _node("FogRing").visible and _node("TamsinEnd").visible and (_node("TowerLit") as Lighthouse).is_lit and not _node("TowerDark").visible, "the fog is gone, and the light stays on")
	await _reopen()
	_check((_node("TowerLit") as Lighthouse).is_lit and not _node("TowerDark").visible and _monster_named("General Crake") == null, "after continuing, he stays beaten")
	await _use("TamsinEnd", Vector2(0, 14))
	await _until_target(&"king_letter")
	await _use("KingLetter", Vector2(0, 12))
	await _until_free()
	_check(_look() != "night" and _node("Morning").visible and not _node("Day").visible, "in the morning, the boats are back")
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("Coat of the Listener" in names and "Levin's whistle" in names, "he has the coat and the whistle")
	await _use("Morning/Brannoch", Vector2(0, 14))
	await _wait(10)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible, "three generals have fallen")
	print("      fell %d times before the general" % _fell)


func _shades() -> Array:
	return current_scene.get_node("Level").get_children().filter(func(child: Node) -> bool: return child is Shade and (child as Shade).state != Enemy.State.DEAD)


func _until_hidden(boss: Listener) -> void:
	for i in 1800:
		if boss.is_hidden():
			return
		_player.health.restore()
		await physics_frame


func _until_back(boss: Listener) -> void:
	for i in 180:
		if not boss.is_hidden():
			return
		await physics_frame
