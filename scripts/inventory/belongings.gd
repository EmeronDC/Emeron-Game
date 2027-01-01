class_name Belongings
extends Node
## What the hunter owns: coins and special items.
##
## Placeholder for the real inventory. There are no equipment slots yet, so an item
## works from the moment it is received.

signal changed

var coins: int = 0
var items: Array[ItemData] = []

@onready var _health: Health = get_node("../Health")


func add_coins(amount: int) -> void:
	coins += amount
	changed.emit()


func add_item(item: ItemData) -> void:
	items.append(item)
	_health.raise_maximum(item.health_bonus)
	changed.emit()
