extends "res://tests/story_test_base.gd"
## Automatic check of the third part of chapter 1. It plays the real game with simulated keys: the treasure
## room, the crystal, the book, practising both powers, the wolves and the search party.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/crystal_test.gd

const CLEARING := Vector2(40, 24.5)

var _spectral: SpectralPower


func _run() -> void:
	await _new_game(5)
	_spectral = _player.spectral
	_check(_level() == "Hall", "part 3 starts in the treasure room")
	await _read_all()
	await _test_room()
	await _test_way_out()
	await _test_practice()
	await _test_rules()
	await _test_wolves()
	await _test_party()


func _test_room() -> void:
	_check(not _spectral.is_unlocked and not (current_scene.get_node("Hud/SpectralBar") as Control).visible, "he has no power yet")
	await _tap(KEY_E)
	await _wait(5)
	_check(_player.state == Player.State.FREE, "the key for it does nothing")
	for title: String in ["Bell", "Shield", "Toys"]:
		await _use(title, Vector2(0, 14))
	_check(_log.step_index == 1, "he has looked at three things")
	_check(await _walk([Vector2(20, 15), Vector2(20, 12)]), "he can walk up to the crystal")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "the crystal whispers")
	for i in 900:
		if _log.step_index == 2:
			break
		if _box.visible:
			await _read_all()
		await physics_frame
	_check(_log.step_index == 2 and _spectral.is_unlocked and not _node("CrystalPicture").visible, "the crystal is gone, and he has its power")
	_check((current_scene.get_node("Hud/SpectralBar") as Control).visible and not paused, "the green bar appears")
	_check((_player.get_node("Sprite/Eyes") as CanvasItem).visible or _player.facing == Vector2.UP, "his eyes glow")
	await _use("Book", Vector2(0, 8))
	_check(_log.step_index == 3 and _node("Rowan").visible, "he knows what it was, and Rowan comes in")


func _test_way_out() -> void:
	await _use("Rowan", Vector2(-16, 8))
	await _pass_time(4)
	_check(_log.step_index == 4 and _time_word() == "Morning", "they wait until morning")
	_player.global_position = Vector2(320, 322)
	await _wait(5)
	await _tap(KEY_F)
	await _wait(10)
	_check(_level() == "Wilds" and _log.step_index == 5, "the door leads into the wild")
	await _walk([CLEARING - Vector2(2, 0)])
	_check(_box.visible, "he finds a place for his camp")
	await _read_all()
	_check(_log.step_index == 6, "the practice begins")


func _test_practice() -> void:
	var straw := _node("StrawMan2") as Enemy
	_player.global_position = straw.global_position + Vector2(22, 0)
	var hits := await _fill(straw)
	_check(_spectral.is_full() and hits > 6, "%d hits fill the bar" % hits)
	_check(straw.health.value == straw.health.maximum, "the straw man never falls")
	await _wait(5)
	_check(_log.step_index == 7, "now he can release it")
	await _tap(KEY_E)
	await _wait(10)
	_check(_player._is_releasing() and _player.hurtbox.invincible, "the sword's power begins, and nothing can hurt him")
	_check(_spectral.value == 0.0, "the bar is empty again")
	await _wait(110)
	_check(_log.step_index == 8, "then the bow")
	await _tap(KEY_Q)
	await _fill(straw)
	await _tap(KEY_E)
	await _wait(130)
	_check(_log.step_index == 9, "the bow has its own power")
	await _tap(KEY_Q)


## What the two powers and the bar do, measured on soldiers.
func _test_rules() -> void:
	var around: Array[Enemy] = []
	for offset: Vector2 in [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -44)]:
		around.append(_soldier("shieldbearer", _player.global_position + offset))
	await _wait(3)
	_spectral.gain(1000.0)
	var outside := _soldier("shieldbearer", _player.global_position + Vector2(90, 0))
	await _wait(2)
	await _tap(KEY_E)
	await _wait(18)
	_check(around.any(_is_hurt) and not around.all(_is_hurt), "the blade goes round, and reaches one after the other")
	await _wait(50)
	_check(around.all(func(enemy: Enemy) -> bool: return enemy.health.value == enemy.health.maximum - 60.0), "the spinning sword hits everybody around him once, through their shields")
	_check(not _is_hurt(outside), "but nobody further away")
	for enemy: Enemy in around + [outside]:
		enemy.free()
	await _test_volley()
	await _test_piercing()
	await _tap(KEY_Q)
	_player.ranged_weapon = load("res://resources/weapons/bow.tres")
	var hit := AttackData.new()
	_player.hurtbox.receive(hit, Vector2.RIGHT)
	_check(_spectral.value == _spectral.being_hit, "being hit fills the bar a little")
	_player.health.restore()
	_player.state = Player.State.DODGE
	_player.hurtbox.invincible = true
	_player._dodge_counted = false
	_player.hurtbox.receive(hit, Vector2.RIGHT)
	_player.hurtbox.receive(hit, Vector2.RIGHT)
	_check(_spectral.value == _spectral.being_hit + _spectral.dodge, "dodging an attack fills it once")
	_player._end_dodge()


## The bow's arrows find everybody, wherever he looks.
func _test_volley() -> void:
	_player.global_position = Vector2(500, 392)
	await _wait(60) # The camera follows him.
	var enemies: Array[Enemy] = []
	for offset: Vector2 in [Vector2(120, 0), Vector2(-110, -6), Vector2(60, 90), Vector2(150, -90)]:
		enemies.append(_soldier("assassin", _player.global_position + offset))
	await _wait(3)
	await _tap(KEY_Q)
	_spectral.gain(1000.0)
	_aim(_player.global_position + Vector2(0, -100))
	await _tap(KEY_E)
	await _wait(200)
	_check(enemies.all(func(enemy: Enemy) -> bool: return enemy.health.value <= enemy.health.maximum - 36.0), "the bow's arrows find all four enemies, two for each, and leave the straw men alone")
	_check(not _arrows_left(), "no arrow is left in the air")
	for enemy in enemies:
		enemy.free()
	_spectral.gain(1000.0)
	await _tap(KEY_E)
	await _wait(150)
	_check(_player.state == Player.State.FREE and not _arrows_left(), "afterwards he is ready again")


## The crossbow can't be chosen yet, but its power is ready.
func _test_piercing() -> void:
	await _tap(KEY_Q)
	_player.ranged_weapon = load("res://resources/weapons/crossbow.tres")
	await _tap(KEY_Q)
	var row: Array[Enemy] = []
	for x: float in [60.0, 110.0, 160.0]:
		row.append(_soldier("shieldbearer", _player.global_position + Vector2(x, 0)))
	await _wait(3)
	_spectral.gain(1000.0)
	_aim(_player.global_position + Vector2(100, -9))
	await _tap(KEY_E)
	await _wait(80)
	_check(row.all(func(enemy: Enemy) -> bool: return enemy.health.value <= enemy.health.maximum - 110.0), "the crossbow's arrow flies through three shieldbearers")
	for enemy in row:
		enemy.free()


func _is_hurt(enemy: Enemy) -> bool:
	return enemy.health.value < enemy.health.maximum


func _arrows_left() -> bool:
	return current_scene.get_node("Level").get_children().any(func(thing: Node) -> bool: return thing is Arrow) \
			or current_scene.get_children().any(func(thing: Node) -> bool: return thing is Arrow)


func _test_wolves() -> void:
	await _use("CampFire", Vector2(0, 14))
	await _pass_time(10)
	_check(_log.step_index == 10 and _time_word() == "Night" and _monsters().size() == 5, "at night five wolves come")
	await _win_all("the wolves")
	_check(_log.step_index == 11, "the wolves are beaten")


func _test_party() -> void:
	await _use("CampFire", Vector2(0, 14))
	await _pass_time(12)
	_check(_log.step_index == 12 and _time_word() == "Morning" and _monsters().size() == 5, "in the morning five soldiers come")
	await _win_all("the search party")
	for i in 60:
		if paused:
			break
		await _read_all()
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused, "chapter 1 ends")
	await _tap(KEY_R)
	await _wait(5)
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "R leads back to the start menu")


## Fights everybody, and uses the power whenever the bar is full and somebody is close.
func _win_all(title: String) -> void:
	var step := _log.step_index
	var fell := 0
	var releases := 0
	for i in 40:
		if _monsters().is_empty() or _log.step_index != step:
			break
		_enemy = _next_soldier()
		await _approach()
		if _spectral.is_full() and _player.state == Player.State.FREE and _distance(_enemy) < 60.0:
			releases += 1
			await _tap(KEY_E)
			await _wait(45)
		if is_instance_valid(_enemy) and not _enemy.health.is_dead() and not _player.health.is_dead():
			await _fight_with_tactics()
		if _player.health.is_dead():
			fell += 1
			print("      lost, %d enemies left" % _monsters().size())
			if fell > 5:
				break
			await _wait(20)
			await _tap(KEY_R)
			await _wait(5)
	_check(_monsters().is_empty(), "%s: beaten with %d power(s), after %d defeat(s)" % [title, releases, fell])
	await _wait(90)
	await _read_all()


func _fill(straw: Enemy) -> int:
	var hits := [0]
	var count := func(_attack: AttackData) -> void: hits[0] += 1
	_player.attacker.hit_landed.connect(count)
	for i in 60:
		if _spectral.is_full():
			break
		if _player.stamina.value > 30.0:
			_click(MOUSE_BUTTON_LEFT, straw.global_position + Vector2(0, -9))
		await _wait(45)
	_player.attacker.hit_landed.disconnect(count)
	await _wait(30)
	return hits[0]


func _soldier(kind: String, place: Vector2) -> Enemy:
	var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % kind).instantiate()
	current_scene.get_node("Level").add_child(enemy)
	enemy.global_position = place
	return enemy


func _aim(place: Vector2) -> void:
	var on_screen := root.get_screen_transform() * (root.canvas_transform * place)
	var motion := InputEventMouseMotion.new()
	motion.position = on_screen
	motion.global_position = on_screen
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


## Goes to something, uses it and reads what is said.
func _use(title: String, from: Vector2) -> void:
	_player.global_position = _node(title).global_position + from
	await _wait(6)
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "%s says something" % title)
	await _read_all()


func _pass_time(step: int) -> void:
	for i in 600:
		if _log.step_index >= step:
			break
		if _box.visible:
			await _read_all()
		await physics_frame
	await _wait(5)


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
