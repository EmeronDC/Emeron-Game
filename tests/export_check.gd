extends SceneTree
## Checks an exported game, not the project: talks to everybody in every level and looks for their words.
## Exporting once dropped all the story text, and only the finished game showed it. Run it after every export:
##   godot --headless --fixed-fps 60 --main-pack build/windows/Vendetta.exe -s tests/export_check.gd

const LEVELS: Array[String] = ["village", "village_attack", "village_morning", "greyford", "outpost", "hall", "meadows", "fenwood", "greyford_burns", "kingsfields", "coast", "karrow", "castle", "castle_tower", "castle_yard", "village_home"]

var _failures: int = 0
var _box: DialogueBox


func _initialize() -> void:
	SaveGame.folder = "user://check_export/"
	DirAccess.remove_absolute(SaveGame.folder + SaveGame.FILE)
	_run()


func _run() -> void:
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(5)
	_box = main.get_node("DialogueBox")
	for quest: QuestData in main.parts:
		_check(not quest.opening.is_empty(), "%s has an opening" % quest.title)
	(main.get_node("StartMenu/List").get_child(0) as Button).pressed.emit()
	for i in 400:
		if _box.visible:
			break
		await physics_frame
	_check(_box.visible and _text() != "", "the story begins with words")
	await _read_all()
	for title in LEVELS:
		main._enter_level(load("res://scenes/world/%s.tscn" % title), "PlayerSpawn")
		await _wait(5)
		for monster: Enemy in get_nodes_in_group(Glossary.MONSTERS):
			monster.free()
		main._onlookers.clear()
		main._locals.clear()
		var camp := main.get_node_or_null("Level/Objects/Camp") as Node2D
		if camp: # The quest opens it later.
			camp.show()
			camp.process_mode = Node.PROCESS_MODE_INHERIT
		for later: String in ["Star", "Dawn", "Evening", "Morning", "Night", "End", "Before", "After", "Waiting", "PeaceLife", "Spirits", "CampLife", "Party"]:
			var place := main.get_node_or_null("Level/Objects/" + later) as Node2D
			if place:
				place.show()
				place.process_mode = Node.PROCESS_MODE_INHERIT
		for post: TravelPost in get_nodes_in_group(TravelPost.POSTS): # They open a menu, and everybody is shown at once here.
			post.free()
		for thing: Interactable in get_nodes_in_group(Interactable.GROUP):
			# The fallen, the soldiers and some story people only speak when the quest needs them.
			if not thing.is_visible_in_tree() or not thing.has_node("Sprite") or thing.prompt == "Look closer" \
					or thing.id in [&"chief", &"tobin"] or String(thing.name).begins_with("Guard") \
					or String(thing.name).ends_with("Inside"):
				continue
			(main.get_node("Player") as Player).global_position = thing.global_position + Vector2(0, 14)
			await _wait(8)
			await _press_f()
			_check(_box.visible and _text() != "", "%s: %s speaks" % [title, thing.name])
			await _read_all()
	print("ALL CHECKS PASSED" if _failures == 0 else "%d CHECK(S) FAILED" % _failures)
	quit(mini(_failures, 1))


func _check(passed: bool, text: String) -> void:
	print(("PASS  " if passed else "FAIL  ") + text)
	if not passed:
		_failures += 1


func _text() -> String:
	return (_box.get_node("Panel/Text") as Label).text


func _read_all() -> void:
	for i in 80:
		if not _box.visible:
			return
		await _wait(12)
		await _press_f()


func _press_f() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_F
		event.physical_keycode = KEY_F
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(2)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame
