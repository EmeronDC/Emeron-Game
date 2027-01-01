extends "res://tests/fight_test_base.gd"
## Automatic check of the mouse buttons: click or hold left to attack, click or hold right to defend.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/mouse_test.gd


func _run() -> void:
	var light := _player.weapon.light_attack
	var heavy := _player.weapon.heavy_attack

	_button(MOUSE_BUTTON_LEFT, true)
	await _wait(4)
	_check(_player.state == Player.State.FREE, "pressing left waits to see if it is a click or a hold")
	_button(MOUSE_BUTTON_LEFT, false)
	await _wait(2)
	_check(_attack() == light, "a left click is a light attack")
	await _until_free()

	_button(MOUSE_BUTTON_LEFT, true)
	await _wait(16)
	_check(_attack() == heavy, "holding left is a heavy attack")
	await _until_free()
	await _wait(30)
	_check(_player.state == Player.State.FREE, "one hold is only one heavy attack")
	_button(MOUSE_BUTTON_LEFT, false)
	await _wait(5)
	_check(_player.state == Player.State.FREE, "letting go after a heavy attack does not add a light one")

	_player.stamina.restore()
	_player._input._remember(&"attack_heavy", false)
	await _wait(3)
	_button(MOUSE_BUTTON_LEFT, true)
	await _until_free()
	await _wait(3)
	_check(_attack() == heavy, "holding left during an attack gives a heavy one right after it")
	_button(MOUSE_BUTTON_LEFT, false)
	await _until_free()

	_player.stamina.restore()
	_button(MOUSE_BUTTON_RIGHT, true)
	await _wait(3)
	_check(_player.guard.is_parrying(), "right click parries")
	_button(MOUSE_BUTTON_RIGHT, false)
	await _wait(20)
	_check(_player.state == Player.State.FREE, "the guard drops after a short right click")
	await _wait(30)
	_button(MOUSE_BUTTON_RIGHT, true)
	await _wait(40)
	_check(_player.guard.raised and not _player.guard.is_parrying(), "holding right blocks")
	_button(MOUSE_BUTTON_RIGHT, false)
	await _wait(3)
	_check(_player.state == Player.State.FREE, "letting go of right lowers the guard")

	_press(KEY_E, true)
	await _wait(5)
	_check(_player.state == Player.State.FREE and not _player.guard.raised, "E no longer raises the guard")
	_press(KEY_E, false)


func _attack() -> AttackData:
	return _player.attacker.attack if _player.state == Player.State.ATTACK else null


func _until_free() -> void:
	for i in 120:
		if _player.state == Player.State.FREE:
			return
		await physics_frame


func _button(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = root.get_screen_transform() * (root.canvas_transform * (_player.global_position + Vector2(60, 40)))
	event.global_position = event.position
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
