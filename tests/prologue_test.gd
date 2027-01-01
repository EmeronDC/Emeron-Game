extends "res://tests/fight_test_base.gd"
## Automatic check of the first part of the prologue. It plays the real game from start to
## finish with simulated keys: dress, choose weapons, meet the chief, hunt, lose once, win.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/prologue_test.gd

const TILE := 16.0
## Places to walk past, in tiles.
const TO_CHIEF: Array[Vector2] = [Vector2(13, 23.5), Vector2(17.5, 23.5), Vector2(18.2, 24.2)]
const TO_FOREST: Array[Vector2] = [Vector2(20, 23), Vector2(33, 23), Vector2(50, 24), Vector2(60, 25)]
const DEER_TRAIL: Array[Vector2] = [Vector2(61, 29), Vector2(62, 33), Vector2(67, 33), Vector2(73, 33),
		Vector2(79, 33), Vector2(79.5, 27), Vector2(80, 22)]
const TO_DEN: Array[Vector2] = [Vector2(64, 20), Vector2(68, 15), Vector2(73, 13)]

var _log: QuestLog
var _box: DialogueBox
var _gear: GearScreen


func _run() -> void:
	await _new_game()
	await _test_opening()
	await _test_every_target_exists()
	await _test_chest_and_clothes()
	await _test_weapons()
	await _test_chief()
	await _test_edge()
	await _test_deer()
	await _test_dying_keeps_progress()
	await _test_grey_wolves()
	await _test_great_wolf()
	await _test_play_again()
	await _test_day_and_night()


func _new_game() -> void:
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	_find_parts()
	await _wait(3)


func _find_parts() -> void:
	_player = current_scene.get_node("Player")
	_log = current_scene.get_node("QuestLog")
	_box = current_scene.get_node("DialogueBox")
	_gear = current_scene.get_node("GearScreen")


func _test_opening() -> void:
	_check(_box.visible and paused, "the game opens with the story and holds still")
	var before := _player.global_position
	_press(KEY_D, true)
	await _wait(20)
	_press(KEY_D, false)
	_check(_player.global_position == before, "the hunter can't walk during a talk")
	await _read_all()
	_check(not paused and _log.step_index == 0, "the quest begins after the opening")
	_check(_objective().contains("chest"), "the task is on the screen: %s" % _objective())
	_check(_player.state == Player.State.FREE and _player.attacker.phase == WeaponAttack.Phase.NONE,
			"closing a talk does not swing the sword")


func _test_chest_and_clothes() -> void:
	_player.global_position = Vector2(240, 214)
	await _wait(3)
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible and _level() == "Home", "the door stays closed before he is ready")
	await _read_all()
	_click(MOUSE_BUTTON_LEFT, Vector2(200, 200))
	await _wait(5)
	_check(_player.state == Player.State.FREE and _player.attacker.phase == WeaponAttack.Phase.NONE,
			"without a weapon he can't attack")
	_check(await _walk([Vector2(12, 12.3), Vector2(8.5, 12.3)]), "the chest can be reached")
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()
	var belongings := _player.belongings
	_check(belongings.items.size() == 4 and _log.step_index == 1, "the chest holds four pieces of clothing")
	_check(_player.health.maximum == 100.0, "clothes in the bag do nothing")

	await _tap(KEY_I)
	await _wait(3)
	_check(_gear.visible and paused, "I opens the gear screen and the game holds still")
	for i in 4:
		await _click_button(_gear.get_node("Panel/Gear/Scroll/Bag").get_child(0))
	_check(belongings.worn.size() == 4 and _player.health.maximum == 120.0 and _player.stamina.maximum == 110.0,
			"clicking puts all four on: %d health, %d stamina" % [_player.health.maximum, _player.stamina.maximum])
	_check(_log.step_index == 2, "being dressed finishes the step")
	await _click_button(_gear.get_node("Panel/Gear/Worn").get_child(2))
	_check(_player.health.maximum == 115.0, "clicking the hood takes it off again")
	await _click_button(_gear.get_node("Panel/Gear/Scroll/Bag").get_child(0))
	_check(_player.health.maximum == 120.0 and _player.health.value == 120.0 and _log.step_index == 2,
			"and it can be put back on")
	await _tap(KEY_G)
	await _wait(3)
	_check((_gear.get_node("Panel/Glossary") as Control).visible and _gear.visible, "G turns to the glossary")
	_check(_kind_names() == ["???", "???", "???"], "nothing has been seen yet")
	await _tap(KEY_G)
	await _wait(3)
	_check(not _gear.visible and not paused, "G closes it")


func _test_weapons() -> void:
	_check(await _walk([Vector2(12, 12), Vector2(15.2, 7.5)]), "the weapons can be reached")
	await _tap(KEY_F)
	await _wait(3)
	var choice: WeaponChoice = current_scene.get_node("WeaponChoice")
	var take: Button = choice.get_node("Panel/Take")
	_check(choice.visible and take.disabled, "the weapon choice opens")
	await _click_button(choice.get_node("Panel/Melee").get_child(1))
	_check(choice.melee == null, "a weapon that is not built yet can't be chosen")
	await _click_button(choice.get_node("Panel/Melee").get_child(0))
	_check(take.disabled, "one weapon is not enough")
	await _click_button(choice.get_node("Panel/Ranged").get_child(0))
	await _click_button(take)
	_check(not choice.visible and _player.armed and _player.weapon.display_name == "Sword"
			and _player.ranged_weapon.display_name == "Bow", "he takes the sword and the bow")
	_check(_player.attacker.phase == WeaponAttack.Phase.NONE, "choosing does not swing the sword")
	_check(await _walk([Vector2(15, 8), Vector2(15, 13.3)]), "the door can be reached")
	await _tap(KEY_F)
	await _wait(5)
	_check(_level() == "Village" and _log.step_index == 4, "the door leads to the village")


func _test_chief() -> void:
	await _tap(KEY_F)
	await _wait(5)
	_check(_level() == "Home", "he can go back inside")
	_player.global_position = Vector2(240, 214)
	await _wait(5)
	await _tap(KEY_F)
	await _wait(5)
	_check(_level() == "Village" and _log.step_index == 4 and _monster() == null, "and out again")
	_check(await _walk(TO_CHIEF), "the chief can be reached")
	await _tap(KEY_F)
	await _wait(3)
	_check(_box.visible, "the chief talks")
	await _read_all()
	_check(_log.step_index == 5 and _monsters().size() == 4, "he sends Eiran to hunt deer")
	for person: String in ["Villager", "Smith", "Farmer", "Elder"]:
		_player.global_position = (current_scene.get_node("Level/Objects/" + person) as Node2D).global_position + Vector2(0, 14)
		await _wait(3)
		await _tap(KEY_F)
		await _wait(3)
		_check(_box.visible, "%s has something to say" % person)
		await _read_all()
	_player.global_position = TO_CHIEF[-1] * TILE
	await _wait(3)


## The hunter once slipped between the trees at the edge and left the map.
func _test_edge() -> void:
	var outside := 0
	for side: Array in [[KEY_A, Vector2(3, 20)], [KEY_D, Vector2(85, 12)], [KEY_W, Vector2(30, 4)], [KEY_S, Vector2(45, 41)]]:
		for step in 8:
			var across := Vector2(0, step / 8.0) if side[0] in [KEY_A, KEY_D] else Vector2(step / 8.0, 0)
			_player.global_position = ((side[1] as Vector2) + across) * TILE
			_press(side[0], true)
			await _wait(60)
			_press(side[0], false)
			if not Rect2(1, 1, 88, 43).has_point(_player.global_position / TILE):
				outside += 1
	_check(outside == 0, "nobody can leave the map between the trees (%d of 32 tries got out)" % outside)
	_player.global_position = TO_CHIEF[-1] * TILE
	await _wait(3)


func _test_deer() -> void:
	_check(await _walk(TO_FOREST), "the road to the forest is open")
	await _tap(KEY_Q)
	await _wait(5)
	var start := Engine.get_physics_frames()
	var fled := false
	for lap in 4:
		var trail := DEER_TRAIL.duplicate()
		if lap % 2 == 1:
			trail.reverse()
		for place in trail:
			if _log.step_index != 5:
				break
			if not await _walk([place]):
				break
			for shot in 3:
				var deer := _nearest(170.0)
				if deer == null or _log.step_index != 5:
					break
				fled = fled or deer.state == Enemy.State.CHASE
				await _strong_shot(deer)
			if _box.visible:
				await _read_all()
	await _wait(90)
	await _read_all()
	_check(fled, "deer run away from the hunter")
	_check(_log.step_index == 6, "three deer are hunted with the bow (%d seconds)" % ((Engine.get_physics_frames() - start) / 60.0))
	_check(_player.health.value == _player.health.maximum, "deer never hurt him")
	if _log.step_index == 5: # Go on, so that the later checks still say something.
		while _log.step_index == 5:
			_log.report(&"deer")


func _test_dying_keeps_progress() -> void:
	_player.global_position = Vector2(64, 20) * TILE
	await _tap(KEY_Q)
	_check(_wolves() == 2, "two grey wolves are at the forest road")
	_enemy = _nearest(1000.0)
	_enemy.health.take_damage(1000.0)
	await _wait(5)
	_check(_log.done == 1 and _objective().contains("1 of 2"), "one wolf is counted: %s" % _objective())
	_enemy = _nearest(1000.0)
	_player.global_position = _enemy.global_position + Vector2(-60, 0)
	for i in 3000:
		await physics_frame
		if _player.health.is_dead():
			break
	await _wait(30)
	var result: Control = current_scene.get_node("Hud/Result")
	_check(_player.state == Player.State.DEAD and result.visible, "standing still loses against a wolf")
	await _tap(KEY_I)
	await _wait(3)
	_check(not _gear.visible, "the gear screen stays closed while he is dead")
	_enemy.health.take_damage(10.0)
	await _tap(KEY_R)
	await _wait(5)
	_check(_player.state == Player.State.FREE and _player.health.value == _player.health.maximum and not result.visible,
			"R wakes the hunter up with full health")
	_check(_player.global_position.distance_to(_spawn_point()) < 2.0 and _log.step_index == 6 and _log.done == 1,
			"he is back in the village and keeps his progress")
	_enemy = _nearest(2000.0)
	_check(_wolves() == 1 and _enemy.health.value == _enemy.health.maximum, "one wolf is left, with full health")


func _test_grey_wolves() -> void:
	_player.global_position = _enemy.global_position + Vector2(-80, 0)
	var frames := await _fight_carefully()
	_check(_enemy.health.is_dead() and not _player.health.is_dead(),
			"dodging and striking back beats a grey wolf (%.1f seconds, %d health left)" % [frames / 60.0, _player.health.value])
	await _wait(90)
	await _read_all()
	var amulet: ItemData = _player.belongings.items[-1]
	_check(_log.step_index == 7 and amulet.slot == ItemData.Slot.AMULET, "the tooth becomes an amulet")
	_player.belongings.wear(amulet)
	_check(_player.health.maximum == 140.0, "the amulet raises health to %d" % _player.health.maximum)


func _test_great_wolf() -> void:
	_player.global_position = _spawn_point()
	_player.health.restore()
	await _wait(3)
	var way: Array[Vector2] = [Vector2(16, 23.5)]
	_check(await _walk(way + TO_FOREST + TO_DEN), "the whole way to the den can be walked")
	_enemy = _monster_named("Great wolf")
	_check(_enemy != null, "the great wolf waits at its den")
	var frames := await _fight_carefully()
	_check(_enemy.health.is_dead() and not _player.health.is_dead(),
			"the great wolf can be beaten (%.1f seconds, %d health left)" % [frames / 60.0, _player.health.value])
	var glossary: Glossary = current_scene.get_node("Glossary")
	_check(glossary.seen.size() == 3 and glossary.beaten.values().min() >= 1, "the glossary knows all three animals")
	await _wait(90)
	_check(_box.visible, "Eiran sees the smoke")
	await _read_all()
	await _wait(10)
	_check((current_scene.get_node("QuestDisplay/Ending") as Control).visible and paused and _log.is_finished(),
			"part one ends")


func _test_play_again() -> void:
	await _tap(KEY_R)
	await _wait(5)
	_find_parts()
	_check(_box.visible and _player.belongings.items.is_empty() and _level() == "Home", "R starts the story again")
	await _read_all()


## A typing mistake in the quest file would make the quest impossible to finish.
func _test_every_target_exists() -> void:
	var ids: Array[StringName] = [&"wear_gear"]
	for file: String in ["home", "village"]:
		var level: Level = load("res://scenes/world/%s.tscn" % file).instantiate()
		ids.append(level.id)
		for node in level.find_children("*", "", true, false):
			if node is Interactable or node is MonsterSpawn:
				ids.append(node.id)
			if node is Doorway:
				var other: Node = load((node as Doorway).level).instantiate()
				_check(other.has_node((node as Doorway).arrive_at), "the door in %s leads somewhere" % file)
				other.free()
		level.free()
	for step in _log.quest.steps:
		_check(ids.count(step.target) >= step.count, "the world has the quest's \"%s\"" % step.target)


## Presses a button on a screen with the real mouse.
func _click_button(button: Control) -> void:
	await _wait(2)
	_click(MOUSE_BUTTON_LEFT, root.canvas_transform.affine_inverse() * button.get_global_rect().get_center())
	await _wait(3)


## Holds the left button long enough for a strong shot.
func _strong_shot(at: Enemy) -> void:
	for i in 120:
		if _player.state == Player.State.FREE and _player.stamina.value > 30.0:
			break
		await physics_frame
	_mouse(at.global_position + Vector2(0, -6), true)
	await _wait(20)
	_mouse(at.global_position + Vector2(0, -6), false)
	for i in 90:
		await physics_frame
		if _player.state == Player.State.FREE:
			break
	await _wait(10)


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


func _level() -> String:
	return String((current_scene.get_node("Level") as Level).id).capitalize()


func _kind_names() -> Array:
	return _gear.get_node("Panel/Glossary/Kinds").get_children().map(func(row: Button) -> String: return row.text)


func _monsters() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for monster: Enemy in get_nodes_in_group(Glossary.MONSTERS):
		if not monster.health.is_dead() and not monster.is_queued_for_deletion():
			found.append(monster)
	return found


func _wolves() -> int:
	return _monsters().filter(func(monster: Enemy) -> bool: return monster.data.display_name == "Grey wolf").size()


func _monster_named(title: String) -> Enemy:
	for monster in _monsters():
		if monster.data.display_name == title:
			return monster
	return null


## The nearest living animal. Leftover deer do not count once the wolves are hunted.
func _nearest(within: float) -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		var distance := monster.global_position.distance_to(_player.global_position)
		if distance < within and (_log.step_index == 5 or monster is not Prey):
			within = distance
			best = monster
	return best


func _read_all() -> void:
	for i in 30:
		if not _box.visible:
			break
		await _wait(12)
		await _tap(KEY_F)
	await _wait(3)


## Walks with the real keys. Returns false if something blocks the way.
func _walk(places: Array[Vector2]) -> bool:
	for place in places:
		var goal := place * TILE
		var held: Array[Key] = []
		for i in 1500:
			var way := goal - _player.global_position
			var wanted: Array[Key] = []
			if absf(way.x) > 3.0:
				wanted.append(KEY_D if way.x > 0.0 else KEY_A)
			if absf(way.y) > 3.0:
				wanted.append(KEY_S if way.y > 0.0 else KEY_W)
			for key in held:
				if key not in wanted:
					_press(key, false)
			for key in wanted:
				if key not in held:
					_press(key, true)
			held = wanted
			if wanted.is_empty():
				break
			await physics_frame
		for key in held:
			_press(key, false)
		if not held.is_empty():
			print("      stuck at tile %s on the way to %s" % [_player.global_position / TILE, place])
			return false
	await _wait(3)
	return true


func _monster() -> Enemy:
	return _monsters()[0] if not _monsters().is_empty() else null


## The clock alone decides the look. A talk stops the clock, and a quest step can't change the time.
func _test_day_and_night() -> void:
	var clock: DayClock = current_scene.get_node("DayClock")
	_check(_look() == "indoors" and _time_word() == "Morning", "a new game starts in the morning")
	var start := clock.hour
	await _wait(600)
	_check(absf((clock.hour - start) * 60.0 - 10.0) < 0.2, "ten real seconds are ten minutes in the game")
	clock.hour = clock.sunset - 0.01
	await _wait(120)
	_check(_look() == "indoors_night" and _time_word() == "Night", "night falls at sunset")
	current_scene._enter_level(load("res://scenes/world/village.tscn"), "PlayerSpawn")
	await _wait(3)
	_check(_look() == "night", "it is night outside too")
	_box.play(["Test: talking"])
	var before := clock.hour
	await _wait(60)
	_check(clock.hour == before, "the clock stands still during a talk")
	await _read_all()
	clock.hour = clock.sunrise - 0.01
	await _wait(120)
	_check(_look() == "day" and _time_word() == "Morning", "the day look returns at sunrise")
	clock.hour = 11.99
	await _wait(120)
	_check(_look() == "day" and _time_word() == "Afternoon", "morning and afternoon share the day look")


func _time_word() -> String:
	return (current_scene.get_node("Hud/Time") as Label).text


func _look() -> String:
	return (current_scene.get_node("Level/Atmosphere") as Atmosphere).look.resource_path.get_file().get_basename()


func _objective() -> String:
	return (current_scene.get_node("QuestDisplay/Task/Objective") as Label).text


func _spawn_point() -> Vector2:
	return (current_scene.get_node("Level/PlayerSpawn") as Node2D).global_position
