extends Area3D
@export var required_role: String = "electrician"
@export var debug_bypass_role: bool = false
@export var auto_start_test: bool = false
@export var start_delay: float = 0.5
@export var location_id: String = "fuse_box"
@export var minigame_scene: PackedScene
var task_active := false
var task_done := false
var current_minigame: Control = null

func _ready():
	body_entered.connect(_on_body_entered)
	if auto_start_test:
		print("DEBUG (Electrician): Auto-starting minigame in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _on_body_entered(body):
	if task_done or task_active:
		return
	
	# Only local player can trigger minigames
	if not body.get("is_local_player"):
		return
	
	if debug_bypass_role:
		if body.has_method("get_role") and body.get_role() != required_role:
			return
		task_active = true
		print("Electrician Task triggered. Starting in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)
		return
	
	if body.has_method("get_role"):
		if body.get_role() == required_role:
			task_active = true
			print("Electrician Task triggered (role match). Starting in ", start_delay, "s...")
			get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _open_minigame():
	if not minigame_scene:
		print("ERROR: No minigame scene assigned to Electrician Taskzone!")
		task_active = false
		return
	print("Opening Electrician Minigame: ", minigame_scene.resource_path)
	current_minigame = minigame_scene.instantiate()
	var canvas = CanvasLayer.new()
	canvas.add_child(current_minigame)
	get_tree().current_scene.add_child(canvas)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if current_minigame.has_signal("task_complete"):
		current_minigame.task_complete.connect(_on_task_completed)
	elif current_minigame.has_signal("task_completed"):
		current_minigame.task_completed.connect(_on_task_completed)
	if current_minigame.has_signal("task_failed"):
		current_minigame.task_failed.connect(_on_task_failed)

func _on_task_completed(_score = 0):
	print("Electrician Minigame Won! Location: ", location_id)
	if current_minigame:
		var canvas = current_minigame.get_parent()
		if canvas is CanvasLayer:
			canvas.queue_free()
		else:
			current_minigame.queue_free()
		current_minigame = null
	
	_play_mission_complete(true)
	
	task_active = false
	task_done = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if GameManager:
		GameManager.complete_task(location_id, required_role)

func _on_task_failed():
	print("Electrician Minigame Failed!")
	if current_minigame:
		var canvas = current_minigame.get_parent()
		if canvas is CanvasLayer:
			canvas.queue_free()
		else:
			current_minigame.queue_free()
		current_minigame = null
	
	_play_mission_complete(false)
	
	task_active = false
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
