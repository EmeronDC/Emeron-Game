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

## Somebody the hunter meets again with other numbers. Both share the page of this one.
@export var same_as: EnemyData

@export_group("Numbers")
## What the hunter learns from beating it.
@export var experience: int = 0
@export var max_health: float = 100.0
@export var move_speed: float = 60.0
## The enemy starts chasing at this distance, in pixels.
@export var sight_distance: float = 120.0
## It gives up at this distance.
@export var lose_distance: float = 220.0
## It comes this close and then waits for its chance, in pixels.
@export var stop_distance: float = 20.0
## It steps back when the hunter is closer than this. 0 means never.
@export var retreat_distance: float = 0.0
## Seconds between the end of one attack and the start of the next.
@export var attack_pause: float = 0.5
## How much stagger it takes to stun this enemy.
@export var stagger_limit: float = 100.0
@export var stun_time: float = 2.5
## The first attack whose distances fit is used.
@export var attacks: Array[AttackData] = []

@export_group("Special skills")
## The share of hits it steps aside from, while it is not parried or stunned. 0.85 is 85 percent.
@export_range(0.0, 1.0, 0.05) var evasion: float = 0.0
## How long a shield stays down after a heavy attack, in seconds.
@export var shield_down_time: float = 4.0
