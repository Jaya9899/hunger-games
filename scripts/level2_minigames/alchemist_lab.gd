extends Control

## 🧪 ALCHEMIST — Red Light, Green Light Chemical Pour (Level 2)
## Hold mouse to pour during GREEN. Release during RED or the burette cracks!
## Inspired by Squid Game's Red Light, Green Light.
## Signals: task_complete(score), task_failed()

signal task_completed(score: int)
signal task_failed()

const TIMER_MAX  := 50.0
const SCORE_MULT := 6
const TARGET_FILL := 0.88   # target fill level (0–1)
const FILL_TOL    := 0.04   # ±tolerance (tighter)
const MAX_LIVES   := 3

const BG_COL    := Color(0.04, 0.02, 0.07, 0.97)
const PANEL_COL := Color(0.06, 0.03, 0.09, 0.95)
const ACCENT    := Color(0.7, 0.2, 0.95, 1.0)

var time_left   : float = TIMER_MAX
var anim_time   : float = 0.0
var game_over   : bool  = false
var game_won    : bool  = false

var fill_level  : float = 0.0   # 0–1
var lives       : int   = MAX_LIVES
var is_pouring  : bool  = false

# Light state
var light_green : bool  = true
var light_timer : float = 0.0
var light_duration : float = 2.0   # seconds for current phase
var phase       : int   = 0       # difficulty phases

# Pour speed (increases with phase)
var pour_speed  : float = 0.10   # faster base pour

# Crack animation
var crack_flash : float = 0.0
var crack_positions : Array = []   # {pos, angle}

# Bubble particles
var bubbles : Array = []

# Success glow
var success_glow : float = 0.0

func _ready() -> void:
	light_duration = 1.8
	light_timer = light_duration
	_spawn_bubbles()
	visible = true

func _spawn_bubbles() -> void:
	var vp = get_viewport_rect().size
	for _i in range(20):
		bubbles.append({
			"pos": Vector2(randf_range(vp.x * 0.38, vp.x * 0.52), randf_range(vp.y * 0.3, vp.y * 0.85)),
			"r": randf_range(2.0, 8.0),
			"speed": randf_range(12.0, 35.0),
			"alpha": 0.0
		})

func _input(event: InputEvent) -> void:
	if game_over: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		is_pouring = event.pressed

func _process(delta: float) -> void:
	anim_time += delta
	crack_flash = max(0.0, crack_flash - delta * 2.0)
	success_glow = max(0.0, success_glow - delta * 1.5)

	if game_over:
		queue_redraw()
		return

	# Timer
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		game_over = true
		task_failed.emit()
		queue_redraw()
		return

	# Light switching
	light_timer -= delta
	if light_timer <= 0.0:
		light_green = not light_green
		# Random duration, gets shorter with phase
		var base = max(0.6, 1.8 - phase * 0.18)
		light_duration = randf_range(base * 0.4, base * 1.2)
		light_timer = light_duration

	# Pouring logic
	if is_pouring:
		if light_green:
			fill_level += pour_speed * delta
			fill_level = min(fill_level, 1.0)
			# Check if we hit the target
			if abs(fill_level - TARGET_FILL) <= FILL_TOL:
				_check_win()
			elif fill_level > TARGET_FILL + FILL_TOL:
				# Overfilled!
				_crack()
		else:
			# Pouring during RED! Crack!
			_crack()
			is_pouring = false

	# Phase progression (speeds up after certain fill thresholds)
	if fill_level > 0.15 and phase == 0:
		phase = 1
		pour_speed = 0.13
	elif fill_level > 0.30 and phase == 1:
		phase = 2
		pour_speed = 0.16
	elif fill_level > 0.45 and phase == 2:
		phase = 3
		pour_speed = 0.20
	elif fill_level > 0.60 and phase == 3:
		phase = 4
		pour_speed = 0.24
	elif fill_level > 0.75 and phase == 4:
		phase = 5
		pour_speed = 0.30

	# Animate bubbles
	var vp = get_viewport_rect().size
	for b in bubbles:
		if is_pouring and light_green:
			b["alpha"] = min(b["alpha"] + delta * 2.0, 0.55)
			b["pos"].y -= b["speed"] * delta
			if b["pos"].y < vp.y * 0.2:
				b["pos"].y = vp.y * 0.85
				b["pos"].x = randf_range(vp.x * 0.38, vp.x * 0.52)
				b["alpha"] = 0.0
		else:
			b["alpha"] = max(0.0, b["alpha"] - delta * 1.5)

	queue_redraw()

func _crack() -> void:
	lives -= 1
	crack_flash = 1.0
	fill_level = max(0.0, fill_level - 0.08)
	# Add crack visual
	var vp = get_viewport_rect().size
	crack_positions.append({
		"pos": Vector2(randf_range(vp.x * 0.36, vp.x * 0.54), randf_range(vp.y * 0.3, vp.y * 0.8)),
		"angle": randf() * TAU
	})
	if lives <= 0:
		game_over = true
		task_failed.emit()

func _check_win() -> void:
	if game_won: return
	game_won  = true
	game_over = true
	success_glow = 1.0
	var score = int(time_left) * SCORE_MULT
	get_tree().create_timer(1.5).timeout.connect(func(): 
		task_completed.emit(score)
		queue_free()  # ADD THIS — closes the UI after emitting
	)

func _draw() -> void:
	var vp   = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# Background
	draw_rect(Rect2(Vector2.ZERO, vp), BG_COL)

	# Panel
	var pw = vp.x * 0.92; var ph = vp.y * 0.92
	var px = (vp.x - pw) * 0.5; var py = (vp.y - ph) * 0.5
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), PANEL_COL)
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5), false, 2.5)

	# Title
	var ta = clamp(anim_time / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(px + 24, py + 42),
		"🧪  ALCHEMIST — Red Light, Green Light",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT.r, ACCENT.g, ACCENT.b, ta))
	draw_string(font, Vector2(px + 24, py + 62),
		"Hold MOUSE to pour during GREEN  •  Release during RED  •  Fill to target line",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.5, 0.7, ta))

	# Timer bar
	var bw = pw - 48.0
	draw_rect(Rect2(Vector2(px + 24, py + 78), Vector2(bw, 6)), Color(0.12, 0.08, 0.16))
	var frac = time_left / TIMER_MAX
	var tc = Color(0.3, 1.0, 0.4) if frac > 0.4 else (Color(1.0, 0.8, 0.1) if frac > 0.2 else Color(1.0, 0.3, 0.3))
	draw_rect(Rect2(Vector2(px + 24, py + 78), Vector2(bw * frac, 6)), tc)
	draw_string(font, Vector2(px + bw - 36, py + 76), "%.1fs" % time_left,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.6, 0.55, 0.7))

	# ─── Traffic Light ───
	_draw_traffic_light(vp, font)

	# ─── Burette ───
	_draw_burette(vp, font)

	# ─── Lives ───
	var lx = vp.x * 0.72; var ly = vp.y * 0.16
	draw_string(font, Vector2(lx, ly), "LIVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.5, 0.7))
	for i in range(MAX_LIVES):
		var heart_col = Color(1.0, 0.2, 0.3) if i < lives else Color(0.2, 0.15, 0.25)
		draw_string(font, Vector2(lx + i * 28, ly + 18), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, heart_col)

	# ─── Phase indicator ───
	draw_string(font, Vector2(lx, ly + 55), "PHASE: %d / 4" % (phase + 1),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.5, 0.7))
	draw_string(font, Vector2(lx, ly + 72), "Speed: %.0f%%" % (pour_speed / 0.12 * 100),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.4, 0.6))

	# ─── Bubbles ───
	for b in bubbles:
		if b["alpha"] > 0.01:
			draw_circle(b["pos"], b["r"], Color(0.6, 0.3, 0.9, b["alpha"] * 0.6))

	# ─── Crack flash ───
	if crack_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.15, 0.1, crack_flash * 0.35))
		draw_string(font, Vector2(vp.x * 0.32, vp.y * 0.48),
			"💥 CRACK! (-1 life)", HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
			Color(1.0, 0.3, 0.3, crack_flash))

	# ─── Crack lines on burette ───
	for c in crack_positions:
		var cp = c["pos"] as Vector2
		var ca = c["angle"] as float
		var len = 25.0
		var p1 = cp + Vector2(cos(ca), sin(ca)) * len
		var p2 = cp - Vector2(cos(ca), sin(ca)) * len
		draw_line(p1, p2, Color(1.0, 0.3, 0.3, 0.7), 2.0)
		draw_line(cp, cp + Vector2(cos(ca + 0.8), sin(ca + 0.8)) * len * 0.6, Color(1.0, 0.3, 0.3, 0.5), 1.5)

	# ─── Win/Lose ───
	if game_over:
		if game_won:
			var ga = (sin(anim_time * 4.0) + 1.0) * 0.15 + 0.2
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.04, 0.18, 0.04, 0.95))
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.3, 1.0, 0.4, ga), false, 4.0)
			draw_string(font, Vector2(px + pw * 0.12, vp.y * 0.46),
				"✅  PERFECT MIXTURE — Bomb Synthesized!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1.0, 0.4))
		else:
			draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
				Color(0.18, 0.04, 0.04, 0.95))
			var fail_msg = "💀  BURETTE SHATTERED!" if lives <= 0 else "💀  TIME'S UP!"
			draw_string(font, Vector2(px + pw * 0.18, vp.y * 0.46),
				fail_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.3, 0.3))

func _draw_traffic_light(vp: Vector2, font: Font) -> void:
	var lx = vp.x * 0.12; var ly = vp.y * 0.22
	var lw = 80.0; var lh = 160.0

	# Housing
	draw_rect(Rect2(Vector2(lx, ly), Vector2(lw, lh)), Color(0.08, 0.06, 0.10))
	draw_rect(Rect2(Vector2(lx, ly), Vector2(lw, lh)), Color(0.3, 0.25, 0.35), false, 2.0)

	# Red light
	var red_on = not light_green
	var red_a  = 1.0 if red_on else 0.15
	var red_center = Vector2(lx + lw * 0.5, ly + lh * 0.3)
	if red_on:
		draw_circle(red_center, 32.0, Color(1.0, 0.15, 0.1, 0.25))  # glow
	draw_circle(red_center, 22.0, Color(1.0, 0.15, 0.1, red_a))
	draw_string(font, Vector2(lx + 12, ly + lh * 0.3 + 5), "STOP",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.3, 0.3, red_a))

	# Green light
	var grn_on = light_green
	var grn_a  = 1.0 if grn_on else 0.15
	var grn_center = Vector2(lx + lw * 0.5, ly + lh * 0.7)
	if grn_on:
		draw_circle(grn_center, 32.0, Color(0.1, 1.0, 0.3, 0.25))  # glow
	draw_circle(grn_center, 22.0, Color(0.1, 1.0, 0.3, grn_a))
	draw_string(font, Vector2(lx + 12, ly + lh * 0.7 + 5), "POUR",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 1.0, 0.4, grn_a))

	# Blinking pulse on active light
	var pulse_a = (sin(anim_time * 6.0) + 1.0) * 0.15
	if grn_on:
		draw_arc(grn_center, 26.0, 0, TAU, 32, Color(0.1, 1.0, 0.3, pulse_a), 4.0)
	else:
		draw_arc(red_center, 26.0, 0, TAU, 32, Color(1.0, 0.15, 0.1, pulse_a), 4.0)

	# Countdown bar under light
	var bar_frac = light_timer / light_duration
	var bar_col = Color(0.1, 1.0, 0.3) if grn_on else Color(1.0, 0.15, 0.1)
	draw_rect(Rect2(Vector2(lx, ly + lh + 6), Vector2(lw * bar_frac, 4)), bar_col)

func _draw_burette(vp: Vector2, font: Font) -> void:
	var bx = vp.x * 0.37; var by = vp.y * 0.14
	var bw = 80.0; var bh = vp.y * 0.68

	# Glass tube
	draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.10, 0.08, 0.14, 0.85))
	draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.5, 0.4, 0.65, 0.5), false, 2.5)

	# Liquid fill
	var fill_h = bh * fill_level
	var fill_y = by + bh - fill_h
	var fill_col = Color(0.5, 0.1, 0.9, 0.8) if not game_won else Color(0.2, 1.0, 0.4, 0.8)
	draw_rect(Rect2(Vector2(bx, fill_y), Vector2(bw, fill_h)), fill_col)

	# Gradient shine on liquid
	draw_rect(Rect2(Vector2(bx, fill_y), Vector2(bw * 0.3, fill_h)),
		Color(1.0, 1.0, 1.0, 0.08))

	# Target line
	var tgt_y = by + bh * (1.0 - TARGET_FILL)
	draw_line(Vector2(bx - 12, tgt_y), Vector2(bx + bw + 12, tgt_y),
		Color(1.0, 0.9, 0.2, 0.85), 2.5)
	draw_string(font, Vector2(bx + bw + 16, tgt_y + 5), "TARGET",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.9, 0.2, 0.85))

	# Tolerance zone
	var tol_top = by + bh * (1.0 - TARGET_FILL - FILL_TOL)
	var tol_bot = by + bh * (1.0 - TARGET_FILL + FILL_TOL)
	draw_rect(Rect2(Vector2(bx - 4, tol_top), Vector2(bw + 8, tol_bot - tol_top)),
		Color(1.0, 0.9, 0.2, 0.08))

	# Graduation marks
	for tick in range(1, 10):
		var ty = by + bh * (float(tick) / 10.0)
		draw_line(Vector2(bx, ty), Vector2(bx + 14, ty), Color(0.5, 0.4, 0.6, 0.4), 1.0)
		draw_string(font, Vector2(bx - 26, ty + 4), "%d" % ((10 - tick) * 10),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.45, 0.38, 0.55))

	# Spout
	draw_line(Vector2(bx + bw * 0.5, by + bh), Vector2(bx + bw * 0.5, by + bh + 25),
		Color(0.4, 0.3, 0.5, 0.7), 4.0)

	# Pour indicator
	if is_pouring and light_green and not game_over:
		var pa = (sin(anim_time * 8.0) + 1.0) * 0.3 + 0.4
		draw_rect(Rect2(Vector2(bx, fill_y - 4), Vector2(bw, 4)),
			Color(0.6, 0.3, 1.0, pa))
		draw_string(font, Vector2(bx + bw + 16, fill_y), "POURING...",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.3, 1.0, pa))

	# Fill % label
	draw_string(font, Vector2(bx + 8, by + bh + 40), "%.0f%%" % (fill_level * 100),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.6, 0.85))

	# Win glow
	if game_won:
		var ga = (sin(anim_time * 3.5) + 1.0) * 0.2 + 0.15
		draw_rect(Rect2(Vector2(bx - 10, by - 10), Vector2(bw + 20, bh + 50)),
			Color(0.2, 1.0, 0.4, ga), false, 6.0)
