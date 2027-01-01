class_name BossBar
extends Control
## The name and the health of a general, large at the bottom of the screen.

var _boss: General

@onready var _name: Label = $Name
@onready var _health: StatBar = $Health
@onready var _marks: Control = $Marks


func _ready() -> void:
	_marks.draw.connect(_draw_marks)


func watch(boss: General) -> void:
	_boss = boss
	_name.text = boss.data.display_name
	_health.show_value(boss.health.value, boss.health.maximum)
	boss.health.changed.connect(_health.show_value)
	show()


func _process(_delta: float) -> void:
	# He may also disappear when the hunter dies and the fight begins again.
	if visible and (not is_instance_valid(_boss) or _boss.is_queued_for_deletion() or _boss.health.is_dead()):
		hide()


## Thin lines where a new phase begins.
func _draw_marks() -> void:
	for share in General.PHASES:
		_marks.draw_rect(Rect2(roundf(_marks.size.x * share), 1, 1, _marks.size.y - 2), Color("1b1d26"))
