class_name CupcakeMonster
extends CharacterBody2D

## Patrol AI untuk Cupcake Monster.
## Berjalan bolak-balik di atas platform, berbalik di batas patroli atau tepi jurang.

@export var move_speed: float = 40.0
@export var patrol_distance: float = 48.0
@export var gravity: float = 900.0
@export var start_direction: int = 1
@export var contact_damage: float = 0.5

var direction: int = 1
var spawn_x: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ledge_check: RayCast2D = $LedgeCheck
@onready var damage_area: Area2D = $DamageArea


func _ready() -> void:
	add_to_group("enemies")
	spawn_x = global_position.x
	direction = 1 if start_direction >= 0 else -1
	_update_facing()
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("hop"):
		sprite.play("hop")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	# Cek batas patroli, dinding, atau tepi jurang hanya saat di lantai
	if is_on_floor():
		var reached_left := direction < 0 and global_position.x <= spawn_x - patrol_distance
		var reached_right := direction > 0 and global_position.x >= spawn_x + patrol_distance
		var hit_wall := is_on_wall()
		var no_floor_ahead := not ledge_check.is_colliding()

		if reached_left or reached_right or hit_wall or no_floor_ahead:
			direction *= -1
			_update_facing()

	velocity.x = direction * move_speed
	move_and_slide()
	_check_player_contact()


func _check_player_contact() -> void:
	for body in damage_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(contact_damage, global_position)


func _update_facing() -> void:
	if sprite:
		sprite.flip_h = direction < 0
	if ledge_check:
		ledge_check.position.x = 8.0 * direction
