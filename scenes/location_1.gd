extends Node3D

@onready var flash_rect: ColorRect = $CanvasLayer/ColorRect

var streetlight_names = [
	"Sketchfab_Scene29",
	"Sketchfab_Scene30",
	"Sketchfab_Scene31",
	"Sketchfab_Scene32",
	"Sketchfab_Scene33",
	"Sketchfab_Scene34",
	"Sketchfab_Scene35",
	"Sketchfab_Scene36",
	"Sketchfab_Scene37",
	"Sketchfab_Scene38"
]

var base_path = "Sketchfab_model/Collada visual scene group/"

func _ready():
	print("=== EXPLOSION SEQUENCE START ===")
	flash_rect.color = Color(1, 1, 1, 0)

	for light_name in streetlight_names:
		var streetlight = get_node_or_null(base_path + light_name)
		if streetlight == null:
			print("ERROR: Could not find ", light_name)
			continue

		var bulb = streetlight.get_node_or_null("BulbLight")
		var particles = streetlight.get_node_or_null("ExplosionParticles2")
		var sound = streetlight.get_node_or_null("ExplosionSound")

		if bulb == null: print("ERROR: No BulbLight in ", light_name)
		if particles == null: print("ERROR: No ExplosionParticles2 in ", light_name)
		if sound == null: print("ERROR: No ExplosionSound in ", light_name)
		if bulb == null or particles == null or sound == null:
			continue

		# Bulb light — LOW energy at start, below bloom threshold so no glow yet
		bulb.light_color = Color(1.0, 1.0, 1.0)
		bulb.light_energy = 0.5
		bulb.omni_range = 12.0
		bulb.visible = true

		# CPUParticles3D setup
		particles.emitting = false
		particles.one_shot = true
		particles.explosiveness = 1.0
		particles.amount = 150
		particles.lifetime = 2.0
		particles.direction = Vector3(0, 0, 0)
		particles.spread = 180.0
		particles.gravity = Vector3(0, -9.8, 0)
		particles.initial_velocity_min = 8.0
		particles.initial_velocity_max = 20.0
		particles.scale_amount_min = 0.3
		particles.scale_amount_max = 1.2
		particles.angular_velocity_min = 100.0
		particles.angular_velocity_max = 360.0
		particles.damping_min = 2.0
		particles.damping_max = 8.0
		particles.color = Color(1.0, 1.0, 1.0, 1.0)

		var gradient = Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		particles.color_ramp = gradient

		sound.stream = load("res://assets/audio/electricity.ogg")
		print(light_name, " ready")

	print("All ready! Waiting for electrician task completion...")


func explode_all():
	print("=== TRIGGERING EXPLOSION SEQUENCE ===")
	
	# 1. Start the world flash first
	_trigger_world_flash()
	
	# 2. Wait for the flash to reach its peak (approx 0.06s)
	await get_tree().create_timer(0.06).timeout

	# 3. Fire bulbs, particles, and sounds simultaneously at peak brightness
	for light_name in streetlight_names:
		var streetlight = get_node_or_null(base_path + light_name)
		if streetlight == null:
			continue

		var bulb = streetlight.get_node_or_null("BulbLight")
		var particles = streetlight.get_node_or_null("ExplosionParticles2")
		var sound = streetlight.get_node_or_null("ExplosionSound")

		if bulb == null or particles == null or sound == null:
			print("SKIP - missing node in: ", light_name)
			continue

		# Massive spike in light energy to create glow/flash effect
		bulb.light_energy = 60.0
		bulb.omni_range = 35.0

		# Fire particles
		particles.emitting = true
		
		# Play explosion sound
		sound.play()

	# 4. Briefly hold the peak energy before starting the fade
	await get_tree().create_timer(0.1).timeout

	# 5. Fade each bulb light out slowly
	for light_name in streetlight_names:
		var streetlight = get_node_or_null(base_path + light_name)
		if streetlight == null:
			continue
		var bulb = streetlight.get_node_or_null("BulbLight")
		if bulb == null:
			continue
		
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_EXPO)
		tween.set_ease(Tween.EASE_OUT)
		# Fade from peak (60.0) to 0.0 over 2.5 seconds
		tween.tween_property(bulb, "light_energy", 0.0, 2.5)

	print("Explosion sequence complete!")


func _trigger_world_flash():
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_SINE)
	# Slam to white
	tween.tween_property(flash_rect, "color", Color(1, 1, 1, 1), 0.06)
	# Hold
	tween.tween_interval(0.15)
	# Slow fade back
	tween.tween_property(flash_rect, "color", Color(1, 1, 1, 0), 1.5)
