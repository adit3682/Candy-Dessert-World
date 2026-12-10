class_name HazardObstacle
extends Area2D

## Script dasar untuk rintangan berbahaya (Candy Spikes, Chocolate Pool, Gummy Slime).
## Memberikan damage saat Player menyentuh atau berada di dalam area berbahaya.

@export var damage: float = 0.5


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(damage, global_position)
