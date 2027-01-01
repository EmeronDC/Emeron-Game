extends "res://tests/fight_test_base.gd"
## Automatic check of the sword fight. It presses real keys in the real game scene.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/combat_test.gd

var _light: AttackData
var _heavy: AttackData


func _run() -> void:
	_light = _player.weapon.light_attack
	_heavy = _player.weapon.heavy_attack

	await _test_light_attack()
	await _test_heavy_attack()
	await _test_aiming()
	await _test_wall_blocks_sword()
	await _test_stamina()
	await _test_dodge()
	await _test_enemy_chase_and_warning()
	await _test_enemy_walks_around_tree()
	await _test_losing_and_restart()
	await _test_winning()


func _test_light_attack() -> void:
	await _new_fight()
	await _tap(KEY_J)
	await _wait(40)
	_check(_enemy.health.value == _enemy.health.maximum - _light.damage,
			"light attack hits once for %d" % _light.damage)
	_check(_enemy.global_position.x > PLAYER_SPOT.x + 23.0, "the enemy is pushed back")


func _test_heavy_attack() -> void:
	await _new_fight()
	_enemy._start_attack(_enemy.data.attacks[0])
	await _tap(KEY_K)
	await _wait(25)
	_check(_enemy.health.value == _enemy.health.maximum - _heavy.damage,
			"heavy attack hits once for %d" % _heavy.damage)
	_check(_enemy.state != Enemy.State.ATTACK and _player.health.value == _player.health.maximum,
			"heavy attack interrupts the enemy's attack")

	await _new_fight()
	_enemy._start_attack(_enemy.data.attacks[0])
	await _tap(KEY_J)
	await _wait(12)
	_check(_enemy.health.value < _enemy.health.maximum and _enemy.state == Enemy.State.ATTACK,
			"light attack does not interrupt it")


func _test_aiming() -> void:
	await _new_fight(Vector2(-22, 0))
	await _tap(KEY_J)
	await _wait(40)
	_check(_enemy.health.value == _enemy.health.maximum, "key attack misses an enemy behind the hunter")
	_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(-60, -9))
	await _wait(40)
	_check(_enemy.health.value < _enemy.health.maximum, "mouse attack turns towards the pointer")
	for spot: Vector2 in [Vector2(70, -50), Vector2(-40, 60), Vector2(30, 80)]:
		_click(MOUSE_BUTTON_LEFT, _player.attacker.global_position + spot)
		await _wait(3)
		_check(_player.attacker.direction.angle_to(spot) < 0.05 and _player.attacker.direction.angle_to(spot) > -0.05,
				"a click at %s strikes exactly that way" % spot)
		await _wait(40)

	await _new_fight(Vector2(60, 0))
	await _tap(KEY_J)
	await _wait(40)
	_check(_enemy.health.value == _enemy.health.maximum, "an enemy out of reach is not hit")


func _test_wall_blocks_sword() -> void:
	await _new_fight()
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(2, 40)
	wall.add_child(shape)
	current_scene.add_child(wall)
	wall.global_position = PLAYER_SPOT + Vector2(11, 0)
	await _wait(2)
	await _tap(KEY_J)
	await _wait(40)
	_check(_enemy.health.value == _enemy.health.maximum, "a wall in between stops the sword")


func _test_stamina() -> void:
	await _new_fight(Vector2(100, 0))
	var refusals := [0]
	_player.stamina.refused.connect(func() -> void: refusals[0] += 1)
	await _tap(KEY_K)
	_check(_player.stamina.value == _player.stamina.maximum - _heavy.stamina_cost, "heavy attack costs stamina")
	await _wait(55)
	for i in 2:
		await _tap(KEY_K)
		await _wait(55)
	var low := _player.stamina.value
	await _tap(KEY_K)
	_check(refusals[0] == 1 and _player.state == Player.State.FREE, "no attack without enough stamina (%d left)" % low)
	await _wait(240)
	_check(_player.stamina.value == _player.stamina.maximum, "stamina refills when resting")


func _test_dodge() -> void:
	# Roll straight through the slash at the moment it strikes.
	await _new_fight()
	_enemy.facing = Vector2.LEFT
	_enemy._start_attack(_enemy.data.attacks[0])
	while _enemy.attacker.phase == WeaponAttack.Phase.WINDUP and _enemy.attacker.progress() < 0.85:
		await physics_frame
	_press(KEY_D, true)
	await _tap(KEY_SPACE)
	await _wait(25)
	_press(KEY_D, false)
	_check(_player.health.value == _player.health.maximum, "a timed dodge avoids the slash")
	_check(_player.global_position.x > _enemy.global_position.x, "the dodge can pass the enemy")

	# The safe moment ends before the roll does.
	await _new_fight(Vector2(200, 0))
	await _tap(KEY_SPACE)
	var safe_frames := 0
	var roll_frames := 0
	while _player.state == Player.State.DODGE:
		safe_frames += int(_player.hurtbox.invincible)
		roll_frames += 1
		await physics_frame
	_check(safe_frames > 5 and safe_frames < roll_frames, "the dodge is safe for only part of the roll")


func _test_enemy_chase_and_warning() -> void:
	await _new_fight(Vector2(110, 0), false)
	var used: Dictionary[float, bool] = {}
	var shortest_warning := 99
	var warning := 0
	for i in 600:
		await physics_frame
		if _enemy.attacker.phase == WeaponAttack.Phase.WINDUP:
			warning += 1
			used[_enemy.attacker.attack.damage] = true
		elif warning > 0:
			shortest_warning = mini(shortest_warning, warning)
			warning = 0
	_check(used.size() == 2, "the soldier chases and uses both his attacks")
	_check(shortest_warning >= 24, "every attack is announced (shortest warning %d frames)" % shortest_warning)


func _test_enemy_walks_around_tree() -> void:
	# A tree trunk on the test map stands exactly between these two places.
	await _new_fight(Vector2.ZERO, false)
	_enemy.global_position = Vector2(488, 556)
	_player.global_position = Vector2(488, 618)
	var blocked := false
	for i in 400:
		await physics_frame
		blocked = blocked or _enemy._sidestep_left > 0.0
		if _enemy.global_position.y > 590.0:
			break
	_check(blocked and _enemy.global_position.y > 590.0, "the soldier gets around a tree")


func _test_losing_and_restart() -> void:
	await _new_fight(Vector2(110, 0), false)
	for i in 3000:
		await physics_frame
		if _player.health.is_dead():
			break
	await _wait(60)
	var title: Label = current_scene.get_node("Hud/Result/Title")
	_check(_player.state == Player.State.DEAD and title.is_visible_in_tree() and title.text == "YOU DIED",
			"standing still loses the fight")
	var before := _player.global_position
	_press(KEY_D, true)
	await _tap(KEY_J)
	await _wait(20)
	_press(KEY_D, false)
	_check(_player.global_position == before and _player.attacker.phase == WeaponAttack.Phase.NONE,
			"a dead hunter can't move or attack")
	await _tap(KEY_R)
	await _wait(5)
	_find_fighters()
	_check(_player.health.value == _player.health.maximum and _enemy.health.value == _enemy.health.maximum,
			"R starts a new fight")


## Plays like a careful person: dodge the warning sideways, then strike back.
func _test_winning() -> void:
	await _new_fight(Vector2(110, 0), false)
	var frames := 0
	while not _enemy.health.is_dead() and not _player.health.is_dead() and frames < 3600:
		frames += 1
		await physics_frame
		if _player.state != Player.State.FREE:
			continue
		var to_enemy := _enemy.global_position - _player.global_position
		var attacker := _enemy.attacker
		if attacker.phase == WeaponAttack.Phase.WINDUP:
			if attacker.progress() > 0.8:
				# Sideways means across the line of the attack.
				var side := KEY_W if absf(to_enemy.x) > absf(to_enemy.y) else KEY_D
				_press(side, true)
				await _tap(KEY_SPACE)
				_press(side, false)
		elif to_enemy.length() < 34.0 and _player.stamina.value > 40.0:
			_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(0, -9))
			await _wait(2)
		elif to_enemy.length() >= 34.0 and attacker.phase == WeaponAttack.Phase.RECOVERY:
			var key := KEY_D if to_enemy.x > 0.0 else KEY_A
			if absf(to_enemy.y) > absf(to_enemy.x):
				key = KEY_S if to_enemy.y > 0.0 else KEY_W
			_press(key, true)
			await _wait(3)
			_press(key, false)
	await _wait(30)
	var title: Label = current_scene.get_node("Hud/Result/Title")
	_check(_enemy.health.is_dead() and title.is_visible_in_tree() and title.text == "VICTORY",
			"dodging and striking back wins (%.1f seconds, %d health left)" % [frames / 60.0, _player.health.value])
