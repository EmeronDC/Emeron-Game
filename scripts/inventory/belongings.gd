class_name Belongings
extends Node
## What the hunter owns and wears. An item only helps while it is worn.

signal changed

var coins: int = 0
## Everything owned, worn or not.
var items: Array[ItemData] = []
## What he gets without wearing anything, from his attributes.
var extra_health: float = 0.0
var extra_stamina: float = 0.0
## What is worn, by place.
var worn: Dictionary[ItemData.Slot, ItemData] = {}

@onready var _health: Health = get_node("../Health")
@onready var _stamina: Stamina = get_node("../Stamina")
@onready var _bare_health: float = _health.maximum
@onready var _bare_stamina: float = _stamina.maximum


func add_coins(amount: int) -> void:
	coins += amount
	changed.emit()


func add_item(item: ItemData) -> void:
	items.append(item)
	changed.emit()


## Puts an owned item on. What was worn in that place goes back to the bag.
func wear(item: ItemData) -> void:
	if item in items:
		worn[item.slot] = item
		update_bonuses()


func take_off(slot: ItemData.Slot) -> void:
	if worn.erase(slot):
		update_bonuses()


func is_worn(item: ItemData) -> bool:
	return worn.get(item.slot) == item


func update_bonuses() -> void:
	var health := _bare_health + extra_health
	var stamina := _bare_stamina + extra_stamina
	for item: ItemData in worn.values():
		health += item.health_bonus
		stamina += item.stamina_bonus
	_health.set_maximum(health)
	_stamina.set_maximum(stamina)
	changed.emit()
