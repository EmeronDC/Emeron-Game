extends SceneTree
## Automatic check of movement, walls and camera. It presses real keys in the real
## game scene. Run it from the project folder with:
##   godot --headless --fixed-fps 60 --path . -s res://tests/foundation_test.gd

const DIRECTIONS: Dictionary[String, Array] = {
	"right": [KEY_D], "down-right": [KEY_S, KEY_D], "down": [KEY_S], "down-left": [KEY_S, KEY_A],
	"left": [KEY_A], "up-left": [KEY_W, KEY_A], "up": [KEY_W], "up-right": [KEY_W, KEY_D],
}
const OPEN_SPOT := Vector2(480, 328)

var _failures: int = 0
var _player: Player
var _camera: FollowCamera
var _level: Level


func _initialize() -> void:
	_run()


func _run() -> void:
	var main: Node = load("res://scenes/main/practice_fight.tscn").instantiate()
	root.add_child(main)
	main.get_node("Enemy").queue_free() # These checks are about walking only.
	await physics_frame
	_player = main.get_node("Player")
	_camera = _player.get_node("Camera")
	_level = main.get_node("Level")

	await _test_even_speed()
	await _test_gamepad_stick()
	await _test_walls_and_camera_limits()
	await _test_wall_sliding()
	await _test_camera_jitter()

	print("ALL CHECKS PASSED" if _failures == 0 else "%d CHECK(S) FAILED" % _failures)
	quit(mini(_failures, 1))


func _check(passed: bool, text: String) -> void:
	print(("PASS  " if passed else "FAIL  ") + text)
	if not passed:
		_failures += 1


func _hold(keys: Array, pressed: bool) -> void:
	for key: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _place(spot: Vector2) -> void:
	_player.global_position = spot
	_camera.jump_to_target()
	await _wait(2)


func _test_even_speed() -> void:
	for direction: String in DIRECTIONS:
		await _place(OPEN_SPOT)
		_hold(DIRECTIONS[direction], true)
		await _wait(5)
		var start := _player.global_position
		await _wait(30)
		var speed := start.distance_to(_player.global_position) * 2.0
		_hold(DIRECTIONS[direction], false)
		await _wait(2)
		var stopped_at := _player.global_position
		await _wait(5)
		_check(absf(speed - _player.move_speed) < 0.5 and stopped_at == _player.global_position,
				"%s: %.1f pixels per second, then stops" % [direction, speed])


func _test_gamepad_stick() -> void:
	await _place(OPEN_SPOT)
	_push_stick(Vector2(0.9, 0.2))
	await _wait(5)
	_check(_player.velocity.is_equal_approx(Vector2(_player.move_speed, 0)),
			"gamepad stick snaps to eight directions")
	_push_stick(Vector2.ZERO)
	await _wait(2)


func _push_stick(amount: Vector2) -> void:
	for axis: int in 2:
		var event := InputEventJoypadMotion.new()
		event.axis = axis as JoyAxis
		event.axis_value = amount[axis]
		Input.parse_input_event(event)
	Input.flush_buffered_events()


## Walk from the start in every direction until something solid stops the hunter.
func _test_walls_and_camera_limits() -> void:
	for direction: String in DIRECTIONS:
		await _place(OPEN_SPOT)
		_hold(DIRECTIONS[direction], true)
		var deepest := 0.0
		var camera_inside := true
		for i in 900:
			await physics_frame
			deepest = maxf(deepest, _overlap_with_walls())
			var view := Rect2(-root.canvas_transform.origin, root.get_visible_rect().size)
			camera_inside = camera_inside and Rect2(_level.camera_area).encloses(view)
		var before := _player.global_position
		await _wait(10)
		_hold(DIRECTIONS[direction], false)
		_check(deepest <= 0.5 and before.distance_to(_player.global_position) < 0.5 and camera_inside,
				"%s: stopped by a wall at %s, camera stays on the map" % [direction, before.round()])


## How many pixels the hunter's feet are inside a solid tile.
func _overlap_with_walls() -> float:
	var walls: TileMapLayer = _level.get_node("Walls")
	var feet := Rect2(_player.global_position + Vector2(-5, -6), Vector2(10, 6))
	var middle := walls.local_to_map(feet.get_center())
	var worst := 0.0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := middle + Vector2i(x, y)
			var data := walls.get_cell_tile_data(cell)
			if data == null or data.get_collision_polygons_count(0) == 0:
				continue
			var points := data.get_collision_polygon_points(0, 0)
			var solid := Rect2(walls.map_to_local(cell) + points[0], points[2] - points[0])
			var shared := feet.intersection(solid)
			worst = maxf(worst, minf(shared.size.x, shared.size.y))
	return worst


func _test_wall_sliding() -> void:
	# Just below the top border wall, pushing up and right.
	await _place(Vector2(300, 24))
	_hold([KEY_W, KEY_D], true)
	await _wait(60)
	_hold([KEY_W, KEY_D], false)
	_check(_player.global_position.x > 350.0, "slides along a wall when pushed diagonally")
	await _wait(2)


## Jitter means the hunter hops back and forth on screen while walking steadily.
func _test_camera_jitter() -> void:
	for direction: String in DIRECTIONS:
		await _place(OPEN_SPOT)
		_hold(DIRECTIONS[direction], true)
		var on_screen: Array[Vector2] = []
		var view: Array[Vector2] = []
		for i in 75:
			await physics_frame
			var sprite: Node2D = _player.get_node("Sprite")
			on_screen.append(root.canvas_transform * sprite.global_position)
			view.append(root.canvas_transform.origin)
		_hold(DIRECTIONS[direction], false)
		await _wait(2)

		var problems := 0
		var step_sizes: Dictionary[float, bool] = {}
		for i in range(1, 75):
			if on_screen[i] != on_screen[i].round() or view[i] != view[i].round():
				problems += 1 # drawn between pixels
			if i < 45:
				continue
			# By now the camera has caught up, so the hunter must hold still on screen.
			if on_screen[i] != on_screen[i - 1]:
				problems += 1
			var step := (view[i] - view[i - 1]).abs()
			step_sizes[maxf(step.x, step.y)] = true
			if direction.contains("-") and step.x != step.y:
				problems += 1 # staircase
		_check(problems == 0, "%s: no camera jitter (pixels per frame: %s)" % [direction, step_sizes.keys()])
