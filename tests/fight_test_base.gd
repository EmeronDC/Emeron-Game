extends SceneTree
## Shared helpers for the fight checks: key presses, clicks and starting a new fight.

const PLAYER_SPOT := Vector2(480, 328)

var _failures: int = 0
var _player: Player
var _enemy: Enemy


func _initialize() -> void:
	SaveGame.folder = "user://check_%d/" % OS.get_process_id()
	_run_and_quit()


func _run_and_quit() -> void:
	await _new_fight()
	await _run()
	current_scene.queue_free()
	await _wait(2)
	for file in DirAccess.get_files_at(SaveGame.folder):
		DirAccess.remove_absolute(SaveGame.folder + file)
	DirAccess.remove_absolute(SaveGame.folder)
	print("ALL CHECKS PASSED" if _failures == 0 else "%d CHECK(S) FAILED" % _failures)
	quit(mini(_failures, 1))


## Each check file fills this in.
func _run() -> void:
	pass


func _check(passed: bool, text: String) -> void:
	print(("PASS  " if passed else "FAIL  ") + text)
	if not passed:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _press(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key # The menus listen to this one.
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_press(key, true)
	await _wait(2)
	_press(key, false)


func _click(button: MouseButton, world_position: Vector2) -> void:
	var on_screen := root.get_screen_transform() * (root.canvas_transform * world_position)
	var motion := InputEventMouseMotion.new()
	motion.position = on_screen
	motion.global_position = on_screen # The engine reads the pointer from this one.
	Input.parse_input_event(motion)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = on_screen
		event.global_position = on_screen
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


## Loads the game again. A passive enemy never sees the hunter and stands still.
func _new_fight(enemy_offset: Vector2 = Vector2(22, 0), passive: bool = true) -> void:
	if current_scene:
		current_scene.queue_free()
		await process_frame
	var main: Node = load("res://scenes/main/practice_fight.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	_find_fighters()
	_player.global_position = PLAYER_SPOT
	_player.facing = Vector2.RIGHT
	_enemy.global_position = PLAYER_SPOT + enemy_offset
	if passive:
		_enemy.target = null
	await _wait(3)


func _find_fighters() -> void:
	_player = current_scene.get_node("Player")
	_enemy = current_scene.get_node("Enemy")


## Plays like a careful person: dodge the warning sideways, then strike back.
## Returns how many frames the fight took.
func _fight_carefully() -> int:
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
	return frames


func _mouse(place: Vector2, pressed: bool) -> void:
	var on_screen := root.get_screen_transform() * (root.canvas_transform * place)
	var motion := InputEventMouseMotion.new()
	motion.position = on_screen
	motion.global_position = on_screen
	Input.parse_input_event(motion)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = on_screen
	event.global_position = on_screen
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Plays like somebody who knows the enemy: a parry for the assassin, heavy attacks against a shield,
## patience with the captain, and a dodge past everything else.
func _fight_with_tactics() -> int:
	var frames := 0
	while not _enemy.health.is_dead() and not _player.health.is_dead() and frames < 5400:
		frames += 1
		await physics_frame
		if _player.state != Player.State.FREE:
			continue
		var to_enemy := _enemy.global_position - _player.global_position
		var attacker := _enemy.attacker
		var left := attacker.attack.windup * (1.0 - attacker.progress()) if attacker.phase == WeaponAttack.Phase.WINDUP else 10.0
		var shielded := _enemy is Shieldbearer and (_enemy as Shieldbearer).has_shield_up()
		var waits := _enemy is Captain and not _enemy._is_open() and _enemy.state == Enemy.State.CHASE
		if (_enemy is Assassin or _enemy is Captain) and attacker.phase == WeaponAttack.Phase.WINDUP and not _enemy._is_open():
			if left < 0.12:
				await _tap(KEY_L)
		elif left < 0.12:
			var side := KEY_W if absf(to_enemy.x) > absf(to_enemy.y) else KEY_D
			_press(side, true)
			await _tap(KEY_SPACE)
			_press(side, false)
		elif to_enemy.length() > 30.0:
			await _step_towards(to_enemy)
		elif shielded and _player.stamina.value > 45.0 and left > 0.55:
			_mouse(_enemy.global_position + Vector2(0, -9), true)
			await _wait(16)
			_mouse(_enemy.global_position + Vector2(0, -9), false)
		elif not shielded and not waits and _player.stamina.value > 35.0:
			_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(0, -9))
			await _wait(2)
	return frames


func _step_towards(way: Vector2) -> void:
	var keys: Array[Key] = []
	if absf(way.x) > 4.0:
		keys.append(KEY_D if way.x > 0.0 else KEY_A)
	if absf(way.y) > 4.0:
		keys.append(KEY_S if way.y > 0.0 else KEY_W)
	for key in keys:
		_press(key, true)
	await _wait(3)
	for key in keys:
		_press(key, false)
