class_name Hud
extends CanvasLayer
## The hunter's bars, the controls reminder and the message at the end of a fight.
## It only listens and never changes the fight.

@onready var _health_bar: StatBar = $HealthBar
@onready var _stamina_bar: StatBar = $StaminaBar
@onready var _weapon: Label = $Weapon
@onready var _time: Label = $Time
@onready var _controls: Label = $Controls
@onready var _result: Control = $Result
@onready var _title: Label = $Result/Title
@onready var _hint: Label = $Result/Again


func watch(player: Player) -> void:
	player.health.changed.connect(_health_bar.show_value)
	player.stamina.changed.connect(_stamina_bar.show_value)
	player.stamina.refused.connect(_stamina_bar.alert)
	player.weapon_changed.connect(_show_weapon)
	_show_weapon(player.weapon if player.armed else null)


func _show_weapon(weapon: WeaponData) -> void:
	_weapon.text = weapon.display_name if weapon else "No weapon"
	_controls.visible = weapon != null


## Morning, afternoon or night.
func show_time(part: String) -> void:
	_time.text = part


func show_result(text: String, color: Color, hint: String = "Press R to fight again") -> void:
	_hint.text = hint
	_title.text = text
	_title.add_theme_color_override("font_color", color)
	_result.show()


func hide_result() -> void:
	_result.hide()
