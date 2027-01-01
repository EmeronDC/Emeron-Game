extends SceneTree
## Shared helpers for the fight checks: key presses, clicks and starting a new fight.

const PLAYER_SPOT := Vector2(480, 328)

var _failures: int = 0
var _player: Player
var _enemy: Enemy


func _initialize() -> void:
	_run_and_quit()


func _run_and_quit() -> void:
	await _new_fight()
	await _run()
	current_scene.queue_free()
	await _wait(2)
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
