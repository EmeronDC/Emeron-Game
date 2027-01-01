extends "res://tests/story_test_base.gd"
## Automatic check of the second part of chapter 1. It plays the real game with simulated keys: the climb,
## the fights next to Rowan, Wenna and Garrick, the cages, Captain Varrek and the door of the hall.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/outpost_test.gd

const TO_RIDGE: Array[Vector2] = [Vector2(19, 25)]
const TO_GATE: Array[Vector2] = [Vector2(33, 25)]
const TO_CAMP: Array[Vector2] = [Vector2(40, 25.2)]
const COURT := Vector2(73.5, 25.2)

var _fell: int = 0


func _run() -> void:
	await _new_game(4)
	_check(_level() == "Outpost" and _look() == "night", "part 2 starts at night, on the way to the outpost")
	await _read_all()
	await _test_allies()
	await _test_gate()
	await _test_camp()
	await _test_cages()
	await _test_varrek()
	await _test_hall()


func _test_allies() -> void:
	_check(get_nodes_in_group(Ally.GROUP).size() == 3, "three friends came along")
	_check(get_nodes_in_group(Glossary.MONSTERS).size() == 7, "they don't count as enemies")
	await _walk(TO_RIDGE)
	_check(_box.visible and _log.step_index == 0, "they stop above the camp and talk")
	await _read_all()
	var near := 0
	for ally in _allies():
		near += int(_distance(ally) < 75.0)
	_check(near == 3, "all three keep up with him")
	# The hunter's sword can't hurt a friend.
	var rowan := _allies()[0]
	var hurtbox: Hurtbox = rowan.get_node("Hurtbox")
	_check(hurtbox.collision_layer & _player.attacker.target_layers == 0, "his sword goes past his friends")
	# A friend goes down and gets up again.
	rowan.health.take_damage(1000.0)
	await _wait(30)
	_check(rowan.state == Enemy.State.DEAD and rowan.health.is_dead(), "a beaten friend goes down")
	await _wait(int(Ally.DOWN_TIME * 60.0))
	_check(rowan.state != Enemy.State.DEAD and rowan.health.value > 50.0, "and gets up again")


func _test_gate() -> void:
	await _walk(TO_GATE)
	await _win(TO_GATE[0], "the first guard")
	await _win(TO_GATE[0], "the second guard")
	_check(_log.step_index == 2, "the gate is free")


func _test_camp() -> void:
	_player.global_position = TO_GATE[0] * TILE
	await _walk(TO_CAMP)
	_check(_box.visible and _player.global_position.x > 610.0, "behind the gate, the camp wakes up")
	await _read_all()
	_check(_log.step_index == 3 and _awake() == 4, "four soldiers come")
	var helped := false
	for number in 4:
		await _win(TO_CAMP[0], "soldier %d" % (number + 1))
	for ally in _allies():
		helped = helped or ally.health.value < ally.health.maximum
	_check(helped, "the soldiers also fight against his friends")
	_check(_log.step_index == 4 and _player.health.value == _player.health.maximum, "two more come from the inner gate")
	_player.global_position.x = minf(_player.global_position.x, 1060.0)
	await _win(Vector2.ZERO, "the soldier at the inner gate")
	await _win(Vector2.ZERO, "the assassin")
	_check(_log.step_index == 5, "the camp is taken")


func _test_cages() -> void:
	_player.global_position = Vector2(1060, 410)
	_press(KEY_D, true)
	await _wait(60)
	_press(KEY_D, false)
	_check(_player.global_position.x < 1100.0, "the inner gate is still closed")
	_player.global_position = Vector2(700, 320)
	for number in 3:
		var x := (760.0 + number * 66.0) / TILE
		_check(await _walk([Vector2(x, 19.8), Vector2(x, 17.4)]), "cage %d can be reached" % (number + 1))
		await _tap(KEY_F)
		await _wait(3)
		_check(_box.visible, "the prisoner talks")
		await _read_all()
		await _walk([Vector2(x + 2.0, 18.2)] as Array[Vector2])
	_check(_log.step_index == 6 and _node("Finn").visible and not _node("FinnBars").visible, "all three are out")
	_player.global_position = Vector2(760, 306)
	await _wait(5)
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "Finn tells about the crystal")
	await _read_all()
	await _wait(5)
	_check(_log.step_index == 7 and _node("Rowan").visible and not _node("RowanAlly").visible, "the friends stay with the prisoners")


func _test_varrek() -> void:
	_player.global_position = Vector2(1040, 404)
	await _walk([COURT])
	_check(_box.visible and _player.global_position.x > 1130.0, "the inner gate is open, and Varrek speaks")
	await _read_all()
	_check(_log.step_index == 8 and _awake() == 1, "the fight begins")
	await _check_his_guard()
	await _win(COURT, "Captain Varrek")
	_check(_log.step_index == 9 and _monsters().is_empty(), "Varrek is beaten")
	# Somebody who died wakes up at the inner gate, not at the start of the map.
	_check(_fell == 0 or _player.global_position.x > 1100.0, "after a defeat he starts again at the inner gate")


## Between his own attacks, light attacks do nothing.
func _check_his_guard() -> void:
	var varrek := _quest_soldier() as Captain
	var box: Hurtbox = varrek.get_node("Hurtbox")
	var light := AttackData.new()
	var heavy := AttackData.new()
	heavy.breaks_shields = true
	varrek.state = Enemy.State.CHASE
	_check(box.judge.call(light, Vector2.RIGHT) == Hurtbox.Result.BLOCKED, "his sword stops a light attack")
	_check(box.judge.call(heavy, Vector2.RIGHT) == Hurtbox.Result.HIT, "but not a heavy one")
	varrek._tired_left = 1.0
	_check(box.judge.call(light, Vector2.RIGHT) == Hurtbox.Result.HIT, "out of breath, he is open")
	varrek._tired_left = 0.0


func _test_hall() -> void:
	_player.global_position = Vector2(1298, 400)
	_check(await _walk([Vector2(1298, 352) / TILE]), "the door can be reached")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "the door opens")
	await _read_all()
	await _wait(5)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused, "this part ends")
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


## Fights the nearest soldier, and tries again when he loses.
func _win(from: Vector2, title: String) -> void:
	for attempt in 4:
		_enemy = _quest_soldier()
		if _enemy == null:
			break # His friends were faster.
		await _approach()
		_halfway_reader()
		await _fight_with_tactics()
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


## Varrek speaks in the middle of the fight. Somebody has to click that away.
func _halfway_reader() -> void:
	var enemy := _enemy
	while is_instance_valid(enemy) and not enemy.health.is_dead() and not _player.health.is_dead():
		await physics_frame
		if _box.visible:
			await _read_all()


func _quest_soldier() -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		if monster.target and (best == null or _distance(monster) < _distance(best)):
			best = monster
	return best


func _awake() -> int:
	return _monsters().filter(func(monster: Enemy) -> bool: return monster.target != null).size()


func _allies() -> Array[Ally]:
	var found: Array[Ally] = []
	for ally: Ally in get_nodes_in_group(Ally.GROUP):
		found.append(ally)
	return found


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
