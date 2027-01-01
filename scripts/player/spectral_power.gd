class_name SpectralPower
extends Node
## The green bar. It fills while the hunter fights. When it is full, he can release the power of the
## weapon in his hand, and the bar starts again at zero. He has it only after touching the crystal.

signal changed(value: float, maximum: float)
signal unlocked
signal filled
signal released(weapon: WeaponData)
## The key was pressed too early.
signal refused
## He was about to release it, but a scene in the story stops him.
signal held_back

@export var maximum: float = 100.0

@export_group("What fills it")
## For each point of damage that he deals.
@export var per_damage: float = 0.45
@export var parry: float = 18.0
@export var block: float = 6.0
## An attack that went through him during a dodge.
@export var dodge: float = 10.0
@export var being_hit: float = 8.0

var value: float = 0.0
## How fast it fills. 1 is normal.
var filling: float = 1.0
var is_unlocked: bool = false
## The next time he wants to release the full power, it stays in him.
var stays_in: bool = false


func unlock() -> void:
	is_unlocked = true
	value = 0.0
	unlocked.emit()
	changed.emit(value, maximum)


func is_full() -> bool:
	return is_unlocked and value >= maximum


func gain(amount: float) -> void:
	if not is_unlocked or is_full():
		return
	value = minf(value + amount * filling, maximum)
	changed.emit(value, maximum)
	if is_full():
		filled.emit()


func fill() -> void:
	gain(maximum)


## Uses up the whole bar. Returns false when it is not full yet.
func try_release(weapon: WeaponData) -> bool:
	if not is_full():
		if is_unlocked:
			refused.emit()
		return false
	if stays_in:
		stays_in = false
		held_back.emit()
		return false
	value = 0.0
	changed.emit(value, maximum)
	released.emit(weapon)
	return true
