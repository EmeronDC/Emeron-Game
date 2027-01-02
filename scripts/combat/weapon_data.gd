class_name WeaponData
extends Resource
## A weapon: its two attacks and how fast it is used.

@export var display_name: String = ""
@export_multiline var description: String = ""
## Off for weapons that are planned but not built yet. They can be seen, not chosen.
@export var available: bool = true
## Speeds up or slows down both attacks without changing their damage.
@export_range(0.25, 3.0, 0.05) var attack_speed: float = 1.0
## Melee weapons can block and parry. Ranged weapons can't.
@export var can_guard: bool = true
## How it is held up to block. Empty for the sword.
@export var guard_drawings: ActionDrawings
@export var light_attack: AttackData
@export var heavy_attack: AttackData
## Released with a full green bar.
@export var spectral_attack: AttackData
