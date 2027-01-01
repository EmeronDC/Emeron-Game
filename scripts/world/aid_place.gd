class_name AidPlace
extends Marker2D
## An important place where friends sometimes come to help. Each time a fight begins here, it is
## decided by chance. The quest shows this place once the hunter has such friends.

const GROUP := &"aid_place"
## How long it must be quiet before a fight counts as a new one, in seconds.
const QUIET_TIME := 6.0

## How often they come: 0 is never, 1 is always.
@export_range(0.0, 1.0, 0.05) var chance: float = 0.4
## How far from here the fight may be, in pixels.
@export var radius: float = 220.0
## Where they come from, seen from here.
@export var from: Vector2 = Vector2(-260, 0)
@export var friends: Array[NodePath] = []

## The main scene sets this.
var hunter: Player

var _quiet: float = QUIET_TIME

@onready var _horn: AudioStreamPlayer = $Horn


func _ready() -> void:
	add_to_group(GROUP)
	for path in friends:
		var friend := get_node(path) as RoamingAlly
		friend.visible = false
		friend.process_mode = Node.PROCESS_MODE_DISABLED


func _physics_process(delta: float) -> void:
	_quiet += delta
	if hunter == null or not _is_fight_here():
		return
	if _quiet >= QUIET_TIME and randf() < chance:
		_send_friends()
	_quiet = 0.0


func _is_fight_here() -> bool:
	if hunter.health.is_dead() or hunter.global_position.distance_to(global_position) > radius:
		return false
	for monster: Enemy in get_tree().get_nodes_in_group(Glossary.MONSTERS):
		if (monster.target and monster.state != Enemy.State.WAIT and not monster.health.is_dead()
				and monster.global_position.distance_to(global_position) <= radius):
			return true
	return false


func _send_friends() -> void:
	for path in friends:
		var friend := get_node(path) as RoamingAlly
		if friend.visible:
			return # They are still on their way from another place.
		friend.leader = hunter
		friend.come_to_help(global_position + from, global_position)
	_horn.play()
