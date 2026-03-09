extends Node3D
'''func _ready():
	activate()'''
func activate():
	if has_node("CreakSound"):
		$CreakSound.play()
	await get_tree().create_timer(0.5).timeout
	if has_node("DustParticle"):
		$DustParticle.emitting = true
	if has_node("WallLeft"):
		$WallLeft.emitting = true
	if has_node("WallRight"):
		$WallRight.emitting = true
