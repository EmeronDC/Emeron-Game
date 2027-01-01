class_name SwingVisual
extends Node2D
## Draws the blade or bow, the trail and, for enemies, the warning area on the ground.
## Placeholder: real attack animations will replace this. It never affects damage.

@export var blade_color: Color = Color("dfe6ee")
@export var trail_color: Color = Color(1.0, 1.0, 1.0, 0.6)
## Off for animals, which have no blade. They only show the trail.
@export var shows_blade: bool = true
## Show the area that is about to be hit while the attack is being prepared.
@export var show_warning: bool = false
@export var warning_color: Color = Color(0.95, 0.2, 0.15, 0.3)
## Only for fighters who can block.
@export var guard: Guard

@onready var _attacker: WeaponAttack = get_parent()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if guard and guard.raised:
		_draw_guard()
		return
	if _attacker.phase == WeaponAttack.Phase.NONE:
		return
	if _attacker.attack.is_ranged():
		_draw_bow()
		return
	var half := deg_to_rad(_attacker.attack.arc_degrees) / 2.0
	var middle := _attacker.direction.angle()
	var start := middle - half
	var progress := _attacker.progress()
	match _attacker.phase:
		WeaponAttack.Phase.WINDUP:
			if show_warning:
				_draw_warning(progress)
			_draw_blade(start - 0.5 * progress, 0.75)
		WeaponAttack.Phase.ACTIVE:
			var now := lerpf(start, middle + half, progress)
			_draw_trail(start, now, trail_color)
			_draw_blade(now, 1.0)
		WeaponAttack.Phase.RECOVERY:
			var faded := trail_color
			faded.a *= maxf(0.0, 1.0 - progress * 3.0)
			_draw_trail(start, middle + half, faded)
			_draw_blade(middle + half, 0.75)


## The blade is held across the body. It shines while a hit would be parried.
func _draw_guard() -> void:
	var forward := _attacker.direction
	var middle := forward * 9.0
	var side := forward.orthogonal() * 10.0
	draw_line(middle - side, middle + side, Color("2a2a33"), 4.0)
	draw_line(middle - side * 0.9, middle + side * 0.9,
			Color("fff2a0") if guard.is_parrying() else blade_color, 2.0)
	if guard.is_parrying():
		draw_arc(Vector2.ZERO, 15.0, forward.angle() - 1.1, forward.angle() + 1.1, 12, Color("fff2a0"), 1.0)


func _draw_bow() -> void:
	var forward := _attacker.direction
	var side := forward.orthogonal() * 9.0
	var grip := forward * 10.0
	var pull := _attacker.progress() if _attacker.phase == WeaponAttack.Phase.WINDUP else 0.0
	var hand := forward * lerpf(6.0, 0.0, pull)
	var wood := PackedVector2Array([forward * 5.0 - side, grip - side * 0.6, grip,
			grip + side * 0.6, forward * 5.0 + side])
	draw_polyline(wood, Color("2a2a33"), 4.0)
	draw_polyline(wood, Color("a8743c"), 2.0)
	draw_polyline(PackedVector2Array([wood[0], hand, wood[4]]), Color("e8dcc0"), 1.0)
	if _attacker.phase == WeaponAttack.Phase.WINDUP:
		draw_line(hand, hand + forward * 13.0, blade_color, 1.0)


func _draw_blade(angle: float, length: float) -> void:
	if not shows_blade:
		return
	var along := Vector2.from_angle(angle)
	var tip := along * _attacker.attack.reach * length
	draw_line(along * 5.0, tip, Color("2a2a33"), 4.0)
	draw_line(along * 6.0, tip - along, blade_color, 2.0)


func _draw_trail(from: float, to: float, color: Color) -> void:
	if to - from < 0.05 or color.a <= 0.0:
		return
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 13:
		var spoke := Vector2.from_angle(lerpf(from, to, i / 12.0))
		outer.append(spoke * _attacker.attack.reach)
		# Thin at the start of the swing and wide near the blade.
		inner.append(spoke * _attacker.attack.reach * lerpf(0.95, 0.5, i / 12.0))
	inner.reverse()
	draw_colored_polygon(outer + inner, color)


## The faint area is where the attack will land. The stronger area grows, and the
## attack strikes when the two are the same size.
func _draw_warning(progress: float) -> void:
	for size: float in [1.0, maxf(progress, 0.05)]:
		var shape := _attacker.swing_shape()
		var lunge := _attacker.direction * _attacker.attack.lunge_distance()
		for i in shape.size():
			shape[i] *= size
		if lunge != Vector2.ZERO:
			# Stretch the slice forward along the path of the lunge.
			for i in range(1, shape.size()):
				shape[i] += lunge * size
		draw_colored_polygon(shape, warning_color)
