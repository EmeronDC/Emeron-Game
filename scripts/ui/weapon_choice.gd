class_name WeaponChoice
extends CanvasLayer
## Asks for one melee and one ranged weapon. Weapons that are not built yet are grey.

signal _taken

## What was chosen last.
var melee: WeaponData
var ranged: WeaponData

@onready var _melee_list: VBoxContainer = $Panel/Melee
@onready var _ranged_list: VBoxContainer = $Panel/Ranged
@onready var _about: Label = $Panel/About
@onready var _take: GameButton = $Panel/Take


func _ready() -> void:
	hide()
	_take.pressed.connect(func() -> void: _taken.emit())


## Use it with await. Afterwards melee and ranged hold the choice.
func choose(melee_weapons: Array[WeaponData], ranged_weapons: Array[WeaponData]) -> void:
	melee = null
	ranged = null
	_fill(_melee_list, melee_weapons, func(weapon: WeaponData) -> void: melee = weapon)
	_fill(_ranged_list, ranged_weapons, func(weapon: WeaponData) -> void: ranged = weapon)
	_about.text = "Choose one weapon from each side."
	_take.disabled = true
	get_tree().paused = true
	show()
	_focus_first()
	await _taken
	hide()
	get_tree().paused = false


func _fill(list: VBoxContainer, weapons: Array[WeaponData], choose_one: Callable) -> void:
	for row in list.get_children():
		list.remove_child(row)
		row.queue_free()
	var group := ButtonGroup.new()
	for weapon in weapons:
		var row := GameButton.make(weapon.display_name if weapon.available else weapon.display_name + " (coming later)")
		row.toggle_mode = true
		row.button_group = group
		row.disabled = not weapon.available
		row.mouse_entered.connect(_explain.bind(weapon))
		row.focus_entered.connect(_explain.bind(weapon))
		row.pressed.connect(func() -> void:
			choose_one.call(weapon)
			_take.disabled = melee == null or ranged == null)
		list.add_child(row)


func _explain(weapon: WeaponData) -> void:
	_about.text = "%s: %s" % [weapon.display_name, weapon.description]


func _focus_first() -> void:
	for row: Button in _melee_list.get_children():
		if not row.disabled:
			row.grab_focus()
			return
