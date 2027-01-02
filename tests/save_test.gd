extends "res://tests/story_test_base.gd"
## Automatic check of the saved game, the start menu and the pause menu. It leaves the real game in the
## middle of the story again and again, and goes on with what was saved.
## It uses its own folder and never touches a real saved game. Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/save_test.gd


func _run() -> void:
	await _test_first_start()
	await _test_pause_menu()
	await _test_treasure_room()
	await _test_wolves()
	await _test_cages()
	await _test_village()
	await _test_damaged_files()
	await _test_end()


func _test_first_start() -> void:
	await _open_game()
	_check(_row("Continue") == null and _row("New game") != null, "without a saved game, the menu begins with New game")
	await _click_row("New game")
	await _until_part_begins()
	_check(_level() == "Home", "a new game begins at home")
	_check(SaveGame.read().get("step") == -1.0, "the beginning is already saved")
	await _open_game()
	_check(_row("Continue: Prologue, part 1") != null, "now the menu offers to continue")
	await _click_row("Choose a part")
	await _click_row("Chapter 1")
	await _click_row("Chapter 1, part 3")
	_check(_row("Yes") != null and _row("No") != null, "another part asks before it replaces the saved game")
	await _tap(KEY_ESCAPE)
	await _wait(3)
	_check(_row("Chapter 1, part 3") != null and SaveGame.read()["part"].contains("hunters_morning"), "Esc goes back, and nothing is lost")


func _test_pause_menu() -> void:
	await _new_game(5)
	await _tap(KEY_ESCAPE)
	await _wait(3)
	_check(not _pause().visible, "the pause menu stays closed during a talk")
	await _read_all()
	await _tap(KEY_ESCAPE)
	await _wait(3)
	_check(_pause().visible and paused, "Esc opens the pause menu, and the game holds still")
	await _tap(KEY_ESCAPE)
	await _wait(3)
	_check(not _pause().visible and not paused, "Esc closes it again")
	await _tap(KEY_ESCAPE)
	await _wait(3)
	await _click_row("Settings", "PauseMenu")
	var slider := current_scene.get_node("PauseMenu/List").get_child(0).get_child(1) as HSlider
	for i in 10:
		await _tap(KEY_LEFT)
		await _wait(2)
	_check(slider.value == 50.0 and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "the arrow keys change the volume")
	await _click_row("Back", "PauseMenu")
	GameSettings.set_volume(1.0)
	GameSettings.restore()
	_check(is_equal_approx(GameSettings.volume, 0.5), "the volume is remembered")
	await _click_row("Go on", "PauseMenu")
	_check(not paused, "the game goes on")


func _test_treasure_room() -> void:
	await _use("Bell")
	_player.global_position = Vector2(400, 300)
	_player.belongings.take_off(ItemData.Slot.HEAD)
	var worn := _player.belongings.worn.size()
	var hour: float = (current_scene.get_node("DayClock") as DayClock).hour
	await _leave_and_continue()
	_check(_level() == "Hall" and _log.step_index == 0 and _log.done == 1, "he has still looked at one of three things")
	_check(_player.global_position.distance_to(Vector2(400, 300)) < 2.0, "he stands where he stood")
	_check(_player.belongings.worn.size() == worn and _player.belongings.items.size() == 6, "he wears what he wore")
	_check(absf((current_scene.get_node("DayClock") as DayClock).hour - hour) < 0.1, "it is the same time of day")
	await _use("Bell")
	_check(_log.done == 1, "the same thing does not count again")
	await _use("Shield")
	await _use("Toys")
	_check(_log.step_index == 1, "the other two do")
	await _use("Crystal")
	for i in 400:
		if _log.step_index == 2:
			break
		await _read_all()
		await physics_frame
	_player.spectral.gain(40.0)
	await _leave_and_continue()
	_check(_log.step_index == 2 and not (_node("CrystalPicture") as Node2D).visible, "the crystal is still gone")
	_check(_player.spectral.is_unlocked and _player.spectral.value == 40.0
			and (current_scene.get_node("Hud/SpectralBar") as Control).visible, "he keeps its power")


func _test_wolves() -> void:
	# Straight to the wolves in the wilderness.
	current_scene._enter_level(load("res://scenes/world/wilds.tscn"), "PlayerSpawn")
	_log.resume(_log.quest, 10, 0)
	await _wait(3)
	for i in 2:
		_monsters()[0].health.take_damage(1000.0)
		await _wait(5)
	_check(_log.done == 2 and _monsters().size() == 3, "two of five wolves are beaten")
	await _leave_and_continue()
	_check(_level() == "Wilds" and _log.done == 2 and _monsters().size() == 3, "after coming back in the middle of the fight, three are left")
	for monster in _monsters():
		monster.health.take_damage(1000.0)
	await _wait(20)
	current_scene.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(SaveGame.read()["done"] == 4.0, "closing the window between the last blow and the words saves nothing impossible")
	await _open_game()
	await _continue()
	_check(_monsters().size() == 1, "the last wolf has to be beaten again")
	_check((current_scene.get_node("Glossary") as Glossary).beaten.values().max() >= 4, "the glossary is remembered")


func _test_cages() -> void:
	await _new_game(4)
	await _read_all()
	_log.resume(_log.quest, 5, 0)
	await _use("MaudCage")
	await _leave_and_continue()
	_check(_log.step_index == 5 and _log.done == 1 and (_node("Maud") as Node2D).visible and not (_node("MaudBars") as Node2D).visible,
			"an open cage stays open")
	var ally := _node("RowanAlly") as Ally
	_check(ally.visible and ally.leader == _player, "the friends still follow him")


func _test_village() -> void:
	await _new_game(1)
	await _read_all()
	_log.resume(_log.quest, 4, 0)
	await _open_game()
	await _continue()
	var names := _monsters().map(func(monster: Enemy) -> String: return monster.data.display_name)
	_check(names == ["Captain Varrek"], "only the captain is left, the soldiers stay beaten")


func _test_damaged_files() -> void:
	var state := SaveGame.read()
	state["target"] = "something_else"
	SaveGame.write(state)
	await _open_game()
	await _continue()
	_check(_log.step_index == -1 or _log.step_index == 0, "if the story was changed, the part begins again")
	for text: String in ["", "{ broken", "[1, 2]", "{\"version\": 1}", "{\"version\": 99, \"part\": \"x\"}"]:
		var file := FileAccess.open(SaveGame.folder + SaveGame.FILE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		await _open_game()
		_check(_row("Continue") == null and _row("New game") != null, "a damaged file is ignored: %s" % text)


func _test_end() -> void:
	await _new_game(14)
	await _read_all()
	_log.resume(_log.quest, _log.quest.steps.size() - 1, 0)
	await _wait(3)
	_log.report(&"splinter")
	await _wait(10)
	_check(SaveGame.read()["finished"] == true, "the end is saved")
	await _open_game()
	await _continue()
	await _read_all()
	_check(_log.quest and _log.quest.title == "Epilogue, part 1", "whoever stopped at the end of chapter 4 goes on with the epilogue")


func _open_game() -> void:
	paused = false
	current_scene.queue_free()
	await process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	_find_parts()
	await _wait(3)


func _continue() -> void:
	await _click_row("Continue")
	for i in 300:
		if _box.visible or (_log.quest and not paused):
			break
		await physics_frame
	await _wait(3)


## Out through the pause menu with the real buttons, and in again.
func _leave_and_continue() -> void:
	await _tap(KEY_ESCAPE)
	await _wait(3)
	await _click_row("Save and go", "PauseMenu")
	await _wait(5)
	_find_parts()
	_check((current_scene.get_node("StartMenu") as StartMenu).visible, "the pause menu leads to the start menu")
	await _continue()


func _pause() -> PauseMenu:
	return current_scene.get_node("PauseMenu")


func _use(title: String) -> void:
	_player.global_position = _node(title).global_position + Vector2(0, 14)
	await _wait(8)
	await _tap(KEY_F)
	await _wait(3)
	await _read_all()


func _node(title: String) -> Node2D:
	return current_scene.get_node("Level/Objects/" + title)
