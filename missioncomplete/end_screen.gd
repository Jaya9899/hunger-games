extends Control

# Toggle this true/false to test success vs failure state
var is_success: bool = true

func setup(p_success: bool):
	is_success = p_success

var bg_rect: TextureRect
var dark_overlay: ColorRect
var title_label: Label
var subtitle_label: Label
var dynamic_particles: CPUParticles2D

func _ready() -> void:
	# Set anchor default to entire screen
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background Image
	bg_rect = TextureRect.new()
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tex_path = "res://assets/img/success_bg.png" if is_success else "res://assets/img/failure_bg.png"
	if not FileAccess.file_exists(tex_path):
		# Fallback to something that exists or just skip
		print("Warning: End screen background not found at ", tex_path)
	else:
		var tex = load(tex_path)
		if tex:
			bg_rect.texture = tex
	add_child(bg_rect)
	
	# Particle System (Visual Effects)
	dynamic_particles = CPUParticles2D.new()
	var vp_size = get_viewport_rect().size
	# Set particle emission shape to a wide rectangle across the bottom or center
	dynamic_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dynamic_particles.emission_rect_extents = Vector2(vp_size.x / 2.0, 50.0)
	dynamic_particles.amount = 80
	dynamic_particles.lifetime = 4.0
	
	if is_success:
		# Golden floating magical particles
		dynamic_particles.position = Vector2(vp_size.x / 2.0, vp_size.y)
		dynamic_particles.direction = Vector2(0, -1)
		dynamic_particles.gravity = Vector2(0, -50)
		dynamic_particles.initial_velocity_min = 50.0
		dynamic_particles.initial_velocity_max = 120.0
		dynamic_particles.color = Color(1.0, 0.9, 0.4, 0.7)
		dynamic_particles.scale_amount_min = 2.0
		dynamic_particles.scale_amount_max = 6.0
	else:
		# Eerie glowing fog/ash falling downwards
		dynamic_particles.position = Vector2(vp_size.x / 2.0, 0)
		dynamic_particles.direction = Vector2(0, 1)
		dynamic_particles.gravity = Vector2(0, 80)
		dynamic_particles.initial_velocity_min = 30.0
		dynamic_particles.initial_velocity_max = 90.0
		dynamic_particles.color = Color(0.6, 0.1, 0.8, 0.6) # Purple-ish dark failure color
		dynamic_particles.scale_amount_min = 3.0
		dynamic_particles.scale_amount_max = 8.0

	dynamic_particles.speed_scale = 1.0
	add_child(dynamic_particles)
	
	# Dark Overlay (Improves text readiness without occluding background fully)
	dark_overlay = ColorRect.new()
	dark_overlay.color = Color(0, 0, 0, 0.5)
	dark_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark_overlay)
	
	# Fonts
	var font_path = "res://assets/fonts/Creepster-Regular.ttf"
	var custom_font = null
	if FileAccess.file_exists(font_path):
		custom_font = load(font_path)
	else:
		print("Warning: Font not found at ", font_path)
	
	# Title "MISSION COMPLETED"
	title_label = Label.new()
	var title_text = "MISSION COMPLETED,\nCAPTAIN!" if is_success else "MISSION FAILED,\nCAPTAIN."
	title_label.text = title_text
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if custom_font:
		title_label.add_theme_font_override("font", custom_font)
	title_label.add_theme_font_size_override("font_size", 140)
	
	var t_color = Color(1.0, 0.85, 0.2) if is_success else Color(0.8, 0.1, 0.1)
	title_label.add_theme_color_override("font_color", t_color)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	title_label.add_theme_constant_override("shadow_offset_x", 8)
	title_label.add_theme_constant_override("shadow_offset_y", 8)
	title_label.add_theme_constant_override("outline_size", 4)
	title_label.set_anchors_preset(Control.PRESET_CENTER)
	title_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(title_label)
	
	# Subtitle
	subtitle_label = Label.new()
	subtitle_label.text = "LEVEL 2 SECURED" if is_success else "YOUR JOURNEY ENDS HERE"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if custom_font:
		subtitle_label.add_theme_font_override("font", custom_font)
	subtitle_label.add_theme_font_size_override("font_size", 60)
	subtitle_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	subtitle_label.add_theme_constant_override("shadow_offset_x", 4)
	subtitle_label.add_theme_constant_override("shadow_offset_y", 4)
	subtitle_label.set_anchors_preset(Control.PRESET_CENTER)
	subtitle_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	subtitle_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(subtitle_label)

	# Audio System
	var audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	
	var sound_path = "res://missioncomplete/success_sound.wav" if is_success else "res://missioncomplete/failure_sound.wav"
	var audio_stream = load(sound_path)
	if audio_stream:
		audio_player.stream = audio_stream
		audio_player.play()

	# Begin Animations
	animate_scene()

func animate_scene() -> void:
	var vp_size = get_viewport_rect().size
	if vp_size.x > 0 and vp_size.y > 0:
		bg_rect.pivot_offset = vp_size / 2.0
		
	# Initial state
	modulate = Color(1, 1, 1, 0) # Entire scene hidden
	bg_rect.scale = Vector2(1.2, 1.2) # Zoomed in
	
	title_label.position.y -= 200
	subtitle_label.position.y += 200
	subtitle_label.modulate = Color(1, 1, 1, 0)
	
	# Prepare tween
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Fade in
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 2.0).set_trans(Tween.TRANS_CUBIC)
	
	# Very slow zoom-out for the background over 8 seconds.
	tween.tween_property(bg_rect, "scale", Vector2(1.0, 1.0), 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Dynamic text slide and bounce
	tween.tween_property(title_label, "position:y", title_label.position.y + 200, 2.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
	# Subtitle slides up from the bottom while fading in
	tween.tween_property(subtitle_label, "position:y", subtitle_label.position.y - 200, 2.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(subtitle_label, "modulate", Color(1, 1, 1, 1), 2.5)
