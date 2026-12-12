class_name CandyRocketBeast
extends Node2D

## Monster penghalang berukuran besar dengan kemunculan bertahap, peringatan DANGER,
## screen shake pada Camera2D Player, penghalang jalur sementara, dan dash lurus.

enum State { WAITING, PEEK, CHARGE, DASH, DONE }

@export_group("Deteksi & Aktivasi")
@export var detection_radius: float = 160.0
@export var trigger_once: bool = true

@export_group("Kemunculan & Serangan")
@export var attack_direction: Vector2 = Vector2(-1.0, 0.0)
@export var spawn_offset: Vector2 = Vector2(220.0, -24.0)
@export var peek_offset: Vector2 = Vector2(140.0, -24.0)
@export var peek_duration: float = 0.8
@export var charge_duration: float = 0.7
@export var dash_speed: float = 360.0
@export var dash_travel_distance: float = 650.0
@export var dash_damage: float = 2.0

@export_group("Penghalang Jalur")
@export var use_path_barrier: bool = true
@export var barrier_offset: Vector2 = Vector2(96.0, -24.0)

@export_group("Efek Kamera")
@export var shake_intensity_peek: float = 2.5
@export var shake_intensity_charge: float = 5.5

var state: State = State.WAITING
var _has_triggered: bool = false
var _has_hit_player_this_dash: bool = false
var _dash_dir: Vector2 = Vector2.LEFT
var _traveled_distance: float = 0.0
var _state_timer: float = 0.0
var _danger_blink_time: float = 0.0

var _camera: Camera2D = null
var _camera_original_offset: Vector2 = Vector2.ZERO
var _is_shaking: bool = false
var _shake_strength: float = 0.0
var _peek_tween: Tween = null
var _danger_tween: Tween = null

@onready var detection_area: Area2D = $DetectionArea
@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D
@onready var path_barrier: StaticBody2D = $PathBarrier
@onready var barrier_shape: CollisionShape2D = $PathBarrier/CollisionShape2D
@onready var rocket_body: Node2D = $RocketBody
@onready var main_sprite: AnimatedSprite2D = $RocketBody/MainSprite
@onready var smoke_sprite: AnimatedSprite2D = $RocketBody/SmokeSprite
@onready var hit_box: Area2D = $RocketBody/HitBox
@onready var danger_overlay: CanvasLayer = $DangerOverlay
@onready var danger_bg: ColorRect = $DangerOverlay/RedTint
@onready var danger_label: Label = $DangerOverlay/CenterContainer/DangerLabel
@onready var warning_sfx: AudioStreamPlayer = $WarningSFX
@onready var dash_sfx: AudioStreamPlayer2D = $RocketBody/DashSFX


func _ready() -> void:
	if detection_shape and detection_shape.shape is CircleShape2D:
		var circle := detection_shape.shape.duplicate() as CircleShape2D
		circle.radius = detection_radius
		detection_shape.shape = circle

	path_barrier.position = barrier_offset
	barrier_shape.disabled = true

	rocket_body.visible = false
	smoke_sprite.visible = false
	hit_box.monitoring = false
	danger_overlay.visible = false

	detection_area.body_entered.connect(_on_detection_body_entered)
	hit_box.body_entered.connect(_on_hitbox_body_entered)


func _process(delta: float) -> void:
	if _is_shaking and is_instance_valid(_camera):
		_camera.offset = _camera_original_offset + Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)

	if danger_overlay.visible:
		_danger_blink_time += delta * 8.0
		danger_label.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_danger_blink_time))


func _physics_process(delta: float) -> void:
	match state:
		State.CHARGE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_start_dash()

		State.DASH:
			var step := dash_speed * delta
			rocket_body.position += _dash_dir * step
			_traveled_distance += step

			if not _has_hit_player_this_dash:
				for body in hit_box.get_overlapping_bodies():
					if _try_damage_player(body):
						break

			if _traveled_distance >= dash_travel_distance:
				_finish_encounter()


func _on_detection_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if state != State.WAITING:
		return
	if trigger_once and _has_triggered:
		return

	_start_encounter(body)


func _start_encounter(player_node: Node2D) -> void:
	_has_triggered = true
	_has_hit_player_this_dash = false
	_traveled_distance = 0.0
	_dash_dir = attack_direction.normalized()
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.LEFT

	state = State.PEEK

	# Aktifkan penghalang jalur sementara
	if use_path_barrier:
		barrier_shape.set_deferred("disabled", false)

	# Siapkan posisi awal tersembunyi & arah visual
	var facing_left := _dash_dir.x < 0.0
	main_sprite.flip_h = facing_left
	smoke_sprite.flip_h = facing_left
	smoke_sprite.position.x = 52.0 if facing_left else -52.0

	rocket_body.position = spawn_offset
	rocket_body.visible = true
	smoke_sprite.visible = false
	hit_box.set_deferred("monitoring", false)
	main_sprite.play("idle")

	# Mulai screen shake pada Camera2D Player
	_acquire_player_camera(player_node)
	_start_camera_shake(shake_intensity_peek)

	# Tampilkan peringatan DANGER + putar SFX peringatan
	_show_danger_overlay()
	if warning_sfx and not warning_sfx.playing:
		warning_sfx.play()

	# Transisi kemunculan kepala monster dari balik layar
	if _peek_tween and _peek_tween.is_valid():
		_peek_tween.kill()
	_peek_tween = create_tween()
	_peek_tween.tween_property(rocket_body, "position", peek_offset, peek_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_peek_tween.finished.connect(_on_peek_finished)


func _on_peek_finished() -> void:
	if state != State.PEEK:
		return
	state = State.CHARGE
	_state_timer = charge_duration
	_shake_strength = shake_intensity_charge


func _start_dash() -> void:
	state = State.DASH
	_traveled_distance = 0.0
	main_sprite.play("dash")
	smoke_sprite.visible = true
	smoke_sprite.play("smoke")
	hit_box.set_deferred("monitoring", true)
	if dash_sfx:
		dash_sfx.play()


func _finish_encounter() -> void:
	rocket_body.visible = false
	smoke_sprite.visible = false
	smoke_sprite.stop()
	hit_box.set_deferred("monitoring", false)

	# Buka kembali jalur Player
	barrier_shape.set_deferred("disabled", true)

	_stop_camera_shake()
	_hide_danger_overlay()
	if warning_sfx and warning_sfx.playing:
		warning_sfx.stop()
	if dash_sfx and dash_sfx.playing:
		dash_sfx.stop()

	state = State.DONE if trigger_once else State.WAITING


func _on_hitbox_body_entered(body: Node2D) -> void:
	if state == State.DASH and not _has_hit_player_this_dash:
		_try_damage_player(body)


func _try_damage_player(body: Node2D) -> bool:
	if body.is_in_group("player") and body.has_method("take_damage"):
		_has_hit_player_this_dash = true
		body.take_damage(dash_damage, rocket_body.global_position)
		return true
	return false


func _acquire_player_camera(player_node: Node2D) -> void:
	var cam := player_node.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		cam = get_viewport().get_camera_2d()
	_camera = cam
	if is_instance_valid(_camera):
		_camera_original_offset = _camera.offset
	if player_node.has_signal("died") and not player_node.died.is_connected(_on_player_died):
		player_node.died.connect(_on_player_died)


func _start_camera_shake(strength: float) -> void:
	if not is_instance_valid(_camera):
		return
	_shake_strength = strength
	_is_shaking = true


func _stop_camera_shake() -> void:
	_is_shaking = false
	_shake_strength = 0.0
	if is_instance_valid(_camera):
		_camera.offset = _camera_original_offset


func _on_player_died() -> void:
	_stop_camera_shake()
	_hide_danger_overlay()


func _show_danger_overlay() -> void:
	if _danger_tween and _danger_tween.is_valid():
		_danger_tween.kill()
	_danger_blink_time = 0.0
	danger_overlay.visible = true
	danger_bg.color.a = 0.0
	danger_label.modulate.a = 0.0
	_danger_tween = create_tween()
	_danger_tween.tween_property(danger_bg, "color:a", 0.25, 0.25)


func _hide_danger_overlay() -> void:
	if not danger_overlay.visible:
		return
	if _danger_tween and _danger_tween.is_valid():
		_danger_tween.kill()
	_danger_tween = create_tween()
	_danger_tween.tween_property(danger_bg, "color:a", 0.0, 0.25)
	_danger_tween.parallel().tween_property(danger_label, "modulate:a", 0.0, 0.25)
	_danger_tween.finished.connect(func() -> void: danger_overlay.visible = false)


func _exit_tree() -> void:
	_stop_camera_shake()
