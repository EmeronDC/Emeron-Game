class_name LookData
extends Resource
## One mood of the game, for example evening or night. Change the numbers to change the feel.

@export_group("Light")
## The colour of everything that no light reaches. Darker makes a darker scene.
@export var ambient := Color(0.56, 0.54, 0.72)
## The sun in the evening, the moon at night.
@export var sun := Color(1.0, 0.74, 0.46)
@export_range(0.0, 2.0, 0.01) var sun_strength := 0.68
@export_range(0.0, 1.0, 0.01) var shadows := 0.55
@export_range(0.0, 3.0, 0.01) var fire_light := 1.1

@export_group("Air")
@export_range(0.0, 1.0, 0.01) var mist := 0.3
@export_range(0.0, 1.0, 0.01) var sun_rays := 0.2

@export_group("Camera lens")
## Blur far above and below the hunter, in game pixels.
@export_range(0.0, 6.0, 0.1) var blur := 2.0
@export_range(0.0, 2.0, 0.01) var glow := 0.6
@export_range(0.0, 1.0, 0.01) var dark_corners := 0.4
@export_range(0.5, 1.5, 0.01) var contrast := 1.08
## Colours pushed into the dark and the bright parts. Middle grey changes nothing.
@export var dark_tint := Color(0.49, 0.485, 0.53)
@export var bright_tint := Color(0.54, 0.505, 0.46)
