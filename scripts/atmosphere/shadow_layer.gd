class_name ShadowLayer
extends CanvasGroup
## Draws the long shadows on the ground. A shadow is the picture of a thing, black and laid flat.
##
## Pictures in the group "still_shadow" get a shadow once. Those in "moving_shadow" (the hunter,
## people and monsters) are followed every frame, and also throw a shadow away from nearby fires.

const STILL := &"still_shadow"
const MOVING := &"moving_shadow"
## Where the sun throws the shadow, for each pixel of height.
const SUN_LEAN := Vector2(0.8, 0.3)
const FIRE_REACH := 130.0

@export var silhouette: Material

## The shadows of things that stand still.
var _still: Array[Sprite2D] = []
var _followed: Dictionary[AnimatedSprite2D, Array] = {}


## Call when the level is in place, and again when something in it appeared or disappeared.
func build(level: Node) -> void:
	for shadow in _still:
		shadow.queue_free()
	_still.clear()
	for picture: Sprite2D in get_tree().get_nodes_in_group(STILL):
		if not picture.is_visible_in_tree():
			continue
		var foot := picture.global_position
		_lay_flat(_still_shadow(picture.texture, picture.offset), foot, SUN_LEAN)
		for fire: FireLight in get_tree().get_nodes_in_group(FireLight.GROUP):
			var away := foot - fire.foot()
			if picture.texture.get_width() < 60 and away.length() > 8.0 and away.length() < 95.0:
				var second := _still_shadow(picture.texture, picture.offset)
				second.modulate.a = 0.6 * (1.0 - away.length() / 95.0)
				_lay_flat(second, foot, away.normalized() * 0.8)
	for trees: TileMapLayer in level.find_children("Trees*", "TileMapLayer"):
		for cell in trees.get_used_cells():
			var source := trees.tile_set.get_source(trees.get_cell_source_id(cell)) as TileSetAtlasSource
			var size := source.texture.get_size()
			_lay_flat(_still_shadow(source.texture, Vector2(-size.x / 2.0, -size.y + 2.0)),
					trees.to_global(trees.map_to_local(cell)) + Vector2(0, 7), SUN_LEAN * 0.8)


func _process(_delta: float) -> void:
	for picture: AnimatedSprite2D in get_tree().get_nodes_in_group(MOVING):
		if picture not in _followed:
			_followed[picture] = [_new_shadow(null, Vector2.ZERO), _new_shadow(null, Vector2.ZERO)]
			picture.tree_exiting.connect(_forget.bind(picture))
		_follow(picture, _followed[picture][0], _followed[picture][1])


func _follow(picture: AnimatedSprite2D, from_sun: Sprite2D, from_fire: Sprite2D) -> void:
	# Someone lying on the ground has no long shadow, and someone who isn't there has none at all.
	var standing := is_zero_approx(picture.rotation) and not picture.flip_v and picture.is_visible_in_tree()
	var frame := picture.sprite_frames.get_frame_texture(picture.animation, picture.frame)
	for shadow: Sprite2D in [from_sun, from_fire]:
		shadow.visible = standing
		shadow.texture = frame
		shadow.offset = picture.offset - frame.get_size() / 2.0
		shadow.modulate.a = picture.modulate.a
	var foot := picture.global_position
	_lay_flat(from_sun, foot, SUN_LEAN)

	var nearest: FireLight = null
	for fire: FireLight in get_tree().get_nodes_in_group(FireLight.GROUP):
		if nearest == null or fire.foot().distance_to(foot) < nearest.foot().distance_to(foot):
			nearest = fire
	var away := foot - nearest.foot() if nearest else Vector2(FIRE_REACH, 0)
	from_fire.modulate.a *= 0.85 * clampf(1.0 - away.length() / FIRE_REACH, 0.0, 1.0)
	_lay_flat(from_fire, foot, away.normalized() * (0.7 + away.length() / 120.0))


func _forget(picture: AnimatedSprite2D) -> void:
	for shadow: Sprite2D in _followed[picture]:
		shadow.queue_free()
	_followed.erase(picture)


func _still_shadow(texture: Texture2D, offset: Vector2) -> Sprite2D:
	var shadow := _new_shadow(texture, offset)
	_still.append(shadow)
	return shadow


func _new_shadow(texture: Texture2D, offset: Vector2) -> Sprite2D:
	var shadow := Sprite2D.new()
	# The shape alone is enough, so leave out how light falls on it.
	shadow.texture = (texture as CanvasTexture).diffuse_texture if texture is CanvasTexture else texture
	shadow.centered = false
	shadow.offset = offset
	shadow.material = silhouette
	add_child(shadow)
	return shadow


## Turns "up" in the picture into "away from the light" on the ground.
func _lay_flat(shadow: Sprite2D, foot: Vector2, lean: Vector2) -> void:
	shadow.transform = Transform2D(Vector2.RIGHT, -lean, foot - Vector2(0, 1))
