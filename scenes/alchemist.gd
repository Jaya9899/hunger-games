extends Node3D

@onready var gpu_particles: GPUParticles3D = $GPUParticles3D
@onready var bomb: Node3D = $bomb
@onready var sketchfab_scene2: Node3D = $Sketchfab_Scene2
@onready var omni_light: OmniLight3D = $Sketchfab_Scene2/OmniLight3D
@onready var omni_light2: OmniLight3D = $OmniLight3D2
@onready var sound_bubbling: AudioStreamPlayer = $bubbling
@onready var sound_woosh: AudioStreamPlayer = $woosh

var minigame_scene = preload("res://scenes/alchemist_minigame.tscn")
@export var auto_play_at_start: bool = false # Default to false so it doesn't always play

func _ready():
	print("=== ALCHEMIST SCRIPT START ===")

	# Move OmniLight to bomb FIRST before hiding anything
	if omni_light and bomb:
		omni_light.reparent(bomb)
		omni_light.position = Vector3(0, 0, 0)
		omni_light.visible = false
	
	if omni_light2:
		omni_light2.visible = false

	# Force create particle material
	var mat = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 90.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 6.0
	mat.gravity = Vector3(0, -0.3, 0)
	mat.scale_min = 3.0
	mat.scale_max = 6.0
	mat.color = Color(0.4, 0.9, 0.2, 0.6)
	gpu_particles.process_material = mat

	# Force assign mesh
	var mesh = QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var mesh_mat = StandardMaterial3D.new()
	mesh_mat.albedo_color = Color(0.2, 1.0, 0.1, 0.7)
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, mesh_mat)
	gpu_particles.draw_pass_1 = mesh

	# Hide things at start
	bomb.visible = false
	sketchfab_scene2.visible = false
	gpu_particles.emitting = false

	print("Alchemist animation ready.")
	
	# Start the minigame after a delay only if auto_play is enabled
	if auto_play_at_start:
		get_tree().create_timer(2.5).timeout.connect(_start_minigame)


func _start_minigame():
	print("Starting minigame...")
	var mg = minigame_scene.instantiate()
	var cl = CanvasLayer.new()
	cl.add_child(mg)
	add_child(cl)
	
	if mg.has_signal("task_completed"):
		mg.task_completed.connect(_on_task_completed.bind(cl))
	elif mg.has_signal("task_complete"):
		mg.task_complete.connect(_on_task_completed.bind(cl))
	
	if mg.has_signal("task_failed"):
		mg.task_failed.connect(_on_task_failed.bind(cl))

func _on_task_completed(_score, canvas_layer: CanvasLayer):
	print("Task completed! Starting animation...")
	canvas_layer.queue_free()
	play_alchemist_animation()

func _on_task_failed(canvas_layer: CanvasLayer):
	print("Task failed! Restarting...")
	canvas_layer.queue_free()
	get_tree().create_timer(1.0).timeout.connect(_start_minigame)


func play_alchemist_animation():
	print("Starting sequence...")
	_start_sequence()


func _start_sequence():
	# PHASE 1: Bubbling + fumes rise
	print("Phase 1: bubbling starts")
	await get_tree().create_timer(0.5).timeout
	if sound_bubbling:
		sound_bubbling.play()
	
	gpu_particles.visible = true
	gpu_particles.emitting = true
	gpu_particles.amount = 800
	if gpu_particles.has_method("restart"):
		gpu_particles.restart()

	# PHASE 2: Swirl
	await get_tree().create_timer(3.0).timeout
	print("Phase 2: swirl")
	var mat = gpu_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.spread = 60.0
		mat.angular_velocity_min = 90.0
		mat.angular_velocity_max = 180.0
		mat.orbit_velocity_min = 0.5
		mat.orbit_velocity_max = 1.5

	# PHASE 3: Bomb appears
	await get_tree().create_timer(2.0).timeout
	print("Phase 3: bomb appears")
	if sound_woosh:
		sound_woosh.play()
	bomb.visible = true
	bomb.scale = Vector3(0.01, 0.01, 0.01)
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(bomb, "scale", Vector3(1, 1, 1), 0.6)
	await get_tree().create_timer(0.4).timeout

	# PHASE 4: Bomb glows
	await get_tree().create_timer(1.0).timeout
	print("Phase 4: bomb glow")
	gpu_particles.emitting = false
	sketchfab_scene2.visible = true

	# Turn on lights
	if omni_light:
		omni_light.visible = true
		omni_light.light_color = Color(0.0, 1.0, 0.2)
		omni_light.light_energy = 4.0
		omni_light.omni_range = 15.0
	
	if omni_light2:
		omni_light2.visible = true
		omni_light2.light_energy = 6.0

	# Pulse bomb scale
	var pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(bomb, "scale", Vector3(1.15, 1.15, 1.15), 0.4)
	pulse_tween.tween_property(bomb, "scale", Vector3(1.0, 1.0, 1.0), 0.4)

	# Flicker green light
	if omni_light:
		var light_tween = create_tween().set_loops()
		light_tween.tween_property(omni_light, "light_energy", 2.0, 0.3)
		light_tween.tween_property(omni_light, "light_energy", 6.0, 0.5)

	print("=== SEQUENCE COMPLETE ===")
