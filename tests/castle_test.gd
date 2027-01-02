extends "res://tests/gatekeeper_test.gd"
## Automatic check of the second part of chapter 4. It plays the real game with simulated keys: the feast in the castle of
## Karrow, the three places that know General Quill, the run through the long gallery, and the fight on the highest tower.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/castle_test.gd

const TOWER := Vector2(320, 236)


func _run() -> void:
	await _new_game(13)
	await _test_hall()
	await _test_rooms()
	await _test_gallery()
	await _test_quill_rules()
	await _test_quill()
	await _test_valley()


func _test_hall() -> void:
	_check(_level() == "Castle" and not _node("After").visible and not _node("Waiting").visible and not _node("Archer").visible and _node("Bars").visible, "part 2 of chapter 4 starts inside the gate")
	await _read_all()
	await _use("Garrick", Vector2(0, 14))
	await _use("Before/Brannoch", Vector2(0, 14))
	await _until_target(&"great_hall")
	_check(_following() == 3, "three friends come with him")
	_player.global_position = Vector2(640, 1560)
	_check(await _walk([Vector2(40, 87.5)]), "the way into the hall is free")
	await _walk([Vector2(40, 84)])
	await _until_target(&"your_chair")
	_free_all()
	_check(await _walk([Vector2(40, 72), Vector2(40, 67)]), "the way to the high table is free")
	for title: String in ["Coats", "ColdChair"]:
		await _use(title, Vector2(0, 14))
	_player.global_position = Vector2(640, 1000)
	_press(KEY_W, true)
	await _wait(60)
	_press(KEY_W, false)
	_check(_player.global_position.y > 955.0, "iron bars close the north")
	await _use("Chair", Vector2(0, 14))
	await _until_target(&"hall_fight")
	_player.health.maximum = 900.0
	_player.health.restore()
	for number in 12:
		if _log.current_step().target != &"hall_fight":
			break
		await _win(Vector2(40, 74), "The king's guard %d" % (number + 1))
	await _until_target(&"know_her")
	_check(not _node("Bars").visible and _node("After").visible and not _node("Before").visible, "the bars are gone, and two friends stay with the coats")


func _test_rooms() -> void:
	_free_all()
	for way: Array in [
			["the kitchen", [Vector2(33, 69), Vector2(33, 64), Vector2(22, 64), Vector2(22, 72.5), Vector2(14, 72.5)]],
			["the room of the names", [Vector2(47, 69), Vector2(47, 64), Vector2(58, 64), Vector2(58, 72.5), Vector2(67, 72.5)]],
			["the room of the archer", [Vector2(33, 69), Vector2(33, 61.5), Vector2(40, 61.5), Vector2(40, 52), Vector2(24, 52)]],
			["the room of the pages", [Vector2(33, 69), Vector2(33, 61.5), Vector2(40, 61.5), Vector2(40, 52), Vector2(60, 52)]]]:
		_player.global_position = Vector2(640, 1240)
		var places: Array[Vector2] = []
		places.assign(way[1])
		_check(await _walk(places), "the way to %s is free" % way[0])
	for title: String in ["After/Brannoch", "After/Yrsa", "Reedwick", "Paintings", "Apples"]:
		await _use(title, Vector2(0, 14))
	for title: String in ["KitchenDoor", "Beds"]:
		await _use(title, Vector2(0, 14) if title == "Beds" else Vector2(0, 10))
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("A hood from the table" in names and "Shoes of a servant" in names and "Candle stub" in names, "the castle hides a hood, shoes and a candle")
	for title: String in ["Cook", "Clerk", "Desk2"]:
		await _use(title, Vector2(0, 14))
		await _until_free()
		if title == "Clerk":
			await _reopen()
			_check(_log.done == 2 and not _node("Bars").visible, "after continuing, two places are still known")
			_free_all()
	_check(_log.current_step().target == &"crossing", "now he knows who she is")
	_player.global_position = Vector2(640, 940)
	await _walk([Vector2(40, 54)])
	await _until_target(&"isolde_asks")
	_check(_node("Waiting").visible and _following() == 0, "Isolde stands in his way")
	await _use("Waiting/Isolde", Vector2(0, 14))
	await _until_target(&"gallery")


func _test_gallery() -> void:
	_player.global_position = Vector2(640, 740)
	await _walk([Vector2(40, 42)])
	await _until_target(&"gallery_end")
	_check(_node("Archer").visible, "she waits at the far end")
	_player.health.restore()
	var archer := _node("Archer/QuillGallery") as Sharpshooter
	var before := _player.health.value
	_player.global_position = Vector2(640, 640)
	for i in 260:
		await physics_frame
	_check(_player.health.value < before, "whoever stands on the carpet is hit")
	_player.health.restore()
	_player.global_position = _node("GPillar0").global_position + Vector2(-2, 15)
	before = _player.health.value
	for i in 300:
		await physics_frame
	_check(_player.health.value == before, "nobody is hit behind a pillar")
	# From pillar to pillar, as soon as she has shot.
	var hits := [0]
	var last := [_player.health.value]
	_player.health.changed.connect(func(value: float, _maximum: float) -> void:
		if value < last[0]:
			hits[0] += 1
		last[0] = value)
	for number in range(1, 6):
		var goal := _node("GPillar%d" % number).global_position + Vector2(2 if number % 2 else -2, 15)
		var inwards := 1.0 if number % 2 else -1.0
		await _walk([(_player.global_position + Vector2(24 * inwards, 2)) / TILE, (goal + Vector2(-20 * inwards, 8)) / TILE, goal / TILE])
		for i in 200:
			if archer.attacker.phase == WeaponAttack.Phase.NONE:
				break
			await physics_frame
		await _wait(20) # Her last arrow may still fly.
	await _walk([Vector2(40, 15)])
	await _until_target(&"castle_tower")
	_check(not _player.health.is_dead() and hits[0] <= 3, "he gets to the other end (%d hits)" % hits[0])
	_check(not _node("Archer").visible, "she runs up the stairs")
	await _use("TowerDoor", Vector2(0, 14), false)
	await _until_target(&"tower_top")
	_check(_level() == "Castle Tower" and not _node("End").visible and not _node("Army").visible and not _node("IsoldeComes").visible, "he is on the highest tower")
	await _walk([Vector2(20, 19)])
	await _until_target(&"quill")
	await _wait(5)


func _shot(boss: Markswoman) -> bool:
	return boss.attacker.phase == WeaponAttack.Phase.WINDUP and boss.attacker.attack.is_ranged()


## Keeps the hunter at this distance until she begins an attack of this kind.
func _until_quill(boss: Markswoman, wanted: Callable, distance: float) -> void:
	for i in 1800:
		if boss.attacker.phase == WeaponAttack.Phase.WINDUP and wanted.call(boss.attacker.attack):
			return
		_player.health.restore()
		if boss._leap_left <= 0.0:
			_player.global_position = boss.global_position + boss.global_position.direction_to(TOWER + Vector2(1, 0)) * distance
		await physics_frame


func _test_quill_rules() -> void:
	var boss := _monster_named("General Quill") as Markswoman
	_check((current_scene.get_node("Hud/Boss") as Control).visible, "the last general stands there")
	_player.health.maximum = 5000.0
	_player.health.restore()
	boss.global_position = TOWER + Vector2(-60, -40)
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack == boss.strike, 22.0)
	_check(boss.attacker.attack == boss.strike, "whoever is close is struck with the bow")
	var from := boss.global_position
	while boss.state == Enemy.State.ATTACK:
		await physics_frame
	await _wait(40)
	_check(boss.global_position.distance_to(from) > 80.0, "then she leaps away")
	_player.stamina.restore()
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack.is_ranged() and attack.fan == 1 and not attack.must_be_dodged, 110.0)
	var health := boss.health.value
	_player.facing = _player.global_position.direction_to(boss.global_position)
	var parried := [false]
	boss.attacker.defended.connect(func(result: Hurtbox.Result, _guard: Guard) -> void: parried[0] = parried[0] or result == Hurtbox.Result.PARRIED)
	await _parry_arrow()
	for i in 60:
		if boss.health.value < health:
			break
		await physics_frame
	_check(parried[0] and boss.health.value < health and boss._is_open(), "a parried arrow flies back, and she stumbles")
	await _wait(80)
	boss._since_heavy = 99.0
	boss.global_position = Vector2(226, 180)
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack == boss.heavy, 110.0)
	_check(boss.attacker.attack == boss.heavy and boss.heavy.must_be_dodged, "sometimes she draws the bow all the way")
	boss.global_position = Vector2(226, 170)
	_player.global_position = Vector2(226, 224) # A pillar is between them.
	var before := _player.health.value
	while boss.state == Enemy.State.ATTACK:
		await physics_frame
	_check(_player.health.value == before, "a pillar stops even that arrow")
	await _wait(3)
	_check(boss._is_open(), "afterwards she is open")
	boss.health.take_damage(boss.health.value - boss.health.maximum * 0.6)
	await _wait(3)
	await _until_talk()
	await _read_all()
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack.fan == 3, 90.0)
	_check(boss.phase == 2 and boss.attacker.attack.bounces > 0, "in the second phase, three arrows are thrown back by the walls")
	var way := Arrow.way_of(boss.get_world_2d(), boss.attacker.attack, boss.attacker.global_position, Vector2.UP)
	_check(way.size() >= 3, "the line on the ground shows the corner")
	while boss.attacker.phase == WeaponAttack.Phase.WINDUP:
		await physics_frame
	await physics_frame
	var arrows := boss.get_parent().get_children().filter(func(node: Node) -> bool: return node is Arrow).size()
	_check(arrows >= 3, "three arrows fly (%d)" % arrows)
	boss.global_position = TOWER # Not in a corner.
	boss._since_leap = 99.0
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack == boss.landing, 22.0)
	_check(boss.phase == 2 and boss.attacker.attack == boss.landing, "in the second phase, she lands with arrows on the string")
	boss.health.take_damage(boss.health.value - boss.health.maximum * 0.3)
	await _wait(3)
	await _until_talk()
	await _read_all()
	_check(boss.hurry() < 0.7 and boss.data.attack_pause < boss._calm_pause * 0.7 and boss.tired_time < boss._calm_tired * 0.7
			and boss.call_every < boss._calm_call * 0.7, "the less health she has left, the shorter her pauses are")
	boss.global_position = TOWER # Not in a corner.
	boss._since_leap = 99.0
	await _until_quill(boss, func(attack: AttackData) -> bool: return attack == boss.ring, 22.0)
	_check(boss.phase == 3 and boss.attacker.attack == boss.ring, "in the last phase, a leap ends with arrows in all directions")
	_player.health.take_damage(99999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	boss = _monster_named("General Quill")
	_check(boss.health.value == boss.health.maximum and boss.phase == 1 and _level() == "Castle Tower", "after dying, she is fresh again, and he is still on the tower")


## Raises the guard when the next arrow is close.
func _parry_arrow() -> void:
	for i in 240:
		for node in current_scene.get_node("Level").find_children("*", "", true, false):
			if node is Arrow and (node as Arrow)._position.distance_to(_player.global_position + Vector2(0, -9)) < 50.0:
				await _tap(KEY_L)
				return
		await physics_frame


func _test_quill() -> void:
	_player.health.maximum = 9000.0
	_player.health.restore()
	_enemy = _monster_named("General Quill")
	var boss := _enemy as Markswoman
	var phases: Array[int] = []
	boss.phase_reached.connect(func(number: int) -> void: phases.append(number))
	for i in 30:
		await _fight_her_arrows()
		if boss.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(boss.health.is_dead() and not _player.health.is_dead(), "General Quill is beaten with the sword alone (%d health left of 9000)" % _player.health.value)
	_check(phases == [2, 3], "she went through all her phases")


## Parries every arrow that she sends, and strikes when she is close.
## Walks around a pillar when one is in the way.
func _fight_her_arrows() -> void:
	var last := Vector2.INF
	var blocked := 0
	for frame in 5400:
		if _enemy.health.is_dead() or _player.health.is_dead() or _box.visible:
			return
		await physics_frame
		if _player.state != Player.State.FREE:
			continue
		var way := _enemy.global_position - _player.global_position
		var at := _enemy.attacker
		var is_struck := at.phase == WeaponAttack.Phase.WINDUP and not at.attack.is_ranged() and at.progress() > 0.7 and way.length() < 45.0
		if is_struck or _is_arrow_close():
			await _tap(KEY_L)
		elif way.length() > 28.0:
			blocked = blocked + 1 if _player.global_position.distance_to(last) < 0.2 else 0
			last = _player.global_position
			if blocked > 20:
				for i in 30:
					await _step_towards(way.orthogonal())
				blocked = 0
			else:
				await _step_towards(way)
		elif _player.stamina.value > 30.0:
			_click(MOUSE_BUTTON_LEFT, _enemy.global_position + Vector2(0, -9))
			await _wait(2)


func _is_arrow_close() -> bool:
	for node in current_scene.get_node("Level").get_children():
		if node is Arrow and (node as Arrow)._shooter == _enemy.attacker \
				and (node as Arrow)._position.distance_to(_player.global_position + Vector2(0, -9)) < 50.0:
			return true
	return false


func _test_valley() -> void:
	await _until_talk()
	await _until_target(&"isolde_tower")
	await _until_free()
	_check(_node("End/QuillLies").visible and _node("IsoldeComes").visible and not _node("Army").visible, "his friends come up the stairs")
	await _reopen()
	_check(_node("End/QuillLies").visible and _monster_named("General Quill") == null, "after continuing, she doesn't stand there again")
	await _use("IsoldeComes", Vector2(0, 14))
	await _until_free()
	_check(_node("Army").visible, "the king's whole army comes over the hills")
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("The feathered coat" in names, "he has the feathered coat")
	_player.global_position = Vector2(340, 200)
	_check(await _walk([Vector2(22, 10.5)]), "the way to the edge is free")
	await _use("Edge", Vector2(-14, 8))
	await _until_part_begins()
	_check(_level() == "Castle Yard", "part 3 of chapter 4 follows at once")
	print("      fell %d times" % _fell)
