extends Area3D

@export var required_role: String = "hunter"
@export var debug_bypass_role: bool = false
@export var auto_start_test: bool = false
@export var start_delay: float = 0.5
@export var location_id: String = "car"
@export var hunter_minigame: PackedScene   # assign hunterminigame.tscn
@export var hunter_after_effect: PackedScene  # assign hunter.tscn
@export var required_player_id: int = 1

var task_active := false
var task_done := false
var current_minigame: Node = null

func _ready():
	body_entered.connect(_on_body_entered)
	if auto_start_test:
		print("DEBUG (Hunter): Auto-starting minigame in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _on_body_entered(body):
	if task_done or task_active:
		return
	if debug_bypass_role:
		task_active = true
		print("Hunter Task triggered (BYPASS). Starting in ", start_delay, "s...")
		get_tree().create_timer(start_delay).timeout.connect(_open_minigame)
		return
	if body.has_method("get_role"):
		if body.get_role() == required_role:
			if body.get("player_id") != required_player_id:
				print("Hunter Task: Role matches but Player ID ", body.get("player_id"), " is not allowed (Need ", required_player_id, ")")
				return
			task_active = true
			print("Hunter Task triggered (role + ID match). Starting in ", start_delay, "s...")
			get_tree().create_timer(start_delay).timeout.connect(_open_minigame)

func _open_minigame():
	if not hunter_minigame:
		print("ERROR: hunter_minigame not assigned in inspector!")
		task_active = false
		return
	print("Opening Hunter Minigame: ", hunter_minigame.resource_path)
	current_minigame = hunter_minigame.instantiate()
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
	print("Hunter Minigame Won! Location: ", location_id)
	if current_minigame:
		var canvas = current_minigame.get_parent()
		if canvas is CanvasLayer:
			canvas.queue_free()
		else:
			current_minigame.queue_free()
		current_minigame = null
	
	task_active = false
	task_done = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Play after effect (hunter.tscn)
	if not hunter_after_effect:
		print("ERROR: hunter_after_effect not assigned in inspector!")
		_play_mission_complete(true)
	else:
		var after_fx = hunter_after_effect.instantiate()
		get_tree().current_scene.add_child(after_fx)
		var anim = after_fx.get_node_or_null("AnimationPlayer")
		if anim:
			print("Playing hunter after effect animation!")
			anim.play()
			await anim.animation_finished
			_play_mission_complete(true)
			if is_instance_valid(after_fx):
				after_fx.queue_free()
		else:
			print("No AnimationPlayer found in hunter.tscn, freeing after 5s")
			get_tree().create_timer(5.0).timeout.connect(func():
				_play_mission_complete(true)
				if is_instance_valid(after_fx):
					after_fx.queue_free()
			)
	if GameManager:
		GameManager.complete_task(location_id, required_role)

func _on_task_failed():
	print("Hunter Minigame Failed!")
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
