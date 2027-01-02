extends "res://tests/epilogue_test.gd"
## Automatic check of the time after the epilogue. It plays the real game with simulated keys: the signposts, the people who
## get something back, the king's last captains, and the supper in Reedwick.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/open_land_test.gd


func _run() -> void:
	await _new_game(17)
	await _read_all()
	await _test_open_land()
	await _test_supper()


func _travel(to: String, level: String) -> void:
	var post: Node2D = get_first_node_in_group(TravelPost.POSTS)
	_player.global_position = post.global_position + Vector2(0, 14)
	await _wait(6)
	await _tap(KEY_F)
	await _wait(5)
	await _click_row(to, "TravelMenu")
	for i in 400:
		if _level() == level and not paused:
			break
		await physics_frame
	await _wait(20)
	_check(_level() == level, "the signpost leads to %s (%s)" % [to, _level()])
	await _read_all()


func _test_open_land() -> void:
	var post: Node2D = get_first_node_in_group(TravelPost.POSTS)
	_player.global_position = post.global_position + Vector2(0, 14)
	await _wait(6)
	await _tap(KEY_F)
	await _wait(5)
	await _click_row("Stay here", "TravelMenu")
	await _wait(5)
	_check(_level() == "Village Home" and not paused, "he can also stay")
	var done := 0
	for place: Array in [["The meadows", "Meadows", "Innkeeper", "Lorne", "Boots with new soles"], ["Fenwood", "Fenwood", "Marek", "Merrick", "An onion ring"], ["The King's Fields", "Kingsfields", "Maud", "Keld", "The beekeeper's hood"], ["The Grey Coast", "Coast", "Gulda", "Dace", "Levin's pen"], ["The land of Karrow", "Karrow", "Berta", "Thorne", "Trousers with eleven patches"]]:
		await _travel(place[0], place[1])
		_check(_node("PeaceLife").visible, "%s is at peace" % place[1])
		_player.health.maximum = 9000.0
		_player.health.restore()
		await _use("PeaceLife/%sPeace" % place[2], Vector2(0, 14))
		_check(place[4] in _names(), "a gift: %s" % place[4])
		await _use("PeaceLife/%sPeace" % place[2], Vector2(0, 14))
		_check(_names().count(place[4]) == 1, "only once")
		_enemy = _monster_named("Captain " + place[3])
		_check(_enemy != null, "Captain %s is here" % place[3])
		if _enemy == null:
			continue
		await _tap(SHAPES[done % 4])
		await _wait(12)
		var spot := _enemy.global_position
		_player.global_position = spot + Vector2(-50, 24)
		await _wait(5)
		for i in 8:
			_enemy = _monster_named("Captain " + place[3])
			if _enemy == null or _player.health.is_dead():
				break
			await _approach()
			await _fight_with_tactics()
		for man in _monsters(): # His men, too. Otherwise somebody is still hunting him.
			if man.target:
				man.health.take_damage(99999.0)
		done += 1
		await _wait(60)
		await _read_all()
		_check(not _player.health.is_dead() and (_log.done == done or done == 5), "Captain %s is beaten (%d of 5, %d health left of 9000)" % [place[3], _log.done, _player.health.value])
		if done == 2:
			await _reopen()
			_check(_level() == "Fenwood" and _log.done == 2 and _monster_named("Captain Merrick") == null, "after continuing, he stays beaten")
	await _until_target(&"supper")


func _test_supper() -> void:
	await _travel("Reedwick", "Village Home")
	_check(not _node("Party").visible, "the table isn't there yet")
	await _use("PeaceLife/IsoldeHome", Vector2(0, 14))
	await _until_target(&"free")
	await _until_free()
	_check(_node("Party").visible and _node("LisbetComes").visible, "everybody comes to supper")
	await _wait(300)
	await _reopen()
	_check(_log.current_step().target == &"free" and _node("Party").visible and _player.has_avenger, "after continuing, the land is still open")
	await _travel("The meadows", "Meadows")
	_check(_monster_named("Captain Lorne") == null, "the last captains don't come back")
	print("      fell %d times" % _fell)
