class_name Lighthouse
extends Node2D
## The lighthouse of the Grey Coast: its lamp, the beam that goes round, and the fog bell.

const GROUP := &"lighthouse"
## Where the lamp is, and how far the beam reaches over the flat ground.
const LAMP := Vector2(0, -162)
const REACH := Vector2(520, 330)
const TURN_SPEED := 0.9
const HALF_WIDTH := 0.13

## It is lit from the start and stays so.
@export var always_lit: bool = false

var is_lit: bool = false

var _angle: float = 0.6
var _until_bell: float = 0.0

@onready var _beam: Polygon2D = $Beam


func _ready() -> void:
	add_to_group(GROUP)
	if always_lit:
		_set_lit(true)


func light_up() -> void:
	if not is_visible_in_tree():
		return
	_set_lit(true)
	_until_bell = 0.0


func go_dark() -> void:
	if not always_lit:
		_set_lit(false)


func _set_lit(lit: bool) -> void:
	is_lit = lit
	for part: Node2D in [$Lamp, _beam, $Light]:
		part.visible = lit


func _process(delta: float) -> void:
	if not is_lit:
		return
	_angle = fposmod(_angle + delta * TURN_SPEED, TAU)
	var left := Vector2.from_angle(_angle - HALF_WIDTH) * REACH
	var right := Vector2.from_angle(_angle + HALF_WIDTH) * REACH
	_beam.polygon = PackedVector2Array([LAMP, left, right])
	_beam.vertex_colors = PackedColorArray([Color(1, 0.94, 0.7, 0.15), Color(1, 0.9, 0.6, 0.06), Color(1, 0.9, 0.6, 0.06)])
	if always_lit:
		return
	# While the general is there, Tamsin rings the bell.
	_until_bell -= delta
	if _until_bell <= 0.0:
		_until_bell = 2.2
		($Bell as AudioStreamPlayer).play()
