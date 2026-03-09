extends Node2D

## 🏹 HUNTER — Red Light, Green Light Target Shoot (Level 2)
## Shoot the deer during HUNT (green). Don't move during FREEZE (red)!
## Inspired by Squid Game's Red Light, Green Light + arcade shooter.
## Signals: task_complete(score), task_failed()

signal task_complete(score: int)
signal task_failed()

const TIMER_MAX  := 45.0
const SCORE_MULT := 6
const MAX_LIVES  := 3
const HITS_NEEDED := 5
const FREEZE_MOVE_TOL := 5.0   # very tight — barely any mouse movement allowed

const BG_COL    := Color(0.02, 0.05, 0.02, 0.97)
const PANEL_COL := Color(0.04, 0.07, 0.04, 0.95)
const ACCENT    := Color(0.2, 0.65, 0.25, 1.0)

var time_left    : float = TIMER_MAX
var anim_time    : float = 0.0
var game_over    : bool  = false
var game_won     : bool  = false

var lives        : int = MAX_LIVES
var hits         : int = 0

# Deer state
var deer_pos     : Vector2 = Vector2.ZERO
var deer_speed   : float = 80.0
var deer_dir     : float = 1.0   # +1 right, -1 left
var deer_size    : float = 40.0

# Light state
var is_hunt      : bool  = true   # true = green (HUNT), false = red (FREEZE)
var light_timer  : float = 0.0
var light_dur    : float = 3.0

# Crosshair
var crosshair_pos : Vector2 = Vector2.ZERO
var last_crosshair : Vector2 = Vector2.ZERO

# Spotted flash
var spotted_flash : float = 0.0
var hit_flash     : float = 0.0

# Arrow trails
var arrows : Array = []   # {from, to, life}

# Parallax trees (background decoration)
var trees : Array = []

# Freeze check — accumulated mouse movement during red light
var freeze_movement : float = 0.0

func _ready() -> void:
	var vp = get_viewport_rect().size
	deer_pos = Vector2(vp.x * 0.5, vp.y * 0.42)
	crosshair_pos = vp * 0.5
	last_crosshair = crosshair_pos
	light_timer = light_dur
	_spawn_trees()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _spawn_trees() -> void:
	var vp = get_viewport_rect().size
	for _i in range(12):
		trees.append({
			"x": randf_range(0, vp.x),
			"h": randf_range(80, 200),
			"w": randf_range(15, 40),
			"shade": randf_range(0.06, 0.14)
		})

func _input(event: InputEvent) -> void:
	if game_over: return

	if event is InputEventMouseMotion:
		crosshair_pos = event.position
		# During freeze, track movement
		if not is_hunt:
			freeze_movement += event.relative.length()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if is_hunt:
			_try_shoot()

func _try_shoot() -> void:
	# Arrow from bottom of screen to crosshair
	var vp = get_viewport().get_visible_rect().size
	arrows.append({
		"from": Vector2(vp.x * 0.5, vp.y * 0.85),
		"to": crosshair_pos,
		"life": 0.6
	})

	# Check if crosshair overlaps deer
	if crosshair_pos.distance_to(deer_pos) < deer_size + 12.0:
		hits += 1
		hit_flash = 1.0
		deer_speed += 20.0   # gets faster gradually
		if hits >= HITS_NEEDED:
			_win()

func _win() -> void:
	game_won  = true
	game_over = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var score = int(time_left) * SCORE_MULT
	get_tree().create_timer(1.5).timeout.connect(func(): task_complete.emit(score))

func _process(delta: float) -> void:
	anim_time += delta
	spotted_flash = max(0.0, spotted_flash - delta * 2.0)
	hit_flash = max(0.0, hit_flash - delta * 2.0)

	if game_over:
		queue_redraw()
		return

	# Timer
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		game_over = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		task_failed.emit()
		queue_redraw()
		return

	# Light switching
	light_timer -= delta
	if light_timer <= 0.0:
		is_hunt = not is_hunt
		var base_dur = max(1.2, 3.0 - hits * 0.25)
		light_dur = randf_range(base_dur * 0.6, base_dur * 1.4)
		light_timer = light_dur
		freeze_movement = 0.0

	# Freeze check — if total movement exceeds tolerance during any red phase
	if not is_hunt and freeze_movement > FREEZE_MOVE_TOL:
		lives -= 1
		spotted_flash = 1.0
		freeze_movement = -999.0
		if lives <= 0:
			game_over = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			task_failed.emit()

	# Deer movement (bounces left/right)
	var vp = get_viewport_rect().size
	deer_pos.x += deer_dir * deer_speed * delta
	if deer_pos.x > vp.x * 0.85:
		deer_dir = -1.0
	elif deer_pos.x < vp.x * 0.15:
		deer_dir = 1.0

	# Slight vertical bob
	deer_pos.y = vp.y * 0.42 + sin(anim_time * 2.0) * 8.0

	# Arrow decay
	var alive: Array = []
	for a in arrows:
		a["life"] -= delta
		if a["life"] > 0.0: alive.append(a)
	arrows = alive

	last_crosshair = crosshair_pos
	queue_redraw()

func _draw() -> void:
	var vp   = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# ─── Background — stylized forest ───
	draw_rect(Rect2(Vector2.ZERO, vp), BG_COL)

	# Sky gradient (dark green to dark)
	draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, vp.y * 0.6)),
		Color(0.03, 0.08, 0.04, 0.8))

	# Ground
	draw_rect(Rect2(Vector2(0, vp.y * 0.65), Vector2(vp.x, vp.y * 0.35)),
		Color(0.04, 0.07, 0.03, 0.9))

	# Trees
	for t in trees:
		draw_rect(Rect2(Vector2(t["x"], vp.y * 0.65 - t["h"]),
			Vector2(t["w"], t["h"])), Color(0.0, t["shade"], 0.0, 0.5))
		# Canopy
		draw_circle(Vector2(t["x"] + t["w"] * 0.5, vp.y * 0.65 - t["h"]),
			t["w"] * 1.4, Color(0.0, t["shade"] + 0.04, 0.0, 0.4))

	# Leaves floating
	for i in range(8):
		var lx = fmod(anim_time * 15.0 + i * 120.0, vp.x)
		var ly = vp.y * 0.2 + sin(anim_time * 0.8 + i) * 40.0 + i * 30.0
		draw_circle(Vector2(lx, ly), 3.0, Color(0.15, 0.4, 0.1, 0.3))

	# HUD Panel (top bar)
	draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, 90)), Color(0.02, 0.04, 0.02, 0.9))
	draw_line(Vector2(0, 90), Vector2(vp.x, 90), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5), 2.0)

	# Title
	var ta = clamp(anim_time / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(16, 30),
		"🏹  HUNTER — Red Light, Green Light",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(ACCENT.r, ACCENT.g, ACCENT.b, ta))

	# State label
	var state_str = "🟢  HUNT! — Aim and SHOOT!" if is_hunt else "🔴  FREEZE! — Don't move the mouse!"
	var state_col = Color(0.2, 1.0, 0.3) if is_hunt else Color(1.0, 0.2, 0.2)
	draw_string(font, Vector2(16, 52), state_str,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, state_col)

	# Timer bar
	var bw = vp.x - 32.0
	draw_rect(Rect2(Vector2(16, 66), Vector2(bw, 5)), Color(0.08, 0.12, 0.06))
	var frac = time_left / TIMER_MAX
	var tcol = Color(0.2, 1.0, 0.4) if frac > 0.4 else (Color(1.0, 0.8, 0.1) if frac > 0.2 else Color(1.0, 0.3, 0.3))
	draw_rect(Rect2(Vector2(16, 66), Vector2(bw * frac, 5)), tcol)
	draw_string(font, Vector2(bw - 20, 64), "%.1fs" % time_left,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.7, 0.45))

	# Lives & Hits (right side of HUD)
	var hud_x = vp.x * 0.58
	draw_string(font, Vector2(hud_x, 26), "LIVES:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.7, 0.5))
	for i in range(MAX_LIVES):
		var hcol = Color(1.0, 0.2, 0.3) if i < lives else Color(0.2, 0.15, 0.1)
		draw_string(font, Vector2(hud_x + 52 + i * 24, 26), "♥", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, hcol)
	draw_string(font, Vector2(hud_x, 50), "HITS:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.7, 0.5))
	for i in range(HITS_NEEDED):
		var bcol = Color(0.3, 1.0, 0.4) if i < hits else Color(0.15, 0.25, 0.12)
		draw_circle(Vector2(hud_x + 56 + i * 28, 46), 8.0, bcol)

	# Phase countdown
	var phase_x = vp.x * 0.82
	draw_string(font, Vector2(phase_x, 30), "PHASE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.5, 0.6, 0.4))
	var phase_bar_w = 80.0
	draw_rect(Rect2(Vector2(phase_x, 36), Vector2(phase_bar_w, 8)), Color(0.08, 0.12, 0.06))
	var phase_frac = light_timer / light_dur
	var phase_col = Color(0.2, 1.0, 0.3) if is_hunt else Color(1.0, 0.2, 0.2)
	draw_rect(Rect2(Vector2(phase_x, 36), Vector2(phase_bar_w * phase_frac, 8)), phase_col)

	# ─── Deer ───
	_draw_deer(font)

	# ─── Arrows ───
	for a in arrows:
		var al = clamp(a["life"] / 0.3, 0.0, 1.0)
		draw_line(a["from"], a["to"], Color(0.6, 0.4, 0.15, al), 3.0)
		# Arrowhead
		var dir = (a["to"] - a["from"]).normalized()
		var perp = Vector2(-dir.y, dir.x)
		draw_line(a["to"], a["to"] - dir * 12 + perp * 6, Color(0.6, 0.4, 0.15, al), 2.0)
		draw_line(a["to"], a["to"] - dir * 12 - perp * 6, Color(0.6, 0.4, 0.15, al), 2.0)

	# ─── Crosshair ───
	var ch = crosshair_pos
	var ch_col = Color(0.2, 1.0, 0.3, 0.85) if is_hunt else Color(1.0, 0.2, 0.2, 0.85)
	draw_arc(ch, 18.0, 0, TAU, 32, ch_col, 2.0)
	draw_line(ch - Vector2(25, 0), ch - Vector2(8, 0), ch_col, 2.0)
	draw_line(ch + Vector2(8, 0), ch + Vector2(25, 0), ch_col, 2.0)
	draw_line(ch - Vector2(0, 25), ch - Vector2(0, 8), ch_col, 2.0)
	draw_line(ch + Vector2(0, 8), ch + Vector2(0, 25), ch_col, 2.0)
	draw_circle(ch, 2.0, ch_col)

	# ─── Spotted flash ───
	if spotted_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.1, 0.05, spotted_flash * 0.4))
		draw_string(font, Vector2(vp.x * 0.3, vp.y * 0.5),
			"👁 SPOTTED! — You moved! (-1 life)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.3, 0.3, spotted_flash))

	# Hit flash
	if hit_flash > 0.0:
		draw_string(font, Vector2(deer_pos.x - 30, deer_pos.y - deer_size - 20),
			"🎯 HIT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1.0, 0.4, hit_flash))

	# ─── Win/Lose ───
	if game_over:
		if game_won:
			var ga = (sin(anim_time * 4.0) + 1.0) * 0.15 + 0.15
			draw_rect(Rect2(Vector2(vp.x * 0.08, vp.y * 0.40), Vector2(vp.x * 0.84, 80)),
				Color(0.04, 0.18, 0.04, 0.95))
			draw_rect(Rect2(Vector2(vp.x * 0.08, vp.y * 0.40), Vector2(vp.x * 0.84, 80)),
				Color(0.3, 1.0, 0.4, ga), false, 4.0)
			draw_string(font, Vector2(vp.x * 0.14, vp.y * 0.46),
				"🏹  TARGET DOWN — Hunt Complete!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1.0, 0.4))
		else:
			draw_rect(Rect2(Vector2(vp.x * 0.08, vp.y * 0.40), Vector2(vp.x * 0.84, 80)),
				Color(0.18, 0.04, 0.04, 0.95))
			var fail_msg = "💀  YOU WERE SPOTTED!" if lives <= 0 else "💀  TIME'S UP!"
			draw_string(font, Vector2(vp.x * 0.20, vp.y * 0.46),
				fail_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.3, 0.3))

func _draw_deer(font: Font) -> void:
	var dp = deer_pos
	var ds = deer_size
	var body_col = Color(0.55, 0.38, 0.18, 0.9)
	var face_dir = deer_dir

	# Body (ellipse approx)
	draw_circle(dp, ds, body_col)
	draw_circle(dp + Vector2(face_dir * ds * 0.6, -ds * 0.1), ds * 0.5, body_col)

	# Head
	var head_pos = dp + Vector2(face_dir * ds * 1.0, -ds * 0.4)
	draw_circle(head_pos, ds * 0.35, Color(0.5, 0.34, 0.15))

	# Eye
	var eye_pos = head_pos + Vector2(face_dir * ds * 0.15, -ds * 0.05)
	draw_circle(eye_pos, 3.0, Color(0.1, 0.08, 0.05))

	# Antlers
	var antler_base = head_pos + Vector2(0, -ds * 0.3)
	draw_line(antler_base, antler_base + Vector2(-12, -20), Color(0.4, 0.3, 0.1), 2.5)
	draw_line(antler_base, antler_base + Vector2(12, -20), Color(0.4, 0.3, 0.1), 2.5)
	draw_line(antler_base + Vector2(-12, -20), antler_base + Vector2(-20, -28), Color(0.4, 0.3, 0.1), 2.0)
	draw_line(antler_base + Vector2(12, -20), antler_base + Vector2(20, -28), Color(0.4, 0.3, 0.1), 2.0)

	# Legs
	var leg_y = dp.y + ds * 0.8
	for lx in [-0.5, -0.15, 0.15, 0.5]:
		var leg_top = Vector2(dp.x + lx * ds, dp.y + ds * 0.4)
		var leg_bot = Vector2(dp.x + lx * ds, leg_y + abs(sin(anim_time * 4.0 + lx * 3)) * 6.0)
		draw_line(leg_top, leg_bot, Color(0.45, 0.3, 0.12), 3.0)

	# Tail
	var tail_pos = dp + Vector2(-face_dir * ds * 0.9, -ds * 0.2)
	draw_circle(tail_pos, 5.0, Color(0.85, 0.8, 0.7))

	# Hit marker glow
	if hit_flash > 0.0:
		draw_arc(dp, ds + 10, 0, TAU, 32, Color(0.3, 1.0, 0.4, hit_flash * 0.6), 5.0)

	# During FREEZE — deer faces you (add red eyes)
	if not is_hunt:
		draw_circle(eye_pos, 4.0, Color(1.0, 0.1, 0.1, 0.8))
		var eye2 = head_pos + Vector2(-face_dir * ds * 0.08, -ds * 0.05)
		draw_circle(eye2, 3.5, Color(1.0, 0.1, 0.1, 0.8))
