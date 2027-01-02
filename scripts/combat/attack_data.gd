class_name AttackData
extends Resource
## The numbers that describe one attack. Edit them in the files under resources/.

@export_group("Effect")
@export var damage: float = 10.0
@export var stamina_cost: float = 0.0
## How hard the target is pushed back, in pixels per second.
@export var knockback: float = 80.0
## How much this fills the target's stagger bar. A full bar means a stun.
@export var stagger: float = 0.0
## How long the target is interrupted, in seconds. 0 means it keeps doing what it was doing.
@export var flinch_time: float = 0.0
## How heavy it feels on a raised guard: a block costs this many times the usual stamina.
@export var guard_weight: float = 1.0
## Knocks a raised shield aside. For heavy attacks with a melee weapon.
@export var breaks_shields: bool = false
## Both fighters freeze for this long when the attack lands. It makes a hit feel solid.
@export var hit_stop: float = 0.05

## Nobody can block or parry this. It has to be dodged. Its warning on the ground is orange, not red.
@export var must_be_dodged: bool = false
## Above 0, this many fires break out of the ground near the target when the attack strikes.
@export var fires: int = 0

## Cracks that break open in the ground where it strikes. Only a picture.
@export var breaks_ground: bool = false

@export_group("Timing in seconds")
## Preparing the attack. For an enemy this is the warning the player can react to.
@export var windup: float = 0.1
## The time during which the blade can hit.
@export var active: float = 0.1
## The pause afterwards, when the attacker is open.
@export var recovery: float = 0.2

@export_group("Shape and movement")
## How far the blade reaches, in pixels. One tile is 16 pixels.
@export var reach: float = 28.0
## Whoever is closer than this is not hit: the point of a long spear goes past him. 0 for everything else.
@export var inner_reach: float = 0.0
## How wide the swing is. Keep it at 180 or below.
@export_range(10.0, 180.0, 5.0) var arc_degrees: float = 110.0
## Walking speed while attacking. 1 is normal speed, 0 stands still.
@export_range(0.0, 1.0, 0.05) var move_factor: float = 0.3
## Forward speed while the blade is active, in pixels per second.
@export var lunge_speed: float = 0.0

@export_group("Arrow")
## Above 0, the attack shoots an arrow at this speed instead of swinging a blade.
@export var arrow_speed: float = 0.0
## How far the arrow flies, in pixels.
@export var arrow_range: float = 200.0
## This many arrows leave at once, side by side in a fan. With 360 degrees they fly in all directions.
@export var fan: int = 1
@export_range(0.0, 360.0, 5.0) var fan_degrees: float = 0.0
## An arrow flies on this many times after it meets a wall. The line on the ground shows where.
@export var bounces: int = 0
## Something else that flies instead of an arrow, for example a knife. It turns in the air.
@export var missile: Texture2D

@export_group("Spectral power")
## Comes from the crystal. It can't be dodged by an assassin, and it doesn't fill the green bar.
@export var is_spectral: bool = false
## The colour of the light around its arrows. Green belongs to the hunter.
@export var light: Color = Color(0.3, 1.0, 0.55)
## The blade goes round in full circles this many times. 0 is a normal swing. It hits everybody once.
@export var turns: int = 0
## The arrow flies on through everybody it hits.
@export var pierces: bool = false
## Above 0, this many arrows fly into the air one after the other, and each finds an enemy by itself.
## They look for enemies within the range of the arrow.
@export var volley: int = 0
## With many enemies there are more arrows, so that each enemy gets at least this many.
@export var volley_each: int = 2

@export_group("Pictures")
## How it looks. The pictures stretch to fit the timing above, never the other way round.
@export var drawings: ActionDrawings

@export_group("When an enemy uses it")
## The enemy picks this attack when the player is between these distances, in pixels.
@export var min_distance: float = 0.0
@export var max_distance: float = 26.0


## How far the attacker slides forward during the attack.
func lunge_distance() -> float:
	return lunge_speed * active


## Where the arrows of one shot fly to.
func arrow_directions(middle: Vector2) -> PackedVector2Array:
	var ways := PackedVector2Array()
	var step := deg_to_rad(fan_degrees) / (fan if fan_degrees >= 360.0 else maxi(fan - 1, 1))
	for i in fan:
		ways.append(middle.rotated(step * (i - (fan - 1) / 2.0)))
	return ways


func spins() -> bool:
	return turns > 0


func is_ranged() -> bool:
	return arrow_speed > 0.0
