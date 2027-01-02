extends "res://tests/castle_test.gd"
## Automatic check of the third part of chapter 4. It plays the real game with simulated keys: the battle in the yard of
## Karrow, the three who hold out, the gate, and King Malgrave with his six weapons.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/yard_test.gd

## Nothing stands between the two here.
const OPEN_PLACE := Vector2(480, 580)


func _run() -> void:
	await _new_game(14)
	await _test_battle()
	await _test_gate()
	await _test_king_comes()
	await _test_weapons()
	await _test_phases()
	await _test_win()


func _names() -> Array:
	return _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)


func _test_battle() -> void:
	_check(_level() == "Castle Yard" or _level() == "CastleYard", "part 3 of chapter 4 starts in the yard (%s)" % _level())
	_check(_node("Battle").visible and not _node("End").visible and not _node("Waiting").visible and not _node("Shut").visible and not _node("KingComes").visible, "the battle has begun, and the king isn't there yet")
	await _read_all()
	_check(_following() == 3, "three friends come with him")
	await _use("Fiddler", Vector2(0, 14))
	_player.global_position = Vector2(480, 240)
	_check(await _walk([Vector2(30, 20)]), "the way into the yard is free")
	_player.global_position = Vector2(480, 370)
	await _until_target(&"yard_fight")
	_player.health.maximum = 1500.0
	_player.health.restore()
	for number in 14:
		if _log.current_step().target != &"yard_fight":
			break
		await _win(Vector2(30, 38), "The king's army %d" % (number + 1))
	await _until_target(&"hold_out")
	_free_all()
	for way: Array in [["the cook", [Vector2(20, 24), Vector2(14, 17.5)]], ["the clerk", [Vector2(40, 24), Vector2(46, 17.5)]], ["the gate", [Vector2(24, 34), Vector2(28.5, 48)]]]:
		_player.global_position = Vector2(480, 390)
		var places: Array[Vector2] = []
		places.assign(way[1])
		_check(await _walk(places), "the way to %s is free" % way[0])
	for title: String in ["Cook", "Clerk", "Garrick"]:
		await _use(title, Vector2(0, 14))
		await _until_free()
		if title == "Clerk":
			await _use("Spoon", Vector2(0, 14))
			_check("A wooden spoon" in _names(), "the spoon from Reedwick is his again")
			await _reopen()
			_check(_log.done == 2, "after continuing, two of them are still done")
			_free_all()


func _test_gate() -> void:
	await _until_target(&"gate_fight")
	_player.health.maximum = 2500.0
	_player.health.restore()
	for number in 14:
		if _log.current_step().target != &"gate_fight":
			break
		await _win(Vector2(30, 46), "In the gate %d" % (number + 1))
	await _until_target(&"yard_back")
	_check(_node("Shut").visible, "the king's stone head closes the gate")
	_free_all()
	_player.global_position = Vector2(480, 700)
	_check(await _walk([Vector2(30, 41)]), "the way back to the fountain is free")
	_player.global_position = Vector2(480, 620)
	await _until_target(&"isolde_yard")
	_check("The coat of all names" in _names() and _node("Waiting").visible and _following() == 0, "he has the coat of all names")


func _test_king_comes() -> void:
	await _use("Waiting/Isolde", Vector2(0, 14))
	await _until_target(&"king_talk")
	_check(_node("KingComes").visible, "the king comes down the steps")
	await _reopen()
	_check(_node("KingComes").visible and _monster_named("King Malgrave") == null, "after continuing, he still waits")
	await _use("KingComes", Vector2(0, 14))
	await _until_target(&"malgrave")
	await _wait(5)
	_check(not _node("KingComes").visible and (current_scene.get_node("Hud/Boss") as Control).visible, "the last fight begins")


## Waits until he begins to use this weapon.
func _until_weapon(king: King, wanted: King.Weapon, distance: float) -> bool:
	king._bag.assign([wanted])
	for i in 1500:
		if king.weapon == King.Weapon.NONE:
			king._bag.assign([wanted])
		if king.weapon == wanted and king.attacker.phase == WeaponAttack.Phase.WINDUP:
			return true
		_player.health.restore()
		if king.state != Enemy.State.ATTACK and not king.is_hidden():
			king.global_position = OPEN_PLACE
			_player.global_position = OPEN_PLACE + Vector2(0, distance)
		await physics_frame
	return false


func _until_rest(king: King) -> void:
	for i in 900:
		if king.weapon == King.Weapon.NONE:
			return
		await physics_frame


func _test_weapons() -> void:
	var king := _monster_named("King Malgrave") as King
	_player.health.maximum = 9000.0
	_player.health.restore()
	# A random order, but every weapon comes once.
	var orders: Array = []
	king._bag.clear()
	for i in 4:
		var order: Array = []
		for k in 6:
			king._last_weapon = king._next_weapon()
			order.append(king._last_weapon)
		orders.append(order)
		var sorted := order.duplicate()
		sorted.sort()
		_check(sorted == [1, 2, 3, 4, 5, 6], "all six weapons come once: %s" % str(order))
	_check(orders[0] != orders[1] or orders[1] != orders[2], "each time in another order")
	king._last_weapon = King.Weapon.NONE

	_check(await _until_weapon(king, King.Weapon.SWORD, 50.0) and king.attacker.attack.spins() and king.attacker.attack.must_be_dodged, "the sword: he spins like the hunter")
	await _until_rest(king)
	_check(king._is_open(), "after it he has to rest")
	_check(await _until_weapon(king, King.Weapon.BOW, 150.0) and king.attacker.attack.volley == 5, "the bow: arrows that find the hunter")
	var before := _player.health.value
	await _wait(150)
	_check(_player.health.value < before, "they do find him")
	_check(await _until_weapon(king, King.Weapon.AXE, 60.0) and king.attacker.attack.arc_degrees >= 60.0 and king.attacker.attack.flinch_time >= 0.5, "the battleaxe: a wide cone that staggers")
	_player.global_position = king.global_position + king.attacker.direction * 70.0
	_player.guard.raise()
	before = _player.health.value
	await _until_rest(king)
	_check(before - _player.health.value >= 40.0, "a guard doesn't help against the cone")
	_check(await _until_weapon(king, King.Weapon.SPEAR, 90.0), "the spear: he thrusts")
	var thrusts := 0
	var was := WeaponAttack.Phase.NONE
	while king.weapon == King.Weapon.SPEAR:
		if king.attacker.phase == WeaponAttack.Phase.ACTIVE and was != WeaponAttack.Phase.ACTIVE:
			thrusts += 1
		was = king.attacker.phase
		_player.health.restore()
		await physics_frame
	_check(thrusts == 4, "several times in a row (%d)" % thrusts)
	_check(await _until_weapon(king, King.Weapon.DAGGERS, 120.0) and king.global_position.distance_to(_player.global_position) < 60.0, "the daggers: he comes out of nowhere, right next to the hunter")
	await _until_rest(king)
	_check(await _until_weapon(king, King.Weapon.CROSSBOW, 160.0) and king.attacker.attack.pierces and king.attacker.attack.must_be_dodged, "the crossbow: a bolt that goes through every guard")
	# The fountain stands between them.
	king.global_position = Vector2(480, 440)
	_player.global_position = Vector2(480, 600)
	before = _player.health.value
	await _until_rest(king)
	_check(_player.health.value == before, "stone stops the bolt")
	# Whoever hides behind the fountain gets another weapon instead.
	king._bag.assign([King.Weapon.CROSSBOW])
	king._pause_left = 0.0
	king._tired_left = 0.0
	king.weapon = King.Weapon.NONE
	var used := King.Weapon.NONE
	for i in 400:
		king.global_position = Vector2(480, 440) if king.state != Enemy.State.ATTACK and not king.is_hidden() else king.global_position
		_player.global_position = Vector2(480, 600)
		if king.attacker.phase == WeaponAttack.Phase.WINDUP:
			used = king.weapon
			break
		await physics_frame
	_check(used in [King.Weapon.BOW, King.Weapon.DAGGERS], "behind the fountain, he takes the bow or the daggers instead (%d)" % used)
	_player.health.restore()
	await _until_rest(king)
	# Asked for by the person who plays: everything a fifth faster, from the beginning.
	_check(await _until_weapon(king, King.Weapon.AXE, 60.0), "the battleaxe once more")
	var frames := 0
	while king.attacker.phase == WeaponAttack.Phase.WINDUP:
		frames += 1
		await physics_frame
	_check(absf(frames / 60.0 - king.cone.windup / 1.2) < 0.04, "his attacks are a fifth faster than they are written down (%d frames)" % frames)


func _test_phases() -> void:
	var king := _monster_named("King Malgrave") as King
	var calm := king.pace()
	king.health.take_damage(king.health.value - king.health.maximum * 0.6)
	await _wait(3)
	await _until_talk()
	await _read_all()
	_check(king.phase == 2 and king.pace() > calm, "in his second phase he is faster")
	king.health.take_damage(king.health.value - king.health.maximum * 0.3)
	await _wait(3)
	await _until_talk()
	await _read_all()
	var echo: Echo = null
	king.global_position = OPEN_PLACE
	for i in 1200:
		_player.health.restore()
		if king.state != Enemy.State.ATTACK and not king.is_hidden():
			_player.global_position = king.global_position + king.global_position.direction_to(Vector2(480, 700)) * 60.0
		for node in king.get_parent().get_children():
			if node is Echo:
				echo = node
		if echo:
			break
		await physics_frame
	_check(king.phase == 3 and echo != null, "in the last phase his fear fights beside him")
	if echo:
		echo.health.take_damage(1.0)
		await _wait(2)
		_check(echo.state == Enemy.State.DEAD, "one blow is enough for it")
	_player.health.take_damage(99999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	king = _monster_named("King Malgrave")
	_check(king.health.value == king.health.maximum and king.phase == 1, "after dying, the king is fresh again")
	_check(_player.global_position.distance_to(king.global_position) > 100.0, "and he wakes up at a distance")
	_check(king.get_parent().get_children().filter(func(node: Node) -> bool: return node is Echo).is_empty(), "no echo is left")


func _test_win() -> void:
	_player.health.maximum = 9000.0
	_player.health.restore()
	_enemy = _monster_named("King Malgrave")
	for i in 12:
		await _fight_with_tactics()
		if _enemy.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(_enemy.health.is_dead() and not _player.health.is_dead(), "King Malgrave is beaten with the sword alone (%d health left of 9000)" % _player.health.value)
	await _until_talk()
	await _until_target(&"isolde_end")
	await _until_free()
	_check(_node("End").visible and not _node("Battle").visible and _node("IsoldeComes").visible, "the battle is over")
	await _reopen()
	_check(_node("End").visible and _monster_named("King Malgrave") == null, "after continuing, he doesn't stand there again")
	await _use("IsoldeComes", Vector2(0, 14))
	await _until_target(&"splinter")
	await _use("Water", Vector2(0, 14))
	await _wait(10)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible, "part 3 of chapter 4 ends")
	print("      fell %d times" % _fell)
