class_name Atmosphere
extends Node2D
## Light, shadows, mist and the camera lens. It changes only how the level looks, never the game.
## The two moods are files in resources/looks/. The DayClock in the main scene says which one it is time for.

@export var day: LookData
@export var night: LookData
## The area the mist covers, in pixels.
@export var area: Rect2 = Rect2(0, 0, 1440, 720)
## Strength of every fire here. Lower it where many fires burn close together.
@export_range(0.0, 1.5, 0.05) var fire_factor: float = 1.0

## What is on the screen now, between two looks while changing.
var _now: Dictionary[String, Variant] = {}
var _change: Tween
## The mood that is showing, or fading in.
var look: LookData

@onready var _ambient: CanvasModulate = $Ambient
@onready var _sun: DirectionalLight2D = $Sun
@onready var _shadows: ShadowLayer = $Shadows
@onready var _low_mist: Polygon2D = $LowMist
@onready var _high_mist: Polygon2D = $HighMist
@onready var _dust: CPUParticles2D = $Dust
@onready var _lens: ShaderMaterial = ($Lens/Glass as ColorRect).material


func _ready() -> void:
	for mist: Polygon2D in [_low_mist, _high_mist]:
		mist.position = area.position
		mist.scale = area.size / 256.0
		(mist.material as ShaderMaterial).set_shader_parameter("tiles", area.size / Vector2(350, 220))
	_dust.position = area.get_center()
	_dust.emission_rect_extents = area.size / 2.0
	look = day
	_now = _values(look)
	_show()
	# Wait until the whole level is there.
	_shadows.build.call_deferred(get_parent())


func _process(_delta: float) -> void:
	var fires := get_tree().get_nodes_in_group(FireLight.GROUP)
	for fire: FireLight in fires:
		fire.strength = _now.fire_light * fire_factor
	var hunter := get_tree().get_first_node_in_group(&"hunter") as Node2D
	if hunter == null:
		return
	RenderingServer.global_shader_parameter_set(&"hunter_position", hunter.global_position)
	var on_screen := get_viewport().canvas_transform * (hunter.global_position - Vector2(0, 12))
	_lens.set_shader_parameter("focus", clampf(on_screen.y / get_viewport_rect().size.y, 0.35, 0.65))


## Call when something in the level appeared or disappeared.
func redo_shadows() -> void:
	_shadows.build(get_parent())


## Called when the night begins or ends. Dusk and dawn take this many real seconds.
func set_night(is_night: bool, seconds: float = 60.0) -> void:
	change_look(night if is_night else day, seconds)


## Fade to another mood. With 0 seconds it changes at once.
func change_look(to: LookData, seconds: float = 5.0) -> void:
	if to == null or to == look:
		return
	look = to
	if _change:
		_change.kill()
	var goal := _values(to)
	if seconds <= 0.0:
		_now = goal
		_show()
		return
	var from := _now.duplicate()
	_change = create_tween()
	_change.tween_method(func(progress: float) -> void:
		for key in goal:
			_now[key] = lerp(from[key], goal[key], progress)
		_show(), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _values(from: LookData) -> Dictionary[String, Variant]:
	var values: Dictionary[String, Variant] = {}
	for property in from.get_script().get_script_property_list():
		if property.usage & PROPERTY_USAGE_STORAGE:
			values[property.name] = from.get(property.name)
	return values


func _show() -> void:
	_ambient.color = _now.ambient
	_sun.color = _now.sun
	_sun.energy = _now.sun_strength
	(_shadows.material as ShaderMaterial).set_shader_parameter("strength", _now.shadows)
	(_low_mist.material as ShaderMaterial).set_shader_parameter("strength", _now.mist)
	(_high_mist.material as ShaderMaterial).set_shader_parameter("strength", _now.mist * 0.5)
	for key: String in ["blur", "glow", "sun_rays", "dark_corners", "contrast", "dark_tint", "bright_tint"]:
		_lens.set_shader_parameter(key, _now[key])
