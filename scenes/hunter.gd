extends Node2D
func _ready():
	play_effect()
func play_effect():
	# force blood to fill entire screen size
	var screen_size = get_viewport().get_visible_rect().size
	$BloodSplatter.position = Vector2(0, 0)
	$BloodSplatter.size = screen_size
	
	$BloodSplatter.visible = true
	$ScreamSound.play()
	
	await get_tree().create_timer(1.0).timeout
	
	var tween = create_tween()
	tween.tween_property($BloodSplatter,
		"modulate:a", 0.0, 3.0).from(1.0)
	
	await tween.finished
	queue_free()
