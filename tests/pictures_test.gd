extends "res://tests/fight_test_base.gd"
## Automatic check that the hunter's pictures follow every attack, the guard and the roll.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/pictures_test.gd

var _sprite: HunterSprite


func _run() -> void:
	_enemy.global_position = PLAYER_SPOT + Vector2(0, -400) # Out of the way: a hit would freeze the picture.
	_sprite = _player.get_node("Sprite")
	for weapon: WeaponData in [_player.melee_weapon, _player.ranged_weapon]:
		for attack: AttackData in [weapon.light_attack, weapon.heavy_attack]:
			await _test_attack(weapon, attack)
	await _test_guard()
	await _test_roll()


func _test_attack(weapon: WeaponData, attack: AttackData) -> void:
	var drawings := attack.drawings
	var title := drawings.resource_path.get_file().get_basename()
	var moments := drawings.prepare + drawings.strike + drawings.recover
	_check(drawings.columns() == moments * drawings.walk_steps, "%s: the sheet has all %d moments" % [title, moments])
	_check(drawings.picture.get_height() == drawings.size * ActionDrawings.DIRECTIONS, "%s: the sheet has all directions" % title)

	var problems := 0
	var ticks := 0
	for turn in 8:
		_player.weapon = weapon
		_player.stamina.restore()
		_player.facing = Vector2.from_angle(turn * PI / 4.0)
		var seen: Dictionary[int, bool] = {}
		_press(KEY_K if attack == weapon.heavy_attack else KEY_J, true)
		await _wait(1)
		_press(KEY_K if attack == weapon.heavy_attack else KEY_J, false)
		ticks = 0
		while _player.state != Player.State.ATTACK and ticks < 10:
			ticks += 1
			await _wait(1)
		ticks = 0
		while _player.state == Player.State.ATTACK and ticks < 200:
			ticks += 1
			if _sprite.animation != StringName("%s_%d" % [title, turn * 2]):
				problems += 1
			seen[_sprite.frame / drawings.walk_steps] = true
			await _wait(1)
		if seen.size() != moments:
			problems += 1
		await _wait(1)
		if not String(_sprite.animation).begins_with("idle") or (_sprite.get_node("Shine") as Node2D).visible:
			problems += 1
	_check(problems == 0, "%s: every moment shows in all eight directions" % title)
	var expected := attack.windup + attack.active + attack.recovery
	_check(absf(ticks / 60.0 - expected) < 0.05, "%s: still takes %.2f seconds" % [title, expected])


func _test_guard() -> void:
	_player.weapon = _player.melee_weapon
	_player.facing = Vector2.LEFT
	_player.stamina.restore()
	await _wait(60)
	_press(KEY_E, true)
	await _wait(4)
	_check(_sprite.animation == &"guard_8" and _sprite.frame < 4, "the sword shines while a hit would be parried")
	await _wait(20)
	_check(_sprite.frame >= 4, "the sword stops shining when it only blocks")
	_press(KEY_E, false)
	await _wait(3)
	_check(_sprite.animation == &"idle_left", "the sword goes away after guarding")


func _test_roll() -> void:
	_player.stamina.restore()
	await _tap(KEY_SPACE)
	_check(_sprite.animation == &"roll_8", "the hunter rolls in the direction of the dodge")
	await _wait(30)
	_check(_sprite.animation == &"idle_left", "the hunter stands up after the roll")
