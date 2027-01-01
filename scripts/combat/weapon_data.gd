class_name WeaponData
extends Resource
## A weapon: its two attacks and how fast it is used.

@export var display_name: String = ""
## Speeds up or slows down both attacks without changing their damage.
@export_range(0.25, 3.0, 0.05) var attack_speed: float = 1.0
## Melee weapons can block and parry. Ranged weapons can't.
@export var can_guard: bool = true
@export var light_attack: AttackData
@export var heavy_attack: AttackData
