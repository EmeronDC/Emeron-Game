class_name Level
extends Node2D
## Settings that every map provides.

## The name that quest steps use for this map.
@export var id: StringName = &""
## The area the camera may show, in pixels.
@export var camera_area: Rect2i = Rect2i(0, 0, 960, 640)
## How wide the edge is that nobody can walk into, in pixels. It closes the gaps between
## the trees at the edge of the map.
@export var closed_edge: float = 0.0

## Large maps with several ways in: after dying, he wakes up where he came in.
@export var is_open_map: bool = false


func _ready() -> void:
	if closed_edge > 0.0:
		_close_edge()


func _close_edge() -> void:
	var inside := Rect2(camera_area).grow(-closed_edge)
	var walls := StaticBody2D.new()
	walls.name = "ClosedEdge"
	walls.collision_mask = 0
	# A wall without end on each side, facing inwards.
	for side: Array in [[Vector2.RIGHT, inside.position], [Vector2.DOWN, inside.position],
			[Vector2.LEFT, inside.end], [Vector2.UP, inside.end]]:
		var line := WorldBoundaryShape2D.new()
		line.normal = side[0]
		line.distance = (side[0] as Vector2).dot(side[1])
		var shape := CollisionShape2D.new()
		shape.shape = line
		walls.add_child(shape)
	add_child(walls)
