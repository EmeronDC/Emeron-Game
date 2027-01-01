extends "res://tests/fight_test_base.gd"
## Automatic check of the king's army: archer, assassin, shieldbearer and pikeman.
## Every kind needs its own way of fighting. Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/army_test.gd


func _run() -> void:
	seed(7) # The assassin's luck is the same in every run.
	await _test_pikeman()
	await _test_archer()
	await _test_shieldbearer()
	await _test_assassin()
	await _test_fights()


## A new fight against one soldier of the army.
func _meet(kind: String, offset: Vector2, passive: bool = true) -> void:
	await _new_fight(Vector2(300, 0))
	_enemy.free()
	_enemy = (load("res://scenes/enemies/%s.tscn" % kind) as PackedScene).instantiate()
	_enemy.position = PLAYER_SPOT + offset
	current_scene.add_child(_enemy)
	_enemy.target = null if passive else _player
	await _wait(3)


func _test_pikeman() -> void:
	await _meet("pikeman", Vector2(52, 0), false)
	var full := _player.health.value
	await _wait(75)
	_check(_player.health.value < full, "the spear hits from more than three tiles away")
	await _meet("pikeman", Vector2(18, 0), false)
	await _wait(8)
	_check(_enemy.attacker.attack == _enemy.data.attacks[1], "close up he pushes with the shaft")
	await _wait(40)
	_check(_distance() > 30.0, "the push makes room for the spear again (%d pixels)" % _distance())


func _test_archer() -> void:
	await _meet("archer", Vector2(150, 0), false)
	var full := _player.health.value
	await _wait(100)
	_check(_player.health.value < full, "an arrow hits from far away")
	await _meet("archer", Vector2(150, 0), false)
	full = _player.health.value
	for i in 120:
		await physics_frame
		if _enemy.attacker.phase == WeaponAttack.Phase.WINDUP and _enemy.attacker.progress() > 0.85:
			break
	_press(KEY_S, true)
	await _wait(50)
	_press(KEY_S, false)
	_check(_player.health.value == full, "stepping aside late is enough to avoid it")
	await _meet("archer", Vector2(40, 0), false)
	await _wait(150) # One shot, then he makes room.
	_check(_distance() > 65.0, "he steps back when the hunter is close")
	await _meet("archer", Vector2(60, 0))
	_check(_enemy.health.maximum < 100.0, "he has little health")


func _test_shieldbearer() -> void:
	await _meet("shieldbearer", Vector2(26, 0))
	var man := _enemy as Shieldbearer
	var full := man.health.value
	_check(full > 150.0, "he has a lot of health")
	_player.attacker.report_hit(_player.ranged_weapon.heavy_attack, _hurtbox(), Vector2.RIGHT)
	_check(man.health.value == full, "the strongest arrow does nothing")
	_click(MOUSE_BUTTON_LEFT, man.global_position + Vector2(0, -9))
	await _wait(40)
	_check(man.health.value == full and man.has_shield_up(), "a light attack does nothing")
	_player.global_position = man.global_position - Vector2(26, 0)
	_mouse(man.global_position + Vector2(0, -9), true)
	await _wait(18)
	_mouse(man.global_position + Vector2(0, -9), false)
	await _wait(45)
	_check(not man.has_shield_up() and man.health.value < full, "a heavy attack knocks the shield aside")
	var before := man.health.value
	_player.global_position = man.global_position - Vector2(24, 0)
	_click(MOUSE_BUTTON_LEFT, man.global_position + Vector2(0, -9))
	await _wait(30)
	_check(man.health.value < before, "then light attacks hurt him")
	await _wait(260)
	_check(man.has_shield_up(), "after a while the shield is up again")


func _test_assassin() -> void:
	await _meet("assassin", Vector2(26, 0))
	_enemy.health.lowest = 1.0
	_check(_enemy.health.maximum < 100.0, "he has little health")
	for weapon: WeaponData in [_player.melee_weapon, _player.ranged_weapon]:
		var evaded := 0
		for i in 400:
			_enemy._reaction.flinch_left = 0.0
			if _hurtbox().receive(weapon.light_attack, Vector2.RIGHT) == Hurtbox.Result.EVADED:
				evaded += 1
			_enemy.stagger.value = 0.0
		_check(evaded > 312 and evaded < 368, "he steps aside from %d of 400 hits with the %s" % [evaded, weapon.display_name.to_lower()])
	await _meet("assassin", Vector2(50, 0), false)
	for i in 200:
		await physics_frame
		if _enemy.attacker.phase == WeaponAttack.Phase.WINDUP and _enemy.attacker.progress() > 0.8:
			break
	await _tap(KEY_L)
	await _wait(16)
	_check(_enemy._is_open(), "a parry makes him stand still")
	var hits := 0
	for i in 20:
		if _enemy._is_open() and _hurtbox().receive(_player.melee_weapon.light_attack, Vector2.RIGHT) == Hurtbox.Result.HIT:
			hits += 1
	_check(hits > 2, "then every hit lands")


## Each of them can be beaten by somebody who knows how.
func _test_fights() -> void:
	for kind: String in ["pikeman", "archer", "shieldbearer", "assassin"]:
		var won := 0
		var report := ""
		for i in 3:
			await _meet(kind, Vector2(90, 0), false)
			var frames := await _fight_with_tactics()
			if _enemy.health.is_dead():
				won += 1
			report += " %ds/%d" % [frames / 60, _player.health.value]
		_check(won >= 2, "%s: won %d of 3 (time/health left:%s)" % [kind, won, report])


func _hurtbox() -> Hurtbox:
	return _enemy.get_node("Hurtbox")


func _distance() -> float:
	return _enemy.global_position.distance_to(_player.global_position)
