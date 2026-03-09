extends Node2D

@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var audio_player: AudioStreamPlayer2D = $CanvasLayer/AudioStreamPlayer2D

func _ready() -> void:
	# Hide the jammer screen at start
	canvas_layer.visible = false
	if audio_player:
		audio_player.stop()
		audio_player.autoplay = true
	
	# Listen to global GameManager for task completion
	if GameManager:
		GameManager.task_completed.connect(_on_task_completed)

func _on_task_completed(location_id: String, role: String) -> void:
	# Trigger the animation if the jammer task is completed
	if role == "jammer" or location_id == "bedroom_jammer":
		play_jammer_animation()

func play_jammer_animation() -> void:
	print("📡 JAMMER ACTIVATED — Playing animation on all screens!")
	canvas_layer.visible = true
	
	if audio_player:
		audio_player.play()
	
	# Display for 5 seconds (adjust as needed)
	await get_tree().create_timer(5.0).timeout
	
	canvas_layer.visible = false
	if audio_player:
		audio_player.stop()
	print("📡 JAMMER — Animation complete.")
