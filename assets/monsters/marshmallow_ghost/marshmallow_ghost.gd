class_name MarshmallowGhost
extends CharacterBody2D

## Chase AI untuk Marshmallow Ghost.
## Melayang saat idle, mengejar node dalam group "player" di dalam radius deteksi,
## dan kembali ke posisi awal jika Player keluar radius atau terlalu jauh.

enum State { IDLE, CHASE, RETURN }

@export var chase_speed: float = 65.0
@export var return_speed: float = 45.0
@export var detection_radius: float = 140.0
@export var max_chase_distance: float = 240.0
@export var hover_amplitude: float = 6.0
@export var hover_speed: float = 2.5
@export var contact_damage: float = 0.5

var state: State = State.IDLE
var spawn_position: Vector2 = Vector2.ZERO
var target_player: Node2D = null
var hover_time: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D
@onready var damage_area: Area2D = $DamageArea
@onready var fly_sfx: AudioStreamPlayer2D = $FlySFX


func _ready() -> void:
	add_to_group("enemies")
	spawn_position = global_position

	# Sinkronkan radius DetectionArea dengan nilai export
	if detection_shape and detection_shape.shape is CircleShape2D:
		var circle := detection_shape.shape.duplicate() as CircleShape2D
		circle.radius = detection_radius
		detection_shape.shape = circle

	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)
	sprite.frame_changed.connect(_on_sprite_frame_changed)

	if sprite.sprite_frames and sprite.sprite_frames.has_animation("fly"):
		sprite.play("fly")


func _physics_process(delta: float) -> void:
	hover_time += delta

	match state:
		State.IDLE:
			var target_y := spawn_position.y + sin(hover_time * hover_speed) * hover_amplitude
			var target_pos := Vector2(spawn_position.x, target_y)
			velocity = (target_pos - global_position) * 4.0

		State.CHASE:
			if not is_instance_valid(target_player):
				target_player = null
				state = State.RETURN
				return

			var dist_from_home := global_position.distance_to(spawn_position)
			var dist_to_player := global_position.distance_to(target_player.global_position)
			if dist_from_home > max_chase_distance or dist_to_player > detection_radius * 1.15:
				target_player = null
				state = State.RETURN
				return

			var dir := (target_player.global_position - global_position).normalized()
			velocity = dir * chase_speed

		State.RETURN:
			var to_home := spawn_position - global_position
			if to_home.length() <= 4.0:
				global_position = spawn_position
				velocity = Vector2.ZERO
				state = State.IDLE
			else:
				velocity = to_home.normalized() * return_speed

	if abs(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0

	move_and_slide()
	_check_player_contact()


func _check_player_contact() -> void:
	for body in damage_area.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(contact_damage, global_position)


func _on_sprite_frame_changed() -> void:
	if sprite.animation == "fly" and sprite.frame == 0:
		if fly_sfx and not fly_sfx.playing:
			fly_sfx.play()


func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_player = body
		state = State.CHASE


func _on_detection_body_exited(body: Node2D) -> void:
	if body == target_player:
		target_player = null
		state = State.RETURN
