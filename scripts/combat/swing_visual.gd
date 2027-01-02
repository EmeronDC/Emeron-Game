class_name SwingVisual
extends Node2D
## Draws the warning area on the ground when an enemy is about to strike. It never affects damage.
## For attacks without pictures, such as a bite, it also draws the trail.

@export var blade_color: Color = Color("dfe6ee")
@export var trail_color: Color = Color(1.0, 1.0, 1.0, 0.6)
## Off for animals, which have no blade. They only show the trail.
@export var shows_blade: bool = true
## Show the area that is about to be hit while the attack is being prepared.
@export var show_warning: bool = false
@export var warning_color: Color = Color(0.95, 0.2, 0.15, 0.3)

## For attacks that can only be dodged.
@export var dodge_color: Color = Color(1.0, 0.62, 0.1, 0.42)

@onready var _attacker: WeaponAttack = get_parent()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _attacker.phase == WeaponAttack.Phase.NONE:
		return
	var half := deg_to_rad(_attacker.attack.arc_degrees) / 2.0
	var middle := _attacker.direction.angle()
	var start := middle - half
	var progress := _attacker.progress()
	var has_pictures := _attacker.attack.drawings != null
	match _attacker.phase:
		WeaponAttack.Phase.WINDUP:
			if show_warning:
				_draw_warning(progress)
			if not has_pictures:
				_draw_blade(start - 0.5 * progress, 0.75)
		WeaponAttack.Phase.ACTIVE when not has_pictures:
			var now := lerpf(start, middle + half, progress)
			_draw_trail(start, now, trail_color)
			_draw_blade(now, 1.0)
		WeaponAttack.Phase.RECOVERY when not has_pictures:
			var faded := trail_color
			faded.a *= maxf(0.0, 1.0 - progress * 3.0)
			_draw_trail(start, middle + half, faded)
			_draw_blade(middle + half, 0.75)


func _draw_blade(angle: float, length: float) -> void:
	if not shows_blade:
		return
	var along := Vector2.from_angle(angle)
	var tip := along * _attacker.attack.reach * length
	var across := along.orthogonal()
	draw_line(along * 5.0, tip, Color("1a1422"), 4.0)
	draw_line(along * 6.0, tip - along, blade_color, 2.0)
	draw_line(along * 9.0 + across * 0.5, tip - along * 2.0 + across * 0.5, blade_color.darkened(0.35), 1.0)
	# The guard and the grip.
	draw_line(along * 8.0 - across * 4.0, along * 8.0 + across * 4.0, Color("1a1422"), 4.0)
	draw_line(along * 8.0 - across * 3.0, along * 8.0 + across * 3.0, Color("c79a52"), 2.0)
	draw_line(along * 3.0, along * 7.0, Color("6c1f32"), 2.0)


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
	if _attacker.attack.volley > 0:
		return # Those arrows find their own way.
	if _attacker.attack.is_ranged():
		_draw_aim(progress)
		return
	for size: float in [1.0, maxf(progress, 0.05)]:
		var shape := _attacker.swing_shape()
		var lunge := _attacker.direction * _attacker.attack.lunge_distance()
		for i in shape.size():
			shape[i] *= size
		if lunge != Vector2.ZERO:
			# Stretch the slice forward along the path of the lunge.
			for i in range(1, shape.size()):
				shape[i] += lunge * size
		if _attacker.attack.inner_reach > 0.0:
			shape = _without_middle(shape, _attacker.attack.inner_reach)
		draw_colored_polygon(shape, dodge_color if _attacker.attack.must_be_dodged else warning_color)


## Cuts off the part close to the attacker, where nobody is hit.
func _without_middle(shape: PackedVector2Array, inner: float) -> PackedVector2Array:
	var ring := shape.slice(1)
	for i in range(shape.size() - 1, 0, -1):
		ring.append(shape[i].limit_length(minf(inner, shape[i].length() - 1.0)))
	return ring


## Where an arrow will fly. The line gets stronger until he lets go.
func _draw_aim(progress: float) -> void:
	var attack := _attacker.attack
	var color := dodge_color if attack.must_be_dodged else warning_color
	color.a *= 0.35 + 0.65 * progress
	var width := (1.0 + 2.0 * progress) * (2.5 if attack.must_be_dodged else 1.0)
	for along in attack.arrow_directions(_attacker.direction):
		if attack.bounces == 0:
			draw_line(along * 16.0, along * attack.arrow_range, color, width)
			continue
		var way := Arrow.way_of(get_world_2d(), attack, global_position, along)
		for i in way.size():
			way[i] -= global_position
		way[0] = along * 16.0
		draw_polyline(way, color, width)
