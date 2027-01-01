extends "res://tests/story_test_base.gd"
## Automatic check of the second part of the prologue. It plays the real game from the start
## menu to the end with simulated keys: run back, fight the soldiers, meet the captain.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/attack_test.gd

const TO_EDGE: Array[Vector2] = [Vector2(68, 17), Vector2(64, 20), Vector2(60.8, 23)]
const TO_FIELD: Array[Vector2] = [Vector2(32, 24.5), Vector2(32, 27)]
const TO_WELL: Array[Vector2] = [Vector2(32, 24.5), Vector2(25.5, 24.5)]


func _run() -> void:
	await _test_menu()
	await _test_way_back()
	await _test_road()
	await _test_tobin()
	await _test_captain(false)
	await _test_ending()
	# Again with a hunter who fights well.
	await _skip_to_captain()
	await _test_captain(true)


func _test_menu() -> void:
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	_find_parts()
	await _wait(3)
	var menu: StartMenu = current_scene.get_node("StartMenu")
	_check(menu.visible and paused and not _player.visible, "the game opens with the start menu")
	await _tap(KEY_I)
	await _wait(3)
	_check(not _gear.visible, "the gear screen stays closed on the start menu")
	await _tap(KEY_DOWN)
	await _wait(2)
	await _tap(KEY_ENTER)
	await _until_part_begins()
	_check(not menu.visible and _level() == "Village Attack" and _player.visible, "the keyboard can choose part two")
	_check(_player.armed and _player.belongings.worn.size() == 5 and _player.health.value == 140.0,
			"he starts it with his weapons and all his gear")
	await _read_all()


func _test_way_back() -> void:
	_check(_log.step_index == 0 and _monsters().size() == 2, "the captain and one soldier already stand in the village")
	var captain := _monster_named("Captain Varrek")
	captain.health.take_damage(50.0)
	_check(captain.health.value == captain.health.maximum, "nothing can hurt the captain yet")
	_check(await _walk(TO_EDGE), "the road back is open")
	_press(KEY_A, true)
	await _wait(40)
	_press(KEY_A, false)
	_check(_box.visible, "Mira stops him at the edge of the forest")
	await _read_all()
	_check(_log.step_index == 1, "she sends him to the well")


func _test_road() -> void:
	_check(_monsters().size() == 4, "two soldiers are on the road")
	for number in 2:
		_enemy = _next_soldier()
		await _approach()
		var frames := await _fight_carefully()
		print("      soldier %d: %.1f seconds, %d health left" % [number + 1, frames / 60.0, _player.health.value])
		if _player.health.is_dead():
			await _wait(20)
			await _tap(KEY_R)
			await _wait(5)
			_check(_log.step_index == 1, "losing keeps the progress")
			_enemy = _next_soldier()
			await _approach()
			await _fight_carefully()
		await _wait(20)
	await _wait(90)
	_check(_box.visible, "then he hears Tobin")
	await _read_all()
	_check(_log.step_index == 2, "both soldiers on the road are beaten")


func _test_tobin() -> void:
	_player.health.take_damage(_player.health.value - 30.0)
	await _walk(TO_FIELD)
	_enemy = _next_soldier()
	_check(_enemy != null, "a soldier is in the field")
	# Lose on purpose.
	for i in 3000:
		await physics_frame
		if _player.health.is_dead():
			break
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	_check(_log.step_index == 2 and _player.global_position.distance_to(_spawn_point()) < 2.0 and _monsters().size() == 2,
			"after losing, only the soldier in the field is left to fight")
	_player.global_position = TO_FIELD[0] * TILE
	_enemy = _next_soldier()
	await _approach()
	await _fight_carefully()
	_check(_enemy.health.is_dead() and not _player.health.is_dead(), "Tobin is saved (%d health left)" % _player.health.value)
	_player.health.take_damage(5.0)
	await _wait(90)
	await _read_all()
	_check(_log.step_index == 3 and _player.health.value == _player.health.maximum, "his drink heals the hunter")


func _test_captain(fights: bool) -> void:
	_check(await _walk(TO_WELL), "the well can be reached")
	_press(KEY_A, true)
	await _wait(40)
	_press(KEY_A, false)
	_check(_box.visible, "the captain speaks")
	await _read_all()
	_enemy = _monster_named("Captain Varrek")
	_check(_log.step_index == 4 and _enemy.target == _player, "the fight against the captain begins")
	var start := Engine.get_physics_frames()
	if fights:
		# A perfect fighter: nothing ever hits him.
		for i in 200:
			if _box.visible or _player.state == Player.State.DEAD:
				break
			_enemy.health.take_damage(10.0)
			_player.health.restore()
			await _wait(5)
		_check(_enemy.health.value == _enemy.health.maximum * 0.6, "the captain has enough after losing 40 percent")
	else:
		for i in 3000:
			await physics_frame
			if _player.state == Player.State.DEAD:
				break
		_check(_player.health.value == 1.0, "the captain wins in %.1f seconds, but the hunter lives"
				% ((Engine.get_physics_frames() - start) / 60.0))
	await _wait(5)
	_check(_player.state == Player.State.DEAD and not (current_scene.get_node("Hud/Result") as Control).visible,
			"he is knocked out, without the message that he died")
	for i in 200:
		if _box.visible:
			break
		await physics_frame
	_check(_box.visible, "the captain spares him")
	await _read_all()
	await _wait(5)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused, "part two ends")


func _test_ending() -> void:
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


func _skip_to_captain() -> void:
	await _choose_part(1)
	await _read_all()
	_log.report(_log.current_step().target)
	while _log.step_index < 3:
		_next_soldier().health.take_damage(1000.0)
		await _wait(90)
		await _read_all()
	_player.global_position = TO_WELL[0] * TILE
	await _wait(3)


## The nearest soldier who is still standing.
func _next_soldier() -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		if monster.data.display_name != "Captain Varrek" and (best == null or _distance(monster) < _distance(best)):
			best = monster
	return best


func _distance(monster: Enemy) -> float:
	return monster.global_position.distance_to(_player.global_position)


## Walks along the road until the soldier has seen him.
func _approach() -> void:
	for i in 40:
		if _distance(_enemy) < 100.0:
			break
		var way := _enemy.global_position - _player.global_position
		await _walk([(_player.global_position + way.limit_length(40.0)) / TILE])
