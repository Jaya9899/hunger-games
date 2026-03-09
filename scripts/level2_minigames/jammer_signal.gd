extends Control

## 📡 JAMMER — Simon Says Reactor Sequence (Level 2)
## A 3×3 grid flashes a sequence. Repeat it! 5 rounds, each adds one step.
## Inspired by Among Us reactor meltdown.
## Signals: task_complete(score), task_failed()

signal task_complete(score: int)
signal task_failed()

const TIMER_MAX  := 60.0
const SCORE_MULT := 5
const TOTAL_ROUNDS := 7

const BG_COL    := Color(0.02, 0.04, 0.08, 0.97)
const PANEL_COL := Color(0.03, 0.06, 0.10, 0.95)
const ACCENT    := Color(0.2, 0.75, 0.95, 1.0)

var CELL_COLORS := [
	Color(1.0, 0.25, 0.25), Color(0.25, 0.6, 1.0), Color(0.3, 0.9, 0.3),
	Color(1.0, 0.7, 0.0), Color(0.85, 0.3, 0.9), Color(0.1, 0.9, 0.85),
	Color(1.0, 0.5, 0.3), Color(0.5, 0.7, 1.0), Color(0.7, 0.9, 0.3)
]

var time_left : float = TIMER_MAX
var anim_time : float = 0.0
var game_over : bool  = false
var game_won  : bool  = false

var current_round : int = 0   # 0-indexed
var sequence      : Array = []   # full sequence of cell indices (0–8)
var player_idx    : int = 0      # how many the player has entered this round
var seq_length    : int = 2      # starts at 2, +1 per round

# Display state
enum State { SHOWING, WAITING, CORRECT_FLASH, WRONG_FLASH, WIN }
var state : int = State.SHOWING
var show_idx   : int = 0
var show_timer : float = 0.0
var flash_timer : float = 0.0

# Grid layout
var cell_rects : Array = []   # 9 Rect2s
var cell_flash : Array = []   # per-cell flash alpha (0–1)

# Ripple effect on correct
var ripples : Array = []   # {center, radius, alpha}

func _ready() -> void:
	print("📡 JAMMER MINIGAME — Script Start")
	_build_grid()
	_start_round()
	visible = true
	print("📡 JAMMER MINIGAME — Ready and Visible")

func _build_grid() -> void:
	var vp = get_viewport_rect().size
	var grid_size = min(vp.x, vp.y) * 0.48
	var cell_size = grid_size / 3.0
	var gap = 6.0
	var ox = vp.x * 0.32 - grid_size * 0.5
	var oy = vp.y * 0.52 - grid_size * 0.5

	cell_rects.clear()
	cell_flash.clear()
	for row in range(3):
		for col in range(3):
			var cx = ox + col * (cell_size + gap)
			var cy = oy + row * (cell_size + gap)
			cell_rects.append(Rect2(Vector2(cx, cy), Vector2(cell_size, cell_size)))
			cell_flash.append(0.0)

func _start_round() -> void:
	seq_length = 2 + current_round
	# Extend the existing sequence
	while sequence.size() < seq_length:
		sequence.append(randi() % 9)
	player_idx = 0
	state = State.SHOWING
	show_idx = 0
	show_timer = 0.6   # pause before showing

func _input(event: InputEvent) -> void:
	if game_over: return
	if state != State.WAITING: return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in range(9):
			if cell_rects[i].has_point(event.position):
				_player_click(i)
				break

func _player_click(idx: int) -> void:
	cell_flash[idx] = 1.0
	if sequence[player_idx] == idx:
		# Correct!
		player_idx += 1
		ripples.append({"center": cell_rects[idx].get_center(), "radius": 10.0, "alpha": 0.8})
		if player_idx >= seq_length:
			# Round complete!
			current_round += 1
			if current_round >= TOTAL_ROUNDS:
				_win()
			else:
				state = State.CORRECT_FLASH
				flash_timer = 0.8
	else:
		# Wrong!
		state = State.WRONG_FLASH
		flash_timer = 0.8

func _win() -> void:
	game_won  = true
	game_over = true
	state = State.WIN
	var score = int(time_left) * SCORE_MULT
	get_tree().create_timer(1.5).timeout.connect(func(): task_complete.emit(score))

func _process(delta: float) -> void:
	anim_time += delta

	if not game_over:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			game_over = true
			task_failed.emit()

	# Flash decay
	for i in range(9):
		cell_flash[i] = max(0.0, cell_flash[i] - delta * 2.5)

	# Ripples
	var alive: Array = []
	for r in ripples:
		r["radius"] += delta * 120.0
		r["alpha"]  -= delta * 1.8
		if r["alpha"] > 0.0:
			alive.append(r)
	ripples = alive

	# State machine
	match state:
		State.SHOWING:
			show_timer -= delta
			if show_timer <= 0.0:
				if show_idx < seq_length:
					cell_flash[sequence[show_idx]] = 1.0
					show_idx += 1
					show_timer = 0.55 - current_round * 0.03   # faster in later rounds
				else:
					state = State.WAITING

		State.CORRECT_FLASH:
			flash_timer -= delta
			if flash_timer <= 0.0:
				_start_round()

		State.WRONG_FLASH:
			flash_timer -= delta
			if flash_timer <= 0.0:
				# Reset the round (not the whole game)
				player_idx = 0
				state = State.SHOWING
				show_idx = 0
				show_timer = 0.5

	queue_redraw()

func _draw() -> void:
	var vp   = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# Background
	draw_rect(Rect2(Vector2.ZERO, vp), BG_COL)
	# Scan lines
	var sl = 0
	while sl < int(vp.y):
		draw_line(Vector2(0, sl), Vector2(vp.x, sl), Color(0.0, 0.08, 0.12, 0.2), 1.0)
		sl += 3

	# Panel
	var pw = vp.x * 0.92; var ph = vp.y * 0.92
	var px = (vp.x - pw) * 0.5; var py = (vp.y - ph) * 0.5
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), PANEL_COL)
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.45), false, 2.0)

	# Title
	var ta = clamp(anim_time / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(px + 22, py + 42),
		"📡  JAMMER — Simon Says Reactor",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT.r, ACCENT.g, ACCENT.b, ta))

	var state_label = ""
	match state:
		State.SHOWING: state_label = "👀  WATCH THE SEQUENCE..."
		State.WAITING: state_label = "👆  YOUR TURN — Click the panels in order!"
		State.CORRECT_FLASH: state_label = "✅  ROUND COMPLETE!"
		State.WRONG_FLASH: state_label = "❌  WRONG! Restarting round..."
		State.WIN: state_label = "📡  SIGNAL JAMMED!"
	draw_string(font, Vector2(px + 22, py + 62), state_label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.8, 0.9, ta))

	# Timer bar
	var bw = pw - 44.0
	draw_rect(Rect2(Vector2(px + 22, py + 78), Vector2(bw, 5)), Color(0.06, 0.10, 0.16))
	var frac = time_left / TIMER_MAX
	var tcol = Color(0.2, 1.0, 0.8) if frac > 0.4 else (Color(1.0, 0.8, 0.1) if frac > 0.2 else Color(1.0, 0.3, 0.3))
	draw_rect(Rect2(Vector2(px + 22, py + 78), Vector2(bw * frac, 5)), tcol)
	draw_string(font, Vector2(px + bw - 36, py + 76), "%.1fs" % time_left,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.65, 0.75))

	# Round progress
	var rnd_x = vp.x * 0.68; var rnd_y = vp.y * 0.18
	draw_string(font, Vector2(rnd_x, rnd_y), "ROUNDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 0.7, 0.8))
	for ri in range(TOTAL_ROUNDS):
		var rcol: Color
		if ri < current_round:
			rcol = Color(0.2, 1.0, 0.5, 0.9)
		elif ri == current_round and not game_over:
			var pa = (sin(anim_time * 3.0) + 1.0) * 0.3 + 0.4
			rcol = Color(ACCENT.r, ACCENT.g, ACCENT.b, pa)
		else:
			rcol = Color(0.15, 0.25, 0.35, 0.7)
		draw_circle(Vector2(rnd_x + ri * 36 + 10, rnd_y + 22), 12.0, rcol)
		draw_string(font, Vector2(rnd_x + ri * 36 + 5, rnd_y + 27), str(ri + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 1.0, 1.0, 0.9))

	# Sequence length
	draw_string(font, Vector2(rnd_x, rnd_y + 50),
		"Sequence: %d steps" % seq_length,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 0.65, 0.75))

	# Player progress for this round
	if state == State.WAITING:
		draw_string(font, Vector2(rnd_x, rnd_y + 68),
			"Progress: %d / %d" % [player_idx, seq_length],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.5, 0.8, 0.7))

	# ─── Grid ───
	for i in range(9):
		var r   = cell_rects[i]
		var col = CELL_COLORS[i]
		var fl  = cell_flash[i]

		# Cell background
		var bg_a = 0.2 + fl * 0.7
		draw_rect(r, Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, bg_a))
		draw_rect(r, Color(col.r, col.g, col.b, 0.15 + fl * 0.65), false, 2.5)

		# Lit-up fill
		if fl > 0.05:
			draw_rect(r, Color(col.r, col.g, col.b, fl * 0.6))
			# Glow ring
			draw_rect(Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)),
				Color(col.r, col.g, col.b, fl * 0.3), false, 4.0)

		# Cell number (subtle)
		draw_string(font, Vector2(r.position.x + r.size.x * 0.5 - 5, r.position.y + r.size.y * 0.5 + 5),
			str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 1.0, 1.0, 0.15 + fl * 0.5))

	# ─── Ripples ───
	for rip in ripples:
		draw_arc(rip["center"], rip["radius"], 0, TAU, 32,
			Color(ACCENT.r, ACCENT.g, ACCENT.b, rip["alpha"]), 3.0)

	# ─── Wrong flash overlay ───
	if state == State.WRONG_FLASH:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.1, 0.1, flash_timer * 0.25))

	# ─── Win ───
	if game_won:
		var ga = (sin(anim_time * 4.0) + 1.0) * 0.15 + 0.15
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.1, 0.8, 1.0, ga * 0.2))
		draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
			Color(0.03, 0.15, 0.20, 0.95))
		draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
			Color(0.1, 0.9, 1.0, ga), false, 4.0)
		draw_string(font, Vector2(px + pw * 0.14, vp.y * 0.46),
			"📡  ALL SIGNALS JAMMED — Reactor Overloaded!",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.1, 1.0, 0.9))
	elif game_over:
		draw_rect(Rect2(Vector2(px + pw * 0.06, vp.y * 0.40), Vector2(pw * 0.88, 80)),
			Color(0.18, 0.04, 0.04, 0.95))
		draw_string(font, Vector2(px + pw * 0.18, vp.y * 0.46),
			"📡  TIME'S UP — Signal Not Jammed",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.3, 0.3))
