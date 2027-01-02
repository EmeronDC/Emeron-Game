class_name Skirmish
extends Node2D
## Two people of the two armies who fight each other at the edge of a battle. Nobody else can touch them, and neither of
## them ever wins: they are part of the picture.

## Pictures of an attack per second.
const SPEED := 11.0
## How far each of them stands from the middle, in pixels.
const APART := 15.0
## How often a blow can be heard: 1 is always.
const LOUD := 0.25

## The one on the left strikes to the right, the other one to the left.
@export var left: ActionDrawings
@export var right: ActionDrawings

var _fighters: Array[Sprite2D] = []
var _times: Array[float] = []
var _sound: AudioStreamPlayer2D


func _ready() -> void:
	for side in 2:
		var drawings := left if side == 0 else right
		var fighter := Sprite2D.new()
		fighter.texture = drawings.picture
		fighter.region_enabled = true
		fighter.position = Vector2(-APART if side == 0 else APART, 0)
		fighter.offset = Vector2(0, -12)
		add_child(fighter)
		_fighters.append(fighter)
		_times.append(randf_range(-1.5, 0.0))
		_show(side)
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = preload("res://audio/placeholder_block.wav")
	_sound.volume_db = -20.0
	_sound.max_distance = 420.0
	add_child(_sound)


func _process(delta: float) -> void:
	for side in 2:
		var drawings := left if side == 0 else right
		var before := _times[side]
		_times[side] += delta
		var strikes_at := drawings.prepare / SPEED
		if before < strikes_at and _times[side] >= strikes_at and randf() < LOUD:
			_sound.pitch_scale = randf_range(0.8, 1.3)
			_sound.play()
		if _times[side] * SPEED >= _moments(drawings):
			_times[side] = -randf_range(0.3, 1.6)
		_show(side)


func _show(side: int) -> void:
	var drawings := left if side == 0 else right
	var moment := clampi(int(maxf(_times[side], 0.0) * SPEED), 0, _moments(drawings) - 1)
	var row := 0 if side == 0 else drawings.directions / 2
	_fighters[side].region_rect = drawings.region(row, moment * drawings.walk_steps)


func _moments(drawings: ActionDrawings) -> int:
	return drawings.prepare + drawings.strike + drawings.recover
