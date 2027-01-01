extends "res://tests/fight_test_base.gd"
## Automatic check of blocking, parrying, stagger, stun and the bow.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/defence_and_bow_test.gd


func _run() -> void:
	await _test_block()
	await _test_parry()
	await _test_parry_needs_timing()
	await _test_guard_is_limited()
	await _test_stun()
	await _test_bow()
	await _test_arrow_and_walls()
	await _test_bow_cannot_block()
	await _test_winning_with_parries()


## The enemy starts its slash at the hunter, who presses E this long before the strike.
func _slash_against_guard(seconds_before: float, hold: bool) -> void:
	await _new_fight()
	_enemy.facing = Vector2.LEFT
	var slash := _enemy.data.attacks[0]
	_enemy._start_attack(slash)
	await _wait(roundi((slash.windup - seconds_before) * 60.0))
	_press(KEY_E, true)
	if not hold:
		await _wait(2)
		_press(KEY_E, false)
	while _enemy.attacker.phase == WeaponAttack.Phase.WINDUP:
		await physics_frame
	await _wait(12)
	_press(KEY_E, false)


func _test_block() -> void:
	await _slash_against_guard(0.35, true)
	var expected := _enemy.data.attacks[0].damage * (1.0 - _player.guard.block_reduction)
	_check(is_equal_approx(_player.health.maximum - _player.health.value, expected),
			"a block lets through only %.0f damage" % expected)
	_check(is_equal_approx(_enemy.stagger.value, _player.guard.block_stagger), "a block adds some stagger")


func _test_parry() -> void:
	await _slash_against_guard(0.1, false)
	_check(_player.health.value == _player.health.maximum, "a timed parry takes no damage")
	_check(is_equal_approx(_enemy.stagger.value, _player.guard.parry_stagger), "a parry adds a lot of stagger")
	_check(_player.stamina.maximum - _player.stamina.value < _player.dodge_stamina, "a parry costs less than a dodge")
	_enemy.target = _player
	var open_for := 0
	while _enemy.attacker.phase == WeaponAttack.Phase.NONE and open_for < 200:
		open_for += 1
		await physics_frame
	_check(open_for >= 45, "the parried soldier is open for %.1f seconds" % (open_for / 60.0))


func _test_parry_needs_timing() -> void:
	await _slash_against_guard(0.4, false)
	_check(_player.health.value < _player.health.maximum, "tapping too early does not parry")

	# Hammering the key may block, but never parries after the first try.
	await _new_fight()
	_enemy.facing = Vector2.LEFT
	_enemy._start_attack(_enemy.data.attacks[0])
	for i in 9:
		await _tap(KEY_E)
		await _wait(3)
	_check(_enemy.stagger.value < _player.guard.parry_stagger, "hammering the key does not parry")


func _test_guard_is_limited() -> void:
	await _new_fight(Vector2(200, 0))
	_press(KEY_E, true)
	await _wait(60)
	_check(_player.guard.raised, "the guard stays up while the key is held")
	await _wait(500)
	_check(not _player.guard.raised, "the guard drops when stamina runs out")
	_press(KEY_E, false)


func _test_stun() -> void:
	await _new_fight()
	_enemy.stagger.add(1000.0)
	_enemy.target = _player
	_check(_enemy.state == Enemy.State.STUNNED, "a full stagger bar stuns")
	await _tap(KEY_J)
	await _wait(20)
	var expected := _player.weapon.light_attack.damage * _enemy.stagger.stun_damage
	_check(is_equal_approx(_enemy.health.maximum - _enemy.health.value, expected), "a stunned enemy takes more damage")
	await _wait(60)
	_check(_enemy.state == Enemy.State.STUNNED and _enemy.attacker.phase == WeaponAttack.Phase.NONE,
			"a stunned enemy does nothing")
	await _wait(120)
	_check(_enemy.state != Enemy.State.STUNNED and _enemy.stagger.value == 0.0, "the stun ends and the bar is empty")
	_enemy.stagger.add(10.0)
	_check(_enemy.stagger.value < 10.0, "stagger counts for less right after a stun")


func _test_bow() -> void:
	await _new_fight(Vector2(120, 0))
	await _tap(KEY_Q)
	_check(_player.weapon == _player.ranged_weapon, "Q switches to the bow")
	await _tap(KEY_J)
	await _wait(60)
	_check(_enemy.health.maximum - _enemy.health.value == _player.weapon.light_attack.damage, "an arrow hits from far away")
	var before := _enemy.health.value
	await _tap(KEY_K)
	await _wait(90)
	_check(before - _enemy.health.value == _player.weapon.heavy_attack.damage, "a strong shot hits harder")

	await _new_fight(Vector2(0, -90))
	await _tap(KEY_Q)
	_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(0, -9))
	await _wait(60)
	_check(_enemy.health.value < _enemy.health.maximum, "the bow aims at the mouse")
	await _tap(KEY_Q)
	_check(_player.weapon == _player.melee_weapon, "Q switches back to the sword")


func _test_arrow_and_walls() -> void:
	await _new_fight(Vector2(100, 0))
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(8, 40)
	wall.add_child(shape)
	current_scene.add_child(wall)
	wall.global_position = PLAYER_SPOT + Vector2(50, 0)
	await _tap(KEY_Q)
	await _tap(KEY_J)
	await _wait(90)
	_check(_enemy.health.value == _enemy.health.maximum, "a wall stops an arrow")
	var arrows := current_scene.find_children("*", "Arrow", true, false).size()
	_check(arrows == 0, "no arrows are left behind")


func _test_bow_cannot_block() -> void:
	await _new_fight()
	await _tap(KEY_Q)
	await _tap(KEY_E)
	_check(not _player.guard.raised and _player.stamina.value == _player.stamina.maximum, "the bow can't block")


## Waits for each attack, parries it and strikes back twice.
func _test_winning_with_parries() -> void:
	await _new_fight(Vector2(60, 0), false)
	var frames := 0
	var stuns := [0]
	_enemy.stagger.stunned.connect(func() -> void: stuns[0] += 1)
	while not _enemy.health.is_dead() and not _player.health.is_dead() and frames < 2400:
		frames += 1
		await physics_frame
		var attacker := _enemy.attacker
		var near := _enemy.global_position.distance_to(_player.global_position) < 34.0
		if attacker.phase == WeaponAttack.Phase.WINDUP:
			if attacker.attack.windup * (1.0 - attacker.progress()) < 0.1 and _player.state == Player.State.FREE:
				_press(KEY_E, true)
				await _wait(2)
				_press(KEY_E, false)
		elif near and _player.state == Player.State.FREE and _enemy.attacker.phase == WeaponAttack.Phase.NONE:
			if _enemy.state == Enemy.State.STUNNED or _enemy._reaction.flinch_left > 0.35:
				_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(0, -9))
				await _wait(2)
	await _wait(5)
	_check(_enemy.health.is_dead() and stuns[0] > 0, "parrying wins and stuns (%.1f seconds, %d health left, %d stuns)" % [
			frames / 60.0, _player.health.value, stuns[0]])
