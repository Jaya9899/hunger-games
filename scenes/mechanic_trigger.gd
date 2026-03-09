extends Area3D

@export var minigame_scene: PackedScene

var player_nearby: Node = null
var completed: bool = false

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if completed: return
	player_nearby = body
	$PromptLabel.visible = true

func _on_body_exited(body):
	if body == player_nearby:
		player_nearby = null
		$PromptLabel.visible = false

func _unhandled_input(event):
	if event.is_action_pressed("ui_accept") and player_nearby:
		_open_minigame()

func _open_minigame():
	# load and show the minigame
	var mg = minigame_scene.instantiate()
	get_tree().root.add_child(mg)
	$PromptLabel.visible = false

	# listen for win
	mg.task_complete.connect(_on_won)

func _on_won(score):
	completed = true
	# trigger gate dust and sound
	get_parent().get_node(
		"Sketchfab_Scene37").activate()
