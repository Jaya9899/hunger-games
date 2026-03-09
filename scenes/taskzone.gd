extends Area3D

@export var required_role: String = "alchemist"
@export var debug_bypass_role: bool = false   # Only players with get_role() == "jammer" trigger this
@export var auto_start_test: bool = false
@export var start_delay: float = 0.5
@export var location_id: String = "work_table"
@export var minigame_scene: PackedScene
@export var alchemist_node: Node3D
@export var jammer_node: Node2D

var task_active := false
var task_done := false
var current_minigame: Control = null

func _ready():
	body_entered.connect(_on_body_entered)
	if auto_start_test:
		print("DEBUG (Jammer): Auto-starting minigame in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _on_body_entered(body):
	if task_done or task_active:
		return

	if debug_bypass_role:
		task_active = true
		print("Alchemist Task triggered (BYPASS). Starting in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)
		return

	if body.has_method("get_role"):
		if body.get_role() == required_role:
			task_active = true
			print("Alchemist Task triggered (role match). Starting in ", start_delay, "s...")
			get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _open_minigame():
	if not minigame_scene:
		print("ERROR: No minigame scene assigned to Jammer Taskzone!")
		task_active = false
		return

	print("Opening Alchemist Minigame: ", minigame_scene.resource_path)
	current_minigame = minigame_scene.instantiate()

	var canvas = CanvasLayer.new()
	canvas.add_child(current_minigame)
	get_tree().current_scene.add_child(canvas)

	# Show cursor so player can interact with minigame UI
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Connect signals
	if current_minigame.has_signal("task_complete"):
		current_minigame.task_complete.connect(_on_task_completed)
	elif current_minigame.has_signal("task_completed"):
		current_minigame.task_completed.connect(_on_task_completed)

	if current_minigame.has_signal("task_failed"):
		current_minigame.task_failed.connect(_on_task_failed)

func _on_task_completed(_score = 0):
	print("Alchemist Minigame Won! Location: ", location_id)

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

	# Trigger animation based on role
	if required_role == "alchemist":
		if alchemist_node and alchemist_node.has_method("play_alchemist_animation"):
			alchemist_node.play_alchemist_animation()
			# Delay victory screen for alchemist animation
			get_tree().create_timer(4.5).timeout.connect(func(): _play_mission_complete(true))
		else:
			_play_mission_complete(true)
	elif required_role == "jammer":
		if jammer_node and jammer_node.has_method("play_jammer_animation"):
			print("Triggering jammer animation!")
			jammer_node.play_jammer_animation()
			# Delay victory screen for jammer animation (5s)
			get_tree().create_timer(5.0).timeout.connect(func(): _play_mission_complete(true))
		else:
			print("ERROR: jammer_node not set or missing play_jammer_animation")
			_play_mission_complete(true)
	else:
		_play_mission_complete(true)

	# Global notification
	if GameManager:
		GameManager.complete_task(location_id, required_role)

func _on_task_failed():
	print("Alchemist Minigame Failed!")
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
