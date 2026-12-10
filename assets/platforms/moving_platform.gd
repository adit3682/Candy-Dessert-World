@tool
class_name MovingPlatform
extends AnimatableBody2D


@export var move_distance: float = 72.0
@export var move_speed: float = 40.0
@export var start_moving_right: bool = true

var _start_x: float = 0.0
var _target_x: float = 0.0
var _moving_to_end: bool = true


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	_start_x = global_position.x
	var dir := 1.0 if start_moving_right else -1.0
	_target_x = _start_x + dir * absf(move_distance)
	_moving_to_end = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if move_distance <= 0.0 or move_speed <= 0.0:
		return

	var dest := _target_x if _moving_to_end else _start_x
	global_position.x = move_toward(global_position.x, dest, move_speed * delta)

	if is_equal_approx(global_position.x, dest):
		_moving_to_end = not _moving_to_end


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		var dir := 1.0 if start_moving_right else -1.0
		var ujung := Vector2(dir * absf(move_distance), 0.0)
		draw_line(Vector2.ZERO, ujung, Color.YELLOW, 2.0)
		draw_circle(ujung, 4.0, Color.RED)
