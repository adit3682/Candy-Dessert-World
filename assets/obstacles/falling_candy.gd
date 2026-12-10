class_name FallingCandy
extends HazardObstacle

## Jebakan Falling Candy: jatuh saat Player mendekat di bawahnya dan memberi damage saat mengenai Player.

@export var fall_speed: float = 170.0
@export var trigger_distance_x: float = 36.0
@export var max_fall_distance: float = 240.0
@export var auto_fall: bool = false

var _is_falling: bool = false
var _start_y: float = 0.0


func _ready() -> void:
	_start_y = global_position.y
	if auto_fall:
		_is_falling = true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	if not _is_falling:
		var players := get_tree().get_nodes_in_group("player")
		for p in players:
			if p is Node2D and absf(p.global_position.x - global_position.x) <= trigger_distance_x and p.global_position.y >= global_position.y:
				_is_falling = true
				break
	else:
		global_position.y += fall_speed * delta
		if global_position.y - _start_y >= max_fall_distance:
			queue_free()
