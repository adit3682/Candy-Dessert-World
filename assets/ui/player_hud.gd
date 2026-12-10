class_name PlayerHUD
extends CanvasLayer

## HUD nyawa 3 hati dan layar Game Over dengan tombol Retry.

@onready var hearts: Array[HeartIcon] = [
	$HeartsContainer/Heart1,
	$HeartsContainer/Heart2,
	$HeartsContainer/Heart3,
]
@onready var game_over_overlay: Control = $GameOverOverlay
@onready var retry_button: Button = $GameOverOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/RetryButton


func _ready() -> void:
	game_over_overlay.visible = false
	retry_button.pressed.connect(_on_retry_pressed)

	var parent := get_parent()
	if parent:
		if parent.has_signal("health_changed"):
			parent.health_changed.connect(_on_health_changed)
		if parent.has_signal("died"):
			parent.died.connect(_on_player_died)
		if "hp" in parent and "MAX_HP" in parent:
			_on_health_changed(parent.hp, parent.MAX_HP)


func _on_health_changed(current_hp: float, _max_hp: float) -> void:
	for i in range(hearts.size()):
		var heart_hp := clampf(current_hp - float(i), 0.0, 1.0)
		hearts[i].fill_amount = heart_hp


func _on_player_died() -> void:
	game_over_overlay.visible = true
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	get_tree().reload_current_scene()
