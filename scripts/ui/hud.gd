class_name Hud
extends CanvasLayer
## The hunter's bars, the controls reminder and the message at the end of a fight.
## It only listens and never changes the fight.

## The same for the pictures of The Avenger.
const SHAPE_ROOM := 19.0
## How far the words under the bars move down for the green bar, in pixels.
const POWER_ROOM := 9.0

@onready var _health_bar: StatBar = $HealthBar
@onready var _stamina_bar: StatBar = $StaminaBar
@onready var _spectral_bar: StatBar = $SpectralBar
@onready var _power_hint: Label = $PowerHint
@onready var _weapon: Label = $Weapon
@onready var _time: Label = $Time
@onready var _shapes: ShapeRow = $Shapes
@onready var _level: Label = $Level
@onready var _experience_bar: StatBar = $ExperienceBar
@onready var _keys: Label = $Keys
@onready var _controls: Label = $Controls
@onready var _boss: BossBar = $Boss
@onready var _result: Control = $Result
@onready var _title: Label = $Result/Title
@onready var _hint: Label = $Result/Again


func watch(player: Player) -> void:
	player.health.changed.connect(_health_bar.show_value)
	player.stamina.changed.connect(_stamina_bar.show_value)
	player.stamina.refused.connect(_stamina_bar.alert)
	player.weapon_changed.connect(_show_weapon)
	player.weapon_changed.connect(_show_shape.bind(player))
	player.spectral.unlocked.connect(_make_room_for_power)
	player.spectral.changed.connect(_show_power)
	player.spectral.refused.connect(_spectral_bar.alert)
	player.progress.unlocked.connect(_show_progress.bind(player.progress))
	player.progress.changed.connect(_show_progress.bind(player.progress))
	_show_weapon(player.weapon if player.armed else null)


func _show_weapon(weapon: WeaponData) -> void:
	_weapon.text = weapon.display_name if weapon else "No weapon"
	_controls.visible = weapon != null


func _show_shape(weapon: WeaponData, player: Player) -> void:
	if not player.has_avenger:
		return
	_weapon.text = "The Avenger: %s" % weapon.display_name.to_lower()
	if not _shapes.visible:
		_weapon.size.x = 200.0
		_shapes.position.y = _weapon.position.y + 16.0
		for below: Control in [_time, _level, _experience_bar]:
			below.position.y += SHAPE_ROOM
		_controls.text = _controls.text.replace("Q: sword or bow", "Q or 1 to 6: new shape")
	_shapes.show_shape(player.avenger_shapes.find(weapon))


func _show_progress(progress: Progress) -> void:
	if not progress.is_unlocked:
		return
	var free := progress.attribute_points() + progress.skill_points()
	_level.text = "Level %d" % progress.level() + (", new points: T" if free > 0 else "")
	_level.show()
	_experience_bar.show()
	_experience_bar.show_value(progress.way_to_next(), 1.0)
	_keys.text = "T: skills   I: gear   G: glossary   Esc: pause"


## The green bar appears once the hunter has the power of the crystal.
func _make_room_for_power() -> void:
	if _spectral_bar.visible:
		return
	_spectral_bar.show()
	_weapon.position.y += POWER_ROOM
	_time.position.y += POWER_ROOM


func _show_power(value: float, maximum: float) -> void:
	_spectral_bar.show_value(value, maximum)
	_power_hint.visible = value >= maximum


## A general has his bar at the bottom of the screen.
func show_boss(boss: General) -> void:
	_boss.watch(boss)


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
