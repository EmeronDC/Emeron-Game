class_name GroundCracks
extends Node2D
## Glowing cracks where a heavy blow has hit the ground. They only show what has happened and never hurt anybody.

const TIME := 1.1
const LINES := 7

var _age: float = 0.0
var _cracks: Array[PackedVector2Array] = []
var _color: Color


func begin(place: Vector2, direction: Vector2, attack: AttackData) -> void:
	global_position = place.round()
	z_index = -1
	_color = attack.light
	var half := deg_to_rad(attack.arc_degrees) / 2.0
	for i in LINES:
		var angle := direction.angle() + lerpf(-half, half, (i + 0.5) / LINES)
		var crack := PackedVector2Array()
		var far := 14.0
		while far < attack.reach * randf_range(0.8, 1.0):
			crack.append(Vector2.from_angle(angle + randf_range(-0.09, 0.09)) * far)
			far += randf_range(8.0, 15.0)
		if crack.size() > 1:
			_cracks.append(crack)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= TIME:
		queue_free()


func _draw() -> void:
	var left := 1.0 - _age / TIME
	for crack in _cracks:
		draw_polyline(crack, Color(0.06, 0.03, 0.08, minf(left * 2.0, 0.8)), 4.0)
		draw_polyline(crack, Color(_color.darkened(0.25), left), 2.0)
		draw_polyline(crack, Color(_color.lightened(0.35), left * left), 1.0)
