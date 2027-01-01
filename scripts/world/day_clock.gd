class_name DayClock
extends Node
## The time of day. It decides whether the world looks like day or night, also during story
## scenes. It stands still while the game is paused, for example during a talk.

signal night_changed(is_night: bool)
signal part_changed(part: String)

## Real minutes that a whole day and night take together. With 24, one minute is one hour.
@export_range(1.0, 120.0, 1.0) var minutes_per_day: float = 24.0
## The time when a new game starts, in hours. 15 is three in the afternoon.
@export_range(0.0, 23.9, 0.1) var hour: float = 15.0
@export_range(0.0, 12.0, 0.5) var sunrise: float = 6.0
@export_range(12.0, 24.0, 0.5) var sunset: float = 20.0

var _was_night: bool = false
var _last_part: String = ""


func _ready() -> void:
	_was_night = is_night()
	_last_part = part()


func _process(delta: float) -> void:
	hour = fposmod(hour + delta * 24.0 / (minutes_per_day * 60.0), 24.0)
	if is_night() != _was_night:
		_was_night = is_night()
		night_changed.emit(_was_night)
	if part() != _last_part:
		_last_part = part()
		part_changed.emit(_last_part)


func is_night() -> bool:
	return hour < sunrise or hour >= sunset


## The word shown on the screen.
func part() -> String:
	if is_night():
		return "Night"
	return "Morning" if hour < 12.0 else "Afternoon"
