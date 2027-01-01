class_name NearLeaves
extends CanvasLayer
## Trees right in front of the camera: dark, blurred, and sliding past faster than the ground.
## The eye reads that as depth. They fade away before they can hide the action.

## How much faster than the ground they move.
@export var speed: float = 1.35
@export var blur: Shader
@export var pictures: Array[Texture2D] = []
## Places in the level, in pixels. They appear when the place is near the bottom of the screen.
@export var spots: PackedVector2Array = []

var _trees: Array[Sprite2D] = []


func _ready() -> void:
	for i in spots.size():
		var tree := Sprite2D.new()
		tree.texture = pictures[i % pictures.size()]
		tree.scale = Vector2.ONE * 1.8
		var soft := ShaderMaterial.new()
		soft.shader = blur
		soft.set_shader_parameter("leaves", tree.texture)
		tree.material = soft
		add_child(tree)
		_trees.append(tree)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var middle := camera.get_screen_center_position()
	for i in _trees.size():
		_trees[i].position = (spots[i] - middle) * speed + Vector2(240, 135)
		_trees[i].modulate.a = smoothstep(195.0, 245.0, _trees[i].position.y)
		_trees[i].visible = _trees[i].modulate.a > 0.0 and _trees[i].position.y < 400.0
