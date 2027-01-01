class_name EnemyData
extends Resource
## The numbers that describe one kind of enemy.

@export var display_name: String = ""
@export_group("Glossary")
## Shown once the hunter has seen it.
@export_multiline var description: String = ""
## Shown once the hunter has beaten one.
@export_multiline var advice: String = ""
## The picture in the glossary.
@export var portrait: Texture2D

@export_group("Numbers")
@export var max_health: float = 100.0
@export var move_speed: float = 60.0
## The enemy starts chasing at this distance, in pixels.
@export var sight_distance: float = 120.0
## It gives up at this distance.
@export var lose_distance: float = 220.0
## Seconds between the end of one attack and the start of the next.
@export var attack_pause: float = 0.5
## How much stagger it takes to stun this enemy.
@export var stagger_limit: float = 100.0
@export var stun_time: float = 2.5
## The first attack whose distances fit is used.
@export var attacks: Array[AttackData] = []
