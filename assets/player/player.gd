class_name Player
extends CharacterBody2D


signal health_changed(current_hp: float, max_hp: float)
signal died

const MAX_HP: float = 3.0

@export var move_speed: float = 85.0
@export var run_speed: float = 195.0
@export var double_tap_window: float = 0.3
@export var jump_velocity: float = -310.0
@export var gravity: float = 900.0
@export var invulnerability_duration: float = 1.0
@export var knockback_x: float = 90.0
@export var knockback_y: float = -100.0
@export var hit_stop_duration: float = 0.1
@export var knockback_duration: float = 0.18

var hp: float = MAX_HP
var is_invulnerable: bool = false
var is_dead: bool = false
var is_attacking: bool = false
var is_hit_stunned: bool = false

var _is_running: bool = false
var _run_dir: float = 0.0
var _a_tap_timer: float = 0.0
var _d_tap_timer: float = 0.0
var _a_held: bool = false
var _d_held: bool = false

var _attack_held: bool = false
var _jump_held: bool = false
var _was_in_air: bool = false
var _hit_stop_timer: float = 0.0
var _knockback_timer: float = 0.0
var _knockback_dir: float = -1.0
var _blink_tween: Tween = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hit_effect: AnimatedSprite2D = $HitEffectSprite
@onready var sparkle_effect: AnimatedSprite2D = $SparkleEffectSprite
@onready var landing_dust: AnimatedSprite2D = $LandingDustSprite


func _ready() -> void:
	add_to_group("player")
	sprite.animation_finished.connect(_on_animation_finished)
	hit_effect.animation_finished.connect(func() -> void: hit_effect.visible = false)
	sparkle_effect.animation_finished.connect(func() -> void: sparkle_effect.visible = false)
	landing_dust.animation_finished.connect(func() -> void: landing_dust.visible = false)
	health_changed.emit(hp, MAX_HP)
	_update_animation()


func _physics_process(delta: float) -> void:
	if _a_tap_timer > 0.0:
		_a_tap_timer = maxf(0.0, _a_tap_timer - delta)
	if _d_tap_timer > 0.0:
		_d_tap_timer = maxf(0.0, _d_tap_timer - delta)

	# 1. Hit Stop: tahan gerakan sesaat sambil menampilkan hit flash putih
	if _hit_stop_timer > 0.0:
		_hit_stop_timer -= delta
		if _hit_stop_timer <= 0.0:
			_apply_knockback()
		return

	# Gravitasi normal
	if not is_on_floor():
		velocity.y += gravity * delta
		_was_in_air = true
	else:
		velocity.y = 0.0
		if _was_in_air:
			_was_in_air = false
			_play_landing_dust()

	# 2. Knockback aktif: input diblokir sementara agar hit reaction bersih
	if is_hit_stunned:
		_knockback_timer -= delta
		move_and_slide()
		if _knockback_timer <= 0.0:
			is_hit_stunned = false
			_update_animation()
		return

	# 3. Dead state: hentikan kontrol Player
	if is_dead:
		velocity.x = 0.0
		move_and_slide()
		return

	# 4. Input gerak horizontal + double-tap A / D (dalam 0.3 detik untuk Run)
	var a_pressed := Input.is_physical_key_pressed(KEY_A)
	var d_pressed := Input.is_physical_key_pressed(KEY_D)

	if a_pressed and not _a_held:
		if _a_tap_timer > 0.0:
			_is_running = true
			_run_dir = -1.0
			_a_tap_timer = 0.0
		else:
			_is_running = false
			_a_tap_timer = double_tap_window
	_a_held = a_pressed

	if d_pressed and not _d_held:
		if _d_tap_timer > 0.0:
			_is_running = true
			_run_dir = 1.0
			_d_tap_timer = 0.0
		else:
			_is_running = false
			_d_tap_timer = double_tap_window
	_d_held = d_pressed

	var direction := 0.0
	if Input.is_action_pressed("ui_left") or a_pressed:
		direction -= 1.0
	if Input.is_action_pressed("ui_right") or d_pressed:
		direction += 1.0

	# Mode run aktif hanya selama tombol arah terkait masih ditahan
	if _is_running:
		if (_run_dir < 0.0 and not a_pressed) or (_run_dir > 0.0 and not d_pressed) or direction != _run_dir:
			_is_running = false

	var active_speed := run_speed if _is_running else move_speed
	velocity.x = direction * active_speed

	# Input lompat: Space (just pressed) saat di lantai
	var jump_pressed := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept")
	if jump_pressed and not _jump_held and is_on_floor():
		velocity.y = jump_velocity
	_jump_held = jump_pressed

	# Input serang: Klik Kiri atau tombol J (pertahankan kontrol; putar animasi jika tersedia)
	var attack_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_J)
	if attack_pressed and not _attack_held and not is_attacking:
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("attack"):
			is_attacking = true
			sprite.play("attack")
	_attack_held = attack_pressed

	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	move_and_slide()
	_update_animation()


func take_damage(amount: float = 0.5, source_position: Vector2 = Vector2.INF) -> void:
	if is_dead or is_invulnerable or amount <= 0.0:
		return

	is_invulnerable = true
	is_attacking = false
	is_hit_stunned = true
	_is_running = false
	hp = maxf(0.0, hp - amount)
	health_changed.emit(hp, MAX_HP)

	# Tentukan arah knockback menjauhi sumber damage
	if source_position != Vector2.INF:
		var diff_x := global_position.x - source_position.x
		if absf(diff_x) > 0.1:
			_knockback_dir = signf(diff_x)
		else:
			_knockback_dir = 1.0 if sprite.flip_h else -1.0
	else:
		_knockback_dir = 1.0 if sprite.flip_h else -1.0

	# Mulai Hit Stop + Hit Flash putih + VFX
	_hit_stop_timer = hit_stop_duration
	_knockback_timer = knockback_duration
	velocity = Vector2.ZERO
	if _blink_tween and _blink_tween.is_valid():
		_blink_tween.kill()
	sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
	_play_damage_vfx()

	if hp <= 0.0:
		is_dead = true
		if sprite.animation != "idle":
			sprite.play("idle")
		died.emit()


func _apply_knockback() -> void:
	velocity = Vector2(_knockback_dir * knockback_x, knockback_y)
	_was_in_air = true
	if not is_dead and sprite.sprite_frames and sprite.sprite_frames.has_animation("jump"):
		sprite.play("jump")
	_start_invulnerability_blink()


func _play_damage_vfx() -> void:
	if hit_effect:
		hit_effect.visible = true
		hit_effect.frame = 0
		hit_effect.play("hit")
	if sparkle_effect:
		sparkle_effect.visible = true
		sparkle_effect.frame = 0
		sparkle_effect.play("sparkle")


func _play_landing_dust() -> void:
	if landing_dust:
		landing_dust.visible = true
		landing_dust.frame = 0
		landing_dust.play("dust")


func _start_invulnerability_blink() -> void:
	if _blink_tween and _blink_tween.is_valid():
		_blink_tween.kill()

	_blink_tween = create_tween()
	var flashes := 5
	var step_time := invulnerability_duration / float(flashes * 2)
	for i in range(flashes):
		_blink_tween.tween_property(sprite, "modulate", Color(2.2, 2.2, 2.2, 0.7), step_time)
		_blink_tween.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), step_time)
	_blink_tween.finished.connect(_on_invulnerability_ended)


func _on_invulnerability_ended() -> void:
	sprite.modulate = Color.WHITE
	is_invulnerable = false


func _update_animation() -> void:
	if is_attacking or is_dead or is_hit_stunned:
		return
	if not is_on_floor():
		if velocity.y < 0.0:
			if sprite.animation != "jump":
				sprite.play("jump")
		else:
			if sprite.animation != "fall":
				sprite.play("fall")
	elif absf(velocity.x) > 1.0:
		var target_anim := "run" if _is_running else "walk"
		if sprite.animation != target_anim:
			sprite.play(target_anim)
	else:
		if sprite.animation != "idle":
			sprite.play("idle")


func _on_animation_finished() -> void:
	if sprite.animation == "attack":
		is_attacking = false
		_update_animation()
