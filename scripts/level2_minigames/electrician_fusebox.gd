extends Control

## ⚡ ELECTRICIAN — FuseBox Wire Puzzle (Level 2)
## Drag color-coded wire-ends onto matching terminal nodes to complete the circuit.
## Signals: task_complete(score), task_failed()

signal task_complete(score: int)
signal task_failed()

# ── Tunables ─────────────────────────────────────────────────────────────────
const TIMER_MAX     := 45.0
const SCORE_MULT    := 8
const SNAP_DIST     := 35.0

# ── Palette ───────────────────────────────────────────────────────────────────
const BG_COL        := Color(0.04, 0.04, 0.08, 0.97)
const PANEL_COL     := Color(0.07, 0.07, 0.12, 0.95)
const ACCENT        := Color(1.0,  0.84, 0.0,  1.0)   # gold — "The Spark"

# Wire colours (5 wires, matched to terminals)
var WIRE_COLORS := [
	Color(1.0,  0.25, 0.25),   # red
	Color(0.25, 0.6,  1.0),    # blue
	Color(0.3,  0.9,  0.3),    # green
	Color(1.0,  0.7,  0.0),    # yellow
	Color(0.85, 0.3,  0.9),    # purple
	Color(0.9,  0.5,  0.5),    # salmon
	Color(0.4,  0.9,  0.9),    # teal
]

# ── State ─────────────────────────────────────────────────────────────────────
var time_left   : float = TIMER_MAX
var anim_time   : float = 0.0
var game_over   : bool  = false
var game_won    : bool  = false

# Wires: each = {base, tip, color_idx, connected_to (-1 = free)}
var wires       : Array = []
# Terminals: each = {pos, color_idx, occupied}
var terminals   : Array = []

var dragging_idx    : int   = -1      # which wire is held
var drag_tip_pos    : Vector2 = Vector2.ZERO

# Correct connections: wire i should go to terminal i
var connections     : Dictionary = {}  # wire_idx → terminal_idx

# Spark particles: {pos, dir, life, color}
var sparks          : Array = []

# ── Init ──────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_layout()
	visible = true

func _build_layout() -> void:
	var vp = get_viewport_rect().size
	var cx = vp.x * 0.5

	# Seven terminals spread across a "circuit board" in the upper half
	var term_y  = vp.y * 0.32
	var spacing = vp.x * 0.11
	var start_x = cx - spacing * 3.0
	for i in range(7):
		terminals.append({
			"pos":      Vector2(start_x + i * spacing, term_y),
			"color_idx": i,
			"occupied": false
		})

	# Seven wire bases along the bottom
	var wire_y  = vp.y * 0.78
	for i in range(7):
		var bx = start_x + i * spacing
		# Shuffle: base horizontal order = shuffled
		var shuffled_idx = (i * 3 + 2) % 7   # simple deterministic shuffle
		wires.append({
			"base":       Vector2(bx, wire_y),
			"tip":        Vector2(bx, wire_y - 30),
			"color_idx":  shuffled_idx,
			"connected_to": -1
		})

# ── Input ─────────────────────────────────────────────────────────────────────
func _input(event: InputEvent) -> void:
	if game_over: return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_try_pick_wire(event.position)
			else:
				_try_drop_wire(event.position)

	if event is InputEventMouseMotion and dragging_idx >= 0:
		drag_tip_pos = event.position
		queue_redraw()

func _try_pick_wire(pos: Vector2) -> void:
	for i in range(wires.size()):
		var w = wires[i]
		var tip = w["tip"] if w["connected_to"] == -1 else terminals[w["connected_to"]]["pos"]
		if pos.distance_to(tip) < 20.0:
			# Disconnect if already placed
			if w["connected_to"] != -1:
				terminals[w["connected_to"]]["occupied"] = false
				connections.erase(i)
				wires[i]["connected_to"] = -1
			dragging_idx  = i
			drag_tip_pos  = pos
			return

func _try_drop_wire(pos: Vector2) -> void:
	if dragging_idx < 0: return
	var w = wires[dragging_idx]

	for j in range(terminals.size()):
		var t = terminals[j]
		if pos.distance_to(t["pos"]) < SNAP_DIST and not t["occupied"]:
			# Check colour match
			if w["color_idx"] == t["color_idx"]:
				# Correct!
				t["occupied"] = true
				wires[dragging_idx]["connected_to"] = j
				connections[dragging_idx] = j
				_check_win()
			else:
				# Wrong — spark!
				_emit_sparks(t["pos"], Color(1.0, 0.3, 0.3))
			dragging_idx = -1
			queue_redraw()
			return

	# Dropped in empty space — leave tip at base
	dragging_idx = -1
	queue_redraw()

# ── Win / Lose ─────────────────────────────────────────────────────────────────
func _check_win() -> void:
	if connections.size() == 7:
		game_won  = true
		game_over = true
		var score = int(time_left) * SCORE_MULT
		# Circuit flash
		_emit_sparks(get_viewport_rect().size * 0.5, ACCENT, 30)
		await get_tree().create_timer(1.2).timeout
		task_complete.emit(score)

func _emit_sparks(origin: Vector2, col: Color, count: int = 12) -> void:
	for _i in range(count):
		var angle = randf() * TAU
		sparks.append({
			"pos":   origin,
			"dir":   Vector2(cos(angle), sin(angle)) * randf_range(60, 180),
			"life":  randf_range(0.3, 0.7),
			"color": col
		})

# ── Process ────────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	anim_time += delta

	# Tick timer
	if not game_over:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			game_over = true
			task_failed.emit()

	# Update sparks
	var alive: Array = []
	for s in sparks:
		s["pos"]  += s["dir"] * delta
		s["life"] -= delta
		if s["life"] > 0.0:
			alive.append(s)
	sparks = alive

	queue_redraw()

# ── Draw ───────────────────────────────────────────────────────────────────────
func _draw() -> void:
	var vp   = get_viewport_rect().size
	var font = ThemeDB.fallback_font

	# ─ Background ─
	draw_rect(Rect2(Vector2.ZERO, vp), BG_COL)

	# ─ Panel ─
	var pw = vp.x * 0.88
	var ph = vp.y * 0.88
	var px = (vp.x - pw) * 0.5
	var py = (vp.y - ph) * 0.5
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), PANEL_COL)
	draw_rect(Rect2(Vector2(px, py), Vector2(pw, ph)), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5), false, 2.5)

	# ─ Title ─
	var title_a = clamp(anim_time / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(px + 24, py + 40), "⚡  ELECTRICIAN — FuseBox Wiring",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT.r, ACCENT.g, ACCENT.b, title_a))
	draw_string(font, Vector2(px + 24, py + 60), "Connect each coloured wire to its matching terminal",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.6, 0.65, title_a))

	# ─ Timer bar ─
	var bar_w = pw - 48.0
	var bar_x = px + 24
	var bar_y = py + 76
	draw_rect(Rect2(Vector2(bar_x, bar_y), Vector2(bar_w, 6)), Color(0.15, 0.15, 0.2))
	var frac = time_left / TIMER_MAX
	var timer_col = Color(0.3, 1.0, 0.4) if frac > 0.4 else (Color(1.0, 0.8, 0.1) if frac > 0.2 else Color(1.0, 0.3, 0.3))
	draw_rect(Rect2(Vector2(bar_x, bar_y), Vector2(bar_w * frac, 6)), timer_col)
	draw_string(font, Vector2(bar_x + bar_w - 60, bar_y - 2),
		"%.1f s" % time_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 0.7, 0.75))

	# ─ Circuit board background ─
	var board_y = vp.y * 0.16
	var board_h = vp.y * 0.55
	draw_rect(Rect2(Vector2(px + 10, board_y), Vector2(pw - 20, board_h)),
		Color(0.06, 0.09, 0.06, 0.85))
	# Horizontal trace lines on board
	for row in range(5):
		var ly = board_y + 20 + row * (board_h / 5.0)
		draw_line(Vector2(px + 10, ly), Vector2(px + pw - 10, ly),
			Color(0.15, 0.3, 0.15, 0.4), 1.0)

	# ─ Terminals ─
	for j in range(terminals.size()):
		var t  = terminals[j]
		var tc = WIRE_COLORS[t["color_idx"]]
		var glow_a = (sin(anim_time * 3.0 + j) + 1.0) * 0.15 + 0.1

		# Glow ring
		draw_arc(t["pos"], 22, 0, TAU, 32, Color(tc.r, tc.g, tc.b, glow_a * 3.0), 8.0)
		# Hexagon approximation (draw as circle with thick border)
		draw_arc(t["pos"], 16, 0, TAU, 6, Color(tc.r, tc.g, tc.b, 0.9), 3.5)
		draw_arc(t["pos"], 8,  0, TAU, 32, Color(tc.r * 0.6, tc.g * 0.6, tc.b * 0.6, 0.9), 8.0)

		if t["occupied"]:
			# Green check glow
			draw_arc(t["pos"], 20, 0, TAU, 32, Color(0.2, 1.0, 0.4, 0.6), 4.0)

	# ─ Placed wires (connected) ─
	for i in range(wires.size()):
		var w  = wires[i]
		var wc = WIRE_COLORS[w["color_idx"]]
		if w["connected_to"] >= 0:
			var t = terminals[w["connected_to"]]
			_draw_wire(w["base"], t["pos"], wc, 4.0, true)

	# ─ Free wires (not connected, not dragging) ─
	for i in range(wires.size()):
		var w = wires[i]
		if w["connected_to"] == -1 and i != dragging_idx:
			_draw_wire(w["base"], w["tip"], WIRE_COLORS[w["color_idx"]], 3.5, false)

	# ─ Dragging wire ─
	if dragging_idx >= 0:
		var w = wires[dragging_idx]
		_draw_wire(w["base"], drag_tip_pos, WIRE_COLORS[w["color_idx"]], 4.5, false, true)

	# ─ Sparks ─
	for s in sparks:
		var alpha = clamp(s["life"] / 0.5, 0.0, 1.0)
		draw_circle(s["pos"], 3.0 * alpha, Color(s["color"].r, s["color"].g, s["color"].b, alpha))

	# ─ HUD: score label ─
	draw_string(font, Vector2(px + 24, vp.y * 0.91),
		"Connected: %d / 7" % connections.size(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.75))

	# ─ Win/Lose Banner ─
	if game_over:
		var banner_col = Color(0.08, 0.22, 0.08, 0.93) if game_won else Color(0.22, 0.05, 0.05, 0.93)
		draw_rect(Rect2(Vector2(px + pw * 0.1, vp.y * 0.4), Vector2(pw * 0.8, 80)), banner_col)
		var msg = "⚡  CIRCUIT COMPLETE — FUSE TRIGGERED!" if game_won else "💀  TIME'S UP — CIRCUIT FAILED"
		var msg_col = Color(0.3, 1.0, 0.4) if game_won else Color(1.0, 0.3, 0.3)
		draw_string(font, Vector2(px + pw * 0.5 - 160, vp.y * 0.45), msg,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, msg_col)

func _draw_wire(from: Vector2, to: Vector2, col: Color, width: float, glowing: bool, active: bool = false) -> void:
	# Draw a bezier-style wire using intermediate points
	var mid = Vector2((from.x + to.x) * 0.5, from.y + (to.y - from.y) * 0.3)
	var glow_a = (sin(anim_time * 2.5) + 1.0) * 0.1 + 0.05 if glowing else 0.0

	# Glow pass
	if glowing or active:
		draw_line(from, mid, Color(col.r, col.g, col.b, 0.18), width + 6)
		draw_line(mid,  to,  Color(col.r, col.g, col.b, 0.18), width + 6)
		draw_line(from, mid, Color(col.r, col.g, col.b, glow_a + 0.2), width + 2)
		draw_line(mid,  to,  Color(col.r, col.g, col.b, glow_a + 0.2), width + 2)

	# Core
	draw_line(from, mid, Color(col.r, col.g, col.b, 0.9), width)
	draw_line(mid,  to,  Color(col.r, col.g, col.b, 0.9), width)
	# Tip dot
	draw_circle(to, width * 0.9, col)
