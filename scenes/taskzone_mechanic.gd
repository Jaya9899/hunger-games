extends Area3D

@export var required_role: String = "mechanic"
@export var required_player_id: int = 4
@export var debug_bypass_role: bool = false
@export var auto_start_test: bool = false
@export var location_id: String = "gate"
@export var minigame_scene: PackedScene
@export var mechanic_node: Node3D # assign Sketchfab_Scene37

var task_active := false
var task_done := false
var current_minigame: Node = null

func _ready():
	body_entered.connect(_on_body_entered)
	if auto_start_test:
		print("DEBUG: Auto-starting minigame in 2 seconds...")
		get_tree().create_timer(2.0).timeout.connect(_open_minigame)

func _on_body_entered(body):
	if task_done or task_active:
		return

	if debug_bypass_role:
		task_active = true
		print("Mechanic Task triggered (BYPASS). Starting...")
		_open_minigame()
		return

	if body.has_method("get_role"):
		if body.get_role() == "mechanic":
			if body.get("player_id") != required_player_id:
				print("Mechanic Task: Role matches but Player ID ", body.get("player_id"), " is not allowed (Need ", required_player_id, ")")
				return
			task_active = true
			print("Mechanic Task triggered (role + ID match). Starting...")
			_open_minigame()

func _open_minigame():
	if not minigame_scene:
		print("No minigame scene assigned to Taskzone!")
		return
	print("Opening Minigame: ", minigame_scene.resource_path)
	current_minigame = minigame_scene.instantiate()

	var canvas = CanvasLayer.new()
	canvas.add_child(current_minigame)
	get_tree().current_scene.add_child(canvas)

	# Show cursor so player can interact with the minigame UI
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if current_minigame.has_signal("task_complete"):
		current_minigame.task_complete.connect(_on_task_completed)
	elif current_minigame.has_signal("task_completed"):
		current_minigame.task_completed.connect(_on_task_completed)

	if current_minigame.has_signal("task_failed"):
		current_minigame.task_failed.connect(_on_task_failed)

func _on_task_completed(_score = 0):
	print("Minigame Won! Location: ", location_id, " Role: ", required_role)

	# Close minigame
	if current_minigame:
		var canvas = current_minigame.get_parent()
		if canvas is CanvasLayer:
			canvas.queue_free()
		else:
			current_minigame.queue_free()
		current_minigame = null


	task_active = false
	task_done = true

	# Restore mouse capture for FPS movement
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Trigger the mechanic animation
	if mechanic_node and mechanic_node.has_method("activate"):
		print("Triggering fence animation!")
		mechanic_node.activate()
		# Delay victory screen for fence animation
		get_tree().create_timer(3.0).timeout.connect(func(): _play_mission_complete(true))
	else:
		print("ERROR: mechanic_node not set or missing activate method")
		_play_mission_complete(true)

	# Global notification
	if GameManager:
		GameManager.complete_task(location_id, required_role)

func _on_task_failed():
	print("Minigame Failed! Location: ", location_id)
	if current_minigame:
		var canvas = current_minigame.get_parent()
		if canvas is CanvasLayer:
			canvas.queue_free()
		else:
			current_minigame.queue_free()
		current_minigame = null
	
	_play_mission_complete(false)
	
	task_active = false

	# Restore mouse capture for FPS movement
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _play_mission_complete(success: bool):
	var screen_scene = load("res://missioncomplete/end_screen.tscn")
	if screen_scene:
		var end_screen = screen_scene.instantiate()
		if end_screen.has_method("setup"):
			end_screen.setup(success)
		get_tree().current_scene.add_child(end_screen)
		# Automatically remove end screen after some time
		get_tree().create_timer(8.0).timeout.connect(func():
			if is_instance_valid(end_screen):
				end_screen.queue_free()
		)
