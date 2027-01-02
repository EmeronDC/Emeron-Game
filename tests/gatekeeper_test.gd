extends "res://tests/star_test.gd"
## Automatic check of the first part of chapter 4. It plays the real game with simulated keys: the land in front of Karrow, the
## three bolt throwers, the night before the battle, the battle, and the fight against General Halvard on the bridge.
## Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/gatekeeper_test.gd

const BRIDGE := Vector2(904, 450)


func _run() -> void:
	await _new_game(12)
	await _test_land()
	await _test_hills()
	await _test_night()
	await _test_battle()
	await _test_halvard_rules()
	await _test_halvard()
	await _test_gate()


func _test_land() -> void:
	_check(_level() == "Karrow" and _look() == "day", "chapter 4 starts in front of Karrow by day")
	_check(not _node("Night").visible and not _node("Battle").visible and not _node("Watching").visible and not _node("End").visible and not _node("GateOpen").visible and not _node("Page").visible, "nothing has happened yet")
	await _read_all()
	for title: String in ["Marek", "Finn", "Pell", "Berta", "WellNote", "DayGuard/ShieldWall"]:
		await _use(title, Vector2(0, 14))
	for title: String in ["TollBook", "FerryBoots"]:
		await _use(title, Vector2(0, 14))
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("Hood of the toll keeper" in names and "The ferryman's boots" in names, "the map hides a hood and boots")
	_free_all()
	var road: Array[Vector2] = [Vector2(36, 78), Vector2(56.5, 78)]
	for way: Array in [
			["the west hill", [Vector2(30, 77), Vector2(26, 60), Vector2(20.5, 50)]],
			["the ferry", [Vector2(30, 77), Vector2(26, 60), Vector2(20.5, 50), Vector2(11, 45.5)]],
			["the mill hill", road + [Vector2(56.5, 62), Vector2(42, 59)]],
			["the east hill", road + [Vector2(57, 66), Vector2(74, 60), Vector2(88, 53)]],
			["the toll house", road + [Vector2(56.5, 46), Vector2(70, 48.5), Vector2(74.5, 48)]],
			["the village under the walls", road + [Vector2(80, 77.5), Vector2(84, 80)]]]:
		_player.global_position = Vector2(480, 1248)
		var places: Array[Vector2] = []
		places.assign(way[1])
		_check(await _walk(places), "the way to %s is free" % way[0])
	_player.global_position = Vector2(904, 680)
	_press(KEY_W, true)
	await _wait(150)
	_press(KEY_W, false)
	_check(_player.global_position.y > 595.0, "by day, nobody gets past the shields on the bridge")


func _test_hills() -> void:
	await _use("Day/Brannoch", Vector2(0, 14))
	await _until_target(&"bolt_throwers")
	await _until_free()
	_check(_following() == 2 and not _node("Day/Isolde").visible, "Isolde and Wenna come with him")
	for side: String in ["West", "Middle", "East"]:
		_free_all()
		await _use(side + "Rope", Vector2(0, 12))
		await _until_free()
		_check(_node(side + "Cut").visible and not _node(side + "Thrower").visible, "the rope on the hill is cut (%s)" % side)
		if side == "Middle":
			await _reopen()
			_check(_node("WestCut").visible and not _node("WestThrower").visible and _log.done == 2, "after continuing, two are still cut")
	_check(_log.current_step().target == &"deserter", "a deserter waits at the toll house")
	await _use("Emmet", Vector2(0, 14))
	await _until_target(&"brannoch_evening")
	await _use("Day/BrannochEvening", Vector2(0, 14))
	await _until_free()


func _test_night() -> void:
	_check(_look() == "night" and _node("Night").visible and not _node("Day").visible and not _node("Emmet").visible and _following() == 0, "in the evening, everybody sits by the fire")
	for title: String in ["Isolde", "Wenna", "Garrick"]:
		await _use("Night/" + title, Vector2(0, 14))
		await _until_free()
	_check(_log.current_step().target == &"bedroll", "he has sat with all of them")
	await _reopen()
	_check(_node("Night").visible and not _node("Battle").visible, "after continuing, it's still the same night")
	await _use("Blanket", Vector2(0, 12))
	await _until_free()
	_check(_look() != "night" and _node("Battle").visible and not _node("Night").visible and not _node("DayGuard").visible and _following() == 4, "in the morning, four friends march with him")


func _test_battle() -> void:
	_player.global_position = Vector2(700, 1248)
	await _walk([Vector2(56, 75)])
	await _until_target(&"road_fight")
	for number in 9:
		if _log.current_step().target != &"road_fight":
			break
		await _win(Vector2(56.5, 66), "The road %d" % (number + 1))
	await _until_target(&"shield_wall")
	for number in 9:
		if _log.current_step().target != &"shield_wall":
			break
		await _win(Vector2(56.5, 46), "The wall of shields %d" % (number + 1))
	# Sometimes the last shield falls so close to the bridge that the next step begins at once.
	if _log.current_step().target != &"halvard":
		await _until_target(&"onto_bridge")
		_check(_node("Battle/HalvardStands").visible, "an old man waits on the bridge")
		await _walk([Vector2(56.5, 42), Vector2(56.5, 36)])
	await _until_target(&"halvard")
	await _wait(5)
	_check(_node("Watching").visible and _following() == 0 and not _node("Battle/HalvardStands").visible and (current_scene.get_node("Hud/Boss") as Control).visible, "the others stay behind, and the fight begins")


## His own rules: the spear misses whoever is close, he pushes them away, and a run that misses leaves him open.
func _test_halvard_rules() -> void:
	var boss := _monster_named("General Halvard") as Gatekeeper
	_player.health.maximum = 5000.0
	_player.health.restore()
	boss.global_position = BRIDGE
	await _until_attack(boss, func(attack: AttackData) -> bool: return attack.inner_reach > 0.0, 60.0)
	_player.global_position = boss.global_position + boss.attacker.direction * 20.0
	var before := _player.health.value
	while boss.attacker.phase == WeaponAttack.Phase.WINDUP or boss.attacker.phase == WeaponAttack.Phase.ACTIVE:
		_player.global_position = boss.global_position + boss.attacker.direction * 20.0
		await physics_frame
	_check(_player.health.value == before, "the point of the spear misses whoever is close to him")
	await _until_attack(boss, func(attack: AttackData) -> bool: return attack == boss.shove, 20.0)
	_check(boss.attacker.attack == boss.shove, "then he pushes the hunter away")
	await _until_attack(boss, func(attack: AttackData) -> bool: return attack.inner_reach > 0.0, 60.0)
	before = _player.health.value
	_player.global_position = boss.global_position + boss.attacker.direction * 60.0
	while boss.attacker.phase == WeaponAttack.Phase.WINDUP or boss.attacker.phase == WeaponAttack.Phase.ACTIVE:
		await physics_frame
	_check(_player.health.value < before, "farther away, the point hits him")
	boss._since_charge = 99.0
	await _until_attack(boss, func(attack: AttackData) -> bool: return boss._is_run(attack), 100.0)
	_check(boss._is_run(boss.attacker.attack) and boss.attacker.attack.must_be_dodged, "he lowers the spear and runs")
	_player.global_position = BRIDGE + Vector2(50, 0)
	var aside := boss.attacker.direction.orthogonal() * 48.0
	while boss.state == Enemy.State.ATTACK:
		_player.global_position = boss.global_position + aside
		await physics_frame
	await _wait(20)
	_check(boss._is_open() and not boss.is_gathering(), "a run that hits nobody leaves him open")
	boss.health.take_damage(450.0)
	await _wait(3)
	_check(boss.phase == 2, "the second phase begins")
	await _until_talk()
	await _read_all()
	boss.health.take_damage(400.0)
	await _wait(3)
	await _until_talk()
	await _read_all()
	_check(boss.phase == 3, "the last phase begins")
	await _until_attack(boss, func(attack: AttackData) -> bool: return attack == boss.storm[0], 20.0)
	_check(boss.attacker.attack == boss.storm[0], "it begins with a storm of thrusts, also against somebody who is close")
	boss.global_position = BRIDGE # Away from the ends of the bridge.
	var thrusts := 1
	var current := boss.attacker.attack
	before = _player.health.value
	while boss.state == Enemy.State.ATTACK:
		if boss.attacker.phase == WeaponAttack.Phase.WINDUP and boss.attacker.progress() < 0.1 and boss._next_in_row >= thrusts:
			thrusts += 1
		if thrusts < 4: # Always a step to the side of the point.
			_player.global_position = boss.global_position + boss.attacker.direction.rotated(1.2) * 20.0
		await physics_frame
		if thrusts == 4 and current:
			_check(_player.health.value == before, "whoever keeps walking round him is not hit")
			current = null
			_player.global_position = boss.global_position + boss.attacker.direction * 20.0
	_check(thrusts == 7 and _player.health.value < before, "seven thrusts, and they hit whoever stands still (%d)" % thrusts)
	await _wait(3)
	_check(boss._is_open(), "after the storm he is open")
	_check(boss.data.attacks.any(func(attack: AttackData) -> bool: return attack.inner_reach > 0.0 and attack.max_distance > 140.0), "his long thrust reaches whoever stays away")
	boss._since_storm = -99.0
	boss._since_charge = 99.0
	await _until_attack(boss, func(attack: AttackData) -> bool: return boss._is_run(attack), 100.0)
	aside = boss.attacker.direction.orthogonal() * 48.0
	while boss.attacker.phase != WeaponAttack.Phase.RECOVERY:
		_player.global_position = boss.global_position + aside
		await physics_frame
	while boss.attacker.phase == WeaponAttack.Phase.RECOVERY:
		await physics_frame
	_check(boss._is_run(boss.attacker.attack) and boss.state == Enemy.State.ATTACK, "now he turns round at once and runs again")
	_player.health.take_damage(99999.0)
	await _wait(30)
	await _tap(KEY_R)
	await _wait(5)
	boss = _monster_named("General Halvard")
	_check(boss.health.value == boss.health.maximum and boss.phase == 1 and _player.global_position.distance_to(Vector2(904, 560)) < 40.0, "after dying, he is fresh again, and the hunter is on the bridge")
	_press(KEY_S, true)
	await _wait(100)
	_press(KEY_S, false)
	_check(_player.global_position.y < 602.0, "nobody walks off the bridge")


func _test_halvard() -> void:
	# How hard the fight is was measured apart. This hunter is tougher than any player.
	_player.health.maximum = 6000.0
	_player.health.restore()
	_enemy = _monster_named("General Halvard")
	var boss := _enemy as Gatekeeper
	var phases: Array[int] = []
	boss.phase_reached.connect(func(number: int) -> void: phases.append(number))
	for i in 30:
		await _fight_with_tactics()
		if boss.health.is_dead() or _player.health.is_dead():
			break
		await _read_all()
	_check(boss.health.is_dead() and not _player.health.is_dead(), "General Halvard is beaten (%d health left of 6000)" % _player.health.value)
	_check(phases == [2, 3], "he went through all his phases")


func _test_gate() -> void:
	await _until_talk()
	await _until_target(&"brannoch_bridge")
	await _until_free()
	_check(_node("GateOpen").visible and not _node("GateShut").visible and _node("End").visible and not _node("Watching").visible, "the gate is open")
	await _reopen()
	_check(_node("GateOpen").visible and _node("End/HalvardLies").visible and _monster_named("General Halvard") == null, "after continuing, it stays open")
	await _use("End/Brannoch", Vector2(0, 14))
	await _until_free()
	_check(_node("Page").visible, "somebody comes out of the gate")
	var names := _player.belongings.items.map(func(item: ItemData) -> String: return item.display_name)
	_check("Mail of the gatekeeper" in names and "Bridge penny" in names, "he has the mail and the penny")
	await _use("Page", Vector2(0, 14))
	await _until_part_begins()
	_check(_level() == "Castle", "the gate of Karrow is open, and the next part begins at once")
	print("      fell %d times before the general" % _fell)


## Keeps the hunter this far in front of him until he begins an attack of this kind.
func _until_attack(boss: Gatekeeper, wanted: Callable, distance: float) -> void:
	for i in 1800:
		if boss.attacker.phase == WeaponAttack.Phase.WINDUP and wanted.call(boss.attacker.attack):
			return
		_player.health.restore()
		_player.global_position = boss.global_position + Vector2(0, distance if boss.global_position.y < 470.0 else -distance)
		await physics_frame
