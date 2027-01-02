extends "res://tests/castle_test.gd"
## Automatic check of the epilogue. It plays the real game with simulated keys: the morning in the yard, the way home,
## the spirits of Reedwick, The Avenger with its six shapes, and the last torches. The open land: see open_land_test.gd.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/epilogue_test.gd

const SHAPES: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]


func _run() -> void:
	await _new_game(15)
	await _test_waking()
	await _test_goodbye()
	await _test_home()
	await _test_spirits()
	await _test_avenger()
	await _test_torches()
	await _test_ending()
	print("      fell %d times" % _fell)


func _names() -> Array:
	return _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)


func _test_waking() -> void:
	_check(_level() == "Castle Yard" and not _player.health.is_dead(), "Eiran is alive")
	await _read_all()
	_check(_node("PeaceLife").visible and not _node("Battle").visible and not _node("End").visible and _monsters().is_empty(), "the yard is at peace")
	await _use("PeaceLife/IsoldeBed", Vector2(0, 14))
	_check("The mended coat" in _names(), "he has the mended coat")
	await _until_target(&"goodbye")


func _test_goodbye() -> void:
	_player.global_position = Vector2(480, 640)
	_check(await _walk([Vector2(32, 41), Vector2(32, 44), Vector2(30, 48)]), "the way to the gate is free")
	var title := 0
	for who: String in ["Lisbet", "ClerkPeace", "GarrickPeace", "BrannochPeace", "WennaPeace"]:
		await _use("PeaceLife/" + who, Vector2(0, 14))
		title += 1
		if title == 2:
			await _reopen()
			_check(_log.done == 2 and _node("PeaceLife").visible, "after continuing, two goodbyes are still said")
	await _until_target(&"isolde_goodbye")
	await _use("PeaceLife/IsoldeGate", Vector2(0, 14))
	await _until_target(&"way_home")
	_player.global_position = Vector2(480, 720)
	await _walk([Vector2(30, 52)])
	await _until_talk()
	await _read_all()
	for i in 400:
		if _level() == "Village Home":
			break
		await physics_frame
	await _until_part_begins()
	_check(_level() == "Village Home", "the way leads home (%s)" % _level())


func _test_home() -> void:
	await _read_all()
	_check(_time_word() == "Afternoon" or _time_word() == "Evening", "he comes home at the end of a day (%s)" % _time_word())
	_check(not _node("Spirits").visible and not _node("Floating").visible and not _node("Seat").visible and not _node("PeaceLife").visible and not _node("Morning").visible, "nothing is there too early")
	await _walk([Vector2(57, 24.3), Vector2(51, 24.8)])
	_check(_box.visible, "on the road, Mira and Tobin see him")
	await _until_target(&"put_chair")
	_check(await _walk([Vector2(40, 24.3), Vector2(24, 24), Vector2(13, 22.3)]), "the way to his house is free")
	await _tap(KEY_F)
	await _wait(5)
	await _read_all()
	_check(_node("Seat").visible, "the chair stands in his house again")
	await _until_target(&"graves")


func _test_spirits() -> void:
	_player.global_position = Vector2(560, 392)
	_check(await _walk([Vector2(37, 26), Vector2(36, 31), Vector2(30, 34), Vector2(26, 37)]), "the way to the graves is free")
	await _use("Stones", Vector2(0, 14))
	for i in 600:
		if _node("Spirits").visible and not _box.visible:
			break
		if _box.visible:
			await _read_all()
		await physics_frame
	_check(_node("Spirits").visible and _time_word() == "Night", "the spirits come at night")
	await _until_target(&"spirits")
	for who: String in ["Borin", "Mother"]:
		await _use("Spirits/" + who, Vector2(0, 14))
	await _reopen()
	_check(_node("Spirits").visible and _log.done == 2, "after continuing, they are still there")
	await _use("Spirits/Edda", Vector2(0, 14))
	await _until_target(&"aldric_spirit")
	await _use("Spirits/Aldric", Vector2(0, 14))
	await _until_target(&"alone")
	_check(not _node("Spirits").visible and _node("Leaving").visible, "after the song they leave")
	await _wait(900)
	var left := _node("Leaving").find_children("Gone*", "", true, false).filter(func(spirit: Node2D) -> bool: return spirit.visible and spirit.modulate.a > 0.05)
	_check(left.is_empty(), "and nobody is left (%d)" % left.size())
	await _use("SitDown", Vector2(0, 14))
	await _until_target(&"avenger")
	_check(_node("Floating").visible, "the crystal hums above the road")


func _test_avenger() -> void:
	_check(not _player.has_avenger, "he doesn't have The Avenger yet")
	await _use("TakeIt", Vector2(0, 14))
	await _until_target(&"all_shapes")
	_check(_player.has_avenger and not _node("Floating").visible, "now he has The Avenger")
	var seen := {}
	for key in SHAPES:
		await _tap(key)
		await _wait(12)
		seen[_player.weapon.display_name] = true
		if key == KEY_4:
			await _reopen()
			_check(_player.has_avenger and _player.weapon == _player.avenger_shapes[3], "after continuing, it still has its shape")
	await _tap(KEY_1)
	await _wait(12)
	_check(seen.size() == 6, "it has six shapes: %s" % str(seen.keys()))
	await _until_target(&"last_torches")
	# The key for the next shape goes around once.
	_free_monsters_far()
	var first := _player.weapon
	for i in 6:
		await _tap(KEY_Q)
		await _wait(12)
	_check(_player.weapon == first, "Q goes through all six and comes back")


## Holds the soldiers still, so that they don't disturb.
func _free_monsters_far() -> void:
	_player.health.maximum = 3000.0
	_player.health.restore()


func _test_torches() -> void:
	_check(_monster_named("Captain Hask") != null, "Captain Hask has come with torches")
	_player.global_position = Vector2(900, 388)
	for number in 20:
		if _log.current_step().target != &"last_torches":
			break
		await _tap(SHAPES[number % 4]) # Sword, axe, spear and daggers.
		await _wait(12)
		await _win(Vector2(52, 24), "The last torches %d" % (number + 1))
	await _until_target(&"isolde_spring")
	await _until_free()
	_check(_node("Morning").visible, "in the morning somebody sits on the chair")


func _test_ending() -> void:
	await _use("Morning/IsoldeChair", Vector2(0, 14))
	await _wait(10)
	var ending := current_scene.get_node("QuestDisplay/Ending") as Control
	_check(ending.visible, "THE END")
	await _tap(KEY_R)
	await _until_part_begins()
	await _read_all()
	_check(not ending.visible and _log.current_step().target == &"last_captains", "and then the land is open")
	_check(_player.has_avenger and _node("PeaceLife").visible and not _node("CampLife").visible and _node("Seat").visible, "Reedwick is being rebuilt")
