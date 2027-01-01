extends "res://tests/fight_test_base.gd"
## Shared helpers for the story checks: starting a part, walking, reading and clicking.

const TILE := 16.0

var _log: QuestLog
var _box: DialogueBox
var _gear: GearScreen


## Opens the game and chooses a part on the start menu. The first part is 0.
func _new_game(part: int = 0) -> void:
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(3)
	await _choose_part(part)


func _choose_part(part: int) -> void:
	_find_parts()
	var quest: QuestData = current_scene.parts[part]
	await _click_row("Choose a part")
	await _click_row(quest.title.get_slice(",", 0))
	await _click_row(quest.title)
	if _row("Yes"):
		await _click_row("Yes")
	await _until_part_begins()


## The button on a menu whose text begins like this, or null.
func _row(text: String, menu: String = "StartMenu") -> Button:
	for row in current_scene.get_node(menu + "/List").get_children():
		if row is Button and (row as Button).text.begins_with(text):
			return row
	return null


func _click_row(text: String, menu: String = "StartMenu") -> void:
	await _click_button(_row(text, menu))


func _until_part_begins() -> void:
	for i in 400:
		if _box.visible:
			break
		await physics_frame
	await _wait(3)


func _find_parts() -> void:
	_player = current_scene.get_node("Player")
	_log = current_scene.get_node("QuestLog")
	_box = current_scene.get_node("DialogueBox")
	_gear = current_scene.get_node("GearScreen")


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


func _level() -> String:
	return String((current_scene.get_node("Level") as Level).id).capitalize()


func _monsters() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for monster: Enemy in get_nodes_in_group(Glossary.MONSTERS):
		if not monster.health.is_dead() and not monster.is_queued_for_deletion():
			found.append(monster)
	return found


func _monster_named(title: String) -> Enemy:
	for monster in _monsters():
		if monster.data.display_name == title:
			return monster
	return null


func _read_all() -> void:
	for i in 80: # Each line takes two presses: the whole line, then the next one.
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


func _time_word() -> String:
	return (current_scene.get_node("Hud/Time") as Label).text


func _look() -> String:
	return (current_scene.get_node("Level/Atmosphere") as Atmosphere).look.resource_path.get_file().get_basename()


func _objective() -> String:
	return (current_scene.get_node("QuestDisplay/Task/Objective") as Label).text


func _spawn_point() -> Vector2:
	return (current_scene.get_node("Level/PlayerSpawn") as Node2D).global_position


## The nearest soldier who is still standing.
func _next_soldier() -> Enemy:
	var best: Enemy = null
	for monster in _monsters():
		if monster.data.display_name != "Captain Varrek" and (best == null or _distance(monster) < _distance(best)):
			best = monster
	return best


func _distance(monster: Enemy) -> float:
	return monster.global_position.distance_to(_player.global_position)


## Walks along the road until the soldier has seen him.
func _approach() -> void:
	for i in 40:
		if _distance(_enemy) < 100.0 or _player.health.is_dead():
			break
		var way := _enemy.global_position - _player.global_position
		await _walk([(_player.global_position + way.limit_length(40.0)) / TILE])
